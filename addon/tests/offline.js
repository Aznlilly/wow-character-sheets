// A friend loses the connection without a goodbye, and the game only says so in chat.
module.exports = world => {
  let passed = 0;
  const check = (what, ok) => { if (!ok) throw new Error(what); passed++; };
  // The wording the owner saw, the game's own, and one with a realm.
  for (const says of [n => `No player named ${n} is currently playing`, n => `No player named '${n}' is currently playing.`, n => `No player named '${n.replace(" ", "  ")}-Somewhere' is currently playing.`]) {
    const { a, b, settle, online, log, shown, wire, names } = world({ a: ["Mira Vale", false], b: ["Pip Oakhollow", false] });
    wire.saysSo = says;
    const A = src => a.run(src, "player a"), B = src => b.run(src, "player b");
    A(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000A", "Mira", "Vale", 12345)`);
    B(`Fire("ADDON_LOADED", "CharacterSheets") start("Player-9-000B", "Pip", "Oakhollow", 70)`);
    settle();
    A(`NS.AddFriend("Pip Oakhollow")`); B(`NS.AddFriend("Mira Vale")`);
    settle();
    A(`local f = NS.db.friends[1]; f.choice.gold = true; NS.Chose(f)`);
    settle();
    A(`check("connected", NS.IsConnected(NS.db.friends[1]))`);

    online.b = false;
    const tries = () => log.filter(m => m.from === "a").length, before = tries();
    for (let i = 0; i < 20; i++) { A(`Now = Now + 30; Game.money = Game.money + 1; Fire("PLAYER_MONEY")`); settle(); }
    A(`check("seen as offline", not NS.IsConnected(NS.db.friends[1]))`);
    check(`one try is enough, not ${tries() - before}`, tries() - before <= 2);
    check(`nothing in chat: ${shown[0]}`, shown.length === 0);

    // Somebody they don't know about yet has to keep looking, but not all the time.
    A(`NS.db.friends[1].told = {}`);
    const looking = tries();
    for (let i = 0; i < 40; i++) { A(`Now = Now + 180; for _, tick in ipairs(Tickers) do tick() end`); settle(); }
    const looks = tries() - looking;
    check(`looks ${looks} times in two hours`, looks >= 8 && looks <= 11);
    check(`still nothing in chat: ${shown[0]}`, shown.length === 0);

    // The player's own whisper still gets its answer.
    A(`Now = Now + 5; C_ChatInfo.SendChatMessage("hi", "WHISPER", nil, "Pip Oakhollow")
      check("own whispers are answered", not ChatFilter(nil, "CHAT_MSG_SYSTEM", ${JSON.stringify(says("Pip Oakhollow"))}))
      check("others are left alone", not ChatFilter(nil, "CHAT_MSG_SYSTEM", ${JSON.stringify(says("Someone Else"))}) and not ChatFilter(nil, "CHAT_MSG_SYSTEM", "Pip Oakhollow has gone offline."))`);
    passed += 2;

    // Back again: noticed when the friends list says so, without waiting for the next look.
    online.b = true;
    A(`Fire("CHAT_MSG_SYSTEM", "|Hplayer:Pip Oakhollow|h[Pip Oakhollow]|h has come online.")`);
    settle();
    A(`check("found again", NS.IsConnected(NS.db.friends[1]))`);
    B(`local f = NS.db.friends[1]; check("with the newest", f.characters["Player-9-000A"].money == 12365)`);
    passed += 2;
  }
  console.log(`${passed} offline checks passed`);
};
