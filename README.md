# Character Sheets

An addon and a Windows app for World of Warcraft: Forever. You and your friends see each other's characters next to your own: gear, bags, bank, mail, professions, recipes, progress, quests, talents, reputation, Legacy talents, experience and gold. Add each other once in the game, choose what each friend gets, and search across everyone to find who has an item or can make it. Friends you never meet online can get a Google Sheet that keeps itself up to date.

**[Website and download](https://wow-character-sheets.pixelhumble.com)** · [What changed](CHANGELOG.md)

## What's here

- `addon/` is the addon. It works without the app.
- `companion/` is the app, in Rust with Tauri.
- `site/` is the website. GitHub puts it online after each push to `main`. To see the demo on your own computer, copy `companion/app/ui` to `site/demo/ui` first.

## Building

Install [Rust](https://rustup.rs) and run `build.cmd`. The app and the addon end up in `dist`. To connect to Google, the app needs a Google client of your own in `secrets`, see [secrets/README.md](secrets/README.md).

## Releasing

`release.cmd` builds, tests, shows what would become public, and asks before it publishes. The app, the addon and the sheets have their own versions and tags: `app-v0.10.0`, `addon-v0.9.1`, `sheet-v6`. Everyone's app then updates itself and the addon. `release.cmd` only works for the project's owner.

## Nothing secret or personal

Git checks every commit and push for keys, email addresses, personal folders, real character ids, and the names of characters, friends and accounts found on the computer (`companion/core/src/bin/privacy.rs`). `build.cmd` turns this on. GitHub checks once more before the website goes online, without the names, since it can't know them.

Quest and item numbers for the Progress page were looked up in the [Questie database](https://github.com/Questie/QuestieDB).

A free fan project, not affiliated with or endorsed by Blizzard Entertainment or Google.
