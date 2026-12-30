#!/bin/sh
# Builds the Linux app and the addon into dist. The Windows app is built by build.cmd on
# Windows, or by .github/workflows/apps.yml.
#
# An app built here only runs on systems as new as this one. The one for everybody is
# built by the workflow, on an older Ubuntu.
set -eu
root=$(cd "$(dirname "$0")" && pwd)
dist=${1:-"$root/dist"}
companion="$root/companion"
target="$companion/target"

stop() {
    printf '\n%s\n' "$1" >&2
    exit 1
}

command -v cargo >/dev/null || stop "Rust isn't installed. Get it from https://rustup.rs, then open a new terminal and try again."
cargo tauri --version >/dev/null 2>&1 || stop "Tauri's packaging tool is missing. Install it with: cargo install tauri-cli --locked"
command -v python3 >/dev/null || stop "python3 isn't installed. It packs the addon."
[ -f "$root/secrets/google-client.json" ] || echo "secrets/google-client.json is missing, so this build won't be able to connect to Google." >&2

# Lets git run the privacy check before each commit and push. See .githooks.
[ -d "$root/.git" ] && git -C "$root" config core.hooksPath .githooks

# Raises the version of whatever changed since the last build. See CHANGELOG.md.
versions() {
    (cd "$companion" && cargo run --release --locked --quiet --package sheets-core --bin versions --target-dir "$target" -- "$@") || stop "The versions couldn't be checked. The reason is above."
}

echo 'Checking versions. The first time takes several minutes.'
versions check

echo 'Building the app.'
rm -rf "$target/release/bundle/appimage"
# The packaging tool's own "strip" is too old for the libraries of newer systems.
(cd "$companion/app" && NO_STRIP=1 cargo tauri build --bundles appimage -- --locked --target-dir "$target") || stop "The app didn't build. The reason is above."

mkdir -p "$dist"
# Installed apps look for exactly this name. See companion/core/src/updates.rs.
app="$dist/character-sheets-x86_64.AppImage"
# Next to it first: the old one may be running.
cp "$target/release/bundle/appimage/"*.AppImage "$app.new"
chmod +x "$app.new"
mv -f "$app.new" "$app"

echo 'Packing the addon.'
rm -rf "$dist/CharacterSheets" "$dist/CharacterSheets-addon.zip"
cp -r "$root/addon/CharacterSheets" "$dist/"
(cd "$dist" && python3 -m zipfile -c CharacterSheets-addon.zip CharacterSheets)

versions record "$(date +%Y-%m-%d)"
printf '\nDone. In %s:\n' "$dist"
ls "$dist"
