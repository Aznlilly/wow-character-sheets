// Class talents and reputations: two choices, and nothing the game counts for a whole account.
module.exports = world => {
  const old = process.env.OLD;
  const { a, b, c, settle, sent } = world({
    a: ["Mira Vale", false], b: ["Pip Oakhollow", false], ...(old && { c: ["Bram Moss", false, old] }),
  });
  const A = src => a.run(src, "talents a"), B = src => b.run(src, "talents b"), C = src => c?.run(src, "talents c");
  const game = `
    local function trees(deflection, impale, cruelty)
      return { { 11, "Arms", { 2001, "Deflection", 600, 600, deflection, 5, nil, 2002 }, { 2002, "Impale", 1200, 1200, impale, 2 } }, { 12, "Fury", { 2003, "Cruelty", 600, 600, cruelty, 5 } }, { 13, "Protection", { 2004, "Toughness", 600, 600, 0, 5 } } }
    end
    function learn(one, two) Game.talents = { trees(unpack(one)), two and trees(unpack(two)) or nil } end
    Game.factions = {
      { id = 469, name = "Alliance", kind = "group" }, { id = 72, name = "Stormwind", standing = 6, from = 9000, to = 21000, now = 13350 }, { id = 47, name = "Ironforge", standing = 8, from = 42000, to = 42999, now = 42500 },
      { id = 900, name = "Neutral", kind = "group", folded = true }, { id = 169, name = "Steamwheedle Cartel", kind = "subgroup", own = true, standing = 4, from = 0, to = 3000, now = 100 },
      { id = 21, name = "Booty Bay", kind = "child", standing = 3, from = -3000, to = 0, now = -1000 }, { id = 529, name = "Argent Dawn", standing = 5, from = 3000, to = 9000, now = 3000 },
      { id = 2802, name = "Shared Standing", standing = 5, from = 0, to = 10, now = 5, account = "said" }, { id = 2803, name = "Shared Too", standing = 5, from = 0, to = 10, now = 5, account = "asked" }, { id = 2804, name = "Shared Renown", standing = 5, from = 0, to = 10, now = 5, account = "major" },
    }
    function faction(id) for _, f in ipairs(Game.factions) do if f.id == id then return f end end end
    function talents(char) local out = {}
      for _, tree in ipairs(char.talents or {}) do for _, t in ipairs(tree.talents) do out[#out + 1] = tree.set .. (tree.active and "*" or "") .. " " .. t.name .. " " .. t.rank .. "/" .. t.max end end
      return table.concat(out, ", ")
    end
    function standings(char) local out = {}
      for _, r in ipairs(char.reputation or {}) do out[#out + 1] = ("%s: %s %s %d/%d"):format(r.group, r.name, r.label, r.value, r.most) end
      return table.concat(out, ", ")
    end
    function anywhere(value, what)
      if type(value) ~= "table" then return tostring(value):find(what, 1, true) ~= nil end
      for key, inside in pairs(value) do if anywhere(key, what) or anywhere(inside, what) then return true end end
      return false
    end
    ALL = "Alliance: Stormwind Honored 4350/12000, Alliance: Ironforge Exalted 0/0, Steamwheedle Cartel: Steamwheedle Cartel Neutral 100/3000, Steamwheedle Cartel: Booty Bay Unfriendly 2000/3000, Neutral: Argent Dawn Friendly 0/6000"
  `;
  for (const run of [A, B]) run(game);
  A(`Fire("ADDON_LOADED", "CharacterSheets"); learn({ 4, 0, 5 }, { 0, 2, 0 }); start("Player-9-000A", "Mira", "Vale", 5)`);
  B(`Fire("ADDON_LOADED", "CharacterSheets"); learn({ 1, 0, 0 }); start("Player-9-000B", "Pip", "Oakhollow", 7)`);
  C(`Fire("ADDON_LOADED", "CharacterSheets"); start("Player-9-000C", "Bram", "Moss", 9)`);
  settle();

  A(`local char = NS.Character()
    check("both sets, and which one is in use", talents(char) == "1* Deflection 4/5, 1* Cruelty 5/5, 2 Impale 2/2")
    check("three trees for each, in the game's order", #char.talents == 6 and char.talents[1].name == "Arms" and char.talents[3].name == "Protection" and char.talents[1].spent == 4)
    check("how the class looks is kept once", #NS.db.talentTrees[char.classFile] == 3 and #NS.db.talentTrees[char.classFile][1].talents == 2)
    check("every faction, also in a folded group", standings(char) == ALL)
    check("folded groups are folded again", faction(900).folded and not faction(469).folded)
    check("nothing that counts for the whole account", not anywhere(NS.db, "Shared"))
    -- Folded groups are looked into only once.
    local folds = Game.folds
    faction(529).now, faction(529).standing = 9100, 6; faction(529).from, faction(529).to = 9000, 21000
    Fire("UPDATE_FACTION"); RunTimers()
    check("changes in a folded group are seen", standings(char):find("Argent Dawn Honored 100/12000", 1, true) and Game.folds == folds)
    faction(529).now, faction(529).standing = 3000, 5; faction(529).from, faction(529).to = 3000, 9000; Fire("UPDATE_FACTION"); RunTimers()
    check("and the order stays", standings(char) == ALL)
    local kept = Game.factions; Game.factions = {}; NS.scans.reputation(char); Game.factions = kept
    check("a list that isn't loaded clears nothing", standings(char) == ALL)
    -- Clicked, but not applied.
    learn({ 5, 2, 5 }, { 0, 2, 0 }); Game.staged = true; Fire("TRAIT_CONFIG_UPDATED"); RunTimers()
    check("only what is applied counts", char.talents[1].spent == 4)
    Game.staged = false; learn({ 4, 0, 5 }, { 0, 2, 0 })
    Game.set = 2; Fire("ACTIVE_TALENT_GROUP_CHANGED"); RunTimers()
    check("the other set in use", talents(char) == "1 Deflection 4/5, 1 Cruelty 5/5, 2* Impale 2/2")
    Game.set = 1; Fire("ACTIVE_TALENT_GROUP_CHANGED"); RunTimers()
    local had = Game.talents; Game.talents = nil; NS.scans.talents(char); Game.talents = had
    check("talents that aren't loaded clear nothing", char.talents[1].spent == 4)
    -- The window.
    NS.OpenWindow("characters"); CharacterSheetsWindow.roster.lines[2].click()
    local page = CharacterSheetsWindow.pages.character
    local function trees() local n = 0; for _, line in ipairs(page.detail.lines) do if line.trees then n = n + 1 end end return n end
    page.tabs.talents:Click()
    local shown = lines(page.detail)
    check("both sets are there, the one in use first", trees() == 2 and shown:find("First set.*4 / 5 / 0.*Second set.*2 / 0 / 0"))
    local first = page.detail.lines[2]
    local arms = first.trees[1]
    -- The game's own picture goes behind the trees, a third behind each, never stretched.
    check("the class has its picture", first.art == "talent-background-" .. char.classFile:lower())
    check("in the places of the game", arms.columns == 2 and first.rows == 2 and arms.cells[2].column == 2 and arms.cells[2].row == 2)
    check("with an arrow to what it leads to", #arms.links == 1 and arms.links[1].from[1] == 1 and arms.links[1].to[1] == 2 and not arms.links[1].on)
    check("the arrows aren't in what is shared", char.talents[1].talents[1].to == nil)
    -- One set only.
    local both = char.talents; char.talents = { both[1], both[2], both[3] }; NS.RefreshWindow()
    check("no second set, no headings", trees() == 1 and not lines(page.detail):find("First set", 1, true))
    char.talents = both
    -- The other set can't always be read.
    local real = C_SpecializationInfo.GetCombatConfigIDForSpecGroup
    C_SpecializationInfo.GetCombatConfigIDForSpecGroup = function(set) return set == Game.set and set or nil end
    NS.scans.talents(char)
    check("what was read before stays", talents(char) == "1* Deflection 4/5, 1* Cruelty 5/5, 2 Impale 2/2")
    Game.set = 2; NS.scans.talents(char)
    check("also after switching", talents(char) == "1 Deflection 4/5, 1 Cruelty 5/5, 2* Impale 2/2")
    Game.set = 1; C_SpecializationInfo.GetCombatConfigIDForSpecGroup = real; NS.scans.talents(char)
    check("the check says so", select(2, NS.TalentCheck()) == true)
    -- Classes nobody plays here.
    Game.classes = { [1482] = { { 21, "Arcane", { 3001, "Arcane Focus", 600, 600, 0, 5 } }, { 22, "Fire", { 3002, "Ignite", 600, 600, 0, 5 } }, { 23, "Frost", { 3003, "Shatter", 600, 600, 0, 5 } } }, [1488] = { { 31, "Combat", { 3101, "Precision", 600, 600, 0, 5, nil, 3102 }, { 3102, "Riposte", 600, 1200, 0, 1 } } } }
    PlayerSpellsFrame = { IsShown = function() return true end }
    NS.LearnClasses(); check("never while the game's window is open", Game.views == nil)
    PlayerSpellsFrame = nil; for _ = 1, 12 do RunTimers() end
    check("other classes are learned", NS.db.talentTrees.ROGUE and NS.db.talentTrees.ROGUE[1].talents[1].to[1] == 3102 and NS.db.talentTrees.MAGE and #NS.db.talentTrees.MAGE == 3)
    check("not the ones the game doesn't show", NS.db.talentTrees.PRIEST == nil and NS.treesProblem == nil)
    local views = Game.views; NS.LearnClasses(); for _ = 1, 12 do RunTimers() end
    check("only once", Game.views == views)
    local odd = { { talents = { { id = 1, x = 610, y = 600 }, { id = 2, x = 1800, y = 605 }, { id = 3, x = 1205, y = 1810 } } }, { talents = { { id = 4, x = 7000, y = 1200 } } } }
    check("places that are a little off, and gaps", NS.PlaceTalents(odd) == 3 and odd[1].columns == 3 and odd[1].places[2][1] == 3 and odd[1].places[3][2] == 3 and odd[2].places[4][2] == 2)
    page.tabs.reputation:Click()
    check("reputation is shown", lines(page.detail):find("4,350 / 12,000", 1, true) and lines(page.detail):find("Booty Bay", 1, true))
    NS.SearchFor("cruelty")
    check("a talent is found", lines(CharacterSheetsWindow.pages.search.list):find("Cruelty/.*5/5.*/Fury"))
    NS.SearchFor("argent dawn")
    check("a faction is found", lines(CharacterSheetsWindow.pages.search.list):find("Argent Dawn/.*Friendly"))
    NS.SearchFor("")`);

  A(`NS.AddFriend("Pip Oakhollow")`);
  B(`NS.AddFriend("Mira Vale")`);
  C(`NS.AddFriend("Mira Vale")`);
  if (c) A(`NS.AddFriend("Bram Moss")`);
  settle();
  B(`local got = theirs("Player-9-000A")
    check("not shared by itself", got and got.talents == nil and got.reputation == nil)
    for _, e in ipairs(NS.Entries()) do if e.char == got then check("and said so", NS.State(e, "talents") == "private" and NS.State(e, "reputation") == "private") end end`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.talents = true; NS.Chose(f) end`);
  settle();
  B(`local got = theirs("Player-9-000A")
    check("talents arrive", talents(got) == "1* Deflection 4/5, 1* Cruelty 5/5, 2 Impale 2/2" and #got.talents == 6 and got.talents[1].icon == 6001)
    check("without reputation", got.reputation == nil)
    local sets = NS.TalentSets(got, got.talents)
    check("the whole tree is drawn", #sets == 2 and sets[1].points == "4 / 5 / 0" and #sets[1].trees[1].talents == 2)`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.reputation = true; NS.Chose(f) end`);
  settle();
  B(`check("reputation arrives", standings(theirs("Player-9-000A")) == ALL)
    for _, f in ipairs(NS.db.friends) do check("and nothing of the whole account", not anywhere(f, "Shared")) end`);
  const before = sent.a;
  A(`Fire("TRAIT_CONFIG_UPDATED"); Fire("UPDATE_FACTION")`);
  settle();
  if (sent.a !== before) throw new Error("Talents or standings that stayed the same were sent again");
  A(`for kill = 1, 10 do faction(72).now = faction(72).now + 5; Fire("UPDATE_FACTION") end; learn({ 5, 0, 5 }, { 0, 2, 0 }); Fire("TRAIT_CONFIG_UPDATED")`);
  settle();
  B(`local got = theirs("Player-9-000A")
    check("changes arrive", talents(got):find("Deflection 5/5", 1, true) and standings(got):find("Stormwind Honored 4400/12000", 1, true))`);
  if (sent.a - before > 8 * (old ? 2 : 1)) throw new Error(`Ten kills and a talent took ${sent.a - before} messages`);
  C(`local got = theirs("Player-9-000A"); check("an older addon still gets the rest", got and got.name == "Mira" and got.professions and got.reputation == nil and NS.errors.sync == nil)`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.talents, f.choice.reputation = nil, nil; NS.Chose(f) end`);
  settle();
  B(`local got = theirs("Player-9-000A"); check("all taken back", got.talents == nil and got.reputation == nil and NS.errors.sync == nil and NS.errors.window == nil)`);
  A(`for _, key in ipairs({ "sync", "window", "talents", "reputation" }) do check("no errors in " .. key .. ": " .. tostring(NS.errors[key]), NS.errors[key] == nil) end; print(passed .. " talent and reputation checks passed")`);
};
