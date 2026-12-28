// The notice about a newer version of the addon.
module.exports = world => {
  const share = `RunTimers() local f = NS.db.friends[1]; NS.SetShared(f, NS.MyEntries()[1], true); NS.Chose(f)`;
  const { a, b, settle } = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false] });
  const A = src => a.run(src, "update a"), B = src => b.run(src, "update b");
  A(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-1-0A", "Mira", "Vale", 1) NS.version = "0.13.0"`);
  B(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-1-0B", "Pip", "Oakhollow", 1) NS.version = "0.14.0"`);
  A(`RunTimers() said = {}
    NS.Print = function(text) said[#said + 1] = text end
    function settings()
      NS.OpenWindow("settings")
      return lines(CharacterSheetsWindow.pages.settings.list)
    end
    NS.AddFriend("Pip Oakhollow") ${share}`);
  B(`NS.Print = function() end NS.AddFriend("Mira Vale") ${share}`);
  settle();
  A(`check("told once", NS.NewVersion() == "0.14.0" and #said == 1 and said[1] == "Version 0.14.0 is out, and you have 0.13.0. Get it from wow-character-sheets.pixelhumble.com, then restart the game.")
    check("in the settings, with the address", settings():find("Version 0.14.0 is out", 1, true) and CharacterSheetsWindow.nav.settings.dot:IsShown())
    local function hear(version) Fire("CHAT_MSG_ADDON", "CharacterSheets", "V:" .. version, "WHISPER", "Pip Oakhollow") RunTimers() end
    for _, version in ipairs({ "0.14.0", "0.13.5", "0.12.0", "99.0.0", "0.9999.0", "0.15", "0.15.0 at evil.example", "|cffff00000.15.0" }) do hear(version) end
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "V:0.20.0", "WHISPER", "Some Stranger")
    RunTimers()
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
    check("with the app", settings():find("the Character Sheets app puts it in", 1, true) and not settings():find("Get it from", 1, true))
    NS.shared.app.manual = true
    check("with the app, by hand", settings():find("look for updates", 1, true))
    NS.version = "0.15.0" NS.CheckVersion() RunTimers()
    check("gone once it's there", NS.NewVersion() == nil and not settings():find("is out", 1, true) and not CharacterSheetsWindow.nav.settings.dot:IsShown() and #said == 2)
    NS.shared.app.addon = "0.16.0" NS.CheckVersion() RunTimers()
    check("the app knows of one", #said == 3 and NS.NewVersion() == "0.16.0")
    NS.db.update = nil
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:2:x:y", "WHISPER", "Some Stranger") RunTimers()
    check("strangers can't", NS.NewVersion() == nil)
    local before = NS.db.friends[1].characters
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:2:x:y", "WHISPER", "Pip Oakhollow") RunTimers()
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:2:x:y", "WHISPER", "Pip Oakhollow") RunTimers()
    check("too new to read", #said == 4 and said[4]:find("^A newer version is out") and NS.db.friends[1].characters == before)
    NS.version = "0.16.0" NS.shared.app.addon = "0.16.0" NS.CheckVersion()
    check("and gone after updating", NS.NewVersion() == nil)
    print(passed .. " update checks passed")`);
  B(`check("the newer one says nothing", NS.NewVersion() == nil)`);
};
