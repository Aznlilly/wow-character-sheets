// Someone who takes a friend's name, and a changed addon that says whatever it likes.
module.exports = world => {
  let passed = 0;
  const check = (what, ok) => { if (!ok) throw new Error(what); passed++; };
  const load = `Fire("ADDON_LOADED", "CharacterSheets")`;
  const setup = () => {
    const w = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false], c: ["Pip Oakhollow", false] });
    w.online.c = false;
    const A = src => w.a.run(src, "a"), B = src => w.b.run(src, "b"), C = src => w.c.run(src, "the stranger");
    [A, B, C].forEach(run => run(load));
    A(`start("Player-9-000A", "Mira", "Vale", 500)`); B(`start("Player-9-00B1", "Pip", "Oakhollow", 70)`); w.settle();
    A(`NS.AddFriend("Pip Oakhollow")`); B(`NS.AddFriend("Mira Vale")`); w.settle();
    A(`local f = NS.db.friends[1]; f.choice.gold = true; NS.Chose(f)`); w.settle();
    const gone = () => { B(`Fire("PLAYER_LOGOUT")`); w.online.b = false; w.settle(); };
    const key = (run, p, name) => { let out; p.give("Tell", text => { out = text.toString(); return 0; }); run(`Tell(${name ?? "NS.db.friends[1].keys[1]"})`); return out; };
    return { ...w, A, B, C, gone, key };
  };
  const data = m => /^[OUDHFouhfd]:|^[KVCNIE]:/.test(m.text);

  {
    const w = setup(), { A, B, C, log, settle, gone, online } = w;
    A(`check("the calculation is right", NS.CanProve())
      check("and for longer texts", NS.Hash("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq") == "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1")`);
    const key = w.key(A, w.a);
    check("one key, the same on both sides, no approval needed for someone new", /^[0-9a-f]{32}$/.test(key) && key === w.key(B, w.b));
    A(`check("connected", NS.IsConnected(NS.db.friends[1]))`); B(`check("connected", NS.db.friends[1].characters["Player-9-000A"].money == 500)`);
    check("never on its way", !log.some(m => m.text.includes(key)));
    const numbers = log.filter(m => /^[!a]:2:/.test(m.text)).map(m => m.text.split(":")[3]);
    check("a new number each time", new Set(numbers).size === numbers.length);

    // ---- The name changes hands. The stranger says all that was ever said under it.
    const old = log.filter(m => m.from === "b").map(m => m.text);
    gone(); online.c = true; C(`start("Player-9-00C1", "Pip", "Oakhollow", 1)`); settle();
    let from = log.length;
    A(`NS.Greet(NS.db.friends[1])`); settle();
    for (const text of old) { w.a.fire("CHAT_MSG_ADDON", "CharacterSheets", text, "WHISPER", "Pip Oakhollow", "Mira Vale"); settle(); }
    check(`nothing for old messages: ${log.slice(from).filter(m => m.from === "a" && data(m)).map(m => m.text)}`, !log.slice(from).some(m => m.from === "a" && data(m)));
    A(`check("not connected", not NS.IsConnected(NS.db.friends[1]))`);
    // The greeting from before there were keys, also with the right secrets.
    const [mine, theirs] = [w.key(A, w.a, "NS.db.friends[1].mySecret"), w.key(A, w.a, "NS.db.friends[1].theirSecret")];
    from = log.length;
    for (const kind of "?!qa") { w.a.fire("CHAT_MSG_ADDON", "CharacterSheets", `${kind}:1:${mine}:${theirs}`, "WHISPER", "Pip Oakhollow", "Mira Vale"); settle(); }
    w.a.fire("CHAT_MSG_ADDON", "CharacterSheets", "X:1", "WHISPER", "Pip Oakhollow", "Mira Vale");
    w.a.fire("CHAT_MSG_ADDON", "CharacterSheets", "x:2", "WHISPER", "Pip Oakhollow", "Mira Vale");
    check("nothing for the old secrets", !log.slice(from).some(m => m.from === "a" && data(m)));
    A(`check("and they can't end it either", not NS.db.friends[1].ended and NS.db.friends[1].keys)`);
    // A real greeting with a made-up proof.
    A(`NS.db.friends[1].broken = nil`);
    from = log.length;
    w.a.fire("CHAT_MSG_ADDON", "CharacterSheets", `?:2:${"1".repeat(32)}:${w.key(A, w.a, "NS.KeyID(NS.db.friends[1].keys[1])")}`, "WHISPER", "Pip Oakhollow", "Mira Vale"); settle();
    const answer = log.slice(from).find(m => /^!:2:/.test(m.text));
    w.a.fire("CHAT_MSG_ADDON", "CharacterSheets", `=:2:${answer.text.split(":")[3]}:${"0".repeat(32)}`, "WHISPER", "Pip Oakhollow", "Mira Vale"); settle();
    check("nothing for a guess", !log.slice(from).some(m => m.from === "a" && data(m)));
    A(`check("says so", NS.FriendStatus(NS.db.friends[1]):find("couldn't prove", 1, true))`);

    // ---- They add her like anyone new. She is asked, and the code isn't the friend's.
    from = log.length;
    C(`NS.AddFriend("Mira Vale")`); settle();
    check("only what it takes to ask", log.slice(from).every(m => m.from !== "a" || /^[?krs]:2:/.test(m.text)));
    A(`local f = NS.db.friends[1]; check("asked", f.broken and f.broken.key ~= f.keys[1] and CharacterSheetsReconnect:IsShown() and NS.WhyBroken(f):find(NS.KeyCode(f.broken.key), 1, true))
      NS.Reconnect(f, "another"); check("only the code that was shown counts", f.broken)`);
    C(`local f = NS.db.friends[1]; check("waits, and sees the code to tell", NS.FriendStatus(f):find("^Waiting") and NS.FriendStatus(f):find(NS.KeyCode(f.fresh), 1, true) and next(f.characters) == nil)`);
    check("the same code on both sides", w.key(A, w.a, "NS.db.friends[1].broken.key") === w.key(C, w.c, "NS.db.friends[1].fresh"));
    online.c = false; online.b = true; B(`start("Player-9-00B1", "Pip", "Oakhollow", 70)`); settle();
    A(`local f = NS.db.friends[1]; check("the real one gets in without asking", NS.IsConnected(f) and not f.broken and #f.keys == 1)`);
  }

  // ---- The stranger has the old name while the friend plays another character, and passes
  // every question on to them. The names in the proof give it away.
  {
    const w = setup(), { A, B, C, log, settle, gone, online, names } = w;
    gone(); names.b = "Tess Oakhollow"; online.b = true; B(`start("Player-9-00B2", "Tess", "Oakhollow", 9)`);
settle(); B(`for _, e in ipairs(NS.MyEntries()) do NS.ShareCharacter(NS.db.friends[1], e, true) end`); settle();
    A(`check("the friend, on the other character", NS.IsConnected(NS.db.friends[1]))`);
    online.c = true; A(`Fire("PLAYER_LOGOUT")`); settle();
    // What the friend's addon says to the stranger goes on to her as the stranger's own words, and back.
    const from = log.length, pass = (to, text) => { w[to].fire("CHAT_MSG_ADDON", "CharacterSheets", text, "WHISPER", "Pip Oakhollow", names[to]); settle(); };
    w.a.fire("CHAT_MSG_ADDON", "CharacterSheets", "Z", "WHISPER", "Pip Oakhollow", "Mira Vale");
    online.b = false; A(`NS.Greet(NS.db.friends[1])`); settle(); online.b = true;
    const ask = log.slice(from).find(m => m.from === "a" && /^\?:2:/.test(m.text) && m.to === "Pip Oakhollow");
    pass("b", ask.text);
    const answer = log.slice(from).find(m => m.from === "b" && /^!:2:/.test(m.text) && m.to === "Pip Oakhollow");
    check("there is something to pass on", answer);
    const sent = log.length;
    pass("a", answer.text);
    check("worth nothing from someone else", !log.slice(sent).some(m => m.from === "a" && m.to === "Pip Oakhollow" && (data(m) || /^=/.test(m.text))));
    // Without the names in it, it would have been right.
    A(`local mine, theirs, _, proof = ("${answer.text}"):match("^!:2:(%x+):(%x+):(%x+):(%x+)$"); local key = NS.db.friends[1].keys[1]
      check("because of the name", proof == NS.Prove(key, "answer", mine, theirs, "tessoakhollow", "pipoakhollow") and proof ~= NS.Prove(key, "answer", mine, theirs, "pipoakhollow", "miravale"))`);
    passed++;
  }

  // ---- Friends from before there were keys: both approve once, in any order, also later.
  for (const order of ["a", "b"]) for (const later of [false, true]) {
    const w = setup(), { A, B, log, settle, gone, online } = w;
    const before = `local f = NS.db.friends[1]; f.keys, f.fresh = nil, nil`;
    gone(); A(before); B(before);
    let from = log.length;
    online.b = true; B(`start("Player-9-00B1", "Pip", "Oakhollow", 70)`); settle();
    for (const run of [A, B]) run(`local f = NS.db.friends[1]
      check("both are asked", f.broken and CharacterSheetsReconnect:IsShown() and CharacterSheetsReconnect.title:GetText():find("^Approve .* once"))
      check("what was there stays", next(f.characters))
      NS.OpenWindow("friends"); check("the page shows the code", lines(CharacterSheetsWindow.pages.friends.choices):find(NS.KeyCode(f.broken.key), 1, true))`);
    check("the same code", w.key(A, w.a, "NS.KeyCode(NS.db.friends[1].broken.key)") === w.key(B, w.b, "NS.KeyCode(NS.db.friends[1].broken.key)"));
    const [first, second] = order === "a" ? [A, B] : [B, A];
    first(`NS.Reconnect(NS.db.friends[1])`); settle();
    first(`local f = NS.db.friends[1]; check("one isn't enough", not NS.IsConnected(f) and NS.FriendStatus(f):find("^Waiting"))`);
    if (later) { gone(); online.b = true; B(`start("Player-9-00B1", "Pip", "Oakhollow", 70)`); settle(); }
    check("nothing was sent", !log.slice(from).some(data));
    second(`NS.Reconnect(NS.db.friends[1])`); settle();
    for (const run of [A, B]) run(`local f = NS.db.friends[1]; check("connected", NS.IsConnected(f) and not f.broken and not f.fresh and #f.keys == 1)`);
    passed += 2;
  }
  // ---- Removed while away, before there were keys: they still hear of it.
  {
    const { A, B, settle, gone, online } = setup();
    gone(); B(`NS.db.friends[1].keys = nil`);
    A(`NS.RemoveFriend(NS.db.friends[1]); for _, stop in pairs(NS.db.stopped) do stop.keys = nil end`); settle();
    online.b = true; B(`start("Player-9-00B1", "Pip", "Oakhollow", 70)`); settle();
    B(`local f = NS.db.friends[1]; check("heard", f.ended and next(f.characters) == nil)`);
    A(`check("no request", next(NS.db.requests) == nil)`);
    passed += 2;
  }

  // ---- Both greet at once, and more than once. Whatever the random numbers are, they agree.
  {
    const { a, b, settle } = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false] });
    const people = [[a, "0A", "Mira", "Vale", "Pip Oakhollow"], [b, "0B", "Pip", "Oakhollow", "Mira Vale"]];
    for (const [p, id, first, last] of people) p.run(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-1-${id}", "${first}", "${last}", 1) RunTimers() NS.Print = function() end`, "both");
    settle();
    for (let i = 0; i < 30; i++) {
      for (const [p, , , , other] of people) p.run(`NS.db.friends = {}; NS.AddFriend("${other}") RunTimers() NS.Chose(NS.db.friends[1])`, "both");
      settle();
      for (const [p] of people) p.run(`local f = NS.db.friends[1]; check("they agree, round ${i}", NS.IsConnected(f) and not f.broken and #f.keys == 1)`, "both");
    }
    passed++;
  }
  console.log(`${passed} checks on proving who it is passed`);
};
