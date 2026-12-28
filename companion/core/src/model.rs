//! The addon's data, typed and ready for the window and the sheets.
use crate::addon::version_number;
use crate::luadata::{self, Key, Value};
use serde::Serialize;
use std::collections::BTreeMap;

/// The data format this app understands (`ns.schema` in the addon).
/// The newest layout of the addon's saved data this app can read.
pub const SCHEMA: i64 = 1;

#[derive(Debug, Clone, Default, Serialize)]
pub struct Data {
    pub characters: Vec<Character>,
    pub items: BTreeMap<i64, ItemInfo>,
    pub recipes: BTreeMap<i64, Recipe>,
    /// What the game's tooltip says, by the item link that stacks carry.
    pub tooltips: BTreeMap<String, Vec<Line>>,
    /// Friends who share with this account directly in the game.
    #[serde(skip)]
    pub friends: Vec<LiveFriend>,
    /// Characters the person put in a sheet, or left out, in the game: the sheet's
    /// id, the character's, and whether it goes in.
    #[serde(skip)]
    pub sheet_adds: Vec<(String, String, bool)>,
    /// A newer version of the addon that this one heard of from someone else's addon.
    /// Only a claim, so it's a reason to look, never what to install.
    #[serde(skip)]
    pub heard_of: Option<String>,
}

/// What a friend's addon sent. Never merged into the owner's own characters, so
/// it can't end up in one of their sheets.
#[derive(Debug, Clone, Default)]
pub struct LiveFriend {
    /// The character that was added, and what the person calls this friend.
    pub added: String,
    pub label: Option<String>,
    /// Another account of the owner's own, as both sides said in the game.
    pub own: bool,
    pub at: Option<i64>,
    pub sections: Vec<&'static str>,
    pub data: Data,
}

impl LiveFriend {
    /// Whose gear can be seen, so whose picture can be too.
    pub fn dressed(&self) -> impl Iterator<Item = &Character> {
        let shared = self.own || self.sections.contains(&"gear");
        self.data.characters.iter().filter(move |c| shared && !c.private.iter().any(|p| p == "gear"))
    }
}

#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Line {
    pub left: String,
    pub right: Option<String>,
    /// Six hex digits. White when missing.
    pub color: Option<String>,
    #[serde(rename = "rightColor")]
    pub right_color: Option<String>,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct Character {
    pub guid: String,
    /// Where Blizzard's armory keeps its pictures, without the ending that picks one.
    pub picture: Option<String>,
    /// The WoW account it was recorded on: that account's folder name.
    pub account: String,
    pub name: String,
    pub surname: Option<String>,
    pub level: i64,
    pub class: Option<String>,
    #[serde(rename = "classFile")]
    pub class_file: Option<String>,
    pub race: Option<String>,
    pub faction: Option<String>,
    pub guild: Option<String>,
    pub money: i64,
    pub gear: BTreeMap<i64, Stack>,
    pub bags: Vec<Container>,
    pub bank: Vec<Container>,
    pub mail: Vec<Message>,
    /// Messages waiting beyond the ones the game lets an addon see.
    #[serde(rename = "mailTotal")]
    pub mail_total: i64,
    pub professions: Vec<Profession>,
    pub progress: Vec<Milestone>,
    /// The parts of `PARTS` the addon hasn't seen yet. Without this, a bank nobody
    /// opened would look like an empty one.
    pub unrecorded: Vec<String>,
    /// What a friend keeps private on this character, though they share it on
    /// others: parts of `PARTS`, or "gold".
    pub private: Vec<String>,
    /// When each section was last recorded, in seconds since 1970.
    pub scanned: BTreeMap<String, i64>,
}

/// The parts of a character that are recorded, shared and shown on their own.
pub const PARTS: [&str; 7] = ["gear", "bags", "bank", "mail", "professions", "recipes", "progress"];

/// A raid, door or boss that takes a key or a quest, and how far a character is. The
/// addon decides all of it, so new ones show up here without a new app.
#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Milestone {
    pub name: String,
    /// What has to be carried, or done.
    pub key: String,
    /// One of `PROGRESS_GROUPS`.
    pub group: String,
    /// One of `PROGRESS_STATES`.
    pub state: String,
    /// Quests or bosses done, out of how many. 0 of 0 when there is nothing to count.
    pub step: i64,
    pub steps: i64,
    /// The next quest, or where to find the key.
    pub note: Option<String>,
    pub icon: Option<i64>,
    /// One person who has it is enough for the group.
    pub one: bool,
    /// The key is in the bank. Only known for the person's own characters.
    pub bank: bool,
    /// Raid bosses beaten in the week that ends at `reset`.
    pub week: Option<i64>,
    pub reset: Option<i64>,
}

/// The groups in their order, with their names. `ns.PROGRESS_GROUPS` in the addon.
pub const PROGRESS_GROUPS: [(&str, &str); 9] = [
    ("boss", "Raid progress"),
    ("raid", "Raid attunements"),
    ("door", "Dungeon doors"),
    ("shortcut", "Wings and shortcuts"),
    ("summon", "Boss summons"),
    ("unlock", "Riding and unlocks"),
    ("class", "Class quests"),
    ("dungeon", "Dungeon quests"),
    ("later", "Not open yet"),
];

/// How far along someone is, the furthest first, with the words in the sheets.
/// Friends' apps read those back.
pub const PROGRESS_STATES: [(&str, &str); 4] = [("ready", "Ready"), ("missing", "Key missing"), ("started", "Started"), ("none", "Not started")];

/// What "ready" is called for things that aren't a key.
pub const DONE: &str = "Done";

impl Milestone {
    /// Nothing done yet. Friends only see what was started.
    pub fn is_untouched(&self) -> bool {
        self.state == "none"
    }

    /// Something with a key, or that lets someone in.
    pub fn is_key(&self) -> bool {
        matches!(self.group.as_str(), "raid" | "door" | "shortcut" | "summon" | "later")
    }

    pub fn state_name(&self) -> &'static str {
        if self.state == "ready" && !self.is_key() {
            return DONE;
        }
        PROGRESS_STATES.iter().find(|(key, _)| *key == self.state).map_or("Not started", |(_, name)| name)
    }

    pub fn group_name(&self) -> &'static str {
        PROGRESS_GROUPS.iter().find(|(key, _)| *key == self.group).map_or("More", |(_, name)| name)
    }
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct Container {
    pub size: i64,
    pub slots: BTreeMap<i64, Stack>,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct Stack {
    pub id: i64,
    pub count: i64,
    /// Finds the tooltip of this copy, with its enchants and suffix.
    pub link: Option<String>,
    /// Set when this copy has its own name, such as "... of the Bear".
    pub name: Option<String>,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct Message {
    pub sender: Option<String>,
    pub subject: Option<String>,
    pub money: i64,
    #[serde(rename = "expiresAt")]
    pub expires_at: Option<i64>,
    pub items: Vec<Stack>,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct Profession {
    pub id: i64,
    pub name: String,
    pub rank: i64,
    #[serde(rename = "maxRank")]
    pub max_rank: i64,
    pub recipes: Vec<i64>,
}

/// Cooking, First Aid and Fishing, which anyone can learn next to two primary
/// professions. Friends' sheets only have names.
pub fn is_secondary(id: i64, name: &str) -> bool {
    matches!(id, 185 | 129 | 356) || matches!(name, "Cooking" | "First Aid" | "Fishing")
}

/// The order everywhere: primary ones first, by name.
pub fn sort_professions(professions: &mut [Profession]) {
    professions.sort_by(|a, b| (is_secondary(a.id, &a.name), &a.name).cmp(&(is_secondary(b.id, &b.name), &b.name)));
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct ItemInfo {
    pub name: Option<String>,
    pub quality: Option<i64>,
    #[serde(rename = "itemLevel")]
    pub item_level: Option<i64>,
    #[serde(rename = "type")]
    pub kind: Option<String>,
    #[serde(rename = "subType")]
    pub sub_kind: Option<String>,
    /// The game's number for the icon, which is also its name on Blizzard's picture server.
    pub icon: Option<i64>,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct Recipe {
    pub name: String,
    #[serde(rename = "itemID")]
    pub item_id: Option<i64>,
    pub icon: Option<i64>,
    pub reagents: Vec<Stack>,
}

impl Character {
    pub fn full_name(&self) -> String {
        match &self.surname {
            Some(surname) => format!("{} {}", self.name, surname),
            None => self.name.clone(),
        }
    }

    pub fn recorded(&self, part: &str) -> bool {
        !self.unrecorded.iter().any(|p| p == part)
    }

    /// Whether there is nothing in one of the `PARTS`.
    pub fn is_empty(&self, part: &str) -> bool {
        let no_stacks = |bags: &[Container]| bags.iter().all(|b| b.slots.is_empty());
        match part {
            "gear" => self.gear.is_empty(),
            "bags" => no_stacks(&self.bags),
            "bank" => no_stacks(&self.bank),
            "mail" => self.mail.iter().all(|m| m.items.is_empty()),
            "professions" => self.professions.is_empty(),
            "progress" => self.progress.is_empty(),
            _ => self.professions.iter().all(|p| p.recipes.is_empty()),
        }
    }

    /// Every stack this character has, wherever it is.
    pub fn stacks(&self) -> impl Iterator<Item = &Stack> {
        let bags = self.bags.iter().chain(&self.bank).flat_map(|b| b.slots.values());
        self.gear.values().chain(bags).chain(self.mail.iter().flat_map(|m| &m.items))
    }

    /// When one part was recorded: a bank is often much older than the bags. Sheets
    /// only know one time for everything.
    pub fn part_seen(&self, part: &str) -> i64 {
        let own = self.scanned.get(part).or_else(|| self.scanned.get("character").filter(|_| part == "gold"));
        own.copied().unwrap_or_else(|| self.last_seen())
    }

    pub fn last_seen(&self) -> i64 {
        self.scanned.values().copied().max().unwrap_or(0)
    }
}

impl Data {
    pub fn item_name(&self, stack: &Stack) -> String {
        stack
            .name
            .clone()
            .or_else(|| self.items.get(&stack.id).and_then(|i| i.name.clone()))
            .unwrap_or_else(|| format!("Item {}", stack.id))
    }

    pub fn tooltip(&self, stack: &Stack) -> &[Line] {
        let own = stack.link.as_ref().and_then(|link| self.tooltips.get(link));
        own.or_else(|| self.tooltips.get(&format!("item:{}", stack.id))).map_or(&[], Vec::as_slice)
    }

    pub fn from_lua(source: &[u8]) -> Result<Data, String> {
        let globals = luadata::parse(source)?;
        let db = globals
            .get("CharacterSheetsDB")
            .ok_or("this file has no Character Sheets data")?;
        if db.get("schema").int().unwrap_or(SCHEMA) > SCHEMA {
            return Err("the addon is newer than this app. Update the app.".into());
        }
        let mut data = Data::default();
        for (id, v) in db.get("items").numbered() {
            data.items.insert(
                id,
                ItemInfo {
                    name: v.get("name").str(),
                    quality: v.get("quality").int(),
                    item_level: v.get("itemLevel").int(),
                    kind: v.get("type").str(),
                    sub_kind: v.get("subType").str(),
                    icon: v.get("icon").int(),
                },
            );
        }
        data.recipes = recipes(db.get("recipes"));
        for (key, lines) in db.get("tooltips").entries() {
            if let Key::Str(link) = key {
                data.tooltips.insert(link.clone(), lines.numbered().map(|(_, l)| line(l)).collect());
            }
        }
        for (key, v) in db.get("characters").entries() {
            if let (Key::Str(guid), Some(name)) = (key, v.get("name").str()) {
                data.characters.push(character(guid, name, v));
            }
        }
        data.friends = db.get("friends").numbered().map(|(_, f)| live_friend(f, &data)).collect();
        data.heard_of = db.get("update").get("version").str().filter(|v| version_number(v).is_some());
        for (id, choices) in db.get("sheetAdds").entries() {
            for (guid, wanted) in choices.entries() {
                if let (Key::Str(id), Key::Str(guid)) = (id, guid) {
                    data.sheet_adds.push((id.clone(), guid.clone(), wanted.truthy()));
                }
            }
        }
        data.sort();
        Ok(data)
    }

    /// Adds another account's data. The most recent copy of a character wins.
    pub fn merge(&mut self, other: Data) {
        for (id, item) in other.items {
            let known = self.items.entry(id).or_default();
            if known.name.is_none() {
                *known = item;
            }
        }
        for (id, recipe) in other.recipes {
            self.recipes.entry(id).or_insert(recipe);
        }
        for (link, lines) in other.tooltips {
            self.tooltips.entry(link).or_insert(lines);
        }
        for c in other.characters {
            match self.characters.iter_mut().find(|mine| mine.guid == c.guid) {
                Some(mine) if mine.last_seen() < c.last_seen() => *mine = c,
                Some(_) => {}
                None => self.characters.push(c),
            }
        }
        self.sort();
    }

    fn sort(&mut self) {
        self.characters
            .sort_by(|a, b| b.level.cmp(&a.level).then_with(|| a.full_name().cmp(&b.full_name())));
    }
}

fn live_friend(v: &Value, known: &Data) -> LiveFriend {
    let mut data = Data::default();
    for (key, c) in v.get("characters").entries() {
        if let (Key::Str(guid), Some(name)) = (key, c.get("name").str()) {
            let mut one = character(guid, name, c);
            one.account = c.get("account").str().unwrap_or_default();
            one.unrecorded = PARTS.iter().filter(|p| c.get("unrecorded").get(p).truthy()).map(|p| p.to_string()).collect();
            one.private = PARTS.iter().chain(&["gold"]).filter(|p| c.get("private").get(p).truthy()).map(|p| p.to_string()).collect();
            one.scanned = c.get("at").int().map(|at| ("game".to_string(), at)).into_iter().collect();
            for (part, at) in c.get("times").entries() {
                if let (Key::Str(part), Some(at)) = (part, at.int()) {
                    one.scanned.insert(part.clone(), at);
                }
            }
            data.characters.push(one);
        }
    }
    data.recipes = recipes(v.get("recipes"));
    // Only the details of the friend's own things.
    let made = data.recipes.values().flat_map(|r| r.reagents.iter().map(|s| s.id).chain(r.item_id));
    let ids: Vec<i64> = data.characters.iter().flat_map(Character::stacks).map(|s| s.id).chain(made).collect();
    let mut links: Vec<String> = ids.iter().map(|id| format!("item:{id}")).collect();
    links.extend(data.characters.iter().flat_map(Character::stacks).filter_map(|s| s.link.clone()));
    data.items = ids.iter().filter_map(|id| Some((*id, known.items.get(id)?.clone()))).collect();
    data.tooltips = links.into_iter().filter_map(|l| known.tooltips.get(&l).cloned().map(|lines| (l, lines))).collect();
    data.sort();
    let shared: Vec<String> = v.get("parts").numbered().filter_map(|(_, p)| p.str()).collect();
    let mut sections: Vec<&'static str> = PARTS.iter().chain(&["gold"]).filter(|p| shared.iter().any(|s| s == *p)).copied().collect();
    if data.characters.iter().any(|c| !c.account.is_empty()) {
        sections.push("account");
    }
    let own = ["kind", "theirKind"].iter().all(|k| v.get(k).str().as_deref() == Some("own"));
    LiveFriend { added: v.get("added").str().unwrap_or_default(), label: v.get("label").str(), own, at: v.get("at").int(), sections, data }
}

fn recipes(v: &Value) -> BTreeMap<i64, Recipe> {
    v.numbered()
        .map(|(id, v)| {
            let recipe = Recipe {
                name: v.get("name").str().unwrap_or_else(|| format!("Recipe {id}")),
                item_id: v.get("itemID").int(),
                icon: v.get("icon").int(),
                reagents: v.get("reagents").numbered().map(|(_, r)| stack(r)).collect(),
            };
            (id, recipe)
        })
        .collect()
}

fn line(v: &Value) -> Line {
    let color = |key| v.get(key).str().filter(|c| c.len() == 6 && c.bytes().all(|b| b.is_ascii_hexdigit()));
    Line {
        left: plain(&v.get("left").str().unwrap_or_default()),
        right: v.get("right").str().map(|t| plain(&t)).filter(|t| !t.is_empty()),
        color: color("color"),
        right_color: color("rightColor"),
    }
}

/// Removes the game's codes for colors, links and inline pictures.
fn plain(text: &str) -> String {
    let mut out = String::new();
    let mut rest = text;
    while let Some(at) = rest.find('|') {
        out.push_str(&rest[..at]);
        let code = &rest[at + 1..];
        let after = |end: &str| code.find(end).map_or("", |i| &code[i + end.len()..]);
        rest = match code.chars().next() {
            Some('|') => {
                out.push('|');
                &code[1..]
            }
            Some('n') => {
                out.push(' ');
                &code[1..]
            }
            Some('c') if code.starts_with("cn") => after(":"),
            Some('c') => code.get(9..).unwrap_or(""),
            Some('H') => after("|h"),
            Some('T') => after("|t"),
            Some('A') => after("|a"),
            Some('r' | 'h') => &code[1..],
            _ => code,
        };
    }
    out.push_str(rest);
    out.split_whitespace().collect::<Vec<_>>().join(" ")
}

fn stack(v: &Value) -> Stack {
    Stack {
        id: v.get("id").int().unwrap_or(0),
        count: v.get("count").int().unwrap_or(1),
        name: v.get("name").str().filter(|n| !n.is_empty()),
        link: v.get("link").str(),
    }
}

fn containers(v: &Value) -> Vec<Container> {
    v.numbered()
        .map(|(_, bag)| Container {
            size: bag.get("size").int().unwrap_or(0),
            slots: bag.get("slots").numbered().map(|(slot, s)| (slot, stack(s))).collect(),
        })
        .collect()
}

const PICTURES: &str = "https://render.worldofwarcraft.com/forever-";
pub const FULL_PICTURE: &str = "-main-raw.png";

/// The armory names its pictures after the two numbers in the character's id: the
/// game server it was made on, and its number there. So finding them takes no
/// Blizzard key. It has none below level 10. Addresses without the server still
/// answer, but Blizzard stopped updating those in early December 2026.
fn picture(guid: &str, region: &str, level: i64) -> Option<String> {
    let region = region.to_lowercase();
    let (server, number) = guid.strip_prefix("Player-")?.split_once('-')?;
    let (server, number) = (server.parse::<u32>().ok()?, u32::from_str_radix(number, 16).ok()?);
    (level >= 10 && ["us", "eu", "kr", "tw"].contains(&region.as_str()))
        .then(|| format!("{PICTURES}{region}/character/{server}/{}/{number}", number % 256))
}

/// Reads a picture's address from a friend's sheet. The address is rebuilt from
/// its parts, so a sheet can't make the app load anything but armory pictures.
/// Sheets from before December's change have the outdated kind, which is left out.
pub fn picture_from_link(link: &str) -> Option<String> {
    let (region, rest) = link.strip_prefix(PICTURES)?.strip_suffix(FULL_PICTURE)?.split_once("/character/")?;
    let mut parts = rest.split('/');
    let (server, _, number) = (parts.next()?.parse::<u32>().ok()?, parts.next()?, parts.next()?.parse::<u32>().ok()?);
    picture(&format!("Player-{server}-{number:X}"), region, 10).filter(|p| link.strip_suffix(FULL_PICTURE) == Some(p))
}

fn character(guid: &str, name: String, v: &Value) -> Character {
    let mut professions: Vec<Profession> = v
        .get("professions")
        .numbered()
        .map(|(id, p)| Profession {
            id,
            name: p.get("name").str().unwrap_or_default(),
            rank: p.get("rank").int().unwrap_or(0),
            max_rank: p.get("maxRank").int().unwrap_or(0),
            recipes: Vec::new(),
        })
        .collect();
    for (id, list) in v.get("recipes").numbered() {
        if list.get("unlearned").truthy() {
            continue;
        }
        let known = list
            .get("known")
            .numbered()
            .filter(|(_, on)| on.truthy())
            .map(|(recipe, _)| recipe)
            .collect();
        let name = list.get("name").str().unwrap_or_default();
        // The window and the skill list can use different ids for one profession,
        // and what friends send has no ids at all.
        match professions.iter_mut().find(|p| if name.is_empty() { p.id == id } else { p.name == name }) {
            Some(p) => p.recipes = known,
            None => professions.push(Profession { id, name, recipes: known, ..Default::default() }),
        }
    }
    sort_professions(&mut professions);
    let level = v.get("level").int().unwrap_or(0);
    let mut character = Character {
        guid: guid.to_string(),
        picture: v.get("region").str().and_then(|region| picture(guid, &region, level)),
        account: String::new(),
        name,
        surname: v.get("surname").str(),
        level,
        class: v.get("class").str(),
        class_file: v.get("classFile").str(),
        race: v.get("race").str(),
        faction: v.get("faction").str(),
        guild: v.get("guild").str(),
        money: v.get("money").int().unwrap_or(0),
        gear: v.get("gear").numbered().map(|(slot, s)| (slot, stack(s))).collect(),
        bags: containers(v.get("bags")),
        bank: containers(v.get("bank")),
        mail_total: v.get("mail").get("total").int().unwrap_or(0),
        mail: v
            .get("mail")
            .get("messages")
            .numbered()
            .map(|(_, m)| Message {
                sender: m.get("sender").str(),
                subject: m.get("subject").str(),
                money: m.get("money").int().unwrap_or(0),
                expires_at: m.get("expiresAt").int(),
                items: m.get("items").numbered().map(|(_, s)| stack(s)).collect(),
            })
            .collect(),
        professions,
        progress: v
            .get("progress")
            .numbered()
            .filter_map(|(_, a)| {
                let state = a.get("state").str().unwrap_or_default();
                Some(Milestone {
                    name: a.get("name").str()?,
                    key: a.get("key").str().unwrap_or_default(),
                    group: a.get("group").str().unwrap_or_default(),
                    state: if PROGRESS_STATES.iter().any(|(key, _)| *key == state) { state } else { "none".into() },
                    step: a.get("step").int().unwrap_or(0),
                    steps: a.get("steps").int().unwrap_or(0),
                    note: a.get("note").str().filter(|n| !n.is_empty()),
                    icon: a.get("icon").int(),
                    one: a.get("one").truthy(),
                    bank: a.get("bank").truthy(),
                    week: a.get("week").int(),
                    reset: a.get("reset").int(),
                })
            })
            .collect(),
        unrecorded: Vec::new(),
        private: Vec::new(),
        scanned: v
            .get("scanned")
            .entries()
            .filter_map(|(k, t)| match k {
                Key::Str(k) => Some((k.clone(), t.int()?)),
                Key::Int(_) => None,
            })
            .collect(),
    };
    let seen = |part: &str| character.scanned.contains_key(part) || !character.is_empty(part);
    character.unrecorded = PARTS.iter().filter(|p| !seen(p)).map(|p| p.to_string()).collect();
    character
}
