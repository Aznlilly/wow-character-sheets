# Builds the companion app and the addon into dist. Run build.cmd to start it.
param($dist = (Join-Path $PSScriptRoot 'dist'))
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$companion = Join-Path $root 'companion'
$target = Join-Path $companion 'target'

function Stop-Build($message) {
    Write-Host "`n$message" -ForegroundColor Red
    exit 1
}

if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) {
    Stop-Build "Rust isn't installed. Get it from https://rustup.rs, accept the Visual Studio C++ build tools if it offers them, then open a new window and try again."
}
if (-not (Test-Path (Join-Path (Join-Path $root 'secrets') 'google-client.json'))) {
    Write-Host "secrets\google-client.json is missing, so this build won't be able to connect to Google." -ForegroundColor Yellow
}

# Lets git run the privacy check before each commit and push. See .githooks.
if ((Test-Path (Join-Path $root '.git')) -and (Get-Command git -ErrorAction SilentlyContinue)) {
    git -C $root config core.hooksPath .githooks
}

# Raises the version of whatever changed since the last build. See CHANGELOG.md.
function Invoke-Versions {
    Push-Location $companion
    try {
        cargo run --release --locked --quiet --package sheets-core --bin versions --target-dir $target -- $args
    } finally {
        Pop-Location
    }
    if ($LASTEXITCODE -ne 0) {
        Stop-Build "The versions couldn't be checked. The reason is above."
    }
}

Write-Host 'Checking versions. The first time takes several minutes.' -ForegroundColor Cyan
Invoke-Versions check

Write-Host 'Building the app.' -ForegroundColor Cyan
Push-Location $companion
try {
    cargo build --release --locked --package character-sheets --package sheets-core --target-dir $target
} finally {
    Pop-Location
}
if ($LASTEXITCODE -ne 0) {
    Stop-Build "The app didn't build. The reason is above. If it mentions link.exe, install the Visual Studio C++ build tools: https://visualstudio.microsoft.com/visual-cpp-build-tools/"
}

New-Item -ItemType Directory -Force $dist | Out-Null
$release = Join-Path $target 'release'
try {
    Copy-Item (Join-Path $release 'character-sheets.exe') $dist -Force
} catch {
    Stop-Build "Couldn't replace character-sheets.exe in $dist. If the app is running, right-click its icon next to the clock, choose Quit, and build again."
}
# Only builds made with the GNU toolchain need this file beside the app.
$loader = Join-Path $release 'WebView2Loader.dll'
$oldLoader = Join-Path $dist 'WebView2Loader.dll'
if (Test-Path $loader) {
    Copy-Item $loader $dist -Force
} elseif (Test-Path $oldLoader) {
    Remove-Item $oldLoader
}

Write-Host 'Packing the addon.' -ForegroundColor Cyan
$addon = Join-Path $dist 'CharacterSheets'
if (Test-Path $addon) {
    Remove-Item $addon -Recurse -Force
}
Copy-Item (Join-Path (Join-Path $root 'addon') 'CharacterSheets') $dist -Recurse
Compress-Archive -Path $addon -DestinationPath (Join-Path $dist 'CharacterSheets-addon.zip') -Force

Invoke-Versions record (Get-Date -Format yyyy-MM-dd)

Write-Host "`nDone. In ${dist}:" -ForegroundColor Green
Get-ChildItem $dist | ForEach-Object { Write-Host "  $($_.Name)" }
