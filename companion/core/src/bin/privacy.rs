//! Keeps anything secret or personal out of this project's public history. Git runs
//! it by itself: `staged` before a commit, `message` for its text, `history` before
//! a push and a release. `ready` says whether it found this computer's names and sheets,
//! which a release waits for.
//!
//! It looks for keys, sign-ins, email addresses, personal folders and real character
//! ids. On a computer that has the app it also looks for the names it finds there:
//! characters, friends, WoW accounts, and the person's own user name, and for their
//! Google Sheets and those of friends. When it can't read those, it stops. It never
//! prints what it found, only where.
//!
//! More private words can go in `secrets/private-names.txt`, and names that are fine
//! after all in `secrets/allowed-names.txt`, one per line. Both stay on this computer.
use regex::bytes::Regex;
use sheets_core::updates::REPO;
use sheets_core::{locate, luadata, model::Data};
use std::collections::{BTreeMap, BTreeSet};
use std::path::{Path, PathBuf};
use std::process::Command;

type Result<T> = std::result::Result<T, String>;

const PATTERNS: &[(&str, &str)] = &[
    ("a Google client secret", r"GOCSPX-[\w-]{10,}"),
    ("a Google client id", r"\d{6,}-[a-z0-9]{16,}\.apps\.googleusercontent\.com"),
    ("a Google key", r"AIza[\w-]{30,}"),
    ("a Google sign-in", r"\b(?:ya29\.|1//0)[\w-]{20,}"),
    ("a private key", r"-----BEGIN [A-Z ]*PRIVATE KEY"),
    ("a GitHub key", r"\b(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_\w{30,})"),
    ("an Amazon key", r"\bAKIA[A-Z0-9]{16}\b"),
    ("a link to a Google file", r"(?:docs|drive)\.google\.com/[\w/]*?/d/[\w-]{20,}"),
    ("a personal folder", r"(?i)[a-z]:(?:\\+|/)users(?:\\+|/)[\w.-]+|/(?:home|Users)/[\w.-]+/"),
];
const EMAIL: &str = r"[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}";
/// Made-up ones in the tests use numbers no real server gives out any more.
const CHARACTER: &str = r"Player-\d+-([0-9A-Fa-f]{8})\b|/character/(?:\d+/){1,2}(\d+)|\b(?:us|eu|kr|tw)-\d+-(\d{4,})\b";
const SMALLEST_REAL: u64 = 10_000;

struct Rules {
    patterns: Vec<(&'static str, Regex)>,
    email: Regex,
    character: Regex,
    names: Option<Regex>,
    values: Vec<Vec<u8>>,
}

/// The project's own public address, on the website.
const SUPPORT: &str = "support.wow-character-sheets@pixelhumble.com";

fn fine_email(address: &str) -> bool {
    let address = address.to_lowercase();
    address == SUPPORT || ["@users.noreply.github.com", "@example.com", "@example.org"].iter().any(|end| address.ends_with(end)) || address.starts_with("noreply@") || address.starts_with("git@")
}

impl Rules {
    fn new(names: &BTreeSet<String>, values: Vec<Vec<u8>>) -> Result<Rules> {
        let regex = |text: &str| Regex::new(text).map_err(|e| e.to_string());
        let words: Vec<String> = names.iter().map(|n| regex::escape(n)).collect();
        // Not `\b`: names can start or end with a sign such as #.
        let names = format!(r"(?i)(?:^|[^\pL\pN_])(?:{})(?:$|[^\pL\pN_])", words.join("|"));
        Ok(Rules {
            patterns: PATTERNS.iter().map(|(name, text)| Ok((*name, regex(text)?))).collect::<Result<_>>()?,
            email: regex(EMAIL)?,
            character: regex(CHARACTER)?,
            names: if words.is_empty() { None } else { Some(regex(&names)?) },
            values,
        })
    }

    fn line(&self, line: &[u8], license: bool) -> Vec<&'static str> {
        let mut found: Vec<_> = self.patterns.iter().filter(|(_, r)| r.is_match(line)).map(|(name, _)| *name).collect();
        // The makers of the fonts state theirs in the font and its license.
        if !license && self.email.find_iter(line).any(|m| !fine_email(&String::from_utf8_lossy(m.as_bytes()))) {
            found.push("an email address");
        }
        let real = |c: regex::bytes::Captures| {
            let (hex, decimal) = (c.get(1), c.get(2).or(c.get(3)));
            let number = |m: regex::bytes::Match, base| u64::from_str_radix(&String::from_utf8_lossy(m.as_bytes()), base).unwrap_or(u64::MAX);
            hex.map(|m| number(m, 16)).or(decimal.map(|m| number(m, 10))).is_some_and(|n| n >= SMALLEST_REAL)
        };
        if self.character.captures_iter(line).any(real) {
            found.push("a real character's id");
        }
        if self.names.as_ref().is_some_and(|r| r.is_match(line)) {
            found.push("a name from this computer");
        }
        if self.values.iter().any(|v| line.windows(v.len()).any(|w| w == &v[..])) {
            found.push("one of the values only this computer has, such as the id of a sheet");
        }
        found
    }

    /// What is wrong with a file, and on which lines.
    fn file(&self, path: &str, content: &[u8]) -> Vec<String> {
        let name = path.rsplit('/').next().unwrap_or(path);
        let folder = |f: &str| path.starts_with(f);
        let mut problems = Vec::new();
        if (folder("secrets/") && path != "secrets/README.md")
            || folder("dist/") || folder("replaced-") || path.contains("/target/")
            || name == "google-client.json" || name.starts_with("client_secret") || name.starts_with(".env")
            || [".pem", ".key", ".pfx", ".exe", ".AppImage"].iter().any(|end| name.ends_with(end))
        {
            problems.push(format!("{path}: this file isn't for sharing"));
        }
        let license = name.to_uppercase().contains("LICENSE") || [".ttf", ".woff2"].iter().any(|end| name.ends_with(end));
        let mut add = |place: String, found: Vec<&str>| problems.extend(found.iter().map(|what| format!("{place}: {what}")));
        add(format!("{path} (its name)"), self.line(path.as_bytes(), false));
        if content.contains(&0) {
            // A picture or font: only the readable parts.
            for text in content.split(|b| !(32..127).contains(b)).filter(|t| t.len() >= 10) {
                add(path.into(), self.line(text, license));
            }
        } else {
            for (at, line) in content.split(|b| *b == b'\n').enumerate() {
                add(format!("{path}:{}", at + 1), self.line(line, license));
            }
        }
        problems
    }
}

fn git(root: &Path, args: &[&str]) -> Result<Vec<u8>> {
    let output = Command::new("git").arg("-C").arg(root).args(args).output().map_err(|e| format!("Couldn't run git: {e}"))?;
    if output.status.success() { Ok(output.stdout) } else { Err(String::from_utf8_lossy(&output.stderr).into_owned()) }
}

fn lines(bytes: &[u8]) -> Vec<String> {
    String::from_utf8_lossy(bytes).split(['\n', '\0']).filter(|l| !l.is_empty()).map(str::to_string).collect()
}

fn staged(root: &Path, rules: &Rules) -> Result<Vec<String>> {
    let mut problems = Vec::new();
    for path in lines(&git(root, &["diff", "--cached", "--name-only", "--no-renames", "--diff-filter=d", "-z"])?) {
        problems.extend(rules.file(&path, &git(root, &["cat-file", "blob", &format!(":{path}")])?));
    }
    for who in ["GIT_AUTHOR_IDENT", "GIT_COMMITTER_IDENT"] {
        problems.extend(person(rules, &String::from_utf8_lossy(&git(root, &["var", who])?), "this commit"));
    }
    Ok(problems)
}

/// The name and address on a commit are public too.
fn person(rules: &Rules, who: &str, place: &str) -> Vec<String> {
    rules.line(who.as_bytes(), false).iter().map(|what| format!("{place}, its author: {what}. Set another with: git config user.email")).collect()
}

/// Every version of every file in what would be public, and every message.
fn history(root: &Path, rules: &Rules) -> Result<Vec<String>> {
    let mut problems = Vec::new();
    let mut blobs: BTreeMap<String, String> = BTreeMap::new();
    for commit in lines(&git(root, &["rev-list", "HEAD"])?) {
        let short = &commit[..commit.len().min(8)];
        problems.extend(person(rules, &String::from_utf8_lossy(&git(root, &["show", "-s", "--format=%an <%ae> %cn <%ce>", &commit])?), &format!("commit {short}")));
        problems.extend(message(rules, &git(root, &["show", "-s", "--format=%B", &commit])?).iter().map(|p| format!("commit {short}, {p}")));
        for entry in lines(&git(root, &["ls-tree", "-r", "-z", &commit])?) {
            let Some((about, path)) = entry.split_once('\t') else { continue };
            let blob = about.rsplit(' ').next().unwrap_or_default();
            blobs.entry(format!("{blob} {path}")).or_insert(short.to_string());
        }
    }
    for (entry, commit) in blobs {
        let (blob, path) = entry.split_once(' ').unwrap_or_default();
        let found = rules.file(path, &git(root, &["cat-file", "blob", blob])?);
        problems.extend(found.into_iter().map(|p| format!("commit {commit}, {p}")));
    }
    Ok(problems)
}

fn message(rules: &Rules, text: &[u8]) -> Vec<String> {
    text.split(|b| *b == b'\n').filter(|l| !l.starts_with(b"#")).flat_map(|l| rules.line(l, false)).map(|what| format!("its message: {what}")).collect()
}

/// Whole names, and the parts of them that are long enough to mean something.
fn add_name(names: &mut BTreeSet<String>, name: &str) {
    // "Account 1" and "WoW account 1" are the app's own words for one, wherever they were saved.
    let label = name.trim().to_lowercase();
    if label.trim_start_matches("wow ").strip_prefix("account").is_some_and(|n| n.trim().chars().all(|c| c.is_ascii_digit())) {
        return;
    }
    for name in std::iter::once(name).chain(name.split(|c: char| c.is_whitespace() || c == '#')) {
        if name.trim().chars().count() >= 4 {
            names.insert(name.trim().to_lowercase());
        }
    }
}

/// A character counts by the whole name only. A first name alone is often a word or
/// someone in the game too.
fn add_character(names: &mut BTreeSet<String>, name: &str) {
    let name = name.split_whitespace().collect::<Vec<_>>().join(" ").to_lowercase();
    if name.chars().count() >= 4 {
        names.insert(name);
    }
}

/// The names in the app's settings and in the addon's saved data, and the ids of sheets.
/// Something that is there but can't be read is an error: its names would be missed.
fn names_here(app: &Path, names: &mut BTreeSet<String>, sheets: &mut BTreeSet<String>) -> Result<()> {
    let file = app.join("settings.json");
    let settings: serde_json::Value = if file.exists() {
        std::fs::read(&file).map_err(|e| e.to_string()).and_then(|b| serde_json::from_slice(&b).map_err(|e| e.to_string())).map_err(|e| format!("The app's settings aren't readable: {e}"))?
    } else {
        Default::default()
    };
    // A friend goes by the id of their sheet.
    let own = settings["shares"].as_array().into_iter().flatten().map(|share| &share["sheetId"]);
    let theirs = settings["friends"].as_array().into_iter().flatten().map(|friend| &friend["id"]);
    sheets.extend(own.chain(theirs).filter_map(|id| id.as_str()).filter(|id| id.len() >= 20).map(String::from));
    for account in settings["accounts"].as_array().into_iter().flatten() {
        for name in [&account["id"], &account["name"]].into_iter().filter_map(|v| v.as_str()) {
            add_name(names, name);
        }
    }
    for friend in settings["friends"].as_array().into_iter().flatten() {
        add_name(names, friend["name"].as_str().unwrap_or_default());
    }
    let Some(game) = settings["game"].as_str().map(PathBuf::from).or_else(locate::find_game) else { return Ok(()) };
    for file in locate::saved_files(&game) {
        // Without the path, which has the name of an account in it.
        let explain = |e: String| format!("One of the game's saved files isn't readable: {e}");
        let bytes = std::fs::read(&file.path).map_err(|e| explain(e.to_string()))?;
        for character in Data::from_lua(&bytes).map_err(explain)?.characters {
            add_character(names, &character.full_name());
        }
        // Everyone shared with in the game, and what they are called there.
        for saved in luadata::parse(&bytes).unwrap_or_default().values() {
            for (_, friend) in saved.get("friends").entries() {
                for (_, character) in friend.get("characters").entries() {
                    let name = ["name", "surname"].map(|key| character.get(key).str().unwrap_or_default()).join(" ");
                    add_character(names, &name);
                }
                // They were added by a character's name, and can have a label of their own.
                add_character(names, &friend.get("added").str().unwrap_or_default());
                for name in ["name", "label"].iter().filter_map(|key| friend.get(key).str()) {
                    add_name(names, &name);
                }
            }
        }
    }
    Ok(())
}

/// Where the app keeps its settings: on Windows, and on Linux.
fn app_folder() -> Option<PathBuf> {
    let folder = |key: &str| std::env::var_os(key).map(PathBuf::from).filter(|f| f.is_absolute());
    let settings = folder("APPDATA").or_else(|| folder("XDG_CONFIG_HOME")).or_else(|| Some(folder("HOME")?.join(".config")))?;
    Some(settings.join("app.charactersheets.companion"))
}

/// Whether there is something to compare with. On GitHub there isn't, and that's fine
/// there. On the computer that releases, it would mean that names slip through.
fn ready() -> Result<Vec<String>> {
    let (mut names, mut sheets) = (BTreeSet::new(), BTreeSet::new());
    let folder = app_folder().filter(|f| f.join("settings.json").exists()).ok_or("The app's settings aren't on this computer.")?;
    names_here(&folder, &mut names, &mut sheets)?;
    if names.is_empty() {
        return Err("No characters were found on this computer.".into());
    }
    println!("The privacy check knows {} names and {} sheets from this computer.", names.len(), sheets.len());
    Ok(Vec::new())
}

fn rules(root: &Path) -> Result<Rules> {
    let (mut names, mut sheets) = (BTreeSet::new(), BTreeSet::new());
    let list = |file: &str| -> Vec<String> {
        let text = std::fs::read_to_string(root.join("secrets").join(file)).unwrap_or_default();
        text.lines().map(|l| l.trim().to_lowercase()).filter(|l| !l.is_empty()).collect()
    };
    if let Some(folder) = app_folder() {
        names_here(&folder, &mut names, &mut sheets)?;
    }
    let computer = std::fs::read_to_string("/etc/hostname").ok().map(|name| name.trim().to_string());
    for name in ["USERNAME", "COMPUTERNAME", "USER"].iter().filter_map(|key| std::env::var(key).ok()).chain(computer) {
        add_name(&mut names, &name);
    }
    names.extend(list("private-names.txt"));
    for fine in list("allowed-names.txt").iter().map(String::as_str).chain(REPO.split('/')) {
        names.remove(&fine.to_lowercase());
    }
    let client: serde_json::Value = std::fs::read(root.join("secrets/google-client.json")).ok().and_then(|b| serde_json::from_slice(&b).ok()).unwrap_or_default();
    let client = ["client_id", "client_secret"].into_iter().filter_map(|key| client["installed"][key].as_str());
    let values = client.map(String::from).chain(sheets).map(String::into_bytes).collect();
    Rules::new(&names, values)
}

fn run(args: &[&str]) -> Result<Vec<String>> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let rules = rules(&root)?;
    match args {
        ["staged"] => staged(&root, &rules),
        ["ready"] => ready(),
        ["history"] => history(&root, &rules),
        ["message", file] => Ok(message(&rules, &std::fs::read(file).map_err(|e| e.to_string())?)),
        _ => Err("Use: privacy staged, privacy history, privacy ready, or privacy message FILE".into()),
    }
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    match run(&args.iter().map(String::as_str).collect::<Vec<_>>()) {
        Ok(problems) if problems.is_empty() => {}
        Ok(problems) => {
            eprintln!("Stopped, because this would make something secret or personal public:");
            for problem in problems.iter().take(40) {
                eprintln!("  {problem}");
            }
            if problems.len() > 40 {
                eprintln!("  and {} more", problems.len() - 40);
            }
            eprintln!("If a name is fine to share, add it to secrets/allowed-names.txt.");
            std::process::exit(1);
        }
        Err(problem) => {
            eprintln!("The privacy check couldn't run, so nothing was let through: {problem}");
            std::process::exit(1);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn found(text: &str) -> Vec<String> {
        let names = ["Zorblax Quillfeather", "Beep"].iter().fold(BTreeSet::new(), |mut all, n| {
            add_name(&mut all, n);
            all
        });
        Rules::new(&names, vec![b"value-from-secrets".to_vec()]).unwrap().file("notes.txt", text.as_bytes())
    }

    /// Put together here, so this file passes its own check.
    #[test]
    fn stops_what_is_secret_or_personal() {
        let at = "@";
        for bad in [
            format!("https://docs.google.{}/spreadsheets/d/1AbCdEfGhIjKlMnOpQrStUvWxYz0123456789/edit", "com"),
            format!("GOCSPX{}", "-abcdefghijklmnop"),
            format!("123456789012-abcdefghijklmnopqrst.apps.{}", "googleusercontent.com"),
            format!("-----BEGIN RSA {}-----", "PRIVATE KEY"),
            format!("ghp{}", "_abcdefghijklmnopqrstuvwxyz0123456789"),
            format!("write to someone{at}mail.example.net"),
            format!("C:\\{}\\someone\\file", "Users"),
            format!("\"C:\\\\{}\\\\someone\"", "Users"),
            format!("/{}/someone/file", "home"),
            format!("Player-12-{}", "00ABCDEF"),
            format!("/character/12/3/{}-main-raw.png", 1234567),
            "hello zorblax!".into(),
            "x=\"QUILLFEATHER\"".into(),
            "value-from-secrets".into(),
        ] {
            assert_eq!(found(&bad).len(), 1, "{bad}");
        }
        assert!(!found(&format!("\0\0picture\0made by zorblax q\0")).is_empty(), "inside a picture");
    }

    #[test]
    fn lets_everything_else_through() {
        for fine in ["beeping zorblaxian", "someone@example.com", SUPPORT, "1+noreply@users.noreply.github.com", "Player-2-00000114", "/character/2/20/276", "a@b", "@media (x)"] {
            assert!(found(fine).is_empty(), "{fine}");
        }
        let rules = Rules::new(&BTreeSet::new(), vec![]).unwrap();
        assert!(rules.file("secrets/README.md", b"").is_empty());
        for path in ["secrets/other.txt", "dist/a.zip", "companion/google-client.json", "x/character-sheets.exe"] {
            assert_eq!(rules.file(path, b"").len(), 1, "{path}");
        }
    }

    #[test]
    fn finds_the_names_on_this_computer() {
        let app = std::env::temp_dir().join(format!("privacy-{}", std::process::id()));
        let game = app.join("game");
        let saved = game.join("WTF/Account/LOGINNAME/SavedVariables");
        std::fs::create_dir_all(&saved).unwrap();
        std::fs::copy(Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/data/CharacterSheets.lua"), saved.join("CharacterSheets.lua")).unwrap();
        let settings = serde_json::json!({"game": game, "accounts": [{"id": "LOGINNAME", "name": "WoW account 1"}], "friends": [{"name": "Friendly", "id": "theirs-0123456789-0123456789"}], "shares": [{"sheetId": "own-0123456789-0123456789"}, {"sheetId": null}]});
        std::fs::write(app.join("settings.json"), settings.to_string()).unwrap();
        let mut names = BTreeSet::new();
        let mut sheets = BTreeSet::new();
        names_here(&app, &mut names, &mut sheets).unwrap();
        assert_eq!(sheets.iter().collect::<Vec<_>>(), ["own-0123456789-0123456789", "theirs-0123456789-0123456789"]);
        for name in ["loginname", "friendly", "mira vale"] {
            assert!(names.contains(name), "{name}: {names:?}");
        }
        // Characters count by the whole name, whatever else is a word.
        assert!(!names.contains("mira") && !names.contains("vale"), "{names:?}");
        let rules = Rules::new(&names, Vec::new()).unwrap();
        assert!(rules.line(b"Speak with Mira", false).is_empty() && !rules.line(b"by Mira Vale.", false).is_empty());
        // The app's own word for an account is no one's name. A real one still counts.
        assert!(!names.iter().any(|n| n.contains("account")), "{names:?}");
        for label in ["Account 1", "wow account 12", "Account"] {
            add_name(&mut names, label);
        }
        assert!(!names.iter().any(|n| n.contains("account")), "{names:?}");
        add_name(&mut names, "Account Zorb");
        assert!(names.contains("account zorb") && names.contains("zorb"));
        // What can't be read stops everything.
        std::fs::write(saved.join("CharacterSheets.lua"), "CharacterSheetsDB = {").unwrap();
        assert!(names_here(&app, &mut names, &mut sheets).is_err());
        std::fs::write(app.join("settings.json"), "{").unwrap();
        assert!(names_here(&app, &mut names, &mut sheets).is_err());
        std::fs::remove_dir_all(app).unwrap();
    }
}
