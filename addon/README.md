# Character Sheets addon

Lets you and your friends share your characters in WoW: Forever: gear, bags, bank, mail, professions, recipes, progress, talents, reputation, Legacy talents and gold. Add each other once, choose what each friend sees, and search across everyone in the game. It records your own characters while you play, and needs no other addons.

## Install

1. In the Battle.net app, open WoW: Forever's settings and choose "Show in Explorer".
2. Open the `_forever_` folder, then `Interface`, then `AddOns`. Create any that are missing.
3. Copy the whole `CharacterSheets` folder into `AddOns`.
4. Restart the game if it was running.

To update, put the new folder over the old one. A message in the chat, and the addon's settings, say whether that version needs a `/reload` or the game closed completely. With `/reload`, do it twice: the first loads the new version, the second saves your characters with it. After a full close, starting the game loads it, and your next `/reload` or logout saves.

## Use

- Click the gold card on the minimap to open the window. Everything is in there. Right-click it for settings.
- "Check that it's working", in the settings, tests the addon, lists what is still missing for this character, and makes a report without names that you can copy and send.
- On the Gear tab, the character you are playing is the game's own model: drag to turn it. The game can't show a character who isn't there, so everyone else has a plain stand-in, or their armory picture if you use the companion app.
- The "Sharing" tab works right in the game. You and a friend each add a character name the other plays. That pairs the two of you, not the two characters: any shared character on either side is recognized from then on. Nothing is sent until both have added each other. Someone who lost their saved data adds the other again, and the other is asked to approve it. You choose what each friend sees, and "Copy to…" gives the same choices to others.
- The first time you play a character that friends or your sheets don't have yet, one list asks who may have it. Whoever you leave out isn't asked about again. You can change it on the character's own page. "Add new characters by themselves" skips the question.
- For your own second WoW account, add one of its characters and choose "My other account" on both accounts. They then share everything, count as yours in lists, gold and searches, and pass your friends on to each other. A friend never learns about a WoW account you don't share.
- Sharing needs both sides to be online at the same time, also between your own accounts. It waits during fights and slows down in dungeons. The first exchange can take a minute or so per friend. After that only changes are sent.
- The companion app is optional. It adds armory pictures, Google Sheets, and your other WoW accounts on the same computer without having to be online together. It writes them to `Shared.lua` and `Figures` in the addon's folder.
- Open your bank, a mailbox and each crafting profession's window once per character. Clear any search or filter in the profession window first.
- The game saves the data when you log out. "Save now" on the same page does it right away.
- No typing is needed. If you like it: `/sheets` opens the window, `/sheets test` runs the check, and `/sheets copper bar` searches.

The data is saved to `_forever_\WTF\Account\<account>\SavedVariables\CharacterSheets.lua`.

## Tests

`npm install`, then `npm test`. These run against a simulated client, and two simulated players for sharing, not the game. `node run.js crowd 25` measures sharing with 25 friends online at once.
