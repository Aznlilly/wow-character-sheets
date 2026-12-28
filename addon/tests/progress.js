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
  for (const run of [A, B]) run(rows);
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
    check("a key on the keyring counts", key and key.state == "ready")
    check("a dungeon counts its quests", count(NS.Character().progress, "dungeon") > 20)`);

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
    NS.OpenWindow("progress"); NS.SearchFor("onyxia")`);
  const before = sent.a;
  settle();
  A(`Fire("QUEST_TURNED_IN")`);
  settle();
  if (sent.a !== before) throw new Error("Progress that stayed the same was sent again");
  A(`Game.quests[4184] = true; Game.active[4184] = nil; Fire("QUEST_TURNED_IN")`);
  settle();
  B(`check("a change arrives", rows(theirs("Player-9-000A").progress, "raid", "Onyxia's Lair").step == 3)`);
  if (sent.a - before > (c ? 4 : 2)) throw new Error("One quest took " + (sent.a - before) + " messages");

  // An older addon doesn't know this part. It gets everything else, once.
  if (c) {
    C(`local got = theirs("Player-9-000A"); check("an older addon still gets the rest", got and got.name == "Mira" and got.professions and got.progress == nil and NS.errors.sync == nil)`);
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
