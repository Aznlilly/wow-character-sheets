#!/bin/bash
# Publishes the newest app, addon and sheet version on GitHub. Everyone's app then updates
# itself. Only versions without a release yet are published.
#
# GitHub builds both apps from the published code (.github/workflows/apps.yml), so this
# computer needs neither Windows nor an old Linux.
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
companion="$root/companion"
target="$companion/target"
publish="$target/publish"
owner=Aznlilly
repo="$owner/wow-character-sheets"

stop() {
    printf '\n%s\n' "$1" >&2
    exit 1
}

say() {
    printf '\n%s\n' "$1"
}

versions() {
    (cd "$companion" && cargo run --release --locked --quiet --package sheets-core --bin versions --target-dir "$target" -- "$@")
}

version_of() {
    jq -er --arg part "$1" '.[$part].version' "$root/versions.json"
}

for program in git gh cargo jq python3 sha256sum; do
    command -v "$program" >/dev/null || stop "$program isn't installed."
done
account=$(gh api user --jq .login) || stop 'GitHub needs a sign-in: gh auth login'
[ "$account" = "$owner" ] || stop "gh is signed in as $account. Change it with: gh auth switch --user $owner"
branch=$(git -C "$root" rev-parse --abbrev-ref HEAD)
[ "$branch" = main ] || stop "Releases are made from main, and this is $branch."
# Lets git run the privacy check before each commit and push. See .githooks.
git -C "$root" config core.hooksPath .githooks
# Git skips them without a word otherwise.
for hook in pre-commit commit-msg pre-push; do
    [ -x "$root/.githooks/$hook" ] || stop "The privacy check is off: .githooks/$hook can't be run. Turn it on with: chmod +x .githooks/*"
done

say 'Checking versions. The first time takes several minutes.'
versions check || stop 'Nothing was published. The reason is above.'
say 'Running the tests.'
(cd "$companion" && cargo test --release --locked --quiet --workspace --target-dir "$target") || stop 'Nothing was published, because a test failed.'
versions record "$(date +%Y-%m-%d)" || stop 'Nothing was published. The reason is above.'

published=$(gh release list --repo "$repo" --limit 1000 --json tagName --jq '.[].tagName') || stop "Couldn't read the releases of $repo."
# The app last, so a new addon is there when a new app starts looking for it.
new=()
for part in addon sheet app; do
    grep -qxF "$part-v$(version_of "$part")" <<<"$published" || new+=("$part")
done
changes=$(git -C "$root" status --porcelain)

if [ -n "$changes" ]; then
    say 'These changes will be committed and become public:'
    printf '%s\n' "$changes"
fi
if [ ${#new[@]} = 0 ]; then
    say 'Every version already has a release.'
    exit 0
fi
title='Release'
say 'These releases will be published:'
for part in "${new[@]}"; do
    echo "  $part $(version_of "$part")"
    title+="${comma:-} $part $(version_of "$part")"
    comma=,
done
printf '\nPublish? Type yes: '
answer=
read -r answer || true
[ "$answer" = yes ] || stop 'Nothing was published.'

if [ -n "$changes" ]; then
    git -C "$root" add --all
    git -C "$root" commit --quiet --message "$title" || stop 'Nothing was published, because the commit was stopped. The reason is above.'
fi
git -C "$root" push --quiet origin main || stop "Nothing was published, because the code couldn't be sent to GitHub. The reason is above."
commit=$(git -C "$root" rev-parse HEAD)

rm -rf "$publish"
mkdir -p "$publish"
windows="$publish/character-sheets.exe"
# Installed apps look for exactly this name. See companion/core/src/updates.rs.
linux="$publish/character-sheets-x86_64.AppImage"
zip="$publish/CharacterSheets-addon.zip"
package="$publish/addon.json"
(cd "$root/addon" && python3 -m zipfile -c "$zip" CharacterSheets)
versions package "$package" || stop "The addon couldn't be packed."

# The newest build of exactly this code: its number, state and result.
build() {
    gh run list --repo "$repo" --workflow apps.yml --branch main --commit "$commit" --limit 1 --json databaseId,status,conclusion --jq '.[]|"\(.databaseId) \(.status) \(.conclusion)"'
}

if [[ " ${new[*]} " == *' app '* ]]; then
    say 'GitHub is building and testing both apps. This takes about ten minutes.'
    found=$(build) || stop "Couldn't read the builds of $repo. Run this again to go on."
    before=${found%% *}
    # A build that already worked, or still runs, is used when this is run again.
    if [ -z "$found" ] || [[ "$found" == *' completed '* && "$found" != *' success' ]]; then
        gh workflow run apps.yml --repo "$repo" --ref main || stop "The build didn't start. Run this again to go on."
        found=
    else
        before=
    fi
    # Up to an hour and a half. A failed look is only a hiccup in the connection.
    for _ in $(seq 360); do
        [[ "$found" == *' completed '* && "${found%% *}" != "$before" ]] && break
        sleep 15
        found=$(build) || found=
    done
    run=${found%% *}
    [[ "$found" == *' completed success' && "$run" != "$before" ]] || stop "Nothing was published, because GitHub didn't finish the build: https://github.com/$repo/actions/runs/$run"
    gh run download "$run" --repo "$repo" --name windows --name linux --dir "$publish/built" || stop "Couldn't download the apps. If the build is older than three days, start a new one: gh workflow run apps.yml --repo $repo --ref main"
    mv "$publish/built/windows/character-sheets.exe" "$windows"
    mv "$publish/built/linux/character-sheets-x86_64.AppImage" "$linux"
    chmod +x "$linux"
    [ "$("$linux" --self-check)" = "$(version_of app)" ] || stop "Nothing was published, because the Linux app isn't version $(version_of app) or doesn't start."
fi

files_of() {
    case $1 in
        app) printf '%s\n' "$windows" "$linux" "$zip" ;;
        addon) printf '%s\n' "$package" "$zip" ;;
    esac
}

for part in "${new[@]}"; do
    version=$(version_of "$part")
    case $part in app) name=App ;; addon) name=Addon ;; sheet) name='Sheet version' ;; esac
    versions notes "$part" >"$publish/notes.md" || stop "There are no notes for $part $version."
    # The website's download button follows the release marked as latest: always the app.
    latest=--latest=false
    [ "$part" = app ] && latest=--latest
    mapfile -t files < <(files_of "$part")
    gh release create "$part-v$version" "${files[@]}" --repo "$repo" --target "$commit" --title "$name $version" --notes-file "$publish/notes.md" "$latest" || stop "$part $version wasn't published. Run this again to go on."
done
if [[ " ${new[*]} " != *' app '* ]]; then
    # Keeps the website's addon download up to date between app releases.
    gh release upload "app-v$(version_of app)" "$zip" --repo "$repo" --clobber || stop 'The website still offers the previous addon. Run this again to go on.'
fi

# What people download must be what was checked here.
for part in "${new[@]}"; do
    tag="$part-v$(version_of "$part")"
    there=$(gh api "repos/$repo/releases/tags/$tag" --jq '.assets[]|"\(.name) \(.digest)"') || stop "Couldn't check the release $tag."
    while read -r file; do
        [ -n "$file" ] || continue
        sum=$(sha256sum "$file")
        grep -qxF "$(basename "$file") sha256:${sum%% *}" <<<"$there" || stop "$(basename "$file") on GitHub isn't the one that was checked. Delete the release $tag and run this again."
    done < <(files_of "$part")
done
say "Published: https://github.com/$repo/releases"
