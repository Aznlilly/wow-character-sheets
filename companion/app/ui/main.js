"use strict";
// Getting around, settings, the first run, and drawing.

function go(next) {
  page = next;
  draft = null;
  adding = false;
  if (next.name !== "search" && next.name !== "items" && next.name !== "recipes" && next.name !== "progress") query = "";
  picked = null;
  Object.assign(filters, { sort: "name", down: false, shown: 100 });
  render();
  const main = document.getElementById("main");
  main.scrollTop = 0;
  if (next.name !== "search") main.querySelector("#search")?.focus();
}

// ---- sidebar
const folded = new Map(); // which groups were opened or closed by hand
function sidebar() {
  const nav = (name, icon, label, extra) => h("button", { class: "link", id: `go-${name}`, "aria-current": page.name === name && "page", onclick: () => go({ name }) }, svg(icon), label, extra);
  const alarm = title => h("span", { class: "dot bad", title });
  const friends = new Set([...state.friends, ...state.liveFriends].map(f => f.name)).size;
  const count = n => n > 0 && h("span", { class: "count" }, n);
  const mine = groups(people().filter(e => e.src.mine)), others = [...Map.groupBy(people().filter(e => !e.src.mine), e => e.src.person).values()];
  const here = page.name === "character" && page.guid;
  const who = (here, { c }) => h("button", { class: "who", "aria-current": here === c.guid && "page", onclick: () => openCharacter(c) }, crest(c),
    h("span", { style: classStyle(c) }, h("div", { class: "name named cut" }, fullName(c)), h("div", { class: "dim cut" }, [c.level || "", c.class].filter(Boolean).join(" "))));
  const fold = (key, label, list, open) => {
    open = folded.get(key) ?? (open || list.some(e => e.c.guid === here));
    return [h("button", { class: "fold", id: `fold-${key}`, "aria-expanded": String(open), onclick: () => { folded.set(key, !open); render(); } }, svg("chevron"), h("span", { class: "cut" }, label), h("span", { class: "count" }, list.length)),
      open && groups(list).map((g, i, all) => [
        all.length > 1 && g.account && h("div", { class: "under cut" }, g.account), g.people.map(e => who(here, e))])];
  };
  return [
    h("div", { class: "brand" }, "Character Sheets"),
    h("label", { class: "find" }, svg("search"), h("input", { type: "search", id: "find", placeholder: "Search everything", "aria-label": "Search everything", value: query,
      oninput: e => { query = e.target.value; if (query.trim()) { page = { name: "search" }; draft = null; } else if (page.name === "search") page = { name: "characters" }; drawMain(); },
      onkeydown: e => { if (e.key === "Escape" && query) { query = ""; go({ name: "characters" }); } } }), h("kbd", {}, "Ctrl K")),
    h("nav", {}, nav("characters", "characters", "Characters"), nav("items", "items", "Items"), nav("recipes", "recipes", "Recipes"), nav("progress", "progress", "Progress"), nav("gold", "history", "Gold"),
      nav("sheets", "sheet", "Sheets", state.shares.some(s => s.gone) ? alarm("A sheet was deleted in Google") : Object.keys(state.shareErrors).length ? alarm("A sheet couldn't be updated") : count(state.shares.length)),
      nav("friends", "friends", "Friends", state.friends.some(f => f.error) ? alarm("A friend's sheet can't be opened") : count(friends))),
    h("div", { class: "roster" }, mine.length > 1 && caption("My accounts"), mine.map((g, i) => fold(`mine-${i}`, g.account || "My characters", g.people, true)),
      others.length > 0 && caption("Friends"),
      others.map(list => fold(list[0].src.person, list[0].src.name, list, others.length < 3))),
    h("div", { class: "foot" },
      state.updates.app && h("div", { class: "nudge" }, h("span", { class: "grow" }, `Version ${state.updates.app} is ready`), button("Restart", restart, { kind: "main small", disabled: busy })),
      state.updates.waiting ? h("div", { class: "nudge" }, `Addon ${state.versions.addon} is ready. WoW needs a restart: close it completely, the addon goes in by itself, then start WoW again.`)
        : state.updates.needsReload && state.addonStep ? h("div", { class: "nudge" }, state.addonStep === "load" ? `Addon ${state.addonVersion} is in. No restart needed: type /reload in the game twice, once to load it, once to save your data with it.` : `Addon ${state.addonVersion} is loaded. Type /reload once more, or log out, to save your data with it.`)
        : state.updates.addonProblem ? h("div", { class: "nudge" }, h("span", { class: "grow" }, "The addon couldn't be installed"), button("See why", () => go({ name: "settings" }), { kind: "main small" }))
        : (state.addon === "damaged" || (state.addon === "outdated" && state.addonVersion !== state.versions.addon)) && h("div", { class: "nudge" }, h("span", { class: "grow" }, state.addon === "damaged" ? "The addon is missing files" : "Addon update ready"), button(state.addon === "damaged" ? "Repair" : "Update", installAddon, { kind: "main small", disabled: busy })),
      nav("settings", "settings", "Settings", state.dataError ? alarm(state.dataError) : h("span", { class: "count", title: "The version of this app" }, `v${state.versions.app}`)),
      h("div", { class: "watch", title: ["The game saves an account when it logs out.", ...(manyAccounts() ? state.accounts.filter(a => a.used && a.savedAt).map(a => `${a.name}: ${ago(a.savedAt)}`) : [])].join("\n") }, h("span", { class: `dot ${state.dataError ? "bad" : state.savedAt ? "good" : ""}` }), state.savedAt ? `Game saved ${ago(state.savedAt)}` : "Waiting for the game to save")),
  ];
}
const installAddon = () => act("addon", () => invoke("install_addon"), () => state.updates.needsReload ? "Addon installed. In the game, type /reload twice." : "Addon installed. It loads when you start the game.");
const restart = () => act("restart", () => invoke("restart"));
/** Looks for both parts, and says what happened to each. */
function lookForUpdates() {
  const had = state.addonVersion;
  return act("look", () => invoke("look_for_updates"), () => `${appNews()} ${addonNews(had)}`);
}
const appNews = () => state.updates.app ? `App ${state.updates.app} is ready. Press Restart to use it.` : `App ${state.versions.app} is the newest.`;
function addonNews(had) {
  const { updates: u, versions: v, addonVersion: has } = state;
  if (!state.game) return "The addon goes in once the game is found.";
  if (u.waiting) return `Addon ${v.addon} is ready. WoW needs a restart: it goes in once you close WoW.`;
  if (u.addonProblem) return "The addon couldn't be installed. Settings says why.";
  if (state.addon === "missing") return "The addon isn't in the game. Install puts it back.";
  if (has !== had) return `Addon updated to ${has}.${u.needsReload ? " No restart needed: type /reload in the game twice." : ""}`;
  // The new app can bring a newer one.
  return u.app ? "The new app looks at the addon again when it starts." : `Addon ${has} is the newest.`;
}
const chooseGame = () => act("game", () => invoke("choose_game"));

// ---- settings
const UPDATES = [[1, "Every hour"], [6, "Every 6 hours"], [24, "Once a day"], [168, "Once a week"], [0, "Only when I ask"]];
function settingsPage() {
  const fact = (icon, title, text, ...actions) => h("div", { class: "option fixed" }, svg(icon), h("div", {}, h("h3", {}, title), h("p", {}, text)), actions);
  const change = work => async on => { try { await work(on); } catch (e) { toast(String(e), true); } render(); };
  const section = (title, ...rows) => h("section", { class: "setting" }, h("h2", {}, title), h("div", { class: "panel" }, rows));
  const v = state.versions, old = state.addonVersion || "unknown";
  const addon = {
    installed: `Version ${v.addon}. ` + ({
      load: "Installed. If the game is open, it needs no restart: type /reload twice. The first loads it, the second saves your data with it. If not, it loads when you start the game, and your next /reload or logout saves.",
      save: "Installed and loaded. Type /reload once more, or log out, so your data is saved with it.",
    }[state.addonStep] || (state.updates.checkedAt ? `Installed. The newest version as of ${ago(state.updates.checkedAt)}.` : "Installed.")),
    outdated: state.updates.waiting ? `Version ${v.addon} is ready. The game has ${old}. WoW needs a restart: close it completely and the addon goes in by itself. It loads when you start WoW again, and your next /reload or logout saves your data with it.` : old === v.addon ? `Version ${v.addon}. Some of its files were changed. That's fine if it was you. Reinstalling brings the originals back.` : `Version ${v.addon} is ready. The game has ${old}.`,
    damaged: `Some of its files are missing. ${state.updates.waiting ? "They come back by themselves once the game is closed." : "Repairing puts them back."}`,
    newer: `Version ${old} is installed. This app comes with an older one, ${v.addon}, so it leaves yours alone.`,
  }[state.addon] || (!state.game ? "Goes in by itself once the game is found." : state.addonRemoved ? "It was taken out of the game, so the app leaves it out. Install puts it back." : "Not installed yet.");
  const byItself = state.updatesItself === false ? "New versions of the addon come from this project's page on GitHub by themselves. This copy of the app is kept up to date by whatever installed it." : "New versions of the app and the addon come from this project's page on GitHub by themselves.";
  const install = { outdated: old === v.addon ? "Reinstall" : "Update", damaged: "Repair" }[state.addon] || "Install";
  return h("div", { class: "page" }, heading("Settings"),
    state.dataError && h("div", { class: "note error" }, svg("warn"), state.dataError),
    section("Game",
      fact("folder", "WoW: Forever", state.game || "Not found. Choose your World of Warcraft folder.", button(state.game ? "Change" : "Choose folder", chooseGame, { disabled: busy })),
      fact("download", "Addon", addon, !["installed", "newer"].includes(state.addon) && !state.updates.waiting && button(install, installAddon, { kind: install === "Reinstall" ? "" : "main", disabled: busy || !state.game })),
      state.updates.addonProblem && h("p", { class: "error small" }, state.updates.addonProblem),
      option("in-game", "game", "Show everyone in the game", "The addon's window also gets your other WoW accounts and your friends. It picks up changes when you log in.", !state.hideInGame, change(async on => { await invoke("set_hide_in_game", { on: !on }); state.hideInGame = !on; }))),
    state.accounts.length > 0 && section(manyAccounts() ? "WoW accounts" : "WoW account", state.accounts.map(accountRow),
      manyAccounts() && h("p", { class: "faint small", style: { "padding-top": "12px", "border-top": "1px solid var(--line)" } }, "Names are for you, unless you choose to show them in a sheet or to a friend. An account you turn off disappears from the app and from your sheets.")),
    section("Google", fact("sheet", state.signedIn ? "Signed in" : "Not signed in", state.signedIn ? "The app can only see sheets it made, or that you picked." : state.googleReady ? "Needed for sheets, and for opening friends' sheets." : NO_GOOGLE,
      state.signedIn ? button("Sign out", () => act("out", () => invoke("sign_out"), "Signed out."), { disabled: busy }) : state.googleReady && signInButton()),
      state.signInProblem && h("p", { class: "error small" }, state.signInProblem)),
    section("This app",
      fact("characters", `Version ${v.app}`, (v.addon === v.app ? "The addon and your sheets have the same version." : `Has addon ${v.addon} ready.`) + (state.updates.app ? ` Version ${state.updates.app} starts next time.` : state.updates.checkedAt ? ` Checked for new versions ${ago(state.updates.checkedAt)}.` : ""),
        state.updates.app ? button("Restart", restart, { kind: "main", disabled: busy }) : button(busy === "look" ? "Checking…" : "Check now", lookForUpdates, { disabled: busy })),
      state.updates.problem && h("p", { class: "error small" }, state.updates.problem),
      h("div", { class: "option fixed" }, h("div", {}, h("h3", {}, "Check for updates"), h("p", {}, state.updateHours ? `${byItself} The addon goes in while you play when a /reload is enough. Otherwise it waits until WoW is closed.` : "Nothing is updated until you press Check now.")),
        h("select", { id: "update-hours", "aria-label": "How often to check for updates", onchange: e => act("updates", () => invoke("set_update_hours", { hours: Number(e.target.value) })) },
          UPDATES.map(([hours, text]) => h("option", { value: hours, selected: state.updateHours === hours }, text)))),
      option("autostart", null, onLinux() ? "Start with the computer" : "Start with Windows", `Opens quietly ${onLinux() ? "in the system tray" : "next to the clock"}, so your sheets stay up to date.`, startsWithWindows, change(async on => { await invoke("set_autostart", { on }); startsWithWindows = on; })),
      typeof inAppMenu === "boolean" && option("app-menu", null, "Show in the app menu", "Adds Character Sheets to your desktop's list of apps.", inAppMenu, change(async on => { await invoke("set_app_menu", { on }); inAppMenu = on; })),
      option("tray", null, "Keep running when the window is closed", onLinux() ? "Click the icon in the system tray to come back or to quit. Without a tray, the window is minimized instead." : "Click the icon next to the clock to come back. Right-click it to quit.", !state.quitOnClose, change(async on => { await invoke("set_quit_on_close", { on: !on }); state.quitOnClose = !on; }))));
}
function onLinux() { return state.system === "linux"; }
function accountRow(a) {
  const save = change => act("account", () => invoke("save_account", { id: a.id, name: a.name, used: a.used, ...change }));
  const mine = state.data.characters.filter(c => c.account === a.id);
  return h("div", { class: "option fixed", title: `Folder: ${a.id}` },
    h("div", {}, h("input", { type: "text", class: "text bare", id: `account-name-${a.id}`, value: a.name, maxlength: 40, "aria-label": "Account name", onchange: e => save({ name: e.target.value }) }),
      h("p", { class: "cut" }, a.used ? mine.slice(0, 4).map(fullName).join(", ") + (mine.length > 4 ? ` and ${mine.length - 4} more` : "") || "No characters yet" : `${plural(a.characters, "character")}, turned off`),
      manyAccounts() && a.used && a.savedAt && h("p", { class: "faint small" }, `The game last saved it ${ago(a.savedAt)}`)),
    manyAccounts() && toggle(`use-${a.id}`, a.used, used => save({ used }), `Use ${a.name}`));
}

// ---- the first run
const ready = () => (state.addon !== "missing" || state.addonRemoved) && state.data.characters.length > 0;
function welcomePage() {
  const has = state.addon === "installed" || state.addon === "newer";
  const steps = [
    [!!state.game, "Find the game", state.game ? state.game : "It wasn't found by itself. Choose your World of Warcraft folder.", button("Choose folder", chooseGame, { kind: "main", disabled: busy })],
    [has, "Add the addon", has ? "Done for you. Start the game, or close and start it again if it's open, and look for the gold card on the minimap." : state.updates.addonProblem || (state.addonRemoved && state.addon === "missing" ? "It was taken out of the game. Without it, nothing new is recorded." : "It records your characters while you play."), button({ outdated: "Update", damaged: "Repair" }[state.addon] || (state.updates.addonProblem ? "Try again" : "Install"), installAddon, { kind: "main", disabled: busy })],
    [state.data.characters.length > 0, "Play, then log out", state.data.characters.length ? `${plural(state.data.characters.length, "character")} recorded.` : "Your characters appear here by themselves. To get everything, on each character:",
      null, [["bank", "Open your bank"], ["mail", "Open a mailbox"], ["professions", "Open each profession's window"]]],
  ];
  const now = steps.findIndex(s => !s[0]);
  return h("div", { class: "page welcome" }, h("div", {}, h("h1", {}, "Character Sheets"), h("p", { class: "dim", style: { "font-size": "17px", "margin-top": "10px" } }, "Every character, bag, bank and recipe you have in WoW: Forever, in one place.")),
    state.dataError && h("div", { class: "note error" }, svg("warn"), state.dataError),
    h("div", {}, steps.map(([done, title, text, action, todo], i) => h("section", { class: `step ${done ? "done" : i === now ? "now" : "later"}` }, h("div", { class: "mark" }, done ? svg("check") : i + 1),
      h("div", {}, h("h2", {}, title), h("p", { class: i === 0 ? "dim cut" : "dim" }, text), !done && i === now && todo && h("div", { class: "todo" }, todo.map(([icon, what]) => h("div", {}, svg(icon, true), what)))), !done && i === now && action))),
    h("div", {}, now < 0 ? button("Show my characters", () => go({ name: "characters" }), { kind: "main" }) : button("Look around first", () => go({ name: "characters" }), { kind: "quiet" })));
}

// ---- after a reinstall
function lostNote() {
  const some = state.lost.slice(0, 4).join(", ") + (state.lost.length > 4 ? ` and ${state.lost.length - 4} more` : "");
  return h("div", { class: "note", style: { "margin-bottom": "20px" } }, svg("warn"), h("div", { class: "grow" }, h("b", {}, "Saved data is missing from the game"),
    h("p", {}, `This happens after a reinstall. Affected: ${some}. Your sheets keep what they have until it's back.`),
    h("p", { class: "dim" }, "Log in to each character, open their bank, a mailbox and each profession's window, then log out.")),
    button("Update sheets anyway", () => act("lost", () => invoke("accept_lost"), "Your sheets go on with what there is now."), { disabled: busy }));
}

// ---- drawing
let drawn = "";
function drawMain() {
  const main = document.getElementById("main");
  const character = page.name === "character" && find(page.guid);
  if (page.name === "character" && !character) page = { name: "characters" };
  checkScope();
  // Typing in the search box only redraws this column, so the sidebar follows here.
  for (const el of document.querySelectorAll("nav .link, #go-settings")) el.toggleAttribute("aria-current", false), el.id === `go-${page.name}` && el.setAttribute("aria-current", "page");
  document.body.classList.toggle("plain", page.name === "welcome");
  const key = page.name + (page.guid || "") + !!draft, scrolled = key === drawn ? main.scrollTop : 0;
  drawn = key;
  main.replaceChildren(...[
    state.lost?.length > 0 && page.name !== "welcome" && lostNote(),
    state.dataError && page.name !== "settings" && page.name !== "welcome" && h("div", { class: "note error", style: { "margin-bottom": "20px" } }, svg("warn"), state.dataError),
    character ? characterPage(character) : { characters: charactersPage, items: itemsPage, recipes: recipesPage, progress: progressPage, gold: goldPage, search: searchPage, sheets: sheetsPage, friends: friendsPage, settings: settingsPage, welcome: welcomePage }[page.name](),
  ].filter(Boolean));
  main.scrollTop = scrolled;
}
/** Draws everything again, and puts the focus and the cursor back where they were. */
function render() {
  const active = document.activeElement, id = active?.id, typed = active?.matches?.("input[type=text], input[type=search]") && [active.selectionStart, active.selectionEnd];
  const roster = document.querySelector(".roster")?.scrollTop || 0;
  document.getElementById("side").replaceChildren(...sidebar().flat(9).filter(Boolean));
  document.querySelector(".roster").scrollTop = roster;
  drawMain();
  const again = id && document.getElementById(id);
  if (again && again !== document.activeElement) {
    again.focus({ preventScroll: true });
    if (typed) again.setSelectionRange(...typed);
  }
}
async function load() {
  state = await invoke("view");
  // Two sheets with the same friend's name belong to one person.
  sources = [{ person: "mine", mine: true, name: "Me", data: state.data }, ...[...state.friends, ...state.liveFriends].map(f => ({ ...f, person: `friend:${f.name}` }))];
}
async function refresh() {
  await load();
  render();
}
// New data arriving must not wipe what someone is typing or choosing.
async function changed() {
  // The app may have newer figures. The old ones stay until those are here.
  figures.forEach(f => { f.old = true; });
  const active = document.activeElement;
  if (draft || busy || active?.matches("input[type=text], select")) return load();
  const first = page.name === "welcome" && !ready();
  await refresh();
  if (first && ready()) { page = { name: "characters" }; render(); toast("Your characters are in."); }
}
document.addEventListener("keydown", e => {
  if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k" && page.name !== "welcome") { e.preventDefault(); document.getElementById("find").select(); }
});
(async () => {
  await window.__TAURI__.event.listen("changed", changed);
  startsWithWindows = await invoke("autostart").catch(() => false);
  inAppMenu = await invoke("app_menu").catch(() => null);
  await load();
  if (!ready() && !state.friends.length) page = { name: "welcome" };
  render();
})();
