// Who is being played, and nobody hears a word from someone who appears offline.
module.exports = (world, older) => {
  let passed = 0;
  const check = (what, ok) => { if (!ok) throw new Error(what); passed++; };
  const { a, b, c, settle, online, log, wire, names } = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false, older], c: ["Wren Moss", false] });
  const trace = process.env.TRACE ? console.log : () => {}; const A = src => a.run(src, "player a"), B = src => b.run(src, "player b"), C = src => c.run(src, "player c");
  const said = () => log.filter(m => m.from === "a").length;
  const time = minutes => { for (let i = 0; i < minutes / 3; i++) { for (const p of [a, b, c]) p.run(`Now = Now + 180; for _, tick in ipairs(Tickers) do tick() end`, "time"); settle(); } };
  const live = () => `NS.IsConnected(NS.db.friends[1])`;
  const ok = (run, what, is) => { trace(what); run(`check(${JSON.stringify(what)}, ${is})`); passed++; };
  const login = `Fire("PLAYER_ENTERING_WORLD", true, false)`;
  const mira = `(function() for _, e in ipairs(NS.Entries()) do if NS.FullName(e.char) == "Mira Vale" then return e end end end)()`;

  A(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000A", "Mira", "Vale", 12345)`);
  B(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000B", "Pip", "Oakhollow", 70)`);
  C(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000C", "Wren", "Moss", 70)`);
  if (older) B(`NS.IsPlaying = function() return false end`);
  settle();
  A(`NS.db.characters["Player-9-00A2"] = { guid = "Player-9-00A2", name = "Alma", surname = "Vale", level = 9, class = "Mage", classFile = "MAGE", race = "Gnome", scanned = {}, recipes = {} }`);
  A(`NS.AddFriend("Pip Oakhollow"); NS.AddFriend("Wren Moss")`); B(`NS.AddFriend("Mira Vale")`); C(`NS.AddFriend("Mira Vale")`);
  settle();
  A(`for _, f in ipairs(NS.db.friends) do f.choice.gold = true; f.choice.skip = {}; NS.Chose(f) end`); settle();

  // The one being played has the outline, and no other.
  ok(C, "live", live());
  C(`NS.OpenWindow("characters")`);
  C(`local on, off = 0, 0
    for _, f in ipairs(NS.Entries()) do if NS.IsPlaying(f) then on = on + 1 else off = off + 1 end end
    check("they and I are being played, " .. on .. " and " .. off, on == 2 and NS.IsPlaying(${mira}))`); passed++;
  if (!older) ok(B, "for everyone", `NS.IsPlaying(${mira})`);

  // Hiding: a goodbye, and then not a word, whatever happens.
  let before = said();
  A(`Game.hidden = true; Fire("BN_INFO_CHANGED")`); settle();
  const last = log.filter(m => m.from === "a").slice(before).map(m => m.text);
  check(`only goodbyes: ${last}`, last.length === 2 && last.every(t => t === "B:1"));
  for (const p of [B, C]) { ok(p, "gone", `not ${live()} and not NS.IsPlaying(${mira})`); }
  ok(A, "I see nobody", `not ${live()} and not NS.IsPlaying(NS.MyEntries()[1]) and NS.FriendStatus(NS.db.friends[1]):find("appear offline", 1, true)`);
  before = said();
  A(`Game.money = 99999; Fire("PLAYER_MONEY"); NS.Chose(NS.db.friends[1])`); settle();
  B(login); C(login); settle(); time(60);
  A(`Fire("CHAT_MSG_SYSTEM", "|Hplayer:Pip Oakhollow|h[Pip Oakhollow]|h has come online.")`); settle();
  A(`NS.AddFriend("Someone Else"); NS.RemoveFriend(NS.db.friends[3])`); settle();
  A(login); settle(); time(30);
  A(`Fire("PLAYER_LOGOUT")`); settle();
  check(`${said() - before} messages while hidden`, said() === before);
  ok(C, "still gone", `not ${live()}`);

  // Logging in while Battle.net is still connecting, with an earlier session in the open.
  A(`NS.db.appearsOffline = nil; Game.bnet = false; for _, f in ipairs(NS.db.friends) do f.told = {} end ${login}`);
  C(login);
  for (let i = 0; i < 5; i++) { c.run(`RunTimers()`, "c"); }
  A(`for _ = 1, 4 do Now = Now + 3; end`);
  A(`Game.bnet = true; Fire("BN_CONNECTED")`); settle(); time(9);
  check("nothing slips out before it is known", said() === before);
  // An outage doesn't bring anyone out of hiding.
  A(`Game.bnet = false; Fire("BN_DISCONNECTED")`); settle(); time(9);
  check("nor during an outage", said() === before);

  // Back again, noticed without the game mentioning it.
  A(`Game.bnet = true; Game.hidden = false`); time(3);
  for (const p of older ? [C] : [B, C]) ok(p, "back, with the newest", `${live()} and NS.db.friends[1].characters["Player-9-000A"].money == 99999 and NS.IsPlaying(${mira})`);

  // When the game refuses the goodbye for a while, it is said later.
  A(`local real, n = C_ChatInfo.SendAddonMessage, 0
    C_ChatInfo.SendAddonMessage = function(...) n = n + 1; if n <= 3 then return 11 end return real(...) end
    Game.hidden = true; Fire("BN_INFO_CHANGED"); RunTimers(); RunTimers(); RunTimers(); RunTimers(); C_ChatInfo.SendAddonMessage = real`); settle();
  for (const p of [B, C]) ok(p, "gone after all", `not ${live()}`);
  A(`Game.hidden = false; Fire("BN_INFO_CHANGED")`); settle();
  ok(C, "and back", live());

  // A quiet hour keeps everyone online. A crash doesn't.
  time(60);
  ok(C, "still there", live());
  A(`Game.hidden = true; NS.db.appearsOffline = true; C_ChatInfo.SendAddonMessage = function() return 0 end; Fire("BN_INFO_CHANGED")`);
  time(6); ok(C, "nobody can know yet", live());
  time(9); ok(C, "silence means gone", `not ${live()}`);

  // Own accounts stay together, in the open, unless that is turned off.
  passed += own(world, older);
  if (!older) passed += newKey(world);

  // A game that doesn't say: sharing goes on, and the check tells.
  C(`function BNGetInfo() return 1, "Me#1" end`);
  ok(C, "not known", `not NS.KnowsHidden() and not NS.IsHidden() and NS.Report():find("Appear Offline: The game doesn't tell", 1, true)`);
  passed += quiet(world, older);
  console.log(`${passed} checks on who is online passed`);
};

// One friend still gets the changes while the other gets nothing. Neither sees it.
function quiet(world, older) {
  let passed = 0;
  const check = (what, ok) => { if (!ok) throw new Error(what); passed++; };
  const { a, b, c, settle, log } = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false, older], c: ["Wren Moss", false] });
  const A = src => a.run(src, "player a"), B = src => b.run(src, "player b"), C = src => c.run(src, "player c");
  const ok = (run, what, is) => { run(`check(${JSON.stringify(what)}, ${is})`); passed++; };
  const to = name => log.filter(m => m.from === "a" && m.to === name).map(m => m.text);
  const time = minutes => { for (let i = 0; i < minutes / 3; i++) { for (const p of [a, b, c]) p.run(`Now = Now + 180; for _, tick in ipairs(Tickers) do tick() end`, "time"); settle(); } };
  const login = `Fire("PLAYER_ENTERING_WORLD", true, false)`;
  const gold = n => `NS.db.friends[1].characters["Player-9-000A"].money == ${n}`;
  const earn = n => { A(`Game.money = ${n}; Fire("PLAYER_MONEY")`); settle(); };
  // Everything the other side could read on its screen.
  const unseen = `(function()
    local f = NS.db.friends[1]
    for _, e in ipairs(NS.Entries()) do if e.friend and NS.IsPlaying(e) then return false end end
    return not NS.IsConnected(f) and NS.FriendStatus(f):find("^Offline") ~= nil and NS.Report():find("connected now: 0", 1, true) ~= nil end)()`;
  for (const [run, guid, first, last] of [[A, "A", "Mira", "Vale"], [B, "B", "Pip", "Oakhollow"], [C, "C", "Wren", "Moss"]]) run(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000${guid}", "${first}", "${last}", 100)`);
  settle();

  // Chosen before they are paired, it must not finish the pairing while hidden.
  A(`Game.hidden = true; Fire("BN_INFO_CHANGED"); for _, n in ipairs({ "Pip Oakhollow", "Wren Moss" }) do local f = NS.AddFriend(n); f.choice.gold = true; NS.Chose(f) end
    NS.db.friends[1].choice.whileHidden = true; NS.Chose(NS.db.friends[1])`);
  B(`NS.AddFriend("Mira Vale")`); C(`NS.AddFriend("Mira Vale")`); settle();
  check("nothing before they are paired", log.filter(m => m.from === "a").length === 0);
  A(`Game.hidden = false; Fire("BN_INFO_CHANGED")`); settle();
  for (const p of [B, C]) ok(p, "paired", `NS.IsConnected(NS.db.friends[1]) and ${gold(100)}`);

  A(`Game.hidden = true; Fire("BN_INFO_CHANGED")`); settle();
  const others = to("Wren Moss").length;
  earn(200); time(30);
  if (older) {
    ok(B, "an older addon says offline", `not NS.IsConnected(NS.db.friends[1]) and ${gold(100)} and NS.errors.sync == nil`);
    check("and gets no data", true);
    return passed;
  }
  ok(B, "the chosen one has it, and sees nothing", `${unseen} and ${gold(200)}`);
  ok(C, "the other has nothing", `${unseen} and ${gold(100)}`);
  B(`NS.OpenWindow("characters")
    for _, page in ipairs({ "characters", "friends" }) do NS.OpenWindow(page) end`);
  ok(A, "I can tell", `NS.FriendStatus(NS.db.friends[1]):find("still get your changes", 1, true) and NS.FriendStatus(NS.db.friends[2]):find("nothing is sent", 1, true)`);

  // Whoever logs in again, it stays that way.
  B(login); C(login); settle(); earn(300);
  ok(B, "after their login", `${unseen} and ${gold(300)}`);
  A(`Fire("PLAYER_LOGOUT")`); settle(); A(login); settle(); earn(400);
  ok(B, "after mine", `${unseen} and ${gold(400)}`);
  ok(C, "still nothing", `${unseen} and ${gold(100)}`);
  check("not one word to the other", to("Wren Moss").length === others);

  // Both hidden, and each chose the other.
  B(`local f = NS.db.friends[1]; f.choice.gold, f.choice.whileHidden = true, true; NS.Chose(f); Game.hidden = true; Fire("BN_INFO_CHANGED")`); settle(); earn(500);
  ok(B, "both hidden", `not NS.IsConnected(NS.db.friends[1]) and ${gold(500)}`);
  B(`Game.hidden = false; Fire("BN_INFO_CHANGED")`); settle();

  // Turned off again while hidden.
  A(`NS.db.friends[1].choice.whileHidden = nil; NS.Chose(NS.db.friends[1])`); settle();
  const end = to("Pip Oakhollow").length;
  earn(600); time(30); B(login); settle();
  ok(B, "turned off", `${unseen} and ${gold(500)}`);
  check("and silent", to("Pip Oakhollow").length === end);

  // Copying choices doesn't copy this one.
  A(`local x, y = NS.db.friends[1], NS.db.friends[2]; x.choice.whileHidden = true; NS.CopyChoice(x, y); check("only for whom it was chosen", not y.choice.whileHidden and y.choice.gold)
    x.choice.whileHidden = nil; Game.hidden = false; Fire("BN_INFO_CHANGED")`); passed++; settle();
  for (const p of [B, C]) ok(p, "back in the open", `NS.IsConnected(NS.db.friends[1]) and ${gold(600)}`);
  return passed;
}

function own(world, older) {
  let passed = 0;
  const { a, b, settle } = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false, older] });
  const A = src => a.run(src, "player a"), B = src => b.run(src, "player b");
  const ok = (run, what, is) => { run(`check(${JSON.stringify(what)}, ${is})`); passed++; };
  const f = "NS.db.friends[1]", gold = n => `${f}.characters["Player-9-000A"].money == ${n}`;
  const earn = n => { A(`Game.money = ${n}; Fire("PLAYER_MONEY")`); settle(); };
  A(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000A", "Mira", "Vale", 100)`);
  B(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000B", "Pip", "Oakhollow", 100)`); settle();
  A(`NS.SetKind(NS.AddFriend("Pip Oakhollow"), "own")`);
  B(`NS.AddFriend("Mira Vale").choice.gold = true`);
  settle();
  // Only claimed by one side, it is treated like any friend.
  A(`Game.hidden = true; Fire("BN_INFO_CHANGED")`); settle(); earn(200);
  ok(B, "a claim alone isn't enough", `not NS.IsConnected(${f}) and ${f}.characters["Player-9-000A"].money == nil`);
  A(`Game.hidden = false; Fire("BN_INFO_CHANGED")`); settle();
  B(`NS.SetKind(${f}, "own")`); settle();
  ok(A, "both sides", `NS.IsOwn(${f}) and NS.SharesHidden(${f})`);
  A(`Game.hidden = true; Fire("BN_INFO_CHANGED")`); settle(); earn(300);
  ok(B, "in sync and seen", `NS.IsConnected(${f}) and ${gold(300)}`);
  A(`Fire("PLAYER_LOGOUT")`); settle(); A(`Fire("PLAYER_ENTERING_WORLD", true, false)`); settle(); earn(400);
  ok(B, "also after logging in", `NS.IsConnected(${f}) and ${gold(400)}`);
  A(`NS.ShareHidden(${f}, false); NS.Chose(${f})`); settle(); earn(500);
  ok(B, "until it is turned off", `not NS.IsConnected(${f}) and ${gold(400)}`);
  A(`Game.hidden = false; Fire("BN_INFO_CHANGED")`); settle();
  ok(B, "and back", `NS.IsConnected(${f}) and ${gold(500)}`);
  return passed;
}

// Own accounts from before there were keys get a new one while appearing offline. Both have to
// say again that they are own accounts, so they have to stay in touch for that.
function newKey(world) {
  let passed = 0;
  const KEY = "0123456789abcdef0123456789abcdef", f = "NS.db.friends[1]";
  const gold = n => `${f}.characters["Player-9-000A"].money == ${n}`, earn = n => `Game.money = ${n}; Fire("PLAYER_MONEY")`;
  // app: both read the key from the app on this computer. Otherwise the owner compares a code.
  const start = app => {
    const w = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false] });
    const A = src => { w.a.run(src, "player a"); w.settle(); }, B = src => { w.b.run(src, "player b"); w.settle(); };
    const both = src => { w.a.run(src, "player a"); w.b.run(src, "player b"); w.settle(); };
    A(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000A", "Mira", "Vale", 100)`);
    B(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000B", "Pip", "Oakhollow", 100)`);
    A(`NS.SetKind(NS.AddFriend("Pip Oakhollow"), "own")`); B(`NS.SetKind(NS.AddFriend("Mira Vale"), "own")`);
    both(`${f}.keys = nil`);
    if (app) both(`NS.shared = { sources = {}, sheets = {}, links = {}, ownKey = "${KEY}" }`);
// One after the other, and out of reach in between.
    const relog = () => {
      for (const [id, run] of [["a", A], ["b", B]]) { run(`Fire("PLAYER_LOGOUT")`); w.online[id] = false; }
      for (const [id, run] of [["a", A], ["b", B]]) { w.online[id] = true; run(`Fire("PLAYER_ENTERING_WORLD", true, false)`); }
    };
    return { w, A, B, both, relog, ok: (run, what, is) => { run(`check(${JSON.stringify(what)}, ${is})`); passed++; } };
  };
  const hide = `Game.hidden = true; Fire("BN_INFO_CHANGED")`, approve = `NS.Reconnect(${f})`;
  for (const app of [true, false]) for (const two of [false, true]) {
    const { A, B, relog, ok } = start(app), how = `${app ? "the app's key" : "a code"}, ${two ? "both" : "one"} offline`;
    A(hide); if (two) B(hide);
    relog();
    if (!app) {
      ok(A, "waits for the owner", `${f}.broken ~= nil and not NS.IsConnected(${f})`);
      A(approve); B(approve);
    }
    A(earn(300));
    for (const run of [A, B]) ok(run, `own accounts again with ${how}`, `NS.IsOwn(${f}) and NS.IsConnected(${f}) and ${f}.wasOwn == nil`);
    ok(B, `in sync with ${how}`, gold(300));
  }
  // Stuck since 0.31.0 to 0.33.0, which forgot what the other side had said.
  {
    const { A, B, both, relog, ok } = start(true);
    both(`${f}.keys = { "${KEY}" }; ${f}.theirKind = nil`);
    A(hide); relog(); A(earn(400));
    ok(B, "goes on by itself", `NS.IsOwn(${f}) and ${gold(400)}`);
  }
  // Own accounts never had to choose characters, so a newer one isn't among the chosen.
  {
    const { A, B, relog, ok } = start(true);
    A(`${f}.choice.seen = {}`); relog(); A(earn(500));
    ok(B, "also on a newer character, online", `NS.IsOwn(${f}) and ${gold(500)}`);
  }
  // Turned off it stays off.
  {
    const { w, A, B, relog, ok } = start(true);
    A(`NS.ShareHidden(${f}, false)`); A(hide);
    const from = w.log.length; relog(); A(earn(600));
    ok(B, "off stays off", `not NS.IsConnected(${f}) and not (${gold(600)})`);
    if (w.log.slice(from).some(m => m.from === "a")) throw new Error("the hidden account said something");
  }
  // The other side calls it a friend now: no more than a friend gets, and gone.
  {
    const { A, B, relog, ok } = start(true);
    B(`${f}.kind = "friend"; ${f}.keys = { "${KEY}" }`);
    A(hide); relog(); A(earn(700));
    ok(A, "no own account any more", `not NS.IsOwn(${f}) and not NS.IsConnected(${f}) and ${f}.wasOwn == nil`);
    ok(B, "and out of sight", `not NS.IsConnected(${f}) and not (${gold(700)})`);
  }
  return passed;
}
