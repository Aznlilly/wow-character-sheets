"use strict";
// Stands in for everything outside the app's window: the game, Google and Blizzard's
// pictures. ui/ is the real app's own window, copied here when the site is published.
// Every person, item and number below is made up.
// In a block of its own, so no name here gets in the way of the app's.
{
const NOW = Date.now() / 1000;

// ---- pictures, drawn here
const COLORS = { red: 4, amber: 36, green: 128, teal: 176, blue: 212, violet: 268, rose: 330, gray: 0 };
const svgUrl = text => "data:image/svg+xml," + encodeURIComponent(text);
const strokes = (name, color, width) => `<g fill="none" stroke="${color}" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round">${DRAWINGS[name]}</g>`;
const back = (hue, gray) => `<linearGradient id="g" x2="1" y2="1"><stop stop-color="hsl(${hue} ${gray ? 5 : 45}% 36%)"/><stop offset="1" stop-color="hsl(${hue} ${gray ? 5 : 50}% 15%)"/></linearGradient>`;
/** "sword-blue" as an item's icon. */
function itemPicture(key) {
  const [name, color] = key.split("-");
  return svgUrl(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">${back(COLORS[color], color === "gray")}<rect width="48" height="48" fill="url(#g)"/><g transform="translate(9 9) scale(1.25)">${strokes(name, "#fff", 1.8)}</g></svg>`);
}
const EMBLEMS = { WARRIOR: "swords", MAGE: "wand", DRUID: "paw", ROGUE: "mask", PRIEST: "sun", HUNTER: "bow", WARLOCK: "flame", PALADIN: "hammer", SHAMAN: "lamp" };
const facePicture = classFile => svgUrl(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48"><rect width="48" height="48" fill="#1c1d20"/><rect width="48" height="48" fill="${CLASS_COLORS[classFile]}" opacity=".2"/><g transform="translate(10 10) scale(1.17)">${strokes(EMBLEMS[classFile], CLASS_COLORS[classFile], 1.7)}</g></svg>`);
/** A banner where the real app shows the character's picture. */
function bannerPicture(classFile) {
  const color = CLASS_COLORS[classFile];
  return svgUrl(`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 470"><defs><linearGradient id="c" y2="1" x2="0"><stop stop-color="${color}" stop-opacity=".5"/><stop offset="1" stop-color="${color}" stop-opacity=".16"/></linearGradient></defs>
    <path d="M20 26h260" stroke="#8d7440" stroke-width="9" stroke-linecap="round"/><circle cx="16" cy="26" r="10" fill="#c8a45a"/><circle cx="284" cy="26" r="10" fill="#c8a45a"/>
    <path d="M42 30h216v350l-108 72-108-72z" fill="#17181b"/><path d="M42 30h216v350l-108 72-108-72z" fill="url(#c)"/><path d="M56 44h188v328l-94 63-94-63z" fill="none" stroke="#c8a45a" stroke-width="2.5"/>
    <circle cx="150" cy="205" r="76" fill="#0006" stroke="#c8a45a" stroke-width="2.5"/><g transform="translate(96 151) scale(4.5)">${strokes(EMBLEMS[classFile], color, 1.3)}</g></svg>`);
}
image = src => {
  if (!src) return null;
  const item = src.match(/icons\/56\/([a-z]+-[a-z]+)\.jpg$/), face = src.match(/^demo\/([A-Z]+)-avatar\.jpg$/);
  return item || face ? h("img", { src: item ? itemPicture(item[1]) : facePicture(face[1]), alt: "" }) : null;
};

// ---- items
const DATA = { characters: [], items: {}, recipes: {}, tooltips: {} };
const ids = new Map();
/** Adds an item once and gives its id. */
function thing(name, icon, quality = 1, type = "Trade Goods", subType = "Other", itemLevel = 1, lines = []) {
  if (!ids.has(name)) {
    const id = 100 + ids.size;
    ids.set(name, id);
    DATA.items[id] = { name, icon, quality, itemLevel, type, subType };
    if (lines.length) DATA.tooltips[`item:${id}`] = lines.map(l => ({ left: l[0], right: l[1] || null, color: l[2] || null, rightColor: null }));
  }
  return ids.get(name);
}
const GOODS = Object.fromEntries([
  ["Copper Bar", "bar-amber", "Metal & Stone"], ["Iron Bar", "bar-gray", "Metal & Stone"], ["Mithril Bar", "bar-teal", "Metal & Stone"], ["Iron Ore", "ore-gray", "Metal & Stone"], ["Coarse Stone", "ore-amber", "Metal & Stone"],
  ["Linen Cloth", "cloth-amber", "Cloth"], ["Wool Cloth", "cloth-gray", "Cloth"], ["Silk Cloth", "cloth-violet", "Cloth"], ["Silver Thread", "needle-gray", "Cloth"],
  ["Lakeleaf", "herb-teal", "Herb"], ["Sunpetal", "flower-amber", "Herb"], ["Mossroot", "sprout-green", "Herb"], ["Nightbell", "flower-violet", "Herb"],
  ["Light Leather", "leather-amber", "Leather"], ["Thick Hide", "leather-red", "Leather"], ["Shimmer Dust", "dust-violet", "Enchanting"], ["Glowing Essence", "star-blue", "Enchanting"],
  ["Raw River Trout", "fish-blue", "Meat"], ["Boar Haunch", "meat-red", "Meat"],
].map(([name, icon, kind]) => [name, thing(name, icon, 1, "Trade Goods", kind, 10)]));
const USABLE = [
  thing("Healing Draught", "potion-red", 1, "Consumable", "Potion", 25, [["Use: Restores 300 to 340 health.", null, "3ddc47"]]),
  thing("Mana Draught", "potion-blue", 1, "Consumable", "Potion", 25, [["Use: Restores 280 to 320 mana.", null, "3ddc47"]]),
  thing("Silk Bandage", "bandage-violet", 1, "Consumable", "Bandage", 30, [["Use: Heals 400 damage over 8 sec.", null, "3ddc47"]]),
  thing("Lamplighter's Stew", "soup-amber", 1, "Consumable", "Food", 20, [["Use: Restores 550 health over 24 sec.", null, "3ddc47"]]),
  thing("Old Tin Key", "key-gray", 1, "Miscellaneous", "Key", 1, [["\"It fits nothing you have tried so far.\"", null, "ffd100"]]),
  thing("Cracked Tusk", "bone-gray", 0, "Miscellaneous", "Junk", 1), thing("Ruffled Feather", "feather-gray", 0, "Miscellaneous", "Junk", 1),
];
const TREASURE = [
  thing("Moonlit Opal", "gem-blue", 2, "Trade Goods", "Gem", 40), thing("Band of Quiet Rain", "ring-blue", 3, "Armor", "Miscellaneous", 38, [["Finger"], ["+7 Intellect"], ["+6 Spirit"], ["Requires Level 33"]]),
  thing("Hearthstead Greataxe", "axe-red", 3, "Weapon", "Two-Handed Axes", 41, [["Two-Hand", "Axe"], ["88 - 133 Damage", "Speed 3.40"], ["(32.5 damage per second)"], ["+16 Strength"], ["Requires Level 36"]]),
  thing("Wayfarer's Pack", "bag-green", 2, "Container", "Bag", 35, [["14 Slot Bag"]]), thing("Atlas of Small Roads", "book-amber", 2, "Miscellaneous", "Book", 30, [["\"Someone has drawn a cat on every page.\"", null, "ffd100"]]),
];
const WORDS = { 1: ["Head", "helm"], 2: ["Neck", "neck"], 3: ["Shoulder", "shoulder"], 15: ["Back", "cloak"], 5: ["Chest", "robe"], 4: ["Shirt", "robe"], 19: ["Tabard", "flag"], 9: ["Wrist", "bracer"], 10: ["Hands", "glove"], 6: ["Waist", "belt"], 7: ["Legs", "legs"], 8: ["Feet", "boots"], 11: ["Finger", "ring"], 12: ["Finger", "ring"], 13: ["Trinket", "clover"], 14: ["Trinket", "star"], 16: ["Main Hand", "sword"], 17: ["Off Hand", "shield"], 18: ["Ranged", "bow"] };
const TINT = ["gray", "gray", "green", "blue", "violet", "amber"];
/** Gear from a list of [slot, name, quality, drawing]. Its level and stats follow from the character's. */
function wear(level, armor, stats, list) {
  return Object.fromEntries(list.map(([slot, name, quality, drawing]) => {
    const [place, usual] = WORDS[slot], itemLevel = slot === 4 || slot === 19 ? 1 : level + quality * 2 - 3, plain = itemLevel === 1, power = Math.max(1, Math.round(itemLevel / (slot === 5 || slot === 7 ? 4 : 6)));
    const isArmor = [1, 3, 5, 6, 7, 8, 9, 10].includes(slot), weapon = slot === 16 || slot === 18;
    const lines = [[place, isArmor ? armor : null], ...(isArmor ? [[`${itemLevel * (armor === "Plate" ? 7 : armor === "Leather" ? 2 : 1)} Armor`]] : []),
      ...(weapon ? [[`${itemLevel} - ${Math.round(itemLevel * 1.7)} Damage`, "Speed 2.60"], [`(${(itemLevel * 1.35 / 2.6).toFixed(1)} damage per second)`]] : []),
      ...(quality > 1 && !plain ? [[`+${power + 2} ${stats[0]}`], [`+${power} ${stats[1]}`]] : []), ...(plain ? [] : [[`Requires Level ${Math.max(1, level - 3)}`]]),
      ...(quality > 3 ? [[`Equip: ${stats[2]}`, null, "3ddc47"]] : [])];
    return [slot, { id: thing(name, `${drawing || usual}-${TINT[quality]}`, quality, weapon ? "Weapon" : "Armor", isArmor ? armor : place, itemLevel, lines), count: 1, link: null, name: null }];
  }));
}
/** Fills a bag or bank the same way every time. */
function filled(size, seed, list) {
  const slots = {};
  list.forEach((id, i) => { const goods = DATA.items[id].type === "Trade Goods" || DATA.items[id].type === "Consumable"; slots[i + 1 + (i > 9 ? 1 : 0)] = { id, count: goods ? 1 + (seed * 7 + i * 5) % 20 : 1, link: null, name: null }; });
  return { size, slots };
}
const g = (...names) => names.map(n => GOODS[n]);
const RECIPES = {
  Blacksmithing: [["Iron Buckle", 1, "belt", [["Iron Bar", 2]]], ["Lamplighter's Breastplate", 3, "robe", [["Mithril Bar", 16], ["Iron Bar", 4]]], ["Balanced Mithril Sword", 3, "sword", [["Mithril Bar", 12], ["Coarse Stone", 2]]], ["Coarse Weight", 1, "ore", [["Coarse Stone", 3], ["Wool Cloth", 1]]]],
  Tailoring: [["Woolen Satchel", 1, "bag", [["Wool Cloth", 3]]], ["Silken Pack", 2, "bag", [["Silk Cloth", 8], ["Silver Thread", 2]]], ["Twilight Robe", 3, "robe", [["Silk Cloth", 12], ["Silver Thread", 4], ["Shimmer Dust", 2]]], ["Linen Slippers", 1, "boots", [["Linen Cloth", 4]]]],
  Enchanting: [["Apprentice's Wand", 2, "wand", [["Glowing Essence", 1], ["Copper Bar", 1]]], ["Enchant Cloak: Warmth", 1, "cloak", [["Shimmer Dust", 4]]], ["Enchant Boots: Light Step", 1, "boots", [["Shimmer Dust", 6], ["Glowing Essence", 1]]]],
  Alchemy: [["Healing Draught", 1, "potion", [["Sunpetal", 1], ["Mossroot", 1]]], ["Mana Draught", 1, "potion", [["Lakeleaf", 2], ["Nightbell", 1]]], ["Flask of Clear Skies", 3, "flask", [["Nightbell", 8], ["Moonlit Opal", 1]]]],
  Leatherworking: [["Traveler's Boots", 2, "boots", [["Light Leather", 6]]], ["Hide Armor Kit", 1, "leather", [["Thick Hide", 2]]], ["Shadowstitch Hood", 3, "mask", [["Thick Hide", 10], ["Silver Thread", 3]]]],
  Cooking: [["Lamplighter's Stew", 1, "soup", [["Boar Haunch", 1], ["Mossroot", 1]]], ["Smoked River Trout", 1, "fish", [["Raw River Trout", 1]]]],
};
const PROFESSION_IDS = { Alchemy: 171, Blacksmithing: 164, Cooking: 185, Enchanting: 333, "First Aid": 129, Fishing: 356, Herbalism: 182, Leatherworking: 165, Mining: 186, Skinning: 393, Tailoring: 197 };
for (const [profession, list] of Object.entries(RECIPES)) for (const [at, [name, quality, icon, needs]] of list.entries())
  DATA.recipes[PROFESSION_IDS[profession] * 10 + at] = { name, itemID: thing(name, `${icon}-${TINT[quality]}`, quality, "Armor", profession, quality > 2 ? 45 : 30), icon: null, reagents: needs.map(([n, count]) => ({ id: ids.get(n), count, link: null, name: null })) };
const crafts = (list, max = 300) => list.map(([name, rank, known = 9]) => ({ id: PROFESSION_IDS[name], name, rank, maxRank: max, recipes: (RECIPES[name] || []).slice(0, known).map((_, i) => PROFESSION_IDS[name] * 10 + i) }));

// ---- how far everyone is. Each row says how much is done, out of how much.
const GOALS = [["boss", "Onyxia's Lair", "Bosses beaten", 1], ["boss", "Barrow Deeps", "Bosses beaten", 9], ["boss", "Hyjal Summit", "Bosses beaten", 13],
  ["raid", "Onyxia's Lair", "Drakefire Amulet", 16], ["raid", "Barrow Deeps, last bosses", "Brooch of the Wardens", 2], ["door", "City of Dalaran", "Dalaran Sewer Key", 2], ["door", "Scholomance", "Skeleton Key", 5],
  ["shortcut", "Scarlet Monastery", "The Scarlet Key", 0], ["shortcut", "Blackrock Depths", "Shadowforge Key", 2], ["unlock", "Riding", "Apprentice at level 40, Journeyman at 60", 2], ["unlock", "Cozy Sleeping Bag", "A trail of notes, from level 14", 6],
  ["dungeon", "The Deadmines", "From level 17", 6], ["dungeon", "Uldaman", "From level 41", 18], ["dungeon", "Scholomance", "From level 58", 8]];
// What some of them consist of, by name.
const STEPS = {
  "dungeon The Deadmines": ["The Defias Brotherhood", "Oh Brother. . .", "Collecting Memories", "Red Silk Bandanas", "Underground Assault", "Destruction in Deadmines"],
  "dungeon Scholomance": ["Dawn's Gambit", "Doctor Theolen Krastinov, the Butcher", "Kirtonos the Herald", "The Lich, Ras Frostwhisper", "Krastinov's Bag of Horrors", "Plagued Hatchlings", "Betina Bigglezink", "Barov Family Fortune"],
  "dungeon Uldaman": ["The Hidden Chamber", "Solution to Doom", "The Platinum Discs", "Power Stones", "Uldaman Reagent Run", "Agmond's Fate", "A Sign of Hope", "Amulet of Secrets", "The Lost Tablets of Will", "Reclaimed Treasures", "The Shattered Necklace", "Lore for a Price", "Back to Uldaman", "Find the Gems", "Restoring the Necklace", "The Platinum Discs", "Restoring the Necklace", "The Lost Dwarves"],
  "raid Onyxia's Lair": ["Dragonkin Menace", "The True Masters", "The True Masters", "The True Masters", "The True Masters", "The True Masters", "The True Masters", "Marshal Windsor", "Abandoned Hope", "A Crumpled Up Note", "A Shred of Hope", "Jail Break!", "Stormwind Rendezvous", "The Great Masquerade", "The Dragon's Eye", "Drakefire Amulet"],
  "unlock Cozy Sleeping Bag": ["... and that note you found", "Stepping Stones", "Scramble", "Wet Job", "Eagle's Fist", "This Must Be The Place"],
  "door City of Dalaran": ["An Alarming Request", "Heart of Disruption"],
};
// A quest that only leads to a later one is skipped with that one.
const SKIPS = { "The Lost Dwarves": "The Hidden Chamber" };
const progress = (done, all = true) => GOALS.map(([group, name, key, most]) => {
  const at = done[`${group} ${name}`] ?? 0, step = Array.isArray(at) ? at[0] : at, week = Array.isArray(at) ? at[1] : null;
  const quests = STEPS[`${group} ${name}`] || [], skipped = quests.filter(q => step && step !== true && step < most && quests.indexOf(SKIPS[q]) > -1 && quests.indexOf(SKIPS[q]) < step), steps = most && most - skipped.length;
  const state = step === true || (steps && step >= steps) ? "ready" : step ? "started" : "none";
  return { group, name, key, steps, step: step === true ? steps : step, state, icon: null, note: null, bank: false, one: ["door", "shortcut"].includes(group) || name.endsWith("bosses"), week, reset: week === null ? null : NOW + 3 * 86400,
    parts: quests.map((quest, i) => ({ name: quest, state: skipped.includes(quest) ? "skipped" : state === "ready" || i < step ? "done" : state === "started" && i === step ? "active" : "missing" })) };
}).filter(p => all || p.state !== "none");

// ---- Legacy trees, with the names of the game and points of our own. Each talent: name, most points, column, row.
const TREES = [[1187, "Professions", [["Working Overtime", 5, 1, 1], ["Bountiful Harvest", 5, 3, 1], ["Bartering", 2, 1, 2], ["Performance Bonus", 3, 2, 2], ["Luremaster", 2, 3, 2], ["Master Chef", 1, 1, 3], ["Dedicated Study", 1, 3, 3]]],
  [1188, "Adventure", [["Well Rested", 5, 1, 1], ["Thrill of Adventure", 5, 2, 1], ["High Alert", 2, 3, 1], ["Talented", 5, 1, 2], ["Field Guide", 3, 2, 2], ["Field Medicine", 2, 3, 2], ["Frequent Flier", 3, 2, 3]]],
  [1189, "Resourcefulness", [["Gourmand", 3, 1, 1], ["The Quick and the Dead", 2, 2, 1], ["Reinforce", 5, 3, 1], ["For Great Honor", 5, 1, 2], ["Permanence", 2, 2, 2], ["Diplomat", 5, 3, 2], ["Reagent Economy", 1, 2, 3]]]];
DATA.legacy = TREES.map(([id, name, talents]) => ({ id, name, spent: 0, talents: talents.map(([talent, max, x, y], at) => ({ id: id * 10 + at, name: talent, icon: null, rank: 0, max, x, y, about: null })) }));
const legacy = spent => DATA.legacy.map(t => {
  const talents = t.talents.filter(one => spent[one.name]).map(one => ({ ...one, rank: spent[one.name] }));
  return { ...t, talents, spent: talents.reduce((sum, one) => sum + one.rank, 0) };
});
// [group, kind, name, what it says, what it asks for]
const FEATS = [["Dungeons", null, "Down in the Mines", "Defeat the following foes below the hills.", ["The Foreman", "Old Cinderjaw", "Captain Marrow"]], ["Dungeons", null, "A Quiet Cathedral", "Clear every wing.", ["Library", "Armory", "Chapel"]],
  ["Dungeons", null, "No One Left Behind", "Finish a dungeon without anyone falling.", ["Nobody falls"]], ["Dungeons", null, "The Long Descent", "Reach the lowest hall.", ["Upper hall", "Lower hall", "The deep"]],
  ["Tradeskills", "Tailoring", "First of Many", "Reach 150 skill in Tailoring for the first time.", [["Reach 150 skill in Tailoring", 150]]], ["Tradeskills", "Cooking", "The Whole Pantry", "Learn 40 different recipes.", [["Recipes learned", 40]]], ["Tradeskills", "Tailoring", "Master of One", "Reach 300 skill in Tailoring.", [["Reach 300 skill in Tailoring", 300]]],
  ["Adventure", "Explorer", "Every Road Walked", "Explore all of the old kingdoms.", ["The north", "The south", "The coast"]], ["Adventure", "Explorer", "Friends in High Places", "Take every flight path.", [["Flight paths", 60]]]];
DATA.challenges = Object.fromEntries(FEATS.map(([group, category, name, about, needs], at) => [at + 1, { id: at + 1, name, category: category || group, group: category && group, order: at, points: 1 + at % 2, icon: null, about, needs: needs.map(n => Array.isArray(n) ? { name: n[0], most: n[1] } : { name: n, most: null }), mine: false, day: null }]));
const feats = (points, own, others = []) => ({ points, most: 65, done: Object.values(DATA.challenges).filter(d => own.includes(d.id) || others.includes(d.id)).map(d => ({ ...d, mine: own.includes(d.id), day: own.includes(d.id) ? Math.floor(Date.now() / 864e5) - 3 * d.id : null })) });

// ---- class talents, a few of each tree, and what factions think
const CLASS_TREES = {
  // Name, most points, column, row, and how many places further the talent is that it leads to.
  WARRIOR: [["Arms", ["Improved Heroic Strike", 3, 0, 0], ["Deflection", 5, 1, 0], ["Improved Rend", 3, 2, 0], ["Improved Charge", 2, 0, 1], ["Tactical Mastery", 5, 1, 1, 3], ["Improved Thunder Clap", 3, 3, 1], ["Improved Overpower", 2, 0, 2], ["Anger Management", 1, 1, 2], ["Deep Wounds", 3, 2, 2, 2], ["Two-Handed Specialization", 5, 1, 3, 3], ["Impale", 2, 2, 3], ["Axe Specialization", 5, 0, 4], ["Sweeping Strikes", 1, 1, 4, 4], ["Mace Specialization", 5, 2, 4], ["Polearm Specialization", 5, 0, 5], ["Improved Hamstring", 3, 2, 5], ["Mortal Strike", 1, 1, 6]],
    ["Fury", ["Booming Voice", 5, 1, 0], ["Cruelty", 5, 2, 0], ["Improved Demoralizing Shout", 5, 1, 1], ["Unbridled Wrath", 5, 2, 1], ["Improved Cleave", 3, 0, 2], ["Piercing Howl", 1, 1, 2], ["Blood Craze", 3, 2, 2], ["Improved Battle Shout", 5, 3, 2], ["Dual Wield Specialization", 5, 0, 3], ["Improved Execute", 2, 1, 3], ["Enrage", 5, 2, 3, 4], ["Improved Slam", 5, 0, 4], ["Death Wish", 1, 1, 4, 4], ["Improved Intercept", 2, 3, 4], ["Flurry", 5, 2, 5], ["Improved Berserker Rage", 2, 0, 5], ["Bloodthirst", 1, 1, 6]],
    ["Protection", ["Shield Specialization", 5, 1, 0, 2], ["Anticipation", 5, 2, 0], ["Improved Shield Block", 3, 2, 1], ["Improved Bloodrage", 2, 0, 1], ["Toughness", 5, 3, 1], ["Iron Will", 5, 0, 2], ["Last Stand", 1, 1, 2], ["Improved Revenge", 3, 2, 2], ["Defiance", 5, 3, 2], ["Improved Sunder Armor", 3, 0, 3], ["Improved Disarm", 3, 1, 3], ["Improved Taunt", 2, 2, 3], ["Improved Shield Wall", 2, 0, 4], ["Concussion Blow", 1, 1, 4, 3], ["Improved Shield Bash", 2, 2, 4], ["One-Handed Specialization", 5, 2, 5], ["Shield Slam", 1, 1, 6]]],
  MAGE: [["Arcane", ["Arcane Subtlety", 2], ["Arcane Focus", 5], ["Arcane Concentration", 5], ["Arcane Meditation", 3], ["Presence of Mind", 1], ["Arcane Mind", 5], ["Arcane Power", 1]], ["Fire", ["Improved Fireball", 5], ["Impact", 5], ["Ignite", 5], ["Pyroblast", 1], ["Burning Soul", 2], ["Fire Power", 5], ["Combustion", 1]], ["Frost", ["Improved Frostbolt", 5], ["Elemental Precision", 3], ["Ice Shards", 5], ["Piercing Ice", 3], ["Shatter", 5], ["Ice Block", 1], ["Ice Barrier", 1]]],
  DRUID: [["Balance", ["Improved Wrath", 5], ["Nature's Grasp", 1], ["Improved Moonfire", 5], ["Omen of Clarity", 1]], ["Feral Combat", ["Ferocity", 5], ["Feral Aggression", 5], ["Feral Instinct", 5], ["Feline Swiftness", 2]], ["Restoration", ["Furor", 5], ["Nature's Focus", 5], ["Subtlety", 5], ["Reflection", 3]]],
  PALADIN: [["Holy", ["Divine Strength", 5], ["Divine Intellect", 5], ["Spiritual Focus", 5], ["Illumination", 5]], ["Protection", ["Redoubt", 5], ["Precision", 3], ["Toughness", 5], ["Holy Shield", 1]], ["Retribution", ["Benediction", 5], ["Conviction", 5], ["Seal of Command", 1], ["Vengeance", 5]]],
};
DATA.talents = Object.fromEntries(Object.entries(CLASS_TREES).map(([key, trees], k) => [key, trees.map(([name, ...talents], i) => ({ id: k * 10 + i + 1, name, spent: 0, set: 1, active: false, icon: null,
  talents: talents.map(([talent, max, column, row, to], at) => ({ id: k * 1000 + i * 100 + at, name: talent, icon: null, rank: 0, max, x: ((column ?? at % 3) + 1) * 600, y: ((row ?? Math.floor(at / 3)) + 1) * 600, to: to ? [k * 1000 + i * 100 + at + to] : [], about: null })) }))]));
/** Points of one set: a list of ranks for each tree. */
const spec = (key, ranks, set = 1, active = true) => DATA.talents[key].map((t, i) => {
  const talents = t.talents.map((one, at) => ({ ...one, rank: Math.min(ranks[i]?.[at] || 0, one.max) })).filter(one => one.rank);
  return { ...t, set, active, talents, spent: talents.reduce((sum, one) => sum + one.rank, 0) };
});
const LABELS = ["", "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted"], MOST = [0, 36000, 3000, 3000, 3000, 6000, 12000, 21000, 0];
const FACTIONS = [["Alliance", "Darnassus"], ["Alliance", "Gnomeregan Exiles"], ["Alliance", "Ironforge"], ["Alliance", "Stormwind"], ["Steamwheedle Cartel", "Booty Bay"], ["Steamwheedle Cartel", "Gadgetzan"], ["Other", "Argent Dawn"], ["Other", "Bloodsail Buccaneers"], ["Other", "Timbermaw Hold"]];
/** Each a standing and how far along it is, in the order above. */
const reputation = (...known) => known.map((one, i) => one && { id: i + 1, group: FACTIONS[i][0], name: FACTIONS[i][1], standing: one[0], label: LABELS[one[0]], value: MOST[one[0]] ? one[1] : 0, most: MOST[one[0]] }).filter(Boolean);

// ---- quests
const QUESTS = { "Dun Morogh": [[287, 9, "Frostmane Hold"], [291, 10, "The Reports"], [310, 6, "Bitter Rivals"], [313, 7, "The Grizzled Den"], [314, 12, "Protecting the Herd"], [317, 6, "Stocking Jetsteam"], [319, 8, "A Favor for Evershine"], [384, 7, "Beer Basted Boar Ribs"]],
  "Loch Modan": [[217, 17, "In Defense of the King's Lands"], [255, 19, "Mercenaries"], [257, 16, "A Hunter's Boast"], [258, 17, "A Hunter's Challenge"], [267, 12, "The Trogg Threat"], [271, 20, "Vyrin's Revenge"]],
  Wetlands: [[275, 26, "Blisters on The Land"], [276, 21, "Tramping Paws"], [279, 22, "Claws from the Deep"], [288, 27, "The Third Fleet"], [289, 29, "The Cursed Crew"]],
  "Un'Goro Crater": [[3881, 53, "Expedition Salvation"], [3882, 51, "Roll the Bones"], [3883, 52, "Alien Ecology"], [3884, 50, "Williden's Journal"], [974, 55, "Finding the Source"]],
  "Burning Steppes": [[3822, 53, "Krom'Grul"], [3823, 52, "Extinguish the Firegut"], [4022, 54, "A Taste of Flame"], [4182, 54, "Dragonkin Menace"]],
  Winterspring: [[4842, 56, "Strange Sources"], [977, 58, "Are We There, Yeti?"]], Warrior: [[1638, 10, "A Warrior's Training"], [1639, 10, "Bartleby the Drunk"], [1665, 10, "Bartleby's Mug"]] };
DATA.quests = Object.fromEntries(Object.entries(QUESTS).flatMap(([place, all]) => all.map(([id, level, name]) => [id, { name, level, place }])));
const quest = (id, state, ...steps) => ({ id, name: DATA.quests[id].name, level: DATA.quests[id].level, group: DATA.quests[id].place, state, steps: steps.map(([text, have, most]) => ({ text, have, most, done: have >= most })) });
/** Finished up to a level, except those in the log, the last few with a day. */
const finished = (level, days, log, except = []) => {
  const ids = Object.entries(DATA.quests).filter(([id, q]) => q.level <= level && !except.includes(q.place) && !log.some(one => one.id === +id)).sort(([, a], [, b]) => a.level - b.level).map(([id]) => +id);
  return ids.map((id, at) => [id, at < ids.length - days.length ? 0 : Math.floor(Date.now() / 864e5) - days[at - ids.length + days.length]]);
};
const BRAM_LOG = [quest(3883, "active", ["Hive samples gathered", 1, 1], ["Soil samples gathered", 14, 25]), quest(974, "ready", ["Find the source", 1, 1]), quest(4182, "active", ["Black dragonspawn slain", 7, 15]), quest(977, "active", ["Ice yetis slain", 0, 10])];
const WREN_LOG = [quest(288, "ready", ["Crates of rum", 1, 1]), quest(289, "active", ["Crew members slain", 9, 13], ["First mate slain", 0, 1])];

// ---- people
/** How far a level is, and the rested XP when they logged out: parts of a level. */
const xp = (level, share, rested, resting = true) => { const most = level * level * 40 + 360; return { now: Math.ceil(most * share), most, rested: Math.round(most * rested), resting }; };
function person(guid, account, name, level, race, className, gold, hoursAgo, parts) {
  const [first, surname] = name.split(" "), at = NOW - hoursAgo * 3600, classFile = className.toUpperCase();
  return { guid, account, name: first, surname, level, race, class: className, classFile, faction: "Alliance", guild: "The Lamplighters", picture: `demo/${classFile}`, money: gold * 10000 + 3475,
    gear: {}, bags: [], bank: [], mail: [], mailTotal: parts.mail?.length || 0, professions: [], progress: [], talents: [], reputation: [], legacy: [], history: [], quests: [], pastquests: [], experience: { now: 0, most: 0, rested: 0, resting: false }, goldDay: 0, challenges: { points: 0, most: null, done: [] }, unrecorded: [], private: [], scanned: { character: at, gear: at, bags: at, bank: at, mail: at, professions: at, experience: at }, ...parts };
}
const mail = (sender, subject, days, gold, list) => ({ sender, subject, money: gold * 10000, expiresAt: NOW + days * 86400, items: list.map(([id, count]) => ({ id, count, link: null, name: null })) });
DATA.characters = [
  person("bram", "one", "Bram Oakhollow", 60, "Dwarf", "Warrior", 921, .4, { talents: [...spec("WARRIOR", [[3, 5, 0, 2, 5, 0, 2, 1, 3, 5, 2, 0, 1, 5, 0, 0, 1], [5, 5, 0, 5, 0, 0, 0, 0, 0, 0, 1]]), ...spec("WARRIOR", [[0, 5], [0, 5], [5, 5, 3, 2, 5, 2, 1, 3, 5, 3, 0, 2, 1, 1, 0, 0, 1]], 2, false)],
    reputation: reputation([5, 1200], [6, 4350], [8, 0], [7, 11800], [6, 900], [5, 3100], [6, 7420], [1, 20000], [3, 1500]), legacy: legacy({ "Working Overtime": 5, "Performance Bonus": 3, "Dedicated Study": 1, "Thrill of Adventure": 5, "Talented": 3, "Field Guide": 3, "Reinforce": 5, "Permanence": 2 }), quests: BRAM_LOG, pastquests: finished(60, [9, 9, 8, 6, 6, 5, 3, 3, 2, 2, 1, 0, 0], BRAM_LOG), challenges: feats(17, [1, 2, 5, 8], [6]), challengeSteps: { 3: {}, 4: { 1: 1, 2: 1 }, 7: { 1: 214 }, 9: { 1: 41 } },
    gear: wear(60, "Plate", ["Strength", "Stamina", "Improves your chance to get a critical strike by 1%."], [[1, "Helm of the Old Gate", 3], [2, "Emberlink Chain", 3], [3, "Stonewarden Pauldrons", 4], [15, "Cloak of the Long Road", 2], [5, "Breastplate of the Old Gate", 3], [4, "Rolled Linen Shirt", 1], [19, "Lamplighters Tabard", 1], [9, "Ironbark Bracers", 2], [10, "Forgemaster's Grips", 3], [6, "Girdle of Steady Hands", 3], [7, "Stonewarden Legplates", 4], [8, "Boots of the Deep Mine", 3], [11, "Signet of the Lamplighters", 3], [12, "Band of Hollow Oak", 2], [13, "Lucky Hearth Coin", 3], [14, "Whistle of the Watch", 2], [16, "Dawnbreaker", 4], [17, "Bulwark of the Old Gate", 4], [18, "Brass Hunting Rifle", 2]]),
    bags: [filled(16, 3, [...USABLE.slice(0, 4), ...g("Mithril Bar", "Coarse Stone", "Iron Ore"), TREASURE[2], USABLE[5]]), filled(14, 5, g("Iron Bar", "Silk Cloth", "Boar Haunch"))],
    bank: [filled(28, 8, [...g("Mithril Bar", "Iron Bar", "Copper Bar", "Coarse Stone", "Thick Hide"), TREASURE[3], TREASURE[4], USABLE[4], ...g("Wool Cloth")])],
    progress: progress({ "boss Onyxia's Lair": [1, 1], "boss Barrow Deeps": [7, 4], "boss Hyjal Summit": 3, "raid Onyxia's Lair": true, "raid Barrow Deeps, last bosses": 1, "door Scholomance": true, "door City of Dalaran": 1, "shortcut Scarlet Monastery": true, "shortcut Blackrock Depths": true, "unlock Riding": 2, "unlock Cozy Sleeping Bag": 6, "dungeon The Deadmines": 6, "dungeon Uldaman": 7, "dungeon Scholomance": 5 }), professions: crafts([["Blacksmithing", 293], ["Mining", 300], ["Cooking", 225], ["First Aid", 260]]) }),
  person("mira", "one", "Mira Vale", 42, "Gnome", "Mage", 183, 3, { experience: xp(42, .62, .83), talents: spec("MAGE", [[2, 5], [], [5, 3, 5, 3, 5, 1, 1]]), reputation: reputation([5, 400], [7, 2600], [6, 5200], [6, 8100], [4, 2100], [5, 640], null, [2, 1200]), legacy: legacy({ "Bountiful Harvest": 5, "Luremaster": 2, "Well Rested": 5, "Gourmand": 2 }), challenges: feats(17, [6], [1, 2, 5, 8]),
    gear: wear(42, "Cloth", ["Intellect", "Spirit", "Restores 4 mana per 5 sec."], [[1, "Starwatcher's Hat", 3, "hood"], [2, "Pendant of Small Hours", 2], [3, "Twilight Mantle", 2], [15, "Drape of Soft Snow", 3], [5, "Twilight Robe", 3], [9, "Silken Cuffs", 2], [10, "Gloves of Careful Sparks", 3], [6, "Twilight Sash", 2], [7, "Leggings of the Quiet Library", 3], [8, "Linen Slippers", 1], [11, "Band of Kindled Thought", 3], [12, "Copper Promise", 2], [13, "Pocket Orrery", 3], [16, "Staff of the Ninth Bell", 4, "staff"], [18, "Apprentice's Wand", 2, "wand"]]),
    bags: [filled(16, 2, [USABLE[1], USABLE[3], ...g("Silk Cloth", "Silver Thread", "Shimmer Dust", "Glowing Essence"), TREASURE[1], USABLE[6]]), filled(12, 9, g("Wool Cloth", "Linen Cloth"))],
    bank: [filled(28, 4, [...g("Silk Cloth", "Wool Cloth", "Linen Cloth", "Silver Thread", "Shimmer Dust", "Glowing Essence"), TREASURE[0]])],
    mail: [mail("Bram Oakhollow", "For your next robe", 12, 5, [[GOODS["Silk Cloth"], 20], [GOODS["Silver Thread"], 6]]), mail("Pip Lark", "Found this, thought of you", 26, 0, [[TREASURE[0], 1]])],
    progress: progress({ "door City of Dalaran": true, "shortcut Scarlet Monastery": true, "raid Onyxia's Lair": 0, "unlock Riding": 1, "unlock Cozy Sleeping Bag": 6, "dungeon The Deadmines": 5, "dungeon Uldaman": 2 }), professions: crafts([["Tailoring", 233], ["Enchanting", 210], ["Fishing", 75]]) }),
  person("fern", "two", "Fern Stillwater", 28, "Night Elf", "Druid", 24, 74, { experience: xp(28, .18, .41), talents: spec("DRUID", [[5, 1], [5, 0, 5, 2]]), reputation: reputation([6, 1100], [5, 90], [5, 300], [5, 2050]),
    gear: wear(28, "Leather", ["Agility", "Spirit", ""], [[1, "Antlered Circlet", 2, "crown"], [3, "Mossback Spaulders", 2], [15, "Cloak of Green Rain", 2], [5, "Harness of the Glade", 3], [9, "Bark Wraps", 1], [10, "Gardener's Gloves", 2], [6, "Woven Vine Belt", 2], [7, "Mossback Leggings", 2], [8, "Traveler's Boots", 2], [11, "Ring of First Frost", 2], [16, "Riverstone Mace", 3, "hammer"], [17, "Bundle of Dry Reeds", 2, "sprout"]]),
    bags: [filled(16, 6, [USABLE[0], ...g("Lakeleaf", "Sunpetal", "Mossroot", "Nightbell", "Raw River Trout")])], bank: [filled(28, 11, g("Lakeleaf", "Sunpetal", "Mossroot", "Nightbell"))],
    progress: progress({ "unlock Cozy Sleeping Bag": 4, "dungeon The Deadmines": 6 }), professions: crafts([["Alchemy", 142], ["Herbalism", 150], ["Cooking", 119]], 150) }),
  person("tess", "two", "Tessaly Reed", 17, "Human", "Rogue", 6, 70, { experience: xp(17, .87, 1.2),
    gear: wear(17, "Leather", ["Agility", "Stamina", ""], [[3, "Patched Shoulderpads", 1], [15, "Threadbare Cape", 1], [5, "Dockside Vest", 2], [4, "Striped Sailor's Shirt", 1], [9, "Rope Bracers", 1], [10, "Nimble Fingers", 2], [6, "Many-Pocketed Belt", 2], [7, "Dockside Breeches", 1], [8, "Traveler's Boots", 2], [11, "Borrowed Ring", 2], [16, "Letter Opener", 2], [17, "Butter Knife", 1, "sword"]]),
    bags: [filled(16, 1, [USABLE[4], USABLE[5], ...g("Light Leather", "Linen Cloth")])], unrecorded: ["bank", "mail"], progress: progress({ "unlock Cozy Sleeping Bag": 1, "dungeon The Deadmines": 1 }), professions: crafts([["Leatherworking", 71, 1], ["Skinning", 78], ["First Aid", 40]], 150) }),
];
/** Some months of earning and spending, the way the addon keeps it. */
function saved(c, index) {
  let seed = index * 7717 + 11, silver = c.money / 100;
  const next = () => (seed = seed * 16807 % 2147483647) / 2147483647, today = Math.floor((Date.now() - new Date().getTimezoneOffset() * 6e4) / 864e5), past = [];
  const daily = Math.max(silver / 90, 150);
  // Backwards from what there is now.
  for (let ago = 1; ago <= 130 + index * 40 % 170; ago++) {
    if (next() < .7) silver -= next() < .05 ? -silver * .22 : (next() - .2) * daily * 1.6;
    silver = Math.max(silver, 20 + next() * 60);
    past.unshift([today - ago, Math.floor(silver)]);
  }
  return Object.assign(c, { goldDay: today, history: past.filter(([, now], i) => !i || now !== past[i - 1][1]) });
}
DATA.characters.forEach(saved);
// A bank is often recorded less recently than the rest.
DATA.characters[0].scanned.bank = NOW - 6 * 86400;
const copy = value => structuredClone(value);
/** Someone who shares a sheet, or shares in the game when `more` says so. */
function friend(id, name, minutes, sections, characters, more) {
  return { id, name, title: `${name}'s characters`, refreshedAt: NOW - minutes * 60, error: null, sections, ...more, data: { ...DATA, characters: characters.map((c, i) => ({ ...(sections.includes("history") ? saved(c, i + 5) : c), scanned: { sheet: NOW - minutes * 60 } })) } };
}
const share = (id, name, parts, more) => ({ id, name, scope: "accounts", accounts: ["one", "two"], characters: [], skip: [], own: {}, auto: true, accountNames: false, sheetId: `demo-${id}`, title: null, publishedAt: NOW - 240, ...Object.fromEntries(PARTS.map(([key]) => [key, parts.includes(key)])), ...more });
const EVERYTHING = PARTS.map(p => p[0]);
const VERSION = "0.33.0";
const world = {
  game: "C:\\Games\\World of Warcraft\\_forever_", addon: "installed", addonVersion: VERSION, addonStep: null, versions: { app: VERSION, addon: VERSION }, updates: { app: null, waiting: false, needsReload: false, checkedAt: NOW - 1800, problem: null }, updateHours: 6,
  data: DATA, dataError: null, lost: [], savedAt: NOW - 130, googleReady: true, signedIn: true, shareErrors: {}, friendMinutes: 15, quitOnClose: false, hideInGame: false,
  accounts: [{ id: "one", name: "Main", used: true, characters: 2, savedAt: NOW - 150 }, { id: "two", name: "Alts", used: true, characters: 2, savedAt: NOW - 3 * 86400 }],
  shares: [share("a", "My characters - Sneaky Fluffy Murloc Muffin", EVERYTHING, { accountNames: true }), share("b", "What I can craft - Grumpy Dancing Kobold Teapot", ["professions", "recipes"])],
  friends: [friend("jo", "Jo", 6, ["gear", "bags", "professions", "recipes"], [
    person("pip", "", "Pip Lark", 58, "Human", "Priest", 0, 0, { gear: wear(58, "Cloth", ["Spirit", "Intellect", "Increases healing done by spells by up to 22."], [[1, "Halo of Plain Tin", 3, "crown"], [3, "Mantle of Kind Words", 3], [15, "Shawl of the Night Watch", 2], [5, "Vestments of Morning", 4], [10, "Gloves of Kind Words", 3], [6, "Cord of Plain Prayer", 2], [7, "Skirt of Morning", 3], [8, "Sandals of the Mile", 3], [11, "Ring of Second Chances", 4], [13, "Little Brass Bell", 3], [16, "Candlebearer", 3, "staff"], [18, "Wand of Low Light", 2, "wand"]]), bags: [filled(16, 7, [USABLE[1], USABLE[2], ...g("Sunpetal", "Silk Cloth", "Nightbell")])], professions: crafts([["Alchemy", 288], ["Herbalism", 291], ["First Aid", 300]]) }),
    person("oona", "", "Oona Moss", 33, "Dwarf", "Hunter", 0, 0, { gear: wear(33, "Leather", ["Agility", "Stamina", ""], [[1, "Hood of the Tall Grass", 2, "hood"], [3, "Trailworn Spaulders", 2], [5, "Trailworn Jerkin", 2], [7, "Trailworn Chaps", 2], [8, "Boots of the Tall Grass", 3], [16, "Skinner's Hatchet", 2, "axe"], [18, "Bow of the Tall Grass", 3]]), bags: [filled(16, 12, [...g("Thick Hide", "Light Leather", "Boar Haunch"), USABLE[6]])], professions: crafts([["Leatherworking", 188], ["Skinning", 201], ["Fishing", 90]]) }),
    person("bas", "", "Basil Thorne", 24, "Human", "Rogue", 0, 0, { gear: wear(24, "Leather", ["Agility", "Stamina", ""], [[3, "Trailworn Spaulders", 2], [5, "Dockside Vest", 2], [7, "Trailworn Chaps", 2], [8, "Traveler's Boots", 2], [16, "Letter Opener", 2]]), bags: [filled(16, 4, g("Silk Cloth", "Wool Cloth", "Copper Bar"))], professions: crafts([["Tailoring", 131, 2], ["Enchanting", 122, 1], ["Fishing", 60]], 150) })]),
  friend("robin", "Robin", 11, ["professions", "recipes", "progress"], [
    person("kes", "", "Kestrel Dunn", 37, "Dwarf", "Paladin", 0, 0, { professions: crafts([["Blacksmithing", 214, 2], ["Enchanting", 180, 2], ["Cooking", 150, 1]]) }),
    person("odd", "", "Oddny Marsh", 21, "Human", "Mage", 0, 0, { professions: crafts([["Tailoring", 118, 1], ["Cooking", 96, 1]], 150) }),
    person("hal", "", "Hale Winter", 60, "Night Elf", "Druid", 0, 0, { progress: progress({ "raid Onyxia's Lair": true, "raid Barrow Deeps, last bosses": true, "boss Barrow Deeps": [9, 6], "boss Onyxia's Lair": [1, 0], "door Scholomance": 3, "unlock Riding": 2, "dungeon Scholomance": 8 }, false), professions: crafts([["Alchemy", 300], ["Herbalism", 300], ["Cooking", 300], ["Fishing", 285]]) })])],
  liveFriends: [friend("sam", "Sam", .3, ["experience", "gear", "bags", "bank", "professions", "recipes", "progress", "quests", "pastquests", "talents", "reputation", "legacy", "gold", "history"], [
    person("wren", "Main", "Wren Hollis", 46, "Gnome", "Warlock", 212, 0, { quests: WREN_LOG, pastquests: finished(28, [4, 4, 2, 0], WREN_LOG, ["Warrior", "Dun Morogh"]), experience: xp(46, .35, .52, false), reputation: reputation([4, 2800], [7, 900], [6, 3300], [6, 10400], [5, 200]), legacy: legacy({ "Well Rested": 5, "High Alert": 2, "Frequent Flier": 3, "Diplomat": 4 }), gear: wear(46, "Cloth", ["Intellect", "Stamina", "Increases damage done by spells by up to 14."], [[1, "Cowl of the Last Lantern", 3, "hood"], [2, "Inkstone Pendant", 2], [3, "Mantle of the Last Lantern", 3], [15, "Moth-Eaten Drape", 1], [5, "Robe of the Last Lantern", 4], [9, "Ashen Cuffs", 2], [10, "Handwraps of Small Print", 3], [6, "Cord of the Last Lantern", 2], [7, "Ashen Trousers", 2], [8, "Slippers of Quiet Exits", 3], [11, "Signet of the Lamplighters", 3], [13, "Jar of Night Air", 3, "lamp"], [16, "Contract and Quill", 3, "staff"], [18, "Wand of Low Light", 2, "wand"]]), bags: [filled(16, 2, [USABLE[0], USABLE[1], ...g("Silk Cloth", "Shimmer Dust", "Moonlit Opal")].filter(Boolean))], bank: [filled(28, 5, g("Silk Cloth", "Mithril Bar", "Silver Thread", "Nightbell"))], progress: progress({ "door City of Dalaran": 1, "shortcut Scarlet Monastery": true, "unlock Riding": 1, "unlock Cozy Sleeping Bag": 3, "dungeon The Deadmines": 4, "dungeon Uldaman": 4 }, false), professions: crafts([["Tailoring", 246], ["Mining", 190], ["First Aid", 210]]) }),
    person("tam", "Main", "Tam Ashdown", 52, "Human", "Paladin", 88, 0, { experience: xp(52, .71, 0, false), talents: spec("PALADIN", [[5, 5, 5, 4], [0, 3, 5], [5, 5, 1]]), reputation: reputation([4, 900], [5, 1500], [7, 14200], [8, 0], null, [4, 2950], [5, 5100]), legacy: legacy({ "Reinforce": 5, "For Great Honor": 5 }), gear: wear(52, "Plate", ["Strength", "Stamina", ""], [[1, "Greathelm of Open Doors", 3], [3, "Pauldrons of Open Doors", 2], [5, "Lamplighter's Breastplate", 3], [10, "Balanced Gauntlets", 2], [7, "Legplates of Open Doors", 3], [8, "Sabatons of the Toll Road", 2], [16, "Balanced Mithril Sword", 3], [17, "Tollkeeper's Shield", 3]]), bags: [filled(16, 9, [USABLE[2], TREASURE[2], ...g("Thick Hide", "Boar Haunch")])], bank: [filled(28, 3, g("Iron Bar", "Coarse Stone"))], progress: progress({ "raid Onyxia's Lair": 9, "door City of Dalaran": true, "shortcut Blackrock Depths": 1, "unlock Riding": 1, "dungeon Uldaman": 9 }, false), professions: crafts([["Leatherworking", 240], ["Skinning", 252], ["Cooking", 200]]) }),
    person("ivo", "Alts", "Ivo Larkin", 19, "Dwarf", "Hunter", 3, 0, { experience: xp(19, .44, 1.5), gear: wear(19, "Leather", ["Agility", "Stamina", ""], [[3, "Patched Shoulderpads", 1], [5, "Dockside Vest", 2], [8, "Traveler's Boots", 2], [16, "Skinner's Hatchet", 2, "axe"], [18, "Brass Hunting Rifle", 2]]), bags: [filled(16, 8, g("Light Leather", "Raw River Trout", "Linen Cloth"))], bank: [filled(28, 6, g("Copper Bar", "Silk Cloth"))], progress: progress({ "dungeon The Deadmines": 2 }, false), professions: crafts([["Blacksmithing", 88, 1], ["Mining", 97], ["Fishing", 45]], 150) })],
    { live: true, added: "Wren Hollis" })],
};

// ---- what the app asks for
const OUTSIDE = "This is a demo. That needs the real app.";
function preview(s) {
  const has = (c, key) => s.own[c.account] ? s.own[c.account].includes(key) : s[key], full = c => `${c.name} ${c.surname}`;
  const who = DATA.characters.filter(c => !s.skip.includes(c.guid) && (s.scope === "all" || (s.scope === "accounts" ? s.accounts.includes(c.account) : s.characters.includes(c.guid))));
  const any = key => who.some(c => has(c, key)), tabs = [];
  const table = (title, header, rows) => tabs.push({ title, header, rows: rows.slice(0, 14), total: rows.length, canvas: null });
  const spot = (row, column, text, more) => ({ row, column, rows: 1, columns: 1, content: { text }, fill: null, color: 0xf1efe9, size: 11, bold: false, display: false, across: 0, down: 1, wrap: false, underline: null, note: null, ...more });
  const number = color => parseInt(color.slice(1), 16), spots = [spot(1, 1, "Characters", { size: 24, display: true, columns: 2 })], heights = [24, 52, 14];
  if (any("gold")) spots.push(spot(1, 3, `${money(who.filter(c => has(c, "gold")).reduce((sum, c) => sum + c.money, 0))} in all`, { color: 0xf0c75e, size: 13, across: 2, columns: 2 }));
  who.forEach((c, i) => {
    const row = 3 + i * 2, color = number(CLASS_COLORS[c.classFile]);
    heights.push(74, 10);
    spots.push(spot(row, 1, "", { fill: color }), spot(row, 2, `  ${full(c)}`, { fill: 0x1a1b1d, color, size: 17, display: true }),
      spot(row, 3, has(c, "professions") ? c.professions.slice(0, 2).map(p => `${p.name} ${p.rank}`).join(", ") : `Level ${c.level} ${c.class}`, { fill: 0x1a1b1d, color: 0xa3a29c }),
      spot(row, 4, has(c, "gold") ? `${money(c.money)}  ` : "", { fill: 0x1a1b1d, color: 0xf0c75e, across: 2 }));
  });
  tabs.push({ title: "Overview", header: [], rows: [], total: 0, canvas: { id: 1, title: "Overview", columns: [24, 5, 300, 330, 190, 24], rows: [...heights, 40], spots } });
  table("Characters", ["Character", "Level", "Race", "Class", "Guild", ...(any("experience") ? ["XP", "XP for the level", "Rested XP"] : []), ...(any("gold") ? ["Gold"] : [])], who.map(c => [full(c), c.level, c.race, c.class, c.guild, ...(any("experience") ? (has(c, "experience") && c.experience.most ? [c.experience.now, c.experience.most, c.experience.rested] : ["", "", ""]) : []), ...(any("gold") ? [has(c, "gold") ? c.money / 1e4 : ""] : [])]));
  const name = stack => [DATA.items[stack.id].name, 1];
  if (any("gear")) table("Gear", ["Character", "Slot", "Item", "Item level"], who.filter(c => has(c, "gear")).flatMap(c => Object.entries(c.gear).map(([slot, s]) => [full(c), SLOTS[slot], name(s), DATA.items[s.id].itemLevel])));
  const held = key => who.filter(c => has(c, key)).flatMap(c => c[key].flatMap(bag => Object.values(bag.slots)).map(s => [name(s), s.count, full(c), key === "bags" ? "Bags" : "Bank"]));
  if (any("bags") || any("bank")) table("Items", ["Item", "Count", "Character", "Where"], [...held("bags"), ...held("bank")]);
  if (any("professions")) table("Professions", ["Character", "Profession", "Skill", "Maximum"], who.filter(c => has(c, "professions")).flatMap(c => c.professions.map(p => [full(c), p.name, p.rank, p.maxRank])));
  if (any("progress")) table("Progress", ["Character", "Kind", "What", "Status", "Done", "Out of"], who.filter(c => has(c, "progress")).flatMap(c => c.progress.filter(p => p.state !== "none").map(p => [full(c), PROGRESS_GROUPS.find(g => g[0] === p.group)[1], p.name, progressText(p), p.steps ? p.step : "", p.steps || ""])));
  if (any("talents")) table("Talents", ["Character", "Set", "Tree", "Talent", "Points", "Out of"], who.filter(c => has(c, "talents")).flatMap(c => c.talents.flatMap(t => t.talents.map(one => [full(c), t.active ? "In use" : "Other set", t.name, one.name, one.rank, one.max]))));
  if (any("reputation")) table("Reputation", ["Character", "Group", "Faction", "Standing", "Reputation", "Out of"], who.filter(c => has(c, "reputation")).flatMap(c => c.reputation.map(f => [full(c), f.group, f.name, f.label, f.most ? f.value : "", f.most || ""])));
  if (any("quests")) table("Quest log", ["Character", "Quest", "Level", "Where", "Status"], who.filter(c => has(c, "quests")).flatMap(c => c.quests.map(q => [full(c), q.name, q.level, q.group, QUEST_STATES[q.state][0]])));
  if (any("pastquests")) table("Quest history", ["Character", "Quest", "Level", "Where", "Finished on"], who.filter(c => has(c, "pastquests")).flatMap(c => [...c.pastquests].reverse().map(([id, day]) => [full(c), DATA.quests[id].name, DATA.quests[id].level, DATA.quests[id].place, day ? dayText(day) : ""])));
  if (any("legacy")) table("Legacy talents", ["Character", "Tree", "Talent", "Points", "Out of"], who.filter(c => has(c, "legacy")).flatMap(c => c.legacy.flatMap(t => t.talents.map(one => [full(c), t.name, one.name, one.rank, one.max]))));
  if (any("challenges")) table("Legacy challenges", ["Character", "Group", "Kind", "Challenge", "Points"], who.filter(c => has(c, "challenges")).flatMap(c => c.challenges.done.map(d => [full(c), d.group || d.category, d.category, d.name, d.points])));
  if (any("history") && any("gold")) table("Gold history", ["Character", "Day", "Gold"], who.filter(c => has(c, "history") && has(c, "gold")).flatMap(c => goldPoints({ mine: true, person: "mine", data: DATA }, c).map(([day, copper]) => [full(c), dayText(day), copper / 1e4])));
  if (any("recipes")) table("Recipes", ["Recipe", "Who can make it"], who.filter(c => has(c, "recipes")).flatMap(c => c.professions.flatMap(p => p.recipes).map(id => [[DATA.recipes[id].name, 1], full(c)])));
  return tabs;
}
const answers = {
  view: () => copy(world),
  figure: ({ picture }) => bannerPicture(picture.split("/")[1]),
  preview: ({ share }) => preview(share),
  autostart: () => true,
  save_share({ share }) {
    const old = world.shares.find(s => s.id === share.id), id = share.id || `new${world.shares.length}`;
    if (old) Object.assign(old, copy(share)); else world.shares.push({ ...copy(share), id, sheetId: `demo-${id}` });
    return id;
  },
  publish({ id }) { world.shares.find(s => s.id === id).publishedAt = Date.now() / 1000; },
  remove_share({ id }) { world.shares = world.shares.filter(s => s.id !== id); },
  delete_share({ id }) { world.shares = world.shares.filter(s => s.id !== id); return false; },
  save_account({ id, name, used }) { Object.assign(world.accounts.find(a => a.id === id), { name, used }); },
  rename_friend({ id, name }) { world.friends.find(f => f.id === id).name = name; },
  open_quest({ id }) { window.open(`https://www.wowhead.com/forever/quest=${Number(id)}`, "_blank", "noopener"); },
  keep_sheet() { throw OUTSIDE; },
  move_sheet() { throw OUTSIDE; },
  remove_friend({ id }) { world.friends = world.friends.filter(f => f.id !== id); },
  add_friend() { throw OUTSIDE; },
  refresh_friends() { world.friends.forEach(f => { f.refreshedAt = Date.now() / 1000; }); },
  look_for_updates() { world.updates.checkedAt = Date.now() / 1000; },
  set_friend_minutes({ minutes }) { world.friendMinutes = minutes; },
  set_update_hours({ hours }) { world.updateHours = hours; },
  set_quit_on_close({ on }) { world.quitOnClose = on; },
  set_hide_in_game({ on }) { world.hideInGame = on; },
  set_autostart() {},
  sign_in() { world.signedIn = true; },
  sign_out() { world.signedIn = false; },
};
window.__TAURI__ = {
  event: { listen: async () => {} },
  core: { invoke: async (name, args) => { if (!answers[name]) throw OUTSIDE; return answers[name](args || {}); } },
};
}
