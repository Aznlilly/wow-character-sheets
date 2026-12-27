// Runs the addon against a simulated game client: npm install && npm test
const fs = require("fs"), path = require("path"), zlib = require("zlib");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require("fengari");
const dir = path.join(__dirname, "..", "CharacterSheets");
const read = (...parts) => fs.readFileSync(path.join(...parts), "utf8");

/** One player's game with the addon loaded. */
function client({ shared }) {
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
    for (const a of [event, ...args]) lua.lua_pushstring(L, Uint8Array.from(Buffer.from(a)));
    call(args.length + 1);
  };
  run(read(__dirname, "client.lua"), "client.lua");
  run("NS = {}", "ns");
  const files = read(dir, "CharacterSheets.toc").split("\n").map(s => s.trim()).filter(s => s && !s.startsWith("#"));
  for (const f of files) {
    // The companion app writes this one, so its own tests made the copy used here.
    if (f === "Shared.lua" && !shared) continue;
    load(f === "Shared.lua" ? read(__dirname, "shared.lua") : read(dir, f), f);
    lua.lua_pushstring(L, to_luastring("CharacterSheets"));
    lua.lua_getglobal(L, to_luastring("NS"));
    call(2);
  }
  return { run, give, fire };
}


/** Players who can whisper each other: { name: [character, app's file there] }. */
function world(people) {
  const players = {}, names = {}, online = {}, sent = {}, mailbox = [], log = [];
  let drop = 0;
  for (const [me, [name, shared]] of Object.entries(people)) {
    const p = players[me] = client({ shared });
    Object.assign(names, { [me]: name });
    Object.assign(online, { [me]: true });
    sent[me] = 0;
    p.give("Deflate", text => Buffer.from(zlib.deflateRawSync(text).toString("base64")));
    p.give("Inflate", text => zlib.inflateRawSync(Buffer.from(text.toString(), "base64")));
    p.give("Whisper", (prefix, text, target) => {
      const to = Object.keys(names).find(k => k !== me && online[k] && names[k].toLowerCase() === target.toString().toLowerCase());
      log.push({ from: me, name: names[me], to: target.toString(), text: text.toString() });
      if (!to) return 12;
      sent[me]++;
      if (drop > 0 && /^U/.test(text.toString()) && drop-- === 1) return 0;
      mailbox.push([to, prefix, text, names[me]]);
      return 0;
    });
    p.run(read(__dirname, "player.lua"), "player.lua");
  }
  const deliver = () => { for (const [to, prefix, text, from] of mailbox.splice(0)) if (online[to]) players[to].fire("CHAT_MSG_ADDON", prefix, text, "WHISPER", from, names[to]); };
  const settle = () => {
    for (let i = 0; i < 200; i++) {
      for (const [me, p] of Object.entries(players)) if (online[me]) p.run("RunTimers()", "timers");
      if (!mailbox.length) return;
      deliver();
    }
    throw new Error("The addons never stop talking");
  };
  return { ...players, settle, deliver, sent, names, online, log, dropOne: () => { drop = 1; } };
}
if (process.argv[2] === "crowd") {
  require("./crowd.js")(world, +process.argv[3] || 25, process.argv[4] === "basic");
  return;
}
client({ shared: true }).run(read(__dirname, "tests.lua"), "tests.lua");
require("./sync.js")(world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", true] }));
require("./accounts.js")(world({ friend: ["Mira Vale", false], one: ["Pip Oakhollow", false], two: ["Bram Moss", false] }));
