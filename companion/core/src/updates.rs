//! Finds and downloads new versions. Each part has its own releases in this
//! project's place on GitHub, with tags such as `app-v0.9.0`, `addon-v0.9.0` and
//! `sheet-v5`. Three things keep it safe: it only talks to GitHub over HTTPS and
//! only about `REPO`, every file must have the checksum GitHub lists for it, and
//! only a higher version is ever used. Whoever controls the GitHub account
//! controls the updates.
use crate::addon::{is_newer, version_number};
use serde::Deserialize;
use sha2::{Digest, Sha256};
use std::fs;
use std::io::Read;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::time::{Duration, Instant};

pub const REPO: &str = "Aznlilly/wow-character-sheets";
/// What a new program is started with to see whether it works on this computer.
pub const SELF_CHECK: &str = "--self-check";
/// The app for this system. Installed apps look for exactly this name, so it stays.
pub const APP_FILE: &str = if cfg!(target_os = "linux") { "character-sheets-x86_64.AppImage" } else { "character-sheets.exe" };
/// The one for Linux brings its own browser engine, so it's a lot larger.
const LARGEST: u64 = if cfg!(target_os = "linux") { 250 } else { 100 } * 1024 * 1024;

pub fn sha256(bytes: &[u8]) -> String {
    Sha256::digest(bytes).iter().map(|b| format!("{b:02x}")).collect()
}

/// The file the app downloads for a part.
fn file_of(part: &str) -> &'static str {
    if part == "app" { APP_FILE } else { "addon.json" }
}

#[derive(Deserialize)]
struct Release {
    tag_name: String,
    #[serde(default)]
    draft: bool,
    #[serde(default)]
    prerelease: bool,
    #[serde(default)]
    assets: Vec<Asset>,
}

#[derive(Deserialize)]
struct Asset {
    name: String,
    size: u64,
    /// "sha256:" and the checksum, worked out by GitHub.
    #[serde(default)]
    digest: Option<String>,
}

#[derive(Debug)]
pub struct New {
    pub part: String,
    pub version: String,
    size: u64,
    sha256: String,
}

pub struct Updates {
    list: String,
    files: String,
    https: bool,
}

impl Default for Updates {
    fn default() -> Updates {
        Updates::at("https://api.github.com", "https://github.com")
    }
}

impl Updates {
    /// With other addresses, for tests.
    pub fn at(api: &str, site: &str) -> Updates {
        Updates {
            list: format!("{api}/repos/{REPO}/releases?per_page=100"),
            files: format!("{site}/{REPO}/releases/download"),
            https: api.starts_with("https:") && site.starts_with("https:"),
        }
    }

    /// Nothing when there is no such page.
    fn get(&self, url: &str, most: u64) -> Result<Option<Vec<u8>>, String> {
        let offline = |e: reqwest::Error| format!("Couldn't look for new versions: {}", e.without_url());
        let http = reqwest::blocking::Client::builder().https_only(self.https).user_agent("character-sheets").timeout(Duration::from_secs(300 + most / 100_000)).build().map_err(offline)?;
        let answer = http.get(url).send().map_err(offline)?;
        if answer.status() == reqwest::StatusCode::NOT_FOUND {
            return Ok(None);
        }
        let mut bytes = Vec::new();
        answer.error_for_status().map_err(offline)?.take(most + 1).read_to_end(&mut bytes).map_err(|e| format!("The download stopped: {e}"))?;
        if bytes.len() as u64 > most {
            return Err("The download is larger than it should be, so it wasn't used.".into());
        }
        Ok(Some(bytes))
    }

    /// The newest release of each part asked for that is newer than what is here.
    pub fn newest(&self, parts: &[(&str, &str)]) -> Result<Vec<New>, String> {
        let Some(list) = self.get(&self.list, 20 * 1024 * 1024)? else { return Ok(Vec::new()) };
        let releases: Vec<Release> = serde_json::from_slice(&list).map_err(|_| "GitHub's answer wasn't readable.")?;
        let newest = |&(part, have): &(&str, &str)| {
            let usable = releases.iter().filter(|r| !r.draft && !r.prerelease).filter_map(|r| {
                let version = r.tag_name.strip_prefix(part)?.strip_prefix("-v").filter(|v| is_newer(v, have))?;
                let asset = r.assets.iter().find(|a| a.name == file_of(part))?;
                let sha256 = asset.digest.as_ref()?.strip_prefix("sha256:")?.to_lowercase();
                Some(New { part: part.into(), version: version.into(), size: asset.size, sha256 })
            });
            usable.max_by_key(|new| version_number(&new.version))
        };
        Ok(parts.iter().filter_map(newest).collect())
    }

    pub fn download(&self, new: &New) -> Result<Vec<u8>, String> {
        if new.size > LARGEST {
            return Err("The new version is larger than it should be, so it wasn't used.".into());
        }
        let address = format!("{}/{}-v{}/{}", self.files, new.part, new.version, file_of(&new.part));
        let bytes = self.get(&address, new.size)?.ok_or("The new version isn't there any more.")?;
        if bytes.len() as u64 != new.size || sha256(&bytes) != new.sha256 {
            return Err("The download doesn't match what GitHub lists, so it wasn't used.".into());
        }
        Ok(bytes)
    }
}

/// The file to replace with a new version, asked early because it is renamed then. An
/// AppImage runs from a temporary folder and is told where its own file is. Nothing when
/// something else keeps this copy up to date, such as a package or whoever built it.
pub fn own_program() -> Option<PathBuf> {
    let running = std::env::current_exe().ok()?;
    if cfg!(target_os = "linux") {
        // Both also reach programs that another AppImage started.
        let folder = fs::canonicalize(std::env::var_os("APPDIR")?).ok()?;
        return running.starts_with(folder).then(|| std::env::var_os("APPIMAGE").map(PathBuf::from)).flatten().filter(|p| p.is_file());
    }
    Some(running)
}

const NEW: &str = if cfg!(windows) { "new.exe" } else { "new" };
const OLD: &str = if cfg!(windows) { "old.exe" } else { "old" };

fn beside(program: &Path, ending: &str) -> PathBuf {
    program.with_extension(ending)
}

/// Whether a program starts here and is the version it should be.
fn works(program: &Path, version: &str) -> bool {
    let mut command = Command::new(program);
    #[cfg(target_os = "linux")]
    crate::linux::like_the_desktop(&mut command);
    let Ok(mut running) = command.arg(SELF_CHECK).stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::null()).spawn() else {
        return false;
    };
    let started = Instant::now();
    while running.try_wait().is_ok_and(|ended| ended.is_none()) {
        if started.elapsed() > Duration::from_secs(30) {
            let _ = running.kill();
        }
        std::thread::sleep(Duration::from_millis(50));
    }
    running.wait_with_output().is_ok_and(|o| o.status.success() && String::from_utf8_lossy(&o.stdout).trim() == version)
}

/// Puts a new program in place of the running one, once it has shown that it works
/// here. Windows lets a running program be renamed, but not overwritten. The new one
/// is used from the next start. Whatever goes wrong, the old one stays.
pub fn replace_program(program: &Path, bytes: &[u8], version: &str) -> Result<(), String> {
    let (new, old) = (beside(program, NEW), beside(program, OLD));
    let explain = |e: std::io::Error| format!("Couldn't replace {}: {e}", program.display());
    let _ = fs::remove_file(&old);
    fs::write(&new, bytes).map_err(explain)?;
    #[cfg(unix)]
    if let Ok(meta) = fs::metadata(program) {
        let _ = fs::set_permissions(&new, meta.permissions());
    }
    if !works(&new, version) {
        let _ = fs::remove_file(&new);
        return Err(format!("Version {version} didn't start on this computer, so you still have the old one."));
    }
    fs::rename(program, &old).map_err(explain)?;
    fs::rename(&new, program).map_err(|e| {
        let _ = fs::rename(&old, program);
        explain(e)
    })
}

/// Removes the previous version once it no longer runs.
pub fn tidy(program: &Path) {
    let _ = fs::remove_file(beside(program, OLD));
    let _ = fs::remove_file(beside(program, NEW));
}
