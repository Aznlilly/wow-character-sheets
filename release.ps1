# Publishes the newest app, addon and sheet version on GitHub. Run release.cmd.
# Everyone's app then updates itself. Only versions without a release yet are published.
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$companion = Join-Path $root 'companion'
# Not dist: an app started from there has to get this version as an update.
$dist = Join-Path (Join-Path $companion 'target') 'publish'
$owner = 'Aznlilly'
$repo = "$owner/wow-character-sheets"

function Stop-Release($message) {
    Write-Host "`n$message" -ForegroundColor Red
    exit 1
}

function Assert-Worked($message) {
    if ($LASTEXITCODE -ne 0) {
        Stop-Release $message
    }
}

function Invoke-Tool($name) {
    Push-Location $companion
    try {
        cargo run --release --locked --quiet --package sheets-core --bin $name --target-dir (Join-Path $companion 'target') -- $args
    } finally {
        Pop-Location
    }
}

foreach ($program in 'git', 'gh', 'cargo') {
    if (-not (Get-Command $program -ErrorAction SilentlyContinue)) {
        Stop-Release "$program isn't installed."
    }
}
if (-not (Test-Path (Join-Path (Join-Path $root 'secrets') 'google-client.json'))) {
    Stop-Release 'secrets\google-client.json is missing. Without it nobody could connect to Google.'
}
$account = gh api user --jq .login
Assert-Worked 'GitHub needs a sign-in: gh auth login'
if ($account -ne $owner) {
    Stop-Release "gh is signed in as $account. Change it with: gh auth switch --user $owner"
}
$branch = git -C $root rev-parse --abbrev-ref HEAD
if ($branch -ne 'main') {
    Stop-Release "Releases are made from main, and this is $branch."
}

& (Join-Path $root 'build.ps1') $dist
Assert-Worked 'Nothing was published, because the build failed.'
if (Test-Path (Join-Path $dist 'WebView2Loader.dll')) {
    Stop-Release 'This build needs a second file beside the app, so it can''t update itself. Build with the Visual Studio version of Rust: rustup default stable-msvc'
}

Write-Host "`nRunning the tests." -ForegroundColor Cyan
Push-Location $companion
try {
    cargo test --release --locked --quiet --package sheets-core --target-dir (Join-Path $companion 'target')
} finally {
    Pop-Location
}
Assert-Worked 'Nothing was published, because a test failed.'

$versions = Get-Content (Join-Path $root 'versions.json') -Raw | ConvertFrom-Json
$published = @(gh release list --repo $repo --limit 1000 --json tagName --jq '.[].tagName')
Assert-Worked "Couldn't read the releases of $repo."
# The app last, so a new addon is there when a new app starts looking for it.
$new = @('addon', 'sheet', 'app' | Where-Object { $published -notcontains "$_-v$($versions.$_.version)" })
$changes = @(git -C $root status --porcelain)

Write-Host ''
if ($changes) {
    Write-Host 'These changes will be committed and become public:' -ForegroundColor Cyan
    $changes | ForEach-Object { Write-Host "  $_" }
}
if (-not $new) {
    Write-Host 'Every version already has a release.' -ForegroundColor Green
    exit 0
}
Write-Host 'These releases will be published:' -ForegroundColor Cyan
$new | ForEach-Object { Write-Host "  $_ $($versions.$_.version)" }
if ((Read-Host "`nPublish? Type yes") -ne 'yes') {
    Stop-Release 'Nothing was published.'
}

if ($changes) {
    git -C $root add --all
    Assert-Worked "Couldn't collect the changes."
    git -C $root commit --quiet --message ('Release ' + (($new | ForEach-Object { "$_ $($versions.$_.version)" }) -join ', '))
    Assert-Worked 'Nothing was published, because the commit was stopped. The reason is above.'
}
git -C $root push --quiet origin main
Assert-Worked 'Nothing was published, because the code couldn''t be sent to GitHub. The reason is above.'
$commit = git -C $root rev-parse HEAD

$app = Join-Path $dist 'character-sheets.exe'
$zip = Join-Path $dist 'CharacterSheets-addon.zip'
$package = Join-Path $dist 'addon.json'
Invoke-Tool versions package $package
Assert-Worked 'The addon couldn''t be packed.'
$files = @{ app = @($app, $zip); addon = @($package, $zip); sheet = @() }
$names = @{ app = 'App'; addon = 'Addon'; sheet = 'Sheet version' }

foreach ($part in $new) {
    $version = $versions.$part.version
    $notes = Join-Path $dist 'notes.md'
    $text = @(Invoke-Tool versions notes $part) -join "`n"
    Assert-Worked "There are no notes for $part $version."
    # Without a byte order mark, which would show up on GitHub.
    [IO.File]::WriteAllText($notes, $text)
    # The website's download button follows the release marked as latest: always the app.
    $latest = if ($part -eq 'app') { '--latest' } else { '--latest=false' }
    gh release create "$part-v$version" @($files[$part]) --repo $repo --target $commit --title "$($names[$part]) $version" --notes-file $notes $latest
    Assert-Worked "$part $version wasn't published. Run this again to go on."
    Remove-Item $notes
}
if ($new -notcontains 'app') {
    # Keeps the website's addon download up to date between app releases.
    gh release upload "app-v$($versions.app.version)" $zip --repo $repo --clobber
    Assert-Worked 'The website still offers the previous addon. Run this again to go on.'
}

# What people download must be what was built here.
foreach ($part in $new) {
    $release = gh api "repos/$repo/releases/tags/$part-v$($versions.$part.version)" | ConvertFrom-Json
    foreach ($file in $files[$part]) {
        $name = Split-Path $file -Leaf
        $there = ($release.assets | Where-Object { $_.name -eq $name }).digest
        $here = 'sha256:' + (Get-FileHash $file -Algorithm SHA256).Hash.ToLower()
        if ($there -ne $here) {
            Stop-Release "$name on GitHub isn't the one that was built. Delete the release $part-v$($versions.$part.version) and run this again."
        }
    }
}
Write-Host "`nPublished: https://github.com/$repo/releases" -ForegroundColor Green
