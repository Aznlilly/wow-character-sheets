// Runs the addon against a simulated game client: npm install && npm test
const fs = require("fs"), path = require("path"), zlib = require("zlib");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require("fengari");
const dir = path.join(__dirname, "..", "CharacterSheets");
const read = (...parts) => fs.readFileSync(path.join(...parts), "utf8");

/** One player's game with the addon loaded. */
function client({ shared, from = dir }) {
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);
  const load = (src, name) => {
    if (lauxlib.luaL_loadbuffer(L, to_luastring(src), null, to_luastring("@" + name)) !== 0) throw new Error(to_jsstring(lua.lua_tostring(L, -1)));
  };
  const call = n => {
    if (lua.lua_pcall(L, n, 0, 0) !== 0) throw new Error(to_jsstring(lua.lua_tostring(L, -1)));
  };
  const run = (src, name) => { load(src, name); call(0); };
  // Gives Lua a function from text to text or number. Text stays bytes.
  const give = (name, fn) => {
    lua.lua_pushcfunction(L, L => {
      const args = Array.from({ length: lua.lua_gettop(L) }, (_, i) => Buffer.from(lua.lua_tostring(L, i + 1)));
      const out = fn(...args);
      if (typeof out === "number") lua.lua_pushinteger(L, out); else lua.lua_pushstring(L, Uint8Array.from(out));
      return 1;
    });
    lua.lua_setglobal(L, to_luastring(name));
  };
  const fire = (event, ...args) => {
    lua.lua_getglobal(L, to_luastring("Fire"));
    for (const a of [event, ...args]) typeof a === "number" ? lua.lua_pushinteger(L, a) : lua.lua_pushstring(L, Uint8Array.from(Buffer.from(a)));
    call(args.length + 1);
  };
  run(read(__dirname, "client.lua"), "client.lua");
  run("NS = {}", "ns");
  const files = read(from, "CharacterSheets.toc").split("\n").map(s => s.trim()).filter(s => s && !s.startsWith("#"));
  for (const f of files) {
    // The companion app writes this one, so its own tests made the copy used here.
    if (f === "Shared.lua" && !shared) continue;
    load(f === "Shared.lua" ? read(__dirname, "shared.lua") : read(from, f), f);
    lua.lua_pushstring(L, to_luastring("CharacterSheets"));
    lua.lua_getglobal(L, to_luastring("NS"));
    call(2);
  }
  return { run, give, fire };
}


/** Players who can whisper each other: { name: [character, app's file there, addon folder] }. */
function world(people) {
  const players = {}, names = {}, online = {}, sent = {}, mailbox = [], log = [], unknown = [], shown = [];
  let drop = 0;
  const wire = { change: message => [message], battle: {} }; // what becomes of a message on its way
  const begin = me => {
    const [name, shared, from] = people[me];
    const p = players[me] = client({ shared, from });
    Object.assign(names, { [me]: name });
    Object.assign(online, { [me]: true });
    sent[me] = 0;
    p.give("Deflate", text => zlib.deflateRawSync(text));
    p.give("Inflate", text => zlib.inflateRawSync(text));
    p.give("ToBase64", text => Buffer.from(text.toString("base64")));
    p.give("FromBase64", text => Buffer.from(text.toString(), "base64"));
    p.give("Whisper", (prefix, text, target) => {
      const to = Object.keys(names).find(k => k !== me && online[k] && names[k].toLowerCase() === target.toString().toLowerCase());
      log.push({ from: me, name: names[me], to: target.toString(), text: text.toString() });
      // The real game may only say so in chat, a moment later.
      if (!to && wire.saysSo) { unknown.push([me, wire.saysSo(target.toString())]); return 0; }
      if (!to) return 12;
      if (wire.refuse?.(text)) return 2;
      sent[me]++;
      if (drop > 0 && /^[UD]/i.test(text.toString()) && drop-- === 1) return 0;
      for (const out of wire.change(text)) mailbox.push([to, prefix, out, names[me]]);
      return 0;
    });
    // Battle.net goes to whoever has that number, whatever they play. wire.battle: { player: number }.
    p.give("BattleSend", (id, prefix, text) => {
      const to = Object.keys(wire.battle).find(k => online[k] && wire.battle[k] === +id.toString());
      log.push({ from: me, name: names[me], battle: to ?? "nobody", to: "", text: text.toString() });
      if (!to || wire.battleDown) return to ? 0 : 12;
      mailbox.push([to, prefix, text, wire.battle[me]]);
      return 0;
    });
    p.run(read(__dirname, "player.lua"), "player.lua");
    return p;
  };
  Object.keys(people).forEach(begin);
  const deliver = () => { for (const [to, prefix, text, from] of mailbox.splice(0)) if (online[to]) typeof from === "number" ? players[to].fire("BN_CHAT_MSG_ADDON", prefix, text, "WHISPER", from) : players[to].fire("CHAT_MSG_ADDON", prefix, text, "WHISPER", from, names[to]); };
  const tell = () => {
    for (const [me, line] of unknown.splice(0)) {
      players[me].fire("CHAT_MSG_SYSTEM", line);
      players[me].give("Seen", text => { shown.push(text.toString()); return 0; });
      players[me].run(`if not ChatFilter(nil, "CHAT_MSG_SYSTEM", ${JSON.stringify(line)}) then Seen(${JSON.stringify(line)}) end`, "chat");
    }
  };
  const settle = () => {
    for (let i = 0; i < 200; i++) {
      for (const [me, p] of Object.entries(players)) if (online[me]) p.run("RunTimers()", "timers");
      tell();
      if (!mailbox.length) return;
      deliver();
    }
    throw new Error("The addons never stop talking");
  };
  return { ...players, reinstall: begin, settle, deliver, sent, names, online, log, shown, wire, dropOne: () => { drop = 1; } };
}
if (process.argv[2] === "crowd") {
  require("./crowd.js")(world, +process.argv[3] || 25, process.argv[4] === "basic");
  return;
}
const suites = {
  tests: () => client({ shared: true }).run(read(__dirname, "tests.lua"), "tests.lua"),
  sync: () => require("./sync.js")(world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", true] })),
  accounts: () => require("./accounts.js")(world({ friend: ["Mira Vale", false], one: ["Pip Oakhollow", false], two: ["Bram Moss", false] })),
};
for (const name of ["proof", "vouch", "revoke", "conflicts", "progress", "legacy", "talents", "history", "experience", "quests", "offline", "reinstall", "hidden", "pace", "update"]) suites[name] = () => require(`./${name}.js`)(world);
// "node run.js only reinstall offline" runs those two. OLD, a previous addon folder, tests old and
// new together. Except in reinstall.js, it has to be one that knows keys (Proof.lua).
for (const name of process.argv[2] === "only" ? process.argv.slice(3) : Object.keys(suites)) suites[name]();
