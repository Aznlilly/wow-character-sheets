# Character Sheets

An addon and an app for Windows and Linux, for World of Warcraft: Forever. You and your friends see each other's characters next to your own: gear, bags, bank, mail, professions, recipes, progress, quests, talents, reputation, Legacy talents, experience and gold. Add each other once in the game, choose what each friend gets, and search across everyone to find who has an item or can make it. Friends you never meet online can get a Google Sheet that keeps itself up to date.

**[Website and download](https://wow-character-sheets.pixelhumble.com)** · [What changed](CHANGELOG.md)

## What's here

- `addon/` is the addon. It works without the app.
- `companion/` is the app, in Rust with Tauri.
- `site/` is the website. GitHub puts it online after each push to `main`, once the version it offers is released. To see the demo on your own computer, copy `companion/app/ui` to `site/demo/ui` first.

## Building

On Windows, install [Rust](https://rustup.rs) and run `build.cmd`. On Linux, also install [what Tauri needs](https://v2.tauri.app/start/prerequisites/#linux) and `cargo install tauri-cli --locked`, then run `./build.sh`. The app and the addon end up in `dist`. An app built on Linux only runs on systems as new as yours: the one for everybody comes from `.github/workflows/apps.yml`, which tests and builds both versions. To connect to Google, the app needs a Google client of your own in `secrets`, see [secrets/README.md](secrets/README.md).

## Releasing

`./release.sh` runs the tests, shows what would become public, and asks before it publishes. GitHub builds the Windows and Linux apps from that same code, so it works from either system. The app, the addon, the sheets and the website share one version, which goes up when any of them changes. Installed apps look for the tags `app-v0.29.0` and `addon-v0.29.0`, so each version has both. Everyone's app then updates itself and the addon, and the website follows once the release is out. It only works for the project's owner.

## Nothing secret or personal

Git checks every commit and push for keys, email addresses, personal folders, real character ids, and the names of characters, friends and accounts found on the computer (`companion/core/src/bin/privacy.rs`). `build.cmd` and `build.sh` turn this on. GitHub checks once more before the website goes online, without the names, since it can't know them.

Quest and item numbers for the Progress page were looked up in the [Questie database](https://github.com/Questie/QuestieDB).

A free fan project, not affiliated with or endorsed by Blizzard Entertainment or Google.
