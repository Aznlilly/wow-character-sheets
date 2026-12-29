-- Progress: the raids, doors and boss summons that take a key or a quest, and how
-- to tell what a character has. To follow a new one, add it to the list below.
-- Nothing else has to change: the window, friends and the companion app show whatever
-- is in it. Friends' copies are matched by name, so a name should stay as it is.
local _, ns = ...

-- The raids, doors and boss summons that take a key or a quest.
--
-- name      what it opens
-- key       what has to be carried, or done
-- items     the key's item, and others that do the same. Without one, the quests count
-- group     where it is listed: raid, door, shortcut, summon, or later when that part
--           of the game isn't open yet
-- one       true when one person with it is enough for the group
-- quests    { id, name } in order, for everyone or for each faction. Quests in a list of
--           their own can be done in any order
-- any       true when any one of the quests is enough
-- need      things to collect on the way: { "Shards", item, item, ... }
-- faction   reputation on the way: { id, name, standing }
-- from      where it starts or drops, when there is no quest to name
-- only      the one faction it is for
ns.KEYS = {
	{ name = "Onyxia's Lair", key = "Drakefire Amulet", items = { 16309 }, group = "raid", quests = {
		Alliance = {
			{ 4182, "Dragonkin Menace" }, { 4183, "The True Masters" }, { 4184, "The True Masters" }, { 4185, "The True Masters" },
			{ 4186, "The True Masters" }, { 4223, "The True Masters" }, { 4224, "The True Masters" }, { 4241, "Marshal Windsor" },
			{ 4242, "Abandoned Hope" }, { 4264, "A Crumpled Up Note" }, { 4282, "A Shred of Hope" }, { 4322, "Jail Break!" },
			{ 6402, "Stormwind Rendezvous" }, { 6403, "The Great Masquerade" }, { 6501, "The Dragon's Eye" }, { 6502, "Drakefire Amulet" },
		},
		Horde = {
			{ 4903, "Warlord's Command" }, { 4941, "Eitrigg's Wisdom" }, { 4974, "For The Horde!" }, { 6566, "What the Wind Carries" },
			{ 6567, "The Champion of the Horde" }, { 6568, "The Testament of Rexxar" }, { 6569, "Oculus Illusions" }, { 6570, "Emberstrife" },
			{ { 6582, "The Test of Skulls, Scryer" }, { 6583, "The Test of Skulls, Somnus" }, { 6584, "The Test of Skulls, Chronalis" } },
			{ 6585, "The Test of Skulls, Axtroz" }, { 6601, "Ascension..." }, { 6602, "Blood of the Black Dragon Champion" },
		},
	} },
	{ name = "Barrow Deeps, last bosses", key = "Brooch of the Wardens", items = { 277136 }, group = "raid", one = true,
		need = { "Shards", 277172, 277174, 277175, 277178, 277179 }, faction = { 2819, "The Watchers", 6 },
		quests = { { 96265, "Secret of the Barrow Deeps" }, { 96266, "Secret of the Barrow Deeps" } } },

	{ name = "City of Dalaran", key = "Dalaran Sewer Key", items = { 277507 }, group = "door", one = true, quests = {
		Alliance = { { 92432, "An Alarming Request" }, { 92458, "Heart of Disruption" } },
		Horde = { { 93680, "Key to the City" }, { 544, "Prison Break In" }, { 545, "Dalaran Patrols" }, { 92434, "Blood in the Streets" }, { 96984, "Heart of Disruption" } },
	} },
	{ name = "Scholomance", key = "Skeleton Key", items = { 13704 }, group = "door", one = true, quests = {
		Alliance = {
			{ 5092, "Clear the Way" }, { 5097, "All Along the Watchtowers" }, { 5533, "Scholomance" }, { 5537, "Skeletal Fragments" },
			{ 5538, "Mold Rhymes With..." }, { 5801, "Fire Plume Forged" }, { 5803, "Araj's Scarab" }, { 5505, "The Key to Scholomance" },
		},
		Horde = {
			{ 5096, "Scarlet Diversions" }, { 5098, "All Along the Watchtowers" }, { 838, "Scholomance" }, { 964, "Skeletal Fragments" },
			{ 5514, "Mold Rhymes With..." }, { 5802, "Fire Plume Forged" }, { 5804, "Araj's Scarab" }, { 5511, "The Key to Scholomance" },
		},
	} },
	{ name = "Upper Blackrock Spire", key = "Seal of Ascension", items = { 12344 }, group = "door", one = true,
		quests = { { 4742, "Seal of Ascension" }, { 4743, "Seal of Ascension" } } },

	{ name = "Scarlet Monastery", key = "The Scarlet Key", items = { 7146 }, group = "shortcut", one = true, from = "In Doan's Strongbox, in the Library" },
	{ name = "Dire Maul, west and north", key = "Crescent Key", items = { 18249 }, group = "shortcut", one = true, from = "Pusillin has it, in Dire Maul East" },
	{ name = "Stratholme, back gate", key = "Key to the City", items = { 12382 }, group = "shortcut", one = true, from = "Magistrate Barthilas drops it, in Stratholme" },
	{ name = "Blackrock Depths", key = "Shadowforge Key", items = { 11000 }, group = "shortcut", one = true,
		quests = { { 3801, "Dark Iron Legacy" }, { 3802, "Dark Iron Legacy" } } },
	{ name = "Blackrock Depths, cells", key = "Prison Cell Key", items = { 11140 }, group = "shortcut", one = true, from = "High Interrogator Gerstahn drops it, in Blackrock Depths" },
	{ name = "Gnomeregan, back door", key = "Workshop Key", items = { 6893 }, group = "shortcut", one = true, from = "Electrocutioner 6000 drops it, in Gnomeregan" },
	{ name = "Maraudon, portal", key = "Scepter of Celebras", items = { 17191 }, group = "shortcut", one = true,
		quests = { { 7044, "Legends of Maraudon" }, { 7046, "The Scepter of Celebras" } } },
	{ name = "Krol'dok Stronghold", key = "Krol'dok Compound Key", items = { 267089 }, group = "shortcut", one = true, quests = {
		Alliance = { { 94980, "Krol'dok Moulding" }, { 94981, "Key Ingredients" } },
		Horde = { { 94973, "Krol'dok Moulding" }, { 94974, "Key Ingredients" } },
	} },
	{ name = "Searing Gorge, gate", key = "Key to Searing Gorge", items = { 5396 }, group = "shortcut", only = "Alliance", quests = { { 3201, "At Last!" } } },

	{ name = "Zul'Farrak, Gahz'rilla", key = "Mallet of Zul'Farrak", items = { 9240 }, group = "summon", one = true,
		need = { "Sacred Mallet", 9241 }, from = "Starts with the Sacred Mallet, from Qiaga the Keeper" },
	{ name = "Sunken Temple, Avatar of Hakkar", key = "Egg of Hakkar", items = { 10465 }, group = "summon", one = true, used = true,
		quests = { { 3520, "Screecher Spirits" }, { 3528, "The God Hakkar" } } },

	{ name = "Molten Core", key = "Attunement to the Core", group = "later", quests = { { 7848, "Attunement to the Core" } } },
	{ name = "Blackwing Lair", key = "Blackhand's Command", group = "later", quests = { { 7761, "Blackhand's Command" } } },
	{ name = "Naxxramas", key = "The Dread Citadel", group = "later", any = true, faction = { 529, "Argent Dawn", 6 },
		quests = { { 9121, "The Dread Citadel - Naxxramas" }, { 9122, "The Dread Citadel - Naxxramas" }, { 9123, "The Dread Citadel - Naxxramas" } } },
	{ name = "Molten Core, Ragnaros", key = "Aqual Quintessence", items = { 17333, 22754 }, group = "later", one = true, from = "From the Hydraxian Waterlords" },
}

-- Raids and how many bosses they have. The game itself tells which ones are beaten. It
-- also tells about raids that aren't listed here.
ns.RAIDS = { { "Onyxia's Lair", 1 }, { "Barrow Deeps", 9 }, { "Hyjal Summit", 13 } }

-- Quests that give something for good, or teach something.
-- { name, what to do, quests, only }. They count one by one.
ns.UNLOCKS = {
	{ "Cozy Sleeping Bag", "A trail of notes, from level 14", { { 79007, 79008 }, 79192, 79980, 79974, 79975, 79976 } },
}

-- { class, level, what it gives, the quest's name, the quests that finish it (one is
-- enough, there is one for each race or faction), quests on the way, only }
ns.CLASS_QUESTS = {
	{ "WARRIOR", 10, "Defensive Stance", "Defense training", { 1665, 1683, 1498, 1819, 94003 }, { 1638, 1639, 1640, 1679, 1678, 1684, 1505, 1818 } },
	{ "WARRIOR", 10, "First warrior weapon", "Weapon from your trainer", { 1667, 1682, 1693, 1503, 1822 }, { 1666, 1680, 1681, 1686, 1692, 1502, 1820, 1821 } },
	{ "WARRIOR", 20, "Fire Hardened or Brutal armor", "Furen's Armor or Brutal Hauberk", { 1782, 1848 }, { 1701, 1705, 1706, 1700, 1838, 1825, 1824, 1823 } },
	{ "WARRIOR", 30, "Berserker Stance", "The Affray", { 1719 }, { 1718 } },
	{ "WARRIOR", 30, "Whirlwind weapon", "Whirlwind Weapon", { 1792 }, { 1791, 1712, 1713, 1714 } },
	{ "WARRIOR", 50, "Sunken Temple reward", "Voodoo Feathers", { 8425 }, { 8417, 8423, 8424 } },
	{ "WARRIOR", 54, "Dire Maul class book", "Codex of Defense", { 7499 } },

	{ "PALADIN", 12, "Redemption", "The Tome of Divinity", { 1785, 1788, 94441 }, { 1641, 1642, 1643, 1644, 1780, 1781, 1786, 1787, 1645, 1646, 1647, 1648, 1778, 1779, 1783, 1784, 94427, 94434, 94435, 94436, 94438, 94440 } },
	{ "PALADIN", 20, "Verigan's Fist", "The Test of Righteousness", { 1806 }, { 1649, 1650, 1651, 1652, 1653, 1654 }, "Alliance" },
	{ "PALADIN", 20, "Wolfsbane", "Old Fire-Eye", { 95140 }, { 95034, 95036, 95111, 95125, 95126 }, "Horde" },
	{ "PALADIN", 40, "Warhorse", "The Tome of Nobility", { 1661, 94971 }, { 4485, 4486, 97022 } },
	{ "PALADIN", 50, "Sunken Temple reward", "Forging the Mightstone", { 8418 }, { 8414, 8415, 8416 }, "Alliance" },
	{ "PALADIN", 50, "Sword of Mourning", "The Reliquary of Tyr", { 99187 }, nil, "Horde" },
	{ "PALADIN", 54, "Dire Maul class book", "The Light and How To Swing It", { 7501 } },
	{ "PALADIN", 60, "Charger", "Judgment and Redemption", { 7647, 97185 }, { 7637, 7638, 7639, 7640, 7641, 7642, 7643, 7644, 7645, 7646, 7648, 97174, 97175, 97176, 97177, 97179, 97180, 97182, 97183, 97184, 97186 } },

	{ "HUNTER", 10, "Beast training", "Training the Beast", { 6081, 6086, 6089, 6103, 94050, 94793 }, { 6061, 6062, 6063, 6064, 6082, 6083, 6084, 6085, 6087, 6088, 6101, 6102, 94007, 94013, 94978, 94979, 94792, 94863, 94864 } },
	{ "HUNTER", 50, "Sunken Temple reward", "The Green Drake", { 8232 }, { 8151, 8153, 8231 } },
	{ "HUNTER", 54, "Dire Maul class book", "The Greatest Race of Hunters", { 7503 } },

	{ "ROGUE", 16, "Thieves' Tools", "Tools from your trainer", { 1999, 2282, 2381 }, { 1998, 2281, 2382, 2378, 2379, 2380, 2259, 2260, 2298, 2299, 2300 } },
	{ "ROGUE", 20, "Poisons", "The Touch of Zanzil or Mission: Possible But Not Probable", { 2359, 2478 }, { 2360, 2458, 2460 } },
	{ "ROGUE", 24, "Ravenholdt", "Syndicate Emblems", { 6701 }, { 6681 } },
	{ "ROGUE", 45, "Filcher's Cowl", "The Talisman of Kazdor", { 80411 }, { 80526 } },
	{ "ROGUE", 50, "Sunken Temple reward", "The Azure Key", { 8236 }, { 8234, 8235 } },
	{ "ROGUE", 54, "Dire Maul class book", "Garona: A Study on Stealth and Treachery", { 7498 } },

	{ "PRIEST", 5, "First priest robe", "Garments from your trainer", { 5621, 5624, 5625, 5648, 5650 }, { 5622, 5623, 5626, 5649, 5651 } },
	{ "PRIEST", 50, "Sunken Temple reward", "Blood of Morphaz", { 8257 }, { 8255, 8256 } },
	{ "PRIEST", 54, "Dire Maul class book", "Holy Bologna: What the Light Won't Tell You", { 7504 } },

	{ "SHAMAN", 4, "Earth Totem", "Call of Earth", { 1518, 1521, 94375 }, { 1516, 1517, 1519, 1520, 94373, 94374, 96243 } },
	{ "SHAMAN", 10, "Fire Totem", "Call of Fire", { 1527, 94468, 97257 }, { 1522, 1523, 1524, 1525, 1526, 2983, 2984, 94449, 94465, 94466, 94467, 97243, 97244, 97245, 98517 } },
	{ "SHAMAN", 20, "Water Totem", "Call of Water", { 96, 94505 }, { 63, 100, 220, 1103, 1528, 1529, 1530, 1534, 1535, 1536, 2985, 2986, 94494, 94495, 94497, 94499, 94500, 94501, 94502, 94503 } },
	{ "SHAMAN", 30, "Air Totem", "Call of Air", { 1531, 1532, 94789, 96136 } },
	{ "SHAMAN", 30, "The Tempest's Weapons", "The Tempest's Weapons", { 79442, 96016 }, { 79358, 79360, 79361, 79364, 79365, 79366, 96135, 96264 } },
	{ "SHAMAN", 50, "Sunken Temple reward", "Da Voodoo", { 8413 }, { 8410, 8411, 8412 }, "Horde" },
	{ "SHAMAN", 54, "Dire Maul class book", "Frost Shock and You", { 7505 } },

	{ "MAGE", 10, "First staff or orb", "Quest from your trainer", { 1861, 1880, 1882, 1884, 93797 }, { 1860, 1879, 1881, 93791 } },
	{ "MAGE", 15, "Manaweave or Spellfire Robes", "Manaweave Robe or Spellfire Robes", { 1941, 1962 }, { 1919, 1920, 1921, 1959, 1960, 1961 } },
	{ "MAGE", 26, "Astral Knot or Nether-lace garment", "Astral Knot Garment or Nether-lace Garment", { 1942, 1946 }, { 1938, 1939, 1940, 1943, 1944, 1945 } },
	{ "MAGE", 30, "Mage's wand", "Mage's Wand", { 1952 }, { 1947, 1948, 1949, 1950, 1951 } },
	{ "MAGE", 35, "Celestial Stave or Orb", "Celestial Power", { 1958 }, { 1953, 1954, 1955, 1956, 1957 } },
	{ "MAGE", 50, "Sunken Temple reward", "Destroy Morphaz", { 8253 }, { 8250, 8251, 8252 } },
	{ "MAGE", 54, "Dire Maul class book", "The Arcanist's Cookbook", { 7500 } },
	{ "MAGE", 60, "Arcane Refreshment", "Arcane Refreshment", { 7463 } },
	{ "MAGE", 60, "Polymorph: Pig", "Fragmented Magic", { 9364 }, { 9362 } },

	{ "WARLOCK", 10, "Voidwalker", "The Binding", { 1689, 1471, 1504 }, { 1685, 1688, 1715, 1473, 1478, 1501, 1506 } },
	{ "WARLOCK", 20, "Succubus", "The Binding", { 1739, 1474, 1513 }, { 1716, 1717, 1738, 1472, 1476, 1507, 1508, 1509, 1510, 1511, 1512, 1515 } },
	{ "WARLOCK", 20, "The Orb of Soran'ruk", "The Orb of Soran'ruk", { 1740 } },
	{ "WARLOCK", 30, "Felhunter", "The Binding", { 1795 }, { 1758, 1798, 1801, 1802, 1803, 1804, 1805, 2996, 3001 } },
	{ "WARLOCK", 31, "Enchanted Gold Bloodrobe", "The Completed Robe", { 4786 }, { 1796, 4736, 4737, 4738, 4739, 4781, 4782, 4783, 4784, 4785 } },
	{ "WARLOCK", 35, "Orb of Orahil", "The Completed Orb", { 4964, 4975 }, { 1799, 4961, 4962, 4963, 4965, 4967, 4968, 4969, 4976 } },
	{ "WARLOCK", 40, "Felsteed", "Summon Felsteed", { 4490 }, { 3631, 4487, 4488, 4489 } },
	{ "WARLOCK", 50, "Sunken Temple reward", "Trolls of a Feather", { 8422 }, { 8419, 8420, 8421 } },
	{ "WARLOCK", 50, "Infernal", "Kroshius' Infernal Core", { 7603 }, { 7601, 7602 } },
	{ "WARLOCK", 54, "Dire Maul class book", "Harnessing Shadows", { 7502 } },
	{ "WARLOCK", 60, "Ritual of Doom", "Suppression", { 7583 }, { 7581, 7582 } },
	{ "WARLOCK", 60, "Dreadsteed", "Dreadsteed of Xoroth", { 7631 }, { 7562, 7563, 7564, 7623, 7624, 7625, 7626, 7627, 7628, 7629, 7630 } },

	{ "DRUID", 10, "Bear Form", "Body and Heart", { 6001, 6002, 94638 }, { 5921, 5922, 5929, 5930, 5931, 5932, 94006, 94911, 94912, 94913, 94914 } },
	{ "DRUID", 14, "Cure Poison", "Power over Poison", { 6125, 6130 }, { 6121, 6122, 6124, 6126, 6127, 6129 } },
	{ "DRUID", 16, "Aquatic Form", "Aquatic Form", { 31, 5061 }, { 26, 27, 28, 29, 30, 272 } },
	{ "DRUID", 20, "Cat Form", "The Great Cat Spirit", { 98397, 98362, 98738 }, { 98340, 98341, 98342, 98393, 98394, 98396, 98404, 98405, 98731, 98739 } },
	{ "DRUID", 50, "Sunken Temple reward", "A Better Ingredient", { 9053 }, { 9063, 9051, 9052 } },
	{ "DRUID", 54, "Dire Maul class book", "The Emerald Dream...", { 7506 } },
}
-- By level, in the window and everywhere else.
table.sort(ns.CLASS_QUESTS, function(a, b)
	if a[2] ~= b[2] then
		return a[2] < b[2]
	elseif a[3] ~= b[3] then
		return a[3] < b[3]
	end
	return a[1] < b[1] or a[1] == b[1] and a[5] ~= b[5] and tostring(a[7] or "") < tostring(b[7] or "")
end)

-- Quests that belong to a dungeon, for everyone (all) and for each side. A list in the
-- list holds versions of one quest, of which a character gets one. Without quests that
-- repeat, are for one class or race, or belong to a part of the game that isn't open.
-- Quest numbers were checked with the Questie project's quest database.
-- { name, level }
ns.DUNGEONS = {
	{ "Ragefire Chasm", 13, Horde = { 5722, 5723, 5724, 5725, 5728, 5761 } },
	{ "Hall of Thanes", 13, Alliance = { 96393, 96394, 96403 } },
	{ "Ruins of Lordaeron", 15, Alliance = { 92415, 95189, 95195, 95250 }, Horde = { 92401, 92421, 92422, 95204, 95216, { 97288, 97291 }, { 97289, 97292 } } },
	{ "The Deadmines", 18, Alliance = { 166, 167, 168, 214, 2040, 92753 } },
	{ "Wailing Caverns", 19, all = { 959, 1486, 1487, 1491, 6981 }, Horde = { 914, 962, 1489, 1490 } },
	{ "Shadowfang Keep", 23, Horde = { 1013, 1014, 1098 } },
	{ "Excavation Site: Wetlands", 24, Alliance = { 95646, 95647, 95737, 95772, 95795, 95809, 95810, 98815, 98824 }, Horde = { 95663, 95664, 95682, 95697, 98823 } },
	{ "Blackfathom Deeps", 25, Alliance = { 971, 1198, 1199, 1200, 1275, 78916 }, Horde = { 6561, 6562, 6563, 6564, 6565, 6921, 78917 } },
	{ "The Stockade", 26, Alliance = { 377, 378, 386, 387, 388, 391 } },
	{ "City of Dalaran", 28, Alliance = { 92456, 92457, 92458, 92489 }, Horde = { 96984, 96986, 96987, 96988 } },
	{ "Razorfen Kraul", 30, all = { 1144, 1221 }, Alliance = { 1101, 1142 }, Horde = { 1102, 1109 } },
	{ "Gnomeregan", 31, all = { 2904, 2945 }, Alliance = { 2922, 2923, 2924, 2925, 2926, 2927, 2928, 2929, 2930, 2931, 2947, 2962 }, Horde = { 2841, 2842, 2843, 2949 } },
	{ "Scarlet Monastery", 31, Alliance = { 1050, 1053, 96800 }, Horde = { 1048, 1051, 1113, 1160 } },
	{ "The Drowned City", 35, Alliance = { 95787, 95788, 97130 }, Horde = { 95775, 95776, 96774 } },
	{ "Razorfen Downs", 38, all = { 3523, 3525, 6626, 93604 }, Alliance = { 3636, 96773 }, Horde = { 3341, 6521, 6522, 97196 } },
	{ "Krol'dok Stronghold", 40, Alliance = { 94969, 94980, 94981, 94982, 94983, 94984, 94997, 94998, 96771 }, Horde = { 94968, 94972, 94973, 94974, 94975, 95056 } },
	{ "Uldaman", 44, all = { 709, 2278, 2418 }, Alliance = { 17, 704, 721, 722, 1139, 1360, 2198, 2199, 2200, 2201, 2204, 2240, 2279, 2361, 2398 }, Horde = { 2202, 2280, 2283, 2284, 2318, 2338, 2339, 2340, 2341, 2342 } },
	{ "Zul'Farrak", 45, all = { 2768, 2770, 2846, 2861, 2864, 2865, 3042, 3527 }, Alliance = { 2991, 96770 }, Horde = { 2936, 96775 } },
	{ "Maraudon", 48, all = { 7028, 7044, 7046, 7066, 7067, 93404 }, Alliance = { 7041, 7065, 7070 }, Horde = { 7029, 7064, 7068, 96776 } },
	{ "Alcaz Prison", 48, all = { 96337 }, Alliance = { 95262, 95263, 96377, 96381, 96772 }, Horde = { 95309, 95454, 95483, 96332, 96334, 96369, 96376 } },
	{ "Sunken Temple", 52, all = { 1446, 3373, 3446, 3447, 3528 }, Alliance = { 1475 }, Horde = { 1445, 3380, 4146 } },
	{ "Blackrock Depths", 52, all = { 3801, 3802, 4024, 4083, 4123, 4136, 4201, 4324, 9015, 82062 }, Alliance = { 4126, 4128, 4241, 4242, 4263, 4264, 4282, 4286, 4322, 4341, 4342, 4361, 4362, 4363 }, Horde = { 3907, 3981, 3982, 4001, 4002, 4003, 4004, 4063, 4081, 4082, 4121, 4122, 4132, 4133, 4134, 7201, 97197 } },
	{ "Blackrock Spire", 55, all = { 4729, 4734, 4735, 4742, 4743, 4788, 4862, 4866, 4867, 4907, 5047, 5127, 5160 }, Alliance = { 4701, 4764, 4765, 4766, 5001, 5002, 5081, 5089, 5102, 6502 }, Horde = { 4724, 4768, 4769, 4903, 4974, 4981, 4982, 4983, 6569, 6602, 98325 } },
	{ "Dire Maul", 55, all = { { 1318, 7703 }, 5525, 7441, 7461 }, Alliance = { 7462, 7482, 7488, 7494 }, Horde = { 7481, 7489, 7492, 7877 } },
	{ "Blackmaw Hold", 55, all = { 92066, 97327 }, Alliance = { 92344, 97173 }, Horde = { 92343, 97198 } },
	{ "Stratholme", 58, all = { 5125, 5212, 5213, 5214, 5243, 5251, 5262, 5263, 5282, 5463, 5848 }, Horde = { 6163 } },
	{ "Scholomance", 58, all = { 4771, 5382, 5384, 5466, 5515, 5529, 5531 }, Alliance = { 5343 }, Horde = { 5341 } },
	{ "The Shaper's Terrace", 58, Alliance = { 95790, 95924, 95925 }, Horde = { 95926, 95928, 97049 } },
}

-- Quests that only point to a later one, and that later one. Once a character has it, the
-- game no longer offers the first.
ns.BREADCRUMBS = {
	[95737] = 95647, -- Excavation Site: Wetlands
	[1198] = 1200, [6562] = 6563, -- Blackfathom Deeps
	[2923] = 2922, [2925] = 2924, [2927] = 2926, [2931] = 2930, -- Gnomeregan
	[2398] = 2240, -- Uldaman
	[2861] = 2846, [2864] = 2865, -- Zul'Farrak
	[4128] = 4126, [4133] = 4134, [4324] = 4136, -- Blackrock Depths
	[4766] = 4764, [4769] = 4768, [4907] = 4734, -- Blackrock Spire
	[7492] = 7489, [7494] = 7488, -- Dire Maul
}

-- The groups in their order. The app has the same names.
ns.PROGRESS_GROUPS = {
	{ "boss", "Raid progress" }, { "raid", "Raid attunements" }, { "door", "Dungeon doors" }, { "shortcut", "Wings and shortcuts" },
	{ "summon", "Boss summons" }, { "unlock", "Riding and unlocks" }, { "class", "Class quests" }, { "dungeon", "Dungeon quests" },
	{ "later", "Not open yet" },
}
