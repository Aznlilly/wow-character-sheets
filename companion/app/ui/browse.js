"use strict";
// Pages for looking at characters and finding things.

// ---- characters
function charactersPage() {
  const shown = people();
  if (!shown.length) return h("div", { class: "page" }, heading("Characters"), noCharacters());
  const mine = shown.filter(e => e.src.mine), rest = shown.filter(e => !e.src.mine);
  return h("div", { class: "page" }, heading("Characters"), newInSheets(),
    mine.length > 0 && totals(mine),
    groups(mine).length > 1 && caption("My accounts"),
    groups(mine).map(g => h("section", {},
      groups(mine).length > 1 && groupHead(g.account, staleness(g.people), g),
      h("div", { class: "cards" }, g.people.map(card)))),
    mine.length === 0 && noCharacters(),
    rest.length > 0 && caption("Friends"),
    [...Map.groupBy(rest, e => e.src.person).values()].map(theirs => h("section", {},
      groupHead(theirs[0].src.name, freshness(theirs[0].src.name), { gold: gold(theirs), partial: theirs.some(e => part(e.src, e.c, "gold").state === "private") }),
      groups(theirs).map((g, i, all) => [
        all.length > 1 && g.account && h("h3", { class: "under" }, g.account),
        h("div", { class: "cards" }, g.people.map(card))]))));
}
const caption = text => h("div", { class: "caption" }, text);
const noCharacters = () => empty("characters", "None of your characters yet", "Log in to the game with the addon on, then log out. Your characters show up here by themselves.",
  state.addon !== "installed" && button("Finish setting up", () => go({ name: "welcome" }), { kind: "main" }));
const groupHead = (title, note, g) => h("div", { class: "group" }, h("h2", {}, title), note && h("span", { class: "dim small" }, note),
  g.gold !== null && h("span", { class: "coin", title: g.partial ? "Only the gold that is shared" : undefined }, money(g.gold)));
/** When a friend's data last came in, by whichever way was latest. */
function freshness(name) {
  const live = state.liveFriends.filter(f => f.name === name), sheets = state.friends.filter(f => f.name === name);
  const at = Math.max(0, ...[...live, ...sheets].map(f => f.refreshedAt || 0));
  return at ? `Updated ${ago(at)}` : "";
}
/** How old an account's newest data is. Nothing to say while it's from today. */
function staleness(people) {
  const at = Math.max(0, ...people.map(e => seenAt(e.c)));
  return at && Date.now() / 1000 - at > DAY ? `Updated ${ago(at)}` : "";
}
/** The owner's gold in all, and how it splits over WoW accounts. */
function totals(mine) {
  const accounts = groups(mine).filter(g => g.gold !== null);
  const all = gold(mine) || 0;
  const recipes = new Set(mine.flatMap(({ src, c }) => c.professions.flatMap(p => p.recipes.map(id => `${p.name}\n${src.data.recipes[id]?.name}`)))).size;
  const fact = (value, label, kind = "lesser") => h("div", { class: kind }, h("b", {}, value), h("span", {}, label));
  return h("section", { class: "panel" }, h("div", { class: "sum" },
    h("button", { class: "purse", title: "Show your gold over time", onclick: () => openGold() }, h("b", { class: "coin" }, money(all)), h("span", {}, "Your gold", svg("history", true))),
    accounts.length > 1 && accounts.map(g => fact(money(g.gold), g.account)),
    h("div", { class: "grow" }), fact(mine.length, mine.length === 1 ? "Character" : "Characters", "lesser spare"), recipes > 0 && fact(recipes.toLocaleString(), "Recipes", "lesser spare")),
    accounts.length > 1 && all > 0 && h("div", { class: "split", "aria-hidden": "true" }, accounts.map(g => h("i", { title: `${g.account}: ${money(g.gold)}`, style: { flex: String(Math.max(g.gold, 1)) } }))));
}
function card({ src, c }) {
  const wealth = part(src, c, "gold"), crafts = part(src, c, "professions").from.c.professions.filter(p => p.maxRank).sort(professionOrder);
  const saved = seenAt(c), level = experience(src, c);
  const missing = src.mine ? ["bank", "mail"].filter(p => c.unrecorded.includes(p)) : [];
  return h("button", { class: "card", style: classStyle(c), onclick: () => openCharacter(c) },
    h("div", { class: "row nowrap" }, crest(c, "l"), h("div", {}, h("h3", { class: "cut" }, fullName(c)), h("div", { class: "dim small" }, about(c)), c.guild && h("div", { class: "faint small cut" }, `<${c.guild}>`))),
    level && h("div", { class: "level", title: level.tip }, meter(level), h("div", {}, h("b", {}, level.next), restNote(level))),
    h("div", { class: "facts" },
      wealth.state !== "private" && h("div", {}, h("span", {}, "Gold"), h("b", { class: "coin" }, money(wealth.from.c.money))),
      crafts.map(p => h("div", {}, h("span", {}, p.name), h("b", {}, `${p.rank} / ${p.maxRank}`))),
      missing.length > 0 && h("p", { class: "faint" }, `Not recorded yet: ${list(missing)}`)),
    saved > 0 && h("div", { class: "saved", title: `The newest data the game saved for this character: ${new Date(saved * 1000).toLocaleString(DATES, { dateStyle: "full", timeStyle: "long" })}` }, `Saved ${clock(saved)}`));
}

// ---- one character
const HOW = {
  gear: "Log in on this character to record its gear.",
  bags: "Log in on this character to record its bags.",
  bank: "Open the bank on this character, then log out.",
  mail: "Open a mailbox on this character, then log out.",
  professions: "Log in on this character to record its professions.",
  progress: "Log in on this character to record its progress.",
  talents: "Log in on this character to record its talents.",
  reputation: "Log in on this character to record its reputation.",
  legacy: "Log in on this character to record its Legacy talents.",
  challenges: "Log in on this character to record its Legacy challenges.",
  quests: "Log in on this character to record its quests.",
  pastquests: "Log in on this character to record its finished quests.",
};
const WHEN = { bank: "The game only shows a bank while it's open.", mail: "The game only shows mail at a mailbox.", professions: "Recipes are recorded when the profession's window is open." };
const NOTHING = { gear: "Nothing equipped", bags: "The bags are empty", bank: "The bank is empty", mail: "No mail", professions: "No professions learned", progress: "Nothing started yet", talents: "No talents yet", reputation: "No factions known yet", legacy: "No Legacy talents yet" };
// Shown on the tab of another part.
const WITH = { professions: "recipes", legacy: "challenges", quests: "pastquests" };
function characterPage({ src, c }) {
  const known = Object.fromEntries(PARTS.map(([key]) => [key, part(src, c, key)]));
  const open = key => known[key].state !== "private";
  // Recipes are listed under their profession and challenges under the talents, so either one opens that tab.
  const tabs = PARTS.filter(([key]) => !["recipes", "challenges", "pastquests", "gold", "history", "experience"].includes(key)).filter(([key]) => open(key) || (WITH[key] && open(WITH[key])))
    .map(([key, label]) => [key, key === "legacy" ? "Legacy" : key === "quests" ? "Quests" : label]);
  const hidden = PARTS.filter(([key]) => !open(key) && (!NEEDS[key] || open(NEEDS[key]))).map(([, label]) => lower(label));
  const shown = tabs.some(([key]) => key === tab) ? tab : tabs[0]?.[0];
  const level = experience(src, c);
  const worn = known.gear.from;
  const levels = Object.entries(worn.c.gear).filter(([slot]) => slot !== "4" && slot !== "19").map(([, s]) => item(worn.src, s.id).itemLevel || 0);
  const average = levels.length ? Math.round(levels.reduce((a, b) => a + b, 0) / levels.length) : 0;
  const draw = { gear, bags: (s, c) => containers(s, c, "bags"), bank: (s, c) => containers(s, c, "bank"), mail, progress, talents, reputation };
  const unrecorded = what => empty(what, "Not recorded yet", src.mine ? HOW[what] : `${src.name} shares this, but hasn't recorded it on this character yet.`);
  const body = () => {
    if (shown === "professions") return professions(src, known, unrecorded);
    if (shown === "legacy") return legacy(src, c, known, unrecorded);
    if (shown === "quests") return quests(src, c, known, unrecorded);
    const { state, from } = known[shown];
    if (state === "unrecorded") return unrecorded(shown);
    if (state === "empty") return empty(shown, NOTHING[shown]);
    return h("section", { class: shown === "gear" ? "panel stage" : "panel stack" }, draw[shown](from.src, { ...from.c, picture: from.c.picture || c.picture }));
  };
  // The arrows go through everyone in the order of the sidebar.
  const all = groups(people()).flatMap(g => g.people), here = all.findIndex(e => ident(e.src, e.c) === ident(src, c));
  const step = (by, icon, title) => button("", () => openCharacter(all.at((here + by) % all.length).c), { kind: "quiet square", icon, title });
  const place = [accountLabel(src, c), !src.mine && `Shared by ${src.name}`].filter(Boolean).join(". ");
  // Each tab has its own age: a bank is only recorded while it's open.
  const times = WITH[shown] ? [shown, WITH[shown]].filter(key => known[key].state === "shown" || known[key].state === "empty") : known[shown] && known[shown].state !== "unrecorded" ? [shown] : [];
  const oldest = Math.min(...times.map(key => seenAt(known[key].from.c, key)));
  const recorded = times.length ? oldest || (src.mine ? 0 : src.refreshedAt) : 0;
  return h("div", { class: "page", style: classStyle(c) },
    h("header", { class: level ? "hero leveled" : "hero" }, crest(c, "xl"),
      h("div", {}, h("h1", {}, fullName(c)), h("p", {}, about(c), c.guild && ` of <${c.guild}>`), place && h("p", { class: "small" }, place)),
      h("div", { class: "sum" },
        open("gold") && h("button", { class: "purse", title: open("history") ? "Show their gold over time" : undefined, disabled: !open("history"), onclick: () => openGold(src, c) },
          h("b", { class: "coin" }, money(known.gold.from.c.money)), h("span", {}, "Gold", open("history") && svg("history", true))),
        average > 0 && h("div", {}, h("b", {}, average), h("span", {}, "Average item level"))),
      level && h("div", { class: "level", title: level.tip }, h("div", {}, h("b", {}, level.next), restNote(level)), meter(level))),
    h("div", { class: "row nowrap tabrow" }, h("div", { class: "tabs", role: "tablist" }, tabs.map(([key, label]) =>
      h("button", { role: "tab", id: `tab-${key}`, "aria-selected": String(shown === key), onclick: () => { tab = key; render(); } }, svg(key, true), label))),
      h("div", { class: "grow" }), recorded > 0 && h("span", { class: "stamp", title: `${new Date(recorded * 1000).toLocaleString()}. ${WHEN[shown] || "Recorded while the character is played."}` }, `Recorded ${ago(recorded)}`),
      all.length > 1 && h("div", { class: "row tight" }, step(-1, "left", "Previous character"), step(1, "chevron", "Next character"))),
    src.mine && sheetPicks(c),
    shown ? body() : empty("lock", "Only the basics", `${src.name} shares this character's name and level, and nothing else.`),
    tabs.length > 0 && hidden.length > 0 && h("p", { class: "row tight stamp" }, svg("lock", true), `${src.name} doesn't share ${list(hidden, "or")}.`));
}
/** Like the armory: the figure in the middle, what they wear on both sides, weapons below. */
function gear(src, c) {
  const one = slot => {
    const s = c.gear[slot], level = s && item(src, s.id).itemLevel;
    return h("div", { class: s ? "gear" : "gear off" }, tile(src, s, SLOTS[slot]), h("div", { class: "words" },
      s ? h("div", { class: "q", style: qualityStyle(src, s.id) }, itemName(src, s)) : h("div", { class: "faint" }, "Empty"),
      h("div", { class: "faint small cut" }, SLOTS[slot], level > 1 && slot !== 4 && slot !== 19 && `, level ${level}`)));
  };
  const shape = figure(c.picture);
  const why = !src.mine ? "" : c.level < 10 ? "The armory shows a character from level 10." : shape === null ? "No armory picture yet. It can take some hours after logging out." : "";
  return h("div", { class: "doll" },
    h("div", { class: "col" }, LEFT.map(one)),
    h("div", { class: "figure" }, shape ? h("img", { src: shape, alt: `${fullName(c)}, as the armory shows them` }) : [h("span", { class: "letter", "aria-hidden": "true" }, c.name[0]), why && h("p", { class: "faint small" }, why)]),
    h("div", { class: "col other" }, RIGHT.map(one)),
    h("div", { class: "weapons" }, WEAPONS.map(one)));
}
function containers(src, c, where) {
  const slots = c[where].flatMap(bag => Array.from({ length: bag.size }, (_, i) => bag.slots[i + 1]));
  const used = slots.filter(Boolean).length;
  return [src.mine && h("div", { class: "row nowrap" }, h("span", { class: "dim small", style: { "white-space": "nowrap" } }, `${used} of ${slots.length} slots used`), h("div", { class: "bar grow" }, h("i", { style: { width: `${100 * used / slots.length}%` } }))),
    h("div", { class: "bags" }, slots.map(s => tile(src, s)))];
}
function mail(src, c) {
  const hidden = c.mailTotal - c.mail.length;
  return [c.mail.map(m => h("div", { class: "stack" },
    h("div", { class: "row" }, h("div", { class: "grow" }, h("h3", {}, m.subject || "No subject"), src.mine && h("p", { class: "dim small" }, `From ${m.sender || "unknown"}`)),
      m.money > 0 && h("span", { class: "coin" }, money(m.money)), m.expiresAt && h("span", { class: "dim small" }, `Expires ${new Date(m.expiresAt * 1000).toLocaleDateString()}`)),
    m.items.length > 0 && h("div", { class: "bags" }, m.items.map(s => tile(src, s))))),
  hidden > 0 && h("p", { class: "dim small" }, `${plural(hidden, "more message")} waiting. The game shows them once you take some out.`)];
}
const progressIcon = p => p.icon ? h("div", { class: "tile" }, image(gameIcon(p.icon))) : null;
/** Progress rows that were opened, until the app closes. */
const opened = new Set();
const turn = key => () => { opened.delete(key) || opened.add(key); render(); document.getElementById(`open-${key}`)?.focus(); };
const opens = (key, open) => h("button", { class: "opens", id: `open-${key}`, "aria-expanded": String(open), "aria-label": open ? "Close" : "Show what's behind it", title: open ? "Close" : "Show what's behind it", onclick: e => { e.stopPropagation(); turn(key)(); } }, svg("chevron"));
/** A row that shows more below it when clicked. */
function openable(key, props, content, below) {
  if (!below) return h("div", props, content, h("span", { class: "opens" }));
  const open = opened.has(key);
  return h("div", { class: "holds" }, h("div", { ...props, class: `${props.class} can`, onclick: e => { if (!e.target.closest("button, a")) turn(key)(); } }, content, opens(key, open)), open && below());
}
const DEEDS = { done: ["Done", "ok small"], active: ["In the quest log", "gold small"], missing: ["Missing", "faint small"], skipped: ["Skipped", "faint small"] };
/** What is left comes first where the order means nothing. */
const inOrder = (group, parts) => ["dungeon", "boss"].includes(group) ? ["active", "missing", "done", "skipped"].flatMap(s => parts.filter(p => p.state === s)) : parts;
const deed = (state, name, right) => h("div", { class: `deed ${state}` }, state === "done" ? svg("check", true) : h("i"), h("span", { class: "grow" }, name), right);
const unnamed = (p, shown) => p.group === "boss" && p.steps > shown && deed("missing", `${p.steps - shown} more ${p.steps - shown === 1 ? "boss" : "bosses"}. The game shows the names once you are saved to the raid.`);
const deeds = p => h("div", { class: "deeds" }, inOrder(p.group, p.parts).map(d => deed(d.state, d.name, h("span", { class: DEEDS[d.state][1] }, DEEDS[d.state][0]))), unnamed(p, p.parts.length));
/** The same for several characters: who still misses what. */
function deedsOfAll(r) {
  const all = new Map();
  for (const w of r.all) {
    const count = {};
    for (const d of w.p.parts) {
      // Steps of one quest line often share a name.
      const key = `${d.name}\n${count[d.name] = (count[d.name] || 0) + 1}`;
      const one = all.get(key) || { name: d.name, done: [], active: [], missing: [], skipped: [] };
      one[d.state].push(w);
      all.set(key, one);
    }
  }
  const parts = [...all.values()].map(d => ({ ...d, state: d.missing.length ? "missing" : d.active.length ? "active" : d.done.length ? "done" : "skipped" }));
  return h("div", { class: "deeds" }, inOrder(r.group, parts).map(d => deed(d.state, d.name,
    ["done", "skipped"].includes(d.state) ? h("span", { class: DEEDS[d.state][1] }, DEEDS[d.state][0]) : h("div", { class: "chips" }, h("span", { class: "faint small" }, DEEDS[d.state][0]), chips(d[d.state], w => chip(w), 3)))), unnamed(r, parts.length));
}
/** What nobody began takes one line, except for keys, which tell what to do. */
function progressGroup([title, rows, group], begun, draw, place) {
  const short = ["boss", "dungeon", "later"].includes(group), rest = short ? rows.filter(r => !begun(r)) : [], shown = short ? rows.filter(begun) : rows;
  return h("section", {}, h("h2", {}, title), shown.length > 0 && h("div", { class: "hits" }, shown.map(draw)),
    rest.length > 0 && notBegun(`${place}/${group}`, group, rest, draw));
}
function notBegun(key, group, rest, draw) {
  const open = opened.has(key);
  return h("div", {}, h("div", { class: "line off can", onclick: e => { if (!e.target.closest("button")) turn(key)(); } },
    h("div", { class: "grow" }, h("b", {}, `${group === "later" ? "Not open in the game yet" : "Not started"} (${rest.length})`), !open && h("div", { class: "faint small" }, rest.map(r => r.name).join(", "))), opens(key, open)),
  open && h("div", { class: "hits" }, rest.map(draw)));
}
function progress(src, c) {
  const key = p => `${ident(src, c)}/${p.group}/${p.name}`;
  return byProgressGroup(c.progress).map(group => progressGroup(group, p => p.state !== "none", p => openable(key(p), { class: p.state === "none" ? "line off" : "line" }, [progressIcon(p),
    h("div", { class: "grow" }, h("b", {}, p.name), h("div", { class: "faint small" }, [p.key, thisWeek(p), p.state !== "ready" && p.note, p.bank && "In the bank", isKey(p) && p.one && "One in the group is enough"].filter(Boolean).join(". "))),
    h("span", { style: { flex: "none" }, class: p.state === "ready" ? "ok small" : p.state === "missing" ? "error small" : "dim small" }, progressText(p))], p.parts?.length > 0 && (() => deeds(p))), ident(src, c)));
}
/** Every talent in its place, in the rows and columns of the game. */
function talentTree(t) {
  const xs = [...new Set(t.talents.map(one => one.x))].sort((a, b) => a - b), ys = [...new Set(t.talents.map(one => one.y))].sort((a, b) => a - b), fits = xs.length <= MOST_COLUMNS;
  return h("section", {}, h("div", { class: "row" }, h("h2", { class: "grow" }, t.name), h("span", { class: t.spent ? "gold" : "faint" }, t.spent ? plural(t.spent, "point") : "No points")),
    h("div", { class: "talents", style: { "--columns": fits ? xs.length : 4 } }, t.talents.map(one => {
      const el = h("div", { class: one.rank ? "talent" : "talent off", tabindex: "0", style: fits && { "grid-column": xs.indexOf(one.x) + 1, "grid-row": ys.indexOf(one.y) + 1 }, "aria-label": `${one.name}, ${one.rank} of ${one.max}` },
        h("div", { class: "tile" }, one.icon && image(gameIcon(one.icon)), h("span", { class: "n" }, `${one.rank}/${one.max}`)), h("span", {}, one.name));
      return explain(el, one.name, `${one.rank} of ${plural(one.max, "point")}`, one.about);
    })));
}
const widest = trees => ({ "--widest": Math.min(MOST_COLUMNS, Math.max(...trees.map(t => new Set(t.talents.map(one => one.x)).size))) });
/** One class tree as in the game: icons in their places, the points in each, and arrows to what they lead to. */
const PITCH = [58, 60], HALF = 20;
function classTree(t, rows) {
  const at = id => t.places.get(id)?.map((n, i) => (n + .5) * PITCH[i]), byId = new Map(t.talents.map(one => [one.id, one])), needs = new Map(), taken = new Set([...t.places.values()].map(String));
  const arrows = (t.links || []).filter(([a, b]) => byId.has(a) && byId.has(b)).map(([a, b]) => {
    needs.set(b, byId.get(a).name);
    const [x1, y1] = at(a), [x2, y2] = at(b), side = Math.sign(x2 - x1), corner = !taken.has(String([t.places.get(b)[0], t.places.get(a)[1]]));
    const [line, tip] = x1 === x2 ? [`M${x1} ${y1 + HALF}V${y2 - HALF - 5}`, "down"] : y1 === y2 ? [`M${x1 + side * HALF} ${y1}H${x2 - side * (HALF + 5)}`, "side"]
      : corner ? [`M${x1 + side * HALF} ${y1}H${x2}V${y2 - HALF - 5}`, "down"] : [`M${x1} ${y1 + HALF}V${y2}H${x2 - side * (HALF + 5)}`, "side"];
    const head = tip === "down" ? `M${x2 - 5} ${y2 - HALF - 6}h10l-5 6z` : `M${x2 - side * (HALF + 6)} ${y2 - 5}v10l${side * 6} -5z`;
    return `<g${byId.get(b).rank ? ' class="on"' : ""}><path d="${line}"/><path class="tip" d="${head}"/></g>`;
  });
  const size = [t.columns * PITCH[0], rows * PITCH[1]], lines = h("div", { class: "arrows" });
  lines.innerHTML = `<svg width="${size[0]}" height="${size[1]}" aria-hidden="true">${arrows.join("")}</svg>`;
  return h("section", { class: "class-tree" }, t.icon && h("div", { class: "backdrop", "aria-hidden": "true" }, image(gameIcon(t.icon))), h("div", { class: "row nowrap" }, t.icon && h("div", { class: "tile mini" }, image(gameIcon(t.icon))), h("b", { class: "grow cut" }, t.name), h("b", { class: t.spent ? "gold" : "faint" }, t.spent)),
    h("div", { class: "places", style: { width: `${size[0]}px`, height: `${size[1]}px` } }, lines, t.talents.map(one => {
      const [x, y] = at(one.id), el = h("div", { class: `place ${one.rank >= one.max ? "full" : one.rank ? "some" : "off"}`, tabindex: "0", style: { left: `${x - HALF}px`, top: `${y - HALF}px` }, "aria-label": `${one.name}, ${one.rank} of ${one.max}` },
        h("div", { class: "tile" }, one.icon && image(gameIcon(one.icon))), one.rank > 0 && h("span", { class: "n" }, `${one.rank}/${one.max}`));
      return explain(el, one.name, `${one.rank} of ${plural(one.max, "point")}${needs.has(one.id) ? `. Needs ${needs.get(one.id)}` : ""}`, one.about);
    })));
}
/** The set in use comes first. A second one is only there once it's unlocked. */
function talents(src, c) {
  const sets = talentSets(c), draw = set => h("div", { class: "class-trees" }, set.trees.map(t => classTree(t, set.rows)));
  if (sets.length < 2) return sets.map(draw);
  return sets.map(set => h("section", { class: "stack" }, h("div", { class: "row" }, h("h2", {}, set.set === 2 ? "Second set" : "First set"), h("span", { class: set.active ? "ok small grow" : "faint small grow" }, set.active ? "In use" : "Not in use"),
    h("span", { class: set.active ? "gold" : "dim" }, set.points)), draw(set)));
}
function reputation(src, c) {
  const kinds = new Map();
  for (const r of c.reputation) kinds.set(r.group, [...(kinds.get(r.group) || []), r]);
  return [...kinds].map(([kind, rows]) => h("section", {}, h("h2", {}, kind || "Other"), h("div", { class: "factions" }, rows.map(r =>
    h("div", { class: `faction s${r.standing}` }, h("div", { class: "row nowrap" }, h("b", { class: "grow cut", title: r.name }, r.name), h("span", { class: "dim small" }, standing(r)), h("span", { class: "small how" }, r.label)),
      h("div", { class: "bar" }, h("i", { style: { width: `${r.most > 0 ? Math.min(r.value / r.most, 1) * 100 : r.standing === 8 ? 100 : 0}%` } })))))));
}
function challenges(src, c, who) {
  const all = c.challenges, own = src.mine ? c.challengeSteps || {} : null;
  const one = (d, key) => {
    const steps = challengeSteps(d, own), ready = steps.filter(s => s.done).length, counted = steps.length === 1 && steps[0].most && steps[0].have > 0;
    const right = d.state === "mine" ? h("span", { class: "ok small" }, d.day ? dayText(d.day) : "Finished") : d.state === "done" ? h("span", { class: "dim small" }, "By another character")
      : h("span", { class: "faint small" }, counted ? `${steps[0].have.toLocaleString()} of ${steps[0].most.toLocaleString()}` : steps.length > 1 && ready ? `${ready} of ${steps.length}` : "Not finished");
    const need = s => deed(s.done ? "done" : "missing", s.name, h("span", { class: s.done ? "ok small" : "faint small" }, s.most ? s.have == null ? s.most.toLocaleString() : `${s.have.toLocaleString()} of ${s.most.toLocaleString()}` : s.done ? "Done" : ""));
    return openable(key, { class: d.state === "mine" ? "line" : "line off gray" }, [h("div", { class: "tile" }, d.icon ? image(gameIcon(d.icon)) : svg("challenges")),
      h("div", { class: "grow" }, h("b", {}, d.name), d.about && h("div", { class: "faint small" }, d.about)), right],
      (steps.length > 0 || d.points > 0) && (() => h("div", { class: "deeds" }, steps.map(need), d.points > 0 && deed(d.state === "mine" ? "done" : "missing", `Worth ${plural(d.points, "Legacy point")}`))));
  };
  const group = (g, key) => openable(key, { class: g.mine ? "line" : "line off" }, [h("div", { class: "grow" }, h("b", {}, g.name), g.others > 0 && h("div", { class: "faint small" }, `${g.others} finished by another character`)),
    h("span", { class: g.mine ? "small" : "faint small", style: { flex: "none" } }, `${g.mine} of ${g.total}`)],
    () => h("div", { class: "inside" }, g.subs.map(sub => group(sub, `${key}/${sub.name}`)), g.rows.map(d => one(d, `${key}//${d.name}`))));
  return h("section", { class: "stack" }, h("div", { class: "row" }, h("h2", { class: "grow" }, "Challenges"), h("span", { class: "gold" }, `${all.points}${all.most ? ` of ${all.most}` : ""} points earned`)),
    h("p", { class: "faint small" }, `Points are earned by all characters of ${src.mine ? "your" : "a"} Battle.net account together.`),
    !detailedChallenges() && h("p", { class: "dim small" }, "The groups of the game and what each challenge asks for aren't recorded yet. In WoW, type /reload, wait about ten seconds, then type /reload again."),
    h("div", { class: "hits" }, challengeGroups(c).map(g => group(g, `${who}/challenges/${g.name}`))));
}
/** Where the points are, and below that the challenges. Each can be shared without the other. */
function legacy(src, c, parts, unrecorded) {
  const talents = parts.legacy, finished = parts.challenges, there = p => p.state === "shown" || p.state === "empty";
  if (!there(talents) && !there(finished)) return unrecorded(talents.state === "unrecorded" ? "legacy" : "challenges");
  const trees = there(talents) ? legacyTrees(talents.from.c) : [];
  if (!trees.length && !there(finished)) return empty("legacy", NOTHING.legacy);
  return h("section", { class: "panel stack" }, talents.state === "private" && h("p", { class: "dim small" }, `${src.name} doesn't share Legacy talents.`),
    trees.length > 0 && h("div", { class: "trees", style: widest(trees) }, trees.map(talentTree)), there(finished) && challenges(src, finished.from.c, ident(src, c)));
}
const LATELY = 10;
/** The quest log, and below that what was finished. Each can be shared without the other. */
function quests(src, c, parts, unrecorded) {
  const log = parts.quests, past = parts.pastquests, there = p => p.state === "shown" || p.state === "empty";
  if (!there(log) && !there(past)) return unrecorded(log.state === "unrecorded" ? "quests" : "pastquests");
  return h("section", { class: "panel stack" }, there(log) && questLog(log.from.c, ident(src, c)), there(past) && questHistory(past.from.src, past.from.c, ident(src, c)));
}
function questLog(c, who) {
  const places = new Map();
  for (const q of c.quests) places.set(q.group || "Other", [...(places.get(q.group || "Other") || []), q]);
  const line = q => {
    const ready = q.steps.filter(s => s.done).length, [first] = q.steps, count = q.steps.length === 1 && first.most > 1 ? `${first.have} of ${first.most}` : q.steps.length > 1 ? `${ready} of ${q.steps.length}` : "";
    const state = QUEST_STATES[q.state];
    return openable(`${who}/quest/${q.id}`, { class: "line" }, [h("div", { class: "grow" }, questLink(q.id, q.name), q.level > 0 && h("div", { class: "faint small" }, `Level ${q.level}`)),
      h("span", { class: `${state[1]} side` }, q.state === "active" && count || state[0])],
      q.steps.length > 0 && (() => h("div", { class: "deeds" }, q.steps.map(s => deed(s.done ? "done" : "missing", s.text, h("span", { class: s.done ? "ok small" : "faint small" }, s.most > 1 ? `${s.have} of ${s.most}` : s.done ? "Done" : ""))))));
  };
  return h("section", { class: "stack" }, h("div", { class: "row" }, h("h2", { class: "grow" }, "Quest log"), h("span", { class: "dim small" }, plural(c.quests.length, "quest"))),
    !c.quests.length && h("p", { class: "dim small" }, "The quest log is empty."),
    [...places].map(([place, rows]) => h("div", {}, h("h3", { class: "dim small" }, place), h("div", { class: "hits" }, rows.map(line)))));
}
function questHistory(src, c, who) {
  // Those with a day are last, in the order they were handed in.
  const all = c.pastquests.map(one => pastQuest(src, one)), lately = all.filter(q => q.day).reverse(), key = `${who}/lately`, places = new Map();
  for (const q of all) places.set(q.place || "Other", [...(places.get(q.place || "Other") || []), q]);
  const done = (q, right) => deed("done", questLink(q.id, q.name), h("span", { class: "faint small" }, right));
  const group = ([place, rows]) => openable(`${who}/place/${place}`, { class: "line" }, [h("div", { class: "grow" }, h("b", {}, place)), h("span", { class: "faint small side" }, rows.length.toLocaleString())],
    () => h("div", { class: "deeds" }, rows.sort((a, b) => a.level - b.level || a.name.localeCompare(b.name)).map(q => done(q, [q.level > 0 && `Level ${q.level}`, q.day && dayText(q.day)].filter(Boolean).join(", ")))));
  return h("section", { class: "stack" }, h("div", { class: "row" }, h("h2", { class: "grow" }, "Quest history"), h("span", { class: "dim small" }, `${all.length.toLocaleString()} finished`)),
    !all.length ? h("p", { class: "dim small" }, "No quests finished yet.") : [
      lately.length < all.length && h("p", { class: "faint small" }, "The game doesn't say when a quest was finished, so only quests handed in since the addon started recording them have a day."),
      lately.length > 0 && h("div", {}, h("h3", { class: "dim small" }, "Finished lately"), h("div", { class: "deeds wide" }, lately.slice(0, opened.has(key) ? Infinity : LATELY).map(q => done(q, dayText(q.day)))),
        lately.length > LATELY && button(opened.has(key) ? "Show fewer" : `Show all ${lately.length.toLocaleString()}`, turn(key), { kind: "quiet small", id: `open-${key}` })),
      h("div", {}, h("h3", { class: "dim small" }, "By place"), h("div", { class: "hits" }, [...places].sort(([a], [b]) => (a === "Other") - (b === "Other") || a.localeCompare(b)).map(group)))]);
}
/** Everyone who knows each recipe, by profession and name. */
function knownBy() {
  const known = new Map();
  for (const e of everyone()) for (const p of e.c.professions) for (const id of p.recipes) {
    const key = `${p.name}\n${e.src.data.recipes[id]?.name}`;
    known.set(key, (known.get(key) || new Map()).set(ident(e.src, e.c), e));
  }
  return known;
}
function alsoKnown(who, { src, c }) {
  const others = [...who.values()].filter(e => ident(e.src, e.c) !== ident(src, c));
  return others.length > 0 && h("div", { class: "faint small cut", title: list(others.map(e => fullName(e.c))) }, "Also known by ",
    others.flatMap((e, i) => [i > 0 && ", ", h("span", { class: "named", style: classStyle(e.c) }, fullName(e.c))]));
}
/** The skills and the recipes can come from different shares of one friend. */
function professions(src, parts, unrecorded) {
  const skills = parts.professions, crafts = parts.recipes, known = knownBy();
  const names = professionNames([skills, crafts].filter(k => k.state === "shown").flatMap(k => k.from.c.professions));
  const rows = names.map(name => ({ name, skill: skills.state === "shown" && skills.from.c.professions.find(p => p.name === name && p.maxRank > 0),
    recipes: crafts.state === "shown" ? crafts.from.c.professions.find(p => p.name === name)?.recipes || [] : [] }));
  const note = {
    private: `${src.name} doesn't share recipes.`,
    unrecorded: src.mine ? "To add the recipes, open each profession's window once on this character." : `${src.name} hasn't recorded this character's recipes yet.`,
  }[crafts.state];
  if (!rows.length) return skills.state === "unrecorded" ? unrecorded("professions") : empty("professions", skills.state === "private" ? "No recipes learned" : NOTHING.professions);
  return [note && h("div", { class: "note dim" }, svg("recipes"), note), rows.map(({ name, skill, recipes }) => h("section", { class: "panel" },
    h("div", { class: "row" }, h("h2", { class: "grow" }, name), recipes.length > 0 && h("span", { class: "faint small" }, plural(recipes.length, "recipe")), skill && h("span", { class: "dim small" }, "Current skill level: ", h("b", {}, `${skill.rank} / ${skill.maxRank}`))),
    skill && h("div", { class: "bar", style: { "margin-top": "12px" } }, h("i", { style: { width: `${100 * skill.rank / skill.maxRank}%` } })),
    recipes.length > 0 && h("div", { class: "recipes" }, recipes.map(id => crafts.from.src.data.recipes[id]).filter(Boolean).sort((a, b) => a.name.localeCompare(b.name)).map(r => h("div", { class: "line" },
      tile(crafts.from.src, { id: r.itemID, count: 1, name: r.name, icon: r.icon }),
      h("div", {}, h("div", { class: "q cut", style: qualityStyle(crafts.from.src, r.itemID) }, r.name), h("div", { class: "faint small cut", title: materials(crafts.from.src, r) }, materials(crafts.from.src, r)), alsoKnown(known.get(`${name}\n${r.name}`), crafts.from))))))) ];
}

// ---- lists of items and recipes
/** A part of a page that can be redrawn without losing the search box. */
function live(draw, props) {
  const el = h("section", props);
  const update = () => el.replaceChildren(...[draw()].flat(9).filter(Boolean));
  update();
  return [el, update];
}
function searchBox(label, update) {
  return h("label", { class: "searchbox" }, svg("search"), h("input", { type: "search", id: "search", "aria-label": label, placeholder: label, value: query,
    oninput: e => { query = e.target.value; filters.shown = 100; const side = document.getElementById("find"); if (side) side.value = query; update(); } }));
}
/** A dropdown whose first option says what it filters, so it needs no label. */
function choose(label, key, options, then) {
  const none = key === "person" ? "all" : "";
  return h("select", { id: `filter-${key}`, class: filters[key] !== none && "set", "aria-label": label, onchange: e => { filters[key] = e.target.value; filters.shown = 100; then?.(); render(); } },
    options.map(([value, text, inside]) => inside
      ? h("optgroup", { label: text }, inside.map(([v, t]) => h("option", { value: v, selected: filters[key] === v }, t)))
      : h("option", { value, selected: filters[key] === value }, text)));
}
/** Whose, which WoW account, which character. Each one narrows the next. */
function scopePicks() {
  const personName = src => src.mine ? "Me" : src.name;
  // Options for one filter, under each person's name when there are several people.
  const options = (name, key, label) => {
    const people = new Map();
    for (const { src, c } of everyone()) {
      if (!inScope(src, c, name)) continue;
      const own = people.get(personName(src)) || new Map();
      people.set(personName(src), own.set(key(src, c), label(src, c)));
    }
    return people.size > 1 ? [...people].map(([who, own]) => ["", who, [...own]]) : [...people.values()].flatMap(own => [...own]);
  };
  const count = list => list.reduce((n, o) => n + (o[2]?.length ?? 1), 0);
  const persons = [...new Map(everyone().map(({ src }) => [src.person, personName(src)]))];
  const accounts = options("account", accountKey, (src, c) => accountLabel(src, c) || "Their characters");
  const named = everyone().some(({ src, c }) => inScope(src, c, "account") && accountLabel(src, c));
  return [
    persons.length > 1 && choose("Person", "person", [["all", "Everyone"], ...persons], () => { filters.account = filters.character = ""; }),
    named && count(accounts) > 1 && choose("WoW account", "account", [["", "Any account"], ...accounts], () => { filters.character = ""; }),
    people().length > 1 && choose("Character", "character", [["", "Any character"], ...options("character", ident, (src, c) => fullName(c))]),
  ];
}
const NO_FILTERS = { person: "all", account: "", character: "", where: "", quality: "", profession: "" };
const clearFilters = () => Object.entries(NO_FILTERS).some(([key, none]) => filters[key] !== none) &&
  button("Clear filters", () => { Object.assign(filters, NO_FILTERS); render(); }, { kind: "quiet", icon: "close" });
function table(rows, columns, none) {
  const column = columns.find(c => c.key === filters.sort) || columns[0];
  const by = (a, b) => { const x = column.value(a), y = column.value(b); return typeof x === "number" ? x - y : x.localeCompare(y); };
  rows.sort((a, b) => (filters.down ? -by(a, b) : by(a, b)) || a.name.localeCompare(b.name));
  if (!rows.length) return none();
  return h("div", { class: "panel", style: { padding: 0 } }, h("table", {},
    h("thead", {}, h("tr", {}, columns.map(c => h("th", { class: c.number ? "number" : c.spare && "spare", "aria-sort": c === column ? (filters.down ? "descending" : "ascending") : undefined },
      h("button", { onclick: () => { filters.down = c === column ? !filters.down : !!c.number; filters.sort = c.key; render(); } }, c.label, c === column && svg(filters.down ? "arrowDown" : "up", true)))))),
    h("tbody", {}, rows.slice(0, filters.shown).map(r => h("tr", {}, columns.map(c => h("td", { class: c.number ? "number" : c.spare && "spare" }, c.show(r))))))),
  rows.length > filters.shown && h("div", { class: "row", style: { padding: "14px 20px" } }, button(`Show more of ${rows.length.toLocaleString()}`, () => { filters.shown += 200; render(); })));
}
const things = r => tile(r.src, { id: r.id, count: 1, name: r.name, link: r.link, icon: r.icon });
const nameCell = r => h("div", { class: "line name" }, things(r), h("div", {}, h("div", { class: "q", style: qualityStyle(r.src, r.id) }, r.name), r.kind && h("div", { class: "faint small" }, r.kind)));

/** Why a list is empty: nothing matches, nobody shares it, or it was never recorded. */
function nothingFound(icon, parts, what) {
  const chosen = people().filter(({ src, c }) => inScope(src, c));
  const states = chosen.flatMap(({ src, c }) => parts.map(p => part(src, c, p).state));
  const friend = chosen[0] && !chosen[0].src.mine && chosen.every(e => e.src.person === chosen[0].src.person) && chosen[0].src.name;
  if (friend && states.every(s => s === "private")) return empty("lock", `${friend} doesn't share ${what}`);
  if (!states.includes("shown")) return states.includes("empty") ? empty(icon, `No ${what} here`) :
    empty(icon, `No ${what} recorded yet`, what === "recipes" ? "Open each profession's window once in the game, then log out." : "Log in to the game with the addon on, then log out.");
  return empty("search", `No ${what} match`, "Try fewer words, or clear the filters.");
}
function itemsPage() {
  const columns = [
    { key: "name", label: "Item", value: r => r.name, show: nameCell },
    { key: "where", label: "Who has it", value: r => fullName([...r.places.values()][0].c), show: r => chips(holders(r), p => chip(p, p.text)) },
    { key: "quality", label: "Quality", spare: true, value: r => r.quality, show: r => h("span", { class: "dim" }, QUALITY_NAMES[r.quality] || "") },
    { key: "level", label: "Level", number: true, value: r => r.level, show: r => r.level || "" },
    { key: "total", label: "Count", number: true, value: r => r.total, show: r => r.total.toLocaleString() },
  ];
  const [list, update] = live(() => table(itemRows(), columns, () => nothingFound("items", ["gear", "bags", "bank", "mail"], "items")));
  return h("div", { class: "page" }, heading("Items"), h("div", { class: "tools" }, searchBox("Name, type or stat", update), scopePicks(),
    choose("Where", "where", [["", "Anywhere"], ["Wearing", "Wearing"], ["Bags", "Bags"], ["Bank", "Bank"], ["Mail", "Mail"]]),
    choose("Quality", "quality", [["", "Any quality"], ...QUALITY_NAMES.slice(1).map((q, i) => [String(i + 1), i === 4 ? q : `${q} or better`])]), clearFilters()), list);
}
function recipesPage() {
  const names = professionNames(everyone().flatMap(e => e.c.professions.filter(p => p.recipes.length)));
  if (filters.profession && !names.includes(filters.profession)) filters.profession = "";
  const columns = [
    { key: "name", label: "Recipe", value: r => r.name, show: nameCell },
    { key: "who", label: "Known by", value: r => fullName(r.who[0].c), show: r => chips(r.who, w => chip(w)) },
    { key: "profession", label: "Profession", value: r => r.profession, show: r => r.profession },
    { key: "materials", label: "Materials", value: r => materials(r.src, r.recipe), show: r => h("span", { class: "dim small" }, materials(r.src, r.recipe)) },
  ];
  const [list, update] = live(() => table(recipeRows(), columns, () => nothingFound("recipes", ["recipes"], "recipes")));
  return h("div", { class: "page" }, heading("Recipes"), h("div", { class: "tools" }, searchBox("Recipe or material", update), scopePicks(),
    names.length > 1 && choose("Profession", "profession", [["", "Any profession"], ...names.map(p => [p, p])]), clearFilters()), list);
}

function progressPage() {
  const line = r => openable(`all/${r.group}/${r.name}`, { class: "line" }, [progressIcon(r), h("div", {}, h("b", {}, r.name), h("div", { class: "faint small" }, r.key)), progressChips(r)], r.all.length > 0 && (() => deedsOfAll(r)));
  const [list, update] = live(() => {
    const rows = progressRows();
    return rows.length ? h("section", { class: "panel stack" }, byProgressGroup(rows).map(group => progressGroup(group, r => r.who.length > 0, line, "all")))
      : nothingFound("progress", ["progress"], "progress");
  });
  return h("div", { class: "page" }, heading("Progress", "Who can enter what, and how far everyone is."), h("div", { class: "tools" }, searchBox("Raid, key, quest or name", update), scopePicks(), clearFilters()), list);
}
const progressChips = r => r.who.length ? chips(r.who, w => chip(w, w.p.state === "ready" ? (isKey(w.p) ? "ready" : "done") : progressText(w.p).toLowerCase()), 4) : h("div", { class: "chips" }, h("span", { class: "faint small" }, "Nobody yet"));

// ---- everything at once
const SOME = 6;
function searchPage() {
  const keep = { ...filters };
  Object.assign(filters, { where: "", quality: "", profession: "" });
  const found = { characters: characterRows(), professions: professionRows(), items: itemRows(), recipes: recipeRows(), progress: progressRows(), talents: talentRows(), reputation: reputationRows(), legacy: legacyRows(), quests: questRows() };
  Object.assign(filters, keep);
  // Matches in the name come before matches in a tooltip or a list of materials.
  const matches = matcher();
  for (const rows of Object.values(found)) {
    const named = new Map(rows.map(r => [r, matches(r.name)]));
    rows.sort((a, b) => named.get(b) - named.get(a) || b.quality - a.quality || a.name.localeCompare(b.name));
  }
  const some = (key, title, rows, draw, all) => rows.length > 0 && h("section", { class: "panel" },
    h("div", { class: "row", style: { "margin-bottom": "8px" } }, h("h2", { class: "grow" }, title, " ", h("span", { class: "faint" }, rows.length.toLocaleString())),
      all && rows.length > SOME && button("See all", () => go({ name: key }), { kind: "quiet small" })),
    h("div", { class: "hits" }, rows.slice(0, all ? SOME : 30).map(draw)));
  const nothing = Object.values(found).every(rows => !rows.length);
  return h("div", { class: "page" }, heading(`Results for “${query.trim()}”`), h("div", { class: "tools" }, scopePicks(), clearFilters()),
    nothing ? empty("search", "Nothing matches", "Try fewer words, or part of a name. Stats like “strength” work too.") : [
      some("characters", "Characters", found.characters, ({ src, c }) => h("div", { class: "line" }, crest(c), h("div", {}, h("div", { class: "named", style: classStyle(c) }, h("b", {}, fullName(c))), h("div", { class: "faint small" }, about(c))), h("div", { class: "chips" }, chip({ src, c }, "Open")))),
      some("items", "Items", found.items, r => h("div", { class: "line" }, things(r), h("div", {}, h("div", { class: "q", style: qualityStyle(r.src, r.id) }, r.name), h("div", { class: "faint small" }, [r.kind, r.total > 1 && `${r.total.toLocaleString()} in all`].filter(Boolean).join(", "))), chips(holders(r), p => chip(p, p.text), 4)), true),
      some("recipes", "Recipes", found.recipes, r => h("div", { class: "line" }, things(r), h("div", {}, h("div", { class: "q", style: qualityStyle(r.src, r.id) }, r.name), h("div", { class: "faint small" }, `${r.profession}: ${materials(r.src, r.recipe)}`)), chips(r.who, w => chip(w), 4)), true),
      some("progress", "Progress", found.progress, r => h("div", { class: "line" }, progressIcon(r) || h("div", { class: "tile" }, svg("progress")), h("div", {}, h("b", {}, r.name), h("div", { class: "faint small" }, r.key)), progressChips(r)), true),
      some("talents", "Talents", found.talents, r => h("div", { class: "line" }, h("div", { class: "tile" }, r.icon ? image(gameIcon(r.icon)) : svg("talents")),
        h("div", {}, h("b", {}, r.name), h("div", { class: "faint small" }, `${r.group} talent`)), chips(r.who, w => chip(w, w.note), 4))),
      some("reputation", "Reputation", found.reputation, r => h("div", { class: "line" }, h("div", { class: "tile" }, svg("reputation")),
        h("div", {}, h("b", {}, r.name), h("div", { class: "faint small" }, r.group)), chips(r.who, w => chip(w, w.note), 4))),
      some("quests", "Quests", found.quests, r => h("div", { class: "line" }, h("div", { class: "tile" }, svg("quests")),
        h("div", {}, questLink(r.id, r.name), h("div", { class: "faint small" }, r.group)), chips(r.who, w => chip(w, w.note), 4))),
      some("legacy", "Legacy", found.legacy, r => h("div", { class: "line" }, r.icon ? h("div", { class: "tile" }, image(gameIcon(r.icon))) : h("div", { class: "tile" }, svg(r.what === "talent" ? "legacy" : "challenges")),
        h("div", {}, h("b", {}, r.name), h("div", { class: "faint small" }, r.what === "talent" ? `${r.group} talent` : `Challenge. ${r.group}`)), chips(r.who, w => chip(w, w.note), 4))),
      some("professions", "Professions", found.professions, r => h("div", { class: "line" }, h("div", { class: "tile" }, svg("professions")), h("div", {}, h("b", {}, r.name)), chips(r.who, w => chip(w, w.rank || "")))),
    ]);
}
