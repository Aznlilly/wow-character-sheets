# Keys

Everything in this folder except this note is ignored by git.

| File | What it is |
|---|---|
| `google-client.json` | The app's Google client. The build puts it inside `character-sheets.exe`. |

- Builds in `dist` contain the Google client, so git ignores `dist` too. Give friends the app itself, not this folder.
- Google doesn't count on a desktop app's client secret staying hidden, because anyone who has the app can extract it. Each person's own sign-in is never in here: the app keeps it in Windows Credential Manager.
- Character pictures need no Blizzard key.
