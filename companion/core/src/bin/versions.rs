//! Keeps the version number honest. `build.ps1`, `build.sh` and `release.sh` run `check`
//! before a build and `record` after it.
//!
//! The app, the addon, the sheets and the website share one version. `versions.json`
//! remembers what each part looked like when it was last built. When any of them
//! changed, `check` gives all of them the next version, so one number never stands for
//! two different things: 0.9.0 becomes 0.10.0 when `CHANGELOG.md` lists something "New"
//! under "Next", and 0.9.1 otherwise. A version that was already raised by hand is left
//! as it is.
//!
//! Two more numbers follow by themselves. The addon states the last version that really
//! changed it, so a release without a new addon asks nobody to /reload. And sheets have
//! a layout number that only the app reads: it goes up when the tabs, columns or looks
//! changed.
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use sheets_core::addon::{toc_without_version, version_number, Addon, TOC};
use sheets_core::google::update;
use sheets_core::model::Data;
use sheets_core::share::{tabs, Scope, Share, LAYOUT, VERSION};
use sheets_core::visual::canvases;
use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

const RECORD: &str = "versions.json";
const CHANGELOG: &str = "CHANGELOG.md";
const ADDON: &str = "addon/CharacterSheets";
const NEXT: &str = "## Next";
const DATA: &str = "companion/core/tests/data/CharacterSheets.lua";

type Result<T> = std::result::Result<T, String>;

#[derive(Clone, PartialEq, Serialize, Deserialize)]
struct Record {
    version: String,
    /// The number that sheets state for the app.
    layout: u32,
    parts: BTreeMap<String, Built>,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
struct Built {
    content: String,
    /// The addon's files that a /reload doesn't pick up for sure.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    at_start: Option<String>,
}

/// Where a number stands: the file, and the text around it.
type Place = (&'static str, &'static str, &'static str);

const CORE: &str = "addon/CharacterSheets/Core.lua";
const SHARE: &str = "companion/core/src/share.rs";
/// The version, wherever it's stated.
const VERSIONS: [Place; 7] = [
    ("companion/app/tauri.conf.json", "  \"version\": \"", "\""),
    ("addon/CharacterSheets/CharacterSheets.toc", "## Version: ", ""),
    (CORE, "ns.version = \"", "\""),
    ("addon/CharacterSheets/Minimap.lua", "ns.lastFile = \"", "\""),
    (SHARE, "pub const VERSION: &str = \"", "\""),
    ("site/index.html", "<p class=\"small dim\">Version ", " "),
    ("site/demo/world.js", "const VERSION = \"", "\""),
];
/// The last version that changed the addon.
const CHANGED: Place = (CORE, "ns.changed = \"", "\"");
/// Whoever has an older version than this one must close the game for the update.
const CLOSE: Place = (CORE, "ns.closeBefore = \"", "\"");
const SHEET_LAYOUT: Place = (SHARE, "pub const LAYOUT: u32 = ", ";");

struct Part {
    key: &'static str,
    name: &'static str,
    /// The files it's made of. Empty for sheets, which are compared by outcome.
    sources: &'static [&'static str],
}

const PARTS: [Part; 3] = [
    Part {
        key: "app",
        name: "App",
        sources: &[
            "companion/Cargo.toml", "companion/Cargo.lock", "companion/core/Cargo.toml", "companion/core/build.rs", "companion/core/src",
            "companion/app/Cargo.toml", "companion/app/build.rs", "companion/app/tauri.conf.json", "companion/app/tauri.linux.conf.json", "companion/app/capabilities",
            "companion/app/icons", "companion/app/src", "companion/app/ui",
        ],
    },
    Part { key: "addon", name: "Addon", sources: &["addon/CharacterSheets"] },
    Part { key: "sheet", name: "Sheet", sources: &[] },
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

fn at(root: &Path, (file, before, after): Place) -> Result<String> {
    let text = read(root, file)?;
    let found = text.lines().find_map(|l| stated(l, before, after)).filter(|v| version_number(v).is_some());
    found.map(String::from).ok_or(format!("{file} doesn't state {before}"))
}

fn set(root: &Path, place: Place, new: &str) -> Result<()> {
    let old = at(root, place)?;
    let (file, before, after) = place;
    if old == new {
        return Ok(());
    }
    write(root, file, &read(root, file)?.replacen(&format!("{before}{old}{after}"), &format!("{before}{new}{after}"), 1))
}

fn version(root: &Path) -> Result<String> {
    let version = at(root, VERSIONS[0])?;
    for place in &VERSIONS[1..] {
        let other = at(root, *place)?;
        if other != version {
            return Err(format!("{} says version {other}, but {} says {version}.", place.0, VERSIONS[0].0));
        }
    }
    Ok(version)
}

fn layout(root: &Path) -> Result<u32> {
    at(root, SHEET_LAYOUT)?.parse().map_err(|_| "The layout of the sheets isn't a number.".into())
}

impl Part {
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

/// Line endings differ between computers, and a number set by `check` alone is no change.
fn without_versions(name: &str, text: &str) -> String {
    let places: Vec<_> = VERSIONS.iter().chain([&CHANGED, &SHEET_LAYOUT]).filter(|(file, ..)| *file == name).collect();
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
    let numbered = [format!("Character Sheets {VERSION}"), format!("Number({LAYOUT}.0)]")];
    let all = format!("{tabs:?}{sent:?}").replace(&numbered[0], "Character Sheets").replace(&numbered[1], "Number]");
    Ok(hash(all.as_bytes()))
}

/// The notes for one part under "Next".
fn notes(changelog: &str, name: &str) -> Vec<String> {
    let next = changelog.lines().skip_while(|l| l.trim_end() != NEXT).skip(1).take_while(|l| !l.starts_with("## "));
    let own = next.skip_while(|l| l.trim_end() != format!("### {name}")).skip(1).take_while(|l| !l.starts_with("### "));
    own.filter(|l| l.starts_with("- ")).map(|l| l.trim_end().to_string()).collect()
}

fn next_version(old: &str, new_things: bool) -> String {
    let [major, minor, patch] = version_number(old).unwrap_or_default();
    if new_things { format!("{major}.{}.0", minor + 1) } else { format!("{major}.{minor}.{}", patch + 1) }
}

fn built(root: &Path) -> Result<BTreeMap<String, Built>> {
    let part = |part: &Part| Ok((part.key.to_string(), Built { content: part.content(root)?, at_start: if part.key == "addon" { Some(at_start(root)?) } else { None } }));
    PARTS.iter().map(part).collect()
}

fn recorded(root: &Path) -> Result<Option<Record>> {
    if !root.join(RECORD).exists() {
        return Ok(None);
    }
    serde_json::from_str(&read(root, RECORD)?).map(Some).map_err(|e| format!("{RECORD} isn't readable: {e}"))
}

fn check(root: &Path) -> Result<()> {
    // Read first, so that a problem leaves every file as it was.
    let (mut version, now, changelog) = (version(root)?, built(root)?, read(root, CHANGELOG)?);
    let Some(last) = recorded(root)? else {
        println!("  Version {version}");
        return Ok(());
    };
    let changed: Vec<&Part> = PARTS.iter().filter(|p| last.parts.get(p.key).map(|b| &b.content) != Some(&now[p.key].content)).collect();
    let (is, was) = (version_number(&version), version_number(&last.version));
    if is < was {
        return Err(format!("The version went back from {} to {version}. Versions only go up.", last.version));
    } else if is == was && changed.is_empty() {
        println!("  Version {version} (no changes)");
        return Ok(());
    } else if is == was {
        version = next_version(&version, PARTS.iter().any(|p| notes(&changelog, p.name).iter().any(|n| n.starts_with("- New"))));
        for place in VERSIONS {
            set(root, place, &version)?;
        }
    }
    println!("  Version {} -> {version}", last.version);
    for part in &changed {
        println!("    {} changed{}", part.name, if notes(&changelog, part.name).is_empty() { "  (nothing about it in CHANGELOG.md)" } else { "" });
    }
    let has = |key: &str| changed.iter().any(|p| p.key == key);
    if has("sheet") && layout(root)? == last.layout {
        set(root, SHEET_LAYOUT, &(last.layout + 1).to_string())?;
    }
    if has("addon") {
        set(root, CHANGED, &version)?;
        let close = last.parts.get("addon").is_some_and(|b| b.at_start != now["addon"].at_start);
        if close {
            set(root, CLOSE, &version)?;
        }
        println!("    This addon needs {}.", if close { "the game closed: it has new files, pictures or fonts" } else { "only a /reload" });
    }
    Ok(())
}

/// Moves the notes of a finished version out of "Next".
fn release_notes(changelog: &str, version: &str, date: &str) -> String {
    let mut done = vec![format!("## {version} ({date})"), String::new()];
    for part in &PARTS {
        let taken = notes(changelog, part.name);
        if !taken.is_empty() {
            done.extend([format!("### {}", part.name), String::new()]);
            done.extend(taken);
            done.push(String::new());
        }
    }
    if done.len() == 2 {
        done.extend(["- Small changes.".into(), String::new()]);
    }
    let lines: Vec<&str> = changelog.lines().map(str::trim_end).collect();
    let next = lines.iter().position(|l| *l == NEXT);
    // Right below "Next", so the newest comes first.
    let before = &lines[..next.unwrap_or(0)];
    let from = next.map_or(0, |at| at + 1);
    let after = from + lines[from..].iter().position(|l| l.starts_with("## ")).unwrap_or(lines.len() - from);
    let mut all: Vec<String> = before.iter().map(|l| l.to_string()).collect();
    all.extend([NEXT.to_string(), String::new()]);
    PARTS.iter().for_each(|p| all.extend([format!("### {}", p.name), String::new()]));
    all.extend(done);
    all.extend(lines[after..].iter().map(|l| l.to_string()));
    while all.last().is_some_and(|l| l.is_empty()) {
        all.pop();
    }
    all.join("\n") + "\n"
}

fn record(root: &Path, date: &str) -> Result<()> {
    let last = recorded(root)?;
    let new = Record { version: version(root)?, layout: layout(root)?, parts: built(root)? };
    if last.as_ref() == Some(&new) {
        return Ok(());
    }
    if last.as_ref().is_some_and(|l| l.version == new.version) {
        return Err("Something changed while it was being built. Build again.".into());
    }
    write(root, CHANGELOG, &release_notes(&read(root, CHANGELOG)?, &new.version, date))?;
    write(root, RECORD, &(serde_json::to_string_pretty(&new).map_err(|e| e.to_string())? + "\n"))
}

/// What changed in the current version, for its release.
fn finished_notes(root: &Path) -> Result<String> {
    let version = version(root)?;
    let title = format!("## {version} (");
    let changelog = read(root, CHANGELOG)?;
    let own = changelog.lines().skip_while(|l| !l.starts_with(&title)).skip(1).take_while(|l| !l.starts_with("## "));
    let text = own.collect::<Vec<_>>().join("\n").trim().to_string();
    if text.is_empty() { Err(format!("{CHANGELOG} says nothing about {version}.")) } else { Ok(text) }
}

fn main() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let args: Vec<String> = std::env::args().skip(1).collect();
    let result = match args.iter().map(String::as_str).collect::<Vec<_>>()[..] {
        ["check"] => check(&root),
        ["record", date] => record(&root, date),
        ["package", file] => fs::write(file, Addon::built_in().package()).map_err(|e| format!("Couldn't write {file}: {e}")),
        ["notes"] => finished_notes(&root).map(|notes| println!("{notes}")),
        _ => Err("Use: versions check, versions record 2026-12-31, versions package FILE, or versions notes".into()),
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
        files.extend(VERSIONS.iter().map(|(file, ..)| from.join(file)));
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

    fn number(root: &Path) -> [u32; 3] {
        version_number(&version(root).unwrap()).unwrap()
    }

    const LUA: &str = "addon/CharacterSheets/Data.lua";
    const UI: &str = "companion/app/ui/main.js";

    #[test]
    fn everything_gets_the_next_version_together_and_only_once() {
        let root = project("once");
        let start = number(&root);
        let addon = at(&root, CHANGED).unwrap();
        check(&root).unwrap();
        assert_eq!(number(&root), start, "nothing changed");

        // Another computer's line endings are no change.
        let text = read(&root, UI).unwrap().replace('\n', "\r\n");
        write(&root, UI, &text).unwrap();
        check(&root).unwrap();
        assert_eq!(number(&root), start);

        write(&root, UI, &(text + "// a fix\n")).unwrap();
        check(&root).unwrap();
        check(&root).unwrap();
        let fixed = [start[0], start[1], start[2] + 1];
        assert_eq!(number(&root), fixed, "one step, also after a build that failed");
        assert_eq!(at(&root, CHANGED).unwrap(), addon, "the addon has the number, but nothing new");
        record(&root, "2026-01-02").unwrap();
        check(&root).unwrap();
        assert_eq!(number(&root), fixed);

        change(&root, LUA, "local", "local ");
        check(&root).unwrap();
        assert_eq!(number(&root), [start[0], start[1], start[2] + 2]);
        assert_eq!(at(&root, CHANGED).unwrap(), version(&root).unwrap());
        fs::remove_dir_all(root).unwrap();
    }

    #[test]
    fn something_new_is_a_bigger_step_and_moves_to_its_own_notes() {
        let root = project("new");
        let start = number(&root);
        change(&root, CHANGELOG, "### App\n", "### App\n- New: a thing.\n- Fix: another.\n");
        change(&root, CHANGELOG, "### Addon\n", "### Addon\n\n- Fix: a third.\n");
        change(&root, UI, "use strict", "use  strict");
        check(&root).unwrap();
        assert_eq!(number(&root), [start[0], start[1] + 1, 0]);
        record(&root, "2026-01-02").unwrap();
        let log = read(&root, CHANGELOG).unwrap();
        let text = "### App\n\n- New: a thing.\n- Fix: another.\n\n### Addon\n\n- Fix: a third.";
        let title = format!("## Next\n\n### App\n\n### Addon\n\n### Sheet\n\n## {}.{}.0 (2026-01-02)\n\n{text}\n\n## ", start[0], start[1] + 1);
        assert!(log.starts_with("# What changed\n\n") && log.contains(&title), "{log}");
        assert_eq!(finished_notes(&root).unwrap(), text);
        assert!(log.find("(2026-01-02)") < log.find("(2026-01-01)"));
        fs::remove_dir_all(root).unwrap();
    }

    #[test]
    fn the_addon_knows_which_updates_need_the_game_closed() {
        let root = project("close");
        let says = |root: &Path| at(root, CLOSE).unwrap();
        let before = says(&root);
        change(&root, LUA, "local", "local ");
        check(&root).unwrap();
        assert_eq!(says(&root), before, "changed code only needs a /reload");
        record(&root, "2026-01-02").unwrap();
        for (file, date) in [("addon/CharacterSheets/New.lua", "2026-01-03"), ("addon/CharacterSheets/Media/logo.tga", "2026-01-04")] {
            write(&root, file, "new").unwrap();
            check(&root).unwrap();
            check(&root).unwrap();
            assert_eq!(says(&root), version(&root).unwrap(), "{file}");
            record(&root, date).unwrap();
            check(&root).unwrap();
        }
        let last = says(&root);
        change(&root, LUA, "local", "local ");
        check(&root).unwrap();
        assert!(says(&root) == last && version(&root).unwrap() != last, "it stays with the version that needed it");
        fs::remove_dir_all(root).unwrap();
    }

    #[test]
    fn versions_never_go_back_or_disagree() {
        let root = project("back");
        let real = version(&root).unwrap();
        set(&root, VERSIONS[2], "99.0.0").unwrap();
        assert!(check(&root).unwrap_err().contains("says version 99.0.0"));
        VERSIONS.iter().for_each(|place| set(&root, *place, "0.0.1").unwrap());
        assert!(check(&root).unwrap_err().contains("only go up"));
        VERSIONS.iter().for_each(|place| set(&root, *place, "99.0.0").unwrap());
        check(&root).unwrap();
        assert_ne!(real, version(&root).unwrap(), "raised by hand");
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
        let start = layout(&root).unwrap();
        let mut record = recorded(&root).unwrap().unwrap();
        record.parts.get_mut("sheet").unwrap().content = "other".into();
        write(&root, RECORD, &serde_json::to_string(&record).unwrap()).unwrap();
        check(&root).unwrap();
        check(&root).unwrap();
        assert_eq!(layout(&root).unwrap(), start + 1);
        fs::remove_dir_all(root).unwrap();
    }
}
