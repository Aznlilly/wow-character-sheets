// Progress: what a character has done, and who gets to see it.
module.exports = world => {
  const old = process.env.OLD;
  const { a, b, c, settle, sent, log } = world({
    a: ["Mira Vale", false], b: ["Pip Oakhollow", false], ...(old && { c: ["Bram Moss", false, old] }),
  });
  const A = src => a.run(src, "progress a"), B = src => b.run(src, "progress b"), C = src => c?.run(src, "progress c");
  const rows = `
    function rows(list, group, name)
      for _, row in ipairs(list or {}) do if row.group == group and row.name == name then return row end end
    end
    function mine(group, name) return rows(NS.Character().progress, group, name) end
    function count(list, group) local n = 0; for _, row in ipairs(list) do if row.group == group then n = n + 1 end end return n end`;
  for (const run of [A, B, C]) run(rows);
  A(`Fire("ADDON_LOADED", "CharacterSheets")
    Game.containers = { [0] = { size = 16 }, [-1] = { size = 4, [2] = stack(7146, 1) } }
    Game.quests[4182], Game.quests[4183], Game.active[4184] = true, true, true
    Game.raids = {
      { "Barrow Deeps", 86400, { { "First", true }, { "Second", true }, { "Third", false } } },
      { "Some Dungeon", 3600, { { "Boss", true } }, false },
    }
    Game.riding = 75
    start("Player-9-000A", "Mira", "Vale", 5)`);
  B(`Fire("ADDON_LOADED", "CharacterSheets"); start("Player-9-000B", "Pip", "Oakhollow", 7)`);
  C(`Fire("ADDON_LOADED", "CharacterSheets"); start("Player-9-000C", "Bram", "Moss", 9)`);
  settle();

  A(`local deeps = mine("boss", "Barrow Deeps")
    check("this week's bosses", deeps.week == 2 and deeps.step == 2 and deeps.steps == 9 and deeps.state == "started" and deeps.reset == ServerTime + 86400)
    check("dungeons aren't raids", not mine("boss", "Some Dungeon"))
    check("a raid nobody was in", mine("boss", "Onyxia's Lair").state == "none")
    check("a quest chain", mine("raid", "Onyxia's Lair").state == "started" and mine("raid", "Onyxia's Lair").step == 2 and mine("raid", "Onyxia's Lair").steps == 16 and mine("raid", "Onyxia's Lair").note:find("The True Masters", 1, true))
    local riding = mine("unlock", "Riding")
    check("riding", riding.step == 1 and riding.state == "started")
    for _, row in ipairs(NS.Character().progress) do
      if row.group == "class" then
        local known
        for _, quest in ipairs(NS.CLASS_QUESTS) do known = known or quest[3] == row.name and quest[1] == NS.Character().classFile end
        check("only this class", known)
      end
    end
    local key
    for _, row in ipairs(NS.Character().progress) do if row.key == "The Scarlet Key" then key = row end end
    -- What is behind a row, by name.
    function states(row)
      local out = {}
      for _, part in ipairs(row and row.parts or {}) do out[#out + 1] = part.name .. "=" .. (part.state or "missing") end
      return table.concat(out, ", ")
    end
    local chain = states(mine("raid", "Onyxia's Lair"))
    check("the steps of a key", chain:find("^Dragonkin Menace=done, The True Masters=done, The True Masters=active, The True Masters=missing") and #mine("raid", "Onyxia's Lair").parts == 16)
    check("bosses by name", states(deeps) == "First=done, Second=done, Third=missing")
    check("no names for a raid nobody was in", mine("boss", "Onyxia's Lair").parts == nil)
    for _, row in ipairs(NS.Character().progress) do
      if row.group == "dungeon" then check(row.name .. " names each quest", #row.parts == row.steps and not states(row):find("Quest %d")) end
    end
    check("a key on the keyring counts", key and key.state == "ready")
    check("a dungeon counts its quests", count(NS.Character().progress, "dungeon") > 20)`);

  // Every list only has what the character's side, race and class can do.
  A(`local char, sides = NS.Character(), { Alliance = "Horde", Horde = "Alliance" }
    local kept = { UnitRace, UnitFactionGroup, UnitClass, GetServerTime }
    local listed = {}
    for _, dungeon in ipairs(NS.DUNGEONS) do
      for _, side in ipairs({ "Alliance", "Horde" }) do
        for _, id in ipairs(dungeon[side] or {}) do for _, one in ipairs(type(id) == "table" and id or { id }) do listed[one] = side end end
      end
    end
    local function as(race, faction, class)
      UnitRace, UnitFactionGroup, UnitClass = function() return race, race end, function() return faction, faction end, function() return class, class end
      local other = { guid = race .. faction .. class, name = "X", classFile = class, raceFile = race }
      NS.scans.progress(other)
      return other.progress
    end
    local function names(list, name) for _, row in ipairs(list) do if row.name == name then return states(row) end end end
    for race, faction in pairs({ Human = "Alliance", Gnome = "Alliance", Orc = "Horde", Tauren = "Horde", Skyborne = "Horde" }) do
      for _, row in ipairs(as(race, faction, "WARRIOR")) do
        for _, part in ipairs(row.parts or {}) do check(row.name .. " has nothing of the other side", listed[part.id] ~= sides[faction]) end
      end
    end
    check("Horde only", names(as("Dwarf", "Alliance", "SHAMAN"), "Sunken Temple reward") == nil and names(as("Orc", "Horde", "SHAMAN"), "Sunken Temple reward"):find("Da Voodoo", 1, true))
    check("a way for each race", names(as("NightElf", "Alliance", "DRUID"), "Bear Form"):find("Back to Darnassus", 1, true) and names(as("Tauren", "Horde", "DRUID"), "Bear Form"):find("Back to Thunder Bluff", 1, true)
      and names(as("Skyborne", "Horde", "DRUID"), "Bear Form"):find("Strength and Mercy", 1, true) and not names(as("Tauren", "Horde", "DRUID"), "Bear Form"):find("Darnassus", 1, true))
    check("several ways to choose from", names(as("Human", "Alliance", "WARRIOR"), "First warrior weapon") == "Dead-tooth Jack=missing, Grey Iron Weapons=missing, Weapons of Elunite=missing")
    Game.active[1681], Game.quests[1680] = true, true
    check("the way that was begun", names(as("Human", "Alliance", "WARRIOR"), "First warrior weapon") == "Tormus Deepforge=done, Ironband's Compound=active, Grey Iron Weapons=missing")
    Game.active[1681], Game.quests[1680] = nil, nil
    -- A quest that only leads to a later one is skipped with that one, and doesn't count.
    local function web(done, active)
      Game.quests[7488], Game.active[7488] = done, active
      for _, row in ipairs(as("Human", "Alliance", "WARRIOR")) do if row.name == "Dire Maul" then return row, states(row) end end
    end
    local open, text = web()
    check("it can still be done", text:find("Feathermoon Stronghold=missing", 1, true) and open.steps == #open.parts)
    local all = open.steps
    for _, how in ipairs({ { true }, { nil, true } }) do
      local row, text = web(how[1], how[2])
      check("skipped", text:find("Feathermoon Stronghold=skipped$") and row.steps == all - 1 and #row.parts == all and row.step == (how[1] and 1 or 0))
    end
    Game.quests[7494] = true
    local row, text = web(true)
    check("done still counts", text:find("Feathermoon Stronghold=done", 1, true) and row.steps == all and row.step == 2)
    Game.quests[7494] = nil
    for _, dungeon in ipairs(NS.DUNGEONS) do for _, id in ipairs(dungeon.Alliance or {}) do for _, one in ipairs(type(id) == "table" and id or { id }) do
      Game.quests[one] = dungeon[1] == "Gnomeregan" and not NS.BREADCRUMBS[one] or nil end end for _, id in ipairs(dungeon.all or {}) do if dungeon[1] == "Gnomeregan" then Game.quests[id] = true end end end
    for _, row in ipairs(as("Human", "Alliance", "WARRIOR")) do if row.name == "Gnomeregan" then check("all done without them", row.state == "ready" and row.step == 10 and row.steps == 10 and #row.parts == 14) end end
    for _, dungeon in ipairs(NS.DUNGEONS) do if dungeon[1] == "Gnomeregan" then for _, side in ipairs({ "all", "Alliance" }) do for _, id in ipairs(dungeon[side]) do Game.quests[id] = nil end end end end
    for id, later in pairs(NS.BREADCRUMBS) do check("both are in the lists", NS.QUESTS[id] and NS.QUESTS[later] and not NS.BREADCRUMBS[later]) end
    Game.quests[7488], Game.active[7488] = nil, nil
    UnitRace, UnitFactionGroup, UnitClass = unpack(kept)
    NS.scans.progress(char)`);

  // It starts off, for everyone.
  A(`NS.AddFriend("Pip Oakhollow")`);
  B(`NS.AddFriend("Mira Vale")`);
  C(`NS.AddFriend("Mira Vale")`);
  if (c) A(`NS.AddFriend("Bram Moss")`);
  settle();
  B(`check("not shared by itself", theirs("Player-9-000A") and theirs("Player-9-000A").progress == nil)
    for _, e in ipairs(NS.Entries()) do if e.char == theirs("Player-9-000A") then check("and said so", NS.State(e, "progress") == "private") end end`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.progress = true; NS.Chose(f) end`);
  settle();
  B(`local got = theirs("Player-9-000A").progress
    check("shared", rows(got, "boss", "Barrow Deeps").week == 2 and rows(got, "boss", "Barrow Deeps").reset == ServerTime + 86400 and rows(got, "raid", "Onyxia's Lair").step == 2)
    check("only what was started goes out", not rows(got, "boss", "Onyxia's Lair") and #got < 12)
    for _, row in ipairs(got) do check("where a key lies stays private", row.bank == nil) end
    -- The same names, from the numbers.
    local function states(row) local out = {}; for _, part in ipairs(row.parts) do out[#out + 1] = part.name .. "=" .. (part.state or "missing") end return table.concat(out, ", ") end
    check("what is behind it", states(rows(got, "raid", "Onyxia's Lair")):find("^Dragonkin Menace=done, The True Masters=done, The True Masters=active, The True Masters=missing") and states(rows(got, "boss", "Barrow Deeps")) == "First=done, Second=done, Third=missing")
    NS.OpenWindow("progress")
    local list = CharacterSheetsWindow.pages.progress.list
    local function find(text) for at, line in ipairs(list.lines) do if (line.text or line.step) == text then return line, at end end end
    check("closed at first", find("Barrow Deeps").open == false and not find("Third"))
    find("Barrow Deeps").click()
    check("opens", find("Barrow Deeps").open and find("Third").right:find("^Missing") and find("First").right:find("Missing") == nil)
    find("Barrow Deeps").click()
    check("closes", not find("Third"))
    -- What this character hasn't begun is one line, which opens too.
    local folded
    for _, line in ipairs(list.lines) do if line.text and line.text:find("^Not started") and line.sub:find("Deadmines") then folded = line end end
    folded.click(); find("The Deadmines").click()
    check("quests nobody has begun", find("Red Silk Bandanas").right:find("Missing", 1, true))
    NS.OpenWindow("progress"); NS.SearchFor("onyxia")`);
  const before = sent.a;
  settle();
  A(`Fire("QUEST_TURNED_IN")`);
  settle();
  if (sent.a !== before) throw new Error("Progress that stayed the same was sent again");
  const said = log.length;
  A(`Game.quests[4184] = true; Game.active[4184] = nil; Fire("QUEST_TURNED_IN")`);
  settle();
  B(`check("a change arrives", rows(theirs("Player-9-000A").progress, "raid", "Onyxia's Lair").step == 3)`);
  if (log.slice(said).some(m => m.from === "b" && /^h/i.test(m.text))) throw new Error("A change could not be put together from its rows");
  if (sent.a - before > (c ? 6 : 3)) throw new Error("One quest took " + (sent.a - before) + " messages");

  // A skipped quest reaches friends, and an older addon leaves it out.
  A(`FACTION = UnitFactionGroup("player"); SKIP = FACTION == "Horde" and { 7492, 7489 } or { 7494, 7488 }; Game.quests[SKIP[2]] = true; Fire("QUEST_TURNED_IN")`);
  const quests = `local row = rows(theirs("Player-9-000A").progress, "dungeon", "Dire Maul"); local skipped, named, done = 0, 0, 0
    for _, part in ipairs(row and row.parts or {}) do skipped, named, done = skipped + (part.state == "skipped" and 1 or 0), named + (NS.QUESTS[part.id] and 1 or 0), done + (part.state == "done" and 1 or 0) end`;
  for (let i = 0; i < 4; i++) settle();
  B(`${quests} check("skipped at a friend's", row.steps == 7 and skipped == 1 and named == 8 and done == 1)
    NS.SearchFor(""); NS.OpenWindow("progress")
    local list = CharacterSheetsWindow.pages.progress.list
    local function find(text) for _, line in ipairs(list.lines) do if (line.text or line.step) == text then return line end end end
    find("Dire Maul").click()
    local one = find(NS.QUESTS[7494]) or find(NS.QUESTS[7492]); check("and shown", one and (one.right == "Skipped" or one.right:find("Missing")))
    find("Dire Maul").click()`);
  if (c && require("fs").readFileSync(old + "/Sync.lua", "utf8").includes(`"N:deeds"`)) C(`${quests} check("the rest is right for an older addon", row.steps == 7 and skipped == 0 and named == 7 and done == 1)`);

  // An older addon gets what it knows, once: all but the quests behind a row before 0.15.
  if (c) {
    const deeds = require("fs").readFileSync(old + "/Sync.lua", "utf8").includes(`"N:deeds"`);
    C(`local got = theirs("Player-9-000A"); check("an older addon still gets the rest", got and got.name == "Mira" and got.professions and (got.progress and got.progress[1].parts ~= nil or false) == ${deeds} and NS.errors.sync == nil)`);
    const quiet = sent.a;
    for (let i = 0; i < 5; i++) settle();
    if (sent.a !== quiet) throw new Error("An older addon keeps asking");
  }

  // The week is over: the bosses stay, and nobody shows an old week as this one.
  for (const run of [A, B]) run(`ServerTime = ServerTime + 90000`);
  B(`NS.OpenWindow("characters"); NS.OpenWindow("progress")
    local got = rows(theirs("Player-9-000A").progress, "boss", "Barrow Deeps")
    check("an old week isn't shown", got.reset < GetServerTime() and not lines(CharacterSheetsWindow.pages.progress.list):find("this week", 1, true))`);
  A(`Game.raids = {}; Fire("UPDATE_INSTANCE_INFO")`);
  settle();
  A(`local deeps = mine("boss", "Barrow Deeps"); check("beaten bosses stay beaten", deeps.step == 2 and deeps.week == nil and deeps.reset == nil)`);

  // Right after a login the game may not know the quests yet.
  A(`kept = Game.quests; Game.quests = {}; NS.scans.progress(NS.Character())
    check("quests that aren't loaded yet don't count as gone", mine("raid", "Onyxia's Lair").step == 3); Game.quests = kept`);
  settle();
  A(`check("still there", mine("raid", "Onyxia's Lair").step == 3)
    for _, f in ipairs(NS.db.friends) do f.choice.progress = nil; NS.Chose(f) end`);
  settle();
  B(`check("taken back", theirs("Player-9-000A").progress == nil and NS.errors.sync == nil)`);
  A(`check("no errors", NS.errors.sync == nil); print(passed .. " progress checks passed")`);
};
