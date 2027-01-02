//! Finds the game, installs the addon and reads its saved files.
use crate::addon::{changed_in, is_newer, toc_version, toc_without_version, Addon, TOC};
#[cfg(target_os = "linux")]
use crate::linux;
use crate::model::Data;
use serde::Serialize;
use std::collections::BTreeSet;
use std::fs;
use std::path::{Path, PathBuf};
use std::time::SystemTime;

const FLAVOR: &str = "_forever_";
const SAVED_FILE: &str = "CharacterSheets.lua";

/// Holds one picture for each character. Not part of the addon itself.
const FIGURES: &str = "Figures";

/// Accepts any folder a person might reasonably pick (the main WoW folder, the
/// Forever folder, or something inside it) and returns the Forever folder.
pub fn forever_folder(picked: &Path) -> Option<PathBuf> {
    if picked.join(FLAVOR).is_dir() {
        return Some(picked.join(FLAVOR));
    }
    if let Some(inside) = picked.ancestors().find(|p| p.file_name().is_some_and(|n| n.eq_ignore_ascii_case(FLAVOR))) {
        return Some(inside.to_path_buf());
    }
    // A sibling version, such as "_retail_".
    let sibling = picked.parent()?.join(FLAVOR);
    sibling.is_dir().then_some(sibling)
}

#[cfg(not(target_os = "linux"))]
pub fn find_game() -> Option<PathBuf> {
    candidates().iter().find_map(|p| forever_folder(p))
}

#[cfg(target_os = "linux")]
pub fn find_game() -> Option<PathBuf> {
    let home = PathBuf::from(std::env::var_os("HOME")?);
    find_game_from(&home, std::env::var_os("WINEPREFIX").map(PathBuf::from))
}

/// The game someone with this home folder plays. People who tried several launchers
/// have several, so it's the one that was played last. A folder without the program
/// is only a copy of the settings.
#[cfg(target_os = "linux")]
pub fn find_game_from(home: &Path, prefix: Option<PathBuf>) -> Option<PathBuf> {
    let programs = |game: &Path| fs::read_dir(game).into_iter().flatten().flatten().any(|f| linux::is_program(&f.file_name()));
    let mut games: Vec<PathBuf> = Vec::new();
    for game in linux::candidates(home, prefix).iter().filter_map(|p| forever_folder(p)) {
        // Without the links, which launchers change.
        let game = fs::canonicalize(&game).unwrap_or(game);
        if programs(&game) && !games.contains(&game) {
            games.push(game);
        }
    }
    let played = |game: &PathBuf| {
        let settings = fs::metadata(child(game, &["WTF", "Config.wtf"])).and_then(|m| m.modified()).ok();
        saved_files(game).into_iter().filter_map(|f| f.modified).chain(settings).max()
    };
    // The first of equals, which `max_by_key` wouldn't give.
    games.into_iter().rev().max_by_key(played)
}

/// A folder or file in the game's folder. Linux minds capitals and the game doesn't, so
/// this takes the spelling that is there.
fn child(game: &Path, names: &[&str]) -> PathBuf {
    #[cfg(target_os = "linux")]
    return names.iter().fold(game.to_path_buf(), |folder, name| linux::spelled(&folder, name));
    #[cfg(not(target_os = "linux"))]
    names.iter().fold(game.to_path_buf(), |folder, name| folder.join(name))
}

#[cfg(windows)]
fn candidates() -> Vec<PathBuf> {
    use winreg::{enums::HKEY_LOCAL_MACHINE, RegKey};
    let mut found = Vec::new();
    for key in [
        r"SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft",
        r"SOFTWARE\Blizzard Entertainment\World of Warcraft",
    ] {
        if let Ok(key) = RegKey::predef(HKEY_LOCAL_MACHINE).open_subkey(key) {
            if let Ok(path) = key.get_value::<String, _>("InstallPath") {
                found.push(PathBuf::from(path));
            }
        }
    }
    for drive in 'C'..='Z' {
        for folder in [
            r"Program Files (x86)\World of Warcraft",
            r"Program Files\World of Warcraft",
            r"World of Warcraft",
            r"Games\World of Warcraft",
        ] {
            found.push(PathBuf::from(format!(r"{drive}:\{folder}")));
        }
    }
    found
}

#[cfg(not(any(windows, target_os = "linux")))]
fn candidates() -> Vec<PathBuf> {
    vec![PathBuf::from("/Applications/World of Warcraft")]
}

#[derive(Debug, Clone, Copy, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub enum AddonState {
    Missing,
    /// Files are missing or empty: something stopped halfway, or deleted them.
    Damaged,
    /// An older version, or this one with other contents in some files.
    Outdated,
    Installed,
    /// Newer than what this app has, so the app leaves it alone.
    Newer,
}

fn addon_folder(game: &Path) -> PathBuf {
    child(game, &["Interface", "AddOns", "CharacterSheets"])
}

/// The version of the addon in the game's folder.
pub fn addon_version(game: &Path) -> Option<String> {
    toc_version(&fs::read_to_string(addon_folder(game).join(TOC)).ok()?)
}

pub fn addon_state(game: &Path, addon: &Addon) -> AddonState {
    let folder = addon_folder(game);
    let lost = |name: &str| fs::metadata(folder.join(name)).map_or(true, |m| m.len() == 0);
    if lost(TOC) {
        // Pictures and the app's own file can stay behind when someone removes it.
        let left = addon.files.keys().any(|name| !lost(name));
        return if left { AddonState::Damaged } else { AddonState::Missing };
    }
    let same = addon
        .files
        .iter()
        .all(|(name, content)| fs::read(folder.join(name)).is_ok_and(|on_disk| on_disk == *content));
    if same {
        AddonState::Installed
    } else if addon_version(game).is_some_and(|v| is_newer(&v, &addon.version)) {
        AddonState::Newer
    } else if addon_version(game).is_none_or(|v| v == addon.version) && addon.files.keys().any(|name| lost(name)) {
        AddonState::Damaged
    } else {
        AddonState::Outdated
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub enum Kept {
    /// Nothing to do, or nothing that should happen without asking.
    AsIs,
    Installed,
    /// It went in while the game runs, which loads it on the next /reload.
    NeedsReload,
    /// Only its number is new, so there is nothing to load.
    Renumbered,
    /// Goes in once the game is closed.
    Waiting,
}

/// Whether the game was installed anew: it's there, and none of the accounts that played
/// have a folder in it. Removing an addon, or its data, leaves those folders.
pub fn started_over<'a>(game: &Path, accounts: impl IntoIterator<Item = &'a str>) -> bool {
    let folder = child(game, &["WTF", "Account"]);
    let mut accounts = accounts.into_iter().peekable();
    game.is_dir() && accounts.peek().is_some() && accounts.all(|id| !folder.join(id).is_dir())
}

/// Puts the addon in the game, and keeps it whole and up to date. `placed` remembers
/// that it was there: if it's gone after that, someone removed it, and it stays away
/// until they ask. Files someone changed stay as well, until the next version.
pub fn keep_addon(game: &Path, addon: &Addon, placed: &mut bool) -> Result<Kept, String> {
    let state = addon_state(game, addon);
    let due = match state {
        AddonState::Missing => !*placed,
        AddonState::Damaged => true,
        AddonState::Outdated => addon_version(game).is_none_or(|v| is_newer(&addon.version, &v)),
        AddonState::Installed | AddonState::Newer => false,
    };
    if state != AddonState::Missing {
        *placed = true;
    }
    if !due {
        return Ok(Kept::AsIs);
    }
    // An addon that wasn't there when the game started isn't loaded at all.
    let running = state != AddonState::Missing && game_running(game);
    if running && needs_close(game, addon) {
        return Ok(Kept::Waiting);
    }
    let renumbered = only_renumbers(game, addon);
    install_addon(game, addon)?;
    *placed = true;
    Ok(if renumbered { Kept::Renumbered } else if running { Kept::NeedsReload } else { Kept::Installed })
}

/// Whether nothing in the addon changed since the one that is installed.
pub fn only_renumbers(game: &Path, addon: &Addon) -> bool {
    addon_state(game, addon) == AddonState::Outdated && addon_version(game).is_some_and(|has| is_newer(&addon.version, &has) && !is_newer(&addon.changed(), &has))
}

/// Whether a running game can't take this version in with a /reload. That is sure to
/// work for changed code only. New files, pictures and fonts are looked up when the
/// game starts, and so is most of the .toc.
pub fn needs_close(game: &Path, addon: &Addon) -> bool {
    let folder = addon_folder(game);
    addon.files.iter().any(|(name, content)| match fs::read(folder.join(name)) {
        Err(_) => true,
        Ok(old) if old.is_empty() => true,
        Ok(old) if name == TOC => toc_without_version(&old) != toc_without_version(content),
        Ok(old) => old != *content && !name.ends_with(".lua") && !name.ends_with(".txt"),
    })
}

pub fn install_addon(game: &Path, addon: &Addon) -> Result<(), String> {
    if addon_state(game, addon) == AddonState::Newer {
        return Err("The game has a newer addon than this app. Update the app instead.".into());
    }
    let folder = addon_folder(game);
    let new = |name: &str| folder.join(format!("{name}.new"));
    let changed: Vec<&String> = addon.replace_order().into_iter().filter(|name| !fs::read(folder.join(name)).is_ok_and(|old| old == addon.files[*name])).collect();
    let write = || -> std::io::Result<()> {
        // Everything is written next to the old files first. Changing over then takes
        // a moment, and a full drive leaves the old addon as it was.
        for name in &changed {
            let path = new(name);
            fs::create_dir_all(path.parent().unwrap_or(&folder))?;
            fs::write(path, &addon.files[*name])?;
        }
        changed.iter().try_for_each(|name| change_over(&new(name), &folder.join(name)))
    };
    let written = write();
    if written.is_err() {
        changed.iter().for_each(|name| drop(fs::remove_file(new(name))));
    }
    written.map_err(|e| match e.kind() {
        std::io::ErrorKind::PermissionDenied if cfg!(target_os = "linux") => format!("The app isn't allowed to write to {}. The folder may belong to another user, or be on a drive that is read-only.", folder.display()),
        std::io::ErrorKind::PermissionDenied => format!("Windows doesn't let the app write to {}. Close the game and try again. If that doesn't help, start this app once with \"Run as administrator\".", folder.display()),
        std::io::ErrorKind::StorageFull => "There is no room left on the game's drive for the addon.".into(),
        _ => format!("Couldn't copy the addon to {}: {e}", folder.display()),
    })
}

/// The game may be reading the old file at this moment, so it gets a few tries.
fn change_over(new: &Path, old: &Path) -> std::io::Result<()> {
    for _ in 0..20 {
        if fs::rename(new, old).is_ok() {
            return Ok(());
        }
        std::thread::sleep(std::time::Duration::from_millis(25));
    }
    fs::rename(new, old)
}

/// Whether the running game has loaded the addon that is installed, as far as the
/// saved files tell.
#[derive(Debug, Clone, Copy, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub enum NextStep {
    /// Nothing was saved since it went in.
    Load,
    /// The game saved with the version before, and loaded this one right after.
    Save,
}

/// What is left to do after an update, or nothing once the game saved with it.
/// `saved_by` is the version that wrote the newest saved file, at `saved_at`.
pub fn next_step(game: &Path, saved_by: Option<&str>, saved_at: Option<SystemTime>) -> Option<NextStep> {
    let toc = addon_folder(game).join(TOC);
    let core = fs::read_to_string(addon_folder(game).join("Core.lua")).unwrap_or_default();
    if !is_newer(&changed_in(&core).or_else(|| addon_version(game))?, saved_by?) {
        return None;
    }
    let went_in = fs::metadata(toc).ok()?.modified().ok()?;
    Some(if saved_at? > went_in { NextStep::Save } else { NextStep::Load })
}

/// Whether a program from the game's folder is running. When that can't be told,
/// the answer is yes.
#[cfg(windows)]
pub fn game_running(game: &Path) -> bool {
    use std::os::windows::process::CommandExt;
    const NO_WINDOW: u32 = 0x0800_0000;
    let Ok(list) = std::process::Command::new("tasklist").args(["/FO", "CSV", "/NH"]).creation_flags(NO_WINDOW).output() else {
        return true;
    };
    let running = String::from_utf8_lossy(&list.stdout).to_lowercase();
    let files = fs::read_dir(game).into_iter().flatten().flatten();
    let mut programs = files.map(|f| f.file_name().to_string_lossy().to_lowercase()).filter(|name| name.ends_with(".exe"));
    !list.status.success() || programs.any(|name| running.contains(&format!("\"{name}\"")))
}

/// A file called "running" stands for the game where there is none.
#[cfg(target_os = "linux")]
pub fn game_running(game: &Path) -> bool {
    let files = fs::read_dir(game).into_iter().flatten().flatten().map(|f| f.file_name());
    let programs: Vec<String> = files.filter(|name| linux::is_program(name)).map(|name| name.to_string_lossy().to_lowercase()).collect();
    game.join("running").exists() || (!programs.is_empty() && linux::running(&programs))
}

/// For trying the app out where there is no game.
#[cfg(not(any(windows, target_os = "linux")))]
pub fn game_running(game: &Path) -> bool {
    game.join("running").exists()
}

/// Puts the file from `handoff` into the addon's folder. The game reads it at
/// login and on /reload. Does nothing while the addon isn't installed.
pub fn write_shared(game: &Path, text: &str) -> std::io::Result<()> {
    let folder = addon_folder(game);
    if !folder.join(TOC).exists() {
        return Ok(());
    }
    let temporary = folder.join("Shared.tmp");
    fs::write(&temporary, text)?;
    fs::rename(temporary, folder.join("Shared.lua"))
}

/// Whole-body pictures the app made for the game, by file name without ending.
pub fn figures(game: &Path) -> BTreeSet<String> {
    let files = fs::read_dir(addon_folder(game).join(FIGURES)).into_iter().flatten().flatten();
    files.filter_map(|f| f.file_name().to_str()?.strip_suffix(".tga").map(String::from)).collect()
}

/// The game finds a new picture the next time it starts.
pub fn write_figure(game: &Path, name: &str, tga: &[u8]) -> std::io::Result<()> {
    let folder = addon_folder(game);
    if !folder.join(TOC).exists() {
        return Ok(());
    }
    fs::create_dir_all(folder.join(FIGURES))?;
    let temporary = folder.join(FIGURES).join(format!("{name}.tmp"));
    fs::write(&temporary, tga)?;
    fs::rename(temporary, folder.join(FIGURES).join(format!("{name}.tga")))
}

pub fn remove_figure(game: &Path, name: &str) -> std::io::Result<()> {
    fs::remove_file(addon_folder(game).join(FIGURES).join(format!("{name}.tga")))
}

/// The addon's saved file in one WoW account's folder.
#[derive(Debug, Clone, PartialEq)]
pub struct SavedFile {
    /// The folder's name, which can be the person's login name. Never publish it.
    pub account: String,
    pub path: PathBuf,
    pub modified: Option<SystemTime>,
    pub size: u64,
}

/// The saved file of every WoW account on this computer. Comparing two results
/// tells whether the game has written new data in between.
pub fn saved_files(game: &Path) -> Vec<SavedFile> {
    let Ok(accounts) = fs::read_dir(child(game, &["WTF", "Account"])) else {
        return Vec::new();
    };
    let mut files: Vec<SavedFile> = accounts
        .flatten()
        .filter_map(|folder| {
            let path = child(&folder.path(), &["SavedVariables", SAVED_FILE]);
            let meta = fs::metadata(&path).ok().filter(|m| m.is_file())?;
            Some(SavedFile {
                account: folder.file_name().to_string_lossy().into_owned(),
                path,
                modified: meta.modified().ok(),
                size: meta.len(),
            })
        })
        .collect();
    files.sort_by(|a, b| a.account.cmp(&b.account));
    files
}

pub fn load(file: &SavedFile) -> Result<Data, String> {
    let explain = |e: String| format!("Couldn't read {}: {e}", file.path.display());
    let source = fs::read(&file.path).map_err(|e| explain(e.to_string()))?;
    let mut data = Data::from_lua(&source).map_err(explain)?;
    for character in &mut data.characters {
        character.account = file.account.clone();
    }
    Ok(data)
}
