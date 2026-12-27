// A friend, and someone with two WoW accounts, all without the companion app.
module.exports = ({ friend, one, two, settle, names, online, log }) => {
  const as = (who, label) => src => who.run(`local function own() for _, f in ipairs(NS.db.friends) do if f.kind == "own" then return f end end end
    local function pal() for _, f in ipairs(NS.db.friends) do if f.kind ~= "own" then return f end end end\n` + src, label);
  const F = as(friend, "friend"), A = as(one, "account one"), B = as(two, "account two");
  const all = [F, A, B];
  const offline = (key, run) => { run(`Fire("PLAYER_LOGOUT")`); online[key] = false; settle(); };
  const login = (key, run, guid, first, last, money) => { names[key] = `${first} ${last}`; online[key] = true; run(`start("${guid}", "${first}", "${last}", ${money})`); settle(); };
  all.forEach(run => run(`Fire("ADDON_LOADED", "CharacterSheets")
    Game.containers = { [0] = { size = 16, [1] = stack(100, 20) } }
    Game.gear, Game.professions, Game.visible = { [16] = { id = 101, link = Link(101) } }, { 1, 2 }, { 500, 501 }
    Game.inbox = { { sender = "Tessaly", subject = "Rent", money = 40, days = 3, items = { { id = 102, count = 2 } } } }`));
  login("friend", F, "Player-9-00F1", "Mira", "Vale", 7);
  login("one", A, "Player-9-00A1", "Pip", "Oakhollow", 100);
  login("two", B, "Player-9-00B1", "Bram", "Moss", 1000);
  A(`Fire("MAIL_INBOX_UPDATE")`);
  settle();

  // Account one is friends with someone before the second account comes along.
  A(`NS.AddFriend("Mira Vale")`);
  F(`NS.AddFriend("Pip Oakhollow")`);
  settle();
  F(`check("paired", theirs("Player-9-00A1") and NS.db.friends[1].linked)`);

  // One side alone can't turn anyone into an own account.
  A(`NS.SetKind(NS.AddFriend("Bram Moss"), "own")`);
  B(`NS.AddFriend("Pip Oakhollow")`);
  settle();
  B(`SlashCmdList.CHARACTERSHEETS("sharing")
    local f = NS.db.friends[1]
    check("one side isn't enough", not NS.IsOwn(f) and theirs("Player-9-00A1").money == nil and #NS.MyEntries() == 1)
    check("the other side is asked", lines(CharacterSheetsWindow.pages.friends.choices):find("says this is your other WoW account", 1, true))`);
  A(`check("nothing more goes out until then", not NS.IsOwn(own()) and own().characters["Player-9-00B1"].money == nil and #NS.db.friends == 2 and NS.FriendStatus(own()):find("too.", 1, true))`);
  B(`for _, l in ipairs(CharacterSheetsWindow.pages.friends.choices.lines) do if l.buttons then l.buttons[1].click() break end end`);
  settle();
  A(`local f = own(); local bram = f.characters["Player-9-00B1"]
    check("both sides said so", NS.IsOwn(f) and bram.money == 1000 and bram.bags[1].slots[1].count == 20)
    local mine, gold = NS.MyEntries(), 0
    for _, e in ipairs(mine) do gold = gold + e.gold end
    check("counts as mine", #mine == 2 and gold == 1100)
    local groups = NS.Groups(NS.Entries())
    check("one group per account", #groups == 3 and NS.GroupName(groups[1]) == "This account" and NS.GroupName(groups[2]) == "Other account" and NS.GroupName(groups[3]) == "Mira Vale")
    check("search adds up", NS.Search("copper bar", { person = "Me", mine = true }).items[1].total == 40 and NS.Search("copper bar", { person = "Me", mine = true, account = "Other account" }).items[1].total == 20)
    NS.OpenWindow("characters")
    check("gold in all", CharacterSheetsWindow.pages.characters.gold:GetText() == "1100c")
    NS.OpenWindow("friends")
    check("still a choice for friends", #NS.MyAccounts() == 2)`);
  B(`local pip = own().characters["Player-9-00A1"]
    check("mail stays whole between own accounts", pip.mail.messages[1].sender == "Tessaly" and pip.mail.messages[1].subject == "Rent" and pip.mail.messages[1].money == 40 and pip.mail.messages[1].items[1].count == 2)`);

  // The friend came along, but learns nothing.
  B(`check("friends come along to the other account", #NS.db.friends == 2 and pal().added == "Mira Vale" and pal().linked and pal().theirSecret)
    check("this account stays out", not NS.IsShared(pal(), NS.MyEntries()[1]) and NS.FriendStatus(pal()):find("Paused", 1, true))
    local offers = NS.Offers()
    check("but it can be added", #offers == 1 and offers[1].news and CharacterSheetsPicker:IsShown() and CharacterSheetsPicker.list.lines[1].sub:find("this WoW account", 1, true) and CharacterSheetsPicker.yes.label:GetText() == "Don't share")`);
  F(`check("a friend sees one account", #NS.db.friends == 1 and theirs("Player-9-00B1") == nil and next(NS.db.requests) == nil)`);
  if (log.some(m => m.from === "two" && m.to === "Mira Vale")) throw new Error("The hidden account talked to the friend");
  if (log.some(m => m.to === "Mira Vale" && /Bram/.test(m.text))) throw new Error("The hidden account was named");

  // Names for the accounts travel between them, and to nobody else.
  A(`NS.db.settings.accountName = "Main"; NS.QueuePush()`);
  settle();
  B(`local name = NS.OtherAccountName(own()); check("the account's own name arrives", name == "Main")`);
  F(`check("not for the friend", theirs("Player-9-00A1").account == nil)`);

  // Sharing the second account later needs no new request, and either can be online.
  B(`CharacterSheetsPicker.every:Click(); CharacterSheetsPicker.yes:Click()`);
  settle();
  F(`check("added from the other account", #NS.db.friends == 1 and theirs("Player-9-00B1") and theirs("Player-9-00A1") and next(NS.db.requests) == nil)`);
  A(`check("the choice is the same on both accounts", NS.IsShared(pal(), NS.MyEntries()[2]) and not NS.db.friends[1].choice.gold)`);
  B(`pal().choice.gold = true; NS.Chose(pal())`);
  settle();
  A(`check("so is a later one", pal().choice.gold == true)`);
  offline("two", B);
  // A character made while the other account is away.
  offline("one", A);
  login("one", A, "Player-9-00A2", "Oona", "Moss", 5);
  F(`check("not before it's added", theirs("Player-9-00A2") == nil)`);
  A(`check("offered", CharacterSheetsPicker:IsShown()); CharacterSheetsPicker.yes:Click()`);
  settle();
  F(`check("a new character joins", theirs("Player-9-00A2").name == "Oona" and theirs("Player-9-00B1") and #NS.db.friends == 1)`);
  A(`Game.money = 55; Fire("PLAYER_MONEY")`);
  settle();
  offline("one", A);
  login("two", B, "Player-9-00B1", "Bram", "Moss", 1000);
  F(`check("an account that is behind takes nothing away", NS.IsConnected(NS.db.friends[1]) and theirs("Player-9-00A2").money == 55 and theirs("Player-9-00B1").money == 1000)
    check("no errors", NS.errors.sync == nil)`);

  // The friend plays another character, while nobody here is online.
  offline("two", B);
  offline("friend", F);
  login("friend", F, "Player-9-00F2", "Wren", "Vale", 3);
  F(`CharacterSheetsPicker.yes:Click()`);
  settle();
  offline("friend", F);
  login("friend", F, "Player-9-00F2", "Wren", "Vale", 3);
  login("one", A, "Player-9-00A1", "Pip", "Oakhollow", 100);
  A(`check("they don't know the new name yet", not NS.IsConnected(pal()))`);
  F(`for _, fn in ipairs(Tickers) do fn() end`);
  settle();
  A(`check("a new character finds its way", NS.IsConnected(pal()) and pal().characters["Player-9-00F2"].name == "Wren" and #NS.db.friends == 2 and next(NS.db.requests) == nil)`);
  // Someone else can't pass for one of them.
  one.fire("CHAT_MSG_ADDON", "CharacterSheets", "?:1:abcdef:1234", "WHISPER", "Fake Friend", "Pip Oakhollow");
  settle();
  A(`check("a wrong secret is only a request", NS.db.requests["fake friend"] and #NS.db.friends == 2)`);

  // No stays no.
  login("one", A, "Player-9-00A3", "Quiet", "One", 1);
  A(`CharacterSheetsPicker.list.lines[1].switches[1].set(false); CharacterSheetsPicker.yes:Click()`);
  login("one", A, "Player-9-00A3", "Quiet", "One", 1);
  A(`check("no isn't asked again", not CharacterSheetsPicker:IsShown() and #NS.Offers() == 0)`);
  login("one", A, "Player-9-00A1", "Pip", "Oakhollow", 100);
  A(`local entry
    for _, e in ipairs(NS.MyEntries()) do if e.char.first == "Quiet" or e.char.name == "Quiet" then entry = e end end
    NS.OpenWindow("characters")
    for _, l in ipairs(CharacterSheetsWindow.roster.lines) do if l.text == "Quiet One" then l.click() end end
    local button = CharacterSheetsWindow.pages.character.seenBy
    check("the character's page says who sees it", button.label:GetText() == "Not shared")
    button:Click()
    CharacterSheetsPicker.list.lines[1].switches[1].set(true)
    CharacterSheetsPicker.yes:Click()
    check("and adds it there", NS.IsShared(pal(), entry) and button.label:GetText() == "Shared with Mira Vale")`);
  settle();
  F(`check("it arrives", theirs("Player-9-00A3"))`);
  A(`pal().choice.auto = true; NS.Chose(pal())`);
  settle();
  login("one", A, "Player-9-00A4", "Auto", "Added", 1);
  F(`check("or new ones join by themselves", theirs("Player-9-00A4").name == "Auto")`);

  // Taking it back: a friend after all.
  login("two", B, "Player-9-00B1", "Bram", "Moss", 1000);
  login("one", A, "Player-9-00A1", "Pip", "Oakhollow", 100);
  B(`check("in touch again", NS.IsConnected(own()) and own().characters["Player-9-00A4"])`);
  A(`pal().choice.skip["Player-9-00A4"] = true; NS.Chose(pal()); NS.SetKind(own(), "friend")`);
  settle();
  B(`local f = own(); check("taking it back takes the data back", not NS.IsOwn(f) and f.characters["Player-9-00A1"].money == nil and f.characters["Player-9-00A1"].bags == nil and #NS.MyEntries() == 1)`);

  // Removing a friend reaches the other account too.
  A(`for _, f in ipairs(NS.db.friends) do if f.added == "Bram Moss" then NS.SetKind(f, "own") end end`);
  settle();
  A(`NS.RemoveFriend(pal())`);
  settle();
  B(`check("removed on both", #NS.db.friends == 1)`);

  // What the game can tell.
  F(`Players["Player-9-00F9"] = nil`);
  [["own = true", "own"], [`tag = "Me#1"`, "own"], [`tag = "Pal#2", friend = true`, "friend"], [`name = "Someone Else", own = true`, "nil"]].forEach(([about, kind], i) => {
    A(`NS.RemoveFriend(NS.db.friends[1]); Players = { ["Player-9-00F2"] = { name = "Wren Vale", ${about} } }; NS.AddFriend("Wren Vale")`);
    F(`for i = #NS.db.friends, 1, -1 do NS.RemoveFriend(NS.db.friends[i]) end; NS.AddFriend("Pip Oakhollow")`);
    settle();
    A(`local f = NS.db.friends[1]; check("the game says who it is, ${i}", tostring(f.recognized) == "${kind}" and tostring(f.kind) == "${kind === "own" ? "own" : "nil"}" and not NS.IsOwn(f))`);
  });
  all.forEach(run => run(`check("no errors", NS.errors.sync == nil); NS.OpenWindow("settings"); NS.OpenWindow("recorded"); print(passed .. " checks passed with two accounts")`));
};
