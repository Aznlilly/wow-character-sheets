-- What the quests in ProgressData.lua are called, and the steps of each class quest.
-- Friends only send the numbers. The names come from here.
local _, ns = ...

ns.QUESTS = {
	[17] = "Uldaman Reagent Run", [26] = "A Lesson to Learn", [27] = "A Lesson to Learn", [28] = "Trial of the Lake", [29] = "Trial of the Lake",
	[30] = "Trial of the Sea Lion", [31] = "Aquatic Form", [63] = "Call of Water", [96] = "Call of Water", [100] = "Call of Water",
	[166] = "The Defias Brotherhood", [167] = "Oh Brother. . .", [168] = "Collecting Memories", [214] = "Red Silk Bandanas", [220] = "Call of Water",
	[272] = "Trial of the Sea Lion", [377] = "Crime and Punishment", [378] = "The Fury Runs Deep", [386] = "What Comes Around...",
	[387] = "Quell The Uprising", [388] = "The Color of Blood", [391] = "The Stockade Riots", [544] = "Prison Break In", [545] = "Dalaran Patrols",
	[704] = "Agmond's Fate", [709] = "Solution to Doom", [721] = "A Sign of Hope", [722] = "Amulet of Secrets", [838] = "Scholomance",
	[914] = "Leaders of the Fang", [959] = "Trouble at the Docks", [962] = "Serpentbloom", [964] = "Skeletal Fragments",
	[971] = "Knowledge in the Deeps", [1013] = "The Book of Ur", [1014] = "Arugal Must Die", [1048] = "Into The Scarlet Monastery",
	[1050] = "Mythology of the Titans", [1051] = "Vorrel's Revenge", [1053] = "In the Name of the Light", [1098] = "Deathstalkers in Shadowfang",
	[1101] = "The Crone of the Kraul", [1102] = "A Vengeful Fate", [1103] = "Call of Water", [1109] = "Going, Going, Guano!", [1113] = "Hearts of Zeal",
	[1139] = "The Lost Tablets of Will", [1142] = "Mortality Wanes", [1144] = "Willix the Importer", [1160] = "Test of Lore",
	[1198] = "In Search of Thaelrid", [1199] = "Twilight Falls", [1200] = "Blackfathom Villainy", [1221] = "Blueleaf Tubers",
	[1275] = "Researching the Corruption", [1318] = "Unfinished Gordok Business", [1360] = "Reclaimed Treasures", [1445] = "The Temple of Atal'Hakkar",
	[1446] = "Jammal'an the Prophet", [1471] = "The Binding", [1472] = "Devourer of Souls", [1473] = "Creature of the Void", [1474] = "The Binding",
	[1475] = "Into The Temple of Atal'Hakkar", [1476] = "Hearts of the Pure", [1478] = "Halgar's Summons", [1486] = "Deviate Hides",
	[1487] = "Deviate Eradication", [1489] = "Hamuul Runetotem", [1490] = "Nara Wildmane", [1491] = "Smart Drinks", [1498] = "Path of Defense",
	[1501] = "Creature of the Void", [1502] = "Thun'grim Firegaze", [1503] = "Forged Steel", [1504] = "The Binding", [1505] = "Veteran Uzzek",
	[1506] = "Gan'rul's Summons", [1507] = "Devourer of Souls", [1508] = "Blind Cazul", [1509] = "News of Dogran", [1510] = "News of Dogran",
	[1511] = "Ken'zigla's Draught", [1512] = "Love's Gift", [1513] = "The Binding", [1515] = "Dogran's Captivity", [1516] = "Call of Earth",
	[1517] = "Call of Earth", [1518] = "Call of Earth", [1519] = "Call of Earth", [1520] = "Call of Earth", [1521] = "Call of Earth",
	[1522] = "Call of Fire", [1523] = "Call of Fire", [1524] = "Call of Fire", [1525] = "Call of Fire", [1526] = "Call of Fire",
	[1527] = "Call of Fire", [1528] = "Call of Water", [1529] = "Call of Water", [1530] = "Call of Water", [1531] = "Call of Air",
	[1532] = "Call of Air", [1534] = "Call of Water", [1535] = "Call of Water", [1536] = "Call of Water", [1638] = "A Warrior's Training",
	[1639] = "Bartleby the Drunk", [1640] = "Beat Bartleby", [1641] = "The Tome of Divinity", [1642] = "The Tome of Divinity",
	[1643] = "The Tome of Divinity", [1644] = "The Tome of Divinity", [1645] = "The Tome of Divinity", [1646] = "The Tome of Divinity",
	[1647] = "The Tome of Divinity", [1648] = "The Tome of Divinity", [1649] = "The Tome of Valor", [1650] = "The Tome of Valor",
	[1651] = "The Tome of Valor", [1652] = "The Tome of Valor", [1653] = "The Test of Righteousness", [1654] = "The Test of Righteousness",
	[1661] = "The Tome of Nobility", [1665] = "Bartleby's Mug", [1666] = "Marshal Haggard", [1667] = "Dead-tooth Jack", [1678] = "Vejrek",
	[1679] = "Muren Stormpike", [1680] = "Tormus Deepforge", [1681] = "Ironband's Compound", [1682] = "Grey Iron Weapons", [1683] = "Vorlus Vilehoof",
	[1684] = "Elanaria", [1685] = "Gakin's Summons", [1686] = "The Shade of Elura", [1688] = "Surena Caledon", [1689] = "The Binding",
	[1692] = "Smith Mathiel", [1693] = "Weapons of Elunite", [1700] = "Grimand Elmore", [1701] = "Fire Hardened Mail", [1705] = "Burning Blood",
	[1706] = "Grimand's Armor", [1712] = "Cyclonian", [1713] = "The Summoning", [1714] = "Essence of the Exile", [1715] = "The Slaughtered Lamb",
	[1716] = "Devourer of Souls", [1717] = "Gakin's Summons", [1718] = "The Islander", [1719] = "The Affray", [1738] = "Heartswood",
	[1739] = "The Binding", [1740] = "The Orb of Soran'ruk", [1758] = "Tome of the Cabal", [1778] = "The Tome of Divinity",
	[1779] = "The Tome of Divinity", [1780] = "The Tome of Divinity", [1781] = "The Tome of Divinity", [1782] = "Furen's Armor",
	[1783] = "The Tome of Divinity", [1784] = "The Tome of Divinity", [1785] = "The Tome of Divinity", [1786] = "The Tome of Divinity",
	[1787] = "The Tome of Divinity", [1788] = "The Tome of Divinity", [1791] = "The Windwatcher", [1792] = "Whirlwind Weapon", [1795] = "The Binding",
	[1796] = "Components for the Enchanted Gold Bloodrobe", [1798] = "Seeking Strahad", [1799] = "Fragments of the Orb of Orahil",
	[1801] = "Tome of the Cabal", [1802] = "Tome of the Cabal", [1803] = "Tome of the Cabal", [1804] = "Tome of the Cabal",
	[1805] = "Tome of the Cabal", [1806] = "The Test of Righteousness", [1818] = "Speak with Dillinger", [1819] = "Ulag the Cleaver",
	[1820] = "Speak with Coleman", [1821] = "Agamand Heirlooms", [1822] = "Heirloom Weapon", [1823] = "Speak with Ruga",
	[1824] = "Trial at the Field of Giants", [1825] = "Speak with Thun'grim", [1838] = "Brutal Armor", [1848] = "Brutal Hauberk",
	[1860] = "Speak with Jennea", [1861] = "Mirror Lake", [1879] = "Speak with Bink", [1880] = "Mage-tastic Gizmonitor",
	[1881] = "Speak with Anastasia", [1882] = "The Balnir Farmstead", [1884] = "Ju-Ju Heaps", [1919] = "Report to Jennea",
	[1920] = "Investigate the Blue Recluse", [1921] = "Gathering Materials", [1938] = "Ur's Treatise on Shadow Magic",
	[1939] = "High Sorcerer Andromath", [1940] = "Pristine Spider Silk", [1941] = "Manaweave Robe", [1942] = "Astral Knot Garment",
	[1943] = "Speak with Deino", [1944] = "Waters of Xavian", [1945] = "Laughing Sisters", [1946] = "Nether-lace Garment",
	[1947] = "Journey to the Marsh", [1948] = "Items of Power", [1949] = "Hidden Secrets", [1950] = "Get the Scoop", [1951] = "Rituals of Power",
	[1952] = "Mage's Wand", [1953] = "Return to the Marsh", [1954] = "The Infernal Orb", [1955] = "The Exorcism", [1956] = "Power in Uldaman",
	[1957] = "Mana Surges", [1958] = "Celestial Power", [1959] = "Report to Anastasia", [1960] = "Investigate the Alchemist Shop",
	[1961] = "Gathering Materials", [1962] = "Spellfire Robes", [1998] = "Fenwick Thatros", [1999] = "Tools of the Trade",
	[2040] = "Underground Assault", [2198] = "The Shattered Necklace", [2199] = "Lore for a Price", [2200] = "Back to Uldaman",
	[2201] = "Find the Gems", [2202] = "Uldaman Reagent Run", [2204] = "Restoring the Necklace", [2240] = "The Hidden Chamber",
	[2259] = "Erion Shadewhisper", [2260] = "Erion's Behest", [2278] = "The Platinum Discs", [2279] = "The Platinum Discs",
	[2280] = "The Platinum Discs", [2281] = "Redridge Rendezvous", [2282] = "Alther's Mill", [2283] = "Necklace Recovery",
	[2284] = "Necklace Recovery, Take 2", [2298] = "Kingly Shakedown", [2299] = "To Hulfdan!", [2300] = "SI:7", [2318] = "Translating the Journal",
	[2338] = "Translating the Journal", [2339] = "Find the Gems and Power Source", [2340] = "Deliver the Gems", [2341] = "Necklace Recovery, Take 3",
	[2342] = "Reclaimed Treasures", [2359] = "Klaven's Tower", [2360] = "Mathias and the Defias", [2361] = "Restoring the Necklace",
	[2378] = "Find the Shattered Hand", [2379] = "Zando'zan", [2380] = "To Orgrimmar!", [2381] = "Plundering the Plunderers",
	[2382] = "Wrenix of Ratchet", [2398] = "The Lost Dwarves", [2418] = "Power Stones", [2458] = "Deep Cover", [2460] = "The Shattered Salute",
	[2478] = "Mission: Possible But Not Probable", [2768] = "Divino-matic Rod", [2770] = "Gahz'rilla", [2841] = "Rig Wars",
	[2842] = "Chief Engineer Scooty", [2843] = "Gnomer-gooooone!", [2846] = "Tiara of the Deep", [2861] = "Tabetha's Task", [2864] = "Tran'rek",
	[2865] = "Scarab Shells", [2904] = "A Fine Mess", [2922] = "Save Techbot's Brain!", [2923] = "Tinkmaster Overspark",
	[2924] = "Essential Artificials", [2925] = "Klockmort's Essentials", [2926] = "Gnogaine", [2927] = "The Day After",
	[2928] = "Gyrodrillmatic Excavationators", [2929] = "The Grand Betrayal", [2930] = "Data Rescue", [2931] = "Castpipe's Task",
	[2936] = "The Spider God", [2945] = "Grime-Encrusted Ring", [2947] = "Return of the Ring", [2949] = "Return of the Ring",
	[2962] = "The Only Cure is More Green Glow", [2983] = "Call of Fire", [2984] = "Call of Fire", [2985] = "Call of Water", [2986] = "Call of Water",
	[2991] = "Nekrum's Medallion", [2996] = "Seeking Strahad", [3001] = "Seeking Strahad", [3042] = "Troll Temper", [3201] = "At Last!",
	[3341] = "Bring the End", [3373] = "The Essence of Eranikus", [3380] = "The Sunken Temple", [3446] = "Into the Depths",
	[3447] = "Secret of the Circle", [3520] = "Screecher Spirits", [3523] = "Scourge of the Downs", [3525] = "Extinguishing the Idol",
	[3527] = "The Prophecy of Mosh'aru", [3528] = "The God Hakkar", [3631] = "Summon Felsteed", [3636] = "Bring the Light", [3801] = "Dark Iron Legacy",
	[3802] = "Dark Iron Legacy", [3907] = "Disharmony of Fire", [3981] = "Commander Gor'shak", [3982] = "What Is Going On?",
	[4001] = "What Is Going On?", [4002] = "The Eastern Kingdom", [4003] = "The Royal Rescue", [4004] = "The Princess Saved?",
	[4024] = "A Taste of Flame", [4063] = "The Rise of the Machines", [4081] = "KILL ON SIGHT: Dark Iron Dwarves",
	[4082] = "KILL ON SIGHT: High Ranking Dark Iron Officials", [4083] = "The Spectral Chalice", [4121] = "Precarious Predicament",
	[4122] = "Grark Lorkrub", [4123] = "The Heart of the Mountain", [4126] = "Hurley Blackbreath", [4128] = "Ragnar Thunderbrew",
	[4132] = "Operation: Death to Angerforge", [4133] = "Vivian Lagrave", [4134] = "Lost Thunderbrew Recipe", [4136] = "Ribbly Screwspigot",
	[4146] = "Zapper Fuel", [4182] = "Dragonkin Menace", [4183] = "The True Masters", [4184] = "The True Masters", [4185] = "The True Masters",
	[4186] = "The True Masters", [4201] = "The Love Potion", [4223] = "The True Masters", [4224] = "The True Masters", [4241] = "Marshal Windsor",
	[4242] = "Abandoned Hope", [4263] = "Incendius!", [4264] = "A Crumpled Up Note", [4282] = "A Shred of Hope", [4286] = "The Good Stuff",
	[4322] = "Jail Break!", [4324] = "Yuka Screwspigot", [4341] = "Kharan Mighthammer", [4342] = "Kharan's Tale", [4361] = "The Bearer of Bad News",
	[4362] = "The Fate of the Kingdom", [4363] = "The Princess's Surprise", [4485] = "The Tome of Nobility", [4486] = "The Tome of Nobility",
	[4487] = "Summon Felsteed", [4488] = "Summon Felsteed", [4489] = "Summon Felsteed", [4490] = "Summon Felsteed", [4701] = "Put Her Down",
	[4724] = "The Pack Mistress", [4729] = "Kibler's Exotic Pets", [4734] = "Egg Freezing", [4735] = "Egg Collection",
	[4736] = "In Search of Menara Voidrender", [4737] = "In Search of Menara Voidrender", [4738] = "In Search of Menara Voidrender",
	[4739] = "In Search of Menara Voidrender", [4742] = "Seal of Ascension", [4743] = "Seal of Ascension", [4764] = "Doomrigger's Clasp",
	[4765] = "Delivery to Ridgewell", [4766] = "Mayara Brightwing", [4768] = "The Darkstone Tablet", [4769] = "Vivian Lagrave and the Darkstone Tablet",
	[4771] = "Dawn's Gambit", [4781] = "Components for the Enchanted Gold Bloodrobe", [4782] = "Components for the Enchanted Gold Bloodrobe",
	[4783] = "Components for the Enchanted Gold Bloodrobe", [4784] = "Components for the Enchanted Gold Bloodrobe", [4785] = "Fine Gold Thread",
	[4786] = "The Completed Robe", [4788] = "The Final Tablets", [4862] = "En-Ay-Es-Tee-Why", [4866] = "Mother's Milk", [4867] = "Urok Doomhowl",
	[4903] = "Warlord's Command", [4907] = "Tinkee Steamboil", [4941] = "Eitrigg's Wisdom", [4961] = "Cleansing of the Orb of Orahil",
	[4962] = "Shard of a Felhound", [4963] = "Shard of an Infernal", [4964] = "The Completed Orb of Dar'Orahil",
	[4965] = "Knowledge of the Orb of Orahil", [4967] = "Knowledge of the Orb of Orahil", [4968] = "Knowledge of the Orb of Orahil",
	[4969] = "Knowledge of the Orb of Orahil", [4974] = "For The Horde!", [4975] = "The Completed Orb of Noh'Orahil",
	[4976] = "Returning the Cleansed Orb", [4981] = "Operative Bijou", [4982] = "Bijou's Belongings", [4983] = "Bijou's Reconnaissance Report",
	[5001] = "Bijou's Belongings", [5002] = "Message to Maxwell", [5047] = "Finkle Einhorn, At Your Service!", [5061] = "Aquatic Form",
	[5081] = "Maxwell's Mission", [5089] = "General Drakkisath's Command", [5092] = "Clear the Way", [5096] = "Scarlet Diversions",
	[5097] = "All Along the Watchtowers", [5098] = "All Along the Watchtowers", [5102] = "General Drakkisath's Demise", [5125] = "Aurius' Reckoning",
	[5127] = "The Demon Forge", [5160] = "The Matron Protectorate", [5212] = "The Flesh Does Not Lie", [5213] = "The Active Agent",
	[5214] = "The Great Fras Siabi", [5243] = "Houses of the Holy", [5251] = "The Archivist", [5262] = "The Truth Comes Crashing Down",
	[5263] = "Above and Beyond", [5282] = "The Restless Souls", [5341] = "Barov Family Fortune", [5343] = "Barov Family Fortune",
	[5382] = "Doctor Theolen Krastinov, the Butcher", [5384] = "Kirtonos the Herald", [5463] = "Menethil's Gift", [5466] = "The Lich, Ras Frostwhisper",
	[5505] = "The Key to Scholomance", [5511] = "The Key to Scholomance", [5514] = "Mold Rhymes With...", [5515] = "Krastinov's Bag of Horrors",
	[5525] = "Free Knot!", [5529] = "Plagued Hatchlings", [5531] = "Betina Bigglezink", [5533] = "Scholomance", [5537] = "Skeletal Fragments",
	[5538] = "Mold Rhymes With...", [5621] = "Garments of the Moon", [5622] = "In Favor of Elune", [5623] = "In Favor of the Light",
	[5624] = "Garments of the Light", [5625] = "Garments of the Light", [5626] = "In Favor of the Light", [5648] = "Garments of Spirituality",
	[5649] = "In Favor of Spirituality", [5650] = "Garments of Darkness", [5651] = "In Favor of Darkness", [5722] = "Searching for the Lost Satchel",
	[5723] = "Testing an Enemy's Strength", [5724] = "Returning the Lost Satchel", [5725] = "The Power to Destroy...", [5728] = "Hidden Enemies",
	[5761] = "Slaying the Beast", [5801] = "Fire Plume Forged", [5802] = "Fire Plume Forged", [5803] = "Araj's Scarab", [5804] = "Araj's Scarab",
	[5848] = "Of Love and Family", [5921] = "Moonglade", [5922] = "Moonglade", [5929] = "Great Bear Spirit", [5930] = "Great Bear Spirit",
	[5931] = "Back to Darnassus", [5932] = "Back to Thunder Bluff", [6001] = "Body and Heart", [6002] = "Body and Heart", [6061] = "Taming the Beast",
	[6062] = "Taming the Beast", [6063] = "Taming the Beast", [6064] = "Taming the Beast", [6081] = "Training the Beast", [6082] = "Taming the Beast",
	[6083] = "Taming the Beast", [6084] = "Taming the Beast", [6085] = "Taming the Beast", [6086] = "Training the Beast", [6087] = "Taming the Beast",
	[6088] = "Taming the Beast", [6089] = "Training the Beast", [6101] = "Taming the Beast", [6102] = "Taming the Beast", [6103] = "Training the Beast",
	[6121] = "Lessons Anew", [6122] = "The Principal Source", [6124] = "Curing the Sick", [6125] = "Power over Poison", [6126] = "Lessons Anew",
	[6127] = "The Principal Source", [6129] = "Curing the Sick", [6130] = "Power over Poison", [6163] = "Ramstein", [6402] = "Stormwind Rendezvous",
	[6403] = "The Great Masquerade", [6501] = "The Dragon's Eye", [6502] = "Drakefire Amulet", [6521] = "An Unholy Alliance",
	[6522] = "An Unholy Alliance", [6561] = "Blackfathom Villainy", [6562] = "Trouble in the Deeps", [6563] = "The Essence of Aku'Mai",
	[6564] = "Allegiance to the Old Gods", [6565] = "Allegiance to the Old Gods", [6566] = "What the Wind Carries",
	[6567] = "The Champion of the Horde", [6568] = "The Testament of Rexxar", [6569] = "Oculus Illusions", [6570] = "Emberstrife",
	[6582] = "The Test of Skulls, Scryer", [6583] = "The Test of Skulls, Somnus", [6584] = "The Test of Skulls, Chronalis",
	[6585] = "The Test of Skulls, Axtroz", [6601] = "Ascension...", [6602] = "Blood of the Black Dragon Champion", [6626] = "A Host of Evil",
	[6681] = "The Manor, Ravenholdt", [6701] = "Syndicate Emblems", [6921] = "Amongst the Ruins", [6981] = "The Glowing Shard",
	[7028] = "Twisted Evils", [7029] = "Vyletongue Corruption", [7041] = "Vyletongue Corruption", [7044] = "Legends of Maraudon",
	[7046] = "The Scepter of Celebras", [7064] = "Corruption of Earth and Seed", [7065] = "Corruption of Earth and Seed", [7066] = "Seed of Life",
	[7067] = "The Pariah's Instructions", [7068] = "Shadowshard Fragments", [7070] = "Shadowshard Fragments", [7201] = "The Last Element",
	[7441] = "Pusillin and the Elder Azj'Tordin", [7461] = "The Madness Within", [7462] = "The Treasure of the Shen'dralar",
	[7463] = "Arcane Refreshment", [7481] = "Elven Legends", [7482] = "Elven Legends", [7488] = "Lethtendris's Web", [7489] = "Lethtendris's Web",
	[7492] = "Camp Mojache", [7494] = "Feathermoon Stronghold", [7498] = "Garona: A Study on Stealth and Treachery", [7499] = "Codex of Defense",
	[7500] = "The Arcanist's Cookbook", [7501] = "The Light and How To Swing It", [7502] = "Harnessing Shadows",
	[7503] = "The Greatest Race of Hunters", [7504] = "Holy Bologna: What the Light Won't Tell You", [7505] = "Frost Shock and You",
	[7506] = "The Emerald Dream...", [7562] = "Mor'zul Bloodbringer", [7563] = "Rage of Blood", [7564] = "Wildeyes", [7581] = "The Prison's Bindings",
	[7582] = "The Prison's Casing", [7583] = "Suppression", [7601] = "What Niby Commands", [7602] = "Flawless Fel Essence",
	[7603] = "Kroshius' Infernal Core", [7623] = "Lord Banehollow", [7624] = "Ulathek the Traitor", [7625] = "Xorothian Stardust",
	[7626] = "Bell of Dethmoora", [7627] = "Wheel of the Black March", [7628] = "Doomsday Candle", [7629] = "Imp Delivery", [7630] = "Arcanite",
	[7631] = "Dreadsteed of Xoroth", [7637] = "Emphasis on Sacrifice", [7638] = "Lord Grayson Shadowbreaker", [7639] = "To Show Due Judgment",
	[7640] = "Exorcising Terrordale", [7641] = "The Work of Grimand Elmore", [7642] = "Collection of Goods", [7643] = "Ancient Equine Spirit",
	[7644] = "Blessed Arcanite Barding", [7645] = "Manna-Enriched Horse Feed", [7646] = "The Divination Scryer", [7647] = "Judgment and Redemption",
	[7648] = "Grimand's Finest Work", [7703] = "Unfinished Gordok Business", [7761] = "Blackhand's Command", [7848] = "Attunement to the Core",
	[7877] = "The Treasure of the Shen'dralar", [8151] = "The Hunter's Charm", [8153] = "Courser Antlers", [8231] = "Wavethrashing",
	[8232] = "The Green Drake", [8234] = "Sealed Azure Bag", [8235] = "Encoded Fragments", [8236] = "The Azure Key", [8250] = "Magecraft",
	[8251] = "Magic Dust", [8252] = "The Siren's Coral", [8253] = "Destroy Morphaz", [8255] = "Of Coursers We Know", [8256] = "The Ichor of Undeath",
	[8257] = "Blood of Morphaz", [8410] = "Elemental Mastery", [8411] = "Mastering the Elements", [8412] = "Spirit Totem", [8413] = "Da Voodoo",
	[8414] = "Dispelling Evil", [8415] = "Chillwind Point", [8416] = "Inert Scourgestones", [8417] = "A Troubled Spirit",
	[8418] = "Forging the Mightstone", [8419] = "An Imp's Request", [8420] = "Hot and Itchy", [8421] = "The Wrong Stuff",
	[8422] = "Trolls of a Feather", [8423] = "Warrior Kinship", [8424] = "War on the Shadowsworn", [8425] = "Voodoo Feathers", [9015] = "The Challenge",
	[9051] = "Toxic Test", [9052] = "Bloodpetal Poison", [9053] = "A Better Ingredient", [9063] = "Torwa Pathfinder",
	[9121] = "The Dread Citadel - Naxxramas", [9122] = "The Dread Citadel - Naxxramas", [9123] = "The Dread Citadel - Naxxramas",
	[9362] = "Warlord Krellian", [9364] = "Fragmented Magic", [78916] = "The Heart of the Void", [78917] = "The Heart of the Void",
	[79007] = "... and that note you found", [79008] = "... and that note you found", [79192] = "Stepping Stones", [79358] = "Storm, Earth, and Fire",
	[79360] = "Elemental Aid", [79361] = "Storm, Earth, and Fire", [79364] = "Eyes on the Sky", [79365] = "With Wind Beneath Your Wings",
	[79366] = "Heed My Call", [79442] = "The Tempest's Weapons", [79974] = "Wet Job", [79975] = "Eagle's Fist", [79976] = "This Must Be The Place",
	[79980] = "Scramble", [80411] = "The Talisman of Kazdor", [80526] = "Fool Me Twice", [82062] = "Ever After", [92066] = "The Twin Bears",
	[92343] = "Get to the Roots of It", [92344] = "Get to the Roots of It", [92401] = "A Frightened Request", [92415] = "Remember That I Love You",
	[92421] = "Light's Justice", [92422] = "The Wrath of Rath'mael", [92432] = "An Alarming Request", [92434] = "Blood in the Streets",
	[92456] = "A Green Sample", [92457] = "Starving Arcane", [92458] = "Heart of Disruption", [92489] = "Power Overwhelming",
	[92753] = "Destruction in Deadmines", [93404] = "Rot and Regret", [93604] = "Agamaggan's Blood", [93680] = "Key to the City",
	[93791] = "Speak with Belann", [93797] = "Boughs in the Wind", [94003] = "The Skybreaker Bulwark", [94006] = "The Great Ursera Spirit",
	[94007] = "Taming the Beast", [94013] = "Taming the Beast", [94050] = "Training the Beast", [94373] = "Call of Earth", [94374] = "Call of Earth",
	[94375] = "Call of Earth", [94427] = "A Lesson in Divinity", [94434] = "A Lesson in Divinity", [94435] = "A Lesson in Divinity",
	[94436] = "A Lesson in Divinity", [94438] = "A Lesson in Divinity", [94440] = "A Lesson in Divinity", [94441] = "A Lesson in Divinity",
	[94449] = "Call of Fire", [94465] = "Call of Fire", [94466] = "Call of Fire", [94467] = "Call of Fire", [94468] = "Call of Fire",
	[94494] = "Call of Water", [94495] = "Call of Water", [94497] = "Call of Water", [94499] = "Call of Water", [94500] = "Call of Water",
	[94501] = "Call of Water", [94502] = "Call of Water", [94503] = "Call of Water", [94505] = "Call of Water", [94638] = "Strength and Mercy",
	[94789] = "Call of Air", [94792] = "Taming the Beast", [94793] = "Training the Beast", [94863] = "Taming the Beast", [94864] = "Taming the Beast",
	[94911] = "Child of Nature", [94912] = "Child of Nature", [94913] = "Moonglade", [94914] = "Moonglade", [94968] = "Eye of Mugg",
	[94969] = "Krol'dok No More!", [94971] = "A Paladin's Steed", [94972] = "Tome of Twilight", [94973] = "Krol'dok Moulding",
	[94974] = "Key Ingredients", [94975] = "A Token of Vengeance", [94978] = "Taming the Beast", [94979] = "Taming the Beast",
	[94980] = "Krol'dok Moulding", [94981] = "Key Ingredients", [94982] = "Eye of Mugg", [94983] = "Twilight Mementos", [94984] = "Tome of Twilight",
	[94997] = "Lingering Essence", [94998] = "Curios of Curiosity", [95034] = "The Debt", [95036] = "A Moon-Kissed Blade",
	[95056] = "Krol'dok No More!", [95111] = "An Underrated Talent", [95125] = "Ott's Masterwork", [95126] = "The Moonsilver Blade",
	[95140] = "Old Fire-Eye", [95189] = "Crest of Lordaeron", [95195] = "Bloodied Insignia", [95204] = "Crest of Lordaeron", [95216] = "The New Plague",
	[95250] = "Abominable Creatures", [95262] = "The Secret Prison", [95263] = "Somber News", [95309] = "No Orc Left Behind",
	[95454] = "The Honor of the Kor'kron", [95483] = "Thrall Needs to Know", [95646] = "Horrors in the Highland",
	[95647] = "Lost in the Thicket Things", [95663] = "Dragonmaw Rumors", [95664] = "Elder Knowledge", [95682] = "Open the Maw",
	[95697] = "Changing Tastes", [95737] = "Seeking Caitlin", [95772] = "Songblade Search", [95775] = "The Drowned City",
	[95776] = "The Only Good Brinescale...", [95787] = "Take Two With Water", [95788] = "Magics of the Drowned City", [95790] = "Digestible Research",
	[95795] = "Fallen in the Fen", [95809] = "Heartwoven", [95810] = "Lost Relic Carry", [95924] = "Panic at the Digsite",
	[95925] = "Mapping the Way Forward", [95926] = "The Dark Crystal", [95928] = "Crystalline Elements", [96016] = "The Tempest's Weapons",
	[96135] = "Heed My Call", [96136] = "Call of Air", [96243] = "Call of Earth", [96264] = "Elemental Aid", [96265] = "Secret of the Barrow Deeps",
	[96266] = "Secret of the Barrow Deeps", [96332] = "A Little Payback", [96334] = "Blood Red Bandanas", [96337] = "More Valuable Than Gold",
	[96369] = "Bad News for Folkar", [96376] = "State Secrets", [96377] = "State Secrets", [96381] = "A Bit of Wet Work",
	[96393] = "Old Ironforge Incursion", [96394] = "The Restless Dead", [96403] = "Important Heirlooms", [96770] = "The Witch Doctor's Head",
	[96771] = "Vengeance of the Highborne", [96772] = "The Dragon's Journal", [96773] = "The Coldbringer's Eye", [96774] = "Ancient Gurubashi Idol",
	[96775] = "Zum'rah's Head", [96776] = "An'she's Radiance", [96800] = "Past Due", [96984] = "Heart of Disruption", [96986] = "The Grave Knight",
	[96987] = "Opportunistic Education", [96988] = "Source of Power", [97022] = "Report to Danitha", [97049] = "Essence of Seeping Slimes",
	[97130] = "Ancient Gurubashi Secrets", [97173] = "Blackmaw Magic", [97174] = "A Worthy Endeavor", [97175] = "Due Sacrifice",
	[97176] = "Exorcising Terrordale", [97177] = "Acts of Mercy", [97179] = "Collection of Goods", [97180] = "Ott's Finest Work",
	[97182] = "An Offering of Vengeance", [97183] = "Blessed Arcanite Barding", [97184] = "The Divination Scryer", [97185] = "Justice and Retribution",
	[97186] = "Manna-Enriched Horse Feed", [97196] = "The Coldbringer's Eye", [97197] = "Fragment of the Firelands", [97198] = "Blackmaw Magic",
	[97243] = "Call of Fire", [97244] = "Call of Fire", [97245] = "Call of Fire", [97257] = "Call of Fire", [97288] = "Unending Torment",
	[97289] = "Unending Torment", [97291] = "Unending Torment", [97292] = "Unending Torment", [97327] = "Blackmaw Pouches",
	[98325] = "Blood and Thunder", [98340] = "The Great Cat Spirit", [98341] = "The Great Windborne Cat Spirit", [98342] = "The Great Cat Spirit",
	[98362] = "To Thunder Bluff", [98393] = "The Great Cat Spirit", [98394] = "The Great Cat Spirit", [98396] = "The Great Cat Spirit",
	[98397] = "To Darnassus", [98404] = "The Great Windborne Cat Spirit", [98405] = "The Great Cat Spirit", [98517] = "Call of Fire",
	[98731] = "Blessings of the Great Cat Spirit", [98738] = "Blessings of the Great Windborne Cat Spirit",
	[98739] = "Blessings of the Great Cat Spirit", [98815] = "Highland Hides", [98823] = "Earthen Echo", [98824] = "Prehistoric Prism",
	[99187] = "The Reliquary of Tyr",
}

-- By class and what the quest gives, one line for each way to do it, in order. A way can
-- be for some only: a faction, or races as the game calls them. Skyborne are on both sides.
ns.CLASS_STEPS = {
	["WARRIOR/Defensive Stance"] = {
		{ "Alliance", 1638, 1639, 1640, 1665 },
		{ "Alliance", 1684, 1683 },
		{ "Horde", 1505, 1498 },
		{ "Horde", 1818, 1819 },
		{ "SkyborneA SkyborneH", 94003 },
	},
	["WARRIOR/First warrior weapon"] = {
		{ "Alliance", 1666, 1667 },
		{ "Alliance", 1680, 1681, 1682 },
		{ "Alliance", 1686, 1692, 1693 },
		{ "Horde", 1502, 1503 },
		{ "Horde", 1820, 1821, 1822 },
	},
	["WARRIOR/Fire Hardened or Brutal armor"] = {
		{ "Alliance", 1701, 1782 },
		{ "Horde", 1823, 1824, 1825, 1838, 1848 },
	},
	["WARRIOR/Berserker Stance"] = {
		{ false, 1718, 1719 },
	},
	["WARRIOR/Whirlwind weapon"] = {
		{ false, 1712, 1713, 1792 },
	},
	["WARRIOR/Sunken Temple reward"] = {
		{ false, 8423, 8424, 8425 },
	},
	["WARRIOR/Dire Maul class book"] = {
		{ false, 7499 },
	},
	["PALADIN/Redemption"] = {
		{ "Dwarf", 1645, 1646, 1647, 1648, 1778, 1779, 1783, 1784, 1785 },
		{ "Human", 1641, 1642, 1643, 1644, 1780, 1781, 1786, 1787, 1788 },
		{ "Scourge", 94427, 94434, 94435, 94436, 94438, 94440, 94441 },
	},
	["PALADIN/Verigan's Fist"] = {
		{ "Human Dwarf", 1649, 1650, 1651, 1652, 1653, 1654, 1806 },
	},
	["PALADIN/Wolfsbane"] = {
		{ "Scourge", 95034, 95036, 95111, 95125, 95126, 95140 },
	},
	["PALADIN/Warhorse"] = {
		{ "Human Dwarf", 1661 },
		{ "Scourge", 94971 },
	},
	["PALADIN/Sunken Temple reward"] = {
		{ "Human Dwarf", 8414, 8416, 8418 },
	},
	["PALADIN/Sword of Mourning"] = {
		{ "Horde", 99187 },
	},
	["PALADIN/Dire Maul class book"] = {
		{ false, 7501 },
	},
	["PALADIN/Charger"] = {
		{ "Human Dwarf", 7638, 7637, 7639, 7640, 7641, 7642, 7648, 7643, 7644, 7646, 7647 },
		{ "Horde", 97185 },
	},
	["HUNTER/Beast training"] = {
		{ "Orc Troll", 6062, 6083, 6082, 6081 },
		{ "Scourge", 6081 },
		{ "Dwarf", 6064, 6084, 6085, 6086 },
		{ "Tauren", 6061, 6087, 6088, 6089 },
		{ "NightElf", 6063, 6101, 6102, 6103 },
		{ "SkyborneA SkyborneH", 94978, 94979, 94013, 94050 },
		{ "Dwarf NightElf", 94792, 94863, 94864, 94793 },
	},
	["HUNTER/Sunken Temple reward"] = {
		{ false, 8153, 8231, 8232 },
	},
	["HUNTER/Dire Maul class book"] = {
		{ false, 7503 },
	},
	["ROGUE/Thieves' Tools"] = {
		{ "Scourge", 1998, 1999 },
		{ "Alliance", 2281, 2282 },
		{ "Horde", 2378, 2379, 2382, 2381 },
	},
	["ROGUE/Poisons"] = {
		{ "Alliance", 2360, 2359 },
		{ "Horde", 2460, 2458, 2478 },
	},
	["ROGUE/Ravenholdt"] = {
		{ false, 6681, 6701 },
	},
	["ROGUE/Filcher's Cowl"] = {
		{ false, 80526, 80411 },
	},
	["ROGUE/Sunken Temple reward"] = {
		{ false, 8234, 8235, 8236 },
	},
	["ROGUE/Dire Maul class book"] = {
		{ false, 7498 },
	},
	["PRIEST/First priest robe"] = {
		{ "NightElf", 5622, 5621 },
		{ "Human", 5623, 5624 },
		{ "Dwarf Gnome", 5626, 5625 },
		{ "Troll", 5649, 5648 },
		{ "Scourge", 5651, 5650 },
	},
	["PRIEST/Sunken Temple reward"] = {
		{ false, 8255, 8256, 8257 },
	},
	["PRIEST/Dire Maul class book"] = {
		{ false, 7504 },
	},
	["SHAMAN/Earth Totem"] = {
		{ "Horde", 1516, 1517, 1518 },
		{ "Horde", 1516, 1517, 1521 },
		{ "Human NightElf Gnome SkyborneA", 94374, 94375 },
		{ "Dwarf", 94373, 94374, 94375 },
	},
	["SHAMAN/Fire Totem"] = {
		{ "Horde", 1522, 1524, 1525, 1526, 1527 },
		{ "Dwarf", 94465, 94466, 94467, 94468 },
		{ "Orc Scourge Tauren Troll", 97245, 97257 },
		{ "SkyborneH", 97243, 97244, 97245, 97257 },
	},
	["SHAMAN/Water Totem"] = {
		{ "Horde", 1528, 1530, 1535, 1536, 1534, 220, 63, 100, 96 },
		{ "Dwarf", 94494, 94495, 94497, 94499, 94500, 94501, 94502, 94503, 94505 },
	},
	["SHAMAN/Air Totem"] = {
		{ "Horde", 1531 },
		{ "Horde", 1532 },
		{ "Alliance", 94789 },
		{ "SkyborneH", 96136 },
	},
	["SHAMAN/The Tempest's Weapons"] = {
		{ "Orc Tauren Troll", 79360, 79364, 79361, 79366, 79442 },
		{ "Scourge SkyborneH", 79366, 79442 },
		{ "Human NightElf Gnome SkyborneA", 96016 },
		{ "Dwarf", 96264, 79358, 96135, 96016 },
	},
	["SHAMAN/Sunken Temple reward"] = {
		{ "Horde", 8410, 8412, 8413 },
	},
	["SHAMAN/Dire Maul class book"] = {
		{ false, 7505 },
	},
	["MAGE/First staff or orb"] = {
		{ "Human Gnome", 1860, 1861 },
		{ "SkyborneA", 1861 },
		{ "Human Gnome", 1879, 1880 },
		{ "Scourge Troll", 1881, 1882 },
		{ "Orc Scourge Troll", 1884 },
		{ "Alliance", 93791, 93797 },
	},
	["MAGE/Manaweave or Spellfire Robes"] = {
		{ "Human Gnome", 1919, 1920, 1921, 1941 },
		{ "Scourge Troll", 1959, 1960, 1961, 1962 },
	},
	["MAGE/Astral Knot or Nether-lace garment"] = {
		{ "Human Gnome", 1939, 1938, 1940, 1942 },
		{ "Scourge Troll", 1943, 1944, 1945, 1946 },
	},
	["MAGE/Mage's wand"] = {
		{ false, 1947, 1949, 1950, 1951, 1952 },
	},
	["MAGE/Celestial Stave or Orb"] = {
		{ false, 1953, 1954, 1955, 1956, 1957, 1958 },
	},
	["MAGE/Sunken Temple reward"] = {
		{ false, 8250, 8251, 8252, 8253 },
	},
	["MAGE/Dire Maul class book"] = {
		{ false, 7500 },
	},
	["MAGE/Arcane Refreshment"] = {
		{ false, 7463 },
	},
	["MAGE/Polymorph: Pig"] = {
		{ false, 9362, 9364 },
	},
	["WARLOCK/Voidwalker"] = {
		{ "Alliance", 1688, 1689 },
		{ "Scourge", 1478, 1473, 1471 },
		{ "Horde", 1506, 1501, 1504 },
	},
	["WARLOCK/Succubus"] = {
		{ "Alliance", 1716, 1738, 1739 },
		{ "Horde", 1472, 1476, 1474 },
		{ "Horde", 1507, 1508, 1509, 1510, 1511, 1515, 1512, 1513 },
	},
	["WARLOCK/The Orb of Soran'ruk"] = {
		{ false, 1740 },
	},
	["WARLOCK/Felhunter"] = {
		{ "Alliance", 1798, 1758, 1802, 1804, 1795 },
		{ "Horde", 1801, 1803, 1805, 1795 },
	},
	["WARLOCK/Enchanted Gold Bloodrobe"] = {
		{ false, 1796, 4781, 4782, 4783, 4784, 4786 },
	},
	["WARLOCK/Orb of Orahil"] = {
		{ false, 1799, 4961, 4976, 4964 },
		{ false, 1799, 4961, 4976, 4975 },
	},
	["WARLOCK/Felsteed"] = {
		{ false, 4490 },
	},
	["WARLOCK/Sunken Temple reward"] = {
		{ false, 8419, 8421, 8422 },
	},
	["WARLOCK/Infernal"] = {
		{ false, 7601, 7602, 7603 },
	},
	["WARLOCK/Dire Maul class book"] = {
		{ false, 7502 },
	},
	["WARLOCK/Ritual of Doom"] = {
		{ false, 7581, 7582, 7583 },
	},
	["WARLOCK/Dreadsteed"] = {
		{ false, 7562, 7563, 7564, 7623, 7624, 7625, 7629, 7626, 7627, 7628, 7630, 7631 },
	},
	["DRUID/Bear Form"] = {
		{ "NightElf", 5921, 5929, 5931, 6001 },
		{ "Tauren", 5922, 5930, 5932, 6002 },
		{ "SkyborneA SkyborneH", 94006, 94638 },
	},
	["DRUID/Cure Poison"] = {
		{ "NightElf", 6124, 6125 },
		{ "Tauren", 6129, 6130 },
	},
	["DRUID/Aquatic Form"] = {
		{ "Tauren", 26, 28, 30, 31 },
		{ "NightElf", 27, 29, 272, 5061 },
	},
	["DRUID/Cat Form"] = {
		{ "NightElf", 98393, 98394, 98396, 98731, 98397 },
		{ "SkyborneA", 98393, 98341, 98404, 98738, 98397 },
		{ "Tauren", 98340, 98405, 98342, 98739, 98362 },
		{ "SkyborneH", 98340, 98341, 98404, 98738, 98362 },
		{ "SkyborneA", 98393, 98341, 98404, 98738 },
		{ "SkyborneH", 98340, 98341, 98404, 98738 },
	},
	["DRUID/Sunken Temple reward"] = {
		{ false, 9063, 9052, 9051, 9053 },
	},
	["DRUID/Dire Maul class book"] = {
		{ false, 7506 },
	},
}

-- What every quest is called, by place, trade or class: number, level and name. Looked up in
-- Progress.lua, which only reads it once someone opens or records quests.
ns.QUEST_LIST = [=[
#Aerie Peak
86615 51 Treaty Obligations
86620 51 Fledgling Rescue
#Ahn'Qiraj
8544 60 Conqueror's Spaulders
8556 60 Signet of Unyielding Strength
8557 60 Drape of Unyielding Strength
8558 60 Sickle of Unyielding Strength
8559 60 Conqueror's Greaves
8560 60 Conqueror's Legguards
8561 60 Conqueror's Crown
8562 60 Conqueror's Breastplate
8579 60 Mortal Champions
8592 60 Tiara of the Oracle
8593 60 Trousers of the Oracle
8594 60 Mantle of the Oracle
8595 60 Mortal Champions
8596 60 Footwraps of the Oracle
8602 60 Stormcaller's Pauldrons
8603 60 Vestments of the Oracle
8621 60 Stormcaller's Footguards
8622 60 Stormcaller's Hauberk
8623 60 Stormcaller's Diadem
8624 60 Stormcaller's Leggings
8625 60 Enigma Shoulderpads
8626 60 Striker's Footguards
8627 60 Avenger's Breastplate
8628 60 Avenger's Crown
8629 60 Avenger's Legguards
8630 60 Avenger's Pauldrons
8631 60 Enigma Leggings
8632 60 Enigma Circlet
8633 60 Enigma Robes
8634 60 Enigma Boots
8637 60 Deathdealer's Boots
8638 60 Deathdealer's Vest
8639 60 Deathdealer's Helm
8640 60 Deathdealer's Leggings
8641 60 Deathdealer's Spaulders
8655 60 Avenger's Greaves
8656 60 Striker's Hauberk
8657 60 Striker's Diadem
8658 60 Striker's Leggings
8659 60 Striker's Pauldrons
8660 60 Doomcaller's Footwraps
8661 60 Doomcaller's Robes
8662 60 Doomcaller's Circlet
8663 60 Doomcaller's Trousers
8664 60 Doomcaller's Mantle
8665 60 Genesis Boots
8666 60 Genesis Vest
8667 60 Genesis Helm
8668 60 Genesis Trousers
8669 60 Genesis Shoulderpads
8689 60 Shroud of Infinite Wisdom
8690 60 Cloak of the Gathering Storm
8691 60 Drape of Vaulted Secrets
8692 60 Cloak of Unending Life
8693 60 Cloak of Veiled Shadows
8694 60 Shroud of Unspoken Names
8695 60 Cape of Eternal Justice
8696 60 Cloak of the Unseen Path
8697 60 Ring of Infinite Wisdom
8698 60 Ring of the Gathering Storm
8699 60 Band of Vaulted Secrets
8700 60 Band of Unending Life
8701 60 Band of Veiled Shadows
8702 60 Ring of Unspoken Names
8703 60 Ring of Eternal Justice
8704 60 Signet of the Unseen Path
8705 60 Gavel of Infinite Wisdom
8706 60 Hammer of the Gathering Storm
8707 60 Blade of Vaulted Secrets
8708 60 Mace of Unending Life
8709 60 Dagger of Veiled Shadows
8710 60 Kris of Unspoken Names
8711 60 Blade of Eternal Justice
8712 60 Scythe of the Unseen Path
8784 60 Secrets of the Qiraji
8789 60 Imperial Qiraji Armaments
8790 60 Imperial Qiraji Regalia
8801 60 C'Thun's Legacy
8802 60 The Savior of Kalimdor
#Ahn'Qiraj War
8492 60 The Alliance Needs Copper Bars!
8493 60 The Alliance Needs More Copper Bars!
8494 60 The Alliance Needs Iron Bars!
8495 60 The Alliance Needs More Iron Bars!
8499 60 The Alliance Needs Thorium Bars!
8500 60 The Alliance Needs More Thorium Bars!
8503 60 The Alliance Needs Stranglekelp!
8504 60 The Alliance Needs More Stranglekelp!
8505 60 The Alliance Needs Purple Lotus!
8506 60 The Alliance Needs More Purple Lotus!
8509 60 The Alliance Needs Arthas' Tears!
8510 60 The Alliance Needs More Arthas' Tears!
8511 60 The Alliance Needs Light Leather!
8512 60 The Alliance Needs Light Leather!
8513 60 The Alliance Needs Medium Leather!
8514 60 The Alliance Needs More Medium Leather!
8515 60 The Alliance Needs Thick Leather!
8516 60 The Alliance Needs More Thick Leather!
8517 60 The Alliance Needs Linen Bandages!
8518 60 The Alliance Needs More Linen Bandages!
8520 60 The Alliance Needs Silk Bandages!
8521 60 The Alliance Needs More Silk Bandages!
8522 60 The Alliance Needs Runecloth Bandages!
8523 60 The Alliance Needs More Runecloth Bandages!
8524 60 The Alliance Needs Rainbow Fin Albacore!
8525 60 The Alliance Needs More Rainbow Fin Albacore!
8526 60 The Alliance Needs Roast Raptor!
8527 60 The Alliance Needs More Roast Raptor!
8528 60 The Alliance Needs Spotted Yellowtail!
8529 60 The Alliance Needs More Spotted Yellowtail!
8532 60 The Horde Needs Copper Bars!
8533 60 The Horde Needs More Copper Bars!
8542 60 The Horde Needs Tin Bars!
8543 60 The Horde Needs More Tin Bars!
8545 60 The Horde Needs Mithril Bars!
8546 60 The Horde Needs More Mithril Bars!
8549 60 The Horde Needs Peacebloom!
8550 60 The Horde Needs Peacebloom!
8580 60 The Horde Needs Firebloom!
8581 60 The Horde Needs More Firebloom!
8582 60 The Horde Needs Purple Lotus!
8583 60 The Horde Needs More Purple Lotus!
8588 60 The Horde Needs Heavy Leather!
8589 60 The Horde Needs More Heavy Leather!
8590 60 The Horde Needs Thick Leather!
8591 60 The Horde Needs More Thick Leather!
8600 60 The Horde Needs Rugged Leather!
8601 60 The Horde Needs More Rugged Leather!
8604 60 The Horde Needs Wool Bandages!
8605 60 The Horde Needs More Wool Bandages!
8607 60 The Horde Needs Mageweave Bandages!
8608 60 The Horde Needs More Mageweave Bandages!
8609 60 The Horde Needs Runecloth Bandages!
8610 60 The Horde Needs More Runecloth Bandages!
8611 60 The Horde Needs Lean Wolf Steaks!
8612 60 The Horde Needs More Lean Wolf Steaks!
8613 60 The Horde Needs Spotted Yellowtail!
8614 60 The Horde Needs More Spotted Yellowtail!
8615 60 The Horde Needs Baked Salmon!
8616 60 The Horde Needs More Baked Salmon!
8792 60 The Horde Needs Your Help!
8793 60 The Horde Needs Your Help!
8794 60 The Horde Needs Your Help!
8795 60 The Alliance Needs Your Help!
8796 60 The Alliance Needs Your Help!
8797 60 The Alliance Needs Your Help!
8846 19 Five Signets for War Supplies
8847 29 Ten Signets for War Supplies
8848 39 Fifteen Signets for War Supplies
8849 49 Twenty Signets for War Supplies
8850 60 Thirty Signets for War Supplies
8851 19 Five Signets for War Supplies
8852 29 Ten Signets for War Supplies
8853 39 Fifteen Signets for War Supplies
8854 49 Twenty Signets for War Supplies
8855 60 Thirty Signets for War Supplies
#Alcaz Island
8970 60 I See Alcaz Island In Your Future...
#Alcaz Prison
95262 53 The Secret Prison
95263 53 Somber News
95309 53 No Orc Left Behind
95454 53 The Honor of the Kor'kron
95483 53 Thrall Needs to Know
96332 53 A Little Payback
96334 53 Blood Red Bandanas
96337 53 More Valuable Than Gold
96369 53 Bad News for Folkar
96376 53 State Secrets
96377 53 State Secrets
96381 53 A Bit of Wet Work
96772 53 The Dragon's Journal
#Alchemy
1581 8 Elixirs for the Bladeleafs
#Alterac Mountains
500 36 Crushridge Bounty
504 40 Crushridge Warmongers
505 33 Syndicate Assassins
510 34 Foreboding Plans
511 34 Encrypted Letter
512 36 Noble Deaths
514 34 Letter to Stormpike
522 38 Assassin's Contract
523 40 Baron's Demise
525 34 Further Mysteries
535 34 Valik
537 40 Dark Council
545 35 Dalaran Patrols
551 40 The Ensorcelled Parchment
554 40 Stormpike's Deciphering
8249 60 Junkboxes Needed
92432 33 An Alarming Request
92434 34 Blood in the Streets
92459 33 Friend of the Kirin Tor
93680 33 Key to the City
95534 36 Strahnbrad Mystery
95798 40 The Web of Magic
97287 33 Shrewd Negotiations
99191 60 A Donation of Wool
99192 60 A Donation of Silk
99193 60 A Donation of Mageweave
99194 60 A Donation of Runecloth
99195 60 Additional Runecloth
#Alterac Valley
5892 60 Irondeep Supplies
5893 60 Coldtooth Supplies
6741 60 More Booty!
6781 60 More Armor Scraps
6801 60 Lokholar the Ice Lord
6825 60 Call of Air - Guse's Fleet
6826 60 Call of Air - Jeztor's Fleet
6827 60 Call of Air - Mulverick's Fleet
6846 60 Begin the Attack!
6847 60 Master Ryson's All Seeing Eye
6848 60 Master Ryson's All Seeing Eye
6861 60 Zinfizzlex's Portable Shredder Unit
6862 60 Zinfizzlex's Portable Shredder Unit
6881 60 Ivus the Forest Lord
6901 60 Launch the Attack!
6941 60 Call of Air - Vipore's Fleet
6942 60 Call of Air - Slidore's Fleet
6943 60 Call of Air - Ichman's Fleet
6982 60 Coldtooth Supplies
6985 60 Irondeep Supplies
7001 60 Empty Stables
7002 60 Ram Hide Harnesses
7026 60 Ram Riding Harnesses
7027 60 Empty Stables
7081 60 Alterac Valley Graveyards
7082 60 The Graveyards of Alterac
7101 60 Towers and Bunkers
7102 60 Towers and Bunkers
7121 60 The Quartermaster
7122 60 Capture a Mine
7123 60 Speak with our Quartermaster
7124 60 Capture a Mine
7141 60 The Battle of Alterac
7142 60 The Battle for Alterac
7161 60 Proving Grounds
7162 60 Proving Grounds
7163 60 Rise and Be Recognized
7164 60 Honored Amongst the Clan
7165 60 Earned Reverence
7166 60 Legendary Heroes
7167 60 The Eye of Command
7168 60 Rise and Be Recognized
7169 60 Honored Amongst the Guard
7170 60 Earned Reverence
7171 60 Legendary Heroes
7172 60 The Eye of Command
7181 60 The Legend of Korrak
7202 60 Korrak the Bloodrager
7221 60 Speak with Prospector Stonehewer
7222 60 Speak with Voggah Deathgrip
7223 60 Armor Scraps
7224 60 Enemy Booty
7241 60 In Defense of Frostwolf
7261 60 The Sovereign Imperative
7281 60 Brotherly Love
7282 60 Brotherly Love
7301 60 Fallen Sky Lords
7302 60 Fallen Sky Lords
7361 60 Favor Amongst the Darkspear
7362 60 Ally of the Tauren
7363 60 The Human Condition
7364 60 Gnomeregan Bounty
7365 60 Staghelm's Requiem
7366 60 The Archbishop's Mercy
7367 60 Defusing the Threat
7368 60 Defusing the Threat
7381 60 The Return of Korrak
7382 60 Korrak the Everliving
7385 60 A Gallon of Blood
7386 60 Crystal Cluster
7401 60 Wanted: DWARVES!
7402 60 Wanted: ORCS!
7421 60 Darkspear Defense
7422 60 Tuft it Out
7423 60 I've Got A Fever For More Bone Chips
7424 60 What the Hoof?
7425 60 Staghelm's Mojo Jamboree
7426 60 One Man's Love
7427 60 Wanted: MORE DWARVES!
7428 60 Wanted: MORE ORCS!
8271 60 Hero of the Stormpike
8272 60 Hero of the Frostwolf
8369 60 Invaders of Alterac Valley
8375 60 Remember Alterac Valley!
8383 60 Remember Alterac Valley!
8387 60 Invaders of Alterac Valley
#Anvilmar
97277 6 Grund and Gozwin
#Arathi Basin
8080 55 Arathi Basin Resources!
8081 55 More Resource Crates
8105 55 The Battle for Arathi Basin!
8114 60 Control Four Bases
8115 60 Control Five Bases
8120 55 The Battle for Arathi Basin!
8121 60 Take Four Bases
8122 60 Take Five Bases
8123 55 Cut Arathor Supply Lines
8124 55 More Resource Crates
8154 45 Arathi Basin Resources!
8155 25 Arathi Basin Resources!
8156 35 Arathi Basin Resources!
8157 45 More Resource Crates
8158 25 More Resource Crates
8159 35 More Resource Crates
8160 45 Cut Arathor Supply Lines
8161 35 Cut Arathor Supply Lines
8162 25 Cut Arathor Supply Lines
8163 45 More Resource Crates
8164 35 More Resource Crates
8165 25 More Resource Crates
8166 45 The Battle for Arathi Basin!
8167 35 The Battle for Arathi Basin!
8168 25 The Battle for Arathi Basin!
8169 45 The Battle for Arathi Basin!
8170 35 The Battle for Arathi Basin!
8171 25 The Battle for Arathi Basin!
8260 34 Arathor Basic Care Package
8261 44 Arathor Standard Care Package
8262 60 Arathor Advanced Care Package
8263 34 Defiler's Basic Care Package
8264 44 Defiler's Standard Care Package
8265 60 Defiler's Advanced Care Package
8297 60 Arathi Basin Resources!
8298 60 More Resource Crates
8299 60 Cut Arathor Supply Lines
8300 60 More Resource Crates
8370 29 Conquering Arathi Basin
8374 29 Claiming Arathi Basin
8384 29 Claiming Arathi Basin
8390 29 Conquering Arathi Basin
8391 39 Claiming Arathi Basin
8392 49 Claiming Arathi Basin
8393 39 Claiming Arathi Basin
8394 49 Claiming Arathi Basin
8395 59 Claiming Arathi Basin
8396 60 Claiming Arathi Basin
8397 59 Claiming Arathi Basin
8398 60 Claiming Arathi Basin
8436 39 Conquering Arathi Basin
8437 49 Conquering Arathi Basin
8438 59 Conquering Arathi Basin
8439 60 Conquering Arathi Basin
8440 39 Conquering Arathi Basin
8441 49 Conquering Arathi Basin
8442 59 Conquering Arathi Basin
8443 60 Conquering Arathi Basin
8565 1 Past Victories in Arathi
8566 1 Past Victories in Arathi
96915 60 Field of Honor: Week 4
#Arathi Highlands
635 35 Crystal in the Mountains
636 35 Legends of the Earth
639 37 Sigil of Strom
640 40 The Broken Sigil
641 40 Sigil of Thoradin
642 37 The Princess Trapped
643 41 Sigil of Arathor
644 42 Sigil of Trollbane
645 42 Trol'kalar
646 42 Trol'kalar
651 38 Stones of Binding
652 42 Breaking the Keystone
653 40 Myzrael's Allies
655 34 Hammerfall
656 50 Summoning the Princess
662 40 Deep Sea Salvage
663 35 Land Ho!
664 40 Drowned Sorrows
665 40 Sunken Treasure
666 40 Sunken Treasure
667 44 Death From Below
668 40 Sunken Treasure
669 40 Sunken Treasure
670 40 Sunken Treasure
671 33 Foul Magics
672 34 Raising Spirits
673 40 Foul Magics
674 34 Raising Spirits
675 34 Raising Spirits
677 32 Call to Arms
678 38 Call to Arms
679 40 Call to Arms
680 40 The Real Threat
681 31 Northfold Manor
682 37 Stromgarde Badges
684 39 WANTED: Marez Cowl
685 40 WANTED: Otto and Falconcrest
687 40 Theldurin the Lost
688 40 Myzrael's Allies
691 36 Worth Its Weight in Gold
693 39 Wand over Fist
694 39 Trelane's Defenses
695 39 An Apprentice's Enchantment
696 39 Attack on the Tower
697 39 Malin's Request
701 37 Guile of the Raptor
702 37 Guile of the Raptor
847 37 Guile of the Raptor
79624 40 Anyone Can Cook
79677 40 A Quick Grocery Run
79678 40 Taste Testing
92519 36 Ward Restocking
92707 33 The Giant in the Den
92867 39 Ground to Keep
92872 38 Dutiful Steps
95143 38 Finding Tan'jani
95315 38 The Riverglades Report
97539 36 Silky Sutures
#Ashenvale
2 30 Sharptalon's Claw
23 24 Ursangous's Paw
24 27 Shadumbra's Head
25 25 Stonetalon Standstill
216 24 Between a Rock and a Thistlefur
247 30 The Hunt Completed
824 27 Je'neu of the Earthen Ring
976 24 Supplies to Auberdine
990 19 Trek to Ashenvale
991 19 Raene's Cleansing
1007 20 The Ancient Statuette
1008 19 The Zoram Strand
1009 25 Ruuzel
1010 20 Bathran's Hair
1011 29 Forsaken Diseases
1012 32 Insane Druids
1016 24 Elemental Bracers
1017 25 Mage Summoner
1020 20 Orendil's Cure
1021 32 Vile Satyr! Dryads in Danger!
1022 30 The Howling Vale
1023 21 Raene's Cleansing
1024 21 Raene's Cleansing
1025 24 An Aggressive Defense
1026 27 Raene's Cleansing
1027 28 Raene's Cleansing
1028 28 Raene's Cleansing
1029 28 Raene's Cleansing
1030 28 Raene's Cleansing
1031 32 The Branch of Cenarius
1032 32 Satyr Slaying!
1033 22 Elune's Tear
1034 23 The Ruins of Stardust
1035 30 Fallen Sky Lake
1037 30 Velinde Starsong
1038 30 Velinde's Effects
1039 30 The Barrens Port
1040 30 Passage to Booty Bay
1041 30 The Caravan Road
1042 30 The Carevin Family
1043 30 The Scythe of Elune
1044 30 Answered Questions
1045 30 Raene's Cleansing
1046 30 Raene's Cleansing
1054 25 Culling the Threat
1055 28 Raene's Cleansing
1056 18 Journey to Stonetalon Peak
1070 21 On Guard in Stonetalon
1085 21 On Guard in Stonetalon
1134 21 Pridewings of Stonetalon
1918 27 The Befouled Element
4581 29 Kayneth Stillwind
6383 20 The Ashenvale Hunt
6441 26 Satyr Horns
6442 19 Naga at the Zoram Strand
6462 24 Troll Charm
6482 24 Freedom to Ruul
6503 24 Ashenvale Outrunners
6504 30 The Lost Pages
6544 24 Torek's Assault
6545 19 Warsong Runner Update
6546 25 Warsong Outrider Update
6547 21 Warsong Scout Update
6571 27 Warsong Supplies
6581 27 Warsong Saw Blades
6621 26 King of the Foulweald
6641 23 Vorsha the Lasher
6922 30 Baron Aquanis
7863 34 Sentinel Basic Care Package
7864 44 Sentinel Standard Care Package
7865 60 Sentinel Advanced Care Package
7866 34 Outrider Basic Care Package
7867 44 Outrider Standard Care Package
7868 60 Outrider Advanced Care Package
79090 60 Repelling Invaders
79098 60 Clear the Forest!
86757 30 Slowing the Orc Advance
98027 26 Gleaming Crescent Necklace
98417 28 Vengeful Trail
98418 30 Shared Fury
#Azshara
3141 57 Loramus
3382 57 A Crew Under Fire
3421 55 Return Trip
3503 55 Meeting with the Master
3508 58 Breaking the Ward
3509 58 The Name of the Beast
3510 58 The Name of the Beast
3511 58 The Name of the Beast
3517 52 Stealing Knowledge
3518 52 Delivery to Magatha
3541 52 Delivery to Jes'rimon
3542 52 Delivery to Andron Gant
3561 52 Delivery to Archmage Xylem
3562 52 Magatha's Payment to Jediga
3563 52 Jes'rimon's Payment to Jediga
3564 52 Andron's Payment to Jediga
3565 52 Xylem's Payment to Jediga
3601 53 Kim'jael Indeed!
3602 58 Azsharite
3621 58 The Formation of Felbane
5534 53 Kim'jael's "Missing" Equipment
5535 47 Spiritual Unrest
5536 47 A Land Filled with Hatred
6804 56 Poisoned Water
6805 57 Stormers and Rumblers
6821 60 Eye of the Emberseer
6822 60 The Molten Core
6823 60 Agent of Hydraxis
6824 60 Hands of the Enemy
7486 60 A Hero's Reward
8575 60 Azuregos's Magical Ledger
8729 60 The Wrath of Neptulon
86752 53 Report to Rageroar
86777 53 Master Feardred
86791 53 Missing Blackmaw Scouts
86792 54 Thinning Their Forces
86796 54 Later, Satyr
86797 53 Return to Rageroar
86799 53 Encroaching Corruption
86812 53 Transmuted Tincture
86813 53 Potential Panacea
86814 55 Blackmaw Counter-Offensive
86925 53 Toil and Trouble
86926 53 Felfire Burn, Cauldron Bubble
86927 53 Running Firewater
88807 48 Slay the Spitelash
88809 52 Preserving Eldarath
88812 55 Reclaiming Ravencrest
88813 55 The Head of the Serpent
88821 51 Making Contact
88857 47 Saving a Sentinel
88884 52 Highborne Tablets
88917 52 Slithering Looters
89001 48 Home on the Range
89013 48 Gettin' Buzzed
89015 56 Deadliest Catch
89037 52 Murloc Thieves
89038 55 A Monumental Task
89053 55 Your Final Reward
89228 48 Winter Frontier Fishery
89470 55 Ill Tidings
90813 53 Pay Dirt!
91488 48 Home on the Range
91497 53 Seals of the Sin'dorei
91500 55 An Explosive Gambit
91538 55 Sin'dorei Tome of Summoning
91547 55 Sin'dorei Tome of Summoning
91568 51 Long Walks on the Beach
91569 53 Blue Gold
91607 53 Pay Dirt!
91608 48 Gettin' Buzzed
91610 48 Winter Frontier Fishery
91611 56 Deadliest Catch
91685 54 Ley of the Land
91734 52 Remote Contact
91735 52 Remote Contact
91737 52 Remote Contact
92345 55 Beneath Nordrassil
92346 55 Beneath Nordrassil
98096 47 Sisters In Duty
#Badlands
692 41 The Lost Fragments
703 40 Barbecued Buzzard Wings
705 37 Pearl Diving
706 45 Fiery Blaze Enchantments
708 40 The Black Box
710 37 Study of the Elements: Rock
711 39 Study of the Elements: Rock
712 42 Study of the Elements: Rock
713 37 Coolant Heads Prevail
714 37 Gyro... What?
715 37 Liquid Stone
716 42 Stone Is Better than Cloth
717 50 Tremors of the Earth
718 38 Mirages
719 35 A Dwarf and His Tools
720 35 A Sign of Hope
723 40 Prospect of Faith
724 40 Prospect of Faith
725 40 Passing Word of a Threat
726 40 Passing Word of a Threat
727 40 To Ironforge for Yagyin's Digest
728 40 To the Undercity for Yagyin's Digest
732 43 Tremors of the Earth
733 40 Scrounging
734 42 This Is Going to Be Hard
735 44 The Star, the Hand and the Heart
737 40 Forbidden Knowledge
738 38 Find Agmond
739 42 Murdaloc
762 44 An Ambassador of Evil
777 42 This Is Going to Be Hard
778 45 This Is Going to Be Hard
779 50 Seal of the Earth
782 43 Broken Alliances
793 50 Broken Alliances
795 55 Seal of the Earth
1419 40 Coyote Thieves
1420 40 Report to Helgrum
2203 44 Badlands Reagent Run II
2258 39 Badlands Reagent Run
3821 52 Dreadmaul Rock
4062 54 The Rise of the Machines
78823 40 Terror of the Desert Skies
78830 40 Terror of the Desert Skies
81900 54 The Burning Beast
97617 40 Safety Checks
97663 40 Supplies and Studies
97821 42 Mirage Mirror
#Blackfathom Deeps
971 23 Knowledge in the Deeps
1198 24 In Search of Thaelrid
1199 25 Twilight Falls
1200 27 Blackfathom Villainy
1275 24 Researching the Corruption
6561 27 Blackfathom Villainy
6562 22 Trouble in the Deeps
6563 22 The Essence of Aku'Mai
6564 22 Allegiance to the Old Gods
6565 26 Allegiance to the Old Gods
6921 27 Amongst the Ruins
78916 25 The Heart of the Void
78917 25 The Heart of the Void
#Blackmaw Hold
6031 55 Runecloth
6032 55 Sacred Cloth
92065 60 Blackmaw Reclamation
92066 55 The Twin Bears
92070 55 A Lost Memento
92343 55 Get to the Roots of It
92344 55 Get to the Roots of It
96246 60 Blackmaw Pouches
97173 59 Blackmaw Magic
97198 59 Blackmaw Magic
97327 60 Blackmaw Pouches
#Blackrock Depths
3801 52 Dark Iron Legacy
3802 52 Dark Iron Legacy
3907 56 Disharmony of Fire
3981 52 Commander Gor'shak
3982 54 What Is Going On?
4001 54 What Is Going On?
4002 54 The Eastern Kingdom
4003 59 The Royal Rescue
4004 60 The Princess Saved?
4024 58 A Taste of Flame
4063 58 The Rise of the Machines
4081 52 KILL ON SIGHT: Dark Iron Dwarves
4082 54 KILL ON SIGHT: High Ranking Dark Iron Officials
4083 55 The Spectral Chalice
4121 58 Precarious Predicament
4122 58 Grark Lorkrub
4123 55 The Heart of the Mountain
4126 55 Hurley Blackbreath
4128 55 Ragnar Thunderbrew
4132 58 Operation: Death to Angerforge
4133 55 Vivian Lagrave
4134 55 Lost Thunderbrew Recipe
4136 53 Ribbly Screwspigot
4201 54 The Love Potion
4241 54 Marshal Windsor
4242 54 Abandoned Hope
4263 56 Incendius!
4264 58 A Crumpled Up Note
4282 58 A Shred of Hope
4286 56 The Good Stuff
4295 1 Rocknot's Ale
4322 58 Jail Break!
4324 53 Yuka Screwspigot
4341 59 Kharan Mighthammer
4342 59 Kharan's Tale
4361 59 The Bearer of Bad News
4362 59 The Fate of the Kingdom
4363 59 The Princess's Surprise
7201 54 The Last Element
7604 60 A Binding Contract
9015 60 The Challenge
82062 56 Ever After
97197 55 Fragment of the Firelands
#Blackrock Mountain
3906 52 Disharmony of Flame
4262 52 Overmaster Pyron
8960 60 Bodley's Unfortunate Fate
8961 60 Three Kings of Flame
8962 60 Components of Importance
8963 60 Components of Importance
8964 60 Components of Importance
8965 60 Components of Importance
8985 60 More Components of Importance
8986 60 More Components of Importance
8987 60 More Components of Importance
8988 60 More Components of Importance
8994 60 Final Preparations
8996 60 Return to Bodley
9032 60 Bodley's Unfortunate Fate
#Blackrock Spire
4701 59 Put Her Down
4724 59 The Pack Mistress
4729 59 Kibler's Exotic Pets
4734 60 Egg Freezing
4735 60 Egg Collection
4742 60 Seal of Ascension
4743 60 Seal of Ascension
4764 60 Doomrigger's Clasp
4765 60 Delivery to Ridgewell
4766 60 Mayara Brightwing
4768 60 The Darkstone Tablet
4769 60 Vivian Lagrave and the Darkstone Tablet
4788 58 The Final Tablets
4862 59 En-Ay-Es-Tee-Why
4866 60 Mother's Milk
4867 60 Urok Doomhowl
4903 60 Warlord's Command
4907 60 Tinkee Steamboil
4974 60 For The Horde!
4981 59 Operative Bijou
4982 59 Bijou's Belongings
4983 59 Bijou's Reconnaissance Report
5001 59 Bijou's Belongings
5002 59 Message to Maxwell
5047 60 Finkle Einhorn, At Your Service!
5081 60 Maxwell's Mission
5089 60 General Drakkisath's Command
5102 60 General Drakkisath's Demise
5127 60 The Demon Forge
5160 60 The Matron Protectorate
6502 60 Drakefire Amulet
6569 60 Oculus Illusions
6602 60 Blood of the Black Dragon Champion
7761 60 Blackhand's Command
8966 60 The Left Piece of Lord Valthalak's Amulet
8989 60 The Right Piece of Lord Valthalak's Amulet
8995 60 Mea Culpa, Lord Valthalak
98325 60 Blood and Thunder
#Blacksmithing
1578 12 Supplying the Front
1618 16 Gearing Redridge
2751 32 Barbaric Battlements
2752 32 On Iron Pauldrons
2753 36 Trampled Under Foot
2754 36 Horns of Frenzy
2755 36 Joys of Omosh
2756 40 The Old Ways
2757 40 Booty Bay or Bust!
2758 40 The Origins of Smithing
2759 40 In Search of Galvan
2760 40 The Mithril Order
2761 45 Smelt On, Smelt Off
2762 45 The Great Silver Deceiver
2763 45 The Art of the Imbue
2764 45 Galvan's Finest Pupil
2765 45 Expert Blacksmith!
2771 45 A Good Head On Your Shoulders
2772 45 The World At Your Feet
2773 45 The Mithril Kid
3321 50 Did You Lose This?
5103 60 Hot Fiery Death
5283 40 The Art of the Armorsmith
5284 40 The Way of the Weaponsmith
5301 40 The Art of the Armorsmith
5302 40 The Way of the Weaponsmith
5305 60 Sweet Serenity
5306 60 Snakestone of the Shadow Huntress
5307 60 Corruption
7649 60 Enchanted Thorium Platemail: Volume I
7650 60 Enchanted Thorium Platemail: Volume II
7651 60 Enchanted Thorium Platemail: Volume III
7652 60 A Blue Light Bargain
7653 60 Imperial Plate Belt
7654 60 Imperial Plate Boots
7655 60 Imperial Plate Bracer
7656 60 Imperial Plate Chest
7657 60 Imperial Plate Helm
7658 60 Imperial Plate Leggings
7659 60 Imperial Plate Shoulders
8869 60 Sweet Serenity
80241 40 The Origins of Smithing
82662 40 The Way of the Weaponsmith
85712 40 The Art of the Armorsmith
85713 40 The Art of the Armorsmith
#Blackwing Lair
8288 60 Only One May Rise
8730 60 Nefarius's Corruption
#Blasted Lands
2521 55 To Serve Kum'isha
2522 55 Kum'isha's Endeavors
2581 50 Snickerfang Jowls
2582 50 Rage of Ages
2583 50 A Boar's Vitality
2584 50 Spirit of the Boar
2585 50 The Decisive Striker
2586 50 Salt of the Scorpok
2601 50 The Basilisk's Bite
2602 50 Infallible Mind
2603 50 Vulture's Vigor
2604 50 Spiritual Domination
2621 50 The Disgraced One
2681 57 The Stones That Bind Us
2701 57 Heroes of Old
2702 57 Heroes of Old
2721 58 Kirith
2743 60 The Cover of Darkness
2744 60 The Demon Hunter
2783 57 Petty Squabbles
2784 50 Fall From Grace
2801 57 A Tale of Sorrow
3501 55 Everything Counts In Large Amounts
3502 55 One Draenei's Junk...
3627 60 Uniting the Shattered Amulet
3628 60 You Are Rakh'likh, Demon
81917 54 Chains That Bind
81919 54 Brought to Heel
87451 55 Memories of Rockard
91548 55 Vek'zol
96797 54 The Orphan
96798 54 Into the Darkness
96799 54 A Heavy Responsibility
96811 54 Escaping the Shadows
#Booty Bay
3721 50 An OOX of Your Own
83934 60 Show Me the Money!
#Burning Steppes
3822 53 Krom'Grul
3823 52 Extinguish the Firegut
3824 53 Gor'tesh the Brute Lord
3825 53 Ogre Head On A Stick = Party
4022 54 A Taste of Flame
4023 54 A Taste of Flame
4061 54 The Rise of the Machines
4182 54 Dragonkin Menace
4183 54 The True Masters
4184 54 The True Masters
4185 54 The True Masters
4186 54 The True Masters
4223 54 The True Masters
4224 54 The True Masters
4283 56 FIFTY! YEP!
4296 50 Tablet of the Seven
4463 55 Libram of Rumination
4481 55 Libram of Constitution
4482 55 Libram of Tenacity
4483 55 Libram of Resilience
4484 55 Libram of Voracity
4726 52 Broodling Essence
4808 54 Felnok Steelspring
5522 60 Leonid Barthalomew
84211 60 Poacher's Den
#Camp Narache
5844 1 Welcome!
#Camping
95998 6 The Great Outdoors
96031 6 Camping 101: Leatherworking
96044 6 Camping 101: Blacksmithing
96045 6 Camping 101: Alchemy
96046 6 Camping 101: Mining
96047 6 Camping 101: First Aid
96050 6 Camping 101: Fishing
96055 6 Camping 101: Herbalism
96056 6 Camping 101: Skinning
96057 6 Camping 101: Tailoring
96058 6 Camping 101: Engineering
96059 6 Camping 101: Enchanting
96101 6 The Great Outdoors
96102 6 Camping 101: Tailoring
96604 6 The Great Outdoors
96605 6 The Great Outdoors
96606 6 The Great Outdoors
96607 6 The Great Outdoors
96608 6 The Great Outdoors
96626 6 Camping 101: Cooking
96627 6 The Adventurer
96628 6 The Adventurer
96629 6 Camping 101: Cooking
96630 6 The Adventurer
96634 6 Camping 101: Cooking
96638 6 The Adventurer
96646 6 Camping 101: Cooking
96652 6 The Adventurer
96655 6 Camping 101: Cooking
96656 6 The Adventurer
96658 6 Camping 101: Cooking
96659 6 The Adventurer
96661 6 Camping 101: Cooking
97899 6 Camping 101: Alchemy
97900 6 Camping 101: Blacksmithing
97901 6 Camping 101: Enchanting
97902 6 Camping 101: Engineering
97903 6 Camping 101: First Aid
97904 6 Camping 101: Fishing
97905 6 Camping 101: Herbalism
97906 6 Camping 101: Leatherworking
97907 6 Camping 101: Mining
97908 6 Camping 101: Skinning
97915 6 Camping 101: Alchemy
97916 6 Camping 101: Blacksmithing
97917 6 Camping 101: Enchanting
97918 6 Camping 101: Engineering
97919 6 Camping 101: First Aid
97920 6 Camping 101: Fishing
97921 6 Camping 101: Herbalism
97922 6 Camping 101: Leatherworking
97923 6 Camping 101: Mining
97924 6 Camping 101: Skinning
97925 6 Camping 101: Tailoring
97927 6 Camping 101: Alchemy
97928 6 Camping 101: Blacksmithing
97929 6 Camping 101: Enchanting
97930 6 Camping 101: Engineering
97931 6 Camping 101: First Aid
97932 6 Camping 101: Fishing
97933 6 Camping 101: Herbalism
97934 6 Camping 101: Leatherworking
97935 6 Camping 101: Mining
97936 6 Camping 101: Skinning
97937 6 Camping 101: Tailoring
97938 6 Camping 101: Alchemy
97939 6 Camping 101: Blacksmithing
97940 6 Camping 101: Enchanting
97941 6 Camping 101: Engineering
97942 6 Camping 101: First Aid
97943 6 Camping 101: Fishing
97944 6 Camping 101: Herbalism
97946 6 Camping 101: Leatherworking
97948 6 Camping 101: Mining
97949 6 Camping 101: Skinning
97950 6 Camping 101: Tailoring
97951 6 Camping 101: Alchemy
97952 6 Camping 101: Blacksmithing
97953 6 Camping 101: Enchanting
97954 6 Camping 101: Engineering
97955 6 Camping 101: First Aid
97956 6 Camping 101: Fishing
97957 6 Camping 101: Herbalism
97958 6 Camping 101: Leatherworking
97959 6 Camping 101: Mining
97960 6 Camping 101: Skinning
97961 6 Camping 101: Tailoring
97963 6 Camping 101: Alchemy
97964 6 Camping 101: Blacksmithing
97965 6 Camping 101: First Aid
97967 6 Camping 101: Fishing
97968 6 Camping 101: Herbalism
97969 6 Camping 101: Leatherworking
97970 6 Camping 101: Mining
97971 6 Camping 101: Skinning
97972 6 Camping 101: Tailoring
97973 6 Camping 101: Tailoring
98284 6 Camping 101: Enchanting
98285 6 Camping 101: Engineering
98286 6 Camping 101: Enchanting
98287 6 Camping 101: Engineering
#City of Dalaran
92456 33 A Green Sample
92457 33 Starving Arcane
92458 33 Heart of Disruption
92489 33 Power Overwhelming
96984 33 Heart of Disruption
96986 33 The Grave Knight
96987 33 Opportunistic Education
96988 33 Source of Power
#Coldridge Valley
170 2 A New Threat
179 1 Dwarven Outfitters
182 4 The Troll Cave
183 3 The Boar Hunter
218 5 The Stolen Journal
233 3 Coldridge Valley Mail Delivery
234 4 Coldridge Valley Mail Delivery
282 5 Senir's Observations
420 5 Senir's Observations
3361 3 A Refugee's Quandary
3364 5 Scalding Mornbrew Delivery
3365 5 Bring Back the Mug
5841 1 Welcome!
#Cooking
862 23 Dig Rat Stew
2178 12 Easy Strider Living
4161 7 Recipe of the Kaldorei
6610 45 Clamlette Surprise
6611 45 To Gadgetzan You Go!
6612 45 I Know A Guy...
7321 31 Soothing Turtle Bisque
8307 57 Desert Recipe
8313 57 Sharing the Knowledge
8317 57 Kitchen Assistance
#Crafting
94004 60 Craftsman's Writ: Elixir of Ogre's Strength
94212 60 Craftsman's Writ: Elixir of Wisdom
94213 60 Craftsman's Writ: Lesser Mana Potion
94214 60 Craftsman's Writ: Shadow Protection Potion
94215 60 Craftsman's Writ: Free Action Potion
94216 60 Craftsman's Writ: Elixir of Lesser Agility
94217 60 Craftsman's Writ: Lesser Troll's Blood Elixir
94218 60 Craftsman's Writ: Elixir of Defense
94219 60 Craftsman's Writ: Draught of Water Breathing
94220 60 Craftsman's Writ: Pearl-Handled Dagger
94221 60 Craftsman's Writ: Golden Rod
94222 60 Craftsman's Writ: Iridescent Hammer
94223 60 Craftsman's Writ: Silver Skeleton Key
94224 60 Craftsman's Writ: Heavy Bronze Mace
94225 60 Craftsman's Writ: Rough Bronze Leggings
94226 60 Craftsman's Writ: Green Iron Gauntlets
94227 60 Craftsman's Writ: Big Bronze Knife
94228 60 Craftsman's Writ: Green Iron Boots
94229 60 Craftsman's Writ: Ornate Spyglass
94230 60 Craftsman's Writ: Explosive Sheep
94231 60 Craftsman's Writ: Moonsight Rifle
94232 60 Craftsman's Writ: Minor Recombobulator
94233 60 Craftsman's Writ: Practice Lock
94234 60 Craftsman's Writ: Shadow Goggles
94235 60 Craftsman's Writ: Gnomish Universal Remote
94236 60 Craftsman's Writ: Big Bronze Bomb
94237 60 Craftsman's Writ: Crafted Solid Shot
94238 60 Craftsman's Writ: Heavy Leather Ball
94239 60 Craftsman's Writ: Fine Leather Pants
94240 60 Craftsman's Writ: Herbalist's Gloves
94241 60 Craftsman's Writ: Dark Leather Tunic
94242 60 Craftsman's Writ: Pilferer's Gloves
94243 60 Craftsman's Writ: Heavy Quiver
94244 60 Craftsman's Writ: Dark Leather Shoulders
94245 60 Craftsman's Writ: Barbaric Gloves
94246 60 Craftsman's Writ: Red Whelp Gloves
94247 60 Craftsman's Writ: Lesser Wizard's Robe
94248 60 Craftsman's Writ: Blue Overalls
94249 60 Craftsman's Writ: Azure Silk Hood
94250 60 Craftsman's Writ: Small Silk Pack
94251 60 Craftsman's Writ: Phoenix Pants
94252 60 Craftsman's Writ: Red Woolen Boots
94253 60 Craftsman's Writ: Colorful Kilt
94254 60 Craftsman's Writ: Greater Adept's Robe
94255 60 Craftsman's Writ: Spider Silk Slippers
94256 60 Craftsman's Writ: Frost Protection Potion
94257 60 Craftsman's Writ: Lesser Invisibility Potion
94258 60 Craftsman's Writ: Lesser Stoneshield Potion
94259 60 Craftsman's Writ: Nature Protection Potion
94260 60 Craftsman's Writ: Catseye Draught
94261 60 Craftsman's Writ: Great Rage Potion
94262 60 Craftsman's Writ: Mana Potion
94263 60 Craftsman's Writ: Fire Protection Potion
94264 60 Craftsman's Writ: Shadow Oil
94265 60 Craftsman's Writ: Goblin Rocket Fuel
94266 60 Craftsman's Writ: Elixir of Agility
94267 60 Craftsman's Writ: Wildvine Potion
94268 60 Craftsman's Writ: Steel Plate Helm
94269 60 Craftsman's Writ: Inlaid Mithril Cylinder
94270 60 Craftsman's Writ: Steel Weapon Chain
94271 60 Craftsman's Writ: Ornate Mithril Shoulders
94272 60 Craftsman's Writ: Blue Glittering Axe
94273 60 Craftsman's Writ: Moonsteel Broadsword
94274 60 Craftsman's Writ: Golden Scale Coif
94275 60 Craftsman's Writ: Solid Sharpening Stone
94276 60 Craftsman's Writ: Wicked Mithril Blade
94277 60 Craftsman's Writ: Truesilver Rod
94278 60 Craftsman's Writ: Golden Scale Gauntlets
94279 60 Craftsman's Writ: Heavy Mithril Axe
94280 60 Craftsman's Writ: Mechanical Dragonling
94281 60 Craftsman's Writ: Advanced Target Dummy
94282 60 Craftsman's Writ: Craftsman's Monocle
94283 60 Craftsman's Writ: Goblin Land Mine
94284 60 Craftsman's Writ: Catseye Ultra Goggles
94285 60 Craftsman's Writ: Unstable Trigger
94286 60 Craftsman's Writ: Flash Bomb
94287 60 Craftsman's Writ: Fire Goggles
94288 60 Craftsman's Writ: Mithril Frag Bomb
94289 60 Craftsman's Writ: Gyromatic Micro-Adjuster
94290 60 Craftsman's Writ: Mechanical Repair Kit
94291 60 Craftsman's Writ: Dark Iron Bomb
94292 60 Craftsman's Writ: Comfortable Leather Hat
94293 60 Craftsman's Writ: Guardian Cloak
94294 60 Craftsman's Writ: Dusky Bracers
94295 60 Craftsman's Writ: Wild Leather Helmet
94296 60 Craftsman's Writ: Wild Leather Shoulders
94297 60 Craftsman's Writ: Quickdraw Quiver
94298 60 Craftsman's Writ: Swift Boots
94299 60 Craftsman's Writ: Nightscape Shoulders
94300 60 Craftsman's Writ: Big Voodoo Mask
94301 60 Craftsman's Writ: Big Voodoo Robe
94302 60 Craftsman's Writ: Turtle Scale Breastplate
94303 60 Craftsman's Writ: Thick Leather Ammo Pouch
94304 60 Craftsman's Writ: Mageweave Bag
94305 60 Craftsman's Writ: Shadoweave Gloves
94306 60 Craftsman's Writ: Crimson Silk Robe
94307 60 Craftsman's Writ: Shadoweave Robe
94308 60 Craftsman's Writ: Enchanted Mageweave Pouch
94309 60 Craftsman's Writ: Star Belt
94310 60 Craftsman's Writ: Black Mageweave Vest
94311 60 Craftsman's Writ: Red Mageweave Pants
94312 60 Craftsman's Writ: Orange Martial Shirt
94313 60 Craftsman's Writ: White Bandit Mask
94314 60 Craftsman's Writ: Cindercloth Robe
94315 60 Craftsman's Writ: Earthen Silk Belt
94316 60 Craftsman's Writ: Potion of Demonslaying
94317 60 Craftsman's Writ: Dreamless Sleep Potion
94318 60 Craftsman's Writ: Greater Fire Protection Potion
94319 60 Craftsman's Writ: Draught of Detect Demon
94320 60 Craftsman's Writ: Gift of Arthas
94321 60 Craftsman's Writ: Flask of Chromatic Resistance
94322 60 Craftsman's Writ: Limited Invulnerability Potion
94323 60 Craftsman's Writ: Major Rejuvenation Potion
94324 60 Craftsman's Writ: Distilled Firewater
94325 60 Craftsman's Writ: Radiant Circlet
94326 60 Craftsman's Writ: Radiant Belt
94327 60 Craftsman's Writ: Orcish War Leggings
94328 60 Craftsman's Writ: Mithril Spurs
94329 60 Craftsman's Writ: Imperial Plate Chest
94330 60 Craftsman's Writ: Darkrune Gauntlets
94331 60 Craftsman's Writ: Huge Thorium Battleaxe
94332 60 Craftsman's Writ: Arcanite Skeleton Key
94333 60 Craftsman's Writ: Ebon Shiv
94334 60 Craftsman's Writ: Masterwork Target Dummy
94335 60 Craftsman's Writ: Green Lens
94336 60 Craftsman's Writ: Lifelike Mechanical Toad
94337 60 Craftsman's Writ: Gnomish Alarm-O-Bot
94338 60 Craftsman's Writ: Goblin Jumper Cables XL
94339 60 Craftsman's Writ: Field Repair Bot 74A
94340 60 Craftsman's Writ: Truesilver Transformer
94341 60 Craftsman's Writ: Sniper Scope
94342 60 Craftsman's Writ: Tranquil Mechanical Yeti
94343 60 Craftsman's Writ: Wicked Leather Pants
94344 60 Craftsman's Writ: Gordok Ogre Suit
94345 60 Craftsman's Writ: Volcanic Breastplate
94346 60 Craftsman's Writ: Runic Leather Headband
94347 60 Craftsman's Writ: Wicked Leather Bracers
94348 60 Craftsman's Writ: Chimeric Vest
94349 60 Craftsman's Writ: Heavy Scorpid Helm
94350 60 Craftsman's Writ: Runic Leather Bracers
94351 60 Craftsman's Writ: Frostsaber Boots
94352 60 Craftsman's Writ: Wizardweave Turban
94353 60 Craftsman's Writ: Runecloth Bag
94354 60 Craftsman's Writ: Runecloth Boots
94355 60 Craftsman's Writ: Tuxedo Jacket
94356 60 Craftsman's Writ: Felcloth Boots
94357 60 Craftsman's Writ: Cenarion Herb Bag
94358 60 Craftsman's Writ: Shadoweave Mask
94359 60 Craftsman's Writ: Ghostweave Vest
94360 60 Craftsman's Writ: Soul Pouch
#Darkmoon Faire
7881 60 Carnival Boots
7882 60 Carnival Jerkins
7883 60 The World's Largest Gnome!
7884 60 Crocolisk Boy and the Bearded Murloc
7885 60 Armor Kits
7889 60 Coarse Weightstone
7890 60 Heavy Grinding Stone
7891 60 Green Iron Bracers
7892 60 Big Black Mace
7893 60 Rituals of Strength
7894 60 Copper Modulator
7895 60 Whirring Bronze Gizmo
7896 60 Green Fireworks
7897 60 Mechanical Repair Kits
7898 60 Thorium Widget
7899 60 Small Furry Paws
7900 60 Torn Bear Pelts
7901 60 Soft Bushy Tails
7902 60 Vibrant Plumes
7903 60 Evil Bat Eyes
7907 55 Darkmoon Beast Deck
7927 55 Darkmoon Portals Deck
7928 55 Darkmoon Warlords Deck
7929 55 Darkmoon Elementals Deck
7930 60 5 Tickets - Darkmoon Flower
7931 60 5 Tickets - Minor Darkmoon Prize
7932 60 12 Tickets - Lesser Darkmoon Prize
7933 60 40 Tickets - Greater Darkmoon Prize
7934 60 50 Tickets - Darkmoon Storage Box
7935 60 10 Tickets - Last Month's Mutton
7936 60 50 Tickets - Last Year's Mutton
7937 60 Your Fortune Awaits You...
7938 60 Your Fortune Awaits You...
7939 60 More Dense Grinding Stones
7940 60 1200 Tickets - Orb of the Darkmoon
7941 60 More Armor Kits
7942 60 More Thorium Widgets
7943 60 More Bat Eyes
7944 60 Your Fortune Awaits You...
7945 60 Your Fortune Awaits You...
7946 1 Spawn of Jubjub
7981 60 1200 Tickets - Amulet of the Darkmoon
8222 60 Glowing Scorpid Blood
8223 60 More Glowing Scorpid Blood
#Darkshore
729 20 The Absent Minded Prospector
731 20 The Absent Minded Prospector
741 20 The Absent Minded Prospector
942 20 The Absent Minded Prospector
943 24 The Absent Minded Prospector
944 17 The Master's Glaive
945 18 Therylune's Escape
947 17 Cave Mushrooms
948 17 Onu
949 17 The Twilight Camp
950 17 Return to Onu
951 20 Mathystra Relics
952 17 Grove of the Ancients
953 12 The Fall of Ameth'Aran
954 12 Bashal'Aran
955 12 Bashal'Aran
956 13 Bashal'Aran
957 13 Bashal'Aran
958 12 Tools of the Highborne
961 1 Onu is meditating
963 16 For Love Eternal
965 18 The Tower of Althalaxx
966 18 The Tower of Althalaxx
967 18 The Tower of Althalaxx
968 18 The Powers Below
970 21 The Tower of Althalaxx
973 24 The Tower of Althalaxx
981 31 The Tower of Althalaxx
982 17 Deep Ocean, Vast Sea
983 10 Buzzbox 827
984 14 How Big a Threat?
985 14 How Big a Threat?
986 20 A Lost Master
993 20 A Lost Master
994 22 Escape Through Force
995 20 Escape Through Stealth
1001 12 Buzzbox 411
1002 14 Buzzbox 323
1003 16 Buzzbox 525
1133 20 Journey to Astranaar
1138 17 Fruit of the Sea
1140 28 The Tower of Althalaxx
1141 14 The Family and the Fishing Pole
1143 31 The Tower of Althalaxx
1167 28 The Tower of Althalaxx
2078 20 Gyromast's Revenge
2098 20 Gyromast's Retrieval
2118 14 Plagued Lands
2138 16 Cleansing of the Infected
2139 18 Tharnariun's Hope
3524 13 Washed Ashore
4681 14 Washed Ashore
4722 13 Beached Sea Turtle
4723 13 Beached Sea Creature
4725 15 Beached Sea Turtle
4727 15 Beached Sea Turtle
4728 14 Beached Sea Creature
4730 16 Beached Sea Creature
4731 19 Beached Sea Turtle
4732 19 Beached Sea Turtle
4733 19 Beached Sea Creature
4740 18 WANTED: Murkdeep!
4761 15 Thundris Windweaver
4762 15 The Cliffspring River
4763 18 The Blackwood Corrupted
4811 14 The Red Crystal
4812 14 As Water Cascades
4813 14 The Fragments Within
5321 20 The Sleeper Has Awakened
5713 15 One Shot.  One Kill.
6341 10 The Bounty of Teldrassil
6342 10 Flight to Auberdine
6343 10 Return to Nessa
87760 20 Holy Diver
97894 17 Business in Auberdine
97926 17 Making Do
98013 20 Swelling Forces
98025 13 WANTED: Jai'vhanel
98028 21 Baron Marinous
98042 17 It's All Fun and Games Until...
#Darkspear Islands
96917 60 Field of Honor: Week 6
98887 39 Conflict at Darkspear Islands
98888 39 Conflict at Darkspear Islands
98889 49 Conflict at Darkspear Islands
98890 49 Conflict at Darkspear Islands
98891 59 Conflict at Darkspear Islands
98892 59 Conflict at Darkspear Islands
98893 60 Conflict at Darkspear Islands
98894 60 Conflict at Darkspear Islands
98895 39 Darkspear Islands Clash
98896 39 Darkspear Islands Clash
98897 49 Darkspear Islands Clash
98898 49 Darkspear Islands Clash
98899 59 Darkspear Islands Clash
98900 59 Darkspear Islands Clash
98901 60 Darkspear Islands Clash
98902 60 Darkspear Islands Clash
98903 39 The Battle for Darkspear Islands!
98904 49 The Battle for Darkspear Islands!
98905 60 The Battle for Darkspear Islands!
98906 39 The Battle for Darkspear Islands!
98907 49 The Battle for Darkspear Islands!
98908 60 The Battle for Darkspear Islands!
98910 39 Darkspear's Basic Care Package
98911 49 Darkspear's Standard Care Package
98912 60 Darkspear's Advanced Care Package
98913 39 Theramore Basic Care Package
98914 49 Darkspear's Standard Care Package
98915 60 Darkspear's Advanced Care Package
98916 60 Take Full Control
98917 60 Darkspear Island Domination
#Darnassus
730 14 Trouble In Darkshore?
1047 55 The New Frontier
2518 12 Tears of the Moon
2519 10 The Temple of the Moon
2520 12 Sathrah's Sacrifice
3763 50 Assisting Arch Druid Staghelm
3764 50 Un'Goro Soil
3781 50 Morrowgrain Research
3785 50 Morrowgrain Research
3803 55 Morrowgrain to Darnassus
4493 53 March of the Silithid
4510 54 Calm Before the Storm
5091 50 A Call to Arms: The Plaguelands!
6344 10 Nessa Shadowsong
6761 55 The New Frontier
6762 55 Rabine Saturna
7671 1 Frostsaber Replacement
7672 1 Nightsaber Replacement
7792 60 A Donation of Wool
7798 60 A Donation of Silk
7799 60 A Donation of Mageweave
7800 60 A Donation of Runecloth
7801 60 Additional Runecloth
95511 40 Your First Feline Friend
97074 40 Learning to Ride
98067 11 Eyes of the Sentinels
98391 10 The Sisterhood of Elune
99205 60 Swift as the Wind
99214 60 An Epic Ride
#Deathknell
8 5 A Rogue's Deal
363 1 Rude Awakening
364 2 The Mindless Ones
376 2 The Damned
380 4 Night Web's Hollow
381 4 The Scarlet Crusade
382 5 The Red Messenger
383 5 Vital Intelligence
590 5 A Rogue's Deal
3901 3 Rattling the Rattlecages
3902 3 Scavenging Deathknell
5847 1 Welcome!
6395 5 Marla's Last Wish
#Deeprun Tram
6661 12 Deeprun Rat Roundup
6662 12 Me Brother, Nipsy
#Desolace
261 39 Down the Scarlet Path
1052 40 Down the Scarlet Path
1361 32 Regthar Deathgate
1362 32 The Kolkar of Desolace
1365 35 Khan Dez'hepah
1366 31 Centaur Bounty
1367 33 Magram Alliance
1368 33 Gelkis Alliance
1369 33 Broken Tears
1370 35 Stealing Supplies
1371 35 Gizmo for Warug
1373 37 Ongeku
1374 37 Khan Jehn
1375 37 Khan Shaka
1380 42 Khan Hratha
1381 42 Khan Hratha
1382 35 Strange Alliance
1384 32 Raid on the Kolkar
1385 35 Brutal Politics
1386 32 Assault on the Kolkar
1387 31 Centaur Bounty
1437 33 Vahlarriel's Search
1438 33 Vahlarriel's Search
1439 33 Search for Tyranis
1440 33 Return to Vahlarriel
1454 39 The Karnitol Shipwreck
1455 39 The Karnitol Shipwreck
1456 39 The Karnitol Shipwreck
1457 39 The Karnitol Shipwreck
1458 33 Reagents for Reclaimers Inc.
1459 35 Reagents for Reclaimers Inc.
1465 33 Vahlarriel's Search
1466 40 Reagents for Reclaimers Inc.
1467 40 Reagents for Reclaimers Inc.
1480 33 The Corrupter
1481 33 The Corrupter
1482 35 The Corrupter
1484 35 The Corrupter
1488 40 The Corrupter
5381 38 Hand of Iruxos
5386 37 Catch of the Day
5421 1 Fish in a Bucket
5501 39 Bone Collector
5561 34 Kodo Roundup
5581 38 Portals of the Legion
5741 33 Sceptre of Light
5763 31 Hunting in Stranglethorn
5821 35 Bodyguard for Hire
5943 38 Gizelton Caravan
6027 38 Book of the Ancients
6132 39 Get Me Out of Here!
6134 39 Ghost-o-plasm Round Up
6141 39 Brother Anton
6142 35 Clam Bait
6143 36 Other Fish to Fry
6161 36 Claim Rackmore's Treasure!
6568 60 The Testament of Rexxar
79229 40 Highway Robbery
79235 40 On the Lam
79236 40 Cherry for Your Thoughts?
79242 40 No Honor Among Thieves
92743 40 A Conqueror's Crown
92754 35 A New Need for Shadow Protection
92755 35 Mysterious Mysticism
92811 60 Economic Warfare
92812 60 Economic Warfare
92814 35 I Need a Tailor
92817 35 Leather Technique
92818 35 Big, No, MASSIVE Iron Axes
93044 38 A Cleansing Cry
93045 38 Test Your Theory
93128 42 Khan Jehn
93196 42 Khan Jehn
93224 40 Carved Centaur Totems
93225 40 Carved Centaur Totems
93226 45 Buying Friendship: Magram
93227 45 Buying Friendship: Gelkis
93465 40 Notes on Draenethyst
93678 40 Abridged Notes on Draenethyst
94841 38 Lost Shipping Crate
94872 45 Buying Friendship: Magram
94873 45 Buying Friendship: Gelkis
94895 38 Lost Shipping Crate
96222 42 Khan Hratha
97265 33 Hate the Hatefury
97284 33 Vahlarriel's Vengeance
#Dire Maul
1193 60 A Broken Trap
1318 60 Unfinished Gordok Business
5518 60 The Gordok Ogre Suit
5519 60 The Gordok Ogre Suit
5525 60 Free Knot!
5528 60 The Gordok Taste Test
7429 60 Free Knot!
7441 58 Pusillin and the Elder Azj'Tordin
7461 60 The Madness Within
7462 60 The Treasure of the Shen'dralar
7463 60 Arcane Refreshment
7481 60 Elven Legends
7482 60 Elven Legends
7483 60 Libram of Rapidity
7484 60 Libram of Focus
7485 60 Libram of Protection
7488 57 Lethtendris's Web
7489 57 Lethtendris's Web
7492 57 Camp Mojache
7494 57 Feathermoon Stronghold
7498 60 Garona: A Study on Stealth and Treachery
7499 60 Codex of Defense
7500 60 The Arcanist's Cookbook
7501 60 The Light and How To Swing It
7502 60 Harnessing Shadows
7503 60 The Greatest Race of Hunters
7504 60 Holy Bologna: What the Light Won't Tell You
7505 60 Frost Shock and You
7506 60 The Emerald Dream...
7507 60 Foror's Compendium
7508 60 The Forging of Quel'Serrar
7703 60 Unfinished Gordok Business
7877 60 The Treasure of the Shen'dralar
8948 60 Anthion's Old Friend
8949 60 Falrin's Vendetta
8950 60 The Instigator's Enchantment
8967 60 The Left Piece of Lord Valthalak's Amulet
8990 60 The Right Piece of Lord Valthalak's Amulet
84555 60 Nostro's Compendium
#Druid
26 16 A Lesson to Learn
27 16 A Lesson to Learn
28 16 Trial of the Lake
29 16 Trial of the Lake
30 16 Trial of the Sea Lion
31 16 Aquatic Form
272 16 Trial of the Sea Lion
3094 1 Verdant Note
3120 1 Verdant Sigil
5061 16 Aquatic Form
5921 10 Moonglade
5922 10 Moonglade
5923 10 Heeding the Call
5924 10 Heeding the Call
5925 10 Heeding the Call
5926 10 Heeding the Call
5927 10 Heeding the Call
5928 10 Heeding the Call
5929 10 Great Bear Spirit
5930 10 Great Bear Spirit
5931 10 Back to Darnassus
5932 10 Back to Thunder Bluff
6001 10 Body and Heart
6002 10 Body and Heart
6121 14 Lessons Anew
6122 14 The Principal Source
6123 14 Gathering the Cure
6124 14 Curing the Sick
6125 14 Power over Poison
6126 14 Lessons Anew
6127 14 The Principal Source
6128 14 Gathering the Cure
6129 14 Curing the Sick
6130 14 Power over Poison
9051 52 Toxic Test
9052 52 Bloodpetal Poison
9053 52 A Better Ingredient
9063 52 Torwa Pathfinder
81924 50 Wisdom of the Guardians
92485 2 A Student of Nature
94006 10 The Great Ursera Spirit
94638 10 Strength and Mercy
94911 10 Child of Nature
94912 10 Child of Nature
94913 10 Moonglade
94914 10 Moonglade
98340 20 The Great Cat Spirit
98341 20 The Great Windborne Cat Spirit
98342 20 The Great Cat Spirit
98362 20 To Thunder Bluff
98393 20 The Great Cat Spirit
98394 20 The Great Cat Spirit
98396 20 The Great Cat Spirit
98397 20 To Darnassus
98404 20 The Great Windborne Cat Spirit
98405 20 The Great Cat Spirit
98731 20 Blessings of the Great Cat Spirit
98738 20 Blessings of the Great Windborne Cat Spirit
98739 20 Blessings of the Great Cat Spirit
#Dun Morogh
287 9 Frostmane Hold
291 10 The Reports
308 7 Distracting Jarven
310 6 Bitter Rivals
311 7 Return to Marleth
312 12 Tundra MacGrann's Stolen Stash
313 7 The Grizzled Den
314 12 Protecting the Herd
315 9 The Perfect Stout
317 6 Stocking Jetsteam
318 7 Evershine
319 8 A Favor for Evershine
320 8 Return to Bellowfiz
384 7 Beer Basted Boar Ribs
400 5 Tools for Steelgrill
403 1 Guarded Thunderbrew Barrel
412 10 Operation Recombobulation
413 10 Shimmer Stout
414 10 Stout to Kadrell
415 10 Rejold's New Brew
417 11 A Pilot's Revenge
419 10 The Lost Pilot
432 9 Those Blasted Troggs!
433 11 The Public Servant
466 22 Search for Incendicite
467 23 Stonegear's Search
2160 5 Supplies to Tannok
5541 6 Ammo for Rumbleshot
7673 1 Frost Ram Exchange
7674 1 Black Ram Exchange
7675 1 Icy Blue Mechanostrider Replacement
7676 1 White Mechanostrider Replacement
95041 10 Data Hoarders
95212 10 Never Saddle on Quality
95213 10 Stolen Blasting Powder
95214 10 Stolen Blasting Powder
95217 10 The Quarry's Smith
96390 13 Nip 'Em in the Bud
96391 15 Underground Map
96392 13 Farsen's Watch
96408 13 A Visitor to Dun Morogh
97017 40 Your First Riding Ram
97018 40 Learning to Ride
97046 40 Your First Mechanostrider
97188 40 Learning to Ride
98319 8 Secure the Mountain
98321 7 Flintfire's Shipment
98322 8 Secure the Mountain
98323 8 Secure the Mountain
98326 9 Frosthowl
98423 16 The Treaty of Understanding
99158 8 Dawn in the Mountains
99159 8 Finding Warmth
99160 8 Rime's Wrath
99161 8 Rime's Wrath
99162 8 Treacherous Cold
99207 60 Swift as the Wind
99209 60 Swift as the Wind
99210 60 An Epic Ride
99212 60 An Epic Ride
#Durotar
784 7 Vanquish the Betrayers
786 8 Thwarting Kolkar Aggression
791 7 Carry Your Weight
806 12 Dark Storms
808 9 Minshina's Skull
809 13 Ak'Zeloth
812 9 Need for a Cure
813 9 Finding the Antidote
815 8 Break a Few Eggs
816 11 Lost But Not Forgotten
817 8 Practical Prey
818 7 A Solvent Spirit
823 7 Report to Orgnil
825 8 From The Wreckage....
826 10 Zalazane
827 12 Skull Rock
828 12 Margoz
829 12 Neeru Fireblade
830 7 The Admiral's Orders
831 7 The Admiral's Orders
832 12 Burning Shadows
834 9 Winds in the Desert
835 11 Securing the Lines
837 10 Encroachment
840 12 Conscript of the Horde
842 12 Crossroads Conscription
924 14 The Demon Seed
926 14 Flawed Power Stone
2161 5 A Peon's Burden
7664 1 Ivory Raptor Replacement
7665 1 Red Raptor Replacement
96821 6 Legging It
96822 7 For Honor
96825 6 This Fruit Could Bite Back
96873 8 A Pain in the Neck
96874 10 This Is Spinal Axe
96875 10 Beasts of Thunder Ridge
96876 8 Ukor's Lost Pack
96877 12 Halikor's Hoof
96989 40 Your First Riding Raptor
97223 9 Bloodtalon Matriarch
97225 9 Forgotten Loa Idols
97279 2 Wayward Weapons
97281 11 A Simmering Storm
97282 10 Stormy Potential
99048 11 A Missing Hand
99049 11 Threat from Below
99051 11 Threat from Below
99052 11 Threat from Below
99123 8 Lost in the Shadows
99218 60 An Epic Ride
#Duskwood
5 20 Jitters' Growling Gut
55 32 Morbent Fel
56 24 The Night Watch
57 26 The Night Watch
58 30 The Night Watch
66 28 The Legend of Stalvan
67 28 The Legend of Stalvan
68 28 The Legend of Stalvan
69 28 The Legend of Stalvan
70 28 The Legend of Stalvan
72 28 The Legend of Stalvan
74 28 The Legend of Stalvan
75 28 The Legend of Stalvan
78 28 The Legend of Stalvan
79 28 The Legend of Stalvan
80 28 The Legend of Stalvan
90 25 Seasoned Wolf Kabobs
93 20 Dusky Crab Cakes
95 25 Sven's Revenge
97 28 The Legend of Stalvan
98 35 The Legend of Stalvan
101 25 The Totem of Infliction
133 27 Ghoulish Effigy
134 30 Ogre Thieves
148 24 Supplies from Darkshire
149 24 Ghost Hair Thread
154 24 Return the Comb
156 24 Gather Rot Blossoms
157 24 Deliver the Thread
158 24 Zombie Juice
159 24 Juice Delivery
160 30 Note to the Mayor
163 20 Raven Hill
164 23 Deliveries to Sven
165 25 The Hermit
173 28 Worgen in the Woods
174 25 Look To The Stars
175 25 Look To The Stars
177 25 Look To The Stars
181 30 Look To The Stars
221 29 Worgen in the Woods
222 31 Worgen in the Woods
223 31 Worgen in the Woods
225 35 The Weathered Grave
226 21 Wolves at Our Heels
227 35 Morgan Ladimore
228 35 Mor'Ladim
229 35 The Daughter Who Lived
230 25 Sven's Camp
231 35 A Daughter's Love
240 20 Return to Jitters
245 21 Eight-Legged Menaces
251 30 Translate Abercrombie's Note
252 30 Translation to Ello
253 30 Bride of the Embalmer
254 35 Digging Through the Dirt
262 25 The Shadowy Figure
265 25 The Shadowy Search Continues
266 25 Inquire at the Inn
268 25 Return to Sven
269 29 Seeking Wisdom
270 29 The Doomed Fleet
321 29 Lightforge Iron
322 29 Blessed Arm
323 28 Proving Your Worth
324 29 The Lost Ingots
325 29 Armed and Ready
337 25 An Old History Book
401 30 Wait for Sirra to Finish
453 25 Finding the Shadowy Figure
526 29 Lightforge Ingots
1372 42 Nothing But The Truth
1383 42 Nothing But The Truth
1388 42 Nothing But The Truth
1391 42 Nothing But The Truth
1395 45 Supplies for Nethergarde
79362 25 Grant's Shield
79363 27 Silvia's Sword
81730 27 Duskwood Mission I: Defeat Worgen
81731 27 Duskwood Mission II: Defeat Ogres
81732 27 Duskwood Mission III: Defeat Dragonkin
81733 27 Duskwood Mission IV: Ogre Intelligence
81734 27 Duskwood Mission V: Worgen Intelligence
81735 27 Duskwood Mission VI: Dragon Intelligence
81736 27 Duskwood Mission VII: Recover Shadowscythe
81737 27 Duskwood Mission VIII: Recover Ogre Magi text
81738 27 Duskwood Mission IX: Recover Dragon Egg
81739 27 Duskwood Mission X: Nightmare Moss
81740 27 Duskwood Mission XI: Cold Iron Ore
81741 27 Duskwood Mission XII: Dream-Touched Dragonscale
81742 27 Duskwood Mission XIII: Defeat Ylanthrius
81743 27 Duskwood Mission XIV: Defeat Vvarc'zul
81744 27 Duskwood Mission XV: Defeat Amokarok
81745 27 Duskwood Mission XVI: Rescue Kroll Mountainshade
81746 27 Duskwood Mission XVII: Rescue Alara Grovemender
81747 27 Duskwood Mission XVIII: Rescue Elenora Marshwalker
95161 22 Remember That I Love You
96137 25 Ira's Dagger
96138 30 Merrick's Bow
96139 23 The Valor Family
99267 60 An Unfortunate End
#Dustwallow Marsh
1135 30 Highperch Venom
1166 43 Overlord Mok'Morokk's Concern
1168 43 Army of the Black Dragon
1169 43 Identifying the Brood
1170 43 The Brood of Onyxia
1171 43 The Brood of Onyxia
1172 45 The Brood of Onyxia
1173 45 Challenge Overlord Mok'Morokk
1177 36 Hungry!
1201 35 Theramore Spies
1202 35 The Theramore Docks
1203 35 Jarl Needs a Blade
1204 38 Mudrock Soup and Bugs
1205 45 Deadmire
1206 35 Jarl Needs Eyes
1218 35 Soothing Spices
1219 35 The Orc Report
1220 35 Captain Vimes
1222 37 Stinky's Escape
1238 35 The Lost Report
1239 35 The Severed Head
1240 35 The Troll Witchdoctor
1251 35 The Black Shield
1252 40 Lieutenant Paval Reethe
1253 35 The Black Shield
1258 40 ... and Bugs
1259 40 Lieutenant Paval Reethe
1260 38 Morgan Stern
1261 40 Marg Speaks
1262 40 Report to Zor
1268 35 Suspicious Hoofprints
1269 37 Lieutenant Paval Reethe
1270 37 Stinky's Escape
1271 37 Feast at the Blue Recluse
1273 37 Questioning Reethe
1276 37 The Black Shield
1282 35 They Call Him Smiling Jim
1284 35 Suspicious Hoofprints
1285 38 Daelin's Men
1286 38 The Deserters
1287 38 The Deserters
1319 35 The Black Shield
1320 35 The Black Shield
1321 35 The Black Shield
1322 37 The Black Shield
1323 37 The Black Shield
6570 60 Emberstrife
6582 60 The Test of Skulls, Scryer
6583 60 The Test of Skulls, Somnus
6584 60 The Test of Skulls, Chronalis
6585 60 The Test of Skulls, Axtroz
6601 60 Ascension...
7541 45 Service to the Horde
81570 35 Jarl Needs a Blade
95194 53 Our Man in Theramore
95196 53 Watch Yer Back
95198 53 The Return of the King?
95283 53 The Missing Kor'kron
95284 53 The Elite of the Elite
95285 53 Right Place, Wrong Time
98192 43 Skin Careful, Skin Sharp
98205 44 Whelps are the Worst!
98215 44 Dragon Scales, Post Burnt Tails
98231 44 Active Ingredient
98233 42 Sword in the Slime
#Eastern Kingdoms
9321 0 Major Healing Potion
96087 60 In Demand - Plague Records
96088 0 In Demand - Titan Relics
#Eastern Plaguelands
5065 58 The Lost Tablets of Mosh'aru
5142 55 Little Pamela
5149 55 Pamela's Doll
5152 56 Auntie Marlene
5153 56 A Strange Historian
5168 56 Heroes of Darrowshire
5181 57 Villains of Darrowshire
5206 60 Marauders of Darrowshire
5210 56 Brother Carlin
5211 55 Defenders of Darrowshire
5241 56 Uncle Carlin
5246 56 Fragments of the Past
5247 57 Fragments of the Past
5248 58 Tormented By the Past
5264 60 Lord Maxwell Tyrosus
5265 60 The Argent Hold
5281 60 The Restless Souls
5464 60 Menethil's Gift
5503 55 Argent Dawn Commission
5508 55 Corruptor's Scourgestones
5509 55 Invader's Scourgestones
5510 55 Minion's Scourgestones
5513 60 Mantles of the Dawn
5517 60 Chromatic Mantle of the Dawn
5542 56 Demon Dogs
5543 56 Blood Tinged Skies
5544 56 Carrion Grubbage
5601 55 Sister Pamela
5721 60 The Battle of Darrowshire
5742 56 Redemption
5781 57 Of Forgotten Memories
5845 58 Of Lost Honor
5846 58 Of Love and Family
5941 60 Return to Chromie
5942 60 Hidden Treasures
6021 55 Zaeldarr the Outcast
6022 58 To Kill With Purpose
6024 60 Hameya's Plea
6026 58 That's Asking A Lot
6041 58 When Smokey Sings, I Get Violent
6042 58 Un-Life's Little Annoyances
6133 60 The Ranger Lord's Behest
6135 60 Duskwing, Oh How I Hate Thee...
6136 60 The Corpulent One
6144 60 The Call to Command
6145 60 The Crimson Courier
6146 60 Nathanos' Ruse
6147 60 Return to Nathanos
6148 60 The Scarlet Oracle, Demetria
6164 55 Augustus' Receipt Book
6185 60 The Eastern Plagues
6187 60 Order Must Be Restored
7790 57 River Ends
8152 57 Rapid Escape
8929 60 In Search of Anthion
8930 60 In Search of Anthion
8946 60 Proof of Life
8947 60 Anthion's Strange Request
9121 60 The Dread Citadel - Naxxramas
9122 60 The Dread Citadel - Naxxramas
9123 60 The Dread Citadel - Naxxramas
9124 60 Cryptstalker Armor Doesn't Make Itself...
9125 60 Crypt Fiend Parts
9126 60 Bonescythe Digs
9127 60 Bone Fragments
9128 60 The Elemental Equation
9129 60 Core of Elements
9131 60 Binding the Dreadnaught
9132 60 Dark Iron Scraps
9136 60 Savage Flora
9137 60 Savage Fronds
9141 60 They Call Me "The Rooster"
9142 60 Craftsman's Writ
9165 60 Writ of Safe Passage
9178 60 Craftsman's Writ - Dense Weightstone
9179 60 Craftsman's Writ - Imperial Plate Chest
9181 60 Craftsman's Writ - Volcanic Hammer
9182 60 Craftsman's Writ - Huge Thorium Battleaxe
9183 60 Craftsman's Writ - Radiant Circlet
9184 60 Craftsman's Writ - Wicked Leather Headband
9185 60 Craftsman's Writ - Rugged Armor Kit
9186 60 Craftsman's Writ - Wicked Leather Belt
9187 60 Craftsman's Writ - Runic Leather Pants
9188 60 Craftsman's Writ - Brightcloth Pants
9190 60 Craftsman's Writ - Runecloth Boots
9191 60 Craftsman's Writ - Runecloth Bag
9194 60 Craftsman's Writ - Runecloth Robe
9195 60 Craftsman's Writ - Goblin Sapper Charge
9196 60 Craftsman's Writ - Thorium Grenade
9197 60 Craftsman's Writ - Gnomish Battle Chicken
9198 60 Craftsman's Writ - Thorium Tube
9200 60 Craftsman's Writ - Major Mana Potion
9201 60 Craftsman's Writ - Greater Arcane Protection Potion
9202 60 Craftsman's Writ - Major Healing Potion
9203 60 Craftsman's Writ - Flask of Petrification
9204 60 Craftsman's Writ - Stonescale Eel
9205 60 Craftsman's Writ - Plated Armorfish
9206 60 Craftsman's Writ - Lightning Eel
9211 60 The Ice Guard
9213 60 The Shadow Guard
9221 60 Superior Armaments of Battle - Friend of the Dawn
9222 60 Epic Armaments of Battle - Friend of the Dawn
9223 60 Superior Armaments of Battle - Honored Amongst the Dawn
9224 60 Epic Armaments of Battle - Honored Amongst the Dawn
9225 60 Epic Armaments of Battle - Revered Amongst the Dawn
9226 60 Superior Armaments of Battle - Revered Amongst the Dawn
9227 60 Superior Armaments of Battle - Exalted Amongst the Dawn
9228 60 Epic Armaments of Battle - Exalted Amongst the Dawn
9664 60 Establishing New Outposts
9665 60 Bolstering Our Defenses
97987 57 Stormwind's High Order
97988 57 Orgrimmar's Windshapers
#Elwynn Forest
11 10 Riverpaw Gnoll Bounty
16 1 Give Gerard a Drink
35 10 Further Concerns
37 10 Find the Lost Guards
39 10 Deliver Thomas' Report
40 10 A Fishy Peril
45 10 Discover Rolf's Fate
46 10 Bounty on Murlocs
47 7 Gold Dust Exchange
52 10 Protect the Frontier
59 10 Cloth and Leather Armor
60 7 Kobold Candles
61 7 Shipment to Stormwind
62 7 The Fargodeep Mine
71 10 Report to Thomas
76 10 The Jasperlode Mine
83 9 Red Linen Goods
84 6 Back to Billy
85 6 Lost Necklace
86 6 Pie for Billy
87 8 Goldtooth
88 9 Princess Must Die!
106 6 Young Lovers
107 6 Note to William
109 10 Report to Gryan Stoutmantle
111 6 Speak with Gramma
112 7 Collecting Kelp
114 7 The Escape
123 10 The Collector
147 10 Manhunt
176 11 WANTED: "Hogger"
239 10 Westbrook Garrison Needs Help!
2158 5 Rest and Relaxation
5545 9 A Bundle of Trouble
7677 1 White Stallion Exchange
7678 1 Palomino Exchange
91723 10 Delicate Instruments
91724 10 Delicate Instruments
91725 10 Stolen Enchanting Supplies
91732 7 Good Steel
91733 10 Downstream
91736 1 Applejack Still
91738 10 An Apple Treat
91740 11 Croaky's Head
91741 2 Nibbled-On Book
91743 2 Rascally Rodents
91745 3 Mining Consultant
91746 12 Elmpaw's Head
91751 7 Rough Wolf Pelts
91752 3 The Big Picture
91753 7 An Enchanting Lesson
91758 4 Follow That Kobold!
91772 4 Shhh! We're Hunting Kobolds
91775 6 Book Return
91777 7 Rare Books
92124 2 Book Inventory
97045 40 Your First Horse
97170 40 Learning to Ride
99127 7 A Net Disaster
99128 7 Slimy Menace
99129 7 A Man About a Murloc
99130 7 An Enticing Offer
99131 7 Baited for Success
99143 7 Bottles and Baubles
99206 60 Swift as the Wind
99213 60 An Epic Ride
#Engineering
1559 37 Flash Bomb Recipe
3526 47 Goblin Engineering
3629 47 Goblin Engineering
3630 47 Gnome Engineering
3632 47 Gnome Engineering
3633 47 Goblin Engineering
3634 47 Gnome Engineering
3635 47 Gnome Engineering
3637 47 Gnome Engineering
3638 47 The Pledge of Secrecy
3639 47 Show Your Work
3640 47 The Pledge of Secrecy
3641 47 Show Your Work
3642 47 The Pledge of Secrecy
3643 47 Show Your Work
3644 47 Membership Card Renewal
3645 47 Membership Card Renewal
3646 47 Membership Card Renewal
3647 47 Membership Card Renewal
4181 47 Goblin Engineering
#Epic
8446 60 Shrouded in Nightmare
8447 60 Waking Legends
#Excavation Site: Wetlands
95646 31 Horrors in the Highland
95647 31 Lost in the Thicket Things
95663 31 Dragonmaw Rumors
95664 31 Elder Knowledge
95682 31 Open the Maw
95697 31 Changing Tastes
95737 31 Seeking Caitlin
95772 31 Songblade Search
95795 31 Fallen in the Fen
95809 31 Heartwoven
95810 31 Lost Relic Carry
98815 28 Highland Hides
98823 31 Earthen Echo
98824 31 Prehistoric Prism
#Feathermoon Stronghold
3788 50 Jonespyre's Request
3791 50 The Mystery of Morrowgrain
3792 55 Morrowgrain to Feathermoon Stronghold
#Felwood
939 54 Flute of Xavaric
996 55 Corrupted Windblossom
998 55 Corrupted Windblossom
1514 55 Corrupted Windblossom
2523 55 Corrupted Songflower
2878 55 Corrupted Songflower
3363 55 Corrupted Songflower
4101 55 Cleansing Felwood
4102 55 Cleansing Felwood
4103 55 Salve via Hunting
4104 55 Salve via Mining
4105 55 Salve via Gathering
4106 55 Salve via Skinning
4107 55 Salve via Disenchanting
4108 55 Salve via Hunting
4109 55 Salve via Mining
4110 55 Salve via Gathering
4111 55 Salve via Skinning
4112 55 Salve via Disenchanting
4113 55 Corrupted Songflower
4114 55 Corrupted Songflower
4115 55 Corrupted Windblossom
4116 55 Corrupted Songflower
4117 55 Corrupted Whipper Root
4118 55 Corrupted Songflower
4119 55 Corrupted Night Dragon
4221 55 Corrupted Windblossom
4222 55 Corrupted Windblossom
4261 56 Ancient Spirit
4343 55 Corrupted Windblossom
4401 55 Corrupted Songflower
4403 55 Corrupted Windblossom
4421 54 The Corruption of the Jadefire
4441 54 Felbound Ancients
4442 54 Purified!
4443 55 Corrupted Whipper Root
4444 55 Corrupted Whipper Root
4445 55 Corrupted Whipper Root
4446 55 Corrupted Whipper Root
4447 55 Corrupted Night Dragon
4448 55 Corrupted Night Dragon
4461 55 Corrupted Whipper Root
4462 55 Corrupted Night Dragon
4464 55 Corrupted Songflower
4465 55 Corrupted Songflower
4466 55 Corrupted Windblossom
4467 55 Corrupted Windblossom
4505 54 Well of Corruption
4506 54 Corrupted Sabers
4521 56 Wild Guardians
4721 59 Wild Guardians
4741 58 Wild Guardians
4906 54 Further Corruption
5155 51 Forces of Jaedenar
5156 54 Verifying the Corruption
5157 52 Collection of the Corrupt Water
5158 52 Seeking Spiritual Aid
5159 54 Cleansed Water Returns to Felwood
5165 55 Dousing the Flames of Protection
5202 55 A Strange Red Key
5203 55 Rescue From Jaedenar
5204 57 Retribution of the Light
5242 58 A Final Blow
5249 56 To Winterspring!
5385 57 The Remains of Trey Lightforge
5882 55 Salve via Hunting
5883 55 Salve via Mining
5884 55 Salve via Gathering
5885 55 Salve via Skinning
5886 55 Salve via Disenchanting
5887 55 Salve via Hunting
5888 55 Salve via Mining
5889 55 Salve via Gathering
5890 55 Salve via Skinning
5891 55 Salve via Disenchanting
6162 51 A Husband's Last Battle
8460 48 Timbermaw Ally
8462 55 Speak to Nafien
8465 55 Speak to Salfa
8466 55 Feathers for Grazle
8470 55 Deadwood Ritual Totem
86577 55 A Sampling of Putrescence
86611 55 Stag Lord's Bauble
86612 55 Stag Lord's Bauble
#Feralas
2766 45 Find OOX-22/FE!
2767 45 Rescue OOX-22/FE!
2821 46 The Mark of Quality
2822 46 The Mark of Quality
2844 49 The Giant Guardian
2845 49 Wandering Shay
2862 42 War on the Woodpaw
2863 43 Alpha Strike
2866 43 The Ruins of Solarsal
2867 43 Return to Feathermoon Stronghold
2869 43 Against the Hatecrest
2870 45 Against Lord Shalzaru
2871 45 Delivering the Relic
2879 50 The Stave of Equinex
2902 43 Woodpaw Investigation
2903 43 The Battle Plans
2939 47 In Search of Knowledge
2940 47 Feralas: A History
2941 48 The Borrower
2942 50 The Morrow Stone
2943 48 Return to Troyas
2944 48 The Super Snapper FX
2969 47 Freedom for All Creatures
2970 47 Doling Justice
2972 47 Doling Justice
2973 45 A New Cloak's Sheen
2974 45 A Grim Discovery
2975 43 The Ogres of Feralas
2976 45 A Grim Discovery
2978 43 The Gordunni Scroll
2979 46 Dark Ceremony
2980 44 The Ogres of Feralas
2982 44 The High Wilderness
2987 43 Gordunni Cobalt
3002 47 The Gordunni Orb
3062 50 Dark Heart
3063 50 Vengeance on the Northspring
3121 45 A Strange Request
3122 45 Return to Witch Doctor Uzer'i
3123 47 Testing the Vessel
3124 47 Hippogryph Muisek
3125 45 Faerie Dragon Muisek
3126 50 Treant Muisek
3127 50 Mountain Giant Muisek
3128 50 Natural Materials
3129 50 Weapons of Spirit
3130 43 Against the Hatecrest
3445 51 The Sunken Temple
3567 25 To the Top
3841 47 An Orphan Looking For a Home
3842 47 A Short Incubation
3843 47 The Newest Member of the Family
4041 52 The Videre Elixir
4120 52 The Strength of Corruption
4124 43 The Missing Courier
4125 43 The Missing Courier
4127 44 Boat Wreckage
4129 44 The Knife Revealed
4130 44 Psychometric Reading
4131 44 The Woodpaw Gnolls
4135 46 The Writhing Deep
4265 46 Freed from the Hive
4266 46 A Hero's Welcome
4267 46 Rise of the Silithid
4281 44 Thalanaar Delivery
4297 47 Food for Baby
4298 48 Becoming a Parent
7003 48 Zapped Giants
7721 48 Fuel for the Zapping
7725 55 Again With the Zapped Giants
7726 55 Refuel for the Zapping
7730 45 Zukk'ash Infestation
7731 47 Stinglasher
7732 48 Zukk'ash Report
7733 48 Improved Quality
7734 48 Improved Quality
7735 48 Pristine Yeti Hide
7738 48 Perfect Yeti Hide
81855 52 Feralas Mission I: Defeat Children of Cenarius
81856 52 Feralas Mission II: Defeat Harpies
81857 52 Feralas Mission III: Defeat Dragonkin
81858 52 Feralas Mission IV: Dragon Intelligence
81859 52 Feralas Mission V: Cenarion Intelligence
81860 52 Feralas Mission VI: Harpy Intelligence
81861 52 Feralas Mission VII: Recover Moonglow Dragonegg
81863 52 Feralas Mission VIII: Recover Keeper's Notes
81864 52 Feralas Mission IX: Recover Harpy Screed
81865 52 Feralas Mission X: Moonroot
81866 52 Feralas Mission XI: Greater Moonstone
81867 52 Feralas Mission XII: Greater Moondragon Scales
81868 52 Feralas Mission XIII: Defeat Tyrannikus
81870 52 Feralas Mission XIV: Defeat Alondrius
81871 52 Feralas Mission XV: Defeat Slirena
81872 52 Feralas Mission XVI: Rescue Mellias Earthtender
81873 52 Feralas Mission XVII: Rescue Nerene Brooksinger
81874 52 Feralas Mission XVIII: Rescue Jamniss Treemender
92858 43 WANTED: Ohk'zi
92878 43 Lost for Words
95599 42 The Old Key
#First Aid
6622 45 Triage
6623 45 Horde Trauma
6624 45 Triage
6625 45 Alliance Trauma
#Fishing
1579 12 Gaffer Jacks
1580 12 Electropellers
6607 45 Nat Pagle, Angler Extreme
6608 45 You Too Good.
6609 45 I Got Nothin' Left!
8193 0 Master Angler
8194 0 Apprentice Angler
8221 0 Rare Fish - Keefer's Angelfish
8224 0 Rare Fish - Dezian Queenfish
8225 0 Rare Fish - Brownell's Blue Striped Racer
8228 60 Could I get a Fishing Flier?
8229 60 Could I get a Fishing Flier?
97066 60 Tip the Scales - Brownell's Blue Striped Racer
97067 60 Tip the Scales - Dezian Queenfish
#Gadgetzan
96912 60 Field of Honor: Week 1
#Gnomeregan
2841 35 Rig Wars
2842 35 Chief Engineer Scooty
2843 35 Gnomer-gooooone!
2904 30 A Fine Mess
2922 26 Save Techbot's Brain!
2923 26 Tinkmaster Overspark
2924 30 Essential Artificials
2925 30 Klockmort's Essentials
2926 27 Gnogaine
2927 27 The Day After
2928 30 Gyrodrillmatic Excavationators
2929 35 The Grand Betrayal
2930 30 Data Rescue
2931 28 Castpipe's Task
2945 34 Grime-Encrusted Ring
2947 34 Return of the Ring
2949 34 Return of the Ring
2951 30 The Sparklematic 5200!
2952 30 The Sparklematic 5200!
2953 30 More Sparklematic Action
2962 30 The Only Cure is More Green Glow
4601 30 The Sparklematic 5200!
4602 30 The Sparklematic 5200!
4603 30 More Sparklematic Action
4604 30 More Sparklematic Action
4605 30 The Sparklematic 5200!
4606 30 The Sparklematic 5200!
80324 40 The Mad King
80325 40 The Mad King
#Herbalism
866 16 Root Samples
#Hillsbrad Foothills
494 20 Time To Strike
496 22 Elixir of Suffering
498 22 The Rescue
499 22 Elixir of Suffering
501 24 Elixir of Pain
502 24 Elixir of Pain
503 36 Gol'dir
506 36 Blackmoore's Legacy
507 42 Lord Aliden Perenolde
508 40 Taretha's Gift
509 28 Elixir of Agony
513 28 Elixir of Agony
515 30 Elixir of Agony
517 30 Elixir of Agony
518 39 The Crown of Will
519 41 The Crown of Will
520 43 The Crown of Will
521 43 The Crown of Will
524 30 Elixir of Agony
527 24 Battle of Hillsbrad
528 25 Battle of Hillsbrad
529 26 Battle of Hillsbrad
532 26 Battle of Hillsbrad
533 34 Infiltration
536 30 Down the Coast
539 28 Battle of Hillsbrad
541 30 Battle of Hillsbrad
544 33 Prison Break In
546 25 Souvenirs of Death
547 30 Humbert's Sword
549 22 WANTED: Syndicate Personnel
550 32 Battle of Hillsbrad
552 33 Helcular's Revenge
553 33 Helcular's Revenge
555 31 Soothing Turtle Bisque
556 33 Stone Tokens
557 33 Bracers of Binding
559 32 Farren's Proof
560 32 Farren's Proof
561 32 Farren's Proof
562 32 Stormwind Ho!
563 32 Reassignment
564 34 Costly Menace
565 34 Bartolo's Yeti Fur Cloak
566 40 WANTED: Baron Vardus
567 28 Dangerous!
657 36 Hints of a New Plague?
658 36 Hints of a New Plague?
659 33 Hints of a New Plague?
660 37 Hints of a New Plague?
661 37 Hints of a New Plague?
676 32 The Hammer May Fall
98059 27 Hillsbrad's Hoard
98071 27 Brewer's Trade
98094 25 Scout Support
98095 25 Valuable Vantages
99326 40 Your First Horse
#Hunter
3082 1 Etched Tablet
3087 1 Etched Parchment
3092 1 Etched Note
3108 1 Etched Rune
3117 1 Etched Sigil
6061 10 Taming the Beast
6062 10 Taming the Beast
6063 10 Taming the Beast
6064 10 Taming the Beast
6065 10 The Hunter's Path
6066 10 The Hunter's Path
6067 10 The Hunter's Path
6068 10 The Hunter's Path
6069 10 The Hunter's Path
6070 10 The Hunter's Path
6071 10 The Hunter's Path
6072 10 The Hunter's Path
6073 10 The Hunter's Path
6074 10 The Hunter's Path
6075 10 The Hunter's Path
6076 10 The Hunter's Path
6081 10 Training the Beast
6082 10 Taming the Beast
6083 10 Taming the Beast
6084 10 Taming the Beast
6085 10 Taming the Beast
6086 10 Training the Beast
6087 10 Taming the Beast
6088 10 Taming the Beast
6089 10 Training the Beast
6101 10 Taming the Beast
6102 10 Taming the Beast
6103 10 Training the Beast
6721 10 The Hunter's Path
6722 10 The Hunter's Path
7632 60 The Ancient Leaf
7633 60 An Introduction
7634 60 Ancient Sinew Wrapped Lamina
7635 60 A Proper String
7636 60 Stave of the Ancients
8151 52 The Hunter's Charm
8153 52 Courser Antlers
8231 52 Wavethrashing
8232 52 The Green Drake
92482 2 The Way of the Hunter
94007 10 Taming the Beast
94013 10 Taming the Beast
94050 10 Training the Beast
94792 10 Taming the Beast
94793 10 Training the Beast
94863 10 Taming the Beast
94864 10 Taming the Beast
94978 10 Taming the Beast
94979 10 Taming the Beast
#Invasion
9085 60 Shadows of Doom
9094 60 Argent Dawn Gloves
9153 60 Under the Shadow
9154 0 Light's Hope Chapel
9247 60 The Keeper's Call
9260 6 Investigate the Scourge of Stormwind
9261 10 Investigate the Scourge of Ironforge
9262 10 Investigate the Scourge of Darnassus
9263 10 Investigate the Scourge of Orgrimmar
9264 10 Investigate the Scourge of Thunder Bluff
9265 8 Investigate the Scourge of the Undercity
9292 60 Cracked Necrotic Crystal
9295 60 Letter from the Front
9299 60 Note from the Front
9300 60 Page from the Front
9301 60 Envelope from the Front
9302 60 Missive from the Front
9304 60 Document from the Front
9310 60 Faint Necrotic Crystal
9317 60 Consecrated Sharpening Stones
9318 0 Blessed Wizard Oil
9320 60 Major Mana Potion
9333 60 Argent Dawn Gloves
9334 0 Blessed Wizard Oil
9335 0 Consecrated Sharpening Stones
9336 0 Major Healing Potion
9337 0 Major Mana Potion
9341 0 Tabard of the Argent Dawn
9343 0 Tabard of the Argent Dawn
98471 35 Message from the Supreme Magister
#Ironforge
637 30 Sully Balloo's Letter
683 30 Sara Balloo's Plea
686 30 A King's Tribute
689 31 A King's Tribute
700 31 A King's Tribute
707 37 Ironband Wants You!
1019 55 The New Frontier
1453 33 Reclaimers' Business in Desolace
2039 15 Find Bingles
2041 15 Speak with Shoni
2439 47 The Platinum Discs
2946 50 Seeing What Happens
2948 35 Gnome Improvement
2963 50 Portents of Uldum
2964 50 A Future Task
2977 50 Return to Ironforge
3201 48 At Last!
3371 55 Dwarven Justice
3448 52 Passing the Burden
3449 52 Arcane Runes
3450 52 An Easy Pickup
3451 52 Signal for Pickup
3461 52 Return to Tymor
3483 52 Signal for Pickup
3701 54 The Smoldering Ruins of Thaurissan
3702 54 The Smoldering Ruins of Thaurissan
3790 50 Assisting Arch Druid Staghelm
4512 52 A Little Slime Goes a Long Way
4513 54 A Little Slime Goes a Long Way
5090 50 A Call to Arms: The Plaguelands!
7342 60 Arrows Are For Sissies
7802 60 A Donation of Wool
7803 60 A Donation of Silk
7804 60 A Donation of Mageweave
7805 60 A Donation of Runecloth
7806 60 Additional Runecloth
7807 60 A Donation of Wool
7808 60 A Donation of Silk
7809 60 A Donation of Mageweave
7811 60 A Donation of Runecloth
7812 60 Additional Runecloth
7905 60 The Darkmoon Faire
8275 55 Taking Back Silithus
8371 60 Concerted Efforts
8385 60 Concerted Efforts
8905 60 An Earnest Proposition
8906 60 An Earnest Proposition
8907 60 An Earnest Proposition
8908 60 An Earnest Proposition
8909 60 An Earnest Proposition
8910 60 An Earnest Proposition
8911 60 An Earnest Proposition
8912 60 An Earnest Proposition
8926 60 Just Compensation
8931 60 Just Compensation
8932 60 Just Compensation
8933 60 Just Compensation
8934 60 Just Compensation
8935 60 Just Compensation
8936 60 Just Compensation
8937 60 Just Compensation
8951 60 Anthion's Parting Words
8952 60 Anthion's Parting Words
8953 60 Anthion's Parting Words
8954 60 Anthion's Parting Words
8955 60 Anthion's Parting Words
8956 60 Anthion's Parting Words
8958 60 Anthion's Parting Words
8959 60 Anthion's Parting Words
8977 60 Return to Deliana
8997 60 Back to the Beginning
8999 60 Saving the Best for Last
9000 60 Saving the Best for Last
9001 60 Saving the Best for Last
9002 60 Saving the Best for Last
9003 60 Saving the Best for Last
9004 60 Saving the Best for Last
9005 60 Saving the Best for Last
9006 60 Saving the Best for Last
84147 60 An Earnest Proposition
84148 60 An Earnest Proposition
84149 60 An Earnest Proposition
84150 60 An Earnest Proposition
84151 60 An Earnest Proposition
84152 60 An Earnest Proposition
84153 60 An Earnest Proposition
84154 60 An Earnest Proposition
84163 60 Just Compensation
84164 60 Just Compensation
84165 60 Just Compensation
84166 60 Just Compensation
84167 60 Just Compensation
84168 60 Just Compensation
84169 60 Just Compensation
84170 60 Just Compensation
84179 60 Anthion's Parting Words
84180 60 Anthion's Parting Words
84181 60 Anthion's Parting Words
84182 60 Anthion's Parting Words
84183 60 Anthion's Parting Words
84184 60 Anthion's Parting Words
84185 60 Anthion's Parting Words
84186 60 Anthion's Parting Words
84195 60 Saving the Best for Last
84196 60 Saving the Best for Last
84197 60 Saving the Best for Last
84198 60 Saving the Best for Last
84199 60 Saving the Best for Last
84200 60 Saving the Best for Last
84201 60 Saving the Best for Last
84202 60 Saving the Best for Last
95799 40 Findings for the Explorer's League
95817 60 Rotgath Stonebeard
95818 60 A Quick Craft
97263 2 Your Package Has Arrived
97447 60 An Earnest Proposition
97448 60 Just Compensation
97449 60 Anthion's Parting Words
97450 60 Saving the Best for Last
98300 34 Word to Ironforge
98313 32 For Further Study
#Krol'dok Stronghold
94968 45 Eye of Mugg
94969 42 Krol'dok No More!
94972 44 Tome of Twilight
94973 41 Krol'dok Moulding
94974 41 Key Ingredients
94975 42 A Token of Vengeance
94980 41 Krol'dok Moulding
94981 41 Key Ingredients
94982 45 Eye of Mugg
94983 42 Twilight Mementos
94984 44 Tome of Twilight
94997 42 Lingering Essence
94998 42 Curios of Curiosity
95056 42 Krol'dok No More!
96771 45 Vengeance of the Highborne
#Land's End Beach
84135 60 Beach Bot
#Leatherworking
1582 18 Moonglow Vest
2847 45 Wild Leather Armor
2848 45 Wild Leather Shoulders
2849 45 Wild Leather Vest
2850 45 Wild Leather Helmet
2851 45 Wild Leather Boots
2852 45 Wild Leather Leggings
2853 45 Master of the Wild Leather
2854 45 Wild Leather Armor
2855 45 Wild Leather Shoulders
2856 45 Wild Leather Vest
2857 45 Wild Leather Helmet
2858 48 Wild Leather Boots
2859 45 Wild Leather Leggings
2860 45 Master of the Wild Leather
5141 55 Dragonscale Leatherworking
5143 55 Tribal Leatherworking
5144 55 Elemental Leatherworking
5145 55 Dragonscale Leatherworking
5146 55 Elemental Leatherworking
5148 55 Tribal Leatherworking
82656 45 Wild Leather Vest
82657 45 Wild Leather Vest
#Legendary
7785 60 Examine the Vessel
7786 60 Thunderaan the Windseeker
7787 60 Rise, Thunderfury!
9250 60 Frame of Atiesh
9251 60 Atiesh, the Befouled Greatstaff
9257 60 Atiesh, Greatstaff of the Guardian
9269 60 Atiesh, Greatstaff of the Guardian
9270 60 Atiesh, Greatstaff of the Guardian
9271 60 Atiesh, Greatstaff of the Guardian
#Loch Modan
161 18 A Dark Threat Looms
199 18 A Dark Threat Looms
217 17 In Defense of the King's Lands
224 12 In Defense of the King's Lands
237 15 In Defense of the King's Lands
250 18 A Dark Threat Looms
255 19 Mercenaries
256 22 WANTED: Chok'sul
257 16 A Hunter's Boast
258 17 A Hunter's Challenge
263 15 In Defense of the King's Lands
267 12 The Trogg Threat
271 20 Vyrin's Revenge
273 15 Resupplying the Excavation
274 18 A Dark Threat Looms
278 18 A Dark Threat Looms
280 18 A Dark Threat Looms
283 20 A Dark Threat Looms
297 18 Gathering Idols
298 15 Excavation Progress Report
301 15 Report to Ironforge
302 15 Powder to Ironband
307 15 Filthy Paws
309 15 Protecting the Shipment
385 15 Crocolisk Hunting
416 11 Rat Catching
418 11 Thelsamar Blood Sausages
436 18 Ironband's Excavation
454 15 After the Ambush
531 20 Vyrin's Revenge
1338 14 Stormpike's Order
1339 15 Mountaineer Stormpike's Task
2038 15 Bingles' Missing Supplies
2500 39 Badlands Reagent Run
2501 44 Badlands Reagent Run II
3182 48 Proof of Deed
6387 10 Honor Students
6388 10 Gryth Thurden
6391 10 Ride to Ironforge
6392 10 Return to Brock
86585 17 Banner of the Fallen
86613 18 Excavation Tools
86614 20 Silver of the Waves
86667 10 Snowbound
86758 16 Twisting the Knife
86776 30 Ingredients for the Forge
#Lunar Festival
8619 60 Morndeep the Elder
8635 60 Splitrock the Elder
8636 60 Rumblerock the Elder
8642 60 Silvervein the Elder
8643 60 Highpeak the Elder
8644 60 Stonefort the Elder
8645 60 Obsidian the Elder
8646 60 Hammershout the Elder
8647 60 Bellowrage the Elder
8648 60 Darkcore the Elder
8649 60 Stormbrow the Elder
8650 60 Snowcrown the Elder
8651 60 Ironband the Elder
8652 60 Graveborn the Elder
8653 60 Goldwell the Elder
8654 60 Primestone the Elder
8670 60 Runetotem the Elder
8671 60 Ragetotem the Elder
8672 60 Stonespire the Elder
8673 60 Bloodhoof the Elder
8674 60 Winterhoof the Elder
8675 60 Skychaser the Elder
8676 60 Wildmane the Elder
8677 60 Darkhorn the Elder
8678 60 Proudhorn the Elder
8679 60 Grimtotem the Elder
8680 60 Windtotem the Elder
8681 60 Thunderhorn the Elder
8682 60 Skyseer the Elder
8683 60 Dawnstrider the Elder
8684 60 Dreamseer the Elder
8685 60 Mistwalker the Elder
8686 60 High Mountain the Elder
8688 60 Windrun the Elder
8713 60 Starsong the Elder
8714 60 Moonstrike the Elder
8715 60 Bladeleaf the Elder
8716 60 Starglade the Elder
8717 60 Moonwarden the Elder
8718 60 Bladeswift the Elder
8719 60 Bladesing the Elder
8720 60 Skygleam the Elder
8721 60 Starweave the Elder
8722 60 Meadowrun the Elder
8723 60 Nightwind the Elder
8724 60 Morningdew the Elder
8725 60 Riversong the Elder
8726 60 Brightspear the Elder
8727 60 Farwhisper the Elder
8862 60 Elune's Candle
8863 50 Festival Dumplings
8864 60 Festive Lunar Dresses
8865 60 Festive Lunar Pant Suits
8866 60 Bronzebeard the Elder
8867 60 Lunar Fireworks
8868 60 Elune's Blessing
8870 60 The Lunar Festival
8871 60 The Lunar Festival
8872 60 The Lunar Festival
8873 60 The Lunar Festival
8874 60 The Lunar Festival
8875 60 The Lunar Festival
8876 60 Small Rockets
8877 60 Firework Launcher
8878 60 Festive Recipes
8879 60 Large Rockets
8880 60 Cluster Rockets
8881 60 Large Cluster Rockets
8882 60 Cluster Launcher
8883 60 Valadar Starsong
98977 60 Mossheart the Elder
98983 60 Frostleaf the Elder
#Mage
1860 10 Speak with Jennea
1861 10 Mirror Lake
1879 10 Speak with Bink
1880 10 Mage-tastic Gizmonitor
1881 10 Speak with Anastasia
1882 10 The Balnir Farmstead
1883 10 Speak with Un'thuwa
1884 10 Ju-Ju Heaps
1919 15 Report to Jennea
1920 16 Investigate the Blue Recluse
1921 15 Gathering Materials
1938 28 Ur's Treatise on Shadow Magic
1939 26 High Sorcerer Andromath
1940 26 Pristine Spider Silk
1941 15 Manaweave Robe
1942 26 Astral Knot Garment
1943 26 Speak with Deino
1944 26 Waters of Xavian
1945 26 Laughing Sisters
1946 26 Nether-lace Garment
1947 38 Journey to the Marsh
1948 40 Items of Power
1949 38 Hidden Secrets
1950 30 Get the Scoop
1951 40 Rituals of Power
1952 40 Mage's Wand
1953 40 Return to the Marsh
1954 40 The Infernal Orb
1955 40 The Exorcism
1956 40 Power in Uldaman
1957 40 Mana Surges
1958 40 Celestial Power
1959 15 Report to Anastasia
1960 16 Investigate the Alchemist Shop
1961 15 Gathering Materials
1962 15 Spellfire Robes
3086 1 Glyphic Tablet
3098 1 Glyphic Scroll
3104 1 Glyphic Letter
3114 1 Glyphic Memorandum
8250 52 Magecraft
8251 52 Magic Dust
8252 52 The Siren's Coral
8253 52 Destroy Morphaz
9362 60 Warlord Krellian
9364 60 Fragmented Magic
82084 45 A Lesson in Literacy
92481 2 A Student of the Arcane
93791 10 Speak with Belann
93797 10 Boughs in the Wind
97286 20 Research Access
98576 1 Glyphic Parchment
#Maraudon
7028 47 Twisted Evils
7029 47 Vyletongue Corruption
7041 47 Vyletongue Corruption
7044 49 Legends of Maraudon
7046 49 The Scepter of Celebras
7064 51 Corruption of Earth and Seed
7065 51 Corruption of Earth and Seed
7066 51 Seed of Life
7067 48 The Pariah's Instructions
7068 42 Shadowshard Fragments
7070 42 Shadowshard Fragments
93404 49 Rot and Regret
96776 51 An'she's Radiance
#Midsummer
9319 60 A Light in Dark Places
9322 60 Wild Fires in Kalimdor
9323 60 Wild Fires in the Eastern Kingdoms
9324 60 Stealing Orgrimmar's Flame
9325 60 Stealing Thunder Bluff's Flame
9326 60 Stealing the Undercity's Flame
9330 60 Stealing Stormwind's Flame
9331 60 Stealing Ironforge's Flame
9332 60 Stealing Darnassus's Flame
9339 60 A Thief's Reward
9365 60 A Thief's Reward
9367 60 The Festival of Fire
9368 60 The Festival of Fire
9386 60 A Light in Dark Places
9388 25 Flickering Flames in Kalimdor
9389 25 Flickering Flames in the Eastern Kingdoms
#Molten Core
6642 60 Favor Amongst the Brotherhood, Dark Iron Ore
6643 60 Favor Amongst the Brotherhood, Fiery Core
6644 60 Favor Amongst the Brotherhood, Lava Core
6645 60 Favor Amongst the Brotherhood, Core Leather
6646 60 Favor Amongst the Brotherhood, Blood of the Mountain
7848 60 Attunement to the Core
8578 60 Scrying Goggles? No Problem!
#Moonglade
1124 55 Wasteland
1185 57 Under the Chitin Was...
5526 60 Shards of the Felvine
5527 60 A Reliquary of Purity
6845 57 Uncovering Past Secrets
8735 60 The Nightmare's Corruption
8736 60 The Nightmare Manifests
8741 60 The Champion Returns
#Mount Hyjal
90647 57 The Staff of the Mountain
90702 58 Disturbed Grave
90854 57 Leather for Inclement Weather
90865 58 Eyes of the Watchers
91564 57 Itching for a Fixing
91688 59 To the Summit of Eternity
91697 57 Meet the Elders
91698 58 Barkskin Breakout
91755 56 Leaves to Ligatures
91794 59 Flags of Our Forebears
91881 57 The Western Post
91883 59 Spear of the Skylord
91923 57 Celastrus the Bitter
92009 56 Crate Expectations
92014 57 Fox Hole
92015 56 Area Denial Skunks
92016 60 Rootwork
92017 59 Cleansing Winds
92064 56 Tree Free
92094 57 Rocket Gnomes
92100 58 Anywhere But Here
92101 58 Lifted by Legacy
92102 58 Praise
92169 59 Paying Back the Pact
92171 58 Taking to New Heights
92189 57 Back to the Grind
92328 56 Siegecraft
92329 60 Drum Up Trouble
92433 57 Now We're Cooking
92446 60 Head Scratcher
92449 58 Blight No More
92533 60 Twisted Tools
92591 59 Final Death
92592 59 Final Death
92593 59 Avalanche of Corruption
92609 57 Feathers in Flight
92702 56 Branch Out
92959 56 The Dying Ancients
93383 57 Contents Under Pressure
93406 56 Unfrozen Deliveries
93422 60 Blackthorne Blackout
93444 60 Bait the Beast
93510 58 Wake Memories
93521 60 Challenger of the Gods
93547 60 A Thorny Solution
93551 58 Praise
93615 57 Kits and Cats
93747 56 Violence Into Verdure
93759 56 The Bounty of Nature
93825 57 Barkbound Blessings
93828 57 Herbs of the Hollow
93830 57 Water of Hyjal
93833 57 Wicked Wisdom
93834 57 Burrow Beetles
93848 60 Work Well Done
93952 57 Balance Through Strength
94782 57 The Western Post
95026 58 Blight No More
95027 57 Feathers in Flight
95218 56 More of the Same
95248 59 To the Summit of Eternity
95273 59 Water of Hyjal
95316 57 The Experimental Method
95317 57 Notation, Notation, Notation
95319 57 Crystalline Collection
95379 58 A Revenge So Sweet
95380 57 A Prolific Source
95611 56 Rites of Respect
95769 57 Threading a Solution
96003 60 Drawing Down the Malevolent
96077 58 Belle's Ring
96252 58 Tarnished Treasures
96255 58 Amalgamated Marrow
96262 57 Prickly Pinecones
96303 60 Memory Mist
96322 58 A Revenge Now Bitter
96435 58 A Fitting End
96494 59 Gathering Storm
96529 59 A Shaw Deal
96550 58 Battle Recall
96559 57 Supply Drop
96616 57 Herbs for the Bruised and Weary
96666 57 Burrow Bonding
96676 59 Unsealing Blackthorne Pact
96931 58 Heading Up the Mountain
96979 57 Sacred Refreshment
96983 60 Yashiro's Windwalk
96992 57 Resupply
96998 58 Tribal Colors
96999 58 Wrap Return
97000 57 Grain of Memory
97001 57 Sawyer's Legacy
97006 60 Notarized Claim
97007 57 Wood Remains
97010 59 Blind Vengeance
97119 57 Now We're Cooking
97490 60 Halt the Hail
99008 60 Blood Pact
99010 60 Blood Pact
99015 60 Blood Pact
99019 60 Heart of Flesh, Heart of Stone
99020 60 Heart of Flesh, Heart of Stone
99025 60 Heart of Flesh, Heart of Stone
99027 60 A Kingly Tribute
99030 60 A Kingly Tribute
99033 60 A Kingly Tribute
99036 60 The Path of Frost
99039 60 The Path of Frost
99042 60 The Path of Frost
99670 60 Return to Jereman
#Mulgore
743 8 Dangers of the Windfury
745 8 Sharing the Land
746 8 Dwarven Digging
748 5 Poison Water
749 8 The Ravaged Caravan
751 8 The Ravaged Caravan
754 6 Winterhoof Cleansing
756 7 Thunderhorn Totem
758 8 Thunderhorn Cleansing
759 10 Wildmane Totem
760 10 Wildmane Cleansing
761 6 Swoop Hunting
764 10 The Venture Co.
765 12 Supervisor Fizsprocket
766 8 Mazzranache
767 6 Rite of Vision
770 12 The Demon Scarred Cloak
771 7 Rite of Vision
772 7 Rite of Vision
773 10 Rite of Wisdom
775 10 Journey into Thunder Bluff
776 14 Rites of the Earthmother
833 10 A Sacred Burial
854 12 Journey to the Crossroads
861 10 The Hunter's Way
76156 10 Stalk With The Earthmother
76160 11 Stalk With The Earthmother
76240 11 Stalk With The Earthmother
95805 4 Grace of An'she and Mu'sha
96130 5 Chakuyak
96241 29 Talkin' bout Toxins, Mon
96259 30 Defending the Dead
96260 29 Stronger than Steel
96261 30 The Broodmother
96294 30 A Darker Truth
96982 40 Your First Riding Kodo
97204 40 Learning to Ride
98424 10 Fizsprocket's Notes
98427 12 Ceasing Operations
98430 8 The Longwalkers
98435 10 Thunderhorn's Report
98476 58 More Unstable Magic
98477 60 Unstable Magic
99079 9 Longwalker Malah
99080 9 Drive Them Out
99081 9 Grim Tidings
99082 9 The High Chieftain
99101 9 Our Ancient Enemy
99108 6 Sparring Match
99196 60 A Donation of Wool
99197 60 A Donation of Silk
99198 60 A Donation of Mageweave
99199 60 A Donation of Runecloth
99200 60 Additional Runecloth
99202 60 Swift as the Wind
99217 60 An Epic Ride
99411 7 Kyle's Gone Missing!
#Naxxramas
9033 60 Echoes of War
9034 60 Dreadnaught Breastplate
9036 60 Dreadnaught Legplates
9037 60 Dreadnaught Helmet
9038 60 Dreadnaught Pauldrons
9039 60 Dreadnaught Sabatons
9040 60 Dreadnaught Gauntlets
9041 60 Dreadnaught Waistguard
9042 60 Dreadnaught Bracers
9043 60 Redemption Tunic
9044 60 Redemption Legguards
9045 60 Redemption Headpiece
9046 60 Redemption Spaulders
9047 60 Redemption Boots
9048 60 Redemption Handguards
9049 60 Redemption Girdle
9050 60 Redemption Wristguards
9054 60 Cryptstalker Tunic
9055 60 Cryptstalker Legguards
9056 60 Cryptstalker Headpiece
9057 60 Cryptstalker Spaulders
9058 60 Cryptstalker Boots
9059 60 Cryptstalker Handguards
9060 60 Cryptstalker Girdle
9061 60 Cryptstalker Wristguards
9068 60 Earthshatter Tunic
9069 60 Earthshatter Legguards
9070 60 Earthshatter Headpiece
9071 60 Earthshatter Spaulders
9072 60 Earthshatter Boots
9073 60 Earthshatter Handguards
9074 60 Earthshatter Girdle
9075 60 Earthshatter Wristguards
9077 60 Bonescythe Breastplate
9078 60 Bonescythe Legplates
9079 60 Bonescythe Helmet
9080 60 Bonescythe Pauldrons
9081 60 Bonescythe Sabatons
9082 60 Bonescythe Gauntlets
9083 60 Bonescythe Waistguard
9084 60 Bonescythe Bracers
9086 60 Dreamwalker Tunic
9087 60 Dreamwalker Legguards
9088 60 Dreamwalker Headpiece
9089 60 Dreamwalker Spaulders
9090 60 Dreamwalker Boots
9091 60 Dreamwalker Handguards
9092 60 Dreamwalker Girdle
9093 60 Dreamwalker Wristguards
9095 60 Frostfire Robe
9096 60 Frostfire Leggings
9097 60 Frostfire Circlet
9098 60 Frostfire Shoulderpads
9099 60 Frostfire Sandals
9100 60 Frostfire Gloves
9101 60 Frostfire Belt
9102 60 Frostfire Bindings
9103 60 Plagueheart Robe
9104 60 Plagueheart Leggings
9105 60 Plagueheart Circlet
9106 60 Plagueheart Shoulderpads
9107 60 Plagueheart Sandals
9108 60 Plagueheart Gloves
9109 60 Plagueheart Belt
9110 60 Plagueheart Bindings
9111 60 Robe of Faith
9112 60 Leggings of Faith
9113 60 Circlet of Faith
9114 60 Shoulderpads of Faith
9115 60 Sandals of Faith
9116 60 Gloves of Faith
9117 60 Belt of Faith
9118 60 Bindings of Faith
9120 60 The Fall of Kel'Thuzad
9229 60 The Fate of Ramaladni
9230 60 Ramaladni's Icy Grasp
9232 60 The Only Song I Know...
9233 60 Omarion's Handbook
9234 60 Icebane Gauntlets
9235 60 Icebane Bracers
9236 60 Icebane Breastplate
9237 60 Glacial Cloak
9238 60 Glacial Wrists
9239 60 Glacial Gloves
9240 60 Glacial Vest
9241 60 Polar Bracers
9242 60 Polar Gloves
9243 60 Polar Tunic
9244 60 Icy Scale Bracers
9245 60 Icy Scale Gauntlets
9246 60 Icy Scale Breastplate
#Night Elf
97979 1 The Goddess Provides
#Nightmare Incursions
82068 52 Fight the Nightmare Incursions
#Northshire Abbey
5805 1 Welcome!
#Northshire Valley
6 5 Bounty on Garrick Padfoot
7 2 Kobold Camp Cleanup
15 3 Investigate Echo Ridge
18 4 Brotherhood of Thieves
21 5 Skirmish at Echo Ridge
33 2 Wolves Across the Border
54 5 Report to Goldshire
783 1 A Threat Within
3903 4 Milly Osworth
3904 4 Milly's Harvest
3905 4 Grape Manifest
5261 2 Eagan Peltskinner
#Onyxia's Lair
7509 60 The Forging of Quel'Serrar
#Orgrimmar
81 48 Ripple Delivery
235 20 The Ashenvale Hunt
649 48 Ripple Recovery
650 48 Ripple Recovery
936 50 Assisting Arch Druid Runetotem
1018 55 The New Frontier
1146 33 The Swarm Grows
1431 30 Alliance Relations
1432 30 Alliance Relations
1433 33 Alliance Relations
1434 33 Befouled by Satyr
1435 33 The Burning of Spirits
1436 33 Alliance Relations
2950 35 Nogg's Ring Redo
2981 43 A Threat in Feralas
3504 53 Betrayed
3505 53 Betrayed
3506 56 Betrayed
3507 56 Betrayed
4300 52 Bone-Bladed Weapons
4494 53 March of the Silithid
4511 54 Calm Before the Storm
4941 60 Eitrigg's Wisdom
5726 12 Hidden Enemies
5727 12 Hidden Enemies
5729 15 Hidden Enemies
5730 16 Hidden Enemies
6566 60 What the Wind Carries
6567 60 The Champion of the Horde
7341 60 A Fair Trade
7490 60 Victory for the Horde
7491 60 For All To See
7493 60 The Journey Has Just Begun
7660 1 Wolf Swapping - Arctic Wolf
7661 1 Wolf Swapping - Red Wolf
7783 60 The Lord of Blackrock
7784 60 The Lord of Blackrock
7824 60 A Donation of Runecloth
7826 60 A Donation of Wool
7827 60 A Donation of Silk
7831 60 A Donation of Mageweave
7832 60 Additional Runecloth
7833 60 A Donation of Wool
7834 60 A Donation of Silk
7835 60 A Donation of Mageweave
7836 60 A Donation of Runecloth
7837 60 Additional Runecloth
7926 60 The Darkmoon Faire
8276 55 Taking Back Silithus
8367 60 For Great Honor
8388 60 For Great Honor
8913 60 An Earnest Proposition
8914 60 An Earnest Proposition
8915 60 An Earnest Proposition
8916 60 An Earnest Proposition
8917 60 An Earnest Proposition
8918 60 An Earnest Proposition
8919 60 An Earnest Proposition
8920 60 An Earnest Proposition
8927 60 Just Compensation
8938 60 Just Compensation
8939 60 Just Compensation
8940 60 Just Compensation
8941 60 Just Compensation
8942 60 Just Compensation
8943 60 Just Compensation
8944 60 Just Compensation
8957 60 Anthion's Parting Words
8978 60 Return to Mokvar
8998 60 Back to the Beginning
9007 60 Saving the Best for Last
9008 60 Saving the Best for Last
9009 60 Saving the Best for Last
9010 60 Saving the Best for Last
9011 60 Saving the Best for Last
9012 60 Saving the Best for Last
9013 60 Saving the Best for Last
9014 60 Saving the Best for Last
9016 60 Anthion's Parting Words
9017 60 Anthion's Parting Words
9018 60 Anthion's Parting Words
9019 60 Anthion's Parting Words
9020 60 Anthion's Parting Words
9021 60 Anthion's Parting Words
9022 60 Anthion's Parting Words
84155 60 An Earnest Proposition
84156 60 An Earnest Proposition
84157 60 An Earnest Proposition
84158 60 An Earnest Proposition
84159 60 An Earnest Proposition
84160 60 An Earnest Proposition
84161 60 An Earnest Proposition
84162 60 An Earnest Proposition
84171 60 Just Compensation
84172 60 Just Compensation
84173 60 Just Compensation
84174 60 Just Compensation
84175 60 Just Compensation
84176 60 Just Compensation
84177 60 Just Compensation
84178 60 Just Compensation
84187 60 Anthion's Parting Words
84188 60 Anthion's Parting Words
84189 60 Anthion's Parting Words
84190 60 Anthion's Parting Words
84191 60 Anthion's Parting Words
84192 60 Anthion's Parting Words
84193 60 Anthion's Parting Words
84194 60 Anthion's Parting Words
84203 60 Saving the Best for Last
84204 60 Saving the Best for Last
84205 60 Saving the Best for Last
84206 60 Saving the Best for Last
84207 60 Saving the Best for Last
84208 60 Saving the Best for Last
84209 60 Saving the Best for Last
84210 60 Saving the Best for Last
91531 55 Revenge Exacted
93739 13 Exploring the Horde
95350 13 Welcome to Azeroth
95820 60 Karolek
95821 60 A Quick Craft
96994 40 Your First Riding Wolf
97194 40 Learning to Ride
97200 40 Learning to Ride
97242 15 Yelmak's Medley
97246 15 Meal Appeal
97249 15 Favorite Food
97275 15 Whuut's the Rush
97326 15 Rocks to Rests
97411 60 An Earnest Proposition
97412 60 Just Compensation
97413 60 Anthion's Parting Words
97414 60 Saving the Best for Last
99201 60 Swift as the Wind
99204 60 Swift as the Wind
99215 60 An Epic Ride
#Other
96602 58 More Unstable Magic
96603 60 Unstable Magic
96609 52 A Taste of Home
96622 57 A Rest Without Pain
96674 56 Ewe Wandered Off
96812 54 Thicker Than Water
98252 23 A Void Path
#Paladin
1442 22 Seeking the Kor Gem
1641 12 The Tome of Divinity
1642 12 The Tome of Divinity
1643 12 The Tome of Divinity
1644 13 The Tome of Divinity
1645 12 The Tome of Divinity
1646 12 The Tome of Divinity
1647 12 The Tome of Divinity
1648 13 The Tome of Divinity
1649 20 The Tome of Valor
1650 23 The Tome of Valor
1651 25 The Tome of Valor
1652 25 The Tome of Valor
1653 21 The Test of Righteousness
1654 22 The Test of Righteousness
1655 22 Bailor's Ore Shipment
1661 40 The Tome of Nobility
1778 13 The Tome of Divinity
1779 13 The Tome of Divinity
1780 13 The Tome of Divinity
1781 13 The Tome of Divinity
1783 13 The Tome of Divinity
1784 13 The Tome of Divinity
1785 13 The Tome of Divinity
1786 13 The Tome of Divinity
1787 13 The Tome of Divinity
1788 13 The Tome of Divinity
1789 12 The Symbol of Life
1790 12 The Symbol of Life
1793 20 The Tome of Valor
1794 20 The Tome of Valor
1806 22 The Test of Righteousness
2997 12 Tome of Divinity
2998 12 Tome of Divinity
2999 12 Tome of Divinity
3000 12 Tome of Divinity
3101 1 Consecrated Letter
3107 1 Consecrated Rune
3681 12 Tome of Divinity
4485 40 The Tome of Nobility
4486 40 The Tome of Nobility
7637 60 Emphasis on Sacrifice
7638 60 Lord Grayson Shadowbreaker
7639 60 To Show Due Judgment
7640 60 Exorcising Terrordale
7641 60 The Work of Grimand Elmore
7642 60 Collection of Goods
7643 60 Ancient Equine Spirit
7644 60 Blessed Arcanite Barding
7645 60 Manna-Enriched Horse Feed
7646 60 The Divination Scryer
7647 60 Judgment and Redemption
7648 60 Grimand's Finest Work
7666 60 Again Into the Great Ossuary
8414 52 Dispelling Evil
8415 52 Chillwind Point
8416 52 Inert Scourgestones
8418 52 Forging the Mightstone
78088 30 A Strange Artifact
78089 30 Advice From Stormwind
78090 30 A Second Opinion
78091 30 Earning Your Salt
78092 30 It Must Be Destroyed
78093 30 Return to Delgren
79939 40 The Broken Hammer
79940 40 A Lost Brother
79945 40 Orders from the Grand Crusader
79946 40 A Brother In Need
79963 40 By The Light's Grace
79970 40 Aeonas the Vindicated
81762 50 Some Good News
81764 50 The Mysterious Merchant
81765 50 Elrick, Paladin of the Silver Hand
81766 50 The Bloody Missive
81790 53 Materials of Significance
81885 53 The Ritual
81944 53 A Newly Discovered Purpose...
82135 53 The Price of Hope
84318 57 Oi!
84330 59 A Wee Bit O' Necromancy
84332 59 A Thane's Gratitude
84414 59 Send Me On Me Way
90902 2 Rediscovering the Light
91208 4 Coming to Terms
91209 4 Continue Your Training
91282 11 A Second Home
91285 11 Murlocs at the Gates
91294 11 Touring the Grounds
91316 11 Making Repairs
91317 12 The Tarnished
91858 22 Diplomatic Incident
91859 22 A Curious Pair
91860 22 A Grim Fate
91861 22 Into Fenris Keep
91862 22 Lumina Windsinger
94427 12 A Lesson in Divinity
94434 12 A Lesson in Divinity
94435 12 A Lesson in Divinity
94436 12 A Lesson in Divinity
94438 12 A Lesson in Divinity
94440 12 A Lesson in Divinity
94441 12 A Lesson in Divinity
94971 40 A Paladin's Steed
95034 24 The Debt
95036 25 A Moon-Kissed Blade
95042 25 Seeking the Kor Gem
95111 25 An Underrated Talent
95125 25 Ott's Masterwork
95126 25 The Moonsilver Blade
95140 26 Old Fire-Eye
95803 12 A Token of Good Faith
96204 22 The Windshaper's Wrath
96438 40 Battle at the Mannoroc Coven
96449 40 Aeonas's Secret Refuge
96476 53 In Search of Aeonas
97022 40 Report to Danitha
97174 60 A Worthy Endeavor
97175 60 Due Sacrifice
97176 60 Exorcising Terrordale
97177 60 Acts of Mercy
97179 60 Collection of Goods
97180 60 Ott's Finest Work
97182 60 An Offering of Vengeance
97183 60 Blessed Arcanite Barding
97184 60 The Divination Scryer
97185 60 Justice and Retribution
97186 60 Manna-Enriched Horse Feed
98601 1 A Difficult Path
99187 58 The Reliquary of Tyr
#Priest
3085 1 Hallowed Tablet
3097 1 Hallowed Scroll
3103 1 Hallowed Letter
3110 1 Hallowed Rune
3119 1 Hallowed Sigil
5621 4 Garments of the Moon
5622 4 In Favor of Elune
5623 4 In Favor of the Light
5624 4 Garments of the Light
5625 4 Garments of the Light
5626 4 In Favor of the Light
5627 10 Stars of Elune
5628 10 Returning Home
5629 10 Returning Home
5630 10 Returning Home
5631 10 Returning Home
5632 10 Returning Home
5633 10 Returning Home
5634 10 Desperate Prayer
5635 10 Desperate Prayer
5636 10 Desperate Prayer
5637 10 Desperate Prayer
5638 10 Desperate Prayer
5639 10 Desperate Prayer
5641 20 Chastise
5642 20 Shadowguard
5643 20 Shadowguard
5644 20 Dark Sacrifice
5645 20 Chastise
5646 20 Dark Sacrifice
5647 20 Chastise
5648 4 Garments of Spirituality
5649 4 In Favor of Spirituality
5650 4 Garments of Darkness
5651 4 In Favor of Darkness
5652 10 Hex of Weakness
5654 10 Hex of Weakness
5655 10 Hex of Weakness
5656 10 Hex of Weakness
5657 10 Hex of Weakness
5658 10 Touch of Weakness
5660 10 Touch of Weakness
5661 10 Touch of Weakness
5662 10 Touch of Weakness
5663 10 Touch of Weakness
5672 20 Elune's Grace
5673 20 Elune's Grace
5674 20 Elune's Grace
5675 20 Elune's Grace
5676 20 Arcane Feedback
5677 20 Arcane Feedback
5679 20 Dark Sacrifice
5680 20 Shadowguard
7621 60 A Warning
7622 60 The Balance of Light and Shadow
8254 52 Cenarion Aid
8255 52 Of Coursers We Know
8256 52 The Ichor of Undeath
8257 52 Blood of Morphaz
79731 35 The Troll Scroll
94773 10 Divine Grace
94774 10 Divine Grace
94775 10 Divine Grace
94776 10 Divine Grace
94777 10 Divine Grace
94778 10 Divine Grace
94779 10 Divine Grace
94817 10 Confounding Flash
94818 20 Contingency Plan
94819 20 Contingency Plan
94820 20 Contingency Plan
94821 10 Confounding Flash
94822 10 Confounding Flash
94823 10 Confounding Flash
94824 10 Confounding Flash
94825 10 Confounding Flash
94826 10 Confounding Flash
98574 1 Hallowed Memorandum
#Ragefire Chasm
5722 16 Searching for the Lost Satchel
5723 15 Testing an Enemy's Strength
5724 16 Returning the Lost Satchel
5725 16 The Power to Destroy...
5728 16 Hidden Enemies
5761 16 Slaying the Beast
#Razorfen Downs
3341 42 Bring the End
3523 37 Scourge of the Downs
3525 37 Extinguishing the Idol
3636 42 Bring the Light
6521 36 An Unholy Alliance
6522 36 An Unholy Alliance
6626 35 A Host of Evil
93604 45 Agamaggan's Blood
96773 41 The Coldbringer's Eye
97196 41 The Coldbringer's Eye
#Razorfen Kraul
1101 34 The Crone of the Kraul
1102 34 A Vengeful Fate
1109 33 Going, Going, Guano!
1142 30 Mortality Wanes
1144 30 Willix the Importer
1221 26 Blueleaf Tubers
#Red Cloud Mesa
747 2 The Hunt Begins
750 3 The Hunt Continues
752 2 A Humble Task
753 3 A Humble Task
755 3 Rites of the Earthmother
757 4 Rite of Strength
763 5 Rites of the Earthmother
780 4 The Battleboars
781 4 Attack on Camp Narache
1656 5 A Task Unfinished
3376 5 Break Sharptusk!
#Redridge Mountains
19 25 Tharil'zun
20 21 Blackrock Menace
34 24 An Unwelcome Guest
89 20 The Everstill Bridge
91 23 Solomon's Law
92 18 Redridge Goulash
94 21 A Watchful Eye
115 23 Shadow Magic
116 15 Dry Times
118 18 The Price of Shoes
119 18 Return to Verner
120 14 Messenger to Stormwind
121 14 Messenger to Stormwind
122 18 Underbelly Scales
124 20 A Baying of Gnolls
125 16 The Lost Tools
126 25 Howling in the Hills
127 21 Selling Fish
128 25 Blackrock Bounty
129 15 A Free Lunch
130 15 Visit the Herbalist
131 15 Delivering Daffodils
143 14 Messenger to Westfall
144 14 Messenger to Westfall
145 18 Messenger to Darkshire
146 18 Messenger to Darkshire
150 20 Murloc Poachers
169 26 WANTED: Gath'Ilzogg
178 23 Theocritus' Retrieval
180 26 WANTED: Lieutenant Fangore
219 25 Missing In Action
244 16 Encroaching Gnolls
246 17 Assessing the Threat
248 22 Looking Further
249 27 Morganth
3741 15 Hilary's Necklace
91899 60 A Sealed Crate
91900 60 A Sealed Crate
91904 60 A Sealed Crate
91905 60 A Sealed Crate
91907 60 A Sealed Crate
93862 60 Crate Return
95816 60 Sign Me Up!
95999 25 WANTED: Incinerator Gar'im
98247 60 Shipping Label
98386 21 Alther's Mill
98387 21 Blackrock Blockade
98407 17 Show of Force
100360 60 You're Hired!
100362 60 Special Deliveries
100363 60 Special Deliveries
#Reputation
8811 60 One Commendation Signet
8812 60 One Commendation Signet
8813 60 One Commendation Signet
8814 60 One Commendation Signet
8815 60 One Commendation Signet
8816 60 One Commendation Signet
8817 60 One Commendation Signet
8818 60 One Commendation Signet
8819 60 Ten Commendation Signets
8820 60 Ten Commendation Signets
8821 60 Ten Commendation Signets
8822 60 Ten Commendation Signets
8823 60 Ten Commendation Signets
8824 60 Ten Commendation Signets
8825 60 Ten Commendation Signets
8826 60 Ten Commendation Signets
8830 60 One Commendation Signet
8831 60 Ten Commendation Signets
8832 60 One Commendation Signet
8833 60 Ten Commendation Signets
8834 60 One Commendation Signet
8835 60 Ten Commendation Signets
8836 60 One Commendation Signet
8837 60 Ten Commendation Signets
8838 60 One Commendation Signet
8839 60 Ten Commendation Signets
8840 60 One Commendation Signet
8841 60 Ten Commendation Signets
8842 60 One Commendation Signet
8843 60 Ten Commendation Signets
8844 60 One Commendation Signet
8845 60 Ten Commendation Signets
#Riverglades
93786 36 A Message in Blood
93787 36 Food for the Taking
93788 38 Borrowed Blades
93971 45 Farholde Scouting Report
93976 36 The Goblin Trader
94480 36 A Gift From Our Enemies
94481 38 A Serving of Strength
94483 39 Show Them How It's Done
94532 38 Gnoll Infestation
94533 40 Snargl's Snout
94535 38 Bristle Hills Bandits
94556 42 Jom-jom's Escape
94613 38 My Kingdom for a Horse
94614 38 Freshwater Fiends
94615 38 Foal Play
94617 38 Coyote Huntin'
94618 38 Wheeler's Fleeing Steeds
94668 41 Bloodmaster's Ring
94669 41 Pay to Play
94670 41 Bloodmaster's Ring
94672 41 Encroaching Twilight
94678 38 Gnoll Infestation
94679 40 Snargl's Snout
94680 41 Twilight Missives
94727 40 Digging for Answers
94733 41 Our Ogre Friend
94734 41 A Boar's Delight
94737 41 A Treat for a Friend
94739 42 Bloodmaster's Ring
94744 43 The Wayward Warrior
94745 44 Carving a Path
94748 44 Break Their Chains
94768 46 Bring Me His Head
94829 40 What We Lost
94832 58 Belle's Ring
94842 38 Unsavory Plant Food
94843 38 From Seed to Sprout
94857 39 If a Tree Falls, and No One Hears...
94858 40 All That's Left
94861 39 Helping Hands
94877 40 Saving Sunnyglade
94879 40 Scraps of Knowledge
94881 38 Curious Trinkets
94884 41 An Unsettling Discovery
94885 40 Field Marshal's Log
94886 44 The Western Front
94887 47 Saving Marshal Ryan
94888 44 No Soldier Left Behind
94889 44 Carving a Path
94890 46 Bring Me His Head
94891 46 News to Farholde
94892 47 Dying Wish
94893 47 Delivering Closure
94894 45 The Twilight Threat
94907 44 A Small Favor
94923 38 Hats Off
94924 39 Hunting the Hunters
94925 39 A Fur Trade
94926 45 Drop the Hammer
94927 44 Dunston Checks Out
94928 39 A Few Furs for Friz
94931 38 Stolen Saws
94961 40 Biting the Hand
94962 42 Bloodmaster's Ring
94963 40 Biting the Hand
94964 43 Bloodmaster's Ring
94965 44 Bloodmaster's Ring
94992 38 Rescue Roundup
94999 36 Eyes for the Watchman
95033 41 On the Other Side
95059 36 Frazzlespark's Crate
95062 36 Frazzlespark's Crate
95063 45 Bloodmaster's Ring
95064 39 Preventative Measures
95066 39 The Rog'mar Situation
95118 41 Saltwater Savages
95119 43 Unfriendly Competition
95120 42 WANTED: Old Rot-Chum
95121 40 A Taste of the Sea
95122 44 Unchecked Expansion
95123 44 A Blast Ye Scurvy Dogs!
95124 45 Admiral Lamora
95147 37 The Lost Scout
95148 37 Southern Watch Gnoll Report
95156 37 Stuff 'Em and Stick 'Em
95162 41 Paletusk Harvesting
95163 40 Drive Them Back
95165 44 See Ya, Scallywags!
95181 42 Twilight Scouting Report
95183 41 Step One: Rock
95184 38 The Sharpest of Blades
95219 41 From Port to Port
95254 42 WANTED: Trapclaw
95261 42 It Takes Guts
95267 42 The Monster Surfaces
95278 45 It Is Time, Brother...
95288 43 Smuggler's Paradise
95293 42 Smuggler's Special
95294 42 Smuggler's Bargain
95295 40 I Know a Guy
95321 40 Tazzik's Dues
95322 40 Get the Goods
95325 40 We've Been Robbed!
95326 39 The Big Payback
95329 38 Out in the Field
95330 37 Love Thy Neighbor
95417 40 The Purple Ones
95418 40 Spread the Word
95420 40 Land of Giants
95424 41 Might Makes Right
95425 42 Unworthy Champion
95426 39 Rog'mar Supplies
95427 41 Twilight No More!
95428 41 Clugfist's Decree
95431 41 Rumblings of Discontent
95432 43 Rise Up!
95433 46 Death to the Executioner
95561 38 Apple of My Eye
95562 41 Cut Off the Heads
95601 40 The Purple Ones
95602 40 Sickening Lights
95603 38 Bats in the Belfry
95613 38 Keeping the Light On
95615 38 In Memoriam
95642 40 Abominable Magics
95643 40 Indiscriminate Purge
95882 43 WANTED: Scoutmaster Vargas
95912 42 WANTED: Blademaster Kaijo
95913 38 Fit for a Princess
95934 42 Proof of Profit
95935 43 Hail the Dragonslayer
95936 43 Hail the Dragonslayer
95943 38 Foreman's Plight
95951 38 Fetch 'n' Fletch
95955 39 Stick 'Em
95957 38 Drink Up!
95961 38 Stepped Out
95975 41 Her World
95982 38 Not My Circus
95983 38 A Feast for Buzzards
95984 39 Song of the Strider
95986 41 King of the Wild Plains
95988 38 Goes Down Smooth
95991 42 WANTED: Ghostmaw
95992 42 WANTED: Ghostmaw
96009 38 High Stakes
96015 43 A Miner Problem
96026 41 Step Two: More Rock
96027 41 Might Over Magic
96028 40 Magic Over Might
96063 38 Gaseous Gold
96067 40 Rock 'em and Sock 'em
96081 40 Wound Dressings
96082 40 Doctor's Orderly
96083 40 Clerical Quarantine
96084 40 Something's in the Water
96085 42 Upstream Contamination
96103 38 A Feast for Buzzards
96104 39 Song of the Strider
96105 41 King of the Wild Plains
96107 40 Feathers for Fletching
96108 40 Poison Tips
96109 40 A Hunter's Quiver
96125 43 In Need of Relief
96126 44 An Ogre's Captive
97884 40 Armory of Sunnyglade
#Rogue
1858 13 The Shattered Hand
1859 10 Therzok
1885 10 Mennet Carkad
1886 13 The Deathstalkers
1898 13 The Deathstalkers
1899 13 The Deathstalkers
1963 13 The Shattered Hand
1978 13 The Deathstalkers
1998 16 Fenwick Thatros
1999 20 Tools of the Trade
2205 10 Seek out SI: 7
2206 10 Snatch and Grab
2218 10 Road to Salvation
2238 10 Simple Subterfugin'
2239 10 Onin's Report
2241 10 The Apple Falls
2242 10 Destiny Calls
2259 16 Erion Shadewhisper
2260 16 Erion's Behest
2281 16 Redridge Rendezvous
2282 20 Alther's Mill
2298 16 Kingly Shakedown
2299 16 To Hulfdan!
2300 16 SI:7
2358 22 Horns of Nez'ra
2359 24 Klaven's Tower
2360 20 Mathias and the Defias
2378 16 Find the Shattered Hand
2379 16 Zando'zan
2380 16 To Orgrimmar!
2381 18 Plundering the Plunderers
2382 16 Wrenix of Ratchet
2458 20 Deep Cover
2460 20 The Shattered Salute
2478 24 Mission: Possible But Not Probable
2479 26 Hinott's Assistance
2480 20 Hinott's Assistance
2607 20 The Touch of Zanzil
2608 20 The Touch of Zanzil
2609 20 The Touch of Zanzil
3083 1 Encrypted Tablet
3088 1 Encrypted Parchment
3096 1 Encrypted Scroll
3102 1 Encrypted Letter
3109 1 Encrypted Rune
3113 1 Encrypted Memorandum
3118 1 Encrypted Sigil
6681 24 The Manor, Ravenholdt
6701 60 Syndicate Emblems
8233 52 A Simple Request
8234 52 Sealed Azure Bag
8235 52 Encoded Fragments
8236 52 The Azure Key
78261 23 The Horn of Xelthos
78270 23 Goblin Lockpicks
78307 23 The Horn of Xelthos
78676 35 The Eye of Bhossca
78699 35 The Eye of Bhossca
80411 50 The Talisman of Kazdor
80453 50 Best Laid Plans
80454 50 One Last Drop
80455 50 Biding Our Time
80526 50 Fool Me Twice
92483 2 At Home in the Shadows
96779 24 Syndicate Sabotage
96781 36 What's the Big Idea?
96782 36 Covert Extraction
96783 36 A Way In
96784 36 Master of Disguise
96785 36 Ain't No Telling
96786 34 The Syndicate Sting
#Ruins of Ahn'Qiraj
8791 60 The Fall of Ossirian
#Ruins of Lordaeron
92401 22 A Frightened Request
92415 22 Remember That I Love You
92421 22 Light's Justice
92422 22 The Wrath of Rath'mael
95189 22 Crest of Lordaeron
95195 22 Bloodied Insignia
95204 22 Crest of Lordaeron
95216 22 The New Plague
95250 21 Abominable Creatures
97288 21 Unending Torment
97289 21 Unending Torment
97291 21 Unending Torment
97292 21 Unending Torment
#Rut'theran Village
978 55 Moontouched Wildkin
979 57 Find Ranshalla
3661 47 Favored of Elune?
5250 56 Starfall
#Scarlet Monastery
1048 42 Into The Scarlet Monastery
1049 38 Compendium of the Fallen
1050 38 Mythology of the Titans
1051 33 Vorrel's Revenge
1053 40 In the Name of the Light
1113 33 Hearts of Zeal
1160 36 Test of Lore
96800 38 Past Due
#Scholomance
4771 60 Dawn's Gambit
5341 60 Barov Family Fortune
5343 60 Barov Family Fortune
5382 60 Doctor Theolen Krastinov, the Butcher
5384 60 Kirtonos the Herald
5466 60 The Lich, Ras Frostwhisper
5515 60 Krastinov's Bag of Horrors
5529 58 Plagued Hatchlings
5531 60 Betina Bigglezink
5582 58 Healthy Dragon Scale
8969 60 The Left Piece of Lord Valthalak's Amulet
8992 60 The Right Piece of Lord Valthalak's Amulet
#Searing Gorge
3181 48 The Horn of the Beast
3367 48 Suntara Stones
3368 48 Suntara Stones
3372 52 Release Them
3377 50 Prayer to Elune
3378 50 Prayer to Elune
3441 48 Divine Retribution
3442 48 The Flawless Flame
3443 48 Forging the Shaft
3452 50 The Flame's Casing
3453 50 The Torch of Retribution
3454 50 The Torch of Retribution
3462 50 Squire Maltrake
3463 52 Set Them Ablaze!
3481 50 Trinkets...
3566 52 Rise, Obsidion!
4449 45 Caught!
4450 46 Ledger from Tanaris
4451 47 The Key to Freedom
7701 50 WANTED: Overseer Maltorius
7704 50 Look at the Size of It!
7722 50 What the Flux?
7723 49 Curse These Fat Fingers
7724 49 Fiery Menace!
7727 49 Incendosaurs? Whateverosaur is More Like It
7728 48 STOLEN: Smithing Tuyere and Lookout's Spyglass
7729 48 JOB OPPORTUNITY: Culling the Competition
7736 60 Restoring Fiery Flux Supplies via Kingsblood
7737 60 Gaining Acceptance
8241 60 Restoring Fiery Flux Supplies via Iron
8242 60 Restoring Fiery Flux Supplies via Heavy Leather
#Seasonal
1657 60 Stinking Up Southshore
1658 60 Crashing the Wickerman Festival (PvP)
6961 60 Great-father Winter is Here!
6962 60 Treats for Great-father Winter
6963 60 Stolen Winter Veil Treats
6964 60 The Reason for the Season
6983 60 You're a Mean One...
6984 60 A Smokywood Pastures Thank You!
7021 60 Great-father Winter is Here!
7022 60 Greatfather Winter is Here!
7023 60 Greatfather Winter is Here!
7024 60 Great-father Winter is Here!
7025 60 Treats for Greatfather Winter
7042 60 Stolen Winter Veil Treats
7043 60 You're a Mean One...
7045 60 A Smokywood Pastures Thank You!
7061 60 The Feast of Winter Veil
7062 60 The Reason for the Season
7063 60 The Feast of Winter Veil
8149 60 Honoring a Hero
8150 60 Honoring a Hero
8311 60 Hallow's End Treats for Jesper!
8312 60 Hallow's End Treats for Spoops!
8322 60 Rotten Eggs
8353 60 Chicken Clucking for a Mint
8354 60 Chicken Clucking for a Mint
8355 60 Incoming Gumdrop
8356 60 Flexing for Nougat
8357 60 Dancing for Marzipan
8358 60 Incoming Gumdrop
8359 60 Flexing for Nougat
8360 60 Dancing for Marzipan
8373 60 The Power of Pine
8409 60 Ruined Kegs
8744 1 A Carefully Wrapped Present
8746 60 Metzen the Reindeer
8762 60 Metzen the Reindeer
8763 60 The Hero of the Day
8767 1 A Gently Shaken Gift
8768 20 A Gaily Wrapped Present
8769 40 A Ticking Present
8788 1 A Gently Shaken Gift
8799 60 The Hero of the Day
8803 10 A Festive Gift
8827 1 Winter's Presents
8828 1 Winter's Presents
8860 70 New Year Celebrations!
8861 70 New Year Celebrations!
8897 60 Dearest Colara,
8898 60 Dearest Colara,
8899 60 Dearest Colara,
8900 60 Dearest Elenia,
8901 60 Dearest Elenia,
8902 60 Dearest Elenia,
8903 60 Dangerous Love
8904 60 Dangerous Love
8979 60 Fenstad's Hunch
8980 60 Zinge's Assessment
8981 60 Gift Giving
8982 60 Tracing the Source
8983 60 Tracing the Source
8984 60 The Source Revealed
8993 60 Gift Giving
9024 60 Aristan's Hunch
9025 60 Morgan's Discovery
9026 60 Tracing the Source
9027 60 Tracing the Source
9028 60 The Source Revealed
9029 60 A Bubbling Cauldron
79482 60 Stolen Winter Veil Treats
79483 60 Stolen Winter Veil Treats
79492 60 Metzen the Reindeer
79495 60 Metzen the Reindeer
79637 40 A Ticking Present
99145 1 A Winter Veil Gift
#Shadowfang Keep
1013 26 The Book of Ur
1014 27 Arugal Must Die
1098 25 Deathstalkers in Shadowfang
#Shadowglen
456 2 The Balance of Nature
457 3 The Balance of Nature
458 1 The Woodland Protector
459 3 The Woodland Protector
916 4 Webwood Venom
917 5 Webwood Egg
920 5 Tenaron's Summons
921 5 Crown of the Earth
928 5 Crown of the Earth
3519 4 A Friend in Need
3521 4 Iverron's Antidote
3522 4 Iverron's Antidote
4495 4 A Good Friend
5842 1 Welcome!
#Shaman
63 23 Call of Water
96 23 Call of Water
100 23 Call of Water
220 23 Call of Water
972 20 Water Sapta
1103 23 Call of Water
1462 4 Earth Sapta
1463 4 Earth Sapta
1464 13 Fire Sapta
1516 4 Call of Earth
1517 4 Call of Earth
1518 4 Call of Earth
1519 4 Call of Earth
1520 4 Call of Earth
1521 4 Call of Earth
1522 10 Call of Fire
1523 10 Call of Fire
1524 11 Call of Fire
1525 12 Call of Fire
1526 13 Call of Fire
1527 13 Call of Fire
1528 20 Call of Water
1529 20 Call of Water
1530 22 Call of Water
1531 30 Call of Air
1532 30 Call of Air
1534 23 Call of Water
1535 22 Call of Water
1536 22 Call of Water
2983 10 Call of Fire
2984 10 Call of Fire
2985 20 Call of Water
2986 20 Call of Water
3084 1 Rune-Inscribed Tablet
3089 1 Rune-Inscribed Parchment
3093 1 Rune-Inscribed Note
7667 60 Material Assistance
8258 60 The Darkreaver Menace
8410 50 Elemental Mastery
8411 50 Mastering the Elements
8412 52 Spirit Totem
8413 52 Da Voodoo
79358 43 Storm, Earth, and Fire
79360 33 Elemental Aid
79361 43 Storm, Earth, and Fire
79364 33 Eyes on the Sky
79365 40 With Wind Beneath Your Wings
79366 40 Heed My Call
79442 40 The Tempest's Weapons
92484 2 Embracing the Elements
94373 4 Call of Earth
94374 4 Call of Earth
94375 4 Call of Earth
94449 10 Call of Fire
94465 11 Call of Fire
94466 14 Call of Fire
94467 14 Call of Fire
94468 14 Call of Fire
94472 4 Earth Sapta
94473 13 Fire Sapta
94494 20 Call of Water
94495 22 Call of Water
94497 22 Call of Water
94499 22 Call of Water
94500 23 Call of Water
94501 23 Call of Water
94502 23 Call of Water
94503 23 Call of Water
94505 23 Call of Water
94616 20 Water Sapta
94789 30 Call of Air
95753 45 Challenge of the Desert Wolf
96016 40 The Tempest's Weapons
96135 40 Heed My Call
96136 35 Call of Air
96243 4 Call of Earth
96264 33 Elemental Aid
97168 60 Material Assistance
97243 10 Call of Fire
97244 10 Call of Fire
97245 10 Call of Fire
97257 10 Call of Fire
98517 10 Call of Fire
98581 1 Archaic Rune
#Shen'dralas
92841 40 Valley of Bones
92844 42 Mountain of Bones
92846 40 Outcast Necromancers
92847 42 Corrupting Tears
92873 41 Proof of Concept
92893 42 No Mercy for the Weak
92894 40 Bone Raising
92914 43 Strange Pylons
93034 38 Valley of Bones
93035 38 Ravaging Ravagers
93037 40 Outing Outcasts
93041 38 Facing the Truth
93058 42 Saving Our Own
93062 42 Bone Burying
93066 43 Bristleback Retreat
93072 43 Long-Term Solutions
93122 43 Checking Things Out
93125 43 Going Home
93129 43 Threat of Starvation
93188 43 Return to Orgrul
93341 43 Forlorn Gardens
93362 43 What They've Done to My Peonies
93394 43 Meeting the Magister
93450 42 Phantasmal Problems
93546 42 Spectral Iron Ore
93574 45 Corpsefeeder's Carapace
93594 43 Word of the Woods
93606 45 Not on Squealing Terms
93609 45 Forlorn Necklace
96010 41 Fragments of the Pylons
96018 43 Powering the Pylons
96060 42 Tempered Expectations
99257 43 A Heart of Crystal
99258 43 Mana Mania
#Silithus
1125 55 The Spirits of Southwind
1126 57 Hive in the Tower
6844 57 Umber, Archivist
8277 55 Deadly Desert Venom
8278 57 Noggle's Last Hope
8279 60 The Twilight Lexicon
8280 55 Securing the Supply Lines
8281 57 Stepping Up Security
8282 58 Noggle's Lost Satchel
8283 59 Wanted - Deathclasp, Terror of the Sands
8284 58 The Twilight Mystery
8285 59 The Deserter
8286 60 What Tomorrow Brings
8287 60 A Terrible Purpose
8301 60 The Path of the Righteous
8302 60 The Hand of the Righteous
8303 60 Anachronos
8304 60 Dearest Natalia
8305 60 Long Forgotten Memories
8306 60 Into The Maw of Madness
8308 60 Brann Bronzebeard's Lost Letter
8309 60 Glyph Chasing
8310 60 Breaking the Code
8314 60 Unraveling the Mystery
8315 60 The Calling
8316 60 Armaments of War
8318 60 Secret Communication
8319 60 Encrypted Twilight Texts
8320 60 Twilight Geolords
8321 60 Vyral the Vile
8323 59 True Believers
8324 59 Still Believing
8331 60 Aurel Goldleaf
8332 60 Dukes of the Council
8333 60 Medallion of Station
8341 60 Lords of the Council
8342 60 Twilight Ring of Lordship
8343 60 Goldleaf's Discovery
8348 60 Signet of the Dukes
8349 60 Bor Wildmane
8351 60 Bor Wishes to Speak
8352 60 Scepter of the Council
8361 60 Abyssal Contacts
8362 60 Abyssal Crests
8363 60 Abyssal Signets
8364 60 Abyssal Scepters
8376 60 Armaments of War
8377 60 Armaments of War
8378 60 Armaments of War
8379 60 Armaments of War
8380 60 Armaments of War
8381 60 Armaments of War
8382 60 Armaments of War
8496 60 Bandages for the Field
8497 60 Desert Survival Kits
8498 60 Twilight Battle Orders
8501 60 Target: Hive'Ashi Stingers
8502 60 Target: Hive'Ashi Workers
8507 60 Field Duty
8508 60 Field Duty Papers
8519 60 A Pawn on the Eternal Board
8534 60 Hive'Zora Scout Report
8535 60 Hoary Templar
8536 60 Earthen Templar
8537 60 Crimson Templar
8538 60 The Four Dukes
8539 60 Target: Hive'Zora Hive Sisters
8540 60 Boots for the Guard
8541 60 Grinding Stones for the Guard
8548 60 Volunteer's Battlegear
8572 60 Veteran's Battlegear
8573 60 Champion's Battlegear
8574 60 Stalwart's Battlegear
8687 60 Target: Hive'Zora Tunnelers
8731 60 Field Duty
8732 60 Field Duty Papers
8737 60 Azure Templar
8738 60 Hive'Regal Scout Report
8739 60 Hive'Ashi Scout Report
8740 60 Twilight Marauders
8743 60 Bang a Gong!
8745 60 Treasure of the Timeless One
8770 60 Target: Hive'Ashi Defenders
8771 60 Target: Hive'Ashi Sandstalkers
8772 60 Target: Hive'Zora Waywatchers
8773 60 Target: Hive'Zora Reavers
8774 60 Target: Hive'Regal Ambushers
8775 60 Target: Hive'Regal Spitfires
8776 60 Target: Hive'Regal Slavemakers
8777 60 Target: Hive'Regal Burrowers
8778 60 The Ironforge Brigade Needs Explosives!
8779 60 Scrying Materials
8780 60 Armor Kits for the Field
8781 60 Arms for the Field
8782 60 Uniform Supplies
8783 60 Extraordinary Materials
8785 60 The Orgrimmar Legion Needs Mojo!
8786 60 Arms for the Field
8787 60 Armor Kits for the Field
8800 60 Cenarion Battlegear
8804 60 Desert Survival Kits
8805 60 Boots for the Guard
8806 60 Grinding Stones for the Guard
8807 60 Scrying Materials
8808 60 Uniform Supplies
8809 60 Extraordinary Materials
8810 60 Bandages for the Field
8829 60 The Ultimate Deception
8856 0 Desert Survival Kits
8857 60 Secrets of the Colossus - Ashi
8858 60 Secrets of the Colossus - Regal
8859 60 Secrets of the Colossus - Zora
9023 60 The Perfect Poison
9248 60 A Humble Offering
9338 60 Allegiance to Cenarion Circle
9415 60 Report to Marshal Bluewall
9416 60 Report to General Kirika
9419 60 Scouring the Desert
9422 60 Scouring the Desert
#Silverpine Forest
99 15 Arugal's Folly
421 10 Prove Your Worth
422 11 Arugal's Folly
423 14 Arugal's Folly
424 15 Arugal's Folly
425 12 Ivar the Foul
428 12 Lost Deathstalkers
429 11 Wild Hearts
430 11 Return to Quinn
435 11 Escorting Erland
437 14 The Dead Fields
438 16 The Decrepit Ferry
439 16 Rot Hide Clues
440 16 The Engraved Ring
441 16 Raleigh and the Undercity
442 24 Assault on Fenris Isle
443 17 Rot Hide Ichor
444 17 Rot Hide Origins
446 16 Thule Ravenclaw
447 12 A Recipe For Death
448 16 Report to Hadrec
449 11 The Deathstalkers' Report
450 15 A Recipe For Death
451 18 A Recipe For Death
452 15 Pyrewood Ambush
460 17 Resting in Pieces
461 18 The Hidden Niche
477 14 Border Crossings
478 14 Maps and Runes
479 16 Ambermill Investigations
480 22 The Weaver
481 14 Dalar's Analysis
482 14 Dalaran's Intentions
491 18 Wand to Bethor
493 20 Journey to Hillsbrad Foothills
516 21 Beren's Peril
530 20 A Husband's Revenge
3221 12 Speak with Renferrel
6321 10 Supplying the Sepulcher
6322 10 Michael Garrett
6323 10 Ride to the Undercity
6324 10 Return to Podrig
91920 11 Wild Eyes
91921 11 Return to Quinn (Again)
95883 23 The Tortured Soul
95884 23 The Offering Stone
95885 23 The Offering of Blood
95981 20 Watching the Roads
98298 16 Arugal's Folly
98299 20 Stop the Spread
#South Seas
84137 60 Mechanical Romance
84138 60 Frosty Favors
84213 62 Rift Away
#Special
171 60 A Warden of the Alliance
172 60 Children's Week
558 60 Jaina's Autograph
910 60 Down at the Docks
911 60 Gateway to the Frontier
915 60 You Scream, I Scream...
925 60 Cairne's Hoofprint
1468 60 Children's Week
1479 60 The Bough of the Eternals
1558 60 The Stonewrought Dam
1687 60 Spooky Lighthouse
1800 60 Lordaeron Throne Room
3861 1 CLUCK!
4822 60 You Scream, I Scream...
5502 60 A Warden of the Horde
60860 60 Your Reward has Arrived!
60870 60 A Special Gift
97583 1 WRIGGLE.
#Stonetalon Mountains
1057 27 Reclaiming the Charred Vale
1058 26 Jin'Zil's Forest Magic
1059 27 Reclaiming the Charred Vale
1061 17 The Spirits of Stonetalon
1062 19 Goblin Invaders
1063 18 The Elder Crone
1068 23 Shredding Machines
1071 21 A Gnome's Respite
1072 21 An Old Colleague
1073 21 Ineptitude + Chemicals = Fun
1074 21 Ineptitude + Chemicals = Fun
1075 21 A Scroll from Mauren
1076 21 Devils in Westfall
1077 21 Special Delivery for Gaxim
1078 26 Retrieval for Mauren
1079 22 Covert Ops - Alpha
1080 22 Covert Ops - Beta
1081 28 Reception from Tyrande
1082 22 Update for Sentinel Thenysil
1083 26 Enraged Spirits
1084 28 Wounded Ancients
1087 25 Cenarius' Legacy
1088 29 Ordanus
1089 29 The Den
1090 22 Gerenzo's Orders
1091 22 Kaela's Update
1092 22 Gerenzo's Orders
1093 21 Super Reaper 6000
1094 21 Further Instructions
1095 27 Further Instructions
1096 27 Gerenzo Wrenchwhistle
5881 28 Calling in the Reserves
6282 26 Harpies Threaten
6283 26 Bloodfury Bloodline
6284 21 Arachnophobia
6301 23 Cycle of Rebirth
6381 25 New Life
6393 25 Elemental War
6401 18 Kaya's Alive
6421 18 Boulderslide Ravine
6461 19 Blood Feeders
6481 20 Earthen Arise
6523 18 Protect Kaya
6542 19 Report to Kadrak
6548 18 Avenge My Village
6629 18 Kill Grundig Darkcloud
79974 32 Wet Job
79980 24 Scramble
80001 40 Rekindle
86574 24 Stonetalon Supply Run
86576 26 Bloodfury Trinkets
97446 40 Your First Riding Kodo
97538 26 Pigments for Paints
#Stonewrought Dam
79975 32 Eagle's Fist
#Stormwind City
212 40 A Meal Served Cold
332 2 Wine Shop Advert
333 2 Harlan Needs a Resupply
334 2 Package for Thurman
335 30 A Noble Brew
336 30 A Noble Brew
343 24 Speaking of Fortitude
344 24 Brother Paxton
345 24 Ink Supplies
346 24 Return to Kristoff
347 24 Rethban Ore
350 31 Look to an Old Friend
353 15 Stormpike's Delivery
373 22 The Unsent Letter
389 22 Bazil Thredd
392 29 The Curious Visitor
393 29 Shadow of the Past
394 31 The Head of the Beast
395 31 Brotherhood's End
396 31 An Audience with the King
397 30 You Have Served Us Well
399 15 Humble Beginnings
434 31 The Attack!
538 38 Southshore
540 38 Preserving Knowledge
542 38 Return to Milton
543 40 The Perenolde Tiara
579 1 Stormwind Library
690 32 Malin's Request
1015 55 The New Frontier
1097 15 Elmore's Task
1241 28 The Missing Diplomat
1242 28 The Missing Diplomat
1243 28 The Missing Diplomat
1244 30 The Missing Diplomat
1245 30 The Missing Diplomat
1246 31 The Missing Diplomat
1247 31 The Missing Diplomat
1248 33 The Missing Diplomat
1249 33 The Missing Diplomat
1250 33 The Missing Diplomat
1264 33 The Missing Diplomat
1265 35 The Missing Diplomat
1266 36 The Missing Diplomat
1267 38 The Missing Diplomat
1274 28 The Missing Diplomat
1301 35 James Hyal
1324 38 The Missing Diplomat
1363 41 Mazen's Behest
1364 41 Mazen's Behest
1447 31 The Missing Diplomat
1448 43 In Search of The Temple
1449 43 To The Hinterlands
1477 45 Vital Supplies
2745 31 Infiltrating the Castle
2746 31 Items of Some Consequence
3765 24 The Corruption Abroad
3787 50 Jonespyre's Request
3789 50 Assisting Arch Druid Staghelm
5048 52 Good Natured Emma
5066 50 A Call to Arms: The Plaguelands!
6182 60 The First and the Last
6183 60 Honor the Dead
6186 60 The Blightcaller Cometh
6402 60 Stormwind Rendezvous
6403 60 The Great Masquerade
6501 60 The Dragon's Eye
7495 60 Victory for the Alliance
7496 60 Celebrating Good Times
7497 60 The Journey Has Just Begun
7781 60 The Lord of Blackrock
7782 60 The Lord of Blackrock
7791 60 A Donation of Wool
7793 60 A Donation of Silk
7794 60 A Donation of Mageweave
7795 60 A Donation of Runecloth
7796 60 Additional Runecloth
78124 20 Nar'thalas Almanac
78127 20 The Dalaran Digest
78142 20 Bewitchments and Glamours
78143 20 Secrets of the Dreamers
78145 20 Arcanic Systems Manual
78146 20 Goaz Scrolls
78147 20 Crimes Against Anatomy
78148 20 Runes of the Sorcerer-Kings
78149 20 Fury of the Land
78150 20 Friend of the Library
79091 20 Archmage Antonidas: The Unabridged Autobiography
79092 20 Archmage Theocritus' Research Journal
79093 20 Rumi of Gnomeregan: The Collected Works
79094 20 The Lessons of Ta'zo
79095 20 The Apothecary's Metaphysical Primer
79096 20 Ataeric: On Arcane Curiosities
79097 20 Baxtan: On Destructive Magics
79535 35 Basilisks: Should Petrification be Feared?
79536 35 Greater Friend of the Library
79947 35 Geomancy: The Stone-Cold Truth
79948 35 Defensive Magics 101
79949 35 A Web of Lies: Debunking Myths and Legends
79950 35 Demons and You
79951 35 Mummies: A Guide to the Unsavory Undead
79952 35 RwlRwlRwlRwl!
79953 35 A Ludite's Guide to Caring for Your Demonic Pet
81947 45 Sanguine Sorcery
81949 45 Legends of the Tidesages
81951 45 The Liminal and the Arcane
81952 45 Everyday Etiquette
81953 45 Stonewrought Design
81954 45 Venomous Journeys
81955 45 A Mind of Metal
81956 45 Conjurer's Codex
82208 45 Greater Friend of the Library
84377 60 End of the Dark Horde
84394 58 Greater Friend of the Library
84395 60 Undead Potatoes
84396 60 Magma or Lava?
84397 60 Northern Kalimdor - A Comprehensive Guide
84398 60 A Study of the Light
84399 60 Ka-Boom!
84400 60 The Knight and the Lady
84401 60 Scourge: Undead Menace or Misunderstood?
84402 60 Necromancy 101
93963 13 Exploring the Alliance
94947 13 Welcome to Azeroth
95065 12 Fishin' Time
95264 53 Shaw Needs To Know
97220 15 Philmor's Favor
97222 15 Gatehouse Goods
97234 18 Reading Room
97237 18 Shelf Picked
97883 60 End of the Dark Horde
97914 17 Expanding Horizons
98190 25 A Friend of the Family
98191 25 A Friend of the Family
98219 30 The Shamed Lieutenant
#Stranglethorn Vale
185 31 Tiger Mastery
186 33 Tiger Mastery
187 35 Tiger Mastery
188 37 Tiger Mastery
189 35 Bloodscalp Ears
190 31 Panther Mastery
191 33 Panther Mastery
192 38 Panther Mastery
193 40 Panther Mastery
194 34 Raptor Mastery
195 36 Raptor Mastery
196 41 Raptor Mastery
197 43 Raptor Mastery
198 32 Supplies to Private Thorsen
200 35 Bookie Herod
201 32 Investigate the Camp
202 40 Colonel Kurzen
203 33 The Second Rebellion
204 34 Bad Medicine
205 40 Troll Witchery
206 46 Mai'Zoth
207 38 Kurzen's Mystery
208 43 Big Game Hunter
209 42 Skullsplitter Tusks
210 37 Krazek's Cookery
213 36 Hostile Takeover
215 33 Jungle Secrets
328 37 The Hidden Key
329 37 The Spy Revealed!
330 37 Patrol Schedules
331 37 Report to Doren
338 40 The Green Hills of Stranglethorn
339 40 Chapter I
340 40 Chapter II
341 40 Chapter III
342 40 Chapter IV
348 45 Stranglethorn Fever
349 45 Stranglethorn Fever
568 36 The Defense of Grom'gol
569 37 The Defense of Grom'gol
570 38 Mok'thardin's Enchantment
571 41 Mok'thardin's Enchantment
572 41 Mok'thardin's Enchantment
573 44 Mok'thardin's Enchantment
574 38 Special Forces
575 31 Supply and Demand
576 42 Keep An Eye Out
577 36 Some Assembly Required
578 37 The Stone of the Tides
580 50 Whiskey Slim's Lost Grog
581 34 Hunt for Yenniku
582 37 Headhunting
583 30 Welcome to the Jungle
584 41 Bloodscalp Clan Heads
585 40 Speaking with Nezzliok
586 46 Speaking with Gan'zulah
587 41 Up to Snuff
588 45 The Fate of Yenniku
589 45 The Singing Crystals
591 46 The Mind's Eye
592 46 Saving Yenniku
593 46 Filling the Soul Gem
594 45 Message in a Bottle
595 41 The Bloodsail Buccaneers
596 37 Bloody Bone Necklaces
597 41 The Bloodsail Buccaneers
598 42 Split Bone Necklace
599 41 The Bloodsail Buccaneers
600 41 Venture Company Mining
601 37 Water Elementals
602 37 Magical Analysis
603 37 Ansirem's Key
604 43 The Bloodsail Buccaneers
605 35 Singing Blue Shards
606 41 Scaring Shaky
607 41 Return to MacKinley
608 45 The Bloodsail Buccaneers
609 44 Voodoo Dues
610 39 "Pretty Boy" Duncan
611 40 The Curse of the Tides
613 44 Cracking Maury's Foot
614 51 The Captain's Chest
615 51 The Captain's Cutlass
616 37 The Haunted Isle
617 43 Akiris by the Bundle
618 50 Facing Negolash
619 52 Enticing Negolash
621 44 Zanzil's Secret
622 37 Return to Corporal Kaleb
623 43 Akiris by the Bundle
624 43 Cortello's Riddle
625 43 Cortello's Riddle
626 51 Cortello's Riddle
627 37 Favor for Krazek
628 38 Excelsior
629 37 The Vile Reef
630 51 Message in a Bottle
638 37 Trollbane
1036 60 Avast Ye, Scallywag
1127 44 Fool's Stout
3625 58 Enchanted Azsharite Fel Weaponry
3626 58 Return to the Blasted Lands
4621 60 Avast Ye, Admiral!
7810 55 Arena Master
7838 55 Arena Grandmaster
8551 47 The Captain's Chest
8552 50 The Monogrammed Sash
8553 50 The Captain's Cutlass
8554 50 Facing Negolash
9259 60 Traitor to the Bloodsail
9272 55 Dressing the Part
93443 36 Lost Shipping Crate
95141 38 Report to Rog'mar
95384 40 Partial Mystical Notes
95748 40 The Gurubashi Legends of Old
95770 40 Locating the Lost City
95773 37 Enemies in the Water
95786 40 An Acquaintance in Southshore
96075 60 In Demand - Blackrock Legal Records
96076 60 In Demand - Ancient Elven Curiosities
96078 40 A Tale Spun Around the Fire
97047 38 The Cook in the Cage
97048 38 Returning to Port
97328 35 Anything of Value
97329 35 Where's the Key?
97331 35 Zimmix's Great Escape
97332 41 Twice Misplaced Trust
97386 44 The Offense of Grom'gol
97405 44 Noise Complaints
97420 36 Reduce, Reuse, Reconcile
97453 38 Weed Whacked
98463 33 Talk of the Town
#Stratholme
5122 60 The Medallion of Faith
5125 60 Aurius' Reckoning
5212 60 The Flesh Does Not Lie
5213 60 The Active Agent
5214 60 The Great Fras Siabi
5243 60 Houses of the Holy
5251 60 The Archivist
5262 60 The Truth Comes Crashing Down
5263 60 Above and Beyond
5282 60 The Restless Souls
5463 60 Menethil's Gift
5848 60 Of Love and Family
6163 60 Ramstein
8945 60 Dead Man's Plea
8968 60 The Left Piece of Lord Valthalak's Amulet
8991 60 The Right Piece of Lord Valthalak's Amulet
#Sunken Temple
1445 50 The Temple of Atal'Hakkar
1446 53 Jammal'an the Prophet
1475 50 Into The Temple of Atal'Hakkar
3373 55 The Essence of Eranikus
3380 51 The Sunken Temple
3446 51 Into the Depths
3447 51 Secret of the Circle
3528 53 The God Hakkar
4146 52 Zapper Fuel
8733 60 Eranikus, Tyrant of the Dream
#Swamp of Sorrows
698 40 Lack of Surplus
699 42 Lack of Surplus
1116 36 Dream Dust in the Swamp
1389 35 Draenethyst Crystals
1392 39 Noboru the Cudgel
1393 38 Galen's Escape
1396 37 Encroaching Wildlife
1398 42 Driftwood
1418 35 Neeka Bloodscar
1421 35 The Lost Caravan
1422 45 Threat From the Sea
1423 40 The Lost Supplies
1424 43 Pool of Tears
1425 42 Deliver the Shipment
1426 43 Threat From the Sea
1427 43 Threat From the Sea
1428 45 Continued Threat
1429 44 The Atal'ai Exile
1430 44 Fresh Meat
2622 50 The Missing Orders
2623 55 The Swamp Talker
3374 55 The Essence of Eranikus
3512 55 In Eranikus' Own Words
93176 35 My Little Friends
93429 35 Blood of My Blood
93430 35 Taking the Bait Back
93464 38 The Visiting Mage
93585 34 This Light of Mine
93663 35 Lost in Transit
94929 38 Deliver the Second Shipment
#Tailoring
3379 50 Shadoweaver
3385 50 The Undermarket
3402 50 The Undermarket
#Tanaris
10 48 The Scrimshank Redemption
32 48 Rise of the Silithid
82 47 Noxious Lair Investigation
110 48 Insect Part Analysis
113 48 Insect Part Analysis
162 49 Rise of the Silithid
243 46 Into the Field
351 48 Find OOX-17/TN!
379 46 Slake That Thirst
648 48 Rescue OOX-17/TN!
654 46 Tanaris Field Sampling
841 46 Another Power Source?
992 46 Gadgetzan Water Survey
1560 50 Tooga's Quest
1690 43 Wastewander Justice
1691 44 More Wastewander Justice
1707 44 Water Pouch Bounty
1878 44 Water Pouch Bounty
2605 49 The Thirsty Goblin
2606 49 In Good Taste
2641 49 Sprinkle's Secret Ingredient
2661 49 Delivery for Marin
2662 49 Noggenfogger Elixir
2741 60 The Super Egg-O-Matic
2747 60 An Extraordinary Egg
2748 60 A Fine Egg
2749 60 An Ordinary Egg
2750 60 A Bad Egg
2781 46 WANTED: Caliph Scorpidsting
2872 45 Stoley's Debt
2873 45 Stoley's Shipment
2874 45 Deliver to MacKinley
2875 45 WANTED: Andre Firebeard
2876 45 Ship Schedules
2954 50 The Stone Watcher
3022 47 Handle With Care
3161 48 Gahz'ridian
3362 50 Thistleshrub Valley
3444 51 The Stone Circle
3520 44 Screecher Spirits
4496 53 Bungle in the Jungle
4504 54 Super Sticky
4507 54 Pawn Captures Queen
4508 54 Calm Before the Storm
4509 54 Calm Before the Storm
5801 57 Fire Plume Forged
5802 57 Fire Plume Forged
5863 49 The Dunemaul Compound
8182 58 The Hand of Rastakhan
8365 45 Pirate Hats Ahoy!
8366 45 Southsea Shakedown
8555 60 The Charge of the Dragonflights
8576 60 Translating the Ledger
8577 60 Stewvul, Ex-B.F.F.
8584 60 Never Ask Me About My Business
8585 60 The Isle of Dread!
8586 60 Dirge's Kickin' Chimaerok Chops
8587 60 Return to Narain
8597 60 Draconic for Dummies
8598 60 rAnS0m
8599 60 Love Song for Narain
8606 60 Decoy!
8620 60 The Only Prescription
8728 60 The Good News and The Bad News
8742 60 The Might of Kalimdor
8747 60 The Path of the Protector
8748 60 The Path of the Protector
8749 60 The Path of the Protector
8750 60 The Path of the Protector
8751 60 The Protector of Kalimdor
8752 60 The Path of the Conqueror
8753 60 The Path of the Conqueror
8754 60 The Path of the Conqueror
8755 60 The Path of the Conqueror
8756 60 The Qiraji Conqueror
8757 60 The Path of the Invoker
8758 60 The Path of the Invoker
8759 60 The Path of the Invoker
8760 60 The Path of the Invoker
8761 60 The Grand Invoker
8764 60 The Changing of Paths - Protector No More
8765 60 The Changing of Paths - Invoker No More
8766 60 The Changing of Paths - Conqueror No More
8893 47 The Super Egg-O-Matic
8921 60 The Ectoplasmic Distiller
8922 60 A Supernatural Device
8923 60 A Supernatural Device
8924 60 Hunting for Ectoplasm
8925 60 A Portable Power Source
8928 60 A Shifty Merchant
9268 60 War at Sea
95144 38 Overseas Delivery
97530 47 Dunemaul Dues
97534 45 Gritty Business
97536 45 Gnomish Garbage
97540 50 Oasis
#Teldrassil
475 6 A Troubling Breeze
476 6 Gnarlpine Corruption
483 9 The Relics of Wakening
486 12 Ursal the Mauler
487 8 The Road to Darnassus
488 5 Zenn's Bidding
489 7 Seek Redemption!
490 8 Bounty: Gnarlpine Furbolg
918 7 Timberling Seeds
919 7 Timberling Sprouts
922 7 Rellian Greenspyre
923 9 Tumors
927 12 The Moss-twined Heart
929 5 Crown of the Earth
930 10 The Glowing Fruit
931 10 The Shimmering Frond
932 8 Twisted Hatred
933 9 Crown of the Earth
934 11 Crown of the Earth
935 11 Crown of the Earth
937 11 The Enchanted Glade
938 12 Mist
940 11 Teldrassil
941 12 Planting the Heart
997 5 Denalan's Earth
2159 5 Dolanaar Delivery
2399 10 The Sprouted Fronds
2438 6 The Emerald Dreamcatcher
2459 8 Ferocitas the Dream Eater
2498 9 Return to Denalan
2499 9 Oakenscowl
2541 8 The Sleeping Druid
2561 10 Druid of the Claw
7383 11 Crown of the Earth
8734 60 Tyrande and Remulos
87288 7 Soft Saber Pelts
97236 5 Fang of Githyiss
97977 3 Nature's Call
98046 11 Crown of the Earth
98065 11 Crown of the Earth
98392 12 Darkness in the Glade
98398 12 The Oracle Tree
98403 12 Twisted Hatred
99046 9 The Lost Runner
99047 9 Not Dead Yet
99050 10 The Great Tree Provides
99053 10 Escaping Ban'ethil
99073 10 Easing Suffering
#The Barrens
819 15 Chen's Empty Keg
821 15 Chen's Empty Keg
822 24 Chen's Empty Keg
843 23 Gann's Reclamation
844 12 Plainstrider Menace
845 13 The Zhevra
846 26 Revenge of Gann
848 15 Fungal Spores
849 26 Revenge of Gann
850 16 Kolkar Leaders
851 18 Verog the Dervish
852 19 Hezrul Bloodmark
853 15 Apothecary Zamah
855 14 Centaur Bracers
857 30 The Tear of the Moons
858 18 Ignition
860 10 Sergra Darkthorn
863 18 The Escape
865 18 Raptor Horns
867 15 Harpy Raiders
868 22 Egg Hunt
869 13 Raptor Thieves
870 13 The Forgotten Pools
871 12 Disrupt the Attacks
872 15 The Disruption Ends
873 27 Isha Awak
874 27 Mahren Skyseer
875 16 Harpy Lieutenants
876 20 Serena Bloodfeather
877 16 The Stagnant Oasis
878 21 Tribes at War
879 25 Betrayal from Within
880 16 Altered Beings
881 16 Echeyakee
882 19 Ishamuhale
883 22 Lakota'mani
884 24 Owatanka
885 25 Washte Pawne
886 10 The Barrens Oases
887 14 Southsea Freebooters
888 16 Stolen Booty
889 20 Spirit of the Wind
890 14 The Missing Shipment
891 20 The Guns of Northwatch
892 14 The Missing Shipment
893 24 Weapons of Choice
894 14 Samophlange
895 16 WANTED: Baron Longshore
896 18 Miner's Fortune
897 24 The Harvester
898 20 Free From the Hold
899 20 Consumed by Hatred
900 14 Samophlange
901 14 Samophlange
902 16 Samophlange
903 15 Prowlers of the Barrens
905 17 The Angry Scytheclaws
906 25 Betrayal from Within
907 18 Enraged Thunder Lizards
913 20 Cry of the Thunderhawk
1060 20 Letter to Jin'Zil
1069 20 Deepmoss Spider Eggs
1145 33 The Swarm Grows
1153 29 A New Ore Sample
1483 21 Ziz Fizziks
1492 11 Wharfmaster Dizzywig
3261 18 Jorn Skyseer
3281 18 Stolen Silver
3301 15 Mura Runetotem
3369 25 In Nightmares
3370 25 In Nightmares
3513 25 The Runed Scroll
3514 29 Horde Presence
3921 14 Wenikee Boltbucket
3922 15 Nugget Slugs
3923 18 Rilli Greasygob
3924 19 Samophlange Manual
4021 20 Counterattack!
4921 20 Lost in Battle
5041 14 Supplies for the Crossroads
5042 20 Agamaggan's Strength
5043 20 Agamaggan's Agility
5044 20 Wisdom of Agamaggan
5045 20 Rising Spirit
5046 20 Razorhide
5052 21 Blood Shards of Agamaggan
6361 10 A Bundle of Hides
6362 10 Ride to Thunder Bluff
6363 10 Tal the Wind Rider Master
6364 10 Return to Jahan
6365 10 Meats to Orgrimmar
6382 20 The Ashenvale Hunt
6384 10 Ride to Orgrimmar
6385 10 Doras the Wind Rider Master
6386 10 Return to the Crossroads.
6541 19 Report to Kadrak
6543 19 The Warsong Reports
9267 60 Mending Old Wounds
79007 22 ... and that note you found
79192 24 Stepping Stones
92706 20 WANTED: Bruuz
95494 18 Bruised Pride and Lion Hides
95495 18 The Hermit Tanner
95507 18 Vrang's Game
95508 18 Unwelcome Guests
95621 18 Trouble in the Valley
95774 20 Her Name Is Olgra
95819 60 Sign Me Up!
96339 60 Legacy Reward: Replica Ironforge Air Rifle
96383 60 Legacy Reward: Spectral Bear Cub
97003 21 Chol'aruk the Ravener
97005 21 Chol'aruk the Ravener
97250 23 Wrongly Blamed, Justly Corrected
97253 15 Parts and Pieces
98024 13 Journey to the Crossroads
98093 23 Field to Clear
98248 60 Shipping Label
100361 60 You're Hired!
#The Deadmines
166 22 The Defias Brotherhood
167 20 Oh Brother. . .
168 18 Collecting Memories
214 17 Red Silk Bandanas
2040 20 Underground Assault
92753 18 Destruction in Deadmines
#The Drowned City
95775 40 The Drowned City
95776 38 The Only Good Brinescale...
95787 40 Take Two With Water
95788 40 Magics of the Drowned City
95789 40 Shady Saltseers
95791 40 The Saltseer Captain
96774 40 Ancient Gurubashi Idol
97130 40 Ancient Gurubashi Secrets
#The Hall of Thanes
96393 16 Old Ironforge Incursion
96394 15 The Restless Dead
96403 15 Important Heirlooms
#The Hinterlands
77 48 A Sticky Situation
485 48 Find OOX-09/HL!
836 48 Rescue OOX-09/HL!
1444 44 Return to Fel'Zerul
1450 43 Gryphon Master Talonaxe
1451 43 Rhapsody Shindigger
1452 43 Rhapsody's Kalimdor Kocktail
1469 43 Rhapsody's Tale
2742 47 Rin'ji is Trapped!
2782 47 Rin'ji's Secret
2877 48 Skulk Rock Clean-up
2880 45 Troll Necklace Bounty
2881 45 Troll Necklace Bounty
2932 42 Grim Message
2933 43 Venom Bottles
2934 45 Undamaged Venom Sac
2935 45 Consult Master Gadrin
2937 55 Summoning Shadra
2938 55 Venom to the Undercity
2988 45 Witherbark Cages
2989 48 The Altar of Zul
2990 47 Thadius Grimshade
2992 47 The Divination
2993 47 Return to the Hinterlands
2994 53 Saving Sharpbeak
4787 50 The Ancient Egg
7815 50 Snapjaws, Mon!
7816 48 Gammerita, Mon!
7828 48 Stalking the Stalkers
7829 48 Hunt the Savages
7830 48 Avenging the Fallen
7839 48 Vilebranch Hooligans
7840 49 Lard Lost His Lunch
7841 48 Message to the Wildhammer
7842 48 Another Message to the Wildhammer
7843 50 The Final Message to the Wildhammer
7844 48 Cannibalistic Cousins
7845 51 Kidnapped Elder Torntusk!
7846 51 Recover the Key!
7847 51 Return to Primal Torntusk
7849 50 Separation Anxiety
7850 50 Dark Vessels
7861 51 Wanted: Vile Priestess Hexx and Her Minions
7862 51 Job Opening: Guard Captain of Revantusk Village
8273 47 Oran's Gratitude
81786 52 Hinterlands Mission I: Defeat Moonkin
81787 52 Hinterlands Mission II: Defeat Giant Turtles
81788 52 Hinterlands Mission III: Defeat Dragonkin
81789 52 Hinterlands Mission IV: Dragon Intelligence
81817 52 Hinterlands Mission V: Turtle Intelligence
81820 52 Hinterlands Mission VI: Moonkin Intelligence
81826 52 Hinterlands Mission VII: Recover Star-Touched Dragonegg
81830 52 Hinterlands Mission VIII: Recover Elunar Relic
81832 52 Hinterlands Mission IX: Recover Dreampearl
81833 52 Hinterlands Mission X: Star Lotus
81834 52 Hinterlands Mission XI: Starsilver Ore
81835 52 Hinterlands Mission XII: Starshells
81837 52 Hinterlands Mission XIII: Defeat Florius
81838 52 Hinterlands Mission XIV: Defeat Doomkin
81839 52 Hinterlands Mission XV: Defeat Ghamoo-Raja
81850 52 Hinterlands Mission XVI: Rescue Elianar Shadowdrinker
81851 52 Hinterlands Mission XVII: Rescue Serlina Starbright
81852 52 Hinterlands Mission XVIII: Rescue Veanna Cloudsleeper
86616 48 Repurposed Totems
98203 49 Witch Doctor Ti'ik
#The Shaper's Terrace
95790 60 Digestible Research
95924 60 Panic at the Digsite
95925 60 Mapping the Way Forward
95926 60 The Dark Crystal
95928 60 Crystalline Elements
97049 60 Essence of Seeping Slimes
#The Stockade
377 26 Crime and Punishment
378 27 The Fury Runs Deep
386 25 What Comes Around...
387 26 Quell The Uprising
388 26 The Color of Blood
391 29 The Stockade Riots
#Thoradin's Wall
79976 32 This Must Be The Place
#Thousand Needles
1100 34 Lonebrow's Journal
1104 30 Salt Flat Venom
1105 30 Hardened Shells
1106 35 Martek the Exiled
1107 35 Encrusted Tail Fins
1108 39 Indurium
1110 31 Rocket Car Parts
1111 36 Wharfmaster Dizzywig
1112 36 Parts for Kravel
1114 36 Delivery to the Gnomes
1115 36 The Rumormonger
1117 36 Rumors for Kravel
1118 43 Back to Booty Bay
1119 44 Zanzil's Mixture and a Fool's Stout
1120 44 Get the Gnomes Drunk
1121 44 Get the Goblins Drunk
1122 44 Report Back to Fizzlebub
1137 38 News for Fizzle
1147 35 The Swarm Grows
1148 35 Parts of the Swarm
1149 26 Test of Faith
1150 30 Test of Endurance
1151 30 Test of Strength
1152 30 Test of Lore
1154 30 Test of Lore
1159 30 Test of Lore
1175 33 A Bump in the Road
1176 30 Load Lightening
1178 37 Goblin Sponsorship
1179 30 The Brassbolts Brothers
1180 37 Goblin Sponsorship
1181 37 Goblin Sponsorship
1182 37 Goblin Sponsorship
1183 37 Goblin Sponsorship
1184 35 Parts of the Swarm
1186 37 The Eighteenth Pilot
1187 41 Razzeric's Tweaking
1188 41 Safety First
1189 41 Safety First
1190 41 Keeping Pace
1191 41 Zamek's Distraction
1192 42 Indurium Ore
1194 41 Rizzle's Schematics
1394 36 Final Passage
2769 46 The Brassbolts Brothers
4542 25 Message to Freewind Post
4767 29 Wind Rider
4770 29 Homeward Bound
4821 26 Alien Egg
4841 25 Pacify the Centaur
4865 26 Serpent Wild
4881 28 Assassination Plot
4904 29 Free at Last
4966 28 Protect Kanati Greycloud
5062 27 Sacred Fire
5064 28 Grimtotem Spying
5088 28 Arikara
5147 29 WANTED: Arnak Grimtotem
5151 30 Hypercapacitor Gizmo
5361 35 Family Tree
5762 31 Hemet Nesingwary
6627 30 Test of Lore
6628 30 Test of Lore
94930 38 Lost Shipping Crate
98069 31 Stolen Freewind Supplies
98070 30 Stop the Screeching
98155 29 Pristine Pesterhide Pelts
98156 29 Packaged Pristine Pelts
#Thunder Bluff
264 15 Until Death Do Us Part
742 20 The Ashenvale Hunt
744 11 Preparation for Ceremony
768 8 Gathering Leather
769 10 Kodo Hide Bag
1000 55 The New Frontier
1064 18 Forsaken Aid
1065 18 Journey to Tarren Mill
1066 23 Blood of Innocents
1067 23 Return to Thunder Bluff
1086 23 The Flying Machine Airport
1123 55 Rabine Saturna
1130 30 Melor Sends Word
1131 30 Steelsnap
1136 37 Frostmaw
1195 25 The Sacred Flame
1196 29 The Sacred Flame
1197 29 The Sacred Flame
2440 47 The Platinum Discs
2965 50 Portents of Uldum
2966 50 Seeing What Happens
2967 50 Return to Thunder Bluff
2968 50 A Future Task
3761 50 Un'Goro Soil
3762 50 Assisting Arch Druid Runetotem
3782 50 Morrowgrain Research
3786 50 Morrowgrain Research
3804 55 Morrowgrain to Thunder Bluff
7662 1 New Kodo - Teal
7663 1 New Kodo - Green
7820 60 A Donation of Wool
7821 60 A Donation of Silk
7822 60 A Donation of Mageweave
7823 60 A Donation of Runecloth
7825 60 Additional Runecloth
97485 10 Traditions of the Bluff
98251 23 Never Coming Back
#Timbermaw Hold
8461 55 Deadwood of the North
8464 58 Winterfall Activity
8467 55 Feathers for Nafien
8469 56 Beads for Salfa
8481 60 The Root of All Evil
8484 60 The Brokering of Peace
8485 60 The Brokering of Peace
#Tirisfal Glades
354 11 Deaths in the Family
355 10 Speak with Sevren
356 11 Rear Guard Patrol
358 8 Graverobbers
359 9 Forsaken Duties
360 9 Return to the Magistrate
361 7 A Letter Undelivered
362 10 The Haunted Mills
365 7 Fields of Grief
366 8 Return the Book
367 6 A New Plague
368 9 A New Plague
369 11 A New Plague
370 9 At War With The Scarlet Crusade
371 10 At War With The Scarlet Crusade
372 12 At War With The Scarlet Crusade
374 7 Proof of Demise
375 8 The Chill of Death
398 10 WANTED: Maggot Eye
404 6 A Putrid Task
405 8 The Prodigal Lich
407 7 Fields of Grief
408 13 The Family Crypt
409 12 Proving Allegiance
410 10 The Dormant Shade
411 12 The Prodigal Lich Returns
426 8 The Mills Overrun
427 8 At War With The Scarlet Crusade
431 10 Candles of Beckoning
445 10 Delivery to Silverpine Forest
492 11 A New Plague
5481 5 Gordo's Task
5482 6 Doom Weed
5901 55 A Plague Upon Thee
5902 55 A Plague Upon Thee
86784 7 Sticks and Bones
93030 58 The Knight of Mourning
95314 10 That Shadowvale Green Elixir
95328 13 Whispering Horror Residue
96895 13 The Argent Emissary
96896 12 A Righteous Cause
96897 12 The Cult of the Damned
96898 12 Remnants of War
96899 12 Bandarion Keep
96997 40 A Steed in Death as They Were in Life
97203 40 Learning to Ride
97558 11 Hides for the Forsaken
98389 4 A Light in the Darkness
98545 12 Leonid's Letter
99134 6 Discipline
99141 6 Patience
99142 11 Tomb Weed
99144 7 Seeking Refuge
99152 12 As Above, So Below
99153 12 The One That Got Away
99156 13 Rear Guard Patrol
99208 60 Swift as the Wind
99211 60 An Epic Ride
#Treasure Map
2882 45 Cuergo's Gold
#Uldaman
17 42 Uldaman Reagent Run
704 38 Agmond's Fate
709 40 Solution to Doom
721 35 A Sign of Hope
722 40 Amulet of Secrets
1139 45 The Lost Tablets of Will
1360 43 Reclaimed Treasures
2198 41 The Shattered Necklace
2199 41 Lore for a Price
2200 42 Back to Uldaman
2201 43 Find the Gems
2202 42 Uldaman Reagent Run
2204 44 Restoring the Necklace
2240 40 The Hidden Chamber
2278 47 The Platinum Discs
2279 47 The Platinum Discs
2280 47 The Platinum Discs
2283 41 Necklace Recovery
2284 41 Necklace Recovery, Take 2
2318 42 Translating the Journal
2338 42 Translating the Journal
2339 44 Find the Gems and Power Source
2340 44 Deliver the Gems
2341 44 Necklace Recovery, Take 3
2342 43 Reclaimed Treasures
2361 44 Restoring the Necklace
2398 40 The Lost Dwarves
2418 36 Power Stones
3375 42 Replacement Phial
#Un'Goro Crater
974 55 Finding the Source
980 55 The New Springs
3844 52 It's a Secret to Everybody
3845 52 It's a Secret to Everybody
3881 53 Expedition Salvation
3882 51 Roll the Bones
3883 52 Alien Ecology
3884 50 Williden's Journal
3908 52 It's a Secret to Everybody
3909 52 The Videre Elixir
3912 52 Meet at the Grave
3913 52 A Grave Situation
3914 52 Linken's Sword
3941 52 A Gnome's Assistance
3942 54 Linken's Memory
3961 54 Linken's Adventure
3962 56 It's Dangerous to Go Alone
4005 54 Aquementas
4084 55 Silver Heart
4141 52 Muigin and Larion
4142 52 A Visit to Gregan
4143 52 Haze of Evil
4144 53 Bloodpetal Sprouts
4145 52 Larion and Muigin
4147 52 Marvon's Workshop
4148 53 Bloodpetal Zapper
4243 53 Chasing A-Me 01
4244 53 Chasing A-Me 01
4245 53 Chasing A-Me 01
4284 53 Crystals of Power
4285 53 The Northern Pylon
4287 53 The Eastern Pylon
4288 53 The Western Pylon
4289 55 The Apes of Un'Goro
4290 53 The Fare of Lar'korwi
4291 53 The Scent of Lar'korwi
4292 56 The Bait for Lar'korwi
4301 55 The Mighty U'cha
4321 53 Making Sense of It
4381 53 Crystal Restore
4382 53 Crystal Force
4383 53 Crystal Ward
4384 53 Crystal Yield
4385 53 Crystal Charge
4386 53 Crystal Spire
4491 55 A Little Help From My Friends
4492 55 Lost!
4501 55 Beware of Pterrordax
4502 55 Volcanic Activity
4503 51 Shizzle's Flyer
5150 55 Dadanga is Hungry!
87492 55 Uncanny Crystal
94399 60 Ravasaur Provisions
94400 60 Silithid Intrusion
94401 60 Stomping Giants
#Undercity
232 45 Errand for Apothecary Zinge
238 45 Errand for Apothecary Zinge
357 8 The Lich's Identity
495 39 The Crown of Will
736 44 The Star, the Hand and the Heart
864 46 Return to Apothecary Zinge
1004 55 The New Frontier
1164 36 To Steal From Thieves
1358 15 Sample for Helbrim
1359 15 Zinge's Delivery
2995 47 Lines of Communication
3568 52 Seeping Corruption
3569 52 Seeping Corruption
3570 52 Seeping Corruption
3784 50 Assisting Arch Druid Runetotem
4293 52 A Sample of Slime...
4294 56 ... and a Batch of Ooze
4561 52 Testing for Impurities - Un'Goro Crater
4642 55 Melding of Influences
4661 52 Testing for Corruption - Felwood
5049 52 The Jeremiah Blues
5961 56 The Champion of the Banshee Queen
7813 60 A Donation of Wool
7814 60 A Donation of Silk
7817 60 A Donation of Mageweave
7818 60 A Donation of Runecloth
7819 60 Additional Runecloth
97290 21 Unending Torment
97891 16 Prompt Potion Runner
97985 33 Thundering Hearts
#Valley of Trials
787 1 The New Horde
788 2 Cutting Teeth
789 3 Sting of the Scorpid
790 5 Sarkoth
792 4 Vile Familiars
794 5 Burning Blade Medallion
804 5 Sarkoth
805 5 Report to Sen'jin Village
4402 3 Galgar's Cactus Apple Surprise
4641 1 Your Place In The World
5441 4 Lazy Peons
5843 1 Welcome!
6394 4 Thazz'ril's Pick
#Wailing Caverns
914 22 Leaders of the Fang
959 18 Trouble at the Docks
962 18 Serpentbloom
1486 17 Deviate Hides
1487 21 Deviate Eradication
1489 16 Hamuul Runetotem
1490 16 Nara Wildmane
1491 18 Smart Drinks
6981 26 The Glowing Shard
#Warlock
1470 3 Piercing the Veil
1471 10 The Binding
1472 20 Devourer of Souls
1473 10 Creature of the Void
1474 20 The Binding
1476 20 Hearts of the Pure
1478 10 Halgar's Summons
1485 4 Vile Familiars
1499 4 Vile Familiars
1501 11 Creature of the Void
1504 11 The Binding
1506 10 Gan'rul's Summons
1507 20 Devourer of Souls
1508 20 Blind Cazul
1509 20 News of Dogran
1510 20 News of Dogran
1511 20 Ken'zigla's Draught
1512 20 Love's Gift
1513 20 The Binding
1515 20 Dogran's Captivity
1598 4 The Stolen Tome
1599 4 Beginnings
1685 10 Gakin's Summons
1688 10 Surena Caledon
1689 10 The Binding
1715 10 The Slaughtered Lamb
1716 20 Devourer of Souls
1717 20 Gakin's Summons
1738 20 Heartswood
1739 20 The Binding
1740 25 The Orb of Soran'ruk
1758 30 Tome of the Cabal
1795 30 The Binding
1796 31 Components for the Enchanted Gold Bloodrobe
1798 30 Seeking Strahad
1799 40 Fragments of the Orb of Orahil
1801 30 Tome of the Cabal
1802 30 Tome of the Cabal
1803 30 Tome of the Cabal
1804 30 Tome of the Cabal
1805 30 Tome of the Cabal
2996 30 Seeking Strahad
3001 30 Seeking Strahad
3090 1 Tainted Parchment
3099 1 Tainted Scroll
3105 1 Tainted Letter
3115 1 Tainted Memorandum
3631 40 Summon Felsteed
4487 40 Summon Felsteed
4488 40 Summon Felsteed
4489 40 Summon Felsteed
4490 40 Summon Felsteed
4736 31 In Search of Menara Voidrender
4737 31 In Search of Menara Voidrender
4738 31 In Search of Menara Voidrender
4739 31 In Search of Menara Voidrender
4781 34 Components for the Enchanted Gold Bloodrobe
4782 34 Components for the Enchanted Gold Bloodrobe
4783 37 Components for the Enchanted Gold Bloodrobe
4784 37 Components for the Enchanted Gold Bloodrobe
4785 37 Fine Gold Thread
4786 38 The Completed Robe
4961 40 Cleansing of the Orb of Orahil
4962 40 Shard of a Felhound
4963 40 Shard of an Infernal
4964 40 The Completed Orb of Dar'Orahil
4965 35 Knowledge of the Orb of Orahil
4967 35 Knowledge of the Orb of Orahil
4968 35 Knowledge of the Orb of Orahil
4969 35 Knowledge of the Orb of Orahil
4975 40 The Completed Orb of Noh'Orahil
4976 40 Returning the Cleansed Orb
7562 58 Mor'zul Bloodbringer
7563 58 Rage of Blood
7564 58 Wildeyes
7581 60 The Prison's Bindings
7582 60 The Prison's Casing
7583 60 Suppression
7601 50 What Niby Commands
7602 55 Flawless Fel Essence
7603 55 Kroshius' Infernal Core
7623 58 Lord Banehollow
7624 58 Ulathek the Traitor
7625 60 Xorothian Stardust
7626 60 Bell of Dethmoora
7627 60 Wheel of the Black March
7628 60 Doomsday Candle
7629 60 Imp Delivery
7630 60 Arcanite
7631 60 Dreadsteed of Xoroth
8419 52 An Imp's Request
8420 52 Hot and Itchy
8421 52 The Wrong Stuff
8422 52 Trolls of a Feather
98575 1 Tainted Tablet
#Warrior
1498 10 Path of Defense
1502 10 Thun'grim Firegaze
1503 10 Forged Steel
1505 10 Veteran Uzzek
1638 10 A Warrior's Training
1639 10 Bartleby the Drunk
1640 10 Beat Bartleby
1665 10 Bartleby's Mug
1666 10 Marshal Haggard
1667 10 Dead-tooth Jack
1678 11 Vejrek
1679 10 Muren Stormpike
1680 11 Tormus Deepforge
1681 11 Ironband's Compound
1682 10 Grey Iron Weapons
1683 10 Vorlus Vilehoof
1684 10 Elanaria
1686 10 The Shade of Elura
1692 10 Smith Mathiel
1693 10 Weapons of Elunite
1698 20 Yorus Barleybrew
1699 22 The Rethban Gauntlet
1700 28 Grimand Elmore
1701 28 Fire Hardened Mail
1702 22 The Shieldsmith
1703 28 Mathiel
1704 28 Klockmort Spannerspan
1705 28 Burning Blood
1706 30 Grimand's Armor
1708 29 Iron Coral
1709 30 Klockmort's Creation
1710 30 Sunscorched Shells
1711 30 Mathiel's Armor
1712 40 Cyclonian
1713 40 The Summoning
1714 37 Essence of the Exile
1718 30 The Islander
1719 30 The Affray
1782 28 Furen's Armor
1791 30 The Windwatcher
1792 40 Whirlwind Weapon
1818 10 Speak with Dillinger
1819 10 Ulag the Cleaver
1820 10 Speak with Coleman
1821 11 Agamand Heirlooms
1822 11 Heirloom Weapon
1823 20 Speak with Ruga
1824 20 Trial at the Field of Giants
1825 20 Speak with Thun'grim
1838 30 Brutal Armor
1839 30 Ula'elek and the Brutal Gauntlets
1840 30 Orm Stonehoof and the Brutal Helm
1841 30 Velora Nitely and the Brutal Legguards
1842 30 Satyr Hooves
1843 30 Brutal Gauntlets
1844 30 Chimaeric Horn
1845 30 Brutal Helm
1846 30 Dragonmaw Shinbones
1847 30 Brutal Legguards
1848 30 Brutal Hauberk
2383 1 Simple Parchment
3065 1 Simple Tablet
3091 1 Simple Note
3095 1 Simple Scroll
3100 1 Simple Letter
3106 1 Simple Rune
3112 1 Simple Memorandum
3116 1 Simple Sigil
8417 50 A Troubled Spirit
8423 52 Warrior Kinship
8424 52 War on the Shadowsworn
8425 52 Voodoo Feathers
78132 25 Dragonslayer's Helm
78133 25 Dragonslayer's Shield
78134 25 Dragonslayer's Lance
84124 60 Legacy of Valor
92479 1 A Scribbled Letter
92532 2 The Warrior's Path
94003 10 The Skybreaker Bulwark
#Warsong Gulch
7788 25 Vanquish the Invaders!
7789 25 Quell the Silverwing Usurpers
7871 35 Vanquish the Invaders!
7872 45 Vanquish the Invaders!
7873 55 Vanquish the Invaders!
7874 35 Quell the Silverwing Usurpers
7875 45 Quell the Silverwing Usurpers
7876 55 Quell the Silverwing Usurpers
7886 55 Talismans of Merit
7887 35 Talismans of Merit
7888 45 Talismans of Merit
7921 25 Talismans of Merit
7922 55 Mark of Honor
7923 45 Mark of Honor
7924 35 Mark of Honor
7925 25 Mark of Honor
8266 39 Ribbons of Sacrifice
8267 60 Ribbons of Sacrifice
8268 39 Ribbons of Sacrifice
8269 60 Ribbons of Sacrifice
8289 15 Talismans of Merit
8290 15 Vanquish the Invaders
8291 60 Vanquish the Invaders!
8292 60 Talismans of Merit
8293 60 Mark of Honor
8294 60 Quell the Silverwing Usurpers
8295 15 Quell the Silverwing Usurpers
8296 15 Mark of Honor
8368 19 Battle of Warsong Gulch
8372 19 Fight for Warsong Gulch
8386 19 Fight for Warsong Gulch
8389 19 Battle of Warsong Gulch
8399 29 Fight for Warsong Gulch
8400 39 Fight for Warsong Gulch
8401 49 Fight for Warsong Gulch
8402 59 Fight for Warsong Gulch
8403 60 Fight for Warsong Gulch
8404 29 Fight for Warsong Gulch
8405 39 Fight for Warsong Gulch
8406 49 Fight for Warsong Gulch
8407 59 Fight for Warsong Gulch
8408 60 Fight for Warsong Gulch
8426 29 Battle of Warsong Gulch
8427 39 Battle of Warsong Gulch
8428 49 Battle of Warsong Gulch
8429 59 Battle of Warsong Gulch
8430 60 Battle of Warsong Gulch
8431 29 Battle of Warsong Gulch
8432 39 Battle of Warsong Gulch
8433 49 Battle of Warsong Gulch
8434 59 Battle of Warsong Gulch
8435 60 Battle of Warsong Gulch
8567 1 Past Victories in Warsong Gulch
8568 1 Past Victories in Warsong Gulch
8569 1 Past Efforts in Warsong Gulch
8570 1 Past Efforts in Warsong Gulch
96914 60 Field of Honor: Week 3
#Western Plaguelands
105 60 Alas, Andorhal
211 60 Alas, Andorhal
838 55 Scholomance
964 57 Skeletal Fragments
4971 56 A Matter of Time
4972 56 Counting Out Time
4973 56 Counting Out Time
4984 54 The Wildlife Suffers Too
4985 56 The Wildlife Suffers Too
4986 56 Glyphed Oaken Branch
4987 56 Glyphed Oaken Branch
5021 52 Better Late Than Never
5022 52 Better Late Than Never
5023 52 Better Late Than Never
5050 52 Good Luck Charm
5051 54 Two Halves Become One
5058 55 Mrs. Dalson's Diary
5059 55 Locked Away
5060 55 Locked Away
5092 52 Clear the Way
5093 50 A Call to Arms: The Plaguelands!
5094 50 A Call to Arms: The Plaguelands!
5095 50 A Call to Arms: The Plaguelands!
5096 53 Scarlet Diversions
5097 56 All Along the Watchtowers
5098 56 All Along the Watchtowers
5154 56 The Annals of Darrowshire
5162 60 Wrath of the Blue Flight
5164 60 Catalogue of the Wayward
5166 60 Breastplate of the Chromatic Flight
5167 60 Legplates of the Chromatic Defier
5215 53 The Scourge Cauldrons
5216 53 Target: Felstone Field
5217 53 Return to Chillwind Camp
5218 53 Felstone Field Cauldron
5219 55 Target: Dalson's Tears
5220 55 Return to Chillwind Camp
5221 55 Dalson's Tears Cauldron
5222 55 Target: Writhing Haunt
5223 55 Return to Chillwind Camp
5224 55 Writhing Haunt Cauldron
5225 58 Target: Gahrron's Withering
5226 58 Return to Chillwind Point
5227 58 Gahrron's Withering Cauldron
5228 53 The Scourge Cauldrons
5229 53 Target: Felstone Field
5230 53 Return to the Bulwark
5231 55 Target: Dalson's Tears
5232 55 Return to the Bulwark
5233 55 Target: Writhing Haunt
5234 55 Return to the Bulwark
5235 58 Target: Gahrron's Withering
5236 58 Return to the Bulwark
5237 58 Mission Accomplished!
5238 58 Mission Accomplished!
5342 60 The Last Barov
5344 60 The Last Barov
5401 55 Argent Dawn Commission
5402 55 Minion's Scourgestones
5403 55 Invader's Scourgestones
5404 55 Corruptor's Scourgestones
5405 55 Argent Dawn Commission
5406 55 Corruptor's Scourgestones
5407 55 Invader's Scourgestones
5408 55 Minion's Scourgestones
5461 60 The Human, Ras Frostwhisper
5462 60 The Dying, Ras Frostwhisper
5465 60 Soulbound Keepsake
5504 60 Mantles of the Dawn
5505 60 The Key to Scholomance
5507 60 Mantles of the Dawn
5511 60 The Key to Scholomance
5514 57 Mold Rhymes With...
5521 60 Chromatic Mantle of the Dawn
5524 60 Chromatic Mantle of the Dawn
5533 55 Scholomance
5537 57 Skeletal Fragments
5538 57 Mold Rhymes With...
5803 60 Araj's Scarab
5804 60 Araj's Scarab
5861 60 Find Myranda
5862 60 Scarlet Subterfuge
5903 55 A Plague Upon Thee
5904 55 A Plague Upon Thee
5944 60 In Dreams
6004 56 Unfinished Business
6023 57 Unfinished Business
6025 58 Unfinished Business
6184 60 Flint Shadowmore
6389 55 A Plague Upon Thee
6390 55 A Plague Upon Thee
97319 55 A Cousin Abroad
#Westfall
9 15 The Killing Fields
12 12 The People's Militia
13 14 The People's Militia
14 17 The People's Militia
22 12 Goretusk Liver Pie
36 10 Westfall Stew
38 13 Westfall Stew
48 44 Sweet Amber
49 44 Sweet Amber
50 44 Sweet Amber
51 44 Sweet Amber
53 44 Sweet Amber
64 12 The Forgotten Heirloom
65 18 The Defias Brotherhood
102 14 Patrolling Westfall
103 16 Keeper of the Flame
104 20 The Coastal Menace
117 15 Thunderbrew Lager
132 18 The Defias Brotherhood
135 18 The Defias Brotherhood
136 16 Captain Sander's Hidden Treasure
138 16 Captain Sander's Hidden Treasure
139 16 Captain Sander's Hidden Treasure
140 16 Captain Sander's Hidden Treasure
141 18 The Defias Brotherhood
142 18 The Defias Brotherhood
151 14 Poor Old Blanchy
152 19 The Coast Isn't Clear
153 15 Red Leather Bandanas
155 18 The Defias Brotherhood
184 9 Furlbrow's Deed
6181 10 A Swift Message
6261 10 Dungar Longdrink
6281 10 Continue to Stormwind
6285 10 Return to Lewis
79008 22 ... and that note you found
92109 10 My First Alchemy Set
92110 10 My First Real Potion
92742 12 Testing the Wells
92744 12 Murloc Gills
92745 14 The State of the Mines
92747 15 Moonbrook Espionage
92748 16 Explosive Consultation
92749 16 A Dynamite Plan
92750 16 Detonation at a Distance
92751 16 Detonation at a Distance
92752 16 Explosive Consultation
92819 18 Destruction in Deadmines
92909 15 Harvesting the Harvesters
92910 15 Harvesting the Harvesters
92911 15 Harvesting the Harvesters
93928 15 Of Mice and Milk
98021 13 Journey to Sentinel Hill
#Wetlands
275 26 Blisters on The Land
276 21 Tramping Paws
277 23 Fire Taboo
279 22 Claws from the Deep
281 25 Reclaiming Goods
284 25 The Search Continues
285 25 Search More Hovels
286 25 Return the Statuette
288 27 The Third Fleet
289 29 The Cursed Crew
290 30 Lifting the Curse
292 30 The Eye of Paleth
293 30 Cleansing the Eye
294 24 Ormer's Revenge
295 27 Ormer's Revenge
296 29 Ormer's Revenge
299 27 Uncovering the Past
303 30 The Dark Iron War
304 34 A Grim Task
305 24 In Search of The Excavation Team
306 24 In Search of The Excavation Team
455 21 The Algaz Gauntlet
463 21 The Greenwarden
464 28 War Banners
465 31 Nek'rosh's Gambit
468 21 Report to Mountaineer Rockgar
469 21 Daily Delivery
470 24 Digging Through the Ooze
471 26 Apprentice's Duties
472 30 Fall of Dun Modr
473 28 Report to Captain Stoutfist
474 32 Defeat Nek'rosh
484 22 Young Crocolisk Skins
631 31 The Thandol Span
632 31 The Thandol Span
633 31 The Thandol Span
634 31 Plea To The Alliance
647 30 MacKreel's Moonshine
1132 30 Fiora Longears
1302 35 James Hyal
87318 33 Hearts of the Lost
87491 32 Spark of Freedom
88756 32 Bring Back a Bang
88757 33 Accessories of the Lost
88758 33 Sentiments of the Lost
97171 40 Your First Horse
98166 40 Your First Horse
98189 25 Return the Statuette
98197 22 Spoils of War
98209 29 Bloom of the Heavens
98216 31 Understanding Our Present
98221 28 From the Ashes
98223 31 Old Habits
98230 29 This Land Was Their Land
98240 29 Crimson Crate Delivery
98245 29 Razormaw Needling
98246 29 Trying Times
98282 22 Alchemical Hazards
98283 30 Carnage
98291 30 Death to the Dragonmaw
98293 30 Forced Disarmament
98297 34 Stopping the Cycle
98310 32 Gleaning Our Future
98459 21 A Lack of Virtue
98461 21 Unrequited Love
#Winterspring
969 60 Luck Be With You
975 60 Cache of Mau'ari
977 58 Are We There, Yeti?
3783 56 Are We There, Yeti?
4801 60 Frostsaber E'ko
4802 60 Winterfall E'ko
4803 60 Shardtooth E'ko
4804 60 Chillwind E'ko
4805 60 Ice Thistle E'ko
4806 60 Frostmaul E'ko
4807 60 Wildkin E'ko
4809 54 Chillwind Horns
4810 54 Return to Tinkee
4842 56 Strange Sources
4861 59 Enraged Wildkin
4863 59 Enraged Wildkin
4864 59 Enraged Wildkin
4882 59 Guarding Secrets
4883 59 Guarding Secrets
4901 59 Guardians of the Altar
4902 57 Wildkin of Elune
4970 60 Frostsaber Provisions
5054 56 Ursius of the Shardtooth
5055 58 Brumeran of the Chillwind
5056 60 Shy-Rotam
5057 60 Past Endeavors
5063 60 Cap of the Scarlet Savant
5067 50 Leggings of Arcana
5068 60 Breastplate of Bloodthirst
5082 56 Threat of the Winterfall
5083 56 Winterfall Firewater
5084 56 Falling to Corruption
5085 56 Mystery Goo
5086 56 Toxic Horrors
5087 57 Winterfall Runners
5121 59 High Chief Winterfall
5123 59 The Final Piece
5124 60 Fiery Plate Gauntlets
5126 60 Lorax's Tale
5128 59 Words of the High Chief
5161 60 Wrath of the Blue Flight
5163 58 Are We There, Yeti?
5201 60 Winterfall Intrusion
5244 56 The Ruins of Kel'Theril
5245 56 Troubled Spirits of Kel'Theril
5252 58 Remorseful Highborne
5253 58 The Crystal of Zin-Malor
5981 60 Rampaging Giants
6028 52 The Everlook Report
6029 52 The Everlook Report
6030 52 Duke Nicholas Zverenhoff
6603 56 Trouble in Winterspring!
6604 59 Enraged Wildkin
6605 54 A Strange One
6606 60 A Little Luck
8471 56 Winterfall Ritual Totem
8798 60 A Yeti of Your Own
9266 60 Making Amends
84146 60 Red Bag Blues
84212 60 Bookin' it Back
97264 58 Shardtooth Pulling
97403 59 Two-Headed Ravagers
97404 59 Too Bad to Bear
98462 60 Shroud of the Winter Wilds
#Zephras Isle
92460 1 Coming of Age
92461 1 Harmony in Balance
92462 2 Infestation Investigation
92463 3 The Cirrusfly Queen
92464 3 Elemental Unrest
92465 3 Agitators
92466 4 Call of Earth
92467 4 Call of Earth
92468 4 Call of Earth
92469 4 Return to Rorian
92470 5 Foul Matriarch
92471 4 Aetheen of the Gales
92472 5 The Next Step
92473 4 Aggressive Encroachment
92474 2 Falling With Style
92514 6 Welcome to Shen'dar Village
92515 6 The Problem With Prideclaws
92516 7 Hippogryph Harassment
92517 7 The Criminal Element
92528 8 Among the Faithful
92529 8 Falaath Village
92544 5 Al'Aketh Thugs
92550 8 Havoc in the Highlands
92551 8 Stolen Supplies
92553 6 Restocking the Larders
92579 8 To Valanaar
92595 6 The Windshapers
92596 6 The High Order
92597 4 Reading the Leylines
92598 4 The Gift of Skysight
92640 11 Desperate Times
92642 11 Disrupting Logistics
92643 11 The Turncoat
92644 11 Unfortunate News
92645 11 Breaking the Breaker
92646 12 Confront Lorthuna
92679 9 Blood Tithe
92682 9 Make Yourself Useful
92683 9 Flutterfly Dust
92684 9 Ornery Ornery Galestriders
92685 9 The Hills Have Eyes
92693 9 Standing Our Ground
92698 9 What Is My Purpose?
92699 9 The Supreme Magister
92700 9 The Grand Skyseer
92701 9 To Valanaar
92703 9 Deliver the News
92708 12 A Grand Adventure
92709 12 A Grand Adventure
92727 10 The Missing Scholar
92741 13 Unwelcome Visitors
92834 11 Avenged Tenfold
92840 11 Catching Wind
92849 10 The Missing Scholar
92850 10 The Missing Scholar
92860 12 In Service of Zephras
92871 11 In Service of Zephras
92880 11 Return to Valanaar
92881 11 The High Elder's Request
92947 12 Making Our Move
93036 8 Infiltrating the Cult
93065 12 Prepare for Battle
93089 13 What Comes Next
93090 13 What Comes Next
93159 13 The Strange Hermit
93160 13 The Forest's Bounty
93165 13 Mercy Falls on Deaf Ears
93172 13 Free the Hollows
93317 9 Crab Season
93318 9 WANTED: Vulgara the Insatiable
93319 7 Pilfered Windstones
93320 11 Tower Defense
93459 13 More Al'Aketh Ears
93461 6 Welcome to Shen'dar Village
93552 4 Harvesting Windstones
93735 9 The Broken Construct
93736 9 Unwelcome Spirits
93737 9 The Broken Construct
93738 9 The Broken Construct
93740 11 Blood for Blood
93746 9 A Firm Response
93835 12 Confront Lorthuna
93836 12 The Fate of Zephras
93926 8 The Western Watch
93927 8 A Last Request
93948 9 Deliver the Signet
93949 8 Bugged
93951 7 A Little Beauty
93958 12 The Inner Sanctum
94369 12 The Fate of Zephras
94411 6 Meddlesome Mages
94413 6 A Magical Affront
94414 2 The Anchors of Zephras
94484 11 Unnerving Silence
94485 12 Tears of the Lady
94486 11 Feathers for Binding
94487 11 Unwanted and Unworthy
94488 11 The Ties That Bind
94489 12 The Wounds of Betrayal
94490 12 Ripped Missive
94491 12 The Fate of the Den
94493 11 A Sacrifice in Vain
94568 11 The Cult's True Plans
94896 11 Aid For The Refugees
94897 11 The Fate of a Loved One
94946 13 The Magical City of Dalaran
95349 13 The Earthen Ring
96996 40 Your First Riding Galestrider
97029 0 Eluvi'ana
97205 40 Learning to Ride
98512 11 Al'Aketh Assassins
99203 60 Swift as the Wind
99216 60 An Epic Ride
99260 10 Fillion's Mission
#Zul'Farrak
2768 47 Divino-matic Rod
2770 50 Gahz'rilla
2846 46 Tiara of the Deep
2861 46 Tabetha's Task
2864 45 Tran'rek
2865 45 Scarab Shells
2936 45 The Spider God
2991 47 Nekrum's Medallion
3042 45 Troll Temper
3527 47 The Prophecy of Mosh'aru
96770 46 The Witch Doctor's Head
96775 46 Zum'rah's Head
#Zul'Gurub
8041 60 Strength of Mount Mugamba
8042 60 Strength of Mount Mugamba
8043 60 Strength of Mount Mugamba
8044 60 The Rage of Mount Mugamba
8045 60 The Heathen's Brand
8046 60 The Heathen's Brand
8047 60 The Heathen's Brand
8048 60 The Hero's Brand
8049 60 The Eye of Zuldazar
8050 60 The Eye of Zuldazar
8051 60 The Eye of Zuldazar
8052 60 The All-Seeing Eye of Zuldazar
8053 61 Paragons of Power: The Freethinker's Armguards
8054 61 Paragons of Power: The Freethinker's Belt
8055 61 Paragons of Power: The Freethinker's Breastplate
8056 60 Paragons of Power: The Augur's Bracers
8057 60 Paragons of Power: The Haruspex's Bracers
8058 60 Paragons of Power: The Vindicator's Armguards
8059 60 Paragons of Power: The Demoniac's Wraps
8060 60 Paragons of Power: The Illusionist's Wraps
8061 60 Paragons of Power: The Confessor's Wraps
8062 60 Paragons of Power: The Predator's Bracers
8063 60 Paragons of Power: The Madcap's Bracers
8064 60 Paragons of Power: The Haruspex's Belt
8065 60 Paragons of Power: The Haruspex's Tunic
8066 60 Paragons of Power: The Predator's Belt
8067 60 Paragons of Power: The Predator's Mantle
8068 60 Paragons of Power: The Illusionist's Mantle
8069 60 Paragons of Power: The Illusionist's Robes
8070 60 Paragons of Power: The Confessor's Bindings
8071 60 Paragons of Power: The Confessor's Mantle
8072 60 Paragons of Power: The Madcap's Mantle
8073 60 Paragons of Power: The Madcap's Tunic
8074 60 Paragons of Power: The Augur's Belt
8075 60 Paragons of Power: The Augur's Hauberk
8076 60 Paragons of Power: The Demoniac's Mantle
8077 60 Paragons of Power: The Demoniac's Robes
8078 60 Paragons of Power: The Vindicator's Belt
8079 60 Paragons of Power: The Vindicator's Breastplate
8101 60 The Pebble of Kajaro
8102 60 The Pebble of Kajaro
8103 60 The Pebble of Kajaro
8104 60 The Jewel of Kajaro
8106 60 Kezan's Taint
8107 60 Kezan's Taint
8108 60 Kezan's Taint
8109 60 Kezan's Unstoppable Taint
8110 60 Enchanted South Seas Kelp
8111 60 Enchanted South Seas Kelp
8112 60 Enchanted South Seas Kelp
8113 60 Pristine Enchanted South Seas Kelp
8116 60 Vision of Voodress
8117 60 Vision of Voodress
8118 60 Vision of Voodress
8119 60 The Unmarred Vision of Voodress
8141 60 Zandalarian Shadow Talisman
8142 60 Zandalarian Shadow Talisman
8143 60 Zandalarian Shadow Talisman
8144 60 Zandalarian Shadow Mastery Talisman
8145 60 The Maelstrom's Tendril
8146 60 The Maelstrom's Tendril
8147 60 The Maelstrom's Tendril
8148 60 The Maelstrom's Wrath
8181 58 Confront Yeh'kinya
8183 60 The Heart of Hakkar
8184 60 Presence of Might
8185 60 Syncretist's Sigil
8186 60 Death's Embrace
8187 60 Falcon's Call
8188 60 Vodouisant's Vigilant Embrace
8189 60 Presence of Sight
8190 60 Hoodoo Hex
8191 60 Prophetic Aura
8192 60 Animist's Caress
8195 60 Zulian, Razzashi, and Hakkari Coins
8196 60 Essence Mangoes
8201 60 A Collection of Heads
8227 60 Nat's Measuring Tape
8238 60 Gurubashi, Vilebranch, and Witherbark Coins
8239 60 Sandfury, Skullsplitter, and Bloodscalp Coins
8240 60 A Bijou for Zanza
8243 60 Zanza's Potent Potables
8246 60 Signets of the Zandalar
9208 60 The Savage Guard - Arcanum of Protection
9209 60 The Savage Guard - Arcanum of Rapidity
9210 60 The Savage Guard - Arcanum of Focus
]=]
