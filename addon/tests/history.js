// Gold over time: what is kept, what is drawn, and what friends can tell from it.
module.exports = world => {
  const old = process.env.OLD;
  const { a, b, c, settle, sent } = world({
    a: ["Mira Vale", false], b: ["Pip Oakhollow", false], ...(old && { c: ["Bram Moss", false, old] }),
  });
  const A = src => a.run(src, "history a"), B = src => b.run(src, "history b"), C = src => c?.run(src, "history c");
  const all = src => { A(src); B(src); C(src); };
  const start = 1790000000;
  const later = days => all(`ServerTime = ${start} + ${days} * 86400`);
  const game = `
    function said(rows) local out = {}; for i, row in ipairs(rows or {}) do out[i] = (row[1] - Zero) .. ":" .. row[2] end return table.concat(out, " ") end
    function money(amount) Game.money = amount; Fire("PLAYER_MONEY"); RunTimers() end
    function entry(guid) for _, e in ipairs(NS.Entries()) do if e.key == guid or e.char.guid == guid then return e end end end
    function of(name) for _, e in ipairs(NS.Entries()) do if NS.FullName(e.char) == name then return e end end end
    ServerTime = ${start}; Zero = NS.Day and NS.Day()
  `;
  all(game);
  later(0);
  // The time on the cards: on the reader's own clock, whatever it is set to.
  A(`local was = ServerTime
    local function at(day, hour, minute, month) return os.time({ year = 2026, month = month or 3, day = day, hour = hour, min = minute }) end
    ServerTime = at(10, 0, 20)
    check("earlier today", NS.Clock(at(10, 0, 5)) == "today, 12:05 AM")
    check("yesterday, minutes ago", NS.Clock(at(9, 23, 58)) == "yesterday, 11:58 PM")
    check("this year", NS.Clock(at(8, 9, 7)) == "8 Mar, 9:07 AM")
    check("another year", NS.Clock(at(1, 13, 0) - 365 * 86400):find("^1 Mar 2025, ") ~= nil)
    ServerTime = at(1, 8, 0); check("the last day of the month before", NS.Clock(at(28, 15, 30, 2)) == "yesterday, 3:30 PM")
    Game24 = true; check("a 24-hour clock", NS.Clock(at(28, 15, 30, 2)) == "yesterday, 15:30"); Game24 = nil
    ServerTime = was`);
  A(`check("days are counted where the player lives", date("*t", 951825600 + (11016 - NS.Day(951825600)) * 86400).day == 29 and NS.DayText(11016) == "29 Feb 2000" and NS.Day(951868800) - NS.Day(951782400) == 1)
    CharacterSheetsDB = { characters = { ["Player-9-000Z"] = { guid = "Player-9-000Z", name = "Alt", surname = "Vale", money = 500000, scanned = { character = ${start} - 12 * 86400 } } } }
    Fire("ADDON_LOADED", "CharacterSheets")
    check("characters from before start with what they had", said(NS.db.characters["Player-9-000Z"].history) == "-12:5000")
    start("Player-9-000A", "Mira", "Vale", 100000)`);
  B(`Fire("ADDON_LOADED", "CharacterSheets"); start("Player-9-000B", "Pip", "Oakhollow", 70000)`);
  C(`Fire("ADDON_LOADED", "CharacterSheets"); start("Player-9-000C", "Bram", "Moss", 9)`);
  settle();
  A(`local char = NS.Character()
    check("nothing on the first day", char.history and #char.history == 0)
    NS.OpenGold(entry("Player-9-000A"))
    local page = CharacterSheetsWindow.pages.gold
    check("says when it starts", page.soon:IsShown() and page.soon:GetText():find("starts tomorrow", 1, true) and page.tiles[1].value:GetText() == "10g")
    money(120000); money(150000)
    check("today is not in it", #char.history == 0)`);
  later(1);
  A(`money(155000); check("the last of the day before is", said(NS.Character().history) == "0:1500"); money(90000); check("once a day", said(NS.Character().history) == "0:1500")`);
  later(4);
  A(`money(95050); check("days without playing take no room", said(NS.Character().history) == "0:1500 1:900")
    local mira, alt = entry("Player-9-000A"), entry("Player-9-000Z")
    check("the card has the newest time", mira.saved == ServerTime and alt.saved == ServerTime - 16 * 86400)
    NS.db.characters["Player-9-000Z"].scanned.bank = ServerTime + 9 * 86400
    check("never one from the future", entry("Player-9-000Z").saved == nil)
    NS.db.characters["Player-9-000Z"].scanned.bank = nil
    local line = NS.GoldLine({ NS.GoldPoints(mira), NS.GoldPoints(alt) })
    check("together", line.now == 595050 and line.first == Zero - 12)
    check("a new character isn't income", NS.LineAt(line, Zero - 12) == 650000 and NS.LineAt(line, Zero - 1) == 650000)
    check("carried on between records", NS.LineAt(line, Zero + 3) == 590000)
    check("today", NS.LineChange(line, NS.Day(), 1) == 5050)
    local most, when = NS.LinePeak(line, NS.Day())
    check("the most there was", most == 650000 and when == Zero - 12)`);

  // The page.
  A(`NS.OpenWindow("gold"); local page = CharacterSheetsWindow.pages.gold
    check("one character", page.charts[0]:IsShown() and page.tiles[1].value:GetText() == "9g 50s" and not page.splits:IsShown())
    page.who:GenerateMenu(); page.who.options["All my characters"].choose(); NS.RefreshWindow()
    check("everyone of mine", page.tiles[1].value:GetText() == "59g 50s" and page.tiles[2].value:GetText() == "+50s" and page.tiles[5].value:GetText() == "65g")
    check("one line, from the first day", #page.charts[0].content.lines == 1 and page.charts[0].content.days[1] == Zero - 12 and page.charts[0].content.days[#page.charts[0].content.days] == Zero + 4)
    page.splits.buttons[2]:Click()
    local chart = page.charts[1]
    check("a line for each", chart:IsShown() and not page.charts[0]:IsShown() and #chart.content.lines == 2 and chart.content.lines[1].color ~= chart.content.lines[2].color and page.names[2].text:GetText() == "Alt Vale")
    check("a line starts with its first record", chart.content.lines[1].values[1] == false and chart.content.lines[2].values[1] == 500000)
    chart:Point(0); check("the pointer says who had what", #GameTooltip.lines == 2 and GameTooltip.lines[2]:find("Alt Vale  50g", 1, true))
    chart:Point(10000); check("on the last day as well", #GameTooltip.lines == 3 and GameTooltip.lines[2]:find("Alt Vale", 1, true) and GameTooltip.lines[3]:find("9g 50s", 1, true))
    for _, button in ipairs(page.ranges.buttons) do button:Click(); check("every range draws", NS.errors.window == nil and chart.content.days[#chart.content.days] == NS.Day()) end
    page.splits.buttons[1]:Click()
    check("who gained and lost", page.list.lines[2].text == "Alt Vale" and page.list.lines[3].right == "−5g 49s")
    page.list.lines[3].click(); check("leads to the character", CharacterSheetsWindow.pages.character:IsShown())
    local hero = CharacterSheetsWindow.pages.character; check("the gold now is just that, with a graph to open", hero.purse.icon:IsShown() and hero.facts[1].under:GetText() == "Gold"); hero.purse:Click(); check("and back", page:IsShown() and page.tiles[1].value:GetText() == "9g 50s")
    page.who:GenerateMenu(); page.who.options["All my characters"].choose()`);

  // Sharing.
  A(`NS.AddFriend("Pip Oakhollow")`); B(`NS.AddFriend("Mira Vale")`); C(`NS.AddFriend("Mira Vale")`);
  if (c) A(`NS.AddFriend("Bram Moss")`);
  settle();
  A(`for _, f in ipairs(NS.db.friends) do f.choice.history = true; f.choice.skip["Player-9-000Z"] = true; NS.Chose(f) end`);
  settle();
  B(`local got = theirs("Player-9-000A"); check("never without the gold", got and got.history == nil and got.money == nil and NS.State(of("Mira Vale"), "history") == "private")`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.history = nil; f.choice.gold = true; NS.Chose(f) end`);
  settle();
  B(`local got = theirs("Player-9-000A"); check("gold alone says nothing of before", got.money == 95050 and got.history == nil)
    NS.OpenWindow("gold"); local page = CharacterSheetsWindow.pages.gold; page.who:GenerateMenu(); page.who.options["Everyone"].choose(); NS.RefreshWindow()
    check("and is named below", page.tiles[1].value:GetText() == "7g" and lines(page.list):find("only today's gold is shared: Mira Vale.", 1, true))`);
  A(`for _, f in ipairs(NS.db.friends) do f.choice.history = true; NS.Chose(f) end`);
  settle();
  B(`local got = theirs("Player-9-000A"); check("the history arrives", said(got.history) == "0:1500 1:900" and got.money == 95050)
    local function anywhere(value) if type(value) ~= "table" then return tostring(value):find("Alt", 1, true) or value == 5000 or value == Zero - 12 end; for k, v in pairs(value) do if anywhere(k) or anywhere(v) then return true end end end
    check("nothing of the character that isn't shared", not anywhere(NS.db.friends))
    NS.RefreshWindow(); local page = CharacterSheetsWindow.pages.gold
    check("people next to each other", #page.charts[1].content.lines == 2 and page.names[1].text:GetText() == "Me" and page.names[2].text:GetText() == "Mira Vale" and page.charts[1].content.days[1] == Zero)`);
  const before = sent.a;
  A(`money(200000)`); settle();
  const one = sent.a - before;
  A(`money(210000)`); settle();
  later(5);
  A(`money(220000)`); settle();
  B(`local got = theirs("Player-9-000A"); check("a new day is added", said(got.history) == "0:1500 1:900 4:2100" and got.money == 220000)`);
  if (sent.a - before > one * 4 + 4) throw new Error(`Three changes and a new day took ${sent.a - before} messages`);
  C(`local got = theirs("Player-9-000A"); check("an older addon still gets the gold", got and got.money == 220000 and got.history == nil and NS.errors.sync == nil)`);

  // Taking it back.
  A(`for _, f in ipairs(NS.db.friends) do f.choice.gold = nil; NS.Chose(f) end`);
  settle();
  B(`local got = theirs("Player-9-000A"); check("taken back with the gold", got.money == nil and got.history == nil)
    NS.RefreshWindow(); check("no longer drawn", CharacterSheetsWindow.pages.gold.tiles[1].value:GetText() == "7g")`);

  // Ten years of playing every day.
  A(`local rows, was = {}, 0
    for day = 0, 3650 do
      rows[#rows + 1] = { day, (day * 7919) % 100000 }
      rows = NS.Thin(rows, day + 1)
      for i = 2, #rows do assert(rows[i][1] > rows[i - 1][1], "out of order on day " .. day) end
      assert(rows[#rows][1] <= day)
      was = math.max(was, #rows)
    end
    check("ten years stay small: " .. was, was < 270)
    check("the last three months have every day", rows[#rows - 89][1] == 3650 - 89)
    local same = NS.Thin({ { 1, 5 }, { 2, 5 }, { 3, 5 }, { 4, 6 }, { 5, 5 } }, 6)
    check("the same again isn't kept", #same == 3 and same[2][1] == 4)
    -- Sides of a chart.
    for _, case in ipairs({ { 0, 0 }, { 0, 90 }, { 4000, 4100 }, { 0, 123456789 }, { 99990000, 100000000 }, { 1, 1000000000 } }) do
      local bottom, top, step = NS.ChartScale(case[1], case[2])
      check("a scale that fits", bottom <= case[1] and top >= case[2] and top > bottom and (top - bottom) / step <= 7 and (top - bottom) / step >= 1)
    end
    for _, span in ipairs({ 1, 7, 30, 90, 365, 3650 }) do local days = NS.ChartDays(100, 100 + span, 120); check("few enough days", #days <= 122 and days[1] == 100 and days[#days] == 100 + span) end`);

  // Many characters: the largest get a line, and the rest one together.
  A(`for i = 1, 14 do NS.db.characters["Player-9-1" .. i] = { guid = "Player-9-1" .. i, name = "Alt" .. i, level = i, money = i * 10000, history = { { Zero - 3, i * 50 } }, scanned = { character = GetServerTime(), history = GetServerTime() } } end
    NS.OpenWindow("gold"); local page = CharacterSheetsWindow.pages.gold; page.splits.buttons[2]:Click()
    local got = page.charts[2].content.lines
    check("eight lines at most", #got == 8 and got[8].name == "All others" and page.names[8]:IsShown())
    local sum = 0; for _, line in ipairs(got) do sum = sum + line.now end
    check("and nobody is missing", page.tiles[1].value:GetText() == "177g" and sum == 1770000)
    -- A clock that was wrong.
    local char = { money = 5000, history = { { Zero + 900, 7 } }, scanned = { character = GetServerTime() - 86400 } }
    NS.CloseDay(char); check("a wrong clock doesn't stay", said(char.history) == "4:50")
    -- Playing past midnight, and then logging out.
    ServerTime = ServerTime + 86400; money(777700); ServerTime = ServerTime + 86400; Fire("PLAYER_LOGOUT")
    local own = NS.Character(); local last = own.history[#own.history]
    check("midnight before a logout counts", last[1] == NS.Day() - 1 and last[2] == 7777 and own.goldDay == NS.Day())
    for key, text in pairs(NS.errors) do error(key .. ": " .. text) end
    print(passed .. " gold history checks passed")`);
};
