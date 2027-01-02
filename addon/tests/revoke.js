// Whatever someone takes back is not sent any more, and goes away at the friend's.
module.exports = world => {
  let passed = 0;
  const MAIN = `"Player-9-000A"`;
  const setup = people => {
    const w = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false], ...people });
    const A = src => w.a.run(src, "the one who shares"), B = src => w.b.run(src, "the friend");
    for (const run of [A, B]) run(`Fire("ADDON_LOADED", "CharacterSheets")`);
    A(`start(${MAIN}, "Mira", "Vale", 500)`); B(`start("Player-9-00B1", "Pip", "Oakhollow", 70)`); w.settle();
    A(`NS.AddFriend("Pip Oakhollow")`); B(`NS.AddFriend("Mira Vale")`); w.settle();
    // Made-up items that don't compress, so the bank takes many messages.
    A(`local slots, seed = {}, 7
      for i = 1, 400 do seed = (seed * 16807) % 2147483647; slots[i] = { id = seed % 200000 + 1, count = seed % 19 + 1 } end
      NS.Character().bank, NS.Character().scanned.bank = { { size = 400, slots = slots } }, GetServerTime()`);
    return { ...w, A, B };
  };
  const bank = on => `local f = NS.db.friends[1]; f.choice.gold, f.choice.bank = true, ${on}; NS.Chose(f)`;
  const nothing = (run, what) => { run(`local c = NS.db.friends[1].characters[${MAIN}]; check("${what}", not (c and c.bank))`); passed++; };
  // One message of each at a time.
  const step = w => { for (const key of ["a", "b"]) if (w.online[key]) w[key].run("RunTimers(1)", "timers"); w.deliver(); };

  // ---- In the middle of sending it: the rest stays here.
  for (const how of ["part", "character", "friend"]) {
    const w = setup(), { A, B, log } = w, from = log.length;
    A(bank(true));
    const parts = () => log.slice(from).filter(m => m.from === "a" && /^[uUdD]:/.test(m.text)).map(m => m.text.split(":"));
    for (let i = 0; i < 200 && !(+parts().at(-1)?.[2] >= 3); i++) step(w);
    const begun = parts().at(-1);
    if (!begun || +begun[3] - +begun[2] < 5) throw new Error(`The bank should still be on its way: ${begun?.slice(0, 4)}`);
    A({ part: bank(false), character: `local f = NS.db.friends[1]; NS.ShareCharacter(f, NS.MyEntries()[1], false)`, friend: `NS.RemoveFriend(NS.db.friends[1])` }[how]);
    const then = log.length;
    for (let i = 0; i < 60; i++) { step(w); nothing(B, `nothing of it arrives (${how})`); }
    w.settle(); nothing(B, `nor later (${how})`);
    if (log.slice(then).some(m => m.from === "a" && m.text.startsWith(`${begun[0]}:${begun[1]}:`))) throw new Error(`The rest was still sent (${how})`);
    if (how === "part") B(`local f = NS.db.friends[1]; check("the rest is complete", NS.IsConnected(f) and f.characters[${MAIN}].money == 500)`);
    if (how === "character") B(`check("the character is gone", next(NS.db.friends[1].characters) == nil)`);
    if (how === "friend") B(`local f = NS.db.friends[1]; check("knows, and has nothing", f.ended and next(f.characters) == nil)`);
    passed += 2;
  }

  // ---- While they're away: it goes the next time they meet, with the recipes' names.
  for (const how of ["part", "character"]) {
    const w = setup(), { A, B, log } = w;
    A(bank(true)); w.settle();
    B(`local f = NS.db.friends[1]; check("has it", f.characters[${MAIN}].bank); f.recipes.old = { name = "From before", reagents = {} }; Fire("PLAYER_LOGOUT")`);
    w.online.b = false; w.settle();
    A(how === "part" ? bank(false) : `NS.ShareCharacter(NS.db.friends[1], NS.MyEntries()[1], false)`); w.settle();
    w.online.b = true; B(`start("Player-9-00B1", "Pip", "Oakhollow", 70)`); w.settle();
    nothing(B, `gone after they meet (${how})`);
    if (how === "character") {
      // Heard once. From then on that character is as quiet as one they never knew.
      A(`check("paused", NS.FriendStatus(NS.db.friends[1]):find("^Paused"))`); passed++;
      const from = log.length;
      for (const [run, key, start] of [[A, "a", `start(${MAIN}, "Mira", "Vale", 500)`], [B, "b", `start("Player-9-00B1", "Pip", "Oakhollow", 70)`]]) { run(`Fire("PLAYER_LOGOUT")`); w.online[key] = false; w.settle(); w.online[key] = true; run(start); w.settle(); }
      const said = log.slice(from).filter(m => m.from === "a");
      if (said.length) throw new Error(`Still talking: ${said.map(m => m.text.slice(0, 12))}`);
    }
    B(`check("recipes nobody has go too", not NS.db.friends[1].recipes.old)`);
    passed += 2;
  }

  // ---- After stopping, a sheet or Battle.net brings nothing back by itself.
  {
    const key = "ab".repeat(16), w = setup(), { A, B, log } = w;
    w.wire.battle = { a: 11, b: 22 };
    A(bank(true)); w.settle();
    const link = (mine, theirs, who) => `NS.shared = { sources = {}, sheets = {}, links = { { person = "x", inGame = "${who}", mine = "${mine}", theirs = "${theirs}", key = "${key}", names = { "${who}" } } } }`;
    A(link("aaaaaaaaaaaa", "bbbbbbbbbbbb", "Pip Oakhollow")); B(link("bbbbbbbbbbbb", "aaaaaaaaaaaa", "Mira Vale"));
    A(`NS.RemoveFriend(NS.db.friends[1])`); w.settle();
    for (let i = 0; i < 3; i++) {
      const from = log.length;
      B(`Fire("PLAYER_LOGOUT")`); w.online.b = false; w.settle(); w.online.b = true;
      B(`start("Player-9-00B1", "Pip", "Oakhollow", 70); NS.Greet(NS.db.friends[1])`); w.settle();
      if (log.slice(from).some(m => m.from === "a" && /^[OUDHFouhfd]:/.test(m.text))) throw new Error("Something was sent after stopping");
      B(`local f = NS.db.friends[1]; check("still stopped", f.ended and not NS.IsConnected(f) and next(f.characters) == nil)`);
      A(`check("still removed", #NS.db.friends == 0)`);
      passed += 2;
    }
  }
  console.log(`${passed} checks on taking things back passed`);
};
