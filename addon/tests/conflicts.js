// What can go wrong between two addons: both sides change at once, messages get lost,
// repeated, damaged or come late, someone disconnects, or claims what isn't theirs.
const zlib = require("zlib");

module.exports = world => {
  const day = (w, n) => Object.values(w.players).forEach(p => p.run(`ServerTime = 1800000000 + ${n} * 60`, "clock"));
  const pair = (w, everything = true) => {
    const A = src => w.a.run(src, "player a"), B = src => w.b.run(src, "player b");
    const begin = (run, guid, first, last, money) => run(`Fire("ADDON_LOADED", "CharacterSheets")
      Game.containers = { [0] = { size = 16, [1] = stack(100, 20), [2] = stack(102, 5) }, [1] = { size = 60 }, [6] = { size = 48, [2] = stack(100, 7) } }
      for slot = 1, 40 do Game.containers[1][slot] = { itemID = 100 + slot % 4, stackCount = slot * 7919 % 97 + 1, hyperlink = "|Hitem:" .. (100 + slot % 4) .. ":" .. slot * 104729 % 9973 .. ":" .. slot * 7907 % 6101 .. "::::::20|h[Thing " .. slot * 613 % 1009 .. "]|h" } end
      Game.gear, Game.professions, Game.visible = { [16] = { id = 101, link = Link(101) } }, { 1, 2 }, { 500, 501 }
      start("${guid}", "${first}", "${last}", ${money})`);
    const add = (run, other) => run(`local f = NS.AddFriend("${other}")
      for _, p in ipairs({ "gear", "bags", "bank", "mail", "professions", "recipes", "gold" }) do f.choice[p] = ${everything} or f.choice[p] end`);
    begin(A, "Player-9-000A", "Mira", "Vale", 100);
    begin(B, "Player-9-000B", "Pip", "Oakhollow", 200);
    w.settle();
    add(A, "Pip Oakhollow"); add(B, "Mira Vale");
    w.settle();
    [A, B].forEach(run => run(`Fire("TRADE_SKILL_LIST_UPDATE"); Game.bankOpen = true; Fire("BANKFRAME_OPENED"); Game.bankOpen = false; Fire("BANKFRAME_CLOSED")`));
    w.settle();
    // The other side has exactly the same rows, in the same places.
    const same = (run, guid, money, what) => run(`local c = theirs("${guid}")
      check("${what}", c and c.money == ${money} and c.bags and c.bank and c.recipes and c.professions and c.gear[16] and #c.bags == 2 and #c.bank == 1)
      check("${what}, no errors", NS.errors.sync == nil)`);
    return { A, B, same };
  };
  const loot = (run, count, money) => run(`Game.containers[1][20] = stack(103, ${count}); Fire("BAG_UPDATE_DELAYED"); Game.money = ${money}; Fire("PLAYER_MONEY")`);
  const has = (run, guid, count, what) => run(`check("${what}", theirs("${guid}").bags[2].slots[20].id == 103 and theirs("${guid}").bags[2].slots[20].count == ${count} and theirs("${guid}").bags[2].slots[40] ~= nil)`);
  const players = { a: ["Mira Vale", false], b: ["Pip Oakhollow", false] };
  const fresh = (people = players) => { const w = world(people); w.players = { a: w.a, b: w.b }; return w; };

  { // One new stack among many, on both sides at the same moment.
    const w = fresh(), { A, B, same } = pair(w);
    same(A, "Player-9-000B", 200, "all of it arrives"); same(B, "Player-9-000A", 100, "on both sides");
    day(w, 1);
    const before = w.log.length;
    loot(A, 3, 111); loot(B, 4, 222);
    w.settle();
    same(A, "Player-9-000B", 222, "both at once"); same(B, "Player-9-000A", 111, "both ways");
    has(A, "Player-9-000B", 4, "their stack"); has(B, "Player-9-000A", 3, "and mine");
    const messages = w.log.slice(before);
    if (messages.length > 4) throw new Error(`Two small changes took ${messages.length} messages`);

    // Everything said twice.
    day(w, 2);
    w.wire.change = m => [m, m];
    loot(A, 5, 112); w.settle();
    has(B, "Player-9-000A", 5, "a repeated message changes nothing"); same(B, "Player-9-000A", 112, "repeated");

    // An old message that turns up again, after a newer one.
    day(w, 3);
    const old = [];
    w.wire.change = m => { old.push(m); return [m]; };
    loot(A, 6, 113); w.settle();
    w.wire.change = m => [m];
    day(w, 4);
    loot(A, 7, 114); w.settle();
    for (const m of old) w.b.fire("CHAT_MSG_ADDON", "CharacterSheets", m, "WHISPER", "Mira Vale", "Pip Oakhollow");
    B(`check("a late message brings nothing back", theirs("Player-9-000A").money == 114)`);
    w.settle();
    has(B, "Player-9-000A", 7, "nor later"); same(B, "Player-9-000A", 114, "late");

    // A whole message gets lost, and nothing else follows it.
    day(w, 5);
    let lose = 1;
    w.wire.change = m => /^d/.test(m) && lose-- > 0 ? [] : [m];
    loot(A, 8, 115); w.settle();
    has(B, "Player-9-000A", 8, "a lost message is noticed by itself"); same(B, "Player-9-000A", 115, "lost");

    // The end of a long message is lost, and another one follows.
    day(w, 6);
    lose = 1;
    w.wire.change = m => { const [, i, n] = /^d:\d+:(\d+):(\d+):/.exec(m.toString("latin1")) || []; return n > 1 && i === n && lose-- > 0 ? [] : [m]; };
    A(`for slot = 1, 48 do Game.containers[6][slot] = { itemID = 100 + slot % 4, stackCount = slot * 7919 % 91 + 1, hyperlink = "|Hitem:" .. (100 + slot % 4) .. ":" .. slot * 104723 % 9973 .. ":" .. slot * 7901 % 6101 .. "::::::20|h[Thing " .. slot * 617 % 1009 .. "]|h" } end
      Game.bankOpen = true; Fire("BANKFRAME_OPENED"); Game.bankOpen = false; Fire("BANKFRAME_CLOSED")`);
    w.settle();
    if (lose > 0) throw new Error("Nothing was lost");
    loot(A, 9, 116); w.settle();
    B(`check("a lost end is made up for", theirs("Player-9-000A").bank[1].slots[48].count == 48 * 7919 % 91 + 1)`);

    // Bytes that get damaged: the next try goes in plain letters.
    day(w, 7);
    w.wire.change = m => [/^[a-z]:/.test(m) ? Buffer.concat([m.subarray(0, 12), Buffer.from(m.subarray(12).map(b => b > 127 ? 63 : b))]) : m];
    loot(A, 10, 117); w.settle();
    has(B, "Player-9-000A", 10, "damaged messages are sent another way"); same(B, "Player-9-000A", 117, "damaged");
    w.wire.change = m => [m];

    // Gone in the middle of it.
    day(w, 8);
    let left = 1;
    w.wire.change = m => /^[dDuU]/.test(m) && left-- <= 0 ? [] : [m];
    A(`for slot = 1, 48 do Game.containers[6][slot].stackCount = 5 + slot end; Game.containers[6][3] = nil
      Game.bankOpen = true; Fire("BANKFRAME_OPENED"); Game.bankOpen = false; Fire("BANKFRAME_CLOSED")
      for slot = 1, 60 do Game.containers[1][slot] = { itemID = 100 + slot % 4, stackCount = slot * 31 % 83 + 1, hyperlink = "|Hitem:" .. (100 + slot % 4) .. ":" .. slot * 9311 % 9973 .. ":" .. slot * 3907 % 6101 .. "::::::20|h[Thing " .. slot * 617 % 1009 .. "]|h" } end; Fire("BAG_UPDATE_DELAYED")`);
    w.online.a = false;
    w.settle();
    B(`local c = theirs("Player-9-000A"); check("what was there stays", c.bank[1].slots[48] and c.bags[1].slots[1].count == 20)`);
    w.wire.change = m => [m]; w.online.a = true;
    A(`start("Player-9-000A", "Mira", "Vale", 118)`); w.settle();
    B(`local c = theirs("Player-9-000A"); check("and the rest comes with the next hello", c.money == 118 and c.bank[1].slots[48].count == 53 and c.bank[1].slots[3] == nil and c.bags[2].slots[60].count == 60 * 31 % 83 + 1)`);

    // Taken back, and then an old message.
    day(w, 9);
    const gold = [];
    w.wire.change = m => { gold.push(m); return [m]; };
    loot(A, 11, 119); w.settle();
    w.wire.change = m => [m];
    A(`local f = NS.db.friends[1]; f.choice.gold, f.choice.bags = nil, nil; NS.ChoiceChanged(f)`); w.settle();
    for (const m of gold) w.b.fire("CHAT_MSG_ADDON", "CharacterSheets", m, "WHISPER", "Mira Vale", "Pip Oakhollow");
    w.settle();
    B(`local c = theirs("Player-9-000A"); check("what was taken back stays gone", c.money == nil and c.bags == nil and c.bank ~= nil)`);

    // A friend whose addon claims one of my characters.
    A(`NS.db.characters["Player-9-000B"] = { guid = "Player-9-000B", name = "Pip", surname = "Oakhollow", level = 60, money = 1, scanned = { character = 1800009999, bags = 1800009999 }, bags = { [0] = { size = 4, slots = {} } } }; local f = NS.db.friends[1]; f.choice.gold = true; NS.ChoiceChanged(f)`);
    w.settle();
    B(`check("nobody else speaks for my characters", theirs("Player-9-000B") == nil and NS.db.characters["Player-9-000B"].money == 222)
      for _, e in ipairs(NS.Entries()) do if e.key == "Player-9-000B" then check("mine stays mine", e.gold == 222 and e.person == "Me") end end
      check("no errors at the end", NS.errors.sync == nil)`);
  }

  { // A game that only takes plain letters.
    const w = fresh();
    w.wire.refuse = m => m.some(b => b > 127);
    const { A, B, same } = pair(w);
    same(A, "Player-9-000B", 200, "plain letters do as well"); same(B, "Player-9-000A", 100, "plain letters both ways");
    day(w, 1);
    loot(A, 3, 111); w.settle();
    has(B, "Player-9-000A", 3, "and changes too");
  }

  { // Each part by its own time, whichever way a copy came.
    const w = fresh(), { B } = pair(w);
    B(`local now = GetServerTime()
      local c = theirs("Player-9-000A"); c.times.bank, c.times.bags, c.times.gold = now - 500, now - 50, now - 50
      NS.shared = NS.shared or {}; NS.shared.sources = { { person = NS.FriendName(NS.db.friends[1]), items = {}, recipes = {}, characters = { x = { name = "Mira", surname = "Vale", level = 9, at = now - 100, money = 5, bank = { { size = 1, slots = {} } }, bags = { { size = 1, slots = {} } } } } } }
      local function mira() for _, e in ipairs(NS.Entries()) do if e.char.name == "Mira" then return e end end end
      check("the newest bank and the newest bags", mira().parts.bank.data[1].size == 1 and mira().parts.bags.data[1].size == 16 and mira().gold == 100)
      NS.shared.sources[1].characters.x.at = now + 1e6
      check("a copy from the future proves nothing", mira().parts.bank.data[1].size == 48 and mira().gold == 100)`);
  }

  // With the addon from before this, in either direction. Set OLD to its folder.
  if (process.env.OLD) for (const older of ["a", "b"]) {
    const w = fresh({ a: [...players.a, older === "a" ? process.env.OLD : undefined], b: [...players.b, older === "b" ? process.env.OLD : undefined] });
    const { A, B, same } = pair(w);
    same(A, "Player-9-000B", 200, "an older addon gets everything"); same(B, "Player-9-000A", 100, "and so does the newer one");
    day(w, 1);
    loot(A, 3, 111); loot(B, 4, 222); w.settle();
    has(A, "Player-9-000B", 4, "changes with an older addon"); has(B, "Player-9-000A", 3, "both ways with an older addon");
    const compact = require("fs").readFileSync(process.env.OLD + "/Sync.lua", "utf8").includes(`"C:1"`);
    if (!compact && w.log.some(m => m.from !== older && /^[a-zDE]:/.test(m.text) )) throw new Error("The older addon was sent something it can't read");
    // A clock that is far ahead can't block what comes later.
    const [New, Old, theirs] = older === "a" ? [B, A, "Player-9-000A"] : [A, B, "Player-9-000B"];
    Old(`NS.db.characters["${theirs}"].scanned.bank = 9e9; Game.money = 333; Fire("PLAYER_MONEY")`); w.settle();
    New(`check("no time ahead of now", theirs("${theirs}").money == 333 and theirs("${theirs}").at <= GetServerTime() and theirs("${theirs}").times.gold <= GetServerTime())`);
    Old(`Game.money = 334; Fire("PLAYER_MONEY")`); w.settle();
    New(`check("and later changes still come in", theirs("${theirs}").money == 334)`);
  }

  { // Someone's other account that is behind clears nothing.
    const w = fresh(), { A, B } = pair(w);
    day(w, 1);
    A(`local f = NS.db.friends[1]; local mine = NS.db.characters["Player-9-000A"]
      NS.shared = { sheets = {}, sources = { { mine = true, person = "Me", key = "aX", account = "Second", items = {}, recipes = {}, tooltips = {}, characters = { ["Player-9-00Z1"] = { name = "Zed", level = 5, at = 1799990000, money = 1, unrecorded = { bank = true }, bags = { { size = 2, slots = {} } } } } } } }
      f.choice.own.aX = true; NS.MarkSeen(f.choice); NS.ChoiceChanged(f)`);
    w.settle();
    B(`local z = theirs("Player-9-00Z1"); check("their other account", z.money == 1 and z.unrecorded.bank and z.bank == nil)
      -- As if that account had been online itself since.
      z.bank, z.times.bank, z.money, z.times.gold = { { size = 7, slots = {} } }, GetServerTime(), 50, GetServerTime()
      NS.db.friends[1].sums["Player-9-00Z1"].bank, NS.db.friends[1].sums["Player-9-00Z1"].gold = 1, 2`);
    A(`start("Player-9-000A", "Mira", "Vale", 100)`); w.settle();
    B(`local z = theirs("Player-9-00Z1"); check("an account that is behind clears nothing", z.bank and z.bank[1].size == 7 and not z.unrecorded.bank and z.money == 50)
      check("no errors", NS.errors.sync == nil); print("Conflicts: " .. passed .. " checks passed at the end")`);
  }
};
