# Building Character Sheets

For coding agents working in this repo. What the project is: [README.md](README.md). How to set up the Google client: [companion/README.md](companion/README.md).

## The parts

| Folder | What it is | Ends up as |
|---|---|---|
| `addon/CharacterSheets/` | The game addon, in Lua. Nothing to compile. | A folder and a `.zip`, and built into the app |
| `companion/core/` | Reading saves, sharing, Google Sheets, updates, in Rust. | Part of the app |
| `companion/app/` | The Tauri window. `ui/` is plain JavaScript, with no bundler or npm. | `character-sheets.exe` or `character-sheets-x86_64.AppImage` |
| `site/` | The website. | GitHub Pages |

The whole addon is compiled into the app (`companion/core/build.rs`), so an addon change needs a new app build before the app installs it.

## Build

| On | Needs | Run |
|---|---|---|
| Windows | Rust, Visual Studio C++ build tools | `build.cmd` |
| Linux | Rust, [Tauri's system packages](https://v2.tauri.app/start/prerequisites/#linux), the D-Bus development package, python3, `cargo install tauri-cli --locked` | `./build.sh` |

Each builds for its own system only. The first build takes several minutes. Both scripts do the same steps:

1. Turn on the git hooks for the privacy check.
2. `versions check`: raise the version if anything changed.
3. Build the app.
4. Put the app, the addon folder and `CharacterSheets-addon.zip` in `dist/`.
5. `versions record`: write `versions.json` and move the notes in `CHANGELOG.md`.

So a full build edits tracked files. To only see whether the code compiles and works, run the tests instead.

Without `secrets/google-client.json` the build still works, with a warning, but that app can't connect to Google. In the test step on GitHub that warning is expected: only the build step gets the client. Don't make up a client or commit one.

An AppImage from `build.sh` only runs on systems as new as the one that built it. The one for everybody is built on Ubuntu 22.04 by `.github/workflows/apps.yml`. Keep the AppImage's name: installed apps look for it when they update.

`apps.yml` downloads the Linux packaging tools in fixed versions and compares each with a checksum, also the small program at the start of every AppImage. To use a newer one, change its address and its checksum together. If a check fails, find out why instead of loosening it.

## Test

```sh
# Addon, in a simulated game. Needs Node.
cd addon
npm install --no-package-lock
npm test

# App, from the main folder.
cd companion
cargo test --release --locked --workspace
cargo test --release --locked --package sheets-core   # without the window, needs fewer system packages
```

Use `--release` and the default `companion/target`, as the scripts and hooks do, so that they share one build cache. The addon tests don't run the real game, so say so when something has only been tested there.

`build.cmd` and `build.sh` run no tests. `release.sh` runs the Rust tests itself, and GitHub runs both sets, but only after the code is pushed. Run the addon tests before a release.

## Versions and the changelog

The app, the addon, the sheets and the website share one version. Don't edit version numbers, `ns.changed`, `ns.closeBefore`, `LAYOUT` or `versions.json` by hand: `companion/core/src/bin/versions.rs` keeps them right.

Before building, write what changed under "Next" in `CHANGELOG.md`, below App, Addon or Sheet:

- `- New: …` raises 0.29.0 to 0.30.0.
- `- Fix: …` raises 0.29.0 to 0.29.1.

The version goes up once per recorded build, and only if the app, the addon or the output of the sheets changed. Changes to documents, tests, scripts or the website alone don't raise it. If you add a "New" note after the version was already raised as a fix, it stays a fix.

Commit `versions.json`, `CHANGELOG.md` and the files with the new version together.

- **New addon file:** list it in `CharacterSheets.toc`. Players must close the game for it, not only `/reload`. The version check works that out.
- **New file or folder outside the ones listed in `PARTS`** in `versions.rs` that the app is built from: add it there, or changes to it won't raise the version.
- **Saved data laid out differently:** raise `ns.schema` in `Core.lua`, add a step to `ns.upgrades`, and raise `SCHEMA` in `companion/core/src/model.rs`.

## Release

Only the owner releases, and every push and release needs their yes. Don't run `release.sh`, answer its question, push, or start the workflows on your own.

`./release.sh` works from `main`, signed in to GitHub as the owner:

1. Check for anything personal, check versions, run the Rust tests, record the version.
2. Show every changed file and ask. After "yes" it commits **everything git doesn't ignore** and pushes `main`. Look for stray files first.
3. GitHub tests and builds both apps from that commit (`apps.yml`, about ten minutes).
4. Publish `addon-v<version>`, then `app-v<version>`. Installed apps update themselves from those tags.
5. Check the published files against the local ones and start the website (`site.yml`).

If it stops after the push, run it again: it continues with what's missing. If the version is already released it publishes nothing, so a change to documents alone needs an ordinary commit and push.

The website goes online after a push to `main`, but only once the version it names is released.

## Nothing personal in git

The repo is public. Hooks check every commit, its message and every push for keys, email addresses, home folder paths, character ids, and names found on the computer. Never skip them with `--no-verify`. They also need Rust, and the first run compiles for a while.

Without a build, turn them on with `git config core.hooksPath .githooks`.

Use made-up characters in tests, examples and pictures. `secrets/`, `dist/` and `future-plans/` are ignored on purpose: never force them in.
