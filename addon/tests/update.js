// The notice about a newer version of the addon.
module.exports = world => {
  const share = `RunTimers() local f = NS.db.friends[1]; NS.SetShared(f, NS.MyEntries()[1], true); NS.Chose(f)`;
  const { a, b, settle } = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false] });
  const A = src => a.run(src, "update a"), B = src => b.run(src, "update b");
  A(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-1-0A", "Mira", "Vale", 1) NS.version = "0.13.0" NS.closeBefore = "0.12.0"`);
  B(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-1-0B", "Pip", "Oakhollow", 1) NS.version = "0.14.0" NS.closeBefore = "0.14.0"`);
  A(`RunTimers() said = {}
    NS.Print = function(text) said[#said + 1] = text end
    function settings()
      NS.OpenWindow("settings")
      return lines(CharacterSheetsWindow.pages.settings.list)
    end
    NS.AddFriend("Pip Oakhollow") ${share}`);
  B(`NS.Print = function() end NS.AddFriend("Mira Vale") ${share}`);
  settle();
  A(`check("told once", NS.NewVersion() == "0.14.0" and #said == 1 and said[1] == "Version 0.14.0 is out, and you have 0.13.0. Get it from wow-character-sheets.pixelhumble.com, close WoW completely and put it in. Starting the game loads it, and your next /reload or logout saves your characters with it.")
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
    check("unless a reload is enough", settings():find("Then type /reload twice: the first loads the new version, the second saves", 1, true) and not settings():find("completely", 1, true))
    need("0.13.1")
    check("someone further behind has to close", NS.HowToUpdate():find("close WoW completely", 1, true))
    check("nothing else counts", NS.NewVersion() == "0.14.0" and #said == 1)
    NS.CheckVersion() RunTimers()
    check("not again at the next login", #said == 1)
    Game.combat = true
    hear("0.15.0")
    check("quiet in a fight", #said == 1)
    Game.combat = false
    Fire("PLAYER_REGEN_ENABLED")
    check("the next version is news", #said == 2 and NS.NewVersion() == "0.15.0")
    NS.shared = { sources = {}, sheets = {}, app = { addon = "0.15.0", manual = false } }
    check("with the app", settings():find("Close WoW completely, and the Character Sheets app puts it in.", 1, true) and not settings():find("Get it from", 1, true))
    NS.shared.app.manual = true
    check("with the app, by hand", settings():find("press Check now", 1, true))
    NS.version = "0.15.0" NS.CheckVersion() RunTimers()
    check("gone once it's there", NS.NewVersion() == nil and not settings():find("is out", 1, true) and not CharacterSheetsWindow.nav.settings.dot:IsShown() and #said == 2)
    NS.shared.app.addon = "0.16.0" NS.CheckVersion() RunTimers()
    check("the app knows of one", #said == 3 and NS.NewVersion() == "0.16.0")
    check("until the app says how, a full close", NS.HowToUpdate():find("completely", 1, true))
    NS.shared.app.close, NS.shared.app.manual = false, nil NS.CheckVersion()
    check("the app puts it in while playing", settings():find("puts it in while you play. Then type /reload twice", 1, true) and #said == 3)
    NS.db.update = nil
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:2:x:y", "WHISPER", "Some Stranger") RunTimers()
    check("strangers can't", NS.NewVersion() == nil)
    local before = NS.db.friends[1].characters
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:2:x:y", "WHISPER", "Pip Oakhollow") RunTimers()
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:2:x:y", "WHISPER", "Pip Oakhollow") RunTimers()
    check("too new to read", #said == 4 and said[4]:find("^A newer version is out") and NS.db.friends[1].characters == before)
    NS.version = "0.16.0" NS.shared.app.addon = "0.16.0" NS.CheckVersion()
    check("and gone after updating", NS.NewVersion() == nil)
    -- The start after an update: once in the chat, and in the settings until it's saved.
    local function start(savedBy, first, last)
      NS.version, NS.lastFile, NS.closeBefore, NS.keptAside, NS.justUpdated, NS.toldUpdated = first, last, "0.15.0", nil, nil, nil
      CharacterSheetsDB = { schema = 1, addonVersion = savedBy, characters = { kept = { guid = "kept" } } }
      Fire("ADDON_LOADED", "CharacterSheets") NS.db.update = nil
      RunTimers()
    end
    said, NS.shared = {}, nil
    start("0.15.0", "0.16.0", "0.16.0")
    check("loaded, not saved yet", #said == 1 and said[1] == "Version 0.16.0 is loaded. Type /reload once more, or log out, to save your characters with it.")
    check("the settings say so too", settings():find("Version 0.16.0 is loaded", 1, true) and settings():find("The same as typing /reload", 1, true))
    check("and the data is in use", CharacterSheetsDB.addonVersion == "0.16.0" and NS.db.characters.kept)
    start("0.16.0", "0.16.0", "0.16.0")
    check("quiet once it's saved", #said == 1 and not settings():find("is loaded", 1, true))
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
