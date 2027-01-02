# Character Sheets companion

Reads what the addon records, shows it, and keeps any number of Google Sheets up to date. Written in Rust with [Tauri](https://tauri.app).

- `core/`: reading the game's file, finding the game, choosing what to share, Google.
- `app/`: the window, tray icon and settings. The addon in `../addon` is built in.

## Connect Google (once, by whoever builds the app)

People who use the app only press "Sign in with Google". For that, the app needs one Google client of its own, built in.

1. [Create a project](https://console.cloud.google.com/projectcreate).
2. Turn on three APIs for it: the [Google Sheets API](https://console.cloud.google.com/apis/library/sheets.googleapis.com), the [Google Drive API](https://console.cloud.google.com/apis/library/drive.googleapis.com) for deleting sheets and noticing deleted ones, and the [Google Picker API](https://console.cloud.google.com/apis/library/picker.googleapis.com) for choosing friends' sheets.
3. Open [Google Auth Platform](https://console.cloud.google.com/auth/overview) and press Get started. Enter a name and your email, and choose External.
4. Under [Clients](https://console.cloud.google.com/auth/clients), create one of type "Desktop app" and download its JSON file.
5. Save that file as `secrets/google-client.json`, then build. Git ignores everything in that folder except its README. To try it without building, put it beside `character-sheets.exe` or the AppImage instead.
6. Under [Audience](https://console.cloud.google.com/auth/audience), add yourself as a test user.

That is enough to use it. In this "Testing" state only listed test users can sign in, and Google signs them out after 7 days.

### Publish it, so anyone can sign in and stay signed in

1. Put the pages in `../site` online at an address you own.
2. Prove that the domain is yours in [Search Console](https://search.google.com/search-console), with the Google account that owns the project.
3. Under [Branding](https://console.cloud.google.com/auth/branding), enter the links to the home, privacy and terms pages, and the domain.
4. Under Audience, press "Publish app".
5. Back under Branding, press "Verify Branding", then "Publish branding".

The app only asks for `drive.file`, which Google classes as non-sensitive, so its review for sensitive access shouldn't apply. Until Google has verified the branding, the sign-in page doesn't show the app's name and logo.

## Build

Double-click `build.cmd` in the main folder, or run it in a terminal. On Linux, run `./build.sh`, which makes `character-sheets-x86_64.AppImage` instead of the `.exe`. It builds the app, packs the addon, and puts both in `dist`:

- `character-sheets.exe`: the app, with the addon and the Google connection built in.
- `CharacterSheets`: the addon folder, for installing by hand.
- `CharacterSheets-addon.zip`: the same folder, for sending to someone.

Every build first checks versions. The app, the addon, the sheets and the website share one, and it goes up when the app, the addon or the sheets changed since the last build: 0.29.0 becomes 0.29.1, or 0.30.0 when `CHANGELOG.md` lists something "New" under "Next".

After the build, the notes under "Next" move to the new version. `versions.json` remembers what was built, so keep it. When the tabs, columns or looks of the sheets change, existing sheets are laid out again.

If the way the addon saves its data changes, raise `ns.schema` in `Core.lua`, add a step to `ns.upgrades`, and raise `SCHEMA` in `core/src/model.rs`.

It needs [Rust](https://rustup.rs) and the Visual Studio C++ build tools, which the Rust installer offers to add.

Run the tests with `cargo test` in this folder.
