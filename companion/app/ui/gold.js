"use strict";
// Gold over time. The math is the addon's History.lua once more: every day of the last
// months, older weeks and months, and what has no record is the same as before.

/** For telling lines apart, always handed out in this order. Checked for people who see
    fewer colors, on the panel's background. The last is for all others together. */
const LINES = ["#338ced", "#e76624", "#00a888", "#d28e05", "#e24d8b", "#0aac23", "#9887ef"], OTHERS = "#8c8c87", MOST_LINES = 8;
const RANGES = [["7 days", 7], ["30 days", 30], ["3 months", 90], ["1 year", 365], ["All", 1e5]];
const goldView = { who: "", split: "all", days: 30, table: false };

/** Days since 1970 where the player lives, so a day ends at their midnight. */
const dayOf = seconds => { const at = new Date(seconds * 1000); return Math.floor(Date.UTC(at.getFullYear(), at.getMonth(), at.getDate()) / 864e5); };
const dayText = (day, format = { day: "numeric", month: "short", year: "numeric" }) => new Date(day * 864e5).toLocaleDateString("en-GB", { ...format, timeZone: "UTC" });
/** "1,250g" or "3g 20s". Copper is too little to matter here. */
function amount(copper) {
  const gold = Math.floor(copper / 1e4), silver = Math.floor(copper / 100) % 100;
  if (!gold) return silver ? `${silver}s` : "0g";
  return `${gold.toLocaleString("en-US")}g${silver && gold < 100 ? ` ${silver}s` : ""}`;
}
const change = copper => Math.abs(copper) < 100 ? ["No change", "dim"] : [(copper > 0 ? "+" : "−") + amount(Math.abs(copper)), copper > 0 ? "ok" : "error"];

/** Every known point of a character, oldest first, with today's gold as the last. Null
    when the gold or its history isn't there to see. */
function goldPoints(src, c) {
  const now = part(src, c, "gold"), past = part(src, c, "history");
  if (now.state === "private" || past.state === "private") return null;
  const points = past.from.c.history.map(([day, silver]) => [day, silver * 100]), one = now.from.c;
  // A friend's day can end before or after this one.
  points.push([Math.max(one.goldDay || dayOf(seenAt(one, "gold") || now.from.src.refreshedAt || 0), points.length ? points.at(-1)[0] + 1 : 0), one.money]);
  return points;
}
/** What someone had at the end of a day. Before the first record that is what they had
    then, so a character that is new here doesn't look like income. */
function goldAt(points, day) {
  let first = 0, last = points.length - 1;
  while (first < last) {
    const middle = Math.ceil((first + last) / 2);
    if (points[middle][0] <= day) first = middle; else last = middle - 1;
  }
  return points[first][1];
}
const sumOf = numbers => numbers.reduce((a, b) => a + b, 0);
const goldLine = (members, more) => ({ members, first: Math.min(...members.map(m => m[0][0])), now: sumOf(members.map(m => m.at(-1)[1])), ...more });
const lineAt = (line, day) => sumOf(line.members.map(m => goldAt(m, day)));
const lineChange = (line, today, days) => line.now - lineAt(line, Math.max(today - days, line.first));
/** The most there ever was, and when. */
function linePeak(line, today) {
  let best = [line.now, today];
  for (const day of [...new Set(line.members.flat().map(p => p[0]))].filter(day => day < today).sort((a, b) => b - a)) {
    const sum = lineAt(line, day);
    if (sum >= best[0]) best = [sum, day];
  }
  return best;
}
/** The days to draw: every one of a few weeks, and fewer the longer it is. */
function chartDays(first, today, most = 120) {
  const step = Math.max(1, Math.ceil((today - first) / most)), days = [];
  for (let day = today; day >= first; day -= step) days.unshift(day);
  if (days[0] !== first) days.unshift(first);
  return days;
}
/** Round amounts for the side of a chart, in copper: the bottom, the top and the step. */
function chartScale(low, high) {
  // A small change to a large amount still shows, and otherwise it starts at nothing.
  if (low < high * .6) low = 0;
  const spread = Math.max(high - low, 100);
  let step = 100;
  for (let size = 1; ; size *= 10) {
    const fits = [1, 2, 5].map(part => 100 * size * part).find(step => spread / step <= 4.5);
    if (fits) { step = fits; break; }
  }
  const bottom = Math.floor(low / step) * step, top = Math.ceil(high / step) * step;
  return [bottom, top === bottom ? top + step : top, step];
}

// ---- drawing
const LEFT_SIDE = 74, RIGHT_SIDE = 18, ABOVE = 14, BELOW = 28;
/** Lines over time as a picture. days, lines: [{ name, color, values }] with null where a line hasn't begun. */
function chartPicture({ days, lines, scale: [bottom, top, step], area }, width, height, { ink = "#7b7a75", rule = "#ffffff14", ring = "#1a1b1d", above = ABOVE } = {}) {
  const make = (tag, attributes, text) => {
    const el = document.createElementNS("http://www.w3.org/2000/svg", tag);
    for (const [key, value] of Object.entries(attributes)) el.setAttribute(key, value);
    if (text !== undefined) el.textContent = text;
    return el;
  };
  const wide = width - LEFT_SIDE - RIGHT_SIDE, high = height - above - BELOW, span = days.at(-1) - days[0];
  const X = i => LEFT_SIDE + (span ? (days[i] - days[0]) / span * wide : wide), Y = value => above + high - (value - bottom) / (top - bottom) * high;
  const picture = make("svg", { width, height, viewBox: `0 0 ${width} ${height}`, "aria-hidden": "true" });
  for (let value = bottom; value <= top; value += step) picture.append(
    make("line", { x1: LEFT_SIDE, x2: LEFT_SIDE + wide, y1: Y(value), y2: Y(value), stroke: rule }),
    make("text", { x: LEFT_SIDE - 12, y: Y(value) + 4, "text-anchor": "end", fill: ink }, amount(value)));
  // As many days as there is room for, always with the last one.
  const names = Math.min(days.length - 1, Math.max(1, Math.floor(wide / 130)));
  for (let place = 0; place <= names; place++) {
    const i = days.length - 1 - Math.round(names ? place * (days.length - 1) / names : 0);
    picture.append(make("text", { x: X(i), y: height - 6, "text-anchor": i === days.length - 1 ? "end" : i ? "middle" : "start", fill: ink }, dayText(days[i], span > 200 ? { month: "short", year: "numeric" } : { day: "numeric", month: "short" })));
  }
  for (const { color, values } of lines) {
    const at = values.flatMap((value, i) => value === null ? [] : [[X(i), Y(value)]]);
    if (!at.length) continue;
    const path = at.map(([x, y]) => `${x.toFixed(1)},${y.toFixed(1)}`).join(" ");
    // Only down to nothing at all: from higher up, a change would look larger than it was.
    if (area) picture.append(make("polygon", { points: `${at[0][0]},${above + high} ${path} ${at.at(-1)[0]},${above + high}`, fill: color, opacity: .12 }));
    picture.append(make("polyline", { points: path, fill: "none", stroke: color, "stroke-width": 2, "stroke-linejoin": "round", "stroke-linecap": "round" }),
      make("circle", { cx: at.at(-1)[0], cy: at.at(-1)[1], r: 4.5, fill: color, stroke: ring, "stroke-width": 2 }));
  }
  return { picture, X, Y, make, foot: above + high, above };
}
/** The same with what everyone had on the day under the pointer. It takes the width it gets. */
function chart(content, label) {
  let drawn, pointed = -1, marks = [];
  const box = h("div", { class: "chart", tabindex: "0", role: "img", "aria-label": label });
  const leave = () => { marks.forEach(m => m.remove()); marks = []; pointed = -1; tip.style.display = "none"; };
  const point = (i, at) => {
    if (i !== pointed) {
      leave();
      pointed = i;
      const { picture, X, Y, make, foot, above } = drawn, x = X(i);
      const there = content.lines.filter(l => l.values[i] !== null).sort((a, b) => b.values[i] - a.values[i]);
      marks = [make("line", { x1: x, x2: x, y1: above, y2: foot, stroke: "#ffffff4d" }), ...there.map(l => make("circle", { cx: x, cy: Y(l.values[i]), r: 4.5, fill: l.color, stroke: "#1a1b1d", "stroke-width": 2 }))];
      picture.append(...marks);
      tip.replaceChildren(h("div", { class: "dim" }, dayText(content.days[i], { weekday: "long", day: "numeric", month: "long", year: "numeric" })),
        ...there.map(l => h("div", { class: "pair" }, h("span", {}, h("i", { class: "key", style: { background: l.color } }), l.name), h("b", {}, amount(l.values[i])))));
    }
    showTip(at);
  };
  box.addEventListener("mousemove", e => {
    // The page's own tooltips hide this one otherwise.
    e.stopPropagation();
    const x = e.clientX - box.getBoundingClientRect().left;
    let best = 0;
    content.days.forEach((_, i) => { if (Math.abs(drawn.X(i) - x) < Math.abs(drawn.X(best) - x)) best = i; });
    point(best, e);
  });
  box.addEventListener("mouseleave", leave);
  box.addEventListener("blur", leave);
  box.addEventListener("keydown", e => {
    const by = { ArrowLeft: -1, ArrowRight: 1 }[e.key];
    if (!by) return;
    e.preventDefault();
    const last = content.days.length - 1, i = pointed < 0 ? last : Math.min(last, Math.max(0, pointed + by)), place = box.getBoundingClientRect();
    point(i, { clientX: place.left + drawn.X(i), clientY: place.top + 20 });
  });
  new ResizeObserver(() => {
    const width = box.clientWidth;
    if (!width || width === drawn?.width) return;
    leave();
    drawn = { ...chartPicture(content, width, 300), width };
    box.replaceChildren(drawn.picture);
  }).observe(box);
  return box;
}
const legend = lines => lines.length > 1 && h("div", { class: "legend" }, lines.map(l => h("span", {}, h("i", { class: "key", style: { background: l.color } }), l.name)));
/** One of the charts in a sheet, close to how Google draws it. */
function sheetChart(g) {
  const color = n => "#" + n.toString(16).padStart(6, "0"), copper = gold => Math.round(gold * 1e4);
  const lines = g.lines.map(l => ({ name: l.name, color: color(l.color), values: l.values.map(v => v === null ? null : copper(v)) }));
  const [, , step] = chartScale(copper(g.bottom), copper(g.top)), top = lines.length > 1 ? 74 : 54;
  return h("div", { class: "sheet-chart" }, h("b", {}, g.title), legend(lines),
    chartPicture({ days: g.days, lines, scale: [copper(g.bottom), copper(g.top), step], area: g.area }, g.width, g.height, { ink: "#5f6368", rule: "#0000001a", ring: "#f7f5f0", above: top }).picture);
}

// ---- the page
/** Shows the owner's gold, or that of one character. */
function openGold(src, c) {
  Object.assign(goldView, { who: c ? `character:${ident(src, c)}` : "person:mine", split: "all" });
  go({ name: "gold" });
}
/** Whose gold can be looked at: a value, a name and who is in it. */
function goldChoices(all) {
  const persons = [...Map.groupBy(all, e => e.src.person).values()], own = e => e.src.mine;
  return [
    persons.length > 1 && ["everyone", "Everyone", all],
    ...persons.flatMap(list => [[`person:${list[0].src.person}`, own(list[0]) ? "All my characters" : list[0].src.name, list],
      ...groups(list).filter((g, i, every) => every.length > 1 && g.account).map(g => [`account:${accountKey(g.src, g.people[0].c)}`, (own(g) || g.src.mine ? "" : `${g.src.name}: `) + g.account, g.people])]),
    ...all.filter(({ src, c }) => goldPoints(src, c)).map(e => [`character:${ident(e.src, e.c)}`, fullName(e.c) + (own(e) ? "" : ` (${e.src.name})`), [e]]),
  ].filter(Boolean);
}
const SPLITS = {
  all: () => ["", "Together"],
  people: ({ src }) => [src.person, src.mine ? "Me" : src.name],
  accounts: ({ src, c }) => [accountKey(src, c), src.mine ? accountLabel(src, c) || "My characters" : [src.name, accountLabel(src, c)].filter(Boolean).join(": ")],
  characters: ({ src, c }) => [ident(src, c), fullName(c)],
};
/** The order, and so the color, follows the list of characters and not who has the most. */
function goldLines(found, split) {
  const named = new Map();
  for (const one of found) {
    const [key, name] = SPLITS[split](one);
    if (!named.has(key)) named.set(key, { name, members: [] });
    named.get(key).members.push(one.points);
  }
  let lines = [...named.values()].map(({ name, members }, order) => goldLine(members, { name, order }));
  if (split === "all") return lines.map(l => ({ ...l, color: "#f0c75e" }));
  if (lines.length > MOST_LINES) {
    // The largest get a line of their own.
    const bySize = lines.toSorted((a, b) => b.now - a.now || a.order - b.order), rest = bySize.splice(MOST_LINES - 1);
    lines = [...bySize.sort((a, b) => a.order - b.order), goldLine(rest.flatMap(l => l.members), { name: "All others", color: OTHERS })];
  }
  return lines.map((l, i) => ({ ...l, color: l.color || LINES[i] || OTHERS }));
}
function goldPage() {
  const all = people(), choices = goldChoices(all);
  const chosen = choices.find(([value]) => value === goldView.who) || choices.find(([value]) => value === "person:mine") || choices[0];
  if (!chosen) return h("div", { class: "page" }, heading("Gold"), noCharacters());
  const pick = (key, value) => () => { goldView[key] = value; render(); };
  const seg = (name, items, value, key) => h("div", { class: "seg", role: "group", "aria-label": name }, items.map(([label, one]) => h("button", { id: `${key}-${one}`, "aria-pressed": String(one === value), onclick: pick(key, one) }, label)));
  const found = [], without = [];
  for (const e of chosen[2]) {
    const points = goldPoints(e.src, e.c);
    if (points) found.push({ ...e, points }); else if (part(e.src, e.c, "gold").state !== "private") without.push(fullName(e.c));
  }
  const count = key => new Set(found.map(e => SPLITS[key](e)[0])).size, persons = count("people"), accounts = count("accounts");
  const ways = [["Together", "all"], persons > 1 && ["People", "people"], accounts > persons && ["Accounts", "accounts"], found.length > 1 && ["Characters", "characters"]].filter(Boolean);
  const split = ways.some(([, key]) => key === goldView.split) ? goldView.split : "all";
  const together = goldLine(found.map(e => e.points)), today = Math.max(dayOf(Date.now() / 1000), ...found.map(e => e.points.at(-1)[0]));
  const begun = found.length > 0 && together.first < today;

  const tile = (name, [value, kind], under) => h("div", { class: "panel" }, h("div", { class: "row nowrap small" }, h("span", { class: "dim grow" }, name), under && h("span", { class: "faint" }, under)), h("b", { class: kind }, value));
  const since = days => together.first > today - days ? `since ${dayText(together.first, { day: "numeric", month: "short" })}` : "";
  const moved = days => begun ? [change(lineChange(together, today, days)), since(days)] : [["–", "dim"]];
  const [most, when] = begun ? linePeak(together, today) : [];
  const tiles = h("div", { class: "purses" }, tile("Now", found.length ? [amount(together.now), "coin"] : ["–", "dim"]),
    tile("Today", ...moved(1)), tile("7 days", ...moved(7)), tile("30 days", ...moved(30)),
    begun ? tile("Highest", [amount(most), ""], when === today ? "today" : dayText(when, today - when > 300 ? { month: "short", year: "numeric" } : { day: "numeric", month: "short" })) : tile("Highest", ["–", "dim"]));

  let graph = h("section", { class: "panel empty" }, svg("history"), h("p", {}, found.length ? "The graph starts tomorrow. From now on, what you have at the end of each day is kept."
    : without.length ? "The gold here is shared, but not its history." : "No gold to show here."));
  if (begun) {
    const days = chartDays(Math.max(today - goldView.days, together.first), today);
    // Alone, a line begins with its first record. Together, nobody's start is a jump.
    const lines = goldLines(found, split).map(l => ({ ...l, values: days.map((day, i) => day >= l.first || i === days.length - 1 ? lineAt(l, day) : null) }));
    const values = lines.flatMap(l => l.values).filter(v => v !== null), scale = chartScale(Math.min(...values), Math.max(...values));
    const range = goldView.days > 9999 ? "since the first day" : `over ${RANGES.find(([, n]) => n === goldView.days)[0]}`;
    graph = h("section", { class: "panel stack" }, h("div", { class: "row nowrap" }, h("div", { class: "grow" }, legend(lines) || h("span", { class: "dim small" }, `${chosen[1]}, ${range}`)),
      button(goldView.table ? "Graph" : "Table", pick("table", !goldView.table), { kind: "quiet small", icon: goldView.table ? "history" : "sheet", id: "gold-table" })),
    goldView.table ? h("div", { class: "days" }, h("table", {}, h("thead", {}, h("tr", {}, h("th", {}, "Day"), lines.map(l => h("th", { class: "number" }, l.name)))),
      h("tbody", {}, days.map((day, i) => h("tr", {}, h("td", {}, dayText(day)), lines.map(l => h("td", { class: "number" }, l.values[i] === null ? "" : amount(l.values[i]))))).reverse())))
      : chart({ days, lines, scale, area: lines.length === 1 && scale[0] === 0 }, `Gold of ${chosen[1]} ${range}. ${lines.map(l => `${l.name}: ${amount(l.values.find(v => v !== null))} at first, ${amount(l.now)} now`).join(". ")}. The arrow keys go through the days.`));
  }
  const by = begun && found.length > 1 && found.map(e => { const line = goldLine([e.points]); return { ...e, now: line.now, by: lineChange(line, today, goldView.days) }; }).sort((a, b) => b.by - a.by);
  return h("div", { class: "page gold-page" },
    heading("Gold", null, seg("How far back", RANGES, goldView.days, "days")),
    h("div", { class: "tools" }, h("select", { id: "gold-who", class: goldView.who && "set", "aria-label": "Whose gold", onchange: e => {
      goldView.who = e.target.value;
      // Friends' gold isn't one purse with yours.
      goldView.split = goldView.who === "everyone" ? "people" : "all";
      render();
    } }, choices.map(([value, label]) => h("option", { value, selected: value === chosen[0] }, label))), ways.length > 1 && seg("How to split it", ways, split, "split")),
    tiles, graph,
    by && h("section", { class: "panel" }, h("div", { class: "row" }, h("h2", { class: "grow" }, "Who gained and who lost"), h("span", { class: "dim small" }, goldView.days > 9999 ? "since the first day" : `in ${RANGES.find(([, n]) => n === goldView.days)[0]}`)),
      h("div", { class: "movers" }, by.map(e => { const [text, kind] = change(e.by); return h("button", { class: "who", onclick: () => openCharacter(e.c) }, crest(e.c), h("span", { class: "grow", style: classStyle(e.c) }, h("div", { class: "name named cut" }, fullName(e.c)), h("div", { class: "dim cut" }, `${amount(e.now)} now${e.src.mine ? "" : `, ${e.src.name}`}`)), h("b", { class: kind }, text)); }))),
    without.length > 0 && found.length > 0 && h("p", { class: "faint small" }, `Not in here, because only today's gold is shared: ${list(without)}.`));
}
