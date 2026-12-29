// Legacy talents and challenges: two choices, because only one of them is about the character alone.
module.exports = world => {
  const old = process.env.OLD;
  const { a, b, c, settle, sent } = world({
    a: ["Mira Vale", false], b: ["Pip Oakhollow", false], ...(old && { c: ["Bram Moss", false, old] }),
  });
  const A = src => a.run(src, "legacy a"), B = src => b.run(src, "legacy b"), C = src => c?.run(src, "legacy c");
  const game = `
    function plant(work, well, thrill)
      Game.legacy = {
        [1187] = { { 1, "Working Overtime", 600, 600, work, 5 }, { 2, "Bartering", 1200, 600, 0, 2 }, { 3, "Master Chef", 1200, 1200, 0, 1 } },
        [1188] = { { 4, "Well Rested", 600, 600, well, 5 }, { 5, "Thrill of Adventure", 600, 1200, thrill, 5 }, { 6, "Secret plans", 900, 600, 0, 1, false } },
        [1189] = { { 7, "Gourmand", 600, 600, 0, 3 } },
      }
    end
    Game.above = { [1001] = "Classes" }
    Game.criteria = {
      [101] = { { "Freeze a boar", true } },
      [103] = { { "Reach the ice", true }, { "Hold it", false, 40, 150 } },
      [202] = { { nil, false, 0, 1, 201 } },
    }
    Game.challenges = {
      { "Mage", { { 101, "First Frost", true, true }, { 102, "Cold Hands", true, false }, { 103, "Deep Winter", false, false } }, 1001 },
      { "World", { { 202, "Second Wind", false, false, 201 } } },
    }
    Game.steps[201] = { 201, "First Wind", true, true }
    Game.renown = 7741
    function talents(char) local out = {}
      for _, tree in ipairs(char.legacy or {}) do for _, t in ipairs(tree.talents) do out[#out + 1] = t.name .. " " .. t.rank .. "/" .. t.max end end
      return table.concat(out, ", ")
    end
    function anywhere(value, what)
      if type(value) ~= "table" then return tostring(value):find(what, 1, true) ~= nil end
      for key, inside in pairs(value) do if anywhere(key, what) or anywhere(inside, what) then return true end end
      return false
    end`;
  for (const run of [A, B]) run(game);
  A(`Fire("ADDON_LOADED", "CharacterSheets"); plant(3, 5, 1); start("Player-9-000A", "Mira", "Vale", 5)`);
  B(`Fire("ADDON_LOADED", "CharacterSheets"); plant(0, 0, 0); start("Player-9-000B", "Pip", "Oakhollow", 7)`);
  C(`Fire("ADDON_LOADED", "CharacterSheets"); start("Player-9-000C", "Bram", "Moss", 9)`);
  settle();

  A(`local char = NS.Character()
    check("scanned without a problem: " .. tostring(NS.errors.challenges), NS.errors.challenges == nil)
    check("the talents with points", talents(char) == "Working Overtime 3/5, Well Rested 5/5, Thrill of Adventure 1/5")
    check("points in each tree", char.legacy[1].spent == 3 and char.legacy[2].spent == 6 and char.legacy[3].spent == 0 and char.legacy[3].name == "Resourcefulness")
    check("what it does at its rank", char.legacy[2].talents[1].about == "Gives 25% more.")
    check("points that are left aren't kept", not anywhere(NS.db, "99177") and not anywhere(NS.db, "99188"))
    check("nor a place the game hides", not anywhere(NS.db, "Secret plans"))
    check("challenges", char.challenges.points == 7741 and char.challenges.most == 7765 and #char.challenges.done == 3 and char.challenges.done[1].mine and not char.challenges.done[2].mine)
    check("nor who else finished it", not anywhere(NS.db, "Hidden Alt"))
    -- Clicked, but not applied.
    plant(5, 5, 5); Game.staged = true; Fire("TRAIT_CONFIG_UPDATED"); RunTimers()
    check("only what is applied counts", char.legacy[1].spent == 3)
    plant(3, 5, 1); Game.staged = false
    -- The game sometimes says zero right after a loading screen.
    plant(0, 0, 0); NS.scans.legacy(char)
    check("not believed at once", char.legacy[2].spent == 6)
    plant(3, 5, 1); RunTimers(); check("still there", char.legacy[2].spent == 6)
    local kept = Game.legacy; Game.legacy = nil; NS.scans.legacy(char); Game.legacy = kept
    check("a tree that isn't loaded clears nothing", char.legacy[2].spent == 6)
    -- The window.
    NS.OpenWindow("characters"); CharacterSheetsWindow.roster.lines[2].click()
    local page = CharacterSheetsWindow.pages.character
    page.tabs.legacy:Click()
    local list = page.detail
    local trees, found = 0, nil
    for _, line in ipairs(list.lines) do
      if line.tree then trees = trees + 1; for _, t in ipairs(line.tree) do if t.text == "Master Chef" then found = t end end end
    end
    check("every tree, also without points", trees == 3 and found.rank == 0 and found.row == 2 and found.column == 2)
    check("own challenges are there", lines(list):find("7741 of 7765 points earned", 1, true) and lines(list):find("Classes/1 finished by another character/1 of 3", 1, true) and not lines(list):find("First Frost", 1, true))
    -- Groups, what is in them, and what each one asks for, all by clicking.
    local function press(text)
      for _, line in ipairs(list.lines) do if (line.text or line.heading) == text then line.click() return end end
      error("no line called " .. text)
    end
    press("Classes"); check("its groups", lines(list):find("Mage/1 finished by another character/1 of 3", 1, true))
    press("Mage"); check("finished ones say when", lines(list):find("First Frost/Do First Frost./2 Jan", 1, true) and lines(list):find("Cold Hands/Do Cold Hands./By another character", 1, true))
    check("how far the others are", lines(list):find("Deep Winter/Do Deep Winter./1 of 2", 1, true))
    press("Deep Winter")
    local steps = {}
    for _, line in ipairs(list.lines) do if line.step then steps[line.step] = line end end
    check("what it asks for", steps["Reach the ice"].state == "done" and steps["Hold it"].state == nil and steps["Hold it"].right == "40 of 150")
    press("Deep Winter"); press("Classes"); check("closed again", not lines(list):find("Mage/", 1, true))
    press("World"); press("Second Wind")
    local named; for _, line in ipairs(list.lines) do if line.step == "First Wind" then named = true end end
    check("a challenge that asks for another one", named)
    -- Another character's day isn't kept, and neither is a step of a finished one.
    check("only its own day", char.challenges.done[1].day == 20455 and char.challenges.done[2].day == nil)
    check("steps are kept apart", char.challengeSteps[103][2] == 40 and char.challengeSteps[101] == nil and not anywhere(char.challenges, "40"))
    NS.OpenWindow("characters"); NS.SearchFor("well rested")
    check("found by name", lines(CharacterSheetsWindow.pages.search.list):find("Well Rested/.*5/5.*/Adventure talent"))
    NS.SearchFor("")`);

  // Off for everyone, and each on its own.
  A(`NS.AddFriend("Pip Oakhollow")`);
  B(`NS.AddFriend("Mira Vale")`);
  C(`NS.AddFriend("Mira Vale")`);
  if (c) A(`NS.AddFriend("Bram Moss")`);
  settle();
  B(`local got = theirs("Player-9-000A")
    check("not shared by itself", got and got.legacy == nil and got.challenges == nil)
    for _, e in ipairs(NS.Entries()) do if e.char == got then check("and said so", NS.State(e, "legacy") == "private" and NS.State(e, "challenges") == "private") end end`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.legacy = true; NS.Chose(f) end`);
  settle();
  B(`local got = theirs("Player-9-000A")
    check("talents arrive", talents(got) == "Working Overtime 3/5, Well Rested 5/5, Thrill of Adventure 1/5" and got.legacy[2].spent == 6)
    check("in this game's words", got.legacy[2].talents[1].about == "Gives 25% more.")
    check("without the challenges", got.challenges == nil)
    -- What the talents alone say about the rest of the account: nothing.
    for _, f in ipairs(NS.db.friends) do check("no points of the whole account", not anywhere(f, "7741") and not anywhere(f, "7765")) end
    for _, e in ipairs(NS.Entries()) do if e.char == got then check("the challenges are named as private", NS.State(e, "challenges") == "private") end end
    local whole = NS.LegacyTrees(got.legacy)
    check("the whole tree is drawn", #whole == 3 and #whole[1].talents == 3)`);

  // Turning on the challenges warns before anything is applied.
  A(`NS.OpenWindow("friends")
    local page = CharacterSheetsWindow.pages.friends
    local function warned() for _, l in ipairs(page.choices.lines) do if l.note and l.note:find("whole Battle.net account", 1, true) then return true end end return false end
    check("no warning for talents", choice("Legacy talents").switches[1].on and not warned())
    choice("Legacy challenges").switches[1].set(true)
    check("a warning before it counts", warned() and page.bar:IsShown())`);
  settle();
  B(`check("not sent before Apply", theirs("Player-9-000A").challenges == nil)`);
  A(`for _, f in ipairs(NS.db.friends) do f.draft = nil end
    apply()
    for _, f in ipairs(NS.db.friends) do f.choice.challenges = true; NS.Chose(f) end`);
  settle();
  B(`local got = theirs("Player-9-000A").challenges
    check("challenges arrive", got.points == 7741 and got.most == 7765 and #got.done == 3 and got.done[1].mine and got.done[2].mine == nil)
    local groups = NS.Challenges(got)
    check("with their names", groups[1].name == "Classes" and groups[1].subs[1].name == "Mage" and groups[1].subs[1].rows[1].about.name == "First Frost" and groups[1].subs[1].rows[1].day == 20455 and groups[1].subs[1].rows[2].day == nil and groups[1].subs[1].rows[3].about.name == "Deep Winter" and groups[2].rows[1].about.name == "First Wind")
    local who = theirs("Player-9-000A")
    check("how far they are is theirs alone", who.challengeSteps == nil and NS.ChallengeSteps(groups[1].subs[1].rows[3])[2].have == nil and NS.ChallengeSteps(groups[1].subs[1].rows[1])[1].done)
    NS.OpenWindow("characters")
    for _, line in ipairs(CharacterSheetsWindow.roster.lines) do if line.text == "Mira Vale" then line.click() end end
    CharacterSheetsWindow.pages.character.tabs.legacy:Click()
    check("and are shown", lines(CharacterSheetsWindow.pages.character.detail):find("7741 of 7765 points earned", 1, true))`);

  const before = sent.a;
  A(`Fire("TRAIT_CONFIG_UPDATED"); Fire("ACHIEVEMENT_EARNED")`);
  settle();
  A(`local at = NS.Character().scanned.challenges
    Game.criteria[103][2][3] = 90; Fire("CRITERIA_UPDATE"); RunTimers()
    check("steps move on", NS.Character().challengeSteps[103][2] == 90 and NS.Character().scanned.challenges == at)`);
  settle();
  if (sent.a !== before) throw new Error("Legacy that stayed the same was sent again");
  A(`Game.challenges[1][2][3][3], Game.challenges[1][2][3][4], Game.renown = true, true, 7742
    plant(3, 5, 2); Fire("TRAIT_CONFIG_UPDATED"); Fire("ACHIEVEMENT_EARNED")`);
  settle();
  B(`local got = theirs("Player-9-000A")
    check("changes arrive", talents(got):find("Thrill of Adventure 2/5", 1, true) and got.challenges.points == 7742 and #got.challenges.done == 4)`);
  if (sent.a - before > 8 * (old ? 2 : 1)) throw new Error(`Two changes took ${sent.a - before} messages`);
  C(`local got = theirs("Player-9-000A"); check("an older addon still gets the rest", got and got.name == "Mira" and got.professions and (got.legacy == nil or NS.LegacyTrees) and NS.errors.sync == nil)`);
  // Points taken back at a trainer, and then the sharing.
  A(`plant(0, 1, 0); Fire("TRAIT_CONFIG_UPDATED"); RunTimers()
    check("a reset counts on second look", talents(NS.Character()) == "Well Rested 1/5")
    for _, f in ipairs(NS.db.friends) do f.choice.challenges = nil; NS.Chose(f) end`);
  settle();
  B(`local got = theirs("Player-9-000A")
    check("the reset arrives", talents(got) == "Well Rested 1/5")
    check("taken back", got.challenges == nil and got.legacy ~= nil and NS.errors.sync == nil and NS.errors.window == nil)`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.legacy = nil; NS.Chose(f) end`);
  settle();
  B(`check("all taken back", theirs("Player-9-000A").legacy == nil)`);
  A(`check("no errors", NS.errors.sync == nil and NS.errors.window == nil and NS.errors.legacy == nil and NS.errors.challenges == nil); print(passed .. " Legacy checks passed")`);
};
