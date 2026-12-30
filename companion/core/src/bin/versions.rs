//! Keeps the version numbers honest. `build.ps1` runs `check` before a build and
//! `record` after it.
//!
//! The app, the addon and the sheets each have their own version. `versions.json`
//! remembers what each one looked like when it was last built. `check` compares, and
//! gives every part that changed a new version, so one number never stands for two
//! different things:
//! - app and addon: 0.9.0 becomes 0.10.0 when `CHANGELOG.md` lists something "New"
//!   for it under "Next", and 0.9.1 otherwise;
//! - sheets: 5 becomes 6, only when the tabs, columns or looks changed.
//!
//! A version that was already raised by hand is left as it is. The app comes with
//! the addon, but a new addon alone doesn't make a new app.
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use sheets_core::addon::{toc_without_version, version_number, Addon, TOC};
use sheets_core::google::update;
use sheets_core::model::Data;
use sheets_core::share::{tabs, Scope, Share, LAYOUT};
use sheets_core::visual::canvases;
use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

const RECORD: &str = "versions.json";
const CHANGELOG: &str = "CHANGELOG.md";
const ADDON: &str = "addon/CharacterSheets";
const CLOSE: &str = "ns.closeBefore = \"";
const NEXT: &str = "## Next";
const DATA: &str = "companion/core/tests/data/CharacterSheets.lua";

type Result<T> = std::result::Result<T, String>;

#[derive(Clone, PartialEq, Serialize, Deserialize)]
struct Built {
    version: String,
    content: String,
    /// The addon's files that a /reload doesn't pick up for sure.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    at_start: Option<String>,
}

struct Part {
    key: &'static str,
    name: &'static str,
    /// Where its version stands: the file, and the text around the number.
    places: &'static [(&'static str, &'static str, &'static str)],
    /// The files it's made of. Empty for sheets, which are compared by outcome.
    sources: &'static [&'static str],
}

const PARTS: [Part; 3] = [
    Part {
        key: "app",
        name: "App",
        places: &[("companion/app/tauri.conf.json", "  \"version\": \"", "\"")],
        sources: &[
            "companion/Cargo.toml", "companion/Cargo.lock", "companion/core/Cargo.toml", "companion/core/build.rs", "companion/core/src",
            "companion/app/Cargo.toml", "companion/app/build.rs", "companion/app/tauri.conf.json", "companion/app/tauri.linux.conf.json", "companion/app/capabilities",
            "companion/app/icons", "companion/app/src", "companion/app/ui",
        ],
    },
    Part {
        key: "addon",
        name: "Addon",
        places: &[("addon/CharacterSheets/CharacterSheets.toc", "## Version: ", ""), ("addon/CharacterSheets/Core.lua", "ns.version = \"", "\""), ("addon/CharacterSheets/Minimap.lua", "ns.lastFile = \"", "\"")],
        sources: &["addon/CharacterSheets"],
    },
    Part { key: "sheet", name: "Sheet", places: &[("companion/core/src/share.rs", "pub const LAYOUT: u32 = ", ";")], sources: &[] },
];

fn read(root: &Path, file: &str) -> Result<String> {
    fs::read_to_string(root.join(file)).map_err(|e| format!("Couldn't read {file}: {e}"))
}

fn write(root: &Path, file: &str, text: &str) -> Result<()> {
    fs::write(root.join(file), text).map_err(|e| format!("Couldn't write {file}: {e}"))
}

fn hash(bytes: &[u8]) -> String {
    Sha256::digest(bytes).iter().take(12).map(|b| format!("{b:02x}")).collect()
}

/// The version in one line, if this is the line that states it.
fn stated<'a>(line: &'a str, before: &str, after: &str) -> Option<&'a str> {
    let rest = line.trim_end().strip_prefix(before)?;
    if after.is_empty() { Some(rest.trim()) } else { rest.split_once(after).map(|(version, _)| version) }
}

impl Part {
    fn version(&self, root: &Path) -> Result<String> {
        let mut found: Option<String> = None;
        for (file, before, after) in self.places {
            let text = read(root, file)?;
            let version = text.lines().find_map(|l| stated(l, before, after)).filter(|v| version_number(v).is_some());
            let version = version.ok_or(format!("{file} doesn't state a version."))?;
            if found.as_ref().is_some_and(|f| f != version) {
                return Err(format!("{file} says version {version}, but another file says {}.", found.unwrap_or_default()));
            }
            found = Some(version.to_string());
        }
        found.ok_or("no version".into())
    }

    fn set_version(&self, root: &Path, old: &str, new: &str) -> Result<()> {
        for (file, before, after) in self.places {
            let text = read(root, file)?;
            let changed = text.replacen(&format!("{before}{old}{after}"), &format!("{before}{new}{after}"), 1);
            write(root, file, &changed)?;
        }
        Ok(())
    }

    fn content(&self, root: &Path) -> Result<String> {
        if self.sources.is_empty() {
            return sheet_content(root);
        }
        let mut files = Vec::new();
        for source in self.sources {
            collect(&root.join(source), &mut files)?;
        }
        let mut names: Vec<(String, PathBuf)> = files
            .into_iter()
            .map(|f| (f.strip_prefix(root).unwrap_or(&f).to_string_lossy().replace('\\', "/"), f))
            .filter(|(name, _)| !name.contains("/src/bin/"))
            .collect();
        names.sort();
        let mut sum = Sha256::new();
        for (name, path) in names {
            let bytes = fs::read(&path).map_err(|e| format!("Couldn't read {name}: {e}"))?;
            sum.update(name.as_bytes());
            sum.update(match String::from_utf8(bytes) {
                Ok(text) => without_versions(&name, &text).into_bytes(),
                Err(other) => other.into_bytes(),
            });
        }
        Ok(hash(&sum.finalize()))
    }
}

/// Which files the addon has, its pictures and fonts, and its .toc: the same things
/// that `locate::needs_close` compares.
fn at_start(root: &Path) -> Result<String> {
    let mut files = Vec::new();
    collect(&root.join(ADDON), &mut files)?;
    files.sort();
    let mut sum = Sha256::new();
    for path in files.iter().filter(|f| f.extension().is_none_or(|e| e != "txt")) {
                sum.update(path.strip_prefix(root).unwrap_or(path).to_string_lossy().replace('\\', "/"));
        if path.extension().is_none_or(|e| e != "lua") {
            let bytes = fs::read(path).map_err(|e| format!("Couldn't read {}: {e}", path.display()))?;
            sum.update(if path.ends_with(TOC) { toc_without_version(&bytes).join("\n").into_bytes() } else { bytes });
        }
    }
    Ok(hash(&sum.finalize()))
}

/// Tells the addon whether whoever has an older version must close the game for it.
fn mark_close(root: &Path, record: &BTreeMap<String, Built>) -> Result<()> {
    let addon = &PARTS[1];
    let Some(before) = record.get(addon.key).and_then(|last| last.at_start.as_ref()) else { return Ok(()) };
    let close = *before != at_start(root)?;
    let version = addon.version(root)?;
    let (file, text) = (addon.places[1].0, read(root, addon.places[1].0)?);
    let stated = text.lines().find_map(|l| stated(l, CLOSE, "\"")).ok_or(format!("{file} doesn't state {CLOSE}"))?;
    if close && stated != version {
        write(root, file, &text.replacen(&format!("{CLOSE}{stated}\""), &format!("{CLOSE}{version}\""), 1))?;
    }
    if version != record[addon.key].version {
        println!("         This addon needs {}.", if close { "the game closed: it has new files, pictures or fonts" } else { "only a /reload" });
    }
    Ok(())
}

/// Line endings differ between computers, and a new version alone is no change.
fn without_versions(name: &str, text: &str) -> String {
    let places: Vec<_> = PARTS.iter().flat_map(|p| p.places).filter(|(file, ..)| *file == name).collect();
    text.lines().filter(|l| !places.iter().any(|(_, before, after)| stated(l, before, after).is_some())).map(|l| format!("{}\n", l.trim_end_matches('\r'))).collect()
}

fn collect(path: &Path, files: &mut Vec<PathBuf>) -> Result<()> {
    if !path.is_dir() {
        files.push(path.to_path_buf());
        return Ok(());
    }
    let entries = fs::read_dir(path).map_err(|e| format!("Couldn't read {}: {e}", path.display()))?;
    for entry in entries.flatten() {
        // Windows and macOS leave their own files in folders.
        if !entry.file_name().to_string_lossy().starts_with('.') && !["Thumbs.db", "desktop.ini"].iter().any(|n| entry.file_name() == *n) {
            collect(&entry.path(), files)?;
        }
    }
    Ok(())
}

/// Everything sent to Google for the same made-up characters. Changing those
/// characters looks like a new layout too.
fn sheet_content(root: &Path) -> Result<String> {
    let mut data = Data::from_lua(read(root, DATA)?.replace("\r\n", "\n").as_bytes())?;
    for (at, character) in data.characters.iter_mut().enumerate() {
        character.account = format!("{}", at % 2);
    }
    let names: BTreeMap<String, String> = [("0", "One"), ("1", "Two")].map(|(id, name)| (id.to_string(), name.to_string())).into();
    let share = Share {
        scope: Scope::All, gear: true, bags: true, bank: true, mail: true, professions: true, recipes: true, gold: true, account_names: true,
        progress: true, talents: true, reputation: true, legacy: true, challenges: true, history: true, experience: true,
        ..Default::default()
    };
    let (tabs, canvases) = (tabs(&data, &share, &names), canvases(&data, &share, &names));
    let sent = update(&serde_json::Value::Null, &tabs, &canvases);
    let numbered = [format!("sheet version {LAYOUT}"), format!("Number({LAYOUT}.0)]")];
    let all = format!("{tabs:?}{sent:?}").replace(&numbered[0], "sheet version").replace(&numbered[1], "Number]");
    Ok(hash(all.as_bytes()))
}

/// The notes for one part under "Next".
fn notes(changelog: &str, name: &str) -> Vec<String> {
    let next = changelog.lines().skip_while(|l| l.trim_end() != NEXT).skip(1).take_while(|l| !l.starts_with("## "));
    let own = next.skip_while(|l| l.trim_end() != format!("### {name}")).skip(1).take_while(|l| !l.starts_with("### "));
    own.filter(|l| l.starts_with("- ")).map(|l| l.trim_end().to_string()).collect()
}

fn next_version(old: &str, sheet: bool, notes: &[String]) -> String {
    let [major, minor, patch] = version_number(old).unwrap_or_default();
    match () {
        _ if sheet => format!("{}", major + 1),
        _ if notes.iter().any(|n| n.starts_with("- New")) => format!("{major}.{}.0", minor + 1),
        _ => format!("{major}.{minor}.{}", patch + 1),
    }
}

fn recorded(root: &Path) -> Result<BTreeMap<String, Built>> {
    if !root.join(RECORD).exists() {
        return Ok(BTreeMap::new());
    }
    serde_json::from_str(&read(root, RECORD)?).map_err(|e| format!("{RECORD} isn't readable: {e}"))
}

fn check(root: &Path) -> Result<()> {
    let record = recorded(root)?;
    let changelog = read(root, CHANGELOG)?;
    // Checked first, so that a problem leaves every file as it was.
    let mut raise = Vec::new();
    for part in &PARTS {
        let (version, content) = (part.version(root)?, part.content(root)?);
        let Some(last) = record.get(part.key) else {
            println!("  {:<6} {version}", part.name);
            continue;
        };
        let (now, then) = (version_number(&version), version_number(&last.version));
        if now < then {
            return Err(format!("{} went back from {} to {version}. Versions only go up.", part.name, last.version));
        } else if now > then {
            println!("  {:<6} {} -> {version}", part.name, last.version);
        } else if content == last.content {
            println!("  {:<6} {version} (no changes)", part.name);
        } else {
            let notes = notes(&changelog, part.name);
            let new = next_version(&version, part.sources.is_empty(), &notes);
            println!("  {:<6} {version} -> {new}{}", part.name, if notes.is_empty() { "  (nothing about it in CHANGELOG.md)" } else { "" });
            raise.push((part, version, new));
        }
    }
    for (part, old, new) in raise {
        part.set_version(root, &old, &new)?;
    }
    mark_close(root, &record)
}

/// Moves the notes of a finished version out of "Next".
fn release_notes(changelog: &str, name: &str, version: &str, date: &str) -> String {
    let taken = notes(changelog, name);
    let mut lines: Vec<&str> = Vec::new();
    let (mut next, mut own) = (false, false);
    for line in changelog.lines() {
        if line.starts_with("## ") {
            (next, own) = (line.trim_end() == NEXT, false);
        } else if line.starts_with("### ") {
            own = next && line.trim_end() == format!("### {name}");
        }
        if !(own && line.starts_with("- ")) {
            lines.push(line.trim_end());
        }
    }
    let mut done = vec![format!("## {name} {version} ({date})"), String::new()];
    if taken.is_empty() { done.push("- Small changes.".into()) } else { done.extend(taken) }
    done.push(String::new());
    // Right below "Next", so the newest comes first.
    let start = lines.iter().position(|l| *l == NEXT).map_or(0, |at| at + 1);
    let at = lines[start..].iter().position(|l| l.starts_with("## ")).map_or(lines.len(), |n| start + n);
    let mut all: Vec<String> = lines[..at].iter().map(|l| l.to_string()).collect();
    if all.last().is_some_and(|l| !l.is_empty()) {
        all.push(String::new());
    }
    all.extend(done);
    all.extend(lines[at..].iter().map(|l| l.to_string()));
    while all.last().is_some_and(|l| l.is_empty()) {
        all.pop();
    }
    all.join("\n") + "\n"
}

fn record(root: &Path, date: &str) -> Result<()> {
    let mut record = recorded(root)?;
    let before = record.clone();
    let mut changelog = read(root, CHANGELOG)?;
    for part in &PARTS {
        let at_start = if part.key == "addon" { Some(at_start(root)?) } else { None };
        let built = Built { version: part.version(root)?, content: part.content(root)?, at_start };
        let last = record.get(part.key);
        if last.is_some_and(|l| l.version == built.version && l.content != built.content) {
            return Err(format!("{} changed while it was being built. Build again.", part.name));
        }
        if last.is_none_or(|l| l.version != built.version) {
            changelog = release_notes(&changelog, part.name, &built.version, date);
        }
        record.insert(part.key.into(), built);
    }
    if record != before {
        write(root, CHANGELOG, &changelog)?;
        write(root, RECORD, &(serde_json::to_string_pretty(&record).map_err(|e| e.to_string())? + "\n"))?;
    }
    Ok(())
}

/// What changed in a part's current version, for its release.
fn finished_notes(root: &Path, key: &str) -> Result<String> {
    let part = PARTS.iter().find(|p| p.key == key).ok_or("There is no such part.")?;
    let title = format!("## {} {} (", part.name, part.version(root)?);
    let changelog = read(root, CHANGELOG)?;
    let own = changelog.lines().skip_while(|l| !l.starts_with(&title)).skip(1).take_while(|l| !l.starts_with("## "));
    let text = own.collect::<Vec<_>>().join("\n").trim().to_string();
    if text.is_empty() { Err(format!("{CHANGELOG} says nothing about {} {}.", part.name, part.version(root)?)) } else { Ok(text) }
}

fn main() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let args: Vec<String> = std::env::args().skip(1).collect();
    let result = match args.iter().map(String::as_str).collect::<Vec<_>>()[..] {
        ["check"] => check(&root),
        ["record", date] => record(&root, date),
        ["package", file] => fs::write(file, Addon::built_in().package()).map_err(|e| format!("Couldn't write {file}: {e}")),
        ["notes", part] => finished_notes(&root, part).map(|notes| println!("{notes}")),
        _ => Err("Use: versions check, versions record 2026-12-31, versions package FILE, or versions notes app".into()),
    };
    if let Err(problem) = result {
        eprintln!("{problem}");
        std::process::exit(1);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A copy of the project's own files, small enough to change at will.
    fn project(name: &str) -> PathBuf {
        let from = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
        let root = std::env::temp_dir().join(format!("versions-{name}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&root);
        let mut files = Vec::new();
        for source in PARTS.iter().flat_map(|p| p.sources) {
            collect(&from.join(source), &mut files).unwrap();
        }
        files.push(from.join(DATA));
        for file in files {
            let to = root.join(file.strip_prefix(&from).unwrap());
            fs::create_dir_all(to.parent().unwrap()).unwrap();
            fs::copy(file, to).unwrap();
        }
        write(&root, CHANGELOG, "# What changed\n\n## Next\n\n### App\n\n### Addon\n\n### Sheet\n").unwrap();
        record(&root, "2026-01-01").unwrap();
        root
    }

    fn change(root: &Path, file: &str, from: &str, to: &str) {
        let text = read(root, file).unwrap();
        assert!(text.contains(from), "{file}");
        write(root, file, &text.replacen(from, to, 1)).unwrap();
    }

    fn versions(root: &Path) -> Vec<[u32; 3]> {
        PARTS.iter().map(|p| version_number(&p.version(root).unwrap()).unwrap()).collect()
    }

    const LUA: &str = "addon/CharacterSheets/Data.lua";

    #[test]
    fn only_what_changed_gets_a_new_version_and_only_once() {
        let root = project("once");
        let start = versions(&root);
        check(&root).unwrap();
        assert_eq!(versions(&root), start, "nothing changed");

        // Another computer's line endings are no change.
        let text = read(&root, LUA).unwrap().replace('\n', "\r\n");
        write(&root, LUA, &text).unwrap();
        check(&root).unwrap();
        assert_eq!(versions(&root), start);

        write(&root, LUA, &(text + "-- a fix\n")).unwrap();
        check(&root).unwrap();
        check(&root).unwrap();
        let [app, addon, sheet] = start[..] else { panic!() };
        let fixed = [addon[0], addon[1], addon[2] + 1];
        assert_eq!(versions(&root), [app, fixed, sheet], "one step for the addon alone, also after a build that failed");
        record(&root, "2026-01-02").unwrap();
        check(&root).unwrap();
        assert_eq!(versions(&root), [app, fixed, sheet]);
        fs::remove_dir_all(root).unwrap();
    }

    #[test]
    fn something_new_is_a_bigger_step_and_moves_to_its_own_notes() {
        let root = project("new");
        let app = versions(&root)[0];
        change(&root, CHANGELOG, "### App\n", "### App\n- New: a thing.\n- Fix: another.\n");
        change(&root, "companion/app/ui/main.js", "use strict", "use  strict");
        check(&root).unwrap();
        assert_eq!(versions(&root)[0], [app[0], app[1] + 1, 0]);
        record(&root, "2026-01-02").unwrap();
        let log = read(&root, CHANGELOG).unwrap();
        let title = format!("## App {}.{}.0 (2026-01-02)\n\n- New: a thing.\n- Fix: another.\n", app[0], app[1] + 1);
        assert!(log.contains(&title), "{log}");
        assert!(notes(&log, "App").is_empty());
        assert_eq!(finished_notes(&root, "app").unwrap(), "- New: a thing.\n- Fix: another.");
        assert!(log.find(NEXT) < log.find(&title) && log.find(&title) < log.find("(2026-01-01)"));
        fs::remove_dir_all(root).unwrap();
    }

    #[test]
    fn the_addon_knows_which_updates_need_the_game_closed() {
        let root = project("close");
        let core = "addon/CharacterSheets/Core.lua";
        let says = |root: &Path| read(root, core).unwrap().lines().find_map(|l| stated(l, CLOSE, "\"").map(String::from)).unwrap();
        let before = says(&root);
        change(&root, LUA, "local", "local ");
        check(&root).unwrap();
        assert_eq!(says(&root), before, "changed code only needs a /reload");
        record(&root, "2026-01-02").unwrap();
        for (file, date) in [("addon/CharacterSheets/New.lua", "2026-01-03"), ("addon/CharacterSheets/Media/logo.tga", "2026-01-04")] {
            write(&root, file, "new").unwrap();
            check(&root).unwrap();
            check(&root).unwrap();
            assert_eq!(says(&root), PARTS[1].version(&root).unwrap(), "{file}");
            record(&root, date).unwrap();
            check(&root).unwrap();
        }
        let last = says(&root);
        change(&root, LUA, "local", "local ");
        check(&root).unwrap();
        assert!(says(&root) == last && PARTS[1].version(&root).unwrap() != last, "it stays with the version that needed it");
        fs::remove_dir_all(root).unwrap();
    }

    #[test]
    fn versions_never_go_back_or_disagree() {
        let root = project("back");
        let addon = PARTS[1].version(&root).unwrap();
        change(&root, "addon/CharacterSheets/Core.lua", &addon, "99.0.0");
        assert!(check(&root).unwrap_err().contains("another file"));
        PARTS[1].set_version(&root, "99.0.0", &addon).unwrap();
        PARTS[1].set_version(&root, &addon, "0.0.1").unwrap();
        assert!(check(&root).unwrap_err().contains("only go up"));
        fs::remove_dir_all(root).unwrap();
    }

    #[test]
    fn a_change_during_the_build_is_noticed() {
        let root = project("during");
        change(&root, LUA, "local", "local ");
        assert!(record(&root, "2026-01-02").unwrap_err().contains("Build again"));
        fs::remove_dir_all(root).unwrap();
    }

    #[test]
    fn a_different_sheet_is_a_different_layout() {
        let root = project("sheet");
        let start = versions(&root)[2];
        let mut record = recorded(&root).unwrap();
        record.get_mut("sheet").unwrap().content = "other".into();
        write(&root, RECORD, &serde_json::to_string(&record).unwrap()).unwrap();
        check(&root).unwrap();
        assert_eq!(versions(&root)[2], [start[0] + 1, 0, 0]);
        fs::remove_dir_all(root).unwrap();
    }
}
