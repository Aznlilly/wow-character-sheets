// How often changes are sent while someone plays, and that none of them gets lost or late.
module.exports = world => {
  const w = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false, process.env.OLD || undefined] });
  const { a, b } = w, A = src => a.run(src, "pace a"), B = src => b.run(src, "pace b");
  const parts = `for _, f in ipairs(NS.db.friends) do for _, p in ipairs({ "experience", "gear", "bags", "bank", "professions", "recipes", "progress", "reputation", "gold", "history" }) do f.choice[p] = true end NS.SetShared(f, NS.MyEntries()[1], true) NS.Chose(f) end`;
  const clock = `Game.level, Game.xp, Game.xpMost, Game.money = 22, 1000, 100000, 5000
    Game.containers = { [0] = { size = 16, [1] = stack(100, 1), [2] = stack(101, 5) } }
    function Step(t)
      Now = t
      for _ = 1, 50 do
        local later, due = {}, {}
        for _, x in ipairs(Game.timers) do table.insert(x.at <= t and due or later, x) end
        if #due == 0 then break end
        table.sort(due, function(x, y) return x.at < y.at end)
        Game.timers = later
        for _, x in ipairs(due) do x.fn() end
      end
    end
    Began = Now`;
  A(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000A", "Mira", "Vale", 5000) ${clock}`);
  B(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000B", "Pip", "Oakhollow", 100) ${clock}`);
  const ask = (p, src) => { let out; p.give("Report", t => { out = t.toString(); return 0; }); p.run(`Report(tostring(${src}))`, "ask"); return out; };
  let now = Math.max(+ask(a, "Now"), +ask(b, "Now"));
  const play = (time, every = () => {}) => {
    for (let t = 0; t < time; t++) {
      every(t);
      for (let i = 0; i < 4; i++) { now += 0.25; A(`Step(${now})`); B(`Step(${now})`); w.deliver(); }
    }
  };
  play(10);
  A(`NS.AddFriend("Pip Oakhollow") ${parts}`); B(`NS.AddFriend("Mira Vale") ${parts}`);
  play(120);
  const kill = `Game.xp = Game.xp + 60; Fire("PLAYER_XP_UPDATE") Fire("UPDATE_FACTION")`, coins = `Game.money = Game.money + 37; Fire("PLAYER_MONEY")`, loot = `Game.containers[0][2].stackCount = (Game.containers[0][2].stackCount or 1) + 1; Fire("BAG_UPDATE_DELAYED")`;
  let passed = 0;
  const check = (what, ok) => { if (!ok) throw new Error("FAILED: " + what); passed++; };
  const mine = src => ask(a, src), theirs = src => ask(b, `(function() local c = NS.db.friends[1].characters["Player-9-000A"] return ${src} end)()`);
  const same = () => mine("Game.money") === theirs("c.money");
  // How many seconds until b has what a has, or -1.
  const until = (most, ok = same) => { for (let t = 1; t <= most; t++) { play(1); if (ok()) return t; } return -1; };
  const earn = () => A(coins);

  let before = w.sent.a;
  play(3600, t => { if (t % 20 === 0) A(`${kill} ${coins}`); if (t % 40 === 3) A(loot); });
  const hour = w.sent.a - before;
  check(`about one message a minute, not ${hour}`, hour <= 90 && hour >= 40);
  check("nothing is left behind", until(70) > 0 && theirs("c.bags[1].slots[2].count") === mine("Game.containers[0][2].stackCount"));

  play(400);
  earn();
  let took = until(30);
  check(`the first change after a quiet while goes soon, not after ${took}`, took > 0 && took <= 10);
  earn();
  took = until(90);
  check(`the next one waits, but no more than a minute, not ${took}`, took > 30 && took <= 65);

  earn();
  play(16);
  check("gold has to wait", !same());
  A(`Game.gear = { [1] = { id = 500, link = Link(500) } } Fire("PLAYER_EQUIPMENT_CHANGED")`);
  took = until(30, () => theirs("c.gear and c.gear[1] and c.gear[1].id") === "500");
  check(`new gear doesn't, not ${took}`, took > 0 && took <= 10);
  check("and takes the gold along", same());
  play(16);
  earn();
  A(`Game.level = 23 Fire("PLAYER_LEVEL_UP")`);
  took = until(30, () => theirs("c.level") === "23");
  check(`neither does a new level, not ${took}`, took > 0 && took <= 10 && same());

  play(100);
  before = w.sent.a;
  A(`Game.combat = true`);
  play(300, t => { if (t % 20 === 0) A(`${kill} ${coins}`); });
  check("nothing during a fight", w.sent.a === before && !same());
  A(`Game.combat = false`);
  took = until(20);
  check(`all of it right after, not ${took}`, took > 0 && w.sent.a - before <= 2);

  play(10);
  earn();
  play(1);
  A(`Fire("PLAYER_CAMPING")`);
  took = until(20);
  check(`before logging out nothing waits, not ${took}`, took > 0 && took <= 10);
  play(100);
  earn();
  play(20);
  A(`Game.resting = true`);
  earn();
  took = until(60);
  check(`in an inn less waits, not ${took}`, took > 0 && took <= 35);
  A(`Game.resting = false`);
  play(20);
  earn();
  play(2);
  check("still waiting", !same());
  before = w.sent.a;
  A(`Fire("PLAYER_LOGOUT")`);
  w.deliver();
  check("logging out at once sends the rest", same() && w.sent.a - before <= 7);
  check("and says goodbye", ask(b, "NS.IsConnected(NS.db.friends[1])") === "false");

  A(`Fire("PLAYER_ENTERING_WORLD", true, false)`);
  play(400);
  check("back again", ask(b, "NS.IsConnected(NS.db.friends[1])") === "true");
  w.dropOne();
  earn();
  play(20);
  check("a message got lost", !same());
  took = until(400);
  check(`which is noticed when it's quiet, not after ${took}`, took > 0 && took <= 130);
  check("no errors", mine("NS.errors.sync") === "nil" && ask(b, "NS.errors.sync") === "nil");
  console.log(`${passed} checks on the pace of updates passed, ${hour} messages in an hour of play`);
};
