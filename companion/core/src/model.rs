//! The addon's data, typed and ready for the window and the sheets.
use crate::addon::version_number;
use crate::luadata::{self, Key, Value};
use crate::quests;
use serde::Serialize;
use std::collections::{BTreeMap, HashMap};
use std::time::{SystemTime, UNIX_EPOCH};

/// The data format this app understands (`ns.schema` in the addon).
/// The newest layout of the addon's saved data this app can read.
pub const SCHEMA: i64 = 1;

#[derive(Debug, Clone, Default, Serialize)]
pub struct Data {
    pub characters: Vec<Character>,
    pub items: BTreeMap<i64, ItemInfo>,
    pub recipes: BTreeMap<i64, Recipe>,
    /// Every place in the Legacy trees. The same for everyone, so sheets leave it out.
    pub legacy: Vec<TalentTree>,
    /// The same for the talents of each class that was played here, by its name for addons.
    pub talents: BTreeMap<String, Vec<TalentTree>>,
    /// Every Legacy challenge the game has, finished or not.
    pub challenges: BTreeMap<i64, Challenge>,
    /// The quests someone in here finished. Characters only have their numbers.
    pub quests: BTreeMap<i64, quests::About>,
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
    /// The version of the addon that saved this.
    #[serde(skip)]
    pub saved_by: Option<String>,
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
    /// The numbers this friend knows the owner by, and the one the owner knows them by.
    /// Each friendship has its own, see `connect::marks`.
    pub numbers: Vec<String>,
    pub theirs: Option<String>,
    /// The owner's characters they were shown, by id.
    pub told: Vec<String>,
}

/// A friend with a sheet, as far as it takes to tell whether someone in the game is the same one.
pub struct SheetFriend<'a> {
    pub name: &'a str,
    /// Whom in the game this sheet was added for, by the name they were added with there.
    pub in_game: Option<&'a str>,
    pub data: Option<&'a Data>,
}

impl LiveFriend {
    /// The name given to this friend's sheet, if they share one too. A choice someone made
    /// counts first, then characters that are in both.
    pub fn sheet_name<'a>(&self, sheets: &[SheetFriend<'a>]) -> Option<&'a str> {
        let has = |name: &str| name.eq_ignore_ascii_case(&self.added) || self.data.characters.iter().any(|c| c.full_name().eq_ignore_ascii_case(name));
        let chosen = sheets.iter().find(|s| s.in_game.is_some_and(|name| name.eq_ignore_ascii_case(&self.added)));
        let same = || sheets.iter().find(|s| s.data.is_some_and(|data| data.characters.iter().any(|c| has(&c.full_name()))));
        chosen.or_else(same).map(|s| s.name)
    }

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
    /// The class talents: three trees for each of up to two sets.
    pub talents: Vec<TalentTree>,
    pub reputation: Vec<Reputation>,
    pub legacy: Vec<TalentTree>,
    pub challenges: Challenges,
    /// How far the unfinished ones are: what they ask for by its place, and how much is
    /// there. Only for the owner's own eyes, so it never goes to a sheet or a friend.
    #[serde(rename = "challengeSteps")]
    pub challenge_steps: BTreeMap<i64, BTreeMap<i64, i64>>,
    /// What there was at the end of a day: days since 1970 and silver, oldest first.
    /// A day that is missing was like the one before.
    pub history: Vec<(i64, i64)>,
    /// The day `money` was seen, where the player lives. 0 when nobody said.
    #[serde(rename = "goldDay")]
    pub gold_day: i64,
    pub experience: Experience,
    /// The quest log, in the order of the game.
    pub quests: Vec<Quest>,
    /// The quests that were finished: number and day since 1970, or 0 when nobody saw it.
    /// The game doesn't tell when. Those with a day come last, the newest at the end.
    pub pastquests: Vec<(i64, i64)>,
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
pub const PARTS: [&str; 15] = ["gear", "bags", "bank", "mail", "professions", "recipes", "progress", "talents", "reputation", "legacy", "challenges", "history", "experience", "quests", "pastquests"];

/// How far a character is in its level, when that was recorded. All zero at the highest one.
#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Experience {
    pub now: i64,
    pub most: i64,
    pub rested: i64,
    /// In an inn or a city, where rested XP grows four times as fast.
    pub resting: bool,
}

impl Quest {
    pub fn state_name(&self) -> &'static str {
        QUEST_STATES.iter().find(|(key, _)| *key == self.state).unwrap_or(&QUEST_STATES[0]).1
    }
}

/// How far a quest in the log is: what the addon calls it, and what people read.
pub const QUEST_STATES: [(&str, &str); 3] = [("active", "In progress"), ("ready", "Ready to hand in"), ("failed", "Failed")];

/// A quest in the log.
#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Quest {
    pub id: i64,
    pub name: String,
    pub level: i64,
    /// The heading it has in the game's log.
    pub group: Option<String>,
    pub state: String,
    pub steps: Vec<Step>,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Step {
    pub text: String,
    pub have: i64,
    pub most: i64,
    pub done: bool,
}

impl Experience {
    /// More rested XP than usual would tell about a Legacy talent, so it only goes with those.
    pub fn usual(&self) -> Experience {
        Experience { rested: self.rested.min(self.most * 3 / 2), ..self.clone() }
    }

    /// Nothing here can be more than there is.
    pub fn new(now: i64, most: i64, rested: i64, resting: bool) -> Experience {
        let most = most.clamp(0, 100_000_000);
        Experience { now: now.clamp(0, most), most, rested: rested.clamp(0, most * 3), resting: resting && most > 0 }
    }
}

/// One of a character's three class trees or three Legacy trees, with the talents that have points.
#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct TalentTree {
    pub id: i64,
    pub name: String,
    /// Which of two sets of talents it belongs to, and whether that one is in use. Not for Legacy.
    pub set: i64,
    pub active: bool,
    pub icon: Option<i64>,
    /// Points this character spent here. How many are left would tell about the whole
    /// Battle.net account, so the addon doesn't record it.
    pub spent: i64,
    pub talents: Vec<Talent>,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Talent {
    pub id: i64,
    pub name: String,
    pub icon: Option<i64>,
    pub rank: i64,
    pub max: i64,
    /// Where it is in the tree.
    pub x: i64,
    pub y: i64,
    pub about: Option<String>,
    /// The talents an arrow goes to. Only known for how a class looks, not for a character.
    #[serde(skip_serializing_if = "Vec::is_empty")]
    pub to: Vec<i64>,
}

/// How a faction thinks of one character. The addon leaves out what counts for a whole account.
#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Reputation {
    pub id: i64,
    pub name: String,
    pub group: String,
    /// From 1, hated, to 8, exalted.
    pub standing: i64,
    /// What the game calls that.
    pub label: String,
    /// How far along it is, and out of how many. Both 0 at the end.
    pub value: i64,
    pub most: i64,
}

/// Finished by all characters of a Battle.net account together, so it's shared on its own.
#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Challenges {
    pub points: i64,
    pub most: Option<i64>,
    pub done: Vec<Challenge>,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Challenge {
    pub id: i64,
    pub name: String,
    pub category: String,
    /// The group its category is in, or nothing when the category is itself a group.
    pub group: Option<String>,
    pub points: i64,
    pub icon: Option<i64>,
    pub about: Option<String>,
    /// What it asks for. Only known from this computer's own game.
    pub needs: Vec<Need>,
    /// The place in the game's list.
    pub order: i64,
    /// Finished by the character itself, and not by another one.
    pub mine: bool,
    /// When that was, in days since 1970. Never kept for what another character finished.
    pub day: Option<i64>,
}

/// One thing a `Challenge` asks for, and how many times if it's counted.
#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Need {
    pub name: String,
    pub most: Option<i64>,
}

/// A quest or a boss that a `Milestone` consists of.
#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Deed {
    pub name: String,
    /// "done", "active" while it's in the quest log, "skipped" when a later quest took its
    /// place, or "missing".
    pub state: String,
}

impl Deed {
    pub fn new(name: impl Into<String>, state: Option<&str>) -> Self {
        let state = state.filter(|s| ["done", "active", "skipped"].contains(s)).unwrap_or("missing");
        Deed { name: name.into(), state: state.into() }
    }
}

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
    /// What it consists of, by name. Empty when there is nothing to list, or when it was
    /// recorded by an older version.
    pub parts: Vec<Deed>,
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
            "talents" => self.talents.iter().all(|t| t.talents.is_empty()),
            "reputation" => self.reputation.is_empty(),
            "legacy" => self.legacy.iter().all(|t| t.talents.is_empty()),
            "challenges" => self.challenges.done.is_empty() && self.challenges.points == 0,
            "history" => self.history.is_empty(),
            "experience" => self.experience.most == 0,
            "quests" => self.quests.is_empty(),
            "pastquests" => self.pastquests.is_empty(),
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
        let own = self.scanned.get(part).or_else(|| self.scanned.get("character").filter(|_| matches!(part, "gold" | "info")));
        own.copied().unwrap_or_else(|| self.last_seen())
    }

    /// When the copy of a part that is here was recorded, or None without one. What
    /// claims to come from the future proves nothing.
    fn held(&self, part: &str) -> Option<i64> {
        if !self.recorded(part) || self.private.iter().any(|p| p == part) {
            return None;
        }
        let now = SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_secs() as i64);
        Some(self.part_seen(part)).map(|at| if at > now + 300 { 0 } else { at })
    }

    /// Replaces every part that `other`, a copy of the same character, has a newer one of.
    fn take_newer(&mut self, other: Character) {
        let newer: Vec<&str> = PARTS.iter().chain(&["gold", "info"]).copied().filter(|p| other.held(p) > self.held(p)).collect();
        let has = |part: &str| newer.contains(&part);
        if has("professions") || has("recipes") {
            let (ranks, lists) = (if has("professions") { &other } else { &*self }, if has("recipes") { &other } else { &*self });
            let mut all: Vec<Profession> = ranks.professions.iter().filter(|p| p.max_rank > 0).map(|p| Profession { recipes: Vec::new(), ..p.clone() }).collect();
            for p in lists.professions.iter().filter(|p| !p.recipes.is_empty()) {
                match all.iter_mut().find(|known| known.name == p.name) {
                    Some(known) => known.recipes = p.recipes.clone(),
                    None => all.push(Profession { rank: 0, max_rank: 0, ..p.clone() }),
                }
            }
            sort_professions(&mut all);
            self.professions = all;
        }
        for part in &newer {
            self.scanned.insert(part.to_string(), other.part_seen(part));
            self.unrecorded.retain(|p| p != part);
            self.private.retain(|p| p != part);
        }
        let has = |part: &str| newer.contains(&part);
        if has("info") {
            (self.name, self.surname, self.level) = (other.name, other.surname, other.level);
            (self.race, self.class, self.class_file) = (other.race, other.class, other.class_file);
            (self.faction, self.guild) = (other.faction, other.guild);
            self.picture = other.picture.or(self.picture.take());
        }
        if has("gold") {
            (self.money, self.gold_day) = (other.money, other.gold_day);
        }
        if has("gear") {
            self.gear = other.gear;
        }
        if has("bags") {
            self.bags = other.bags;
        }
        if has("bank") {
            self.bank = other.bank;
        }
        if has("mail") {
            (self.mail, self.mail_total) = (other.mail, other.mail_total);
        }
        if has("progress") {
            self.progress = other.progress;
        }
        if has("talents") {
            self.talents = other.talents;
        }
        if has("reputation") {
            self.reputation = other.reputation;
        }
        if has("legacy") {
            self.legacy = other.legacy;
        }
        if has("challenges") {
            self.challenges = other.challenges;
            self.challenge_steps = other.challenge_steps;
        }
        if has("history") {
            self.history = other.history;
        }
        if has("experience") {
            self.experience = other.experience;
        }
        if has("quests") {
            self.quests = other.quests;
        }
        if has("pastquests") {
            self.pastquests = other.pastquests;
        }
    }

    /// When the game last recorded anything. The gold history doesn't count: it is worked
    /// out from older gold, also for characters nobody played.
    pub fn last_seen(&self) -> i64 {
        self.scanned.iter().filter(|(part, _)| *part != "history").map(|(_, at)| *at).max().unwrap_or(0)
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
        data.legacy = trees(db.get("legacyTrees"));
        for (key, v) in db.get("talentTrees").entries() {
            if let Key::Str(class) = key {
                data.talents.insert(class.clone(), trees(v));
            }
        }
        data.challenges = db.get("challenges").numbered().filter_map(|(id, v)| Some((id, challenge(id, v)?))).collect();
        for (key, v) in db.get("characters").entries() {
            if let (Key::Str(guid), Some(name)) = (key, v.get("name").str()) {
                data.characters.push(character(guid, name, v));
            }
        }
        name_challenges(&mut data.characters, &data.challenges);
        data.name_quests(&quest_names(db.get("questNames")));
        data.friends = db.get("friends").numbered().map(|(_, f)| live_friend(f, &data)).collect();
        data.saved_by = db.get("addonVersion").str().filter(|v| version_number(v).is_some());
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

    /// Everything from some of the owner's accounts. The game only saves an account when
    /// it logs out, so another account that was playing at the same time can have
    /// received something newer over the game. Each part comes from its newest copy.
    pub fn together<'a>(accounts: impl IntoIterator<Item = &'a Data>) -> Data {
        let accounts: Vec<&Data> = accounts.into_iter().collect();
        let mut all = Data::default();
        for account in &accounts {
            all.merge((*account).clone());
        }
        for account in &accounts {
            all.freshen(account);
        }
        all
    }

    /// Takes what is newer in the copies `from` got of the accounts in here. Only what
    /// both sides called the owner's own counts, and never an account that isn't here.
    pub fn freshen(&mut self, from: &Data) {
        for live in from.friends.iter().filter(|f| f.own) {
            let known = |guid: &str| self.characters.iter().find(|m| m.guid == guid);
            let Some(account) = live.data.characters.iter().find_map(|c| known(&c.guid)).map(|c| c.account.clone()) else { continue };
            let mut data = Data { friends: Vec::new(), ..live.data.clone() };
            // What came over the game has its own numbers for recipes.
            let mut ids: HashMap<(String, Option<i64>), i64> = self.recipes.iter().map(|(id, r)| ((r.name.clone(), r.item_id), *id)).collect();
            let mut renumbered = HashMap::new();
            for (id, recipe) in std::mem::take(&mut data.recipes) {
                let mine = *ids.entry((recipe.name.clone(), recipe.item_id)).or_insert(-1 - id.abs());
                renumbered.insert(id, mine);
                data.recipes.insert(mine, recipe);
            }
            for c in &mut data.characters {
                c.account = account.clone();
                for p in &mut c.professions {
                    p.recipes = p.recipes.iter().filter_map(|id| renumbered.get(id).copied()).collect();
                    p.recipes.sort_unstable();
                }
                // Without a time it hasn't arrived yet.
                for part in PARTS {
                    if !c.scanned.contains_key(part) && c.recorded(part) {
                        c.unrecorded.push(part.into());
                    }
                }
                if !c.scanned.contains_key("gold") {
                    c.private.push("gold".into());
                }
            }
            self.merge(data);
        }
    }

    /// Adds another account's data. The most recent copy of each part of a character wins.
    pub fn merge(&mut self, other: Data) {
        let better_list = other.challenge_list() > self.challenge_list();
        for (id, item) in other.items {
            let known = self.items.entry(id).or_default();
            if known.name.is_none() {
                *known = item;
            }
        }
        for (id, recipe) in other.recipes {
            self.recipes.entry(id).or_insert(recipe);
        }
        if self.legacy.is_empty() {
            self.legacy = other.legacy;
        }
        for (class, trees) in other.talents {
            // Older addons didn't record the arrows.
            let arrows = |trees: &[TalentTree]| trees.iter().any(|t| t.talents.iter().any(|one| !one.to.is_empty()));
            match self.talents.get(&class) {
                Some(known) if arrows(known) || !arrows(&trees) => {}
                _ => drop(self.talents.insert(class, trees)),
            }
        }
        // Addons before 0.27 didn't record the groups and what each one asks for. Accounts that
        // weren't played since still have such a list, so length alone says nothing.
        if better_list {
            self.challenges = other.challenges;
        }
        for (id, about) in other.quests {
            self.quests.entry(id).or_insert(about);
        }
        for (link, lines) in other.tooltips {
            self.tooltips.entry(link).or_insert(lines);
        }
        for c in other.characters {
            match self.characters.iter_mut().find(|mine| mine.guid == c.guid) {
                Some(mine) => mine.take_newer(c),
                None => self.characters.push(c),
            }
        }
        for done in self.characters.iter_mut().flat_map(|c| &mut c.challenges.done) {
            if let Some(known) = self.challenges.get(&done.id).filter(|known| known.name == done.name && done.needs.is_empty()) {
                (done.category, done.group, done.needs, done.order) = (known.category.clone(), known.group.clone(), known.needs.clone(), known.order);
            }
        }
        self.sort();
    }

    /// How good the list of challenges is: with the groups of the game, then the newest one.
    fn challenge_list(&self) -> (bool, bool, i64) {
        let detailed = self.challenges.values().any(|one| one.group.is_some() || !one.needs.is_empty());
        let newest = self.characters.iter().filter_map(|c| c.scanned.get("challenges")).max();
        (!self.challenges.is_empty(), detailed, newest.copied().unwrap_or(0))
    }

    /// `names` has those the list doesn't, or not in the language of that game.
    fn name_quests(&mut self, names: &BTreeMap<i64, String>) {
        for (id, _) in self.characters.iter().flat_map(|c| &c.pastquests) {
            self.quests.entry(*id).or_insert_with(|| {
                let mut about = quests::known(*id).cloned().unwrap_or_default();
                if let Some(name) = names.get(id) {
                    about.name = name.clone();
                } else if about.name.is_empty() {
                    about.name = format!("Quest {id}");
                }
                about
            });
        }
    }

    fn sort(&mut self) {
        self.characters
            .sort_by(|a, b| b.level.cmp(&a.level).then_with(|| a.full_name().cmp(&b.full_name())));
    }
}

fn live_friend(v: &Value, known: &Data) -> LiveFriend {
    let mut data = Data::default();
    let mut names = BTreeMap::new();
    for (key, c) in v.get("characters").entries() {
        if let (Key::Str(guid), Some(name)) = (key, c.get("name").str()) {
            names.extend(quest_names(c.get("pastquests").get("names")));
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
    name_challenges(&mut data.characters, &known.challenges);
    data.name_quests(&names);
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
    let number = |n: &String| (8..=32).contains(&n.len()) && n.bytes().all(|b| b.is_ascii_hexdigit());
    let listed = |v: &Value| -> Vec<String> { v.entries().filter_map(|(key, _)| if let Key::Str(name) = key { Some(name.clone()) } else { None }).collect() };
    let numbers = v.get("mySecret").str().into_iter().chain(listed(v.get("also"))).filter(number).collect();
    let (theirs, told) = (v.get("theirSecret").str().filter(number), listed(v.get("told")));
    LiveFriend { numbers, theirs, told, added: v.get("added").str().unwrap_or_default(), label: v.get("label").str(), own, at: v.get("at").int(), sections, data }
}

fn trees(v: &Value) -> Vec<TalentTree> {
    let talent = |t: &Value| {
        Some(Talent {
            id: t.get("id").int().unwrap_or(0),
            name: t.get("name").str()?,
            icon: t.get("icon").int(),
            rank: t.get("rank").int().unwrap_or(0),
            max: t.get("max").int().unwrap_or(1),
            x: t.get("x").int().unwrap_or(0),
            y: t.get("y").int().unwrap_or(0),
            about: t.get("about").str().map(|text| plain(&text)).filter(|text| !text.is_empty()),
            to: t.get("to").numbered().filter_map(|(_, id)| id.int()).collect(),
        })
    };
    v.numbered()
        .filter_map(|(_, t)| {
            Some(TalentTree {
                id: t.get("id").int().unwrap_or(0),
                name: t.get("name").str()?,
                set: t.get("set").int().unwrap_or(0),
                active: t.get("active").truthy(),
                icon: t.get("icon").int(),
                spent: t.get("spent").int().unwrap_or(0),
                talents: t.get("talents").numbered().filter_map(|(_, one)| talent(one)).collect(),
            })
        })
        .collect()
}

fn challenge(id: i64, v: &Value) -> Option<Challenge> {
    Some(Challenge {
        id,
        name: plain(&v.get("name").str()?),
        category: v.get("category").str().unwrap_or_default(),
        group: v.get("group").str(),
        points: v.get("points").int().unwrap_or(0),
        icon: v.get("icon").int(),
        about: v.get("about").str().map(|text| plain(&text)).filter(|text| !text.is_empty()),
        needs: v
            .get("needs")
            .numbered()
            .filter_map(|(_, need)| Some(Need { name: plain(&need.get("name").str()?), most: need.get("most").int().filter(|most| *most > 0) }))
            .collect(),
        order: v.get("order").int().unwrap_or(0),
        ..Default::default()
    })
}

/// Characters only have the numbers of what they finished.
fn name_challenges(characters: &mut [Character], known: &BTreeMap<i64, Challenge>) {
    for done in characters.iter_mut().map(|c| &mut c.challenges.done) {
        *done = done.iter().filter_map(|one| Some(Challenge { mine: one.mine, day: one.day, ..known.get(&one.id)?.clone() })).collect();
        done.sort_by_key(|one| one.order);
    }
}

fn quest_names(v: &Value) -> BTreeMap<i64, String> {
    v.numbered().filter_map(|(id, name)| Some((id, name.str()?))).collect()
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

fn history_row(row: &Value) -> Option<(i64, i64)> {
    let mut parts = row.numbered().filter_map(|(_, v)| v.int());
    Some((parts.next()?, parts.next()?))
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
        gold_day: v.get("goldDay").int().unwrap_or(0),
        history: v.get("history").numbered().filter_map(|(_, row)| history_row(row)).collect(),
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
                    parts: a.get("parts").numbered().filter_map(|(_, p)| Some(Deed::new(p.get("name").str()?, p.get("state").str().as_deref()))).collect(),
                })
            })
            .collect(),
        talents: trees(v.get("talents")),
        experience: {
            let one = v.get("experience");
            let number = |key: &str| one.get(key).int().unwrap_or(0);
            Experience::new(number("now"), number("most"), number("rested"), one.get("resting").truthy())
        },
        quests: v
            .get("quests")
            .numbered()
            .filter_map(|(_, q)| {
                Some(Quest {
                    id: q.get("id").int()?,
                    name: q.get("name").str()?,
                    level: q.get("level").int().unwrap_or(0),
                    group: q.get("group").str().filter(|group| !group.is_empty()),
                    state: QUEST_STATES.iter().find(|(key, _)| q.get("state").str().as_deref() == Some(key)).unwrap_or(&QUEST_STATES[0]).0.into(),
                    steps: q
                        .get("steps")
                        .numbered()
                        .filter_map(|(_, s)| {
                            let number = |key: &str| s.get(key).int().unwrap_or(0);
                            Some(Step { text: plain(&s.get("text").str()?), have: number("have"), most: number("most"), done: s.get("done").truthy() })
                        })
                        .collect(),
                })
            })
            .collect(),
        pastquests: {
            let past = v.get("pastquests");
            let days: HashMap<i64, i64> = past.get("days").numbered().filter_map(|(id, day)| Some((id, day.int()?))).collect();
            past.get("ids").numbered().filter_map(|(_, id)| id.int()).map(|id| (id, days.get(&id).copied().unwrap_or(0))).collect()
        },
        reputation: v
            .get("reputation")
            .numbered()
            .filter_map(|(_, r)| {
                Some(Reputation {
                    id: r.get("id").int().unwrap_or(0),
                    name: r.get("name").str()?,
                    group: r.get("group").str().unwrap_or_default(),
                    standing: r.get("standing").int().unwrap_or(4),
                    label: r.get("label").str().unwrap_or_default(),
                    value: r.get("value").int().unwrap_or(0),
                    most: r.get("most").int().unwrap_or(0),
                })
            })
            .collect(),
        legacy: trees(v.get("legacy")),
        challenges: Challenges {
            points: v.get("challenges").get("points").int().unwrap_or(0),
            most: v.get("challenges").get("most").int(),
            done: v
                .get("challenges")
                .get("done")
                .numbered()
                .filter_map(|(_, d)| Some(Challenge { id: d.get("id").int()?, mine: d.get("mine").truthy(), day: d.get("day").int().filter(|_| d.get("mine").truthy()), ..Default::default() }))
                .collect(),
        },
        challenge_steps: v
            .get("challengeSteps")
            .numbered()
            .map(|(id, steps)| (id, steps.numbered().filter_map(|(at, have)| Some((at, have.int()?))).collect()))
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
