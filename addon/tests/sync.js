// Two players share with each other, through every step a friendship can take.
module.exports = ({ a, b, settle, sent, names, online, mailbox, dropOne }) => {
  const A = src => a.run(src, "player a"), B = src => b.run(src, "player b");
  A(`Fire("ADDON_LOADED", "CharacterSheets")
    Game.containers = { [0] = { size = 16, [1] = stack(100, 20), [4] = stack(102, 5) }, [6] = { size = 48, [2] = stack(100, 7) } }
    Game.gear, Game.professions, Game.visible = { [16] = { id = 101, link = Link(101) } }, { 1, 2 }, { 500, 501 }
    start("Player-9-000A", "Mira", "Vale", 12345)`);
  B(`Fire("ADDON_LOADED", "CharacterSheets")
    Game.containers = { [0] = { size = 16, [3] = stack(103, 1) } }
    start("Player-9-000B", "Pip", "Oakhollow", 70)`);
  settle();
  A(`Fire("TRADE_SKILL_LIST_UPDATE")`);
  settle();
  if (sent.a + sent.b) throw new Error("Something was sent before anyone added a friend");

  // Only one of them has added the other.
  A(`local f = NS.AddFriend("  pip   oakhollow "); check("names are tidied", f.added == "pip oakhollow")
    check("not yourself", select(2, NS.AddFriend("MIRA vale")) == "That's you.")`);
  settle();
  A(`check("waits for the other side", NS.FriendStatus(NS.db.friends[1]):find("Waiting", 1, true) and next(NS.db.friends[1].characters) == nil)`);
  B(`check("the request shows up, and nothing else", NS.db.requests["mira vale"] == "Mira Vale" and #NS.db.friends == 0)
    SlashCmdList.CHARACTERSHEETS("friends")
    local page = CharacterSheetsWindow.pages.friends
    check("on the Friends page", page:IsShown() and lines(page.none):find("Mira Vale/Added you", 1, true))
    page.none.lines[3].buttons[1].click()
    check("nobody is added before it is confirmed", #NS.db.friends == 0 and NS.db.requests["mira vale"] and page.bar:IsShown() and page.apply.label:GetText() == "Add")
    choice("Gold").switches[1].set(true)
    page.cancel:Click()
    check("cancel forgets them", #NS.db.friends == 0 and not page.detail:IsShown())
    page.none.lines[3].buttons[1].click()
    check("and what was chosen", not choice("Gold").switches[1].on)`);
  const early = sent.b;
  settle();
  if (sent.b !== early) throw new Error("Someone new was told before they were added");
  B(`apply()
    check("answering adds them", #NS.db.friends == 1 and next(NS.db.requests) == nil)`);
  settle();
  A(`local f, char = NS.db.friends[1], theirs("Player-9-000B")
    check("linked", f.linked and NS.IsConnected(f) and NS.FriendStatus(f):find("Connected", 1, true))
    check("only what was chosen arrives", char.name == "Pip" and char.level == 22 and char.money == nil and char.bags == nil and #f.parts == 2)`);
  B(`local f, char = NS.db.friends[1], theirs("Player-9-000A")
    check("professions and recipes to start with", char.professions[2].name == "Tailoring" and char.professions[2].rank == 80 and char.bags == nil and char.money == nil)
    local id = next(char.recipes[1].known)
    check("recipes with materials", char.recipes[1].name == "Tailoring" and f.recipes[id].reagents[1].count == 3 and f.recipes[id].itemID == 103)`);

  // Player a chooses more.
  A(`SlashCmdList.CHARACTERSHEETS("friends")
    local page = CharacterSheetsWindow.pages.friends
    for _, name in ipairs({ "Gear", "Bags", "Bank", "Gold" }) do choice(name).switches[1].set(true) end
    check("the choice waits", choice("Gold").switches[1].on and not NS.db.friends[1].choice.gold and page.bar:IsShown())
    check("and says what it does", page.barText:GetText() == "pip oakhollow will also see gear, bags, bank and gold.")`);
  const unapplied = sent.a;
  settle();
  if (sent.a !== unapplied) throw new Error("Something was sent before Apply");
  B(`check("nothing arrives before Apply", theirs("Player-9-000A").money == nil and theirs("Player-9-000A").bags == nil)`);
  A(`Game.money = Game.money + 1; Fire("PLAYER_MONEY")`);
  settle();
  B(`check("also not with the next change", theirs("Player-9-000A").money == nil)`);
  A(`Game.money = Game.money - 1; Fire("PLAYER_MONEY")
    local page = CharacterSheetsWindow.pages.friends
    page.cancel:Click()
    check("cancel puts it back", not choice("Gold").switches[1].on and not page.bar:IsShown())
    choice("Gold").switches[1].set(true); choice("Gold").switches[1].set(false)
    check("back to the same is no change", not page.bar:IsShown())
    for _, name in ipairs({ "Gear", "Bags", "Bank", "Gold" }) do choice(name).switches[1].set(true) end
    apply()`);
  settle();
  B(`local f, char = NS.db.friends[1], theirs("Player-9-000A")
    check("bags, gear and gold", char.bags[1].slots[4].id == 102 and char.bags[1].size == 16 and char.gear[16].id == 101 and char.money == 12345)
    check("a bank nobody opened isn't an empty one", char.bank == nil and char.unrecorded.bank)
    local entry
    for _, e in ipairs(NS.Entries()) do if e.key:find("Mira Vale") then entry = e end end
    check("states in the window", NS.State(entry, "bank") == "unrecorded" and NS.State(entry, "mail") == "private" and NS.State(entry, "bags") == "shown" and entry.gold == 12345)
    CharacterSheetsWindow.nav.characters:Click()
    check("listed as a friend", lines(CharacterSheetsWindow.roster):find("Mira Vale/22 Mage", 1, true))
    check("search finds friends' live items", NS.Search("copper bar", {}).items[1].total >= 20)`);

  // Which version the other side has.
  B(`local f = NS.db.friends[1]
    check("nothing about versions while they are the same", not NS.FriendStatus(f):find("addon", 1, true))
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "V:0.10.0", "WHISPER", "Mira Vale")
    NS.changed = "0.9.0"
    check("a newer addon", NS.FriendStatus(f):find("newer than yours (0.10.0)", 1, true))
    NS.changed = "0.11.0"
    check("an older addon", NS.FriendStatus(f):find("older than yours (0.10.0)", 1, true))
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "V:|cffff0000", "WHISPER", "Mira Vale")
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "Z:9:unknown", "WHISPER", "Mira Vale")
    check("nonsense is passed over", NS.FriendStatus(f):find("0.10.0", 1, true) and NS.errors.sync == nil)
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:3:x:y", "WHISPER", "Mira Vale")
    Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:3:x:y", "WHISPER", "Some Stranger")
    check("a greeting from the future changes nothing", NS.IsConnected(f) and next(NS.db.requests) == nil)`);

  // Live changes: only what is different is sent.
  let before = sent.a;
  A(`Game.containers[0][1] = stack(100, 3); Fire("BAG_UPDATE_DELAYED")`);
  settle();
  B(`check("changes arrive by themselves", theirs("Player-9-000A").bags[1].slots[1].count == 3)`);
  if (sent.a - before > 8) throw new Error(`A small change took ${sent.a - before} messages`);
  before = sent.a;
  A(`Fire("BAG_UPDATE_DELAYED")`);
  settle();
  if (sent.a !== before) throw new Error("Nothing changed, but something was sent");
  A(`Game.bankOpen = true; Fire("BANKFRAME_OPENED"); Game.bankOpen = false; Fire("BANKFRAME_CLOSED")`);
  settle();
  B(`local char = theirs("Player-9-000A"); check("the bank, once it's opened", char.bank[1].slots[2].count == 7 and not char.unrecorded.bank)`);

  // A lost piece is noticed and made up for.
  dropOne();
  A(`for slot = 1, 48 do Game.containers[6][slot] = { itemID = 100 + slot % 4, stackCount = slot * 7919 % 97 + 1, hyperlink = "|Hitem:" .. (100 + slot % 4) .. ":" .. slot * 104729 % 9973 .. ":" .. slot * 7907 % 6101 .. "::::::20|h[Thing " .. slot * 613 % 1009 .. "]|h" } end
    Game.containers[0][1] = stack(100, 4)
    Game.bankOpen = true; Fire("BANKFRAME_OPENED"); Game.bankOpen = false; Fire("BANKFRAME_CLOSED"); Fire("BAG_UPDATE_DELAYED")`);
  settle();
  A(`Fire("PLAYER_MONEY"); Game.money = 500; Fire("PLAYER_MONEY")`);
  settle();
  B(`local char = theirs("Player-9-000A"); check("nothing is missing after a lost message", char.bank[1].slots[48] and char.bank[1].slots[48].count == 48 * 7919 % 97 + 1 and char.money == 500)`);

  // Fighting: wait, then send.
  A(`Game.combat = true; Game.money = 777; Fire("PLAYER_MONEY"); local real = C_Timer.After
    C_Timer.After = function(delay, fn) if delay == 3 then Game.combat = false end; real(delay, fn) end`);
  settle();
  B(`check("a fight only delays it", theirs("Player-9-000A").money == 777)`);

  // Using the choices of a sheet, and taking things back.
  B(`local f = NS.db.friends[1]
    NS.shared.sheets = { { id = "s1", name = "Guild", bags = true, gold = true, accountNames = true, only = { ["Player-9-000B"] = true } } }
    f.sheet = "s1"; NS.ChoiceChanged(f)`);
  settle();
  A(`local f = NS.db.friends[1]; local char = theirs("Player-9-000B")
    check("a sheet's choices work the same", char.money == 70 and char.bags[1].slots[3].id == 103 and char.professions == nil and f.characters["Player-1-0001"] == nil)`);
  B(`local f = NS.db.friends[1]; f.sheet = nil; NS.ChoiceChanged(f)`);
  settle();
  A(`local f = NS.db.friends[1]; local char = theirs("Player-9-000B")
    check("taking gold back removes it there", char.money == nil and char.bags == nil and char.professions ~= nil)
    check("another account stays out until it's chosen", f.characters["Player-1-0001"] == nil)`);
  B(`local f = NS.db.friends[1]; f.sheet = "gone"; NS.ChoiceChanged(f); check("a removed sheet stops sharing", NS.Choice(f) == nil and NS.FriendStatus(f):find("isn't there any more", 1, true)); f.sheet = nil; NS.ChoiceChanged(f)`);
  settle();

  // Each WoW account can share something else.
  B(`local f = NS.db.friends[1]
    local accounts = NS.MyAccounts()
    check("both accounts can be chosen", #accounts == 2 and accounts[1].key == "me" and accounts[2].key:find("^a%x+$"))
    accountName = accounts[2].name
    CharacterSheetsWindow.nav.friends:Click()
    check("another account is off until it is chosen", choice(accounts[1].name).switches[1].on and not choice(accountName).switches[1].on and not choice("What they see").segments)
    choice(accountName).switches[1].set(true)
    check("not before Apply", not (f.choice.own and f.choice.own[accounts[2].key])); apply()
    check("then it is the same as the others", f.choice.own[accounts[2].key] == true and #choice("Professions").switches == 1)
    choice("What they see").segments[2].click()
    check("or each has its own", #choice("Professions").switches == 2 and choice("Professions").switches[2].on)
    for name, on in pairs({ Professions = false, Recipes = false, Gold = true }) do choice(name).switches[2].set(on) end
    choice(accountName).switches[1].set(false)
    choice(accountName).switches[1].set(true)
    check("an account that comes back starts like the others", choice("Professions").switches[2].on and not choice("Gold").switches[2].on)
    for name, on in pairs({ Professions = false, Recipes = false, Gold = true }) do choice(name).switches[2].set(on) end
    apply()
    check("only that account changed", f.choice.professions and not f.choice.gold and f.choice.own[accounts[2].key].gold and not f.choice.own[accounts[2].key].professions)`);
  settle();
  A(`local f = NS.db.friends[1]; local bram, pip = theirs("Player-1-0001"), theirs("Player-9-000B")
    check("each account shares its own parts", bram.money and not bram.professions and not bram.recipes and pip.professions and not pip.money)
    for _, e in ipairs(NS.Entries()) do
      if e.char == bram then check("private there", NS.State(e, "professions") == "private") end
      if e.char == pip then check("and gold here", e.gold == nil) end
    end`);
  B(`choice(accountName).switches[1].set(false); apply()`);
  settle();
  A(`check("an account can stay out", theirs("Player-1-0001") == nil and theirs("Player-9-000B"))`);
  // Everything that goes out is the same as from someone with a single account.
  B(`local f = NS.db.friends[1]
    f.choice.accountNames = true
    local real, sources = C_EncodingUtil.SerializeCBOR, NS.shared.sources
    local function sent()
      local out = {}
      C_EncodingUtil.SerializeCBOR = function(v) local text = real(v); out[#out + 1] = text; return text end
      NS.ChoiceChanged(f)
      C_EncodingUtil.SerializeCBOR = real
      return table.concat(out, "\\n")
    end
    local two = sent()
    NS.shared.sources = {}
    local one = sent()
    NS.shared.sources = sources
    check("nothing hints at the other account", #two > 100 and two == one and not two:find(accountName, 1, true) and not two:find("Bram"))
    f.choice.accountNames = nil`);
  settle();
  B(`local f = NS.db.friends[1]; f.choice.own = {}; NS.ChoiceChanged(f)`);
  settle();

  // Offline and back, on another character.
  B(`Fire("PLAYER_LOGOUT")`);
  online.b = false;
  settle();
  A(`local f = NS.db.friends[1]; check("logging out is noticed", not NS.IsConnected(f) and NS.FriendStatus(f):find("Offline. Last update", 1, true) and theirs("Player-9-000B"))
    NS.Greet(f)`);
  settle();
  A(`check("the game's own 'not found' message stays hidden", ChatFilter(nil, "CHAT_MSG_SYSTEM", "No player named 'pip oakhollow' is currently playing.") and not ChatFilter(nil, "CHAT_MSG_SYSTEM", "No player named 'Someone Else' is currently playing."))`);
  online.b = true; names.b = "Oona Moss";
  B(`start("Player-9-000C", "Oona", "Moss", 5)`);
  settle();
  A(`check("a new character isn't given away", theirs("Player-9-000C") == nil and not NS.IsConnected(NS.db.friends[1]))`);
  B(`check("friends and sheets in one list", #NS.Offers() == 2 and #CharacterSheetsPicker.list.lines == 2 and CharacterSheetsPicker.yes.label:GetText() == "Share with 2")
    NS.AddToSheet(NS.shared.sheets[1], "Player-9-000C", true)
    check("a sheet is asked once, for the app to change", #NS.Offers() == 1 and NS.db.sheetAdds.s1["Player-9-000C"] == true)
    NS.ShowOffer()`);
  B(`check("a new character is offered once", CharacterSheetsPicker:IsShown() and CharacterSheetsPicker.title:GetText() == "Share Oona Moss too?" and CharacterSheetsPicker.text:GetText() == "Mira Vale doesn't have this character yet.")
    CharacterSheetsPicker.yes:Click()
    check("and answered", not CharacterSheetsPicker:IsShown() and #NS.Offers() == 0)`);
  settle();
  A(`local f = NS.db.friends[1]; check("another of their characters is recognized", NS.IsConnected(f) and #NS.db.friends == 1 and theirs("Player-9-000C").name == "Oona" and next(NS.db.requests) == nil)`);

  // Playing a character that isn't shared must not give it away.
  B(`NS.db.friends[1].choice.skip["Player-9-000D"] = true; Fire("PLAYER_LOGOUT")`);
  online.b = false;
  settle();
  online.b = true;
  names.b = "Secret Alt"; before = sent.b;
  B(`Fire("PLAYER_LOGOUT")`);
  B(`Game.guid, Game.first, Game.last = "Player-9-000D", "Secret", "Alt"; NS.Character().name = "Secret"`);
  const quiet = sent.b;
  B(`start("Player-9-000D", "Secret", "Alt", 5)`);
  settle();
  A(`NS.Greet(NS.db.friends[1])`);
  settle();
  if (sent.b !== quiet) throw new Error("A hidden character said something");
  A(`check("a hidden character stays hidden", theirs("Player-9-000D") == nil and not NS.IsConnected(NS.db.friends[1]))`);
  names.b = "Pip Oakhollow";
  B(`start("Player-9-000B", "Pip", "Oakhollow", 70)`);
  settle();
  B(`local f = NS.db.friends[1]; f.choice.skip["Player-9-000B"] = true; NS.ChoiceChanged(f)`);
  settle();
  A(`check("hiding the character being played removes it", theirs("Player-9-000B") == nil and theirs("Player-9-000C"))`);
  B(`local f = NS.db.friends[1]; f.choice.skip = {}; NS.ChoiceChanged(f)`);
  settle();
  A(`check("and it can come back", theirs("Player-9-000B").name == "Pip")`);

  // A friend whose sheet is already in the app is one and the same friend.
  B(`local f = NS.db.friends[1]
    check("own name until a sheet matches", NS.FriendName(f) == "Mira Vale")
    table.insert(NS.shared.sources, { person = "Mimi", characters = { x = { name = "Mira", surname = "Vale", level = 3, at = 5, money = 1, mail = { total = 0, messages = {} }, gear = {} } }, items = {}, recipes = {}, tooltips = {} })
    local seen = {}
    for _, e in ipairs(NS.Entries()) do if e.char.name == "Mira" then seen[#seen + 1] = e end end
    check("one friend, by the name in the app", #seen == 1 and seen[1].person == "Mimi")
    check("newest first, and the sheet fills the gaps", seen[1].gold == 777 and seen[1].char.level == 22 and seen[1].parts.gear.data[16] and NS.State(seen[1], "mail") == "shown")
    NS.shared.sources[#NS.shared.sources].characters.x.at = 1800000200
    for _, e in ipairs(NS.Entries()) do if e.char.name == "Mira" then check("a newer sheet wins", e.gold == 1 and e.parts.gear.data[16] == nil and NS.State(e, "bags") == "shown") end end
    CharacterSheetsWindow.nav.friends:Click()
    check("and the page says so", lines(CharacterSheetsWindow.pages.friends.choices):find("also shares a sheet", 1, true))
    local friend = NS.db.friends[1]
    local parts = friend.parts
    friend.parts = { "history", "challenges", "gold", "legacy", "gear" }
    NS.RefreshWindow()
    check("and names what they share", lines(CharacterSheetsWindow.pages.friends.choices):find(" shares gear, Legacy talents, Legacy challenges, gold and gold history.", 1, true))
    friend.parts = parts
    table.remove(NS.shared.sources)`);

  // Rubbish and strangers.
  const evil = [["stranger", "U:1:1:1:abc"], ["Mira Vale", "U:1:1:1:%%%"], ["Mira Vale", "U:1:2:9:x"], ["Mira Vale", "O:5:1:99999:x"], ["Mira Vale", "Z"], ["stranger", "!:1::abcd"]];
  for (const [from, text] of evil) b.fire("CHAT_MSG_ADDON", "CharacterSheets", text, "WHISPER", from, "Pip Oakhollow");
  settle();
  B(`check("rubbish changes nothing", #NS.db.friends == 1 and theirs("Player-9-000A").money == 777 and next(NS.db.requests) == nil)`);
  b.fire("CHAT_MSG_ADDON", "CharacterSheets", "?:1::abcd", "WHISPER", "Nosy Neighbor", "Pip Oakhollow");
  B(`check("a stranger can only ask", NS.db.requests["nosy neighbor"]); NS.DismissRequest("nosy neighbor")`);
  b.fire("CHAT_MSG_ADDON", "CharacterSheets", "?:1::abcd", "WHISPER", "Nosy Neighbor", "Pip Oakhollow");
  B(`check("and only once after being ignored", next(NS.db.requests) == nil)
    check("no errors", NS.errors.sync == nil)
    Fire("PLAYER_LOGOUT")
    check("tooltips of friends' items are kept", NS.db.tooltips["item:103"] ~= nil)`);

  B(`start("Player-9-000B", "Pip", "Oakhollow", 70)`);
  settle();
  B(`local page = CharacterSheetsWindow.pages.friends; page.remove:Click(); check("removing asks first", #NS.db.friends == 1); page.remove:Click(); check("then removes", #NS.db.friends == 0)`);
  settle();
  A(`local f = NS.db.friends[1]; check("removing a friend takes your characters back", next(f.characters) == nil and not f.linked); print(passed .. " checks passed for player a")`);
  B(`print(passed .. " checks passed for player b")`);
  console.log(`Messages sent: ${sent.a} and ${sent.b}`);
};
