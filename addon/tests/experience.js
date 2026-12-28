// Experience and rested XP: what is recorded, how rested someone is by now, and what friends get.
module.exports = world => {
  const old = process.env.OLD;
  const { a, b, c, settle, sent } = world({
    a: ["Mira Vale", false], b: ["Pip Oakhollow", false], ...(old && { c: ["Bram Moss", false, old] }),
  });
  const A = src => a.run(src, "experience a"), B = src => b.run(src, "experience b"), C = src => c?.run(src, "experience c");
  const all = src => { A(src); B(src); C(src); };
  const start = 1790000000, hours = n => all(`ServerTime = ${start} + ${n} * 3600`);
  all(`ServerTime = ${start}
    function got() return theirs("Player-9-000A") end
    function entry(char) for _, e in ipairs(NS.Entries()) do if e.char == char then return e end end end
    function near(a, b) return math.abs(a - b) < 0.0001 end
    function well(rank) return { [1188] = { { 4, "Well Rested", 600, 600, rank, 5 } } } end
    function card(name) for _, l in ipairs(CharacterSheetsWindow.pages.characters.list.lines) do for _, one in ipairs(l.cards or {}) do if one.text == name then return one end end end end`);
  A(`Game.level, Game.xp, Game.xpMost, Game.rested, Game.resting = 41, 6250, 10000, 8000, true; Game.legacy = well(0)
    CharacterSheetsDB = { characters = { ["Player-9-000Z"] = { guid = "Player-9-000Z", name = "Alt", level = 30, scanned = { character = ${start}, experience = ${start} }, experience = { now = 100, most = 1000, rested = 0 } },
      ["Player-9-000Y"] = { guid = "Player-9-000Y", name = "Before", level = 30, scanned = { character = ${start} } } } }
    Fire("ADDON_LOADED", "CharacterSheets"); start("Player-9-000A", "Mira", "Vale", 100000)`);
  B(`Fire("ADDON_LOADED", "CharacterSheets"); start("Player-9-000B", "Pip", "Oakhollow", 70000)`);
  C(`Fire("ADDON_LOADED", "CharacterSheets"); start("Player-9-000C", "Bram", "Moss", 9)`);
  settle();
  A(`local one = NS.Character().experience
    check("recorded", one.now == 6250 and one.most == 10000 and one.rested == 8000 and one.resting == true)
    NS.OpenWindow("characters")
    local mira, before = card("Mira Vale"), card("Before")
    check("on the card", mira.level.left == "62% to level 42" and mira.level.right == "Rested 80%")
    check("not recorded shows nothing", before and before.level == nil)`);
  hours(80);
  A(`local alt, mira = NS.Experience(entry(NS.db.characters["Player-9-000Z"])), NS.Experience(entry(NS.Character()))
    check("a quarter of the pace outside an inn", near(alt.rested, 0.125) and alt.about)
    check("who is playing is never guessed", near(mira.rested, 0.8) and not mira.about)
    NS.db.characters["Player-9-000Z"].experience.resting = true
    alt = NS.Experience(entry(NS.db.characters["Player-9-000Z"]))
    check("5% every 8 hours in an inn", near(alt.rested, 0.5) and near(alt.wait, 160 * 3600))
    NS.db.characters["Player-9-000Z"].legacy = { { id = 1188, name = "Adventure", spent = 5, talents = { { id = 4, name = "Well Rested", rank = 5, max = 5 } } } }
    alt = NS.Experience(entry(NS.db.characters["Player-9-000Z"]))
    check("Well Rested makes it faster, and more", near(alt.rested, 0.6) and near(alt.cap, 1.8) and near(alt.wait, 160 * 3600))
    NS.RefreshWindow(); check("said to be worked out", card("Alt").level.right == "Rested ~60%")
    NS.db.characters["Player-9-000Z"].scanned.experience = ServerTime + 9 * 86400
    check("a time from the future proves nothing", NS.Experience(entry(NS.db.characters["Player-9-000Z"])).rested == 0)
    NS.db.characters["Player-9-000Z"].scanned.experience = ${start}`);
  hours(80 + 500);
  A(`NS.RefreshWindow(); check("never more than full", card("Alt").level.right == "Fully rested, 180%" and near(NS.Experience(entry(NS.db.characters["Player-9-000Z"])).rested, 1.8))
    card("Alt").click(); local page = CharacterSheetsWindow.pages.character
    check("on the character's page", page.meter:IsShown() and page.hover:IsShown())
    page.hover.scripts.OnEnter(page.hover)
    check("explained", table.concat(GameTooltip.lines, " "):find("180%% of a level, with 5 in Well Rested"))
    local bar = page.meter
    check("it runs on into the next level", near(NS.Experience(entry(NS.db.characters["Player-9-000Z"])).over, 0.9) and bar.more[1].fill:IsShown() and not bar.more[2].fill:IsShown() and bar.tip:IsShown())
    check("and says until when", table.concat(GameTooltip.lines, " "):find("90%% into level 31"))
    local alt = NS.db.characters["Player-9-000Z"]
    alt.experience.now = 900; NS.RefreshWindow(); check("and the one after", bar.more[2].fill:IsShown() and near(NS.Experience(entry(alt)).over, 1.7))
    alt.level = 58; check("but not past the highest", NS.Experience(entry(alt)).over == 1)
    alt.level = 59; NS.RefreshWindow(); check("where it is no use", NS.Experience(entry(alt)).over == 0 and not bar.more[1].fill:IsShown())
    NS.db.characters["Player-9-000Z"] = nil`);

  A(`NS.AddFriend("Pip Oakhollow")`);
  B(`NS.AddFriend("Mira Vale")`);
  C(`NS.AddFriend("Mira Vale")`);
  if (c) A(`NS.AddFriend("Bram Moss")`);
  settle();
  B(`check("not shared by itself", got() and got().experience == nil and NS.State(entry(got()), "experience") == "private" and NS.Experience(entry(got())) == nil)`);
  A(`Game.legacy = well(5); Game.rested = 17500; Fire("TRAIT_CONFIG_UPDATED"); Fire("UPDATE_EXHAUSTION"); for _, f in ipairs(NS.db.friends) do f.choice.experience = true; NS.Chose(f) end`);
  settle();
  B(`local one = got().experience
    check("it arrives", one and one.now == 6250 and one.most == 10000 and one.resting == true)
    check("nothing tells about a Legacy talent", got().legacy == nil and one.rested == 15000 and NS.Experience(entry(got())).ranks == nil)`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.legacy = true; NS.Chose(f) end`);
  settle();
  B(`local one = NS.Experience(entry(got())); check("with Legacy it is exact", got().experience.rested == 17500 and one.ranks == 5 and near(one.cap, 1.8) and not one.full)`);
  const before = sent.a;
  A(`for kill = 1, 10 do Game.xp, Game.rested = Game.xp + 100, Game.rested - 100; Fire("PLAYER_XP_UPDATE"); Fire("UPDATE_EXHAUSTION") end`);
  settle();
  B(`check("kills arrive", got().experience.now == 7250 and got().experience.rested == 16500)`);
  if (sent.a - before > 4 * (old ? 2 : 1)) throw new Error(`Ten kills took ${sent.a - before} messages`);
  A(`Game.level, Game.xp, Game.rested = 60, 0, nil; Fire("PLAYER_LEVEL_UP")`);
  settle();
  A(`NS.OpenWindow("characters"); check("nothing at the highest level", card("Mira Vale").level == nil)
    card("Mira Vale").click(); check("nor on the page", not CharacterSheetsWindow.pages.character.meter:IsShown())`);
  B(`check("nor for friends", NS.Experience(entry(got())) == nil and NS.State(entry(got()), "experience") == "shown")`);
  C(`check("an older addon still gets the rest", got() and got().name == "Mira" and got().experience == nil and NS.errors.sync == nil)`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.experience = nil; NS.Chose(f) end`);
  settle();
  B(`check("taken back", got().experience == nil and NS.errors.sync == nil and NS.errors.window == nil)`);
  A(`for _, key in ipairs({ "sync", "window", "experience" }) do check("no errors in " .. key .. ": " .. tostring(NS.errors[key]), NS.errors[key] == nil) end; print(passed .. " experience checks passed")`);
};
