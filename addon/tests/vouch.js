// Who can say that a friend is who they were: Battle.net, a sheet, or only the code.
module.exports = world => {
  let passed = 0;
  const check = (what, ok) => { if (!ok) throw new Error(what); passed++; };
  const KEY = "ab".repeat(16), HERS = "aa11aa11aa11", HIS = "bb22bb22bb22";
  const link = (mine, theirs, name, more = "") => `{ person = "Buddy", names = { "${name}" }, mine = "${mine}", theirs = "${theirs}", key = "${KEY}", ${more} }`;
  // how: { battle, sheet: "chosen" | "same", full: whether Battle.net gives the whole name }
  const setup = ({ battle, sheet, first } = {}) => {
    const w = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false], c: ["Pip Oakhollow", false] });
    w.online.c = false;
    Object.assign(w.wire.battle, { a: 11, b: 22, c: 33 });
    const A = src => w.a.run(src, "a"), C = src => w.c.run(src, "the stranger");
    let game = w.b;
    const B = src => game.run(src, "b");
    const name = (whole, short) => first ? short : whole;
    const meet = {
      A: () => A(`${battle ? `Game.battle = { { "Other#1", { 99, "Somebody Else", "Player-9-0099" } }, { "Buddy#1234", { 22, "${name("Pip Oakhollow", "Pip")}", "Player-9-00B1" } } }` : ""}
        ${sheet ? `NS.shared = { sources = {}, sheets = {}, links = { ${link(HERS, HIS, "Pip Oakhollow", sheet === "chosen" ? `inGame = "Pip Oakhollow"` : "")} } }` : ""}`),
      B: () => B(`${battle ? `Game.battle = { { "Mira#77", { 11, "${name("Mira Vale", "Mira")}", "Player-9-000A" } } }` : ""}
        ${sheet ? `NS.shared = { sources = {}, sheets = {}, links = { ${link(HIS, HERS, "Mira Vale", sheet === "chosen" ? `inGame = "Mira Vale"` : "")} } }` : ""}`),
    };
    const load = `Fire("ADDON_LOADED", "CharacterSheets")`;
    [A, B, C].forEach(run => run(load));
    const in_ = () => { w.online.b = true; B(`start("Player-9-00B1", "Pip", "Oakhollow", 70)`); w.settle(); };
    const out = () => { B(`Fire("PLAYER_LOGOUT")`); w.online.b = false; w.settle(); };
    const wait = () => { for (const run of [A, B]) run(`Now = Now + 11`); w.settle(); };
    A(`start("Player-9-000A", "Mira", "Vale", 500)`); w.settle(); in_();
    const pair = () => { A(`NS.AddFriend("Pip Oakhollow")`); B(`NS.AddFriend("Mira Vale")`); w.settle(); };
    const wipe = () => { out(); game = w.reinstall("b"); B(load); B(`Now = Now + 1000`); in_(); };
    const old = () => { out(); for (const run of [A, B]) run(`local f = NS.db.friends[1]; f.keys, f.fresh, f.tags = nil, nil, nil`); };
    const stranger = (also = "") => { out(); w.online.c = true; C(`start("Player-9-00C1", "Pip", "Oakhollow", 1)`); w.settle(); C(also); w.settle(); };
    return { ...w, A, B, C, in_, out, pair, wipe, old, meet, wait, stranger };
  };
  const together = (run, what) => { run(`local f = NS.db.friends[1]; check("${what}", #NS.db.friends == 1 and NS.IsConnected(f) and not f.broken and next(f.characters))`); };
  const asked = (run, by, what) => run(`local f = NS.db.friends[1]; check("${what}: " .. tostring(f.broken and f.broken.by), f.broken and f.broken.by == ${by ? `"${by}"` : "nil"} and not NS.IsConnected(f))`);
  const data = m => /^[OUDHFouhfd]:|^[KVCNIE]:/.test(m.text);

  // ---- Everyone who can be vouched for: new, from before there were keys, and after a reinstall.
  for (const how of [{ battle: true }, { battle: true, first: true }, { sheet: "chosen" }, { battle: true, sheet: "chosen" }]) {
    const is = JSON.stringify(how).replaceAll('"', "");
    const w = setup(how), { A, B } = w;
    w.meet.A(); w.meet.B(); w.pair(); for (const run of [A, B]) together(run, `new ${is}`);
    w.old(); w.in_(); for (const run of [A, B]) together(run, `from before ${is}`);
    w.wipe(); w.meet.B(); B(`NS.AddFriend("Mira Vale")`); w.settle(); for (const run of [A, B]) together(run, `reinstalled ${is}`);
    check("and the sheet was enough by itself", how.battle && !how.sheet || !w.log.some(m => m.battle));
    w.out(); w.in_(); for (const run of [A, B]) together(run, `next time ${is}`);
    passed += 8;
  }

  // ---- One has the app, the other only the addon, or nothing at all: the code, as before.
  {
    const w = setup({ sheet: "chosen" }), { A, B } = w;
    w.meet.A(); w.pair(); w.old(); w.in_(); for (const run of [A, B]) asked(run, null, "only one of them has the app");
  }

  // ---- Battle.net doesn't pass anything on: the code after a while.
  {
    const w = setup({ battle: true }), { A, B } = w;
    w.wire.battleDown = true; w.meet.A(); w.meet.B(); w.pair(); w.wait(); for (const run of [A, B]) together(run, "new, by whisper");
    w.old(); w.in_(); w.wait(); for (const run of [A, B]) asked(run, null, "then the code");
  }

  // ---- A sheet that only happens to have that name in it: a question, but no code.
  {
    const w = setup({ sheet: "same" }), { A, B } = w;
    w.meet.A(); w.meet.B(); w.pair(); w.old(); w.in_();
    for (const run of [A, B]) run(`local f = NS.db.friends[1]; if f.broken then check("says whose sheet", NS.WhyBroken(f):find("Buddy", 1, true) and not NS.WhyBroken(f):find(NS.KeyCode(f.broken.key), 1, true)) end`);
    for (const run of [A, B]) { run(`NS.Reconnect(NS.db.friends[1])`); w.settle(); }
    for (const run of [A, B]) run(`if NS.db.friends[1].broken then NS.Reconnect(NS.db.friends[1]) end`);
    w.settle(); for (const run of [A, B]) together(run, "after a yes");
    passed += 2;
  }

  // ---- The name changed hands. Whoever has it is on her Battle.net list too, or owns a sheet
  // she added, and says so. It isn't the friend, so the code it is.
  for (const before of [false, true]) {
    const w = setup({ battle: true }), { A, B, C, log } = w;
    w.meet.A(); w.meet.B(); w.pair(); if (before) w.old();
    A(`Game.battle = { { "Sneaky#6", { 33, "Pip Oakhollow", "Player-9-00C1" } } }`);
    const from = log.length;
    w.stranger(`Game.battle = { { "Mira#77", { 11, "Mira Vale", "Player-9-000A" } } } NS.AddFriend("Mira Vale")`);
    A(`NS.Greet(NS.db.friends[1])`); w.settle();
    check("nothing for them", !log.slice(from).some(m => m.from === "a" && m.to === "Pip Oakhollow" && data(m) && m.text !== "B:1"));
    A(`local f = NS.db.friends[1]; check("she is asked", f.broken and not NS.IsConnected(f) and f.broken.by ~= "sheet" and (f.broken.by == nil or NS.WhyBroken(f):find("Sneaky", 1, true)))`);
  }
  {
    const w = setup(), { A, B, C, log } = w;
    w.pair();
    A(`NS.shared = { sources = {}, sheets = {}, links = { ${link(HERS, HIS, "Pip Oakhollow")} } }`);
    const from = log.length;
    w.stranger(`NS.shared = { sources = {}, sheets = {}, links = { ${link(HIS, HERS, "Mira Vale", `inGame = "Mira Vale"`)} } } NS.AddFriend("Mira Vale")`);
    check("a sheet with a friend's character in it isn't enough", !log.slice(from).some(m => m.from === "a" && data(m) && m.text !== "B:1"));
    A(`local f = NS.db.friends[1]; check("she is asked, and told whose it is", f.broken and f.broken.who == "Buddy" and not NS.IsConnected(f))`);
    // Whoever only reads the sheets knows their names, and not the key.
    C(`NS.shared.links[1].key = "${"cd".repeat(16)}"`);
  }

  // ---- His sheet was added for her friend by mistake, and he plays someone by that name. Once
  // the app knows, what it confirmed is gone. A key they have otherwise stays.
  for (const more of [false, true]) {
    const w = setup({ sheet: "chosen" }), { A, B } = w;
    w.meet.A(); w.meet.B(); w.pair(); together(A, "the wrong sheet confirms");
    w.out();
    A(`local f = NS.db.friends[1]; check("with its key", f.keys[1] == "${KEY}" and #f.keys == 1); ${more ? `f.keys[2] = "${"cd".repeat(16)}"` : ""}
      NS.shared.links = {}; NS.shared.wrong = { { inGame = "pip oakhollow", key = "${KEY}" }, { inGame = "Somebody Else", key = "${"cd".repeat(16)}" } }; NS.DropWrongKeys()
      check("dropped, and only that one", ${more ? `#f.keys == 1 and f.keys[1] == "${"cd".repeat(16)}"` : "f.keys == nil"})`);
    if (!more) {
      const from = w.log.length; w.in_();
      check("nothing goes to him", !w.log.slice(from).some(m => m.from === "a" && data(m) && m.text !== "B:1"));
      A(`local f = NS.db.friends[1]; check("and the sheet can't bring it back", not NS.IsConnected(f) and not (f.keys and f.keys[1] == "${KEY}"))`);
      passed++;
    }
    passed += 3;
  }

  // ---- Battle.net messages from someone who doesn't know the number that was whispered.
  {
    const w = setup({ battle: true }), { A, B, log } = w;
    w.meet.A(); w.pair(); w.old(); A(`NS.Greet(NS.db.friends[1])`); w.settle();
    const from = log.length;
    for (const text of [`k:2:${"a".repeat(64)}:${"1".repeat(32)}`, `r:2:${"a".repeat(16)}:${"1".repeat(32)}`, `s:2:${"1".repeat(32)}`, "k:2:", "X:1", "x:2"]) { w.a.fire("BN_CHAT_MSG_ADDON", "CharacterSheets", text, "WHISPER", 22); w.settle(); }
    check("no answer", !log.slice(from).some(m => m.battle && m.from === "a"));
  }

  // ---- A friend sees the same as from someone with one account: a sheet for another account
  // isn't named, and nothing goes over Battle.net from a character they aren't shown.
  {
    const w = setup({ battle: true }), { A, B, log } = w;
    w.meet.A(); w.meet.B();
    A(`NS.shared = { sources = { { mine = true, key = "a1", characters = { ["Player-9-000A"] = { name = "Mira", surname = "Vale" } } } }, sheets = {}, links = { ${link(HERS, HIS, "Pip Oakhollow", `accounts = { a2 = true }, inGame = "Pip Oakhollow"`)} } }`);
    w.pair();
    check("no word of the other account's sheet", !log.some(m => m.from === "a" && (m.text.includes(HIS) || m.text.includes(HERS))));
    together(A, "they still connect");
    w.old();
    A(`NS.SetShared(NS.db.friends[1], NS.MyEntries()[1], false) NS.Chose(NS.db.friends[1])`); w.settle();
    const from = log.length; w.in_(); w.wait();
    check("quiet on a character that isn't shared", !log.slice(from).some(m => m.from === "a"));
    passed++;
  }

  // ---- The owner's own accounts on one computer.
  {
    const w = setup(), { A, B } = w, both = [A, B];
    for (const run of both) run(`NS.shared = { sources = {}, sheets = {}, links = {}, ownKey = "${KEY}" }`);
    A(`NS.SetKind(NS.AddFriend("Pip Oakhollow"), "own")`); B(`NS.SetKind(NS.AddFriend("Mira Vale"), "own")`); w.settle();
    w.old(); w.in_(); for (const run of both) together(run, "own accounts, from before");
    w.wipe(); B(`NS.shared = { sources = {}, sheets = {}, links = {}, ownKey = "${KEY}" }; NS.SetKind(NS.AddFriend("Mira Vale"), "own")`); w.settle();
    for (const run of both) together(run, "own accounts, reinstalled");
    passed += 4;
  }
  console.log(`${passed} checks on who vouches for a friend passed`);
};
