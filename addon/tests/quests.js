// The quest log and the quests that were finished: two choices, and small enough for years of play.
module.exports = world => {
  const old = process.env.OLD;
  const { a, b, c, settle, sent } = world({
    a: ["Mira Vale", false], b: ["Pip Oakhollow", false], ...(old && { c: ["Bram Moss", false, old] }),
  });
  const A = src => a.run(src, "quests a"), B = src => b.run(src, "quests b"), C = src => c?.run(src, "quests c");
  const game = `
    function got() return NS.db.friends[1].characters["Player-9-000A"] end
    function state(part) for _, e in ipairs(NS.Entries()) do if e.char == got() then return NS.State(e, part) end end end
    function log(char) local out = {}
      for _, q in ipairs(char.quests or {}) do local steps = {}
        for _, s in ipairs(q.steps) do steps[#steps + 1] = s.text .. " " .. s.have .. "/" .. s.most .. (s.done and "*" or "") end
        out[#out + 1] = (q.group or "?") .. ": " .. q.name .. " " .. q.level .. " " .. q.state .. " [" .. table.concat(steps, ", ") .. "]" end
      return table.concat(out, "; ")
    end
    function past(char) local out = {}
      for _, id in ipairs(char.pastquests and char.pastquests.ids or {}) do out[#out + 1] = id .. (char.pastquests.days[id] and "@" .. char.pastquests.days[id] - NS.Day() or "") end
      return table.concat(out, " ")
    end
    function anywhere(value, what)
      if type(value) ~= "table" then return tostring(value):find(what, 1, true) ~= nil end
      for key, inside in pairs(value) do if anywhere(key, what) or anywhere(inside, what) then return true end end
      return false
    end
    ALL = "Elwynn Forest: A Threat Within 1 active [Wolves slain 3/10, Speak with Marshal 1/1*]; Elwynn Forest: Brand New Errand 5 ready []; Warrior: A Warrior's Training 10 failed [Prove yourself 0/1]"
  `;
  for (const run of [A, B]) run(game);
  A(`Fire("ADDON_LOADED", "CharacterSheets")
    Game.log = { { header = "Elwynn Forest" }, { id = 783, name = "A Threat Within", level = 1, steps = { { "Wolves slain: 3/10", 3, 10 }, { "Speak with Marshal", 1, 1 } } },
      { id = 990001, name = "Brand New Errand", level = 5, state = "ready", steps = {} }, { id = 990002, name = "Secret Counter", hidden = true, steps = {} },
      { header = "Warrior" }, { id = 1638, name = "A Warrior's Training", level = 10, state = "failed", steps = { { "0/1 Prove yourself", 0, 1 } } } }
    Game.quests = { [7] = true, [5261] = true, [15] = true, [990003] = true, [33] = true, [18] = true }; Game.accountQuests = { [18] = true }
    start("Player-9-000A", "Mira", "Vale", 5)`);
  B(`Fire("ADDON_LOADED", "CharacterSheets"); start("Player-9-000B", "Pip", "Oakhollow", 7)`);
  C(`Fire("ADDON_LOADED", "CharacterSheets"); start("Player-9-000C", "Bram", "Moss", 9)`);
  settle();

  A(`local char = NS.Character()
    check("the log, without counts in the texts: " .. log(char), log(char) == ALL)
    check("finished ones by number, without what has no name or counts for the account: " .. past(char), past(char) == "7 15 33 5261")
    check("hidden ones are nowhere", not anywhere(NS.db, "Secret Counter"))
    check("only new names are kept", NS.db.questNames[990001] == "Brand New Errand" and NS.db.questNames[783] == nil)
    check("the link", NS.QuestLink(783) == "https://www.wowhead.com/forever/quest=783")
    local name, level, place = NS.Quest(7); check("the list", name == "Kobold Camp Cleanup" and level == 2 and place == "Northshire Valley")
    -- Handed in: the day is known, in that order.
    Game.quests[990001], Game.quests[783] = true, true
    Fire("QUEST_TURNED_IN", 990001, 0, 0); Fire("QUEST_TURNED_IN", 783, 0, 0); table.remove(Game.log, 3); table.remove(Game.log, 2); Fire("QUEST_REMOVED", 783); RunTimers()
    check("handed in: " .. past(char), past(char) == "7 15 33 5261 990001@0 783@0" and #char.quests == 1)
    -- A daily one again, and one found later that was done elsewhere.
    char.pastquests.days[783], char.pastquests.days[990001] = NS.Day() - 3, NS.Day() - 3
    Fire("QUEST_TURNED_IN", 990001, 0, 0); Game.quests[21] = true; RunTimers()
    check("again: " .. past(char), past(char) == "7 15 21 33 5261 783@-3 990001@0")
    -- Nothing is lost when the game hasn't loaded it.
    local quests, entries = Game.quests, Game.log; Game.quests, Game.log = {}, {}
    NS.Run("pastquests"); NS.scans.quests(char); Game.quests, Game.log = quests, entries
    check("not loaded clears nothing", past(char) == "7 15 21 33 5261 783@-3 990001@0" and #char.quests == 1)
    NS.scans.quests(char); Game.log = {}; Fire("QUEST_LOG_UPDATE"); RunTimers(); RunTimers()
    check("an empty log is believed the second time", #char.quests == 0)
    Game.log = { { header = "Elwynn Forest" }, { id = 783, name = "A Threat Within", level = 1, steps = { { "Wolves slain: 3/10", 3, 10 }, { "Speak with Marshal", 1, 1 } } } }
    Fire("QUEST_ACCEPTED", 783); RunTimers()
    -- The window.
    NS.OpenWindow("characters"); CharacterSheetsWindow.roster.lines[2].click()
    local page = CharacterSheetsWindow.pages.character
    page.tabs.quests:Click()
    local function click(name) for _, l in ipairs(page.detail.lines) do if (l.text or l.step) == name then l.click(); return l end end error("no line " .. name) end
    local shown = lines(page.detail)
    check("both are there: " .. shown, shown:find("Quest log//1 quest\\nElwynn Forest//\\nA Threat Within/Level 1/1 of 2\\nQuest history//7 finished", 1, true))
    click("A Threat Within")
    local open = page.detail.lines
    check("it opens to its steps", open[4].step == "Wolves slain" and open[4].right == "3 of 10" and open[5].state == "done" and open[6].step == "Copy the Wowhead link")
    click("Copy the Wowhead link")
    check("the link to copy", CharacterSheetsReport.copy == "https://www.wowhead.com/forever/quest=783")
    CharacterSheetsReport:Hide()
    click("Northshire Valley")
    check("by place", (function() for _, l in ipairs(page.detail.lines) do if l.step == "Kobold Camp Cleanup" then return l.right == "Level 2" end end end)())
    local found = NS.Search("kobold camp", {}); check("search", #found.quests == 1 and found.quests[1].id == 7 and found.quests[1].owners[1].state == "done")`);

  A(`NS.AddFriend("Pip Oakhollow")`);
  B(`NS.AddFriend("Mira Vale")`);
  C(`NS.AddFriend("Mira Vale")`);
  if (c) A(`NS.AddFriend("Bram Moss")`);
  settle();
  B(`check("not shared by itself", got() and got().quests == nil and got().pastquests == nil and not anywhere(NS.db, "Threat Within") and state("quests") == "private" and state("pastquests") == "private")`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.quests = true; NS.Chose(f) end`);
  settle();
  B(`check("the log alone: " .. log(got()), log(got()) == "Elwynn Forest: A Threat Within 1 active [Wolves slain 3/10, Speak with Marshal 1/1*]" and got().pastquests == nil and state("pastquests") == "private")`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.pastquests = true; NS.Chose(f) end`);
  settle();
  B(`check("and the history: " .. past(got()), past(got()) == "7 15 21 33 5261 783@-3 990001@0" and got().pastquests.names[990001] == "Brand New Errand")
    check("names of others stay with them", NS.db.questNames == nil)
    local lately = NS.PastQuests(got().pastquests); check("newest first, with their names", lately[1].name == "Brand New Errand" and lately[2].id == 783)`);
  // Abandoned: it leaves the log, here and for friends, is never finished, and can come back.
  A(`QUEST = { id = 1639, name = "Bartleby the Drunk", level = 10, steps = {} }
    table.insert(Game.log, QUEST); Fire("QUEST_ACCEPTED", 1639); RunTimers(); check("picked up", #NS.Character().quests == 2)`);
  settle();
  B(`check("friends see it", log(got()):find("Bartleby", 1, true) ~= nil); BEFORE = past(got())`);
  A(`table.remove(Game.log); Fire("QUEST_REMOVED", 1639, false); Fire("QUEST_LOG_UPDATE"); RunTimers()
    local char = NS.Character()
    check("abandoned", #char.quests == 1 and past(char) == "7 15 21 33 5261 783@-3 990001@0" and #NS.Search("bartleby", {}).quests == 0)`);
  settle();
  B(`check("gone for friends, and not finished", not log(got()):find("Bartleby", 1, true) and past(got()) == BEFORE and #NS.Search("bartleby", {}).quests == 0)`);
  A(`LAST = table.remove(Game.log); table.remove(Game.log); Fire("QUEST_REMOVED", 783, false); RunTimers(); RunTimers()
    check("the last one abandoned", #NS.Character().quests == 0)`);
  settle();
  B(`check("an empty log for friends", got().quests and #got().quests == 0 and state("quests") ~= "private")`);
  A(`Game.log = { { header = "Elwynn Forest" }, LAST, QUEST }; Fire("QUEST_ACCEPTED", 1639); RunTimers()
    table.remove(Game.log); Game.quests[1639] = true; Fire("QUEST_TURNED_IN", 1639, 0, 0); Fire("QUEST_REMOVED", 1639, false); RunTimers()
    local char = NS.Character(); check("finished later: " .. past(char), #char.quests == 1 and char.pastquests.days[1639] == NS.Day())`);
  settle();
  B(`check("friends see that too", got().pastquests.days[1639] == NS.Day())`);
  // Years of play: whole once, and then only what is new.
  A(`local char, n = NS.Character(), 0
    for id = 1, 9999 do if NS.Quest(id) and n < 2500 then Game.quests[id], n = true, n + 1 end end
    NS.Run("pastquests"); check("thousands", #char.pastquests.ids > 2400)`);
  const before = sent.a;
  settle();
  const whole = sent.a - before, then = sent.a;
  B(`check("all of them", #got().pastquests.ids > 2400 and NS.errors.sync == nil)`);
  A(`Game.quests[99999999] = nil; Fire("QUEST_TURNED_IN", 7, 0, 0)`);
  settle();
  B(`check("one more", got().pastquests.days[7] == NS.Day() and #got().pastquests.ids == #got().pastquests.ids)`);
  const one = sent.a - then;
  if (whole > 60 * (old ? 2 : 1) || one > 6 * (old ? 2 : 1)) throw new Error(`Thousands took ${whole} messages, and one more ${one}`);
  C(`check("an older addon still gets the rest", NS.db.friends[1].characters["Player-9-000A"].name == "Mira" and not NS.db.friends[1].characters["Player-9-000A"].quests and NS.errors.sync == nil)`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.quests, f.choice.pastquests = nil, nil; NS.Chose(f) end`);
  settle();
  B(`check("taken back", got().quests == nil and got().pastquests == nil and not anywhere(NS.db, "Brand New") and NS.errors.sync == nil and NS.errors.window == nil)`);
  A(`for _, key in ipairs({ "sync", "window", "quests", "pastquests" }) do check("no errors in " .. key .. ": " .. tostring(NS.errors[key]), NS.errors[key] == nil) end; print(passed .. " quest checks passed (${whole} messages for thousands, ${one} for one more)")`);
};
