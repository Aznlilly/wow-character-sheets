"use strict";
// Pages for what goes out (sheets) and what comes in (friends).

const partIcon = key => svg(key, true);
const partChips = (keys, all = true) => h("div", { class: "chips" }, PARTS.filter(([key]) => all || keys.includes(key)).map(([key, label]) =>
  h("span", { class: keys.includes(key) ? "chip" : "chip off", title: keys.includes(key) ? undefined : "Not shared" }, partIcon(key), label)));
/** The switch for a part that needs another one can only be used with it. */
const lacks = (key, parts) => NEEDS[key] && !parts.has(NEEDS[key]);
const partNote = key => PART_NOTES[key] && h("p", { class: `part-note small ${key === "challenges" ? "warn" : "dim"}` }, PART_NOTES[key]);
const signIn = () => act("in", () => invoke("sign_in"), "Signed in to Google.");
const signInButton = () => busy === "in" ? inBrowser() : button("Sign in with Google", signIn, { kind: "main", disabled: busy, id: "sign-in" });
/** Someone can close the browser instead, and nothing tells the app. */
const inBrowser = () => h("div", { class: "row tight nowrap" }, button("Finish in your browser…", () => {}, { kind: "main", disabled: true }), button("Cancel", () => invoke("give_up"), { kind: "quiet" }));
const NO_GOOGLE = "This copy of the app was built without its Google connection. Everything else works.";

// ---- choices for one sheet
// The form works with what a person sees: accounts that are on, characters that are
// left out, and one set of parts, or one per account. A share stores the same as a
// scope, a list and exceptions.
function newDraft(name, parts, accounts, more = {}) {
  return { id: "", name, title: null, sheetId: null, auto: true, accountNames: false, separate: false, on: new Set(accounts), skip: new Set(), known: [], newCharacters: false, newAccounts: false,
    differ: false, parts: new Set(parts), own: {}, ...more };
}
function toDraft(s) {
  const every = state.accounts.map(a => a.id), mine = state.data.characters;
  const on = s.scope === "all" ? every : s.scope === "accounts" ? s.accounts : [...new Set(mine.filter(c => s.characters.includes(c.guid)).map(c => c.account))];
  const left = s.scope === "characters" ? mine.filter(c => on.includes(c.account) && !s.characters.includes(c.guid)).map(c => c.guid) : [];
  return { id: s.id, name: s.name, title: s.title, sheetId: s.sheetId, auto: s.auto, accountNames: s.accountNames, separate: false, on: new Set(on), skip: new Set([...s.skip, ...left]), known: s.known || [],
    newCharacters: s.scope !== "characters", newAccounts: s.scope === "all", differ: Object.keys(s.own).length > 0,
    parts: new Set(PARTS.map(([key]) => key).filter(key => s[key])), own: Object.fromEntries(Object.entries(s.own).map(([id, parts]) => [id, new Set(parts)])) };
}
function toShare(d, only) {
  const on = only ? [only] : [...d.on], mine = state.data.characters.filter(c => on.includes(c.account));
  const every = state.accounts.every(a => on.includes(a.id));
  const scope = !d.newCharacters ? "characters" : d.newAccounts && every ? "all" : "accounts";
  const differ = d.differ && d.on.size > 1;
  return {
    id: d.id, name: d.name.trim(), title: d.title, sheetId: d.sheetId, auto: d.auto, accountNames: d.accountNames && on.length > 1, scope,
    accounts: scope === "accounts" ? on : [], characters: scope === "characters" ? mine.filter(c => !d.skip.has(c.guid)).map(c => c.guid) : [],
    skip: scope === "characters" ? [] : [...d.skip].filter(guid => { const c = state.data.characters.find(c => c.guid === guid); return !c || on.includes(c.account); }),
    known: d.known,
    ...Object.fromEntries(PARTS.map(([key]) => [key, withNeeds(d.parts).has(key)])),
    own: differ ? Object.fromEntries(on.map(id => [id, [...withNeeds(d.own[id] || d.parts)]])) : {},
  };
}
const inSheet = (s, c) => { const d = toDraft(s); return d.on.has(c.account) && !d.skip.has(c.guid); };
/** Puts one character in a sheet, or takes it out, and updates the sheet. */
function setInSheet(s, c, yes) {
  const d = toDraft(s);
  if (yes && !d.on.has(c.account)) {
    // Only this one: the others on its account stay out.
    d.on.add(c.account);
    state.data.characters.filter(o => o.account === c.account).forEach(o => d.skip.add(o.guid));
  }
  yes ? d.skip.delete(c.guid) : d.skip.add(c.guid);
  d.known = [...new Set([...d.known, c.guid])];
  return d;
}
async function saveInSheets(sheets, c, yes) {
  const drafts = sheets.map(s => setInSheet(s, c, yes));
  if (drafts.some(d => !state.data.characters.some(o => d.on.has(o.account) && !d.skip.has(o.guid)))) throw "A sheet needs at least one character.";
  for (const d of drafts) await invoke("save_share", { share: toShare(d) });
  if (state.signedIn) for (const s of sheets.filter(s => s.sheetId && !s.gone && inSheet(s, c) !== yes)) await invoke("publish", { id: s.id });
}
/** Asks once about characters a sheet doesn't have yet, on accounts that are in it. */
function newInSheets() {
  return state.data.characters.map(c => [c, state.shares.filter(s => !inSheet(s, c) && toDraft(s).on.has(c.account) && !s.skip.includes(c.guid) && !(s.known || []).includes(c.guid))])
    .filter(([, sheets]) => sheets.length).slice(0, 3).map(([c, sheets]) => {
      const id = s => `${c.guid} ${s.id}`, picked = sheets.filter(s => !leftOut.has(id(s))), rest = sheets.filter(s => leftOut.has(id(s)));
      const save = () => act("new", async () => { if (picked.length) await saveInSheets(picked, c, true); if (rest.length) await saveInSheets(rest, c, false); }, picked.length ? `${fullName(c)} is in.` : `${fullName(c)} stays out.`);
      return h("div", { class: "note" }, crest(c, "xs"), h("div", { class: "grow stack", style: { gap: "8px" } }, h("span", {}, `${fullName(c)} isn't in ${sheets.length > 1 ? "these sheets" : sheets[0].name} yet.`),
        sheets.length > 1 && h("div", { class: "pickers" }, sheets.map(s => h("button", { class: "pick", id: `new-${id(s)}`, style: classStyle(c), "aria-pressed": String(!leftOut.has(id(s))),
          onclick: () => { leftOut.has(id(s)) ? leftOut.delete(id(s)) : leftOut.add(id(s)); render(); } }, svg("sheet", true), s.name)))),
        sheets.length === 1 && button("Leave out", () => { leftOut.add(id(sheets[0])); act("new", () => saveInSheets(sheets, c, false)); }, { kind: "quiet", disabled: busy }),
        button(sheets.length === 1 ? "Add" : picked.length ? `Add to ${picked.length}` : "Leave out", save, { kind: "main", disabled: busy }));
    });
}
const leftOut = new Set();
// Sheets that were clicked on a character's page, and don't count before Apply.
let picked = null;
function sheetPicks(c) {
  if (!state.shares.length) return null;
  const chosen = picked?.guid === c.guid ? picked.sheets : new Map();
  const click = s => {
    chosen.has(s.id) ? chosen.delete(s.id) : chosen.set(s.id, !inSheet(s, c));
    picked = { guid: c.guid, sheets: chosen };
    render();
  };
  const changed = yes => state.shares.filter(s => chosen.get(s.id) === yes && inSheet(s, c) !== yes), into = changed(true), out = changed(false), names = sheets => list(sheets.map(s => s.name));
  const apply = () => act("pick", async () => {
    if (into.length) await saveInSheets(into, c, true);
    if (out.length) await saveInSheets(out, c, false);
    picked = null;
  }, `${fullName(c)}: sheets updated.`);
  return h("div", { class: "stack", style: { gap: "10px" } },
    h("div", { class: "row" }, h("span", { class: "stamp" }, "In your sheets"), h("div", { class: "pickers" }, state.shares.map(s => {
      const on = chosen.get(s.id) ?? inSheet(s, c);
      return h("button", { class: "pick", id: `in-${s.id}`, style: classStyle(c), "aria-pressed": String(on), disabled: !!busy, title: on ? "Take out of this sheet" : toDraft(s).on.has(c.account) ? "Add to this sheet" : "Add to this sheet. Nobody else on this WoW account is in it",
        onclick: () => click(s) }, svg("sheet", true), s.name);
    }))),
    into.length + out.length > 0 && h("div", { class: "note" }, h("div", { class: "grow" }, h("b", {}, "Not applied yet"),
      h("p", { class: "dim small" }, [into.length && `Adds ${fullName(c)} to ${names(into)}.`, out.length && `Takes ${fullName(c)} out of ${names(out)}.`].filter(Boolean).join(" "))),
      button("Cancel", () => { picked = null; render(); }, { kind: "quiet", disabled: busy }), button("Apply", apply, { kind: "main", id: "apply-sheets", disabled: busy })));
}
// Long lists, so that even among many thousands of sheets hardly any two share a name.
const CUTE = "Airy Amused Baffled Baggy Balmy Bashful Beaming Blinking Blushing Bold Bouncy Brave Breezy Bright Brisk Bubbly Bumbling Bumpy Burping Bustling Buttered Buttery Buzzing Candied Caring Carefree Chatty Cheeky Cheerful Cheery Cheesy Chilly Chipper Chirpy Chummy Clever Clumsy Cozy Crafty Creaky Crinkly Crispy Crumbly Crunchy Cuddly Curious Curly Dainty Dancing Dapper Daring Daydreaming Dazzled Dizzy Doodling Dozy Dreamy Drowsy Dusty Eager Earnest Electric Elegant Fancy Fearless Feisty Festive Fidgety Fizzy Flappy Fluffy Flying Foamy Forgetful Freckled Friendly Frilly Frisky Frosted Fuzzy Gallant Gentle Giddy Giggling Glazed Gleeful Glittery Glowing Goofy Graceful Grinning Groovy Grumpy Happy Hasty Heroic Hiccuping Honking Hopeful Hopping Humble Humming Hungry Itchy Jaunty Jazzy Jiggly Jingling Jolly Jovial Joyful Juggling Jumpy Kindly Knitted Lanky Laughing Leaping Lively Loopy Lucky Lumpy Marching Mellow Merry Mighty Minty Mischievous Modest Mumbling Musical Napping Nibbling Nifty Nimble Nosy Oversized Patient Peckish Peppy Perky Pillowy Playful Plucky Plump Pocketsize Polite Prancing Proud Puffy Puzzled Quacking Quaint Quick Quiet Quirky Rambling Roaming Roasted Rolling Rosy Rowdy Rustling Salty Sassy Scruffy Shaggy Shiny Shy Silly Singing Skipping Sleepy Slippery Smiling Snazzy Sneaky Sneezing Snoring Snug Snuggly Soggy Sparkly Speedy Spinning Spotted Springy Squeaky Squishy Steamy Sticky Striped Sugary Sunny Surprised Swift Tickled Tidy Tiny Tiptoeing Toasty Tumbling Twinkly Twirling Upbeat Velvety Waddling Wandering Warm Whimsical Whispering Whistling Wiggly Winking Witty Wobbly Wondering Woolly Yawning Yodeling Zany Zesty Zigzag Zippy".split(" ");
// From the game, without playable races, where they start, or class pets: those could pass for a hint about someone's characters.
const AZEROTH = "Arcanite Azshara Basilisk Blackrock Bloodpetal Chimaera Crocolisk Darkmoon Deadmines Defias Devilsaur Dragonling Drake Dryad Felboar Felcloth Felwood Flamewaker Frostsaber Furbolg Gadgetzan Ghoul Gnoll Gryphon Harpy Hearthstone Hippogryph Hogger Kobold Kodo Lasher Mageweave Makrura Maraudon Mechanostrider Mithril Mooncloth Moonglade Moonkin Murloc Naga Nightsaber Ogre Onyxia Owlbeast Peon Plainstrider Quilboar Ragnaros Ragefire Runecloth Satyr Scholomance Silithid Silithus Stranglethorn Stratholme Tallstrider Tanaris Thorium Timbermaw Treant Trogg Uldaman Westfall Whelpling Winterspring Wisp Wyvern Zeppelin Zhevra Alterac Arathi Ashenvale Azeroth Barrens Desolace Duskwood Dustwallow Everlook Feralas Kalimdor Redridge Ratchet".split(" ");
const SILLY = "Accordion Acorn Anchovy Apron Bagel Banjo Bathtub Beanbag Beanie Beet Biscuit Blanket Blueberry Bobble Bonbon Bonnet Bookmark Boots Bowtie Broccoli Brownie Bubble Bucket Burrito Button Cabbage Cactus Candle Cannoli Caramel Carrot Cashew Casserole Cauliflower Cheesecake Cherry Chestnut Chowder Churro Cinnamon Clog Coconut Cookie Cracker Cranberry Crayon Croissant Crouton Crumpet Cucumber Cupcake Custard Donut Doodle Doorbell Dumpling Eggplant Falafel Fiddle Flapjack Fondue Fritter Fudge Galoshes Garlic Gherkin Gingerbread Gnocchi Granola Gravy Gumdrop Hammock Hazelnut Honeycomb Hotcake Icicle Jam Jellybean Kazoo Ketchup Kettle Kumquat Ladle Lasagna Lemonade Licorice Lollipop Macaron Macaroni Mango Maraca Marble Marmalade Marshmallow Meatball Meringue Milkshake Mitten Mop Muffin Mushroom Mustard Nacho Napkin Noodle Nougat Nugget Nutmeg Oatmeal Olive Omelet Onion Origami Pajamas Pancake Papaya Parsnip Pastry Peanut Pebble Pepper Piccolo Pickle Pie Pillow Pineapple Pinecone Pistachio Pizza Plum Popcorn Popsicle Porridge Potato Pretzel Pudding Puddle Pumpkin Puppet Puzzle Quiche Quilt Radish Raisin Raspberry Ravioli Relish Rhubarb Risotto Rutabaga Sandwich Sauce Scarf Scone Shortcake Slipper Smoothie Snack Snowball Sock Sombrero Sorbet Souffle Soup Spaghetti Spatula Spoon Sprinkle Sprout Squash Strudel Suspenders Sweater Syrup Taco Taffy Tambourine Tapioca Tartlet Teacup Teapot Toast Toffee Tortilla Trampoline Trombone Trousers Truffle Tuba Turnip Ukulele Umbrella Waffle Walnut Whisk Wonton Xylophone Yogurt Yoyo Zucchini".split(" ");
/** Ends a suggested name with a codeword, so not everyone's sheet has the same one. It is
 * picked at random: friends see it, and it must not say anything about the characters. */
function withCodeword(name) {
  const any = words => words[Math.floor(Math.random() * words.length)], taken = state.shares.map(s => s.name).join("\n");
  let codeword;
  for (let tries = 0; tries < 50 && (!codeword || taken.includes(codeword)); tries++) {
    const first = any(CUTE);
    codeword = `${first} ${any(CUTE.filter(word => word !== first))} ${any(AZEROTH)} ${any(SILLY)}`;
  }
  return `${name} - ${codeword}`;
}
const TEMPLATES = [
  ["lock", "Just for me", "Every character with everything on it.", () => newDraft(withCodeword("My characters"), PARTS.map(([key]) => key), state.accounts.map(a => a.id), { accountNames: manyAccounts(), newCharacters: true, newAccounts: true })],
  ["professions", "What I can craft", "Professions and recipes, for friends or a guild.", () => newDraft(withCodeword("What I can craft"), ["professions", "recipes"], firstAccount())],
  ["share", "Your own mix", "Start with names and levels, then add what you like.", () => newDraft(withCodeword("My characters"), [], firstAccount())],
];
/** With several accounts, a sheet for others starts with none, so none is ever shared by accident. */
const firstAccount = () => manyAccounts() ? [] : state.accounts.map(a => a.id);

// ---- sheets
let copied = null;
const steps = all => h("div", { class: "todo" }, all.map((text, at) => h("div", {}, h("b", {}, at + 1), h("span", {}, text))));
const sheetLink = s => `https://docs.google.com/spreadsheets/d/${s.sheetId}/edit`;
async function copyLink(s) {
  try {
    await navigator.clipboard.writeText(sheetLink(s));
    // Only for an own sheet: it still has to be shared.
    if (s.id) copied = s.id;
    toast("Link copied.");
    render();
  } catch { toast("Couldn't copy the link. Open the sheet and copy it from the address bar.", true); }
}
function sheetsPage() {
  if (draft) return editor();
  const shares = state.shares, published = shares.filter(s => s.sheetId && !s.gone);
  if (!state.signedIn && !shares.length) return h("div", { class: "page" }, heading("Sheets"), h("div", { class: "panel empty" }, svg("sheet"),
    h("h2", {}, "Put your characters in a Google Sheet"),
    h("p", {}, "You choose what each sheet shows and who can open it. The app makes the sheet and keeps it up to date. It can only see sheets it made, or that you picked."),
    state.googleReady ? signInButton() : h("p", {}, NO_GOOGLE)));
  const updateAll = () => act("all", async () => {
    const failed = [];
    for (const s of published) await invoke("publish", { id: s.id }).catch(() => failed.push(s.name));
    if (failed.length) throw `Couldn't update ${list(failed)}.`;
  }, "Every sheet is up to date.");
  return h("div", { class: "page" },
    heading("Sheets", "Google Sheets with your characters. Each one shows only what you choose for it.",
      published.length > 1 && button(busy === "all" ? "Updating…" : "Update all", updateAll, { icon: "refresh", disabled: busy || !state.signedIn })),
    !state.signedIn && h("div", { class: "note" }, svg("warn"), h("span", { class: "grow" }, "You're signed out of Google, so your sheets aren't being updated."), state.googleReady && signInButton()),
    newInSheets(),
    shares.map(sheetCard),
    h("section", { class: "stack" }, h("h2", {}, shares.length ? "Make another" : "Make your first sheet"),
      state.data.characters.length ? h("div", { class: "templates" }, TEMPLATES.map(([icon, title, text, make]) =>
        h("button", { class: "template", onclick: () => { draft = make(); render(); document.getElementById("main").scrollTop = 0; } }, svg(icon), h("h2", {}, title), h("p", {}, text)))) : noCharacters()));
}
// The sheet that someone is about to delete.
let deleting = null;
const ask = id => { deleting = id; render(); document.getElementById("delete-sheet")?.scrollIntoView({ block: "nearest" }); };
const removeHere = (s, done) => act(s.id, () => invoke("remove_share", { id: s.id }).then(() => { deleting = null; }), done);
/** Asks first: friends lose the sheet at once. */
function confirmDelete(s) {
  const remove = () => act(s.id, async () => {
    const open = await invoke("delete_share", { id: s.id });
    deleting = null;
    if (open) throw `${s.name} is in your Google Drive's trash, but some people can still open it, maybe through a shared folder. Empty the trash to end that.`;
  }, s.sheetId ? `${s.name} is in your Google Drive's trash.` : `${s.name} is deleted.`);
  return h("div", { class: "note", id: "delete-sheet" }, svg("trash"), h("div", { class: "grow stack", style: { gap: "10px" } },
    h("div", {}, h("b", {}, `Delete ${s.name}?`), h("p", { class: "dim small" }, s.sheetId
      ? "Everyone you shared it with loses access right away. It goes to your Google Drive's trash, where you can get it back for 30 days. You'd have to share it again."
      : "It isn't in Google yet, so only your choices for it are lost."),
      h("p", { class: "dim small" }, "Sharing in the game goes on, except with friends who get the same as this sheet there. They get nothing until you choose again."),
      s.sheetId && !state.signedIn && h("p", { class: "small error" }, "Sign in to Google to delete it there.")),
    h("div", { class: "row tight" }, button(busy === s.id ? "Deleting…" : "Delete sheet", remove, { kind: "main", disabled: busy || s.sheetId && !state.signedIn }),
      s.sheetId && button("Keep it in Google, only remove it here", () => removeHere(s, "Removed here. The sheet is still in your Google Drive, and people you shared it with can still open it."), { disabled: busy }),
      button("Cancel", () => { deleting = null; render(); }, { kind: "quiet", disabled: busy }))));
}
/** A sheet that was deleted in Google: make it again, or remove it here too. */
function goneNote(s) {
  const trashed = s.gone === "trashed";
  return h("div", { class: "note" }, svg("warn"), h("div", { class: "grow stack", style: { gap: "10px" } },
    h("div", {}, h("b", {}, trashed ? "You deleted this sheet in Google" : "Google can't find this sheet"), h("p", { class: "dim small" }, trashed
      ? "It's in your Google Drive's trash. Put it back there and updates go on. Until the trash is emptied, people you shared it with can still open it."
      : "It was deleted for good, or it belongs to another Google account than the one you're signed in with."),
      h("p", { class: "dim small" }, "If you create it again, it keeps your choices but gets a new link, so you have to share it again.")),
    h("div", { class: "row tight" }, button(busy === s.id ? "Creating…" : "Create it again", () => act(s.id, () => invoke("recreate_share", { id: s.id }), `${s.name} is ready. Share the new link with your friends.`), { kind: "main", disabled: busy || !state.signedIn }),
      button("Remove it here too", () => removeHere(s, `Removed ${s.name}.`), { icon: "trash", disabled: busy }),
      trashed && button("Open the trash", () => invoke("open_trash").catch(e => toast(String(e), true)), { kind: "quiet", icon: "open" }))));
}
function sheetCard(s) {
  const d = toDraft(s), chosen = state.data.characters.filter(c => d.on.has(c.account) && !d.skip.has(c.guid)), error = state.shareErrors[s.id];
  const names = state.accounts.filter(a => d.on.has(a.id)).map(a => a.name);
  const parts = PARTS.map(([key]) => key).filter(key => d.differ ? names.length && state.accounts.some(a => d.on.has(a.id) && (d.own[a.id] || d.parts).has(key)) : d.parts.has(key));
  const status = s.gone ? ["warn", "Deleted in Google"] : error ? ["bad", error] : !s.sheetId ? ["warn", "Not in Google yet"] : [s.auto && state.signedIn ? "good" : "", `Updated ${ago(s.publishedAt)}${s.auto ? "" : ". Only updates when you ask"}`];
  return h("section", { class: "panel stack" },
    h("div", { class: "row" }, h("div", { class: "grow" }, h("h2", { style: { "font-size": "18px" } }, s.name), h("div", { class: `row tight small ${error && !s.gone ? "error" : "dim"}` }, h("span", { class: `dot ${status[0]}` }), status[1])),
      s.gone ? [] : s.sheetId ? [button("Open", () => invoke("open_sheet", { id: s.id }).catch(e => toast(String(e), true)), { kind: "main", icon: "open" }), button("Copy link", () => copyLink(s), { icon: "link" })]
        : button(busy === s.id ? "Creating…" : "Create in Google", () => act(s.id, () => invoke("publish", { id: s.id }), `${s.name} is ready.`), { kind: "main", disabled: busy || !state.signedIn }),
      !s.gone && button("Edit", () => { draft = toDraft(s); render(); }, { icon: "edit" }),
      s.sheetId && !s.gone && button("", () => act(s.id, () => invoke("publish", { id: s.id }), `${s.name} is up to date.`), { kind: "quiet square", icon: "refresh", title: "Update now", disabled: busy || !state.signedIn }),
      !s.gone && button("", () => ask(s.id), { kind: "quiet square danger", icon: "trash", title: "Delete this sheet", disabled: busy })),
    s.gone ? goneNote(s) : deleting === s.id && confirmDelete(s),
    h("div", { class: "row", style: { gap: "14px" } }, h("div", { class: "row tight" }, chosen.slice(0, 8).map(c => crest(c, "xs"))),
      h("span", { class: "dim small" }, [plural(chosen.length, "character"), manyAccounts() && (names.length === state.accounts.length ? "all WoW accounts" : list(names))].filter(Boolean).join(", "))),
    partChips(parts),
    d.differ && h("p", { class: "faint small" }, "Some accounts share less than others."),
    copied === s.id && !s.gone && h("div", { class: "note" }, svg("share"), h("div", { class: "grow" }, h("b", {}, "The link alone doesn't let anyone in"),
      steps(["Press Open, then Share at the top right in Google.", "Add the Google address your friend uses in this app. Viewer is enough.", "Send them the link."])),
      button("", () => { copied = null; render(); }, { kind: "quiet square small", icon: "close", title: "Close" })));
}

let previews = [], previewTab = 0, previewTimer, previewFor = "";
/** Asks the app for exactly what it would publish. */
function askPreview() {
  const share = toShare(draft), key = JSON.stringify(share);
  if (key === previewFor) return;
  previewFor = key;
  clearTimeout(previewTimer);
  previewTimer = setTimeout(async () => {
    const tabs = await invoke("preview", { share }).catch(() => []);
    if (previewFor !== key) return;
    const open = previews[previewTab]?.title;
    previews = tabs || [];
    previewTab = Math.max(0, previews.findIndex(t => t.title === open));
    document.getElementById("paper")?.replaceWith(paper());
  }, 60);
}
/** A tab with pictures, at the size that fits the preview. */
function canvasView(c) {
  const ends = sizes => sizes.reduce((all, size) => [...all, all.at(-1) + size], [0]);
  const [x, y] = [ends(c.columns), ends(c.rows)], color = n => "#" + n.toString(16).padStart(6, "0"), side = ["flex-start", "center", "flex-end"];
  const scale = 440 / x.at(-1);
  // Drawn larger than its place, which cuts off the edges, as in the sheet.
  const whole = picture => { picture?.classList.add("whole"); return picture; };
  const inside = ({ content, color: ink }) => content.picture ? image(content.picture)
    : content.figure ? whole(image(content.figure)) : content.level ? [[content.level[0], color(ink)], [content.level[1], "#8b4df0"], [20 - content.level[0] - content.level[1], "#3a3d42"]].map(([count, tone]) => h("span", { style: { color: tone } }, "■".repeat(count))).concat(content.level[2] > 0 ? h("span", { style: { color: "#8b4df0", "white-space": "pre" } }, `  +${content.level[2]}%`) : [])
    : content.bar !== undefined
    ? [h("span", {}, "■".repeat(content.bar)), h("span", { style: { color: "#3a3d42" } }, "■".repeat(20 - content.bar))]
    : content.colored ? h("span", { style: { "white-space": "pre" } }, content.colored.map(([text, ink]) => h("span", { style: { color: color(ink) } }, text))) : content.text;
  return h("div", { style: { height: `${y.at(-1) * scale}px`, overflow: "hidden", background: "#121314" } },
    h("div", { class: "canvas", style: { width: `${x.at(-1)}px`, transform: `scale(${scale})`, "transform-origin": "0 0" } }, c.spots.map(s => h("div", { title: s.note, style: {
      left: `${x[s.column]}px`, top: `${y[s.row]}px`, width: `${x[s.column + s.columns] - x[s.column]}px`, height: `${y[s.row + s.rows] - y[s.row]}px`,
      ...(s.fill !== null && { background: color(s.fill) }), ...(s.underline !== null && { "border-bottom": `2px solid ${color(s.underline)}` }),
      color: color(s.color), font: `${s.bold ? 650 : 400} ${s.size * 4 / 3}px/1.2 ${s.display ? "Marcellus" : "Figtree"}`, "justify-content": side[s.across], "align-items": side[s.down],
    } }, s.content !== "fill" && inside(s))),
      (c.graphs || []).map(g => h("div", { style: { left: `${x[g.column]}px`, top: `${y[g.row]}px`, width: `${g.width}px`, height: `${g.height}px` } }, sheetChart(g)))));
}
function paper() {
  const t = previews[previewTab];
  const show = c => Array.isArray(c) ? c[0] : typeof c === "number" ? c.toLocaleString(undefined, { maximumFractionDigits: 2 }) : c;
  return h("div", { class: "paper", id: "paper" }, h("header", {}, svg("sheet"), h("span", { class: "cut" }, draft.title || draft.name.trim() || "Untitled sheet")),
    h("div", { class: "grid", tabindex: "0", "aria-label": "Preview" }, t?.canvas ? canvasView(t.canvas) : t && h("table", {}, h("thead", {}, h("tr", {}, t.header.map(label => h("th", {}, label)))),
      h("tbody", {}, t.rows.map(r => h("tr", {}, r.map(c => h("td", { style: Array.isArray(c) ? { "font-weight": "600" } : {}, class: typeof c === "number" && "number" }, show(c))))),
        t.total > t.rows.length && h("tr", {}, h("td", { colspan: t.header.length, style: { color: "#5f6368" } }, `and ${(t.total - t.rows.length).toLocaleString()} more rows`))))),
    h("div", { class: "sheets", role: "tablist" }, previews.map((p, i) => h("button", { role: "tab", "aria-selected": String(i === previewTab), onclick: () => { previewTab = i; document.getElementById("paper").replaceWith(paper()); } }, p.title))));
}
function editor() {
  const d = draft, many = manyAccounts(), on = state.accounts.filter(a => d.on.has(a.id));
  const flip = (set, key, yes) => { yes ? set.add(key) : set.delete(key); render(); };
  const chosen = state.data.characters.filter(c => d.on.has(c.account) && !d.skip.has(c.guid));
  const picks = a => h("div", { class: "pickers" }, state.data.characters.filter(c => c.account === a.id).map(c =>
    h("button", { class: "pick", id: `pick-${c.guid}`, style: classStyle(c), "aria-pressed": String(!d.skip.has(c.guid)), onclick: () => flip(d.skip, c.guid, !d.skip.has(c.guid)) }, crest(c, "xs"), fullName(c))));
  const save = () => act("save", async () => {
    if (!d.name.trim()) throw "Give the sheet a name.";
    if (!d.on.size) throw "Turn on at least one WoW account.";
    if (!chosen.length) throw "Choose at least one character.";
    const several = d.separate && !d.id && on.length > 1;
    const sheets = several ? on.map(a => ({ ...toShare(d, a.id), name: `${d.name.trim()} (${a.name})`, title: d.name.trim() })) : [toShare(d)];
    const seen = state.data.characters.map(c => c.guid);
    sheets.forEach(share => { share.known = seen; });
    const ids = [];
    for (const share of sheets) ids.push(await invoke("save_share", { share }));
    draft = null;
    // Publishing right away also takes out anything that was just turned off.
    if (state.signedIn) for (const id of ids) await invoke("publish", { id });
  }, state.signedIn ? "The sheet is up to date." : "Saved. Sign in to Google to create it.");
  askPreview();
  // An existing sheet only changes with Apply, and only when something is different.
  const before = d.id && state.shares.find(s => s.id === d.id), same = before && JSON.stringify(toShare(d)) === JSON.stringify(toShare(toDraft(before)));
  const showing = share => PARTS.filter(([key]) => share[key] || Object.values(share.own).some(parts => parts.includes(key))).map(([, label]) => lower(label));
  const now = before && !same && showing(toShare(d)), then = before && showing(toShare(toDraft(before)));
  const more = now && now.filter(l => !then.includes(l)), less = now && then.filter(l => !now.includes(l));

  const own = a => d.own[a.id] ||= new Set(d.parts);
  // Legacy counts for a whole Battle.net account, so with it the sheet can say more than who is in it.
  const tells = a => ["legacy", "challenges"].some(key => (d.differ ? own(a) : d.parts).has(key));
  const characters = h("section", { class: "panel stack" }, h("h2", {}, "Who's in it"),
    many ? state.accounts.map(a => h("div", { class: "stack", style: { gap: "10px" } },
      h("label", { class: "row nowrap", style: { cursor: "pointer" } }, h("div", { class: "grow" }, h("h3", {}, a.name), !a.used && h("p", { class: "faint small" }, "Turned off in Settings")), toggle(`account-${a.id}`, d.on.has(a.id), yes => flip(d.on, a.id, yes), `Include ${a.name}`)),
      d.on.has(a.id) && picks(a))) : state.accounts.map(picks),
    h("div", {}, option("new-characters", null, "Add new characters by themselves", "Otherwise the app asks about each new one.", d.newCharacters, yes => { d.newCharacters = yes; render(); }),
      many && on.length === state.accounts.length && d.newCharacters && option("new-accounts", null, "Add new WoW accounts too", "If you ever play on another account, it joins this sheet.", d.newAccounts, yes => { d.newAccounts = yes; render(); }),
      on.length > 1 && option("account-names", null, "Show which account each character is on", "Uses the names you gave your accounts.", d.accountNames, yes => { d.accountNames = yes; render(); }),
      on.length > 1 && !d.id && option("separate", null, "Make one sheet per account", "In Google they all get the same name, so none gives away the others.", d.separate, yes => { d.separate = yes; render(); })),
    many && on.length > 0 && on.length < state.accounts.length && !on.some(tells) && h("p", { class: "row tight small ok nowrap" }, svg("check", true), "Nothing in this sheet shows that you have another WoW account."));

  const parts = h("section", { class: "panel stack" },
    h("div", { class: "row" }, h("h2", { class: "grow" }, "What it shows"), on.length > 1 && h("div", { class: "seg" },
      h("button", { id: "same", "aria-pressed": String(!d.differ), onclick: () => { d.differ = false; render(); } }, "Same for all"),
      h("button", { id: "differ", "aria-pressed": String(d.differ), onclick: () => { d.differ = true; render(); } }, "Per account"))),
    h("p", { class: "dim small" }, "Names, levels, race, class, faction and guild are always there."),
    d.differ && on.length > 1
      ? [h("table", { class: "matrix" }, h("thead", {}, h("tr", {}, h("th", {}), on.map(a => h("th", {}, a.name)))),
        h("tbody", {}, PARTS.map(([key, label]) => h("tr", {}, h("td", {}, h("div", { class: "row nowrap" }, svg(key), label)), on.map(a => h("td", {}, toggle(`${key}-${a.id}`, own(a).has(key) && !lacks(key, own(a)), yes => flip(own(a), key, yes), `${label} for ${a.name}`, lacks(key, own(a))))))))),
        PARTS.filter(([key]) => on.some(a => withNeeds(own(a)).has(key))).map(([key]) => partNote(key))]
      : h("div", {}, PARTS.map(([key, label, help]) => [option(`part-${key}`, key, label, lacks(key, d.parts) ? `${help}. Needs Gold.` : help, withNeeds(d.parts).has(key), yes => flip(d.parts, key, yes), lacks(key, d.parts)), withNeeds(d.parts).has(key) && partNote(key)])));

  return h("div", { class: "page" },
    h("header", { class: "row" }, button("", () => { draft = null; render(); }, { kind: "quiet square", icon: "left", title: "Back to sheets" }), h("h1", { class: "grow" }, d.id ? "Edit sheet" : "New sheet"),
      button("Cancel", () => { draft = null; render(); }, { kind: "quiet" }),
      button(busy === "save" ? "Saving…" : d.id ? "Apply" : !state.signedIn ? "Save" : d.separate && on.length > 1 ? `Create ${on.length} sheets` : "Create sheet", save, { kind: "main", disabled: busy || same, id: "save" })),
    h("div", { class: "editor" },
      h("div", { class: "stack" },
        h("section", { class: "panel stack" }, h("label", { class: "field" }, h("span", {}, "Name"), h("input", { type: "text", class: "text", id: "sheet-name", value: d.name, maxlength: 100, placeholder: "For example: Raid gear",
          oninput: e => { d.name = e.target.value; document.querySelector("#paper header span").textContent = d.title || d.name.trim() || "Untitled sheet"; } })),
          d.sheetId && h("p", { class: "faint small" }, "This changes the name here. To rename the file itself, open it in Google.")),
        characters, parts,
        h("section", { class: "panel" }, option("auto", null, "Keep it up to date", "Updates the sheet when the game saves something new.", d.auto, yes => { d.auto = yes; render(); })),
        d.sheetId && h("p", { class: "faint small" }, "What you turn off is removed from the sheet. People who can edit it can still find it in Google's version history. To take the whole sheet back from one person, open it in Google, press Share and remove them. To take it back from everyone, delete it."),
        d.id && h("div", {}, button("Delete this sheet", () => { draft = null; ask(d.id); }, { kind: "quiet danger", icon: "trash", disabled: busy }))),
      h("div", { class: "stack" }, h("div", { class: "row" }, h("h2", { class: "grow" }, "What people will see")), paper(),
        h("p", { class: "faint small" }, "New sheets are private. To share one, open it in Google, press Share and add your friend's Google address. Then send them the link."))),
    now && h("div", { class: "note pending" }, h("div", { class: "grow" }, h("b", {}, "Not applied yet"), h("p", { class: "dim small" },
      [more.length > 0 && `People with this sheet will also see ${list(more)}.`, less.length > 0 && `It no longer shows ${list(less)}.`, !more.length && !less.length && "The sheet changes when you press Apply."].filter(Boolean).join(" "))),
      button("Cancel", () => { draft = null; render(); }, { kind: "quiet", disabled: busy }), button(busy === "save" ? "Saving…" : "Apply", save, { kind: "main", id: "apply", disabled: busy })));
}

// ---- friends
let nothingChosen = false, link = "", friendName = "", adding = false, findFriend = "", sheetFor = null;
const EVERY = [[5, "Every 5 minutes"], [15, "Every 15 minutes"], [30, "Every 30 minutes"], [60, "Every hour"], [360, "Every 6 hours"], [0, "Only when I ask"]];
function friendsPage() {
  const names = [...new Set([...state.friends, ...state.liveFriends].map(f => f.name))].sort((a, b) => a.localeCompare(b));
  const refreshAll = () => act("refresh", () => invoke("refresh_friends"), "Everything is up to date.");
  return h("div", { class: "page" },
    heading("Friends", "See your friends' characters next to your own, and search theirs too.",
      state.friends.length > 0 && button(busy === "refresh" ? "Refreshing…" : "Refresh sheets", refreshAll, { icon: "refresh", disabled: busy || !state.signedIn }),
      names.length > 0 && !adding && button("Add a friend", () => { adding = true; nothingChosen = false; sheetFor = null; link = ""; render(); document.getElementById("friend-name")?.focus(); }, { kind: "main", icon: "plus" })),
    !state.signedIn && state.friends.length > 0 && h("div", { class: "note" }, svg("warn"), h("span", { class: "grow" }, "You're signed out of Google, so friends' sheets aren't being refreshed."), state.googleReady && signInButton()),
    (adding || !names.length) && addFriend(names),
    names.length > 8 && h("label", { class: "field" }, h("input", { type: "search", class: "text", id: "find-friend", value: findFriend, placeholder: `Find one of ${names.length} friends`, "aria-label": "Find a friend", oninput: e => { findFriend = e.target.value; render(); } })),
    (names.length > 8 ? names.filter(name => [name, ...people().filter(e => e.src.person === `friend:${name}`).map(e => fullName(e.c))].join("\n").toLowerCase().includes(findFriend.trim().toLowerCase())) : names).map(friendCard),
    state.friends.length > 0 && h("div", { class: "row small dim" }, "Check friends' sheets", h("select", { id: "every", "aria-label": "How often friends' sheets are checked", onchange: e => act("every", () => invoke("set_friend_minutes", { minutes: Number(e.target.value) })) },
      EVERY.map(([minutes, text]) => h("option", { value: minutes, selected: state.friendMinutes === minutes }, text)))));
}
/** Adds a friend's sheet. With the name of a friend who is here already, it joins them. */
const addSheet = typed => act("friend", async () => {
  const wanted = typed.trim(), same = f => f.name.toLowerCase() === wanted.toLowerCase();
  const game = wanted && state.liveFriends.find(same), known = game || (wanted && state.friends.find(same));
  let look;
  try {
    look = await invoke("add_friend", { link, name: known ? known.name : wanted, inGame: game ? game.added : null });
  } catch (e) {
    // It takes more than a toast to say what to do about this.
    nothingChosen = e === "No sheet was chosen.";
    throw e;
  }
  nothingChosen = false;
  link = friendName = "";
  adding = false;
  sheetFor = null;
  // It's here, but may be from someone else: its card asks.
  if (look) throw look;
}, "Added. It refreshes by itself from now on.");
/** A sheet that may be from someone else than the friend it was added for. */
function whoseSheet(f, games) {
  const { other, characters } = f.doubt, who = characters.length > 4 ? `${characters.slice(0, 3).join(", ")} and ${characters.length - 3} more` : characters.length ? list(characters) : "nobody";
  const keep = () => act("whose", () => invoke("keep_sheet", { id: f.id }), `It stays with ${f.name}.`);
  return h("div", { class: "note" }, svg("warn"), h("div", { class: "grow stack", style: { gap: "10px" } },
    h("div", {}, h("b", {}, other ? `This looks like ${other}'s sheet, not ${f.name}'s` : `Is this really ${f.name}'s sheet?`),
      h("p", { class: "dim small" }, other ? `${who} ${characters.length === 1 ? "is" : "are"} in it. Nothing from it is used, here or in the game, until you choose.`
        : `${who} ${characters.length === 1 ? "is" : "are"} in it. Nothing shows that it's from the same person as ${games.length ? `${games[0].added} in the game, so it doesn't confirm them there until you say yes` : "the other sheet"}. If it isn't, remove it.`)),
    h("div", { class: "row tight" }, other && button(`Move it to ${other}`, () => act("whose", () => invoke("move_sheet", { id: f.id }), `Moved to ${other}.`), { kind: "main", disabled: busy }),
      button(other ? `It's really ${f.name}'s` : `Yes, it's ${f.name}'s`, keep, { kind: other ? "" : "main", disabled: busy }))));
}
const linkField = id => h("label", { class: "field" }, h("span", {}, "Link to their sheet"), h("input", { type: "text", class: "text", id, value: link, placeholder: "Leave empty to look through your Drive", oninput: e => { link = e.target.value; } }));
const continueButton = add => busy === "friend" ? inBrowser() : button("Continue in Google", () => { nothingChosen = false; add(); }, { kind: "main", disabled: busy });
const theirSteps = name => steps([`${name} opens their sheet in Google, presses Share and adds the Google address you use in this app.`, "They send you the link, and you paste it here.", "In Google's window, choose that same account and confirm the sheet."]);
/** Google's window is empty when the account can't see the sheet, and doesn't say why. */
const emptyWindow = () => nothingChosen && h("div", { class: "note" }, svg("warn"), h("div", { class: "grow" }, h("b", {}, "Was Google's window empty?"),
  h("p", { class: "dim small" }, "Then Google found no sheet that the account you chose can open. Open their link in your browser, with the account you use here:"),
  h("ul", { class: "dim small" }, h("li", {}, "If Google says you need access, your friend still has to share it with that account."),
    h("li", {}, "If you can see the sheet, try again here. Still empty? Clear the link, continue, and look for the sheet in your Drive."))),
  link.trim() && button("Open their link", () => invoke("open_link", { link }).catch(e => toast(String(e), true)), { icon: "open" }));
const CONFIRM = "Google asks you to confirm the sheet. The app can only open sheets you confirm.";
/** The way a friend doesn't use yet, on their own card. */
function otherWay(name, sheets, games) {
  if (!games.length) return h("div", {}, svg("live"), h("div", {}, "In the game ", h("span", { class: "dim small" }, "Not yet. Click the gold card on the minimap, choose Sharing and add their character. They add yours.")));
  if (sheets.length || !state.googleReady || games.every(f => f.own)) return false;
  const open = sheetFor === name, show = on => () => { sheetFor = on ? name : null; link = ""; nothingChosen = false; adding = false; render(); if (on) document.getElementById("their-link")?.focus(); };
  return [h("div", {}, svg("sheet"), h("div", {}, "Google Sheet ", h("span", { class: "dim small" }, "Not yet. With one you also get updates while you're not both playing.")),
    button(open ? "Cancel" : "Add their sheet", show(!open), { kind: open ? "quiet small" : "small", icon: open ? undefined : "plus", disabled: busy })),
  open && h("div", { class: "their-sheet" }, theirSteps(name),
    state.signedIn ? [linkField("their-link"), emptyWindow(), h("div", { class: "row" }, continueButton(() => addSheet(name)), h("span", { class: "faint small grow" }, CONFIRM))] : h("div", {}, signInButton()))];
}
function addFriend(names) {
  return h("div", { class: "two" },
    h("section", { class: "panel" }, h("div", { class: "row" }, svg("live"), h("h2", {}, "Live, in the game")),
      h("p", { class: "dim" }, "Best if you play at the same time. Changes arrive within seconds, and neither of you needs Google."),
      h("div", { class: "todo" }, [["1", "In the game, click the gold card on the minimap and choose Sharing."], ["2", "Add your friend's character name. They add yours."], ["3", "Their characters show up in the game, and here after you log out."]].map(([n, text]) => h("div", {}, h("b", {}, n), text)))),
    h("section", { class: "panel" }, h("div", { class: "row" }, svg("sheet"), h("h2", { class: "grow" }, "With a Google Sheet"), adding && names.length > 0 && button("", () => { adding = false; render(); }, { kind: "quiet square small", icon: "close", title: "Close" })),
      h("p", { class: "dim" }, "Works any time, also when you're not both playing."), theirSteps("Your friend"),
      !state.googleReady ? h("p", { class: "dim" }, NO_GOOGLE) : !state.signedIn ? h("div", {}, signInButton()) : [
        h("label", { class: "field" }, h("span", {}, "What do you call them?"), h("input", { type: "text", class: "text", id: "friend-name", value: friendName, maxlength: 60, list: "known", placeholder: "Any name you like", oninput: e => { friendName = e.target.value; } })),
        h("datalist", { id: "known" }, names.map(name => h("option", { value: name }))),
        names.length > 0 && h("p", { class: "faint small" }, "Already sharing with them? Use the same name, and both ways go together."),
        linkField("friend-link"), emptyWindow(), h("div", {}, continueButton(() => addSheet(friendName))), h("p", { class: "faint small" }, CONFIRM)]));
}
function friendCard(name) {
  const sheets = state.friends.filter(f => f.name === name), games = state.liveFriends.filter(f => f.name === name), all = [...sheets, ...games];
  const theirs = people().filter(e => e.src.person === `friend:${name}`);
  const shared = PARTS.map(([key]) => key).filter(key => all.some(f => f.sections.includes(key)));
  const rename = to => act("rename", async () => { for (const f of sheets) await invoke("rename_friend", { id: f.id, name: to }); });
  return h("section", { class: "panel stack" },
    h("div", { class: "row" }, h("div", { class: "grow" }, sheets.length
      ? h("input", { type: "text", class: "text bare", style: { "font-size": "18px", "max-width": "360px" }, id: `name-${sheets[0].id}`, value: name, maxlength: 60, "aria-label": "What you call this friend", title: "Click to rename", onchange: e => rename(e.target.value) })
      : h("h2", { style: { "font-size": "18px" } }, name)),
      theirs.length > 0 && button("Show characters", () => { document.getElementById("find").value = query = ""; go({ name: "character", guid: theirs[0].c.guid }); }, { icon: "characters" })),
    theirs.length > 0 && h("div", { class: "chips" }, theirs.slice(0, 12).map(({ c }) => h("button", { class: "chip", style: classStyle(c), onclick: () => openCharacter(c) }, h("b", {}, fullName(c)), c.level || "")), theirs.length > 12 && h("span", { class: "chip off" }, `${theirs.length - 12} more`)),
    all.some(f => !f.error && !f.doubt?.other) && partChips(shared),
    sheets.filter(f => f.doubt).map(f => whoseSheet(f, games)),
    h("div", { class: "ways" },
      games.map(f => h("div", {}, svg("live"), h("div", {}, "In the game ", h("span", { class: "dim small" }, `as ${f.added}`)), h("span", { class: "dim small" }, `Updated ${ago(f.refreshedAt)}`))),
      sheets.map(f => h("div", {}, svg("sheet"), h("div", {}, h("span", {}, f.title || "Google Sheet"), f.newer && h("p", { class: "dim small" }, "Made with a newer version of the app. Something may be missing here until you update yours."), f.edited && !f.error && h("p", { class: "dim small" }, "Someone changed this sheet by hand, so something may be missing or wrong. It comes right by itself when your friend's app updates it."), f.error && h("p", { class: "error small" }, f.error)),
        !f.error && !f.doubt?.other && h("span", { class: "dim small" }, `Read ${ago(f.refreshedAt)}`),
        button("Open", () => invoke("open_link", { link: f.id }).catch(e => toast(String(e), true)), { kind: "main small", icon: "open" }),
        button("Copy link", () => copyLink({ sheetId: f.id }), { kind: "small", icon: "link" }),
        button("Remove", () => act("unfriend", () => invoke("remove_friend", { id: f.id }), `Removed ${f.title || f.name}. They can still open sheets you shared with them.`), { kind: "quiet small danger", disabled: busy }))),
      otherWay(name, sheets, games)),
    games.length > 0 && !sheets.some(f => f.doubt?.other) && h("p", { class: "faint small" }, sheets.length ? "Two ways, one friend: the newest data is shown." : "To rename or remove them, open Sharing in the game."));
}
