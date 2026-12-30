//! The addon's files and version: the copy built into this app, or a newer one
//! that was downloaded.
use base64::{engine::general_purpose::STANDARD, Engine};
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;

/// Every file of the addon, by its path in the addon's folder. See `build.rs`.
const BUILT_IN: &[(&str, &[u8])] = &include!(concat!(env!("OUT_DIR"), "/addon.rs"));

/// One of its files, as text.
pub fn source(name: &str) -> &'static str {
    BUILT_IN.iter().find(|(file, _)| *file == name).and_then(|(_, content)| std::str::from_utf8(content).ok()).unwrap_or_default()
}

pub const TOC: &str = "CharacterSheets.toc";

/// "1.2.3" as numbers, so 0.10.0 is newer than 0.9.0. Nothing for other texts.
/// A sheet version is a single number.
pub fn version_number(text: &str) -> Option<[u32; 3]> {
    let parts: Vec<&str> = text.trim().split('.').collect();
    if parts.len() > 3 {
        return None;
    }
    let mut number = [0; 3];
    for (at, part) in parts.iter().enumerate() {
        if part.is_empty() || !part.bytes().all(|b| b.is_ascii_digit()) {
            return None;
        }
        number[at] = part.parse().ok()?;
    }
    Some(number)
}

pub fn is_newer(version: &str, than: &str) -> bool {
    version_number(version).is_some_and(|v| Some(v) > version_number(than))
}

/// The version an addon's .toc file states.
pub fn toc_version(toc: &str) -> Option<String> {
    let version = toc.lines().find_map(|l| l.strip_prefix("## Version:"))?.trim();
    version_number(version).map(|_| version.to_string())
}

/// What the game only reads when it starts: the list of files and the rest, but not
/// the version or the description.
pub fn toc_without_version(toc: &[u8]) -> Vec<String> {
    let text = String::from_utf8_lossy(toc);
    let lines = text.lines().map(str::trim).filter(|l| !l.is_empty() && !l.starts_with("## Version:") && !l.starts_with("## Notes:"));
    lines.filter(|l| !l.starts_with("# ")).map(String::from).collect()
}

pub struct Addon {
    pub version: String,
    /// The layout of the data it saves. See `model::SCHEMA`.
    pub schema: i64,
    pub files: BTreeMap<String, Vec<u8>>,
}

/// The last version that changed the addon, from its Core.lua. Everything has one
/// version, so a new number can come with the same addon. Addons before 0.29.0 don't
/// say, and each of those was a change.
pub fn changed_in(core: &str) -> Option<String> {
    let version = core.lines().find_map(|l| l.strip_prefix("ns.changed = \"")?.split('"').next())?;
    version_number(version).map(|_| version.to_string())
}

impl Addon {
    /// The version to tell people about: the last one with anything new for them.
    pub fn changed(&self) -> String {
        let core = self.files.get("Core.lua").map(|bytes| String::from_utf8_lossy(bytes));
        core.and_then(|core| changed_in(&core)).unwrap_or_else(|| self.version.clone())
    }

    /// Whoever has an older version than this one has to restart the game to get here.
    pub fn restart_before(&self) -> Option<&str> {
        let core = std::str::from_utf8(self.files.get("Core.lua")?).ok()?;
        let version = core.lines().find_map(|l| l.strip_prefix("ns.closeBefore = \"")?.split('"').next())?;
        version_number(version).map(|_| version)
    }
}

#[derive(Serialize, Deserialize)]
struct Package {
    files: BTreeMap<String, String>,
}

/// A plain name, in at most one folder, so a file can't end up anywhere else.
fn safe(path: &str) -> bool {
    let plain = |part: &str| !part.is_empty() && !part.starts_with('.') && !part.ends_with(['.', ' ']) && part.bytes().all(|b| b.is_ascii_alphanumeric() || b" -_.".contains(&b));
    path.split('/').count() <= 2 && path.split('/').all(plain)
}

impl Addon {
    fn new(files: BTreeMap<String, Vec<u8>>) -> Result<Addon, String> {
        let text = |name: &str| files.get(name).map(|bytes| String::from_utf8_lossy(bytes).into_owned());
        let version = text(TOC).and_then(|toc| toc_version(&toc)).ok_or("The addon has no version.")?;
        let core = text("Core.lua").unwrap_or_default();
        let schema = core.lines().find_map(|l| l.strip_prefix("ns.schema = ")?.split_whitespace().next()?.parse().ok()).ok_or("The addon doesn't say how it saves.")?;
        Ok(Addon { version, schema, files })
    }

    pub fn built_in() -> Addon {
        Addon::new(BUILT_IN.iter().map(|(name, content)| (name.to_string(), content.to_vec())).collect()).expect("the build checks this")
    }

    /// The order to replace files in while the game runs: from the last one it loads to
    /// the first. The game reads them the other way around, so on a /reload in between,
    /// the last file is already new while the first is still old. Both state the
    /// version, and the addon then leaves the saved data alone (see Core.lua).
    /// The .toc comes at the end: an update that stopped halfway is done again.
    pub fn replace_order(&self) -> Vec<&String> {
        let toc = String::from_utf8_lossy(&self.files[TOC]).into_owned();
        let place = |name: &str| toc.lines().position(|l| l.trim() == name);
        let mut names: Vec<&String> = self.files.keys().collect();
        // Files the .toc doesn't list go first, then the listed ones backwards.
        names.sort_by_key(|name| (*name == TOC, place(name).map(std::cmp::Reverse)));
        names
    }

    /// All files in one text, for a release.
    pub fn package(&self) -> String {
        let files = self.files.iter().map(|(name, content)| (name.clone(), STANDARD.encode(content))).collect();
        serde_json::to_string(&Package { files }).expect("only texts")
    }

    pub fn from_package(text: &str) -> Result<Addon, String> {
        let package: Package = serde_json::from_str(text).map_err(|e| e.to_string())?;
        let mut files = BTreeMap::new();
        for (name, content) in package.files {
            if !safe(&name) {
                return Err(format!("The addon has a file with an odd name: {name}"));
            }
            files.insert(name, STANDARD.decode(content).map_err(|e| e.to_string())?);
        }
        Addon::new(files)
    }
}
