// Someone reinstalled the game without a backup, or stopped sharing while the other was away.
// Set OLD to a previous addon folder to test old and new together.
module.exports = world => {
  let passed = 0;
  const check = (what, ok) => { if (!ok) throw new Error(what); passed++; };
  const MAIN = `"Player-9-00B1"`, ALT = `"Player-9-00B2"`;
  const setup = old => {
    const w = world({ a: ["Mira Vale", false, old?.a], b: ["Pip Oakhollow", false, old?.b], c: ["Pip Oakhollow", false] });
    w.online.c = false;
    const A = src => w.a.run(src, "the one who kept everything");
    let game = w.b;
    const B = src => game.run(src, "the one who reinstalled");
    const load = `Fire("ADDON_LOADED", "CharacterSheets")`;
    const play = (run, key, guid, first, last, money) => { w.names[key] = `${first} ${last}`; w.online[key] = true; run(`start("${guid}", "${first}", "${last}", ${money})`); w.settle(); };
    const leave = (run, key) => { run(`Fire("PLAYER_LOGOUT")`); w.online[key] = false; w.settle(); };
    const later = (run, seconds) => { run(`Now = Now + ${seconds}; for _, tick in ipairs(Tickers) do tick() end`); w.settle(); };
    const wipe = () => { game = w.reinstall("b"); B(load); B(`Now = Now + 1000`); };
    A(load); B(load);
    const a = () => play(A, "a", "Player-9-000A", "Mira", "Vale", 500);
    const main = () => play(B, "b", "Player-9-00B1", "Pip", "Oakhollow", 70);
    const alt = () => play(B, "b", "Player-9-00B2", "Tess", "Oakhollow", 90);
    a(); main();
    A(`NS.AddFriend("Pip Oakhollow")`); B(`NS.AddFriend("Mira Vale")`); w.settle();
    const open = run => { run(`local f = NS.db.friends[1]; for _, p in ipairs({ "gold", "bags", "bank" }) do f.choice[p] = true end; f.choice.auto = true; NS.Chose(f)`); w.settle(); };
    open(A); open(B);
    B(`Game.containers = { [0] = { size = 16, [1] = stack(100, 20) } }; NS.Run("bags")
      NS.Character().bank, NS.Character().scanned.bank = { { size = 4, slots = { [1] = { id = 102, count = 7 } } } }, GetServerTime(); NS.QueuePush()`);
    w.settle(); leave(B, "b"); alt(); leave(B, "b"); main();
    A(`local f = NS.db.friends[1]; check("both characters and the bank", f.characters[${MAIN}].bank[1].slots[1].count == 7 and f.characters[${ALT}].money == 90)`);
    return { ...w, A, B, a, main, alt, leave, later, wipe, open, said: from => w.log.filter(m => m.from === from).length };
  };
  const old = process.env.OLD;
  // What it takes to ask for approval, and nothing about any character.
  const asking = m => /^[?krs]:2:/.test(m.text);

  // ---- The data is gone, and they add their friend again like anyone new.
  for (const as of ["main", "alt"]) {
    const { A, B, settle, leave, wipe, open, said, log, later, ...w } = setup();
    A(`Game.money = 501; Fire("PLAYER_MONEY")`); settle();
    leave(B, "b"); wipe(); w[as]();
    const before = said("a");
    // With the same choices as before. Anything they leave out goes away over there too.
    B(`local f = NS.NewFriend("Mira Vale"); for _, p in ipairs({ "gold", "bags", "bank" }) do f.choice[p] = true end; NS.Invite(f)`); settle();
    A(`Game.money = 777; Fire("PLAYER_MONEY")`); settle();
    check(`nothing is sent before it's approved (${as}): ${log.filter(m => m.from === "a").slice(before).map(m => m.to + " " + m.text)}`, log.filter(m => m.from === "a").slice(before).every(asking));
    A(`local f = NS.db.friends[1]
      check("still one friend, and no request from a stranger", #NS.db.friends == 1 and next(NS.db.requests) == nil)
      check("marked as broken", f.broken and not NS.IsConnected(f) and NS.FriendStatus(f):find("^Broken") and NS.SharingWaits())
      check("what was there stays", f.characters[${MAIN}].bank and f.characters[${ALT}])
      check("asks", CharacterSheetsReconnect:IsShown() and CharacterSheetsReconnect.title:GetText() == "Reconnect with Pip Oakhollow?")
      NS.OpenWindow("friends")
      check("says why", lines(CharacterSheetsWindow.pages.friends.choices):find("don't approve", 1, true))`);
    B(`local f = NS.db.friends[1]; check("gets nothing", not f.linked and next(f.characters) == nil and NS.FriendStatus(f):find("^Waiting"))`);

    // Not now: quiet until the next login, also when they keep greeting.
    A(`CharacterSheetsReconnect.no:Click()`); settle();
    leave(B, "b"); w[as]();
    A(`check("doesn't ask twice", not CharacterSheetsReconnect:IsShown() and NS.db.friends[1].broken)`);
    leave(A, "a"); w.a();
    check("still nothing", log.filter(m => m.from === "a").slice(before).every(m => asking(m) || m.text === "B:1"));

    A(`NS.Reconnect(NS.db.friends[1])`); settle();
    A(`local f = NS.db.friends[1]
      check("connected", NS.IsConnected(f) and not f.broken and not NS.SharingWaits())
      check("what isn't recorded again yet stays", f.characters[${MAIN}].bank[1].slots[1].count == 7 and f.characters[${ALT}].money == 90)`);
    B(`local f = NS.db.friends[1]; check("gets everything again", f.linked and f.characters["Player-9-000A"].money == 500)
      NS.OpenWindow("friends"); check("knows what is out there", lines(CharacterSheetsWindow.pages.friends.choices):find("one character from before", 1, true))`);
    // No endless asking about it.
    const quiet = said("a") + said("b");
    for (let i = 0; i < 5; i++) { later(A, 120); later(B, 120); }
    check(`they settle down, ${said("a") + said("b") - quiet} messages`, said("a") + said("b") - quiet < 20);

    if (as === "main") {
      // A new bank replaces the old one, and the other character is theirs to decide on again.
      B(`NS.Character().bank, NS.Character().scanned.bank = { { size = 4, slots = { [1] = { id = 102, count = 9 } } } }, GetServerTime(); NS.QueuePush()`); settle(); later(B, 70);
      A(`check("the new bank", NS.db.friends[1].characters[${MAIN}].bank[1].slots[1].count == 9)`);
      leave(B, "b"); w.alt(); leave(B, "b"); w.main();
      A(`check("played again and not shared, so it's gone", NS.db.friends[1].characters[${ALT}] == nil and NS.db.friends[1].characters[${MAIN}])`);
    } else {
      B(`NS.ForgetLost(NS.db.friends[1])`); settle();
      A(`check("taken back", NS.db.friends[1].characters[${MAIN}] == nil and NS.db.friends[1].characters[${ALT}])`);
    }
  }

  // ---- One of them has an addon from before there were keys. Nothing goes either way, and
  // both are told why. Anything else would let an impostor claim to have an old one.
  for (const mixed of old ? [{ b: old }, { a: old }] : []) {
    const w = world({ a: ["Mira Vale", false, mixed.a], b: ["Pip Oakhollow", false, mixed.b] });
    const A = src => w.a.run(src, "a"), B = src => w.b.run(src, "b"), [New, Old] = mixed.b ? [A, B] : [B, A];
    for (const run of [A, B]) run(`Fire("ADDON_LOADED", "CharacterSheets")`);
    A(`start("Player-9-000A", "Mira", "Vale", 500)`); B(`start("Player-9-00B1", "Pip", "Oakhollow", 70)`); w.settle();
    A(`NS.AddFriend("Pip Oakhollow")`); B(`NS.AddFriend("Mira Vale")`); w.settle();
    for (const run of [A, B]) run(`check("not connected", not NS.IsConnected(NS.db.friends[1]) and next(NS.db.friends[1].characters) == nil)`);
    New(`check("says theirs is old", NS.FriendStatus(NS.db.friends[1]):find("too old", 1, true))`);
    Old(`check("says this one is old", NS.FriendStatus(NS.db.friends[1]):find("too new", 1, true))`);
    passed += 2;
  }

  // ---- Someone who only has the name learns nothing, and the real one still gets in.
  {
    const { A, B, settle, leave, reinstall, online, main, log } = setup();
    leave(B, "b");
    const c = reinstall("c"); online.c = true;
    const C = src => c.run(src, "someone else");
    C(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-00C1", "Pip", "Oakhollow", 1)`); settle();
    const from = log.length;
    C(`NS.AddFriend("Mira Vale")`); settle();
    check("not a word to them", log.slice(from).every(m => m.from !== "a" || asking(m)));
    C(`check("and nothing there", next(NS.db.friends[1].characters) == nil)`);
    online.c = false; main();
    A(`check("the real one proves it", NS.IsConnected(NS.db.friends[1]) and not NS.db.friends[1].broken)`);
  }

  // ---- Stopping while they're away: they hear of it later, and nobody is asked again.
  {
    const { A, B, settle, leave, main, alt, a, said } = setup();
    leave(B, "b");
    A(`NS.RemoveFriend(NS.db.friends[1])`); settle();
    main();
    A(`check("no request", next(NS.db.requests) == nil and #NS.db.friends == 0)`);
    B(`local f = NS.db.friends[1]; check("they know, and have nothing left", not f.linked and next(f.characters) == nil)`);
    B(`check("says so", NS.FriendStatus(NS.db.friends[1]):find("stopped sharing", 1, true))`);
    leave(A, "a"); a(); leave(A, "a"); a();
    const before = said("a") + said("b");
    leave(B, "b"); main(); leave(A, "a"); a();
    check(`quiet afterwards, ${said("a") + said("b") - before} messages`, said("a") + said("b") - before === 0);
    A(`check("still no request", next(NS.db.requests) == nil)`);
    // Asking again is a new request, and a yes connects them.
    B(`NS.AskAgain(NS.db.friends[1])`); settle();
    A(`check("a request", NS.db.requests["pip oakhollow"]); NS.AddFriend("Pip Oakhollow")`); settle();
    A(`check("together again", NS.IsConnected(NS.db.friends[1]))`); B(`check("here too", NS.IsConnected(NS.db.friends[1]) and next(NS.db.friends[1].characters))`);
    // The other way round: whoever was stopped has to approve it.
    A(`NS.RemoveFriend(NS.db.friends[1])`); settle();
    B(`check("heard at once", NS.db.friends[1].ended and next(NS.db.friends[1].characters) == nil)`);
    leave(B, "b"); alt();
    A(`NS.AddFriend("Tess Oakhollow")`); settle();
    B(`local f = NS.db.friends[1]; check("has to say yes", f.broken and not f.linked and next(f.characters) == nil); NS.Reconnect(f)`); settle();
    A(`check("and then it works", NS.IsConnected(NS.db.friends[1]))`);
  }

  // ---- They stopped, and then logged in on a character nobody told them about.
  {
    const { A, B, settle, leave, main, names, log } = setup();
    leave(B, "b"); A(`NS.RemoveFriend(NS.db.friends[1])`); leave(A, "a");
    names.a = "Secret Vale"; A(`start("Player-9-00A9", "Secret", "Vale", 1)`); settle();
    main();
    check("the other character keeps quiet", !log.some(m => m.name === "Secret Vale"));
  }

  // ---- Two own accounts with the same friend, and one of them starts over.
  {
    const w = world({ a: ["Mira Vale", false], one: ["Pip Oakhollow", false], two: ["Bram Moss", false] });
    const { settle, online } = w;
    const load = `Fire("ADDON_LOADED", "CharacterSheets")`;
    const find = `local function own() for _, f in ipairs(NS.db.friends) do if f.kind == "own" then return f end end end
      local function pal() for _, f in ipairs(NS.db.friends) do if f.kind ~= "own" then return f end end end\n`;
    let one = w.one;
    const A = src => w.a.run(find + src, "friend"), O = src => one.run(find + src, "account one"), T = src => w.two.run(find + src, "account two");
    const in1 = `start("Player-9-00A1", "Pip", "Oakhollow", 100)`;
    A(load + ` start("Player-9-00F1", "Mira", "Vale", 7)`); O(load + " " + in1); T(load + ` start("Player-9-00B1", "Bram", "Moss", 1000)`); settle();
    O(`NS.AddFriend("Mira Vale")`); A(`NS.AddFriend("Pip Oakhollow")`);
    O(`NS.SetKind(NS.AddFriend("Bram Moss"), "own")`); T(`NS.SetKind(NS.AddFriend("Pip Oakhollow"), "own")`); settle();
    T(`check("both know the friend", NS.IsOwn(own()) and pal().theirSecret)`);
    O(`Fire("PLAYER_LOGOUT")`); online.one = false; settle();
    one = w.reinstall("one"); online.one = true; O(load + " " + in1); settle();
    O(`NS.SetKind(NS.AddFriend("Bram Moss"), "own")`); settle();
    T(`check("an own account has to be approved too", own().broken and not NS.IsConnected(own()))`);
    O(`check("and gets nothing until then", next(own().characters) == nil and not pal())
      NS.AddFriend("Mira Vale")`); settle();
    A(`NS.Reconnect(NS.db.friends[1])`); settle();
    T(`NS.Reconnect(own())`); settle();
    O(`check("own accounts are together", NS.IsOwn(own()) and own().characters["Player-9-00B1"].money == 1000)`);
    for (const run of [O, T]) run(`check("still one friend each", #NS.db.friends == 2 and pal().theirSecret)`);
    A(`check("the friend sees one account, connected", #NS.db.friends == 1 and NS.IsConnected(NS.db.friends[1]) and not NS.db.friends[1].characters["Player-9-00B1"])`);
    // Whichever secret they use, stopping on one account stops both.
    O(`NS.RemoveFriend(pal())`); settle();
    T(`check("stopped on both", not pal())`); A(`check("and heard", NS.db.friends[1].ended and next(NS.db.friends[1].characters) == nil)`);
    passed += 7;
  }

  // ---- A file that came back in pieces.
  {
    const { a, settle } = world({ a: ["Mira Vale", false] });
    a.run(`CharacterSheetsDB = { schema = 1, characters = { ["Player-9-000A"] = 5, ["Player-9-000B"] = { name = "Old", level = 3 } }, items = "x", friends = {
        "what", { added = "No Secret" }, { added = "Pip Oakhollow", mySecret = "ab12", linked = true, characters = { ["Player-9-1"] = 1 } } } }
      Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000A", "Mira", "Vale", 5)`, "damaged"); settle();
    a.run(`check("the good parts stay", #NS.db.friends == 1 and NS.db.characters["Player-9-000B"].name == "Old" and NS.db.characters["Player-9-000A"].money == 5)
      check("nothing goes out without a choice", not NS.IsShared(NS.db.friends[1], NS.MyEntries()[1]))
      NS.OpenWindow("friends"); NS.OpenWindow("characters")`, "damaged"); passed += 2;
  }
  console.log(`${passed} checks on starting over and stopping passed`);
};
