// One player with many friends online at once: node run.js crowd [friends] [basic]. Not part of
// npm test, because it plays through many minutes of messages.
module.exports = (world, count, basic) => {
  const people = { hub: ["Hub Main", false] };
  for (let i = 0; i < count; i++) people[`f${i}`] = [`Friend${String.fromCharCode(65 + i)} Main`, false];
  const w = world(people), ids = Object.keys(people);
  const seed = (first, chars) => `
    Fire("ADDON_LOADED", "CharacterSheets")
    Game.containers = { [0] = { size = 16, [1] = stack(100, 20) } }
    local function pile(size, count, salt)
      local slots = {}
      for slot = 1, count do local id = 1000 + (slot * 7919 + salt * 131) % 3000; slots[slot] = { id = id, count = slot * salt % 20 + 1, link = "item:" .. id .. "::::::::" .. salt .. ":::::::::" } end
      return { size = size, slots = slots }
    end
    for id = 1, 400 do NS.db.recipes[id] = { name = "Recipe " .. id .. " of the ${first}", itemID = 2000 + id, icon = 130000 + id, reagents = { { id = 100, count = 3 }, { id = 1500 + id, count = 1 }, { id = 1900 + id, count = 2 } } } end
    for n = 1, ${chars} do
      local gear, known = {}, {}
      for slot = 1, 18 do gear[slot] = { id = 1000 + slot * n, count = 1, link = "item:" .. (1000 + slot * n) .. "::::::::60:::::::::" } end
      for id = n * 40 + 1, n * 40 + 150 do known[id] = true end
      NS.db.characters["Player-9-${first}" .. n] = { guid = "Player-9-${first}" .. n, name = "${first}", surname = n == 1 and "Main" or "Alt" .. string.char(64 + n), level = 60, class = "Mage", classFile = "MAGE", race = "Gnome", money = n * 1000, scanned = { gear = 1790000000, bags = 1790000000 },
        gear = gear, bags = { [0] = pile(16, 14, n), pile(16, 15, n + 9), pile(16, 12, n + 20) }, bank = { [6] = pile(98, 80, n + 30) }, professions = { [164] = { name = "Tailoring", rank = 280, maxRank = 300 }, [185] = { name = "Cooking", rank = 200, maxRank = 300 } },
        recipes = { [164] = { name = "Tailoring", known = known } } }
    end
    Game.professions, Game.skills = { }, {}
    CharacterSheetsWindow = nil`;
  const CHARS = 4;
  ids.forEach(id => w[id].run(seed(people[id][0].split(" ")[0], CHARS), id));
  const all = basic ? "" : `for _, p in ipairs({ "gear", "bags", "bank", "professions", "recipes", "gold" }) do f.choice[p] = true end`;
  w.hub.run(ids.slice(1).map(id => `do local f = NS.AddFriend("${people[id][0]}"); ${all} end`).join("\n"), "hub");
  ids.slice(1).forEach(id => w[id].run(`local f = NS.AddFriend("Hub Main"); ${all}`, id));
  // From here on there is one clock for everyone.
  let now = 0, cost = 0, worst = 0;
  const step = () => {
    now += 0.3;
    for (const id of ids) {
      const t = process.hrtime.bigint();
      w[id].run(`StepTimers(${now})`, "step");
      if (id === "hub") { const ms = Number(process.hrtime.bigint() - t) / 1e6; cost += ms; worst = Math.max(worst, ms); }
    }
    w.deliver();
  };
  ids.forEach(id => w[id].run(`function StepTimers(t)
    Now = t
    local later, due = {}, {}
    for _, x in ipairs(Game.timers) do table.insert(x.at <= t and due or later, x) end
    Game.timers = later
    for _, x in ipairs(due) do x.fn() end
  end
  Complete = function() local f = NS.db.friends[1]; local n = 0; for _, c in pairs(f.characters) do if c.name and c.recipes ${basic ? "" : "and c.gear and c.bank and c.money"} then n = n + 1 end end; if n >= ${CHARS} then CompleteAt = CompleteAt or Now end; return CompleteAt end`, id));
  ids.forEach(id => w[id].run(`Game.guid, Game.first, Game.last = "Player-9-${people[id][0].split(" ")[0]}1", "${people[id][0].split(" ")[0]}", "Main"; for _, f in ipairs(NS.db.friends) do NS.Greet(f) end`, id));
  const report = (id, src) => { let out; w[id].give("Report", t => { out = t.toString(); return 0; }); w[id].run(`Report(${src})`, id); return out; };
  const minutes = s => `${Math.floor(s / 60)}m${String(Math.round(s % 60)).padStart(2, "0")}s`;
  let done = 0;
  while (now < 7200 && done < count) {
    for (let i = 0; i < 100; i++) step();
    done = ids.slice(1).filter(id => report(id, `tostring(Complete() or "")`) !== "").length;
  }
  const at = ids.slice(1).map(id => +report(id, `tostring(CompleteAt or 0)`)).sort((a, b) => a - b);
  console.log(`${count} friends, ${CHARS} characters each, ${basic ? "only professions and recipes" : "everything"} shared: ${done} got everything. First ${minutes(at[0])}, last ${minutes(at.at(-1))}`);
  console.log(`Messages from the hub: ${w.sent.hub}, per friend ${Math.round(w.sent.hub / count)}`);
  console.log(`Simulated work for the hub: ${Math.round(cost)} ms in ${Math.round(now / 0.3)} steps, longest ${Math.round(worst)} ms`);
  if (basic) return;
  let before = w.sent.hub, start = now;
  w.hub.run(`local c = NS.db.characters["Player-9-Hub1"]; c.money = 99; c.bags[0].slots[1].count = 77; NS.QueuePush()`, "hub");
  const got = id => report(id, `tostring(NS.db.friends[1].characters["Player-9-Hub1"].money)`) === "99";
  while (now - start < 600 && !ids.slice(1).every(got)) step();
  console.log(`One change reached everyone in ${minutes(now - start)}, ${w.sent.hub - before} messages`);
  w.hub.run(`function Size(v, depth) if type(v) ~= "table" then return #tostring(v) + 2 end local n = 6 + depth * 0 for k, x in pairs(v) do n = n + #tostring(k) + 9 + Size(x, depth + 1) end return n end`, "hub");
  console.log(`Saved file: about ${Math.round(+report("hub", `tostring(Size(NS.db, 0))`) / 1024)} KB, of which friends ${Math.round(+report("hub", `tostring(Size(NS.db.friends, 0))`) / 1024)} KB, items ${Math.round(+report("hub", `tostring(Size(NS.db.items, 0))`) / 1024)} KB, tooltips ${Math.round(+report("hub", `tostring(Size(NS.db.tooltips, 0))`) / 1024)} KB`);
  console.log("Errors:", report("hub", `tostring(NS.errors.sync)`), report("f0", `tostring(NS.errors.sync)`));
};
