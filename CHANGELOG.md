# What changed

The app, the addon, the sheets and the website share one version. Write what changed under "Next", starting with "New:" or "Fix:". The next build gives everything a new version when anything changed, and moves the notes down. Up to 0.28 each part had its own.

## Next

### App

### Addon

### Sheet

## 0.33.1 (2027-01-02)

### Addon

- Fix: your own accounts stay in sync again while one of them appears offline. Since 0.31.0 they could stop until both were online at once. With the app on the same PC, a pair that got stuck goes on by itself.

## 0.33.0 (2027-01-02)

### App

- New: checks that a friend's sheet is really from that friend. If you add one friend's sheet to another friend, the app says whose it looks like and uses nothing from it until you move it, remove it, or say that it's right. Sheets that are already in the wrong place are noticed too.
- Fix: adding a sheet you already have to another friend no longer moves it there without a word.

### Addon

- New: when the app finds that a sheet was added for the wrong friend, whatever that sheet confirmed in the game doesn't count any more.

### Sheet

- New: a hidden column by which friends who also share with you in the game recognize that the sheet is yours. Each friend only recognizes their own mark, so it tells nobody who or how many your friends are, or about other accounts.

## 0.32.0 (2027-01-02)

### App

- New: delete a sheet from the app. Everyone you shared it with loses access right away, and it goes to your Google Drive's trash, where you can get it back for 30 days. You can also keep it in Google and only remove it here.
- New: notices when one of your sheets was deleted in Google, and offers to create it again or remove it here. If you put it back from the trash, updates go on by themselves.
- New: when a friend moves their sheet to the trash, what was read from it is removed here and in the game.

## 0.31.0 (2027-01-02)

### App

- New: if you and a friend add each other's sheets, both apps confirm in the game that it's really the two of you. Nobody has to compare a code or approve anything, also after WoW was reinstalled. It works the same for your own WoW accounts on one computer.
- New: a new sheet gets a suggested name with a silly codeword, like “My characters - Sneaky Fluffy Murloc Muffin”, so your friends' sheets don't all have the same name. You can still type your own. Sheets you already have keep their names.
- Fix: when a friend takes their sheet back or deletes it, what was read from it is removed here and in the game. Until now the last copy stayed.
- Fix: says that removing a sheet or a friend here doesn't stop people from opening a sheet you shared in Google.

### Addon

- New: nobody can pass as a friend by taking a character name that came free. Each connection has its own secret key, and both addons prove that they have it before anything is shared.
- New: friends are confirmed through the sheets you added in the app, or else through Battle.net if you are friends there. Only when neither works do you both see a six-digit code to compare outside the game, and approve each other once.
- New: sharing waits while one of you has an older addon, and says so.
- Fix: when you stop sharing something while it's still being sent, the rest isn't sent any more.
- Fix: a friend who was away when you stopped sharing a character hears it the next time you're both online, also if you only play that character.

### Sheet

- New: a hidden column with a public key, which lets a friend's app confirm in the game that this sheet is yours. It gives no access to anything, and every sheet has its own.

## 0.30.0 (2027-01-02)

### App

- New: after WoW was reinstalled, sheets that update by themselves keep what they have until your characters are recorded again. The app says which ones are missing, and you can let the sheets go on without them.
- Fix: finds the game again when it was installed in another place while the app was running.
- Fix: puts the addon back after the whole game was reinstalled. An addon you took out yourself still stays out.

### Addon

- New: when a friend reinstalled without a backup and adds you again, you're asked to approve the connection again. Nothing is sent before that. The same goes for your own other accounts.
- New: after they're approved, what they shared earlier stays with you until they record it again. They can take characters back that they haven't played since.
- Fix: a friend who started over and came back on another character showed up as a stranger.
- Fix: removing a friend while they were offline never reached them. They kept what you had shared, and their addon asked you to share again at every login.
- New: says so when someone stopped sharing with you, with a button to ask them again.
- Fix: saved data that came back damaged no longer stops the addon. What's intact stays.

## 0.29.0 (2026-12-30)

### App

- New: a Linux version, as an AppImage: one file that runs without installing anything. It finds the game in Lutris, Steam, Bottles, Faugus, Heroic, umu and plain Wine, keeps your Google sign-in in your desktop's password store, and updates itself like the Windows app.
- New: the app, the addon, the sheets and the website have one version.

### Addon

- New: has the same version as the app and the sheets. A new version that changes nothing in the addon doesn't ask for a `/reload`.

### Sheet

- New: says which version of Character Sheets made it, instead of a number of its own.

## Sheet 21 (2026-12-29)

- Fix: rested XP on the Overview says that it's from when the character was saved. A sheet can't count on from there, the app and the addon do.

## App 0.28.1 (2026-12-29)

- Fix: sheets say that rested XP is from when the character was saved.

## Sheet 20 (2026-12-28)

- New: "Quest log" and "Quest history" tabs, for sheets that include them. Each quest links to its page on Wowhead.

## Addon 0.28.0 (2026-12-28)

- New: records the quest log and the quest history, with a Quests page on each character. Click a quest to copy its Wowhead link. An abandoned quest just leaves the log.
- New: the quest log and the quest history can be shared, each on its own. Both are off until you turn them on.
- New: the search finds quests.
- Fix: a dungeon quest that was skipped counts again when the later quest is abandoned.
- Fix: the line about what a friend doesn't share no longer runs out of the window.

## App 0.28.0 (2026-12-28)

- New: a Quests page on each character, with the quest log (how far along each quest is) and the quest history (every quest they finished, by place). Each quest opens its page on Wowhead.
- New: the quest log and the quest history can be shared, each on its own. Both are off until you turn them on.
- New: the search finds quests, and shows who is on them and who finished them.

## App 0.27.1 (2026-12-28)

- Fix: with several accounts, Legacy challenges are in the groups of the game as soon as one of them has recorded those, also for accounts that weren't played since. Until then, the page says how to get them.

## Sheet 19 (2026-12-28)

- New: finished Legacy challenges are in the groups of the game, by name and with the day they were finished.

## Addon 0.27.0 (2026-12-28)

- New: Legacy challenges are in the same groups as in the game. Groups and challenges open with a click and show what each one asks for, how far you are, and the day it was finished. How far you are with unfinished ones is only for you, friends don't see it.

## App 0.27.0 (2026-12-28)

- New: Legacy challenges are in the same groups as in the game. Groups and challenges open with a click and show what each one asks for, how far you are, and the day it was finished.

## Sheet 18 (2026-12-28)

- New: the Talents page shows real trees with every talent in its place, and both sets if there are two.
- New: dungeon quests that were skipped have their own column in the Progress list, and no longer count.

## Addon 0.26.0 (2026-12-28)

- New: class talents are drawn as real trees, three next to each other with icons, points and arrows, as in the game, with the game's own painting of the class behind them. Someone with two sets has both on the page, with the one in use first. The trees of classes nobody plays here come from the game too, so friends' trees are whole.
- New: dungeon quests that only lead to a later quest show as skipped, and no longer count, once that later quest is done or taken.

## App 0.26.0 (2026-12-28)

- New: class talents are drawn as real trees, three next to each other with icons, points and arrows, as in the game. Someone with two sets has both on the page, with the one in use first. Behind each tree is its own icon, large and soft.
- New: dungeon quests that only lead to a later quest show as skipped, and no longer count, once that later quest is done or taken.

## Addon 0.25.1 (2026-12-28)

- Fix: texts over several lines are no longer cut off to "...". Everything a friend shares is always listed, on as many lines as it takes.

## Addon 0.25.0 (2026-12-28)

- New: changes reach friends together, about once a minute, instead of every few seconds. New gear, talents and levels still arrive within seconds.

## Addon 0.24.1 (2026-12-28)

- Fix: the text under "What you see" no longer flickers between the whole list and "...", and names every part the way the switches do.

## Addon 0.24.0 (2026-12-28)

- New: the character someone is playing right now has a green outline on its card.
- New: nothing is shared while you appear offline on Battle.net, and friends no longer see you as live. For each friend you can choose to keep sharing anyway, without them seeing that you're there. Your own other accounts stay in sync unless you turn that off.
- Fix: a friend whose game crashed no longer stays live for good.
- Fix: /reload stands out in the update window and is never split over two lines.

## Sheet 17 (2026-12-28)

- New: experience and rested XP when they were saved, for sheets that share them, with how much is left for the next level.

## Addon 0.23.0 (2026-12-28)

- New: how far each character is in its level and how rested, on the cards and the character's page. Rested XP keeps growing while you are logged out, so it is worked out up to now, the Legacy talent Well Rested included. Sharing it is a choice of its own, off until you turn it on. The rested part glows violet on the bar, apart from every class color. It runs on in a thin line below when it lasts into the next level.
- Fix: dates on the Gold page ran into the text next to them.
- Fix: a character's page calls its gold now just "Gold". The small graph next to it opens gold over time.

## App 0.25.0 (2026-12-28)

- New: how far each character is in its level and how rested, on the cards and the character's page. Rested XP keeps growing while you are logged out, so it is worked out up to now, the Legacy talent Well Rested included. Sharing it is a choice of its own, off until you turn it on. The rested part glows violet on the bar, apart from every class color. It runs on in a thin line below when it lasts into the next level.

## Addon 0.22.0 (2026-12-28)

- New: an update says first whether WoW needs a restart or a /reload is enough. Any version in between that needs one counts.
- Fix: whoever updated only part of the way could be told about a restart that was no longer needed.

## App 0.24.0 (2026-12-28)

- New: says "WoW needs a restart" or "No restart needed" for each addon update, and tells the addon which older versions need one.

## Addon 0.21.0 (2026-12-28)

- New: a small window says when a newer version is out and how to get it, never in a fight. "Remind me later" brings it back after a few hours, "Skip this version" doesn't.
- Fix: the settings show all of the update's instructions, which were cut off at the end.

## Sheet 16 (2026-12-28)

- New: the Overview and the Armory say when each character was last saved, in UTC.
- Fix: "Last recorded" no longer counts the gold history, which is also worked out for characters nobody played.

## Addon 0.20.0 (2026-12-28)

- New: every character card says when that character was last saved, on your own clock.
- Fix: characters you hadn't played no longer looked freshly updated because of their gold history.

## App 0.23.0 (2026-12-28)

- New: every character card says when the game last saved that character, on your own clock.
- Fix: characters you hadn't played no longer looked freshly updated because of their gold history.

## App 0.22.1 (2026-12-27)

- Fix: "Check now" looks at the app and the addon each on their own, installs a newer addon right away, and says what happened with both.
- Fix: a problem with one of the two no longer holds up the other.
- Fix: opening the app's window also looks for new versions, at most every ten minutes.
- Fix: Settings says when the addon was last known to be the newest, instead of only "up to date".

## Sheet 15 (2026-12-27)

- New: a page with graphs of gold over time, and a tab with the numbers behind them, when gold history is turned on.

## Addon 0.19.0 (2026-12-27)

- New: remembers how much gold each character had at the end of each day. Older days become weeks and then months, so years of it stay small.
- New: a Gold tab with a graph over time, and who gained and who lost.
- New: gold history can be shared with friends. It's off until you turn it on, and needs Gold.

## App 0.22.0 (2026-12-27)

- New: a Gold page with a graph of your gold over time, together or per person, WoW account or character, from 7 days to everything.
- New: gold history can be shared in a sheet. It's off until you turn it on, and needs Gold.

## App 0.21.0 (2026-12-27)

- New: open a friend's sheet in your browser from the Friends page, or copy its link.
- Fix: when Google's window shows no sheet, the app now says what to check, and can open your friend's link so you see whether it's shared with you.
- Fix: before you add a friend's sheet, the steps say that your friend has to share it with your Google account. After copying a link, your friend's app says so too.
- Fix: you can cancel when you closed Google's window or the browser. Before, the app waited five minutes.

## Sheet 14 (2026-12-27)

- New: a checksum in the "What's shared" tab, so friends' apps can tell when a sheet was changed by hand. Sorting and filtering don't count.
- New: Google asks "are you sure" before someone changes one of the app's tabs by hand.

## App 0.20.0 (2026-12-27)

- New: "Add their sheet" on every friend who only shares in the game. Their name is filled in, and the game and the sheet stay together as one friend, also after you rename them.
- New: the app notices when someone changed a friend's sheet by hand. Their card says so, and you keep seeing what was in it before, until your friend's app puts it right.
- New: your own sheets that update by themselves are put right within about 15 minutes after someone changed them by hand. Tabs you made yourself are left alone.
- Fix: merged cells, frozen rows, tables or a filter added by hand no longer stop a sheet from updating.
- Fix: impossible numbers and times that are still to come in a friend's sheet are skipped, and how old a friend's gold is comes along again.

## Sheet 13 (2026-12-27)

- Fix: the plain tabs are now called Progress list, Talents list and Reputation list, so each tab has a name of its own.

## App 0.19.1 (2026-12-27)

- Fix: sheets with Progress, Talents or Reputation in them update again. Google refused the whole update, because two tabs had the same name. A tab of your own with one of our names is no problem either.

## Sheet 12 (2026-12-27)

- New: tabs for Talents and Reputation, only in sheets where you turn them on.

## Addon 0.18.0 (2026-12-27)

- New: talents. Each character shows the three trees of its class and where the points are, also for a second set. It is its own sharing choice, and off for everyone you already share with.
- New: reputation. Each faction with its standing and how far along it is, as a sharing choice of its own. Reputation that counts for a whole account is left out, so nothing hints at other characters.
- New: search finds talents and factions, and shows who has them.

## App 0.19.0 (2026-12-27)

- New: talents. Each character shows the three trees of its class and where the points are, also for a second set. It is its own sharing choice, and off for everyone you already share with.
- New: reputation. Each faction with its standing and how far along it is, as a sharing choice of its own. Reputation that counts for a whole account is left out, so nothing hints at other characters.
- New: search finds talents and factions, and shows who has them.

## Sheet 11 (2026-12-27)

- New: tabs for Legacy talents and Legacy challenges, only in sheets where you turn them on.

## Addon 0.17.0 (2026-12-27)

- New: Legacy talents. Each character shows its three trees and where the points are. It is its own sharing choice, and off for everyone you already share with.
- New: Legacy challenges and earned points, as a second choice. These count for your whole Battle.net account, so the window says what that can give away before you apply it.
- Fix: "No player named … is currently playing" no longer fills your chat when a friend is offline. A friend who drops out is noticed right away, and nothing more is sent to them until they are back.

## App 0.18.0 (2026-12-27)

- New: Legacy talents. Each character shows its three trees and where the points are. It is its own sharing choice, and off for everyone you already share with.
- New: Legacy challenges and earned points, as a second choice. These count for your whole Battle.net account, so the app says what that can give away before you apply it.

## Addon 0.16.0 (2026-12-27)

- New: the notice about a new version says whether it needs a /reload or WoW closed completely.
- New: after an update, a message says to /reload once more or log out, so your characters are saved with the new version. Settings has a button for it.

## App 0.17.0 (2026-12-27)

- New: addon updates go in while you play when a /reload is enough. The change takes a moment, and if a /reload happens right then, the addon notices and leaves your data alone.
- New: says whether an addon update needs a /reload or WoW closed completely, and what is left to do until your data is saved with it.

## Sheet 10 (2026-12-27)

- New: the "What's shared" tab says when each part was recorded, and the Storage tab shows the day. Friends' apps use it to keep the newest copy of each part.
- New: the Progress tab names the quests and bosses that are finished, in the quest log and missing.

## Addon 0.15.0 (2026-12-27)

- New: a character's bank, mail and other tabs say when they were recorded, if that was more than a day ago.
- New: click something on a Progress page to see what's behind it: which quests, bosses or steps are done, in the quest log or missing. With several characters it says who still misses what. Class quests show the steps for the character's own race.
- Fix: Alliance shamans no longer get a Sunken Temple quest that only the Horde has.

## App 0.16.0 (2026-12-27)

- New: with several WoW accounts, every part of a character comes from its newest copy. What another account of yours received over the game counts too, so an account that hasn't logged out yet isn't behind.
- New: it shows how old things are: when each account was last saved, and when each tab of a character was recorded.
- New: click something on a Progress page to see what's behind it: which quests, bosses or steps are done, in the quest log or missing. With several characters it says who still misses what.

## Addon 0.14.0 (2026-12-27)

- New: it tells you once in the chat when a newer version is out, never during a fight, and Settings says how to get it.
- New: your own accounts stand together, set apart from friends. A friend's accounts are listed under that friend when they show account names.

## App 0.15.0 (2026-12-27)

- New: your own accounts stand together, set apart from friends. A friend's accounts are listed under that friend when they show account names.
- New: when a friend's addon is newer than yours, the app looks for updates right after the game saves instead of waiting.
- Fix: empty gear and bag slots no longer show up as "Item 0", for you, your friends and in sheets.

## Sheet 9 (2026-12-27)

- New: a Progress tab with pictures and a plain one, when you choose to share it.

## Addon 0.13.0 (2026-12-27)

- New: Progress. It records raid bosses, keys and attunements, class quests, dungeon quests, riding and unlocks for each character. You choose who sees it, and nobody does until then.
- New: what you change on the Sharing page only counts after you press Apply. Someone new isn't told anything before you add them.
- Fix: your other account isn't given everything by itself any more. The Sharing page asks first.
- Fix: a friend with the same name as their character isn't named twice.

## App 0.14.0 (2026-12-27)

- New: a Progress page and tab, with raid bosses, keys and attunements, class quests, dungeon quests, riding and unlocks for you and your friends.
- New: changes to a sheet wait until you press Apply, also when you add or remove a character on its own page.
- Fix: friends who only share in the game get their armory picture in the addon too, and so does your own account on another PC.

## App 0.13.0 (2026-12-27)

- New: the addon goes into the game by itself when it isn't there yet, and is made whole again when files are missing. If you take it out, it stays out until you press Install.

## Addon 0.12.0 (2026-12-27)

- New: friends get changes with about a quarter of the messages, because only the rows that changed are sent.
- Fix: something lost on the way is noticed and sent again by itself.
- Fix: the bank, bags, gold and everything else each keep their newest copy, also when a friend plays on another account that is behind.
- Fix: nobody else's addon can say anything about your own characters.

## App 0.12.1 (2026-12-27)

- Fix: each part of a friend's character comes from its newest copy, so an old bank no longer replaces a newer one.

## Sheet 8 (2026-12-27)

- New: the Crafting tab shows who knows each recipe, and Storage repeats the character's name on the bank and the mail.

## Addon 0.11.0 (2026-12-27)

- New: every recipe says who knows it, and long lists of names always fit.

## App 0.12.0 (2026-12-27)

- New: Items and Recipes show who has or knows each one right beside its name, and a character's recipes show who else knows them.

## Sheet 7 (2026-12-27)

- New: the sheet's version is under the title of the Overview tab.

## Addon 0.10.0 (2026-12-27)

- New: the version is always in view, at the bottom of the window.

## App 0.11.0 (2026-12-27)

- New: choose how often to check for updates, from every hour to only when you ask. It starts at every 6 hours.
- New: the version is always in view, next to Settings.

## Addon 0.9.2 (2026-12-27)

- Fix: the description and the instructions start with sharing with friends.

## App 0.10.0 (2026-12-27)

- New: the app gets new versions of itself and the addon, checks them, and installs them.

## Sheet 6 (2026-12-27)

- Fix: primary professions come first, then Cooking, First Aid and Fishing.

## Addon 0.9.1 (2026-12-27)

- Fix: primary professions come first, then Cooking, First Aid and Fishing.

## App 0.9.1 (2026-12-27)

- Fix: primary professions come first, then Cooking, First Aid and Fishing.

## Sheet 5 (2026-12-27)

- New: each sheet says which version it is.

## Addon 0.9.0 (2026-12-27)

- New: the version is shown in the settings, and you can see when a friend has another one.
- New: data saved by a newer version of the addon is kept safe instead of overwritten.

## App 0.9.0 (2026-12-27)

- New: the app, the addon and the sheets each have a clear version. See Settings.
- New: sheets and data from an older or newer version are recognized, and nothing gets lost.

## Before 27 December 2026

Test versions, up to addon 0.8.3 and sheet version 4. The app had no version of its own.
