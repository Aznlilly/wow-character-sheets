"use strict";
const invoke = (name, args) => window.__TAURI__.core.invoke(name, args);

const CLASS_COLORS = {
  WARRIOR: "#d6a878", PALADIN: "#f48cba", HUNTER: "#abd473", ROGUE: "#fff468", PRIEST: "#ffffff",
  SHAMAN: "#4d94ff", MAGE: "#3fc7eb", WARLOCK: "#a5a6f6", DRUID: "#ff9a3c",
};
const QUALITY = ["#9d9d9d", "#e8e8e8", "#3ddc47", "#4aa3ff", "#c57bff", "#ff9c33"];
const QUALITY_NAMES = ["Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary"];
const SLOTS = {
  1: "Head", 2: "Neck", 3: "Shoulder", 15: "Back", 5: "Chest", 4: "Shirt", 19: "Tabard", 9: "Wrist",
  10: "Hands", 6: "Waist", 7: "Legs", 8: "Feet", 11: "Ring", 12: "Ring", 13: "Trinket", 14: "Trinket",
  16: "Main hand", 17: "Off hand", 18: "Ranged",
};
const LEFT = [1, 2, 3, 15, 5, 4, 19, 9], RIGHT = [10, 6, 7, 8, 11, 12, 13, 14], WEAPONS = [16, 17, 18];
/** The parts of a character that can be shared: key, name, and what it holds. */
const PARTS = [
  ["experience", "Experience", "How far they are in their level, and how rested"],
  ["gear", "Gear", "What they wear, with item levels"],
  ["bags", "Bags", "Everything they carry"],
  ["bank", "Bank", "Everything in the bank"],
  ["mail", "Mail", "Items waiting in the mail, never who sent them"],
  ["professions", "Professions", "Which ones, and how high"],
  ["recipes", "Recipes", "What they can make, with materials"],
  ["progress", "Progress", "Raids, keys, class and dungeon quests, riding"],
  ["quests", "Quest log", "The quests they are on, and how far along"],
  ["pastquests", "Quest history", "Every quest they finished"],
  ["talents", "Talents", "Where the points of their class are"],
  ["reputation", "Reputation", "What each faction thinks of them"],
  ["legacy", "Legacy talents", "Their three trees, and where the points are"],
  ["challenges", "Legacy challenges", "What is finished, and how many points were earned"],
  ["gold", "Gold", "Each character's gold and the total"],
  ["history", "Gold history", "What they had at the end of each day, as a graph"],
];
/** Makes no sense, and isn't shared, without the other one. */
const NEEDS = { history: "gold" };
const withNeeds = parts => new Set([...parts].filter(key => !NEEDS[key] || new Set(parts).has(NEEDS[key])));
/** What some of them say about more than the characters that are shared, shown as soon as they are turned on. */
const PART_NOTES = {
  pastquests: "It also shows on which days quests were finished, and so when a character was played.",
  legacy: "All your characters earn points together, so many points on a low level can hint at others.",
  challenges: "Challenges and points count for your whole Battle.net account. Whoever sees them could work out that you have characters or accounts you haven't shared.",
  history: "It also shows on which days a character's gold changed, and so when it was played.",
};
const lower = label => label.toLowerCase().replace(/^legacy/, "Legacy");
const partName = key => PARTS.find(p => p[0] === key)[1];
const manyAccounts = () => state.accounts.length > 1;
const accountName = id => state.accounts.find(a => a.id === id)?.name || "Unknown account";

let state = null;
// Where characters come from: first this computer, then each friend's sheet.
let sources = [];
let page = { name: "characters" };
let query = "", tab = "gear";
const filters = { person: "all", account: "", character: "", where: "", quality: "", profession: "", sort: "name", down: false, shown: 100 };
let draft = null; // the choices for the sheet being edited, see sharing.js
let busy = "", startsWithWindows = false, inAppMenu = null;

// ---- helpers. All text goes in as text, never as HTML: names, mail and friends' sheets are written by other people.
function h(tag, props, ...children) {
  const el = document.createElement(tag);
  for (const [key, value] of Object.entries(props || {})) {
    if (value === undefined || value === null || value === false) continue;
    if (key.startsWith("on")) el.addEventListener(key.slice(2), value);
    else if (key === "style") for (const [k, v] of Object.entries(value)) el.style.setProperty(k, v);
    else if (key === "value" || key === "checked" || key === "disabled" || key === "selected") el[key] = value;
    else el.setAttribute(key, value === true ? "" : value);
  }
  el.append(...children.flat(9).filter(c => c !== null && c !== undefined && c !== false));
  return el;
}
function svg(name, small) {
  const make = (tag, attributes) => {
    const el = document.createElementNS("http://www.w3.org/2000/svg", tag);
    for (const [key, value] of Object.entries(attributes)) el.setAttribute(key, value);
    return el;
  };
  const el = make("svg", { viewBox: "0 0 24 24", class: small ? "icon s" : "icon", "aria-hidden": "true" });
  el.append(...ICONS[name].map(([tag, attributes]) => make(tag, attributes)));
  return el;
}
const button = (label, onclick, { kind = "", icon, disabled, title, id } = {}) =>
  h("button", { class: `btn ${kind}`, onclick, disabled: !!disabled, title, "aria-label": label ? undefined : title, id }, icon && svg(icon, true), label);
const toggle = (id, on, change, label, disabled) => h("input", { type: "checkbox", role: "switch", class: "switch", id, checked: on, disabled: !!disabled, "aria-label": label, onchange: e => change(e.target.checked) });
/** One choice: what it is, what it does, and a switch at the end. */
const option = (id, icon, title, help, on, change, disabled) => h("label", { class: "option" }, icon && svg(icon),
  h("div", {}, h("h3", {}, title), help && h("p", {}, help)), toggle(id, on, change, title, disabled));
const empty = (icon, title, text, action) => h("div", { class: "panel empty" }, svg(icon), h("h2", {}, title), text && h("p", {}, text), action);
const heading = (title, text, ...actions) => h("header", { class: "head" }, h("div", {}, h("h1", {}, title), text && h("p", {}, text)), actions.length > 0 && h("div", { class: "row" }, actions));
const fullName = c => c.surname ? `${c.name} ${c.surname}` : c.name;
const classStyle = c => ({ "--class": CLASS_COLORS[c.classFile] || "#c9c4b8" });
const item = (src, id) => src.data.items[id] || {};
const itemName = (src, s) => s.name || item(src, s.id).name || `Item ${s.id}`;
const qualityOf = (src, id) => item(src, id).quality ?? 1;
const qualityStyle = (src, id) => ({ "--q": QUALITY[qualityOf(src, id)] || QUALITY[1] });
const plural = (n, word) => `${n.toLocaleString()} ${word}${n === 1 ? "" : "s"}`;
const initials = name => name.split(/\s+/).filter(w => /^[\p{Lu}\d]/u.test(w)).slice(0, 2).map(w => w[0]).join("") || "?";
const shares = (src, c, part) => src.mine || (src.sections.includes(part) && !c.private.includes(part));
/** What is known about one part of a character: "shown", "empty", "unrecorded" or "private". A friend can
    share one character in several sheets, so `from` is the sheet that says the most. */
function part(src, c, name) {
  const states = everyone().filter(e => ident(e.src, e.c) === ident(src, c)).map(e => ({ from: e,
    state: !shares(e.src, e.c, name) ? "private" : e.c.unrecorded.includes(name) ? "unrecorded" : isEmpty(e.c, name) ? "empty" : "shown" }));
  // Of what is known, the newest copy counts: a friend can share a sheet and in the game too.
  const rank = s => s.state === "private" ? 2 : s.state === "unrecorded" ? 1 : 0;
  return states.sort((a, b) => rank(a) - rank(b) || seenAt(b.from.c, name) - seenAt(a.from.c, name))[0];
}
/** The app speaks English, so months do too. The rest is how this computer writes dates. */
const DATES = navigator.language.startsWith("en") ? [] : "en-GB";
const possible = at => at <= Date.now() / 1000 + 600;
/** When something was recorded, for one part if that is known. What claims to come from the future proves nothing,
    and the gold history is worked out later, also for characters nobody played. */
function seenAt(c, name) {
  const at = c.scanned[name] ?? (name === "gold" ? c.scanned.character : undefined) ?? Math.max(0, ...Object.entries(c.scanned).filter(([key, at]) => key !== "history" && possible(at)).map(([, at]) => at));
  return possible(at) ? at : 0;
}
function isEmpty(c, name) {
  if (name === "gear") return !Object.keys(c.gear).length;
  if (name === "bags" || name === "bank") return c[name].every(bag => !Object.keys(bag.slots).length);
  if (name === "mail") return !c.mail.length;
  if (name === "professions") return !c.professions.length;
  if (name === "recipes") return c.professions.every(p => !p.recipes.length);
  if (name === "progress") return !c.progress.length;
  if (name === "talents") return c.talents.every(t => !t.talents.length);
  if (name === "experience") return !c.experience.most;
  if (name === "reputation") return !c.reputation.length;
  if (name === "legacy") return c.legacy.every(t => !t.talents.length);
  if (name === "quests" || name === "pastquests") return !c[name].length;
  if (name === "challenges") return !c.challenges.done.length && !c.challenges.points;
  return false;
}
const list = (words, and = "and") => words.length < 2 ? words.join("") : `${words.slice(0, -1).join(", ")} ${and} ${words.at(-1)}`;

const DAY = 86400;
function ago(seconds) {
  if (!seconds) return "never";
  const s = Date.now() / 1000 - seconds;
  const format = new Intl.RelativeTimeFormat("en", { numeric: "auto" });
  if (s < 60) return "just now";
  if (s < 3600) return format.format(-Math.floor(s / 60), "minute");
  if (s < 86400) return format.format(-Math.floor(s / 3600), "hour");
  return format.format(-Math.floor(s / 86400), "day");
}
/** A day and time on this computer's clock. What is stored and shared is always UTC. */
function clock(seconds) {
  const at = new Date(seconds * 1000), now = new Date();
  const days = Math.round((new Date(now).setHours(0, 0, 0, 0) - new Date(at).setHours(0, 0, 0, 0)) / (DAY * 1000));
  const day = days <= 0 ? "today" : days === 1 ? "yesterday"
    : at.toLocaleDateString(DATES, { day: "numeric", month: "short", year: at.getFullYear() === now.getFullYear() ? undefined : "numeric" });
  return `${day}, ${at.toLocaleTimeString([], { hour: "numeric", minute: "2-digit" })}`;
}
/** How far a character is in its level and how much rested XP it has by now, as parts of a level. Null at the
    highest level. Rested XP keeps growing while logged out, which only the game's servers see: 5% of a level every
    8 hours in an inn or a city, a quarter of that elsewhere, up to one and a half levels. Each rank of the Legacy
    talent "Well Rested" makes both 4% more, as far as that talent is known. */
function experience(src, c) {
  const known = part(src, c, "experience");
  if (known.state !== "shown") return null;
  const { now, most, rested, resting } = known.from.c.experience, at = seenAt(known.from.c, "experience");
  const trees = part(src, c, "legacy"), ranks = trees.state === "shown" ? Math.min(trees.from.c.legacy.flatMap(t => t.talents).find(t => t.name === "Well Rested")?.rank || 0, 5) : 0;
  const more = 1 + .04 * ranks, full = 1.5 * more;
  const then = rested / most, pace = .05 / (8 * 3600) * more * (resting ? 1 : .25);
  const by = at ? Math.max(then, Math.min(full, then + Math.max(Date.now() / 1000 - at, 0) * pace)) : then;
  const topped = by >= full - .0005, about = !topped && by - then >= .005, share = Math.min(now / most, 1), percent = `${Math.floor(share * 100 + 1e-4)}%`;
  const rest = topped ? `Fully rested, ${Math.round(by * 100)}%` : by >= .005 ? `Rested ${about ? "~" : ""}${Math.round(by * 100)}%` : "Not rested";
  // What is left when this level is done, in levels of this size. The highest level needs none.
  const over = Math.max(0, Math.min(share + by - 1, 59 - c.level, 2)), further = Math.floor(over);
  const hours = Math.max(Math.round((full - by) / pace / 3600), 1);
  const tip = [`${now.toLocaleString()} of ${most.toLocaleString()} XP`, `${about ? "About " : ""}${Math.round(by * most).toLocaleString()} rested XP. Kills give double XP until it is used up. It is full at ${Math.round(full * 100)}% of a level${ranks ? `, with ${ranks} in Well Rested` : ""}.`,
    over >= .005 && `It lasts until about ${Math.round((over - further) * 100)}% into level ${c.level + 1 + further}.`,
    at && !topped && `${about ? "Worked out from when they logged out" : "Logged out"} ${resting ? "in an inn or a city" : "outside an inn or city"}. Full in about ${hours < 48 ? plural(hours, "hour") : `${Math.round(hours / 24)} days`}.`].filter(Boolean).join("\n");
  return { share, percent, rest, rested: by, over, tip, next: c.level > 0 ? `${percent} to level ${c.level + 1}` : percent };
}
const restNote = one => h("span", { class: one.rested >= .005 ? "rested" : undefined }, one.rested >= .005 && svg("moon", true), one.rest);
/** The bar of this level, and a thin line below for each further level the rested XP reaches into. */
const meter = one => h("div", { class: "meters", "aria-hidden": "true" },
  h("div", { class: "meter" }, h("i", { style: { width: `${one.share * 100}%` } }),
    one.rested >= .005 && one.share < .99 && h("i", { class: one.over >= .005 ? "rest" : "rest end", style: { width: `${Math.min(one.rested, 1 - one.share) * 100}%` } })),
  [one.over, one.over - 1].filter(part => part >= .005).map((part, i, all) => h("div", { class: "meter thin" }, h("i", { class: i === all.length - 1 ? "rest end" : "rest", style: { width: `${Math.min(part, 1) * 100}%` } }))));
function money(copper) {
  return `${Math.floor(copper / 10000).toLocaleString()}g ${Math.floor(copper / 100) % 100}s`;
}
let toastTimer;
function toast(text, bad) {
  const el = document.getElementById("toast");
  el.textContent = text;
  el.className = bad ? "on bad" : "on";
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => { el.className = ""; }, bad ? 9000 : 3500);
}
async function act(label, work, done) {
  if (busy) return;
  busy = label;
  render();
  try {
    await work();
    if (typeof done === "function") { await refresh(); done = done(); }
    if (done) toast(done);
  } catch (e) {
    toast(String(e), true);
  }
  busy = "";
  await refresh();
}

const tips = new WeakMap(), notes = new WeakMap();
/** Gives something a tooltip of plain words. */
function explain(el, name, sub, about) {
  el.classList.add("explained");
  notes.set(el, [name, sub, about]);
  return el;
}
function tile(src, stack, slotName) {
  if (!stack) return h("div", { class: "tile empty", "aria-label": slotName ? `${slotName}: empty` : undefined });
  const name = itemName(src, stack);
  const el = h("div", { class: "tile", style: qualityStyle(src, stack.id), "aria-label": name },
    initials(name), icon(src, stack), stack.count > 1 && h("span", { class: "n" }, stack.count));
  tips.set(el, { src, stack, name });
  return el;
}
const tooltip = (src, stack) => src.data.tooltips[stack.link] || src.data.tooltips[`item:${stack.id}`];
/** What the game's own tooltip says, or the item's type until that's recorded. */
function details(src, stack) {
  const info = item(src, stack.id);
  const lines = tooltip(src, stack);
  if (!lines) return [h("div", { class: "dim" }, [info.type, info.subType].filter(Boolean).join(", "))];
  const colored = color => color && { style: { color: `#${color}` } };
  return lines.map(l => h("div", { class: "pair" }, h("span", colored(l.color), l.left), l.right && h("span", colored(l.rightColor), l.right)));
}
const tip = document.getElementById("tip");
document.addEventListener("mousemove", e => {
  const explained = notes.get(e.target.closest?.(".explained"));
  if (explained) {
    const [name, sub, about] = explained;
    tip.replaceChildren(h("b", {}, name), sub ? h("div", { class: "coin" }, sub) : "", about ? h("div", { class: "dim" }, about) : "");
    showTip(e);
    return;
  }
  const hover = tips.get(e.target.closest?.(".tile"));
  if (!hover) { tip.style.display = "none"; return; }
  const { src, stack, name } = hover, info = item(src, stack.id);
  tip.replaceChildren(
    h("div", { class: "q", style: qualityStyle(src, stack.id) }, name),
    info.itemLevel > 1 && h("div", { class: "coin" }, `Item level ${info.itemLevel}`) || "",
    ...details(src, stack),
    stack.count > 1 ? h("div", {}, `${stack.count} in this stack`) : "");
  showTip(e);
});
function showTip(e) {
  tip.style.display = "block";
  tip.style.left = Math.min(e.clientX + 14, innerWidth - tip.offsetWidth - 8) + "px";
  tip.style.top = Math.min(e.clientY + 14, innerHeight - tip.offsetHeight - 8) + "px";
}

// ---- pictures from Blizzard
// What has no picture yet gets an error, so wait before asking again.
const failed = new Map();
function image(src) {
  if (!src || Date.now() - (failed.get(src) || 0) < 3600e3) return null;
  return h("img", { src, alt: "", referrerpolicy: "no-referrer",
    onerror: e => { failed.set(src, Date.now()); e.target.remove(); } });
}
/** The whole figure without the empty space around it, which the app cuts off.
    Undefined while it's on its way, null when the armory has none. */
const figures = new Map();
function figure(address) {
  if (!address) return null;
  const known = figures.get(address);
  if (!known || known.old) {
    figures.set(address, { ...known, old: false });
    invoke("figure", { picture: address }).catch(() => null).then(shape => {
      const changed = figures.get(address).shape !== shape;
      figures.set(address, { shape });
      if (changed) render();
    });
  }
  return known?.shape;
}
const gameIcon = number => `https://render.worldofwarcraft.com/forever-us/icons/56/${number}.jpg`;
function icon(src, stack) {
  const number = item(src, stack.id).icon || stack.icon;
  return image(number && gameIcon(number));
}
const crest = (c, size = "") => h("span", { class: `crest ${size}`, style: classStyle(c) }, c.name[0], image(c.picture && `${c.picture}-avatar.jpg`));

/** Gold of everyone given who shares it, counting each character once. Null when nobody does. */
function gold(list) {
  const each = new Map();
  for (const { src, c } of list) {
    const { state, from } = part(src, c, "gold");
    if (state !== "private") each.set(ident(src, c), from.c.money);
  }
  return each.size ? [...each.values()].reduce((a, b) => a + b, 0) : null;
}
/** Characters under a heading per person and WoW account, with that account's gold. */
function groups(list) {
  return [...Map.groupBy(list, ({ src, c }) => accountKey(src, c)).values()].map(people => {
    const { src, c } = people[0], account = accountLabel(src, c);
    // Gold can be missing for some: say so instead of passing the rest off as everything.
    return { src, account, people, gold: gold(people), partial: people.some(e => part(e.src, e.c, "gold").state === "private") };
  });
}

// ---- everyone, everywhere
const everyone = () => sources.flatMap(src => src.data.characters.map(c => ({ src, c })));
/** Everyone once, also when a friend shares a character in several sheets. */
const people = () => {
  const newest = new Map();
  for (const e of everyone()) {
    const key = ident(e.src, e.c), other = newest.get(key);
    if (!other || seenAt(e.c) > seenAt(other.c)) newest.set(key, e);
  }
  // The owner first, then friends as they were added, each with their accounts together.
  const persons = [...new Set(sources.map(s => s.person))], own = state.accounts.map(a => a.id);
  const place = new Map([...newest.values()].map(e => [e, [persons.indexOf(e.src.person), e.src.mine ? own.indexOf(e.c.account) : accountLabel(e.src, e.c)]]));
  return [...newest.values()].sort((a, b) => {
    const [p, x] = place.get(a), [q, y] = place.get(b);
    return p - q || (x < y ? -1 : x > y ? 1 : 0);
  });
};
function find(guid) {
  return everyone().find(e => e.c.guid === guid);
}
/** The WoW account a character is on, by the name its owner gave it. Empty when there's nothing to tell apart. */
function accountLabel(src, c) {
  if (src.mine) return manyAccounts() ? accountName(c.account) : "";
  // Another sheet of the same friend may be the one that names the account.
  return c.account || everyone().find(e => e.c.account && ident(e.src, e.c) === ident(src, c))?.c.account || "";
}
const accountKey = (src, c) => `${src.person}\n${accountLabel(src, c)}`;
/** One key per character, also when a friend shares it in two sheets. */
const ident = (src, c) => src.mine ? c.guid : `${src.person}\n${fullName(c)}`;
const FILTERS = [["person", src => src.person], ["account", accountKey], ["character", ident]];
/** Whether a character passes the person, account and character filters, up to one of them. */
function inScope(src, c, upTo = "") {
  for (const [name, key] of FILTERS) {
    if (name === upTo) return true;
    if (filters[name] && filters[name] !== "all" && filters[name] !== key(src, c)) return false;
  }
  return true;
}
/** Forgets a choice that no longer exists, such as a friend who was removed. */
function checkScope() {
  for (const [name, key] of FILTERS) {
    if (filters[name] && filters[name] !== "all" && !everyone().some(({ src, c }) => key(src, c) === filters[name])) filters[name] = name === "person" ? "all" : "";
  }
}
function* stacks(c) {
  for (const s of Object.values(c.gear)) yield ["Wearing", s];
  for (const bag of c.bags) for (const s of Object.values(bag.slots)) yield ["Bags", s];
  for (const bag of c.bank) for (const s of Object.values(bag.slots)) yield ["Bank", s];
  for (const m of c.mail) for (const s of m.items) yield ["Mail", s];
}
function matcher() {
  const words = query.toLowerCase().split(/\s+/).filter(Boolean);
  return (...texts) => { const all = texts.filter(Boolean).join(" ").toLowerCase(); return words.every(w => all.includes(w)); };
}
const written = new WeakMap();
/** Everything in an item's tooltip, so a search for "strength" finds it. */
function tooltipText(src, s) {
  const lines = tooltip(src, s);
  if (!lines) return "";
  if (!written.has(lines)) written.set(lines, lines.flatMap(l => [l.left, l.right]).filter(Boolean).join(" "));
  return written.get(lines);
}
/** Items by name, with every place each one is. */
function itemRows() {
  const matches = matcher(), rows = new Map();
  for (const { src, c } of everyone()) {
    if (!inScope(src, c)) continue;
    // Only the copy that counts, when a friend shares this in more than one way.
    const counts = src.mine ? null : new Set([["Wearing", "gear"], ["Bags", "bags"], ["Bank", "bank"], ["Mail", "mail"]].filter(([, key]) => part(src, c, key).from.src === src).map(([where]) => where));
    for (const [where, s] of stacks(c)) {
      if (counts && !counts.has(where)) continue;
      const info = item(src, s.id), name = itemName(src, s), quality = qualityOf(src, s.id);
      if (filters.where && filters.where !== where) continue;
      if (filters.quality !== "" && quality < Number(filters.quality)) continue;
      if (!matches(name, info.type, info.subType, tooltipText(src, s))) continue;
      const row = rows.get(name) || { name, src, id: s.id, link: s.link, quality, kind: info.subType || info.type || "", level: info.itemLevel || 0, total: 0, places: new Map() };
      const at = ident(src, c) + where, place = row.places.get(at) || { src, c, where, count: 0 };
      row.total += s.count;
      place.count += s.count;
      row.places.set(at, place);
      rows.set(name, row);
    }
  }
  return [...rows.values()];
}
/** Recipes by profession and name, with everyone who knows each one. */
function recipeRows() {
  const matches = matcher(), rows = new Map();
  for (const { src, c } of everyone()) {
    if (!inScope(src, c)) continue;
    for (const p of c.professions) for (const id of p.recipes) {
      const r = src.data.recipes[id];
      if (!r || (filters.profession && filters.profession !== p.name) || !matches(r.name, p.name, materials(src, r))) continue;
      const key = `${p.name}\n${r.name}`;
      const row = rows.get(key) || { name: r.name, src, id: r.itemID, icon: r.icon, quality: qualityOf(src, r.itemID), profession: p.name, recipe: r, who: [] };
      if (!row.who.some(w => ident(w.src, w.c) === ident(src, c))) row.who.push({ src, c });
      rows.set(key, row);
    }
  }
  return [...rows.values()];
}
// The groups of the addon, in its order. The ones with a key say "Ready" instead of "Done".
const PROGRESS_GROUPS = [["boss", "Raid progress"], ["raid", "Raid attunements"], ["door", "Dungeon doors"], ["shortcut", "Wings and shortcuts"], ["summon", "Boss summons"],
  ["unlock", "Riding and unlocks"], ["class", "Class quests"], ["dungeon", "Dungeon quests"], ["later", "Not open yet"]];
const isKey = p => ["raid", "door", "shortcut", "summon", "later"].includes(p.group);
const PROGRESS_RANK = ["ready", "missing", "started", "none"];
function progressText(p) {
  if (p.state === "started" && p.steps > 1) return `${p.step} of ${p.steps}`;
  if (p.state === "ready") return isKey(p) ? "Ready" : "Done";
  return p.state === "missing" ? "Key missing" : p.state === "started" ? "Started" : "Not started";
}
/** Raids count bosses that were ever beaten. The week ends when the raid resets, played or not. */
const thisWeek = p => p.group !== "boss" ? "" : p.reset * 1000 > Date.now()
  ? `This week: ${p.week} of ${p.steps}, until ${new Date(p.reset * 1000).toLocaleDateString(undefined, { month: "short", day: "numeric" })}` : "This week: none";
/** Everything to reach, with how far each character is. Friends only send what they started. */
function progressRows() {
  const matches = matcher(), rows = new Map(), asked = new Set();
  for (const { src, c } of everyone()) {
    if (!inScope(src, c) || asked.has(ident(src, c))) continue;
    asked.add(ident(src, c));
    const { state, from } = part(src, c, "progress");
    if (state !== "shown") continue;
    for (const p of from.c.progress) {
      const key = `${p.group}\n${p.name}`;
      const row = rows.get(key) || { ...p, quality: 1, who: [], all: [] };
      row.icon ??= p.icon;
      if (p.state !== "none") row.who.push({ src, c, p });
      if (p.parts?.length) row.all.push({ src, c, p });
      rows.set(key, row);
    }
  }
  const found = [...rows.values()].filter(r => matches(r.name, r.key, PROGRESS_GROUPS.find(g => g[0] === r.group)?.[1], ...r.who.map(w => fullName(w.c))));
  for (const r of found) r.who.sort((a, b) => PROGRESS_RANK.indexOf(a.p.state) - PROGRESS_RANK.indexOf(b.p.state) || b.p.step - a.p.step);
  return found;
}
/** The rows under their headings. Groups of a newer addon come last. */
function byProgressGroup(rows) {
  const known = PROGRESS_GROUPS.map(([key, title]) => [title, rows.filter(r => r.group === key), key]);
  return [...known, ["More", rows.filter(r => !PROGRESS_GROUPS.some(g => g[0] === r.group)), ""]].filter(([, list]) => list.length);
}

const MOST_COLUMNS = 6;
/** The trees as the game draws them. Characters only have the talents with points, and the
    places without any come from this computer's own game. */
function wholeTrees(trees, shapes = []) {
  const known = new Set(shapes.map(t => t.id));
  return [...shapes.map(shape => {
    const own = trees.find(t => t.id === shape.id), taken = new Set(own?.talents.map(t => t.id));
    return { name: shape.name, icon: shape.icon, spent: own?.spent || 0, links: shape.talents.flatMap(t => (t.to || []).map(to => [t.id, to])), talents: [...(own?.talents || []), ...shape.talents.filter(t => !taken.has(t.id))] };
  }), ...trees.filter(t => !known.has(t.id))].map(t => ({ ...t, talents: [...t.talents].sort((a, b) => a.y - b.y || a.x - b.x || a.id - b.id) }));
}
const legacyTrees = c => wholeTrees(c.legacy, sources[0]?.data.legacy);
/** The game says where a talent is in small steps. What is close together is in the same row,
    which all trees have together, or the same column. The addon and the sheets do the same. */
function placeTalents(trees) {
  const step = places => places.sort((a, b) => a - b).reduce((least, at, i) => i && at - places[i - 1] >= 200 ? Math.min(least, at - places[i - 1]) : least, Infinity);
  const all = trees.flatMap(t => t.talents), top = Math.min(...all.map(one => one.y)), size = n => Number.isFinite(n) ? n : 600;
  const down = size(step(all.map(one => one.y))), across = size(Math.min(...trees.map(t => step(t.talents.map(one => one.x)))));
  const placed = trees.map(t => {
    const left = Math.min(...t.talents.map(one => one.x)), places = new Map(t.talents.map(one => [one.id, [Math.round((one.x - left) / across), Math.round((one.y - top) / down)]]));
    if ([...places.values()].some(p => p[0] >= MOST_COLUMNS)) {
      // No columns to speak of, so each row is filled from the left.
      const used = {};
      for (const p of places.values()) p[0] = used[p[1]] = (used[p[1]] ?? -1) + 1;
    }
    return { ...t, places, columns: Math.max(0, ...[...places.values()].map(p => p[0])) + 1 };
  });
  return { trees: placed, rows: Math.max(0, ...placed.flatMap(t => [...t.places.values()].map(p => p[1]))) + 1 };
}
/** One or two sets of class talents, the one in use first. */
function talentSets(c) {
  const sets = new Map();
  for (const t of c.talents) sets.set(t.set, [...(sets.get(t.set) || []), t]);
  return [...sets].map(([set, own]) => {
    const { trees, rows } = placeTalents(wholeTrees(own, sources[0]?.data.talents?.[c.classFile]));
    return { set, active: own[0].active, trees, rows, points: trees.map(t => t.spent).join(" / ") };
  }).sort((a, b) => b.active - a.active || a.set - b.set);
}
const standing = r => r.most > 0 ? `${r.value.toLocaleString()} / ${r.most.toLocaleString()}` : "";
/** Addons before 0.27 only recorded the names. Without any list there is nothing to wait for. */
const detailedChallenges = () => { const all = Object.values(sources[0]?.data.challenges || {}); return !all.length || all.some(d => d.group || d.needs.length); };
/** What is finished and what is left, in the groups of the game: { name, rows, subs, mine, others, total }. */
function challengeGroups(c) {
  const all = Object.values(sources[0]?.data.challenges || {}), key = d => `${d.category}\n${d.name}`, known = new Map(all.map(d => [key(d), d]));
  // Sheets from before 19 don't say what is above a group, but this game may know.
  const above = new Map(all.map(d => [d.category, d.group])), done = new Set(c.challenges.done.map(key)), top = [];
  const into = (list, name) => list.find(g => g.name === name) || list[list.push({ name, rows: [], subs: [], mine: 0, others: 0, total: 0, order: Infinity }) - 1];
  const add = (d, state) => {
    const here = known.get(key(d)), order = here?.order ?? 1e6 + d.order, name = d.category || "Challenges", group = d.group || above.get(d.category);
    const first = into(top, group || name), last = group && group !== name ? into(first.subs, name) : first;
    for (const g of new Set([first, last])) { g.order = Math.min(g.order, order); g.total++; g.mine += state === "mine"; g.others += state === "done"; }
    last.rows.push({ ...here, ...d, icon: d.icon || here?.icon, about: d.about || here?.about, needs: here?.needs || [], id: here?.id ?? d.id, order, state });
  };
  for (const d of c.challenges.done) add(d, d.mine ? "mine" : "done");
  for (const d of all) if (!done.has(key(d))) add(d, "left");
  const place = ["mine", "done", "left"], sort = list => {
    list.sort((a, b) => a.order - b.order);
    for (const g of list) { g.rows.sort((a, b) => place.indexOf(a.state) - place.indexOf(b.state) || a.order - b.order); sort(g.subs); }
  };
  sort(top);
  return top;
}
/** What a challenge asks for. For friends, how far they are isn't known until it's finished. */
const challengeSteps = (d, own) => d.needs.map((need, i) => {
  const most = need.most || 1, have = d.state === "mine" ? most : own ? own[d.id]?.[i + 1] || 0 : null;
  return { ...need, have, done: have != null && have >= most };
});
/** Rows by name, with everyone who has them. */
function namedRows(key, each, words) {
  const matches = matcher(), rows = new Map(), asked = new Set();
  for (const { src, c } of everyone()) {
    if (!inScope(src, c) || asked.has(ident(src, c))) continue;
    asked.add(ident(src, c));
    const known = part(src, c, key);
    if (known.state === "shown") each(known.from.c, (id, one, who) => {
      const row = rows.get(id) || { ...one, quality: 1, who: [] };
      row.who.push({ src, c, ...who });
      rows.set(id, row);
    });
  }
  return [...rows.values()].filter(r => matches(r.name, ...words(r), ...r.who.map(w => fullName(w.c))));
}
function talentRows() {
  // Someone with two sets counts once, with the one in use.
  return namedRows("talents", (c, add) => {
    const seen = new Set();
    for (const set of talentSets(c)) for (const t of set.trees) for (const one of t.talents) {
      const id = `${t.name}\n${one.name}`;
      if (!one.rank || seen.has(id)) continue;
      seen.add(id);
      add(id, { ...one, group: t.name }, { note: `${one.rank}/${one.max}${set.active ? "" : " in the other set"}` });
    }
  }, r => [r.group, r.about]);
}
function reputationRows() {
  const rows = namedRows("reputation", (c, add) => c.reputation.forEach(one => add(one.name, one, { note: one.label, one })), r => [r.group, ...r.who.map(w => w.note)]);
  for (const r of rows) r.who.sort((a, b) => b.one.standing - a.one.standing || b.one.value - a.one.value);
  return rows;
}
/** Talents and challenges by name, with who has them. What another character finished isn't this one's. */
function legacyRows() {
  const matches = matcher(), rows = new Map(), asked = new Set();
  const add = (what, group, one, who) => {
    const id = `${what}\n${group}\n${one.name}`, row = rows.get(id) || { ...one, what, group, quality: 1, who: [] };
    row.who.push(who);
    rows.set(id, row);
  };
  for (const { src, c } of everyone()) {
    if (!inScope(src, c) || asked.has(ident(src, c))) continue;
    asked.add(ident(src, c));
    const [talents, challenges] = ["legacy", "challenges"].map(name => part(src, c, name));
    if (talents.state === "shown") for (const t of talents.from.c.legacy) for (const one of t.talents) add("talent", t.name, one, { src, c, note: `${one.rank}/${one.max}` });
    if (challenges.state === "shown") for (const one of challenges.from.c.challenges.done) if (one.mine) add("challenge", one.category, one, { src, c });
  }
  return [...rows.values()].filter(r => matches(r.name, r.group, r.about, ...r.who.map(w => fullName(w.c))));
}
/** The name of a quest, which opens its page on Wowhead. */
const questLink = (id, name) => h("button", { class: "weblink", title: "Open on Wowhead", onclick: e => { e.stopPropagation(); invoke("open_quest", { id }).catch(e => toast(String(e), true)); } }, name, svg("open", true));
const QUEST_STATES = { active: ["In progress", "faint small"], ready: ["Ready to hand in", "ok small"], failed: ["Failed", "bad small"], done: ["Finished", "ok small"] };
const pastQuest = (src, [id, day]) => ({ ...(src.data.quests[id] || { name: `Quest ${id}`, level: 0, place: "" }), id, day });
/** Quests in someone's log or history, with who has them. */
function questRows() {
  const matches = matcher(), rows = new Map(), asked = new Set();
  for (const { src, c } of everyone()) {
    if (!inScope(src, c) || asked.has(ident(src, c))) continue;
    asked.add(ident(src, c));
    const [log, past] = ["quests", "pastquests"].map(name => part(src, c, name));
    const add = (id, name, group, state) => {
      const row = rows.get(id) || { id, name, group, quality: 1, who: [] };
      row.who.push({ src, c, note: QUEST_STATES[state][0].toLowerCase() });
      rows.set(id, row);
    };
    const now = new Set();
    if (log.state === "shown") for (const q of log.from.c.quests) { now.add(q.id); add(q.id, q.name, q.group || "", q.state); }
    if (past.state === "shown") for (const one of past.from.c.pastquests) if (!now.has(one[0])) { const q = pastQuest(past.from.src, one); add(q.id, q.name, q.place, "done"); }
  }
  return [...rows.values()].filter(r => matches(r.name, r.group, ...r.who.map(w => fullName(w.c))));
}

function characterRows() {
  const matches = matcher();
  return people().filter(({ src, c }) => inScope(src, c) && matches(fullName(c), c.race, c.class, c.guild, c.faction, `level ${c.level}`))
    .map(({ src, c }) => ({ name: fullName(c), src, c, quality: 0 }));
}
// Primary professions come first, then the ones anyone can learn.
const SECONDARY = [185, 129, 356, "Cooking", "First Aid", "Fishing"];
const secondary = p => SECONDARY.includes(p.id) || SECONDARY.includes(p.name);
const professionOrder = (a, b) => secondary(a) - secondary(b) || a.name.localeCompare(b.name);
const professionNames = list => [...new Map(list.map(p => [p.name, p])).values()].sort(professionOrder).map(p => p.name);
function professionRows() {
  const matches = matcher(), rows = new Map();
  for (const { src, c } of everyone()) {
    if (!inScope(src, c)) continue;
    for (const p of c.professions) {
      if (!matches(p.name)) continue;
      const row = rows.get(p.name) || { id: p.id, name: p.name, quality: 0, who: [] };
      if (!row.who.some(w => ident(w.src, w.c) === ident(src, c))) row.who.push({ src, c, rank: p.rank });
      rows.set(p.name, row);
    }
  }
  return [...rows.values()].sort(professionOrder).map(r => ({ ...r, who: r.who.sort((a, b) => b.rank - a.rank) }));
}
const materials = (src, r) => r.reagents.map(m => `${m.count} ${itemName(src, m)}`).join(", ");
const about = c => [c.level > 0 && `Level ${c.level}`, c.race, c.class].filter(Boolean).join(" ");
const openCharacter = c => go({ name: "character", guid: c.guid });
/** Everyone who has or knows something: a few names, and the rest behind a button. */
function chips(list, draw, most = 6) {
  const box = h("div", { class: "chips" }), extra = list.length - most;
  const show = all => box.replaceChildren(...(all ? list : list.slice(0, most)).map(draw), ...(all ? [] : [h("button", { class: "chip off", onclick: () => show(true) }, `${extra} more`)]));
  show(extra < 2);
  return box;
}
/** Where one item is, with each character once: "Bags 20, Bank 4". */
function holders(row) {
  const by = Map.groupBy(row.places.values(), p => ident(p.src, p.c));
  return [...by.values()].map(places => ({ ...places[0], text: places.map(p => p.where + (p.count > 1 ? ` ${p.count.toLocaleString()}` : "")).join(", ") }));
}
/** A character's name that leads to them, with where or how something belongs to them. */
function chip({ src, c }, text) {
  return h("button", { class: "chip", style: classStyle(c), title: [accountLabel(src, c), !src.mine && `Shared by ${src.name}`].filter(Boolean).join(". ") || undefined, onclick: () => openCharacter(c) },
    h("b", {}, fullName(c)), text, !src.mine && h("span", { class: "faint" }, src.name));
}
