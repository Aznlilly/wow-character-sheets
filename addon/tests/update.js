// The notice about a newer version of the addon.
module.exports = world => {
  const share = `RunTimers() local f = NS.db.friends[1]; NS.SetShared(f, NS.MyEntries()[1], true); NS.Chose(f)`;
  const { a, b, settle } = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false] });
  const A = src => a.run(src, "update a"), B = src => b.run(src, "update b");
  A(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-1-0A", "Mira", "Vale", 1) NS.version = "0.13.0" NS.changed = "0.13.0" NS.closeBefore = "0.12.0"`);
  B(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-1-0B", "Pip", "Oakhollow", 1) NS.version = "0.14.0" NS.changed = "0.14.0" NS.closeBefore = "0.14.0"`);
  // What someone reads: the lines are broken by the addon, and commands are styled.
  A(`function read(text)
      return (text:gsub("\`", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s+", " "):gsub(" ([.,:])", "%1"):gsub("| ", "|"))
    end`);
  A(`RunTimers() said = {}
    NS.Print = function(text) said[#said + 1] = text end
    function settings()
      NS.OpenWindow("settings")
      return read(lines(CharacterSheetsWindow.pages.settings.list))
    end
    function popup()
      local w = CharacterSheetsUpdate
      return w and w:IsShown() and read(w.title:GetText() .. "|" .. w.text:GetText() .. "|" .. w.needs:GetText() .. "|" .. w.how:GetText()) or nil
    end
    function press(button) CharacterSheetsUpdate[button].scripts.OnClick(CharacterSheetsUpdate[button]) end
    NS.AddFriend("Pip Oakhollow") ${share}`);
  B(`NS.Print = function() end NS.AddFriend("Mira Vale") ${share}`);
  settle();
  A(`check("a small window says so", NS.NewVersion() == "0.14.0" and #said == 0 and popup() == "New version 0.14.0, please update|Your Character Sheets addon is still version 0.13.0.|WoW needs a restart|Close WoW completely, put in the new version from our website, and start WoW again.")
    check("with the link", CharacterSheetsUpdate.copy:IsShown())
    check("in the settings, with the address", settings():find("Version 0.14.0 is out", 1, true) and CharacterSheetsWindow.nav.settings.dot:IsShown())
    local function hear(version) Fire("CHAT_MSG_ADDON", "CharacterSheets", "V:" .. version, "WHISPER", "Pip Oakhollow") RunTimers() end
    for _, version in ipairs({ "0.14.0", "0.13.5", "0.12.0", "99.0.0", "0.9999.0", "0.15", "0.15.0 at evil.example", "|cffff00000.15.0" }) do hear(version) end
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "V:0.20.0", "WHISPER", "Some Stranger")
    RunTimers()
    local function need(text) Fire("CHAT_MSG_ADDON", "CharacterSheets", "N:close=" .. text, "WHISPER", "Pip Oakhollow") end
    hear("0.14.0")
    for _, text in ipairs({ "", "0.13", "0.20.0", "never" }) do need(text) end
    check("only a full close is sure to work", NS.HowToUpdate():find("close WoW completely", 1, true))
    need("0.13.0")
    check("unless a reload is enough", settings():find("Then type /reload twice: the first loads the new version, the second saves", 1, true) and popup():find("|No restart needed|Put in the new version from our website. Then type /reload twice.", 1, true) and not settings():find("completely", 1, true))
    local how = CharacterSheetsUpdate.how
    check("a command stays in one piece", how:GetText():find("|cfff1efe9/reload|r", 1, true) and not how:GetText():find("/\\n", 1, true))
    check("with a box behind it", #how.chips == 1 and how.chips[1].wide:IsShown())
    local text, broken = CreateFrame("Frame"):CreateFontString(), 0
    for width = 60, 500 do
      NS.skin.SetProse(text, "small", "Then type \`/reload\` twice, or \`/sheets\`.", width)
      for line in text:GetText():gmatch("[^\\n]+") do
        broken = broken + ((line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")):find("/%s*$") and 1 or 0)
      end
      broken = broken + (#text.chips == 2 and text.chips[2].tall:IsShown() and 0 or 1)
    end
    check("at any width", broken == 0)
    for _, wrong in ipairs({ 0, 5000 }) do
      text = CreateFrame("Frame"):CreateFontString()
      local real = Region.GetStringWidth
      Region.GetStringWidth = function() return wrong end
      local many = NS.skin.CountLines("small", ("word "):rep(60), 400)
      NS.skin.SetProse(text, "small", "Then type \`/reload\` twice.", 400)
      Region.GetStringWidth = real
      check("without widths there is room enough, and every word", many >= 4 and many <= 8 and text:GetText() == "Then type |cfff1efe9/reload|r twice.")
    end
    NS.skin.SetProse(text, "small", "Then type \`/reload\` twice.", 400)
    NS.skin.SetProse(text, "small", "Nothing to type.")
    check("and none without a command", text:GetText() == "Nothing to type." and not text.chips[1].wide:IsShown())
    need("0.13.1")
    popup()
    check("someone further behind has to close", NS.HowToUpdate():find("close WoW completely", 1, true))
    check("nothing else counts", NS.NewVersion() == "0.14.0" and #said == 0)
    Fire("PLAYER_REGEN_DISABLED")
    check("a fight closes it", not popup() and not NS.db.update.later)
    Fire("PLAYER_REGEN_ENABLED")
    check("and it comes back", popup())
    NS.Pick({ title = "", text = "", rows = {}, label = function() return "" end, done = function() end })
    check("one question at a time", not popup() and not NS.db.update.later)
    CharacterSheetsPicker:Hide()
    check("then this one again", popup())
    press("later")
    check("later", not popup() and NS.db.update.later == ServerTime + 4 * 3600)
    NS.CheckVersion() RunTimers()
    check("not at a login soon after", not popup() and #HoursAway > 0 and CharacterSheetsWindow.nav.settings.dot:IsShown())
    ServerTime = ServerTime + 4 * 3600 + 1
    HoursAway[1]()
    check("but after a few hours", popup())
    CharacterSheetsUpdate:Hide()
    check("Escape means later", NS.db.update.later == ServerTime + 4 * 3600)
    ServerTime = ServerTime + 5 * 3600
    NS.CheckVersion() RunTimers()
    press("skip")
    check("skipped", not popup() and not CharacterSheetsWindow.nav.settings.dot:IsShown() and settings():find("Version 0.14.0 is out", 1, true))
    ServerTime = ServerTime + 9 * 3600
    NS.CheckVersion() hear("0.14.0")
    check("never again for this one", not popup())
    Game.combat = true
    hear("0.15.0")
    check("quiet in a fight", not popup())
    Game.combat = false
    Fire("PLAYER_REGEN_ENABLED")
    check("the next version is news", popup():find("0.15.0", 1, true) and NS.NewVersion() == "0.15.0")
    NS.shared = { sources = {}, sheets = {}, app = { addon = "0.15.0", manual = false } }
    check("with the app", settings():find("WoW needs a restart for this one. Close it completely, and the Character Sheets app puts it in.", 1, true) and not settings():find("Get it from", 1, true))
    CharacterSheetsUpdate:Hide() NS.db.update.later = nil NS.CheckVersion() RunTimers()
    check("the window too", popup():find("Close WoW completely, open the Character Sheets app, which installs it, and start WoW again.", 1, true) and not CharacterSheetsUpdate.copy:IsShown())
    NS.shared.app.manual = true
    check("or by hand", select(2, NS.HowToUpdateShort()) == "Close WoW completely, press Check now in the Character Sheets app's settings, and start WoW again.")
    check("with the app, by hand", settings():find("press Check now", 1, true))
    NS.version = "0.15.0" NS.CheckVersion() RunTimers()
    check("gone once it's there", NS.NewVersion() == nil and not settings():find("is out", 1, true) and not CharacterSheetsWindow.nav.settings.dot:IsShown() and not popup())
    NS.shared.app.addon = "0.16.0" NS.CheckVersion() RunTimers()
    check("the app knows of one", popup() and NS.NewVersion() == "0.16.0")
    check("until the app says how, a full close", NS.HowToUpdate():find("completely", 1, true))
    NS.shared.app.close, NS.shared.app.manual = false, nil NS.CheckVersion()
    check("the app puts it in while playing", settings():find("puts it in while you play. Then type /reload twice", 1, true) and popup():find("|No restart needed|Open the Character Sheets app, which installs it. Then type /reload twice.", 1, true))
    NS.db.update = nil
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:2:x:y", "WHISPER", "Some Stranger") RunTimers()
    check("strangers can't", NS.NewVersion() == nil)
    local before = NS.db.friends[1].characters
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:2:x:y", "WHISPER", "Pip Oakhollow") RunTimers()
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:2:x:y", "WHISPER", "Pip Oakhollow") RunTimers()
    check("too new to read", popup():find("^New version out, please update.*|Restart WoW to be safe|") and #said == 0 and NS.db.friends[1].characters == before)
    NS.version = "0.16.0" NS.shared.app.addon = "0.16.0" NS.CheckVersion()
    check("and gone after updating", NS.NewVersion() == nil)
    -- However many versions lie in between, one that needs a restart is enough.
    local function jump(from, to, before, close)
      NS.version, NS.db.update = from, nil
      NS.shared.app = { addon = to, close = close, before = before }
      NS.CheckVersion() RunTimers()
      return (NS.HowToUpdateShort())
    end
    for _, case in ipairs({ { "0.14.0", "0.21.0", "0.19.0", true }, { "0.18.9", "0.21.0", "0.19.0", true }, { "0.19.0", "0.21.0", "0.19.0", false }, { "0.20.0", "0.21.0", "0.19.0", false }, { "0.20.0", "0.21.0", "0.21.0", true } }) do
      check(case[1] .. " to " .. case[2], jump(case[1], case[2], case[3], false) == (case[4] and "WoW needs a restart" or "No restart needed"))
    end
    check("files that are missing need one too", jump("0.20.0", "0.21.0", "0.19.0", true) == "WoW needs a restart")
    jump("0.14.0", "0.21.0", "0.19.0", true)
    NS.shared, NS.version = nil, "0.19.0" NS.CheckVersion()
    check("updated only part of the way", NS.NewVersion() == "0.21.0" and NS.HowToUpdateShort() == "No restart needed")
    NS.db.update = nil
    -- The start after an update: once in the chat, and in the settings until it's saved.
    local function start(savedBy, first, last)
      NS.version, NS.lastFile, NS.closeBefore, NS.keptAside, NS.justUpdated, NS.toldUpdated = first, last, "0.15.0", nil, nil, nil
      CharacterSheetsDB = { schema = 1, addonVersion = savedBy, characters = { kept = { guid = "kept" } } }
      Fire("ADDON_LOADED", "CharacterSheets") NS.db.update = nil
      RunTimers()
    end
    said, NS.shared, NS.changed = {}, nil, "0.16.0"
    start("0.15.0", "0.16.0", "0.16.0")
    check("loaded, not saved yet", #said == 1 and said[1] == "Version 0.16.0 is loaded. Type \`/reload\` once more, or log out, to save your characters with it.")
    check("the settings say so too", settings():find("Version 0.16.0 is loaded", 1, true) and settings():find("The same as typing /reload", 1, true))
    check("and the data is in use", CharacterSheetsDB.addonVersion == "0.16.0" and NS.db.characters.kept)
    start("0.16.0", "0.16.0", "0.16.0")
    check("quiet once it's saved", #said == 1 and not settings():find("is loaded", 1, true))
    -- A new version of everything, with nothing new in the addon.
    start("0.16.0", "0.16.2", "0.16.2")
    check("only a new number needs nothing", #said == 1 and not settings():find("is loaded", 1, true) and CharacterSheetsDB.addonVersion == "0.16.2")
    start("0.15.0", "0.16.2", "0.16.2")
    check("a version that was passed over still counts", #said == 2 and settings():find("is loaded", 1, true))
    start("0.17.0", "0.16.2", "0.16.2")
    check("going back counts too", #said == 3)
    -- A /reload while the app was replacing the files.
    for _, files in ipairs({ { "0.15.0", "0.16.0" }, { "0.16.0", "0.15.0" } }) do
      start("0.15.0", files[1], files[2])
      NS.db.characters.other = {}
      check("mixed files leave the data alone", CharacterSheetsDB.addonVersion == "0.15.0" and CharacterSheetsDB.characters.kept and not CharacterSheetsDB.characters.other)
      check("and ask for a reload", settings():find("Type /reload to finish", 1, true) and settings():find("The same as typing /reload", 1, true))
    end
    print(passed .. " update checks passed")`);
  B(`check("the newer one says nothing", NS.NewVersion() == nil)`);
};
