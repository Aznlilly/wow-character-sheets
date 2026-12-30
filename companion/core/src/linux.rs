//! Finds the game on Linux. It is the Windows game, so it lies inside a "prefix": a
//! folder that Wine or Proton shows to it as a Windows drive. Every launcher keeps
//! those somewhere else. Nothing here writes or starts anything.
use regex::Regex;
use std::collections::BTreeSet;
use std::ffi::OsStr;
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::LazyLock;

/// Where the game's installer puts it, or where people move it, on any drive.
const FOLDERS: [&str; 4] = ["Program Files (x86)/World of Warcraft", "Program Files/World of Warcraft", "World of Warcraft", "Games/World of Warcraft"];

/// Kinds of drives that answer right away. A network drive that is gone would hold up
/// the whole app.
const LOCAL: [&str; 9] = ["btrfs", "ext4", "xfs", "f2fs", "ntfs", "ntfs3", "fuseblk", "exfat", "vfat"];

/// How the launchers name a prefix in their settings, which are YAML or JSON.
static PREFIX: LazyLock<Regex> = LazyLock::new(|| {
    let names = "prefix|default-prefix|winePrefix|defaultWinePrefix|defaultWinePrefixDir";
    Regex::new(&format!(r#"(?m)(?:^|[\s"'{{,])(?:{names})["']?\s*:\s*(?:"([^"\n]+)"|'([^'\n]+)'|([^"'\s][^\n]*))"#)).expect("a fixed text")
});
static CUSTOM_BOTTLES: LazyLock<Regex> = LazyLock::new(|| Regex::new(r#"(?m)^custom_bottles_path:\s*["']?([^"'\n]+)"#).expect("a fixed text"));
static LIBRARY: LazyLock<Regex> = LazyLock::new(|| Regex::new(r#""path"\s+"([^"]+)""#).expect("a fixed text"));
static INSTALLED: LazyLock<Regex> =
    LazyLock::new(|| Regex::new(r#"(?i)\[Software\\\\(?:Wow6432Node\\\\)?Blizzard Entertainment\\\\World of Warcraft\][^\[]*?"InstallPath"="([a-z]):([^"]*)""#).expect("a fixed text"));

fn inside(folder: impl AsRef<Path>) -> Vec<PathBuf> {
    let mut all: Vec<PathBuf> = fs::read_dir(folder).into_iter().flatten().flatten().map(|f| f.path()).collect();
    all.sort();
    all
}

fn text(file: impl AsRef<Path>) -> String {
    fs::read(file).map(|bytes| String::from_utf8_lossy(&bytes).into_owned()).unwrap_or_default()
}

/// Windows doesn't mind how a name is capitalized, and Linux does. Takes the spelling
/// that is there, or the given one when there is none.
pub fn spelled(folder: &Path, name: &str) -> PathBuf {
    let exact = folder.join(name);
    if exact.exists() {
        return exact;
    }
    inside(folder).into_iter().find(|p| p.file_name().is_some_and(|n| n.eq_ignore_ascii_case(name))).unwrap_or(exact)
}

/// The data and settings folders of a launcher, installed normally or as a Flatpak.
fn homes(home: &Path, flatpak: &str) -> [PathBuf; 4] {
    let own = home.join(".var/app").join(flatpak);
    [home.join(".local/share"), home.join(".config"), own.join("data"), own.join("config")]
}

/// Prefixes named in a launcher's settings file.
fn named(file: impl AsRef<Path>, home: &Path) -> Vec<PathBuf> {
    let text = text(file);
    let paths = PREFIX.captures_iter(&text).filter_map(|c| c.get(1).or(c.get(2)).or(c.get(3))).map(|m| m.as_str().trim());
    paths.map(|p| p.strip_prefix("~/").map_or_else(|| PathBuf::from(p), |rest| home.join(rest))).filter(|p| p.is_absolute()).collect()
}

/// Every folder that could be a prefix, for each launcher.
fn possible_prefixes(home: &Path) -> Vec<PathBuf> {
    let mut found = Vec::new();

    for base in homes(home, "net.lutris.Lutris") {
        for file in inside(base.join("lutris/games")) {
            found.extend(named(file, home));
        }
    }
    // Lutris and umu put new ones here unless told otherwise.
    found.extend(inside(home.join("Games")));
    found.extend(inside(home.join("Games/umu")));

    let steam = [".local/share/Steam", ".steam/steam", ".steam/root", ".var/app/com.valvesoftware.Steam/.local/share/Steam", ".var/app/com.valvesoftware.Steam/data/Steam", "snap/steam/common/.local/share/Steam"];
    for root in steam.map(|s| home.join(s)) {
        let list = text(root.join("steamapps/libraryfolders.vdf"));
        let elsewhere = LIBRARY.captures_iter(&list).map(|c| PathBuf::from(&c[1]));
        for library in elsewhere.chain([root.clone()]) {
            found.extend(inside(library.join("steamapps/compatdata")));
        }
    }

    for base in homes(home, "com.usebottles.bottles") {
        found.extend(inside(base.join("bottles/bottles")));
        if let Some(custom) = CUSTOM_BOTTLES.captures(&text(base.join("bottles/data.yml"))) {
            found.extend(inside(custom[1].trim()));
        }
    }

    for base in homes(home, "io.github.Faugus.faugus-launcher") {
        for file in ["games.json", "config.json"] {
            found.extend(named(base.join("faugus-launcher").join(file), home));
        }
    }
    found.extend(inside(home.join("Faugus")));

    for base in homes(home, "com.heroicgameslauncher.hgl") {
        found.extend(named(base.join("heroic/config.json"), home));
        for file in inside(base.join("heroic/GamesConfig")) {
            found.extend(named(file, home));
        }
    }
    found.extend(inside(home.join("Games/Heroic/Prefixes")));
    found.extend(inside(home.join("Games/Heroic/Prefixes/default")));

    found.push(home.join(".wine"));
    for folder in [".local/share/wineprefixes", ".PlayOnLinux/wineprefix", ".cxoffice"] {
        found.extend(inside(home.join(folder)));
    }
    found
}

/// Proton keeps the prefix one folder further in.
fn prefix_at(folder: &Path) -> Option<PathBuf> {
    [folder.join("pfx"), folder.to_path_buf()].into_iter().find(|p| p.join("drive_c").is_dir())
}

fn drive(prefix: &Path, letter: &str) -> PathBuf {
    let link = prefix.join("dosdevices").join(format!("{}:", letter.to_lowercase()));
    if letter.eq_ignore_ascii_case("c") && !link.exists() { prefix.join("drive_c") } else { link }
}

/// The folders in one prefix where the game can be: first where its installer says it
/// is, then the usual ones on each drive.
fn games_in(prefix: &Path) -> Vec<PathBuf> {
    let mut found = Vec::new();
    for entry in INSTALLED.captures_iter(&text(prefix.join("system.reg"))) {
        let parts = entry[2].split('\\').filter(|part| !part.is_empty());
        found.push(parts.fold(drive(prefix, &entry[1]), |folder, part| spelled(&folder, part)));
    }
    let mut drives = vec![prefix.join("drive_c")];
    // The other drives lead out of the prefix. Z: is usually the whole computer.
    drives.extend(inside(prefix.join("dosdevices")).into_iter().filter(|d| d.file_name().is_some_and(|n| n.len() == 2 && n != "c:" && n != "z:")));
    for drive in drives {
        found.extend(FOLDERS.map(|f| drive.join(f)));
    }
    found
}

/// Drives of this computer, such as one that Windows is on.
fn mounted() -> Vec<PathBuf> {
    let list = text("/proc/self/mounts");
    let drives = list.lines().filter_map(|line| {
        let mut parts = line.split(' ').skip(1);
        let (place, kind) = (parts.next()?, parts.next()?);
        LOCAL.contains(&kind).then(|| PathBuf::from(place.replace("\\040", " ")))
    });
    drives.collect()
}

/// Folders to look for the game in, the likeliest first.
pub fn candidates(home: &Path, set: Option<PathBuf>) -> Vec<PathBuf> {
    let mut seen = BTreeSet::new();
    let mut found = Vec::new();
    for folder in set.into_iter().chain(possible_prefixes(home)) {
        let Some(prefix) = prefix_at(&folder) else { continue };
        // Launchers link to each other's folders.
        if seen.insert(fs::canonicalize(&prefix).unwrap_or_else(|_| prefix.clone())) {
            found.extend(games_in(&prefix));
        }
    }
    for drive in [home.to_path_buf()].into_iter().chain(mounted()) {
        found.extend(FOLDERS.map(|f| drive.join(f)));
    }
    found
}

/// Whether one of these programs, in small letters, is running. Wine shows a program
/// under its Windows path, and launchers under their own name with it behind.
pub fn running(programs: &[String]) -> bool {
    let Ok(list) = fs::read_dir("/proc") else { return true };
    let is_one = |path: &str| {
        let name = path.rsplit(['/', '\\']).next().unwrap_or(path).to_lowercase();
        programs.contains(&name)
    };
    list.flatten().filter(|p| p.file_name().to_string_lossy().bytes().all(|b| b.is_ascii_digit())).any(|process| {
        let line = fs::read(process.path().join("cmdline")).unwrap_or_default();
        line.split(|b| *b == 0).take(3).any(|part| is_one(&String::from_utf8_lossy(part)))
            || is_one(text(process.path().join("comm")).trim())
    })
}

pub fn is_program(name: &OsStr) -> bool {
    Path::new(name).extension().is_some_and(|e| e.eq_ignore_ascii_case("exe"))
}

/// Set for programs inside an AppImage, by the AppImage itself or its start script.
const APPIMAGE_ONLY: [&str; 9] = ["APPDIR", "APPIMAGE", "ARGV0", "OWD", "APPIMAGE_GTK_THEME", "GTK_THEME", "GDK_BACKEND", "PYTHONHOME", "LD_PRELOAD"];

/// Starts another program the way the desktop would. Inside an AppImage the environment
/// leads to the app's own libraries, which a browser or the next version can't use, and
/// which are gone once this app closes.
pub fn like_the_desktop(command: &mut std::process::Command) {
    let Some(folder) = std::env::var_os("APPDIR").and_then(|f| f.into_string().ok()).filter(|f| f.len() > 1) else { return };
    for name in APPIMAGE_ONLY {
        command.env_remove(name);
    }
    for (name, value) in std::env::vars_os() {
        let Some(value) = value.to_str().filter(|v| v.contains(&folder)) else { continue };
        match without_folder(value, &folder) {
            Some(rest) if !APPIMAGE_ONLY.iter().any(|n| name == *n) => command.env(name, rest),
            _ => command.env_remove(name),
        };
    }
}

/// A list of folders without those inside `folder`. Nothing when none are left.
pub fn without_folder(list: &str, folder: &str) -> Option<String> {
    let rest: Vec<&str> = list.split(':').filter(|part| !part.is_empty() && !part.contains(folder)).collect();
    (!rest.is_empty()).then(|| rest.join(":"))
}
