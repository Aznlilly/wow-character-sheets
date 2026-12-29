//! What every quest is called, from the addon's own list, and where to read about it.
use crate::addon;
use serde::Serialize;
use std::collections::HashMap;
use std::sync::OnceLock;

/// A quest without anything about who did it.
#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct About {
    pub name: String,
    /// 0 when it isn't known.
    pub level: i64,
    /// Where it belongs: a zone, a trade or a class.
    pub place: String,
}

/// The same list the addon has, so both know the same names.
pub fn known(id: i64) -> Option<&'static About> {
    static LIST: OnceLock<HashMap<i64, About>> = OnceLock::new();
    LIST.get_or_init(|| read(addon::source("ProgressQuests.lua"))).get(&id)
}

fn read(source: &str) -> HashMap<i64, About> {
    let list = source.split_once("ns.QUEST_LIST = [=[").and_then(|(_, rest)| rest.split_once("]=]")).map_or("", |(list, _)| list);
    let mut place = "";
    let mut out = HashMap::new();
    for line in list.lines() {
        if let Some(name) = line.strip_prefix('#') {
            place = name;
            continue;
        }
        let mut parts = line.splitn(3, ' ');
        if let (Some(Ok(id)), Some(Ok(level)), Some(name)) = (parts.next().map(str::parse), parts.next().map(str::parse), parts.next()) {
            out.insert(id, About { name: name.into(), level, place: place.into() });
        }
    }
    out
}

/// The page about a quest. Built from its number alone, so nothing a friend sends can
/// lead anywhere else.
pub fn link(id: i64) -> String {
    format!("https://www.wowhead.com/forever/quest={id}")
}
