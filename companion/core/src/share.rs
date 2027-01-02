//! What a person chose to share, and the sheet tabs that come out of it.
use crate::gold;
use crate::model::{is_secondary, Character, Data, Stack, FULL_PICTURE, PARTS};
use crate::quests;
use crate::visual::Canvas;
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;

/// The version of the app, the addon and the sheets. `versions check` sets it.
pub const VERSION: &str = "0.33.0";

/// Which tabs and columns the sheets of this app have, and how they look. Only apps read
/// this number: each compares it with its own, so it stays a plain number that goes up.
/// `versions check` raises it when any of that changes, and existing sheets are then
/// laid out again.
pub const LAYOUT: u32 = 24;

/// Which characters a sheet holds.
#[derive(Debug, Clone, Copy, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum Scope {
    /// Everyone, including characters recorded later.
    All,
    /// Everyone on the WoW accounts in `accounts`, including later ones.
    Accounts,
    /// Only those in `characters`. The default, so a missing choice shares nobody.
    #[default]
    Characters,
}

/// What happened to a sheet that isn't in the person's Google Drive any more.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub enum Gone {
    /// It can still be put back.
    Trashed,
    /// Deleted for good, or it belongs to another Google account.
    Missing,
}

/// One Google Sheet, with its own choice of characters and sections.
#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(default, rename_all = "camelCase")]
pub struct Share {
    pub id: String,
    pub name: String,
    pub scope: Scope,
    pub accounts: Vec<String>,
    pub characters: Vec<String>,
    /// Characters left out, whatever the scope says.
    pub skip: Vec<String>,
    /// Characters the person has decided about. Others are offered for this sheet.
    pub known: Vec<String>,
    pub gear: bool,
    pub bags: bool,
    pub bank: bool,
    pub mail: bool,
    pub professions: bool,
    pub recipes: bool,
    pub progress: bool,
    pub talents: bool,
    pub reputation: bool,
    pub legacy: bool,
    /// What the whole Battle.net account finished, which says more than the characters in the sheet.
    pub challenges: bool,
    /// Each character's gold, with totals for the characters in this sheet only.
    pub gold: bool,
    /// What it was at the end of each day. Only goes with the gold.
    pub history: bool,
    /// How far each character is in its level, and its rested XP.
    pub experience: bool,
    /// The quests each character is on.
    pub quests: bool,
    /// The quests each character finished.
    pub pastquests: bool,
    /// WoW accounts that share something else than the choices above: their
    /// parts, "gold" included.
    pub own: BTreeMap<String, Vec<String>>,
    /// Adds a column with the name the person gave each WoW account.
    pub account_names: bool,
    /// Update the sheet whenever the game saves new data.
    pub auto: bool,
    pub sheet_id: Option<String>,
    /// It was deleted in Google. Nothing is written until the person chooses what to do,
    /// or puts it back.
    pub gone: Option<Gone>,
    /// The Google file's name, when it has to differ from `name`: people the
    /// sheet is shared with can see it.
    pub title: Option<String>,
    /// What the sheet held after its last update.
    pub published_sum: Option<String>,
    pub published_at: Option<i64>,
    /// Something other than new game data changed what belongs in the sheet.
    pub stale: bool,
    /// How version 0.1.0 stored the scope. Read once, never written.
    #[serde(skip_serializing)]
    pub all_characters: Option<bool>,
    /// Goes into the sheet, see `connect`. The app fills it in.
    pub public_key: Option<String>,
    /// Tells friends from the game whose sheet it is, see `connect::marks`. Filled in for
    /// each update.
    #[serde(skip)]
    pub marks: Option<String>,
    /// The sheet version it was last updated with.
    pub layout: Option<u32>,
    /// Choices saved by a newer app. Kept, so going back a version loses nothing.
    #[serde(flatten)]
    pub rest: BTreeMap<String, serde_json::Value>,
}

impl Share {
    pub fn upgrade(&mut self) {
        if let Some(all) = self.all_characters.take() {
            self.scope = if all { Scope::All } else { Scope::Characters };
        }
    }

    /// Whether this sheet has a part of this character.
    pub fn shares(&self, c: &Character, part: &str) -> bool {
        match self.own.get(&c.account) {
            Some(parts) => {
                let has = |part: &str| parts.iter().any(|p| p == part);
                has(part) && (part != "history" || has("gold"))
            }
            None => self.usually(part),
        }
    }

    /// What was chosen in the game about a character this sheet didn't have yet.
    /// Returns whether it is news.
    pub fn decide(&mut self, guid: &str, wanted: bool) -> bool {
        if self.known.iter().any(|g| g == guid) {
            return false;
        }
        self.known.push(guid.into());
        if !wanted {
            self.skip.push(guid.into());
        } else {
            self.skip.retain(|g| g != guid);
            if self.scope == Scope::Characters && !self.characters.iter().any(|g| g == guid) {
                self.characters.push(guid.into());
            }
            self.stale = true;
        }
        true
    }

    /// The choice for every account without its own.
    pub fn usually(&self, part: &str) -> bool {
        match part {
            "gear" => self.gear,
            "bags" => self.bags,
            "bank" => self.bank,
            "mail" => self.mail,
            "professions" => self.professions,
            "recipes" => self.recipes,
            "progress" => self.progress,
            "talents" => self.talents,
            "reputation" => self.reputation,
            "legacy" => self.legacy,
            "challenges" => self.challenges,
            "gold" => self.gold,
            "history" => self.history && self.gold,
            "experience" => self.experience,
            "quests" => self.quests,
            "pastquests" => self.pastquests,
            _ => false,
        }
    }

    pub fn includes(&self, c: &Character) -> bool {
        if self.skip.contains(&c.guid) {
            return false;
        }
        match self.scope {
            Scope::All => true,
            Scope::Accounts => self.accounts.contains(&c.account),
            Scope::Characters => self.characters.contains(&c.guid),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Serialize)]
#[serde(untagged)]
pub enum Cell {
    Text(String),
    Number(f64),
    /// An item name, colored by quality.
    Item(String, Option<i64>),
    /// Days since 1970.
    Day(i64),
    /// The name of a quest, which leads to the page with its number.
    Quest(String, i64),
}

#[derive(Debug, Clone, PartialEq)]
pub struct Tab {
    /// Fixed per kind of tab, so an update finds the tab it wrote before.
    pub id: i64,
    /// Unlike that of any other tab, the drawn ones too, or Google refuses the whole update.
    pub title: &'static str,
    pub header: Vec<&'static str>,
    pub rows: Vec<Vec<Cell>>,
}

/// Every tab id this app may create. A tab that is no longer wanted is removed.
pub const TAB_IDS: [i64; 15] = [71001, 71002, 71003, 71004, 71005, 71006, 71007, 71008, 71009, 71010, 71011, 71012, 71013, 71014, 71015];

pub const SLOTS: [(i64, &str); 19] = [
    (1, "Head"), (2, "Neck"), (3, "Shoulder"), (15, "Back"), (5, "Chest"), (4, "Shirt"), (19, "Tabard"),
    (9, "Wrist"), (10, "Hands"), (6, "Waist"), (7, "Legs"), (8, "Feet"), (11, "Ring 1"), (12, "Ring 2"),
    (13, "Trinket 1"), (14, "Trinket 2"), (16, "Main hand"), (17, "Off hand"), (18, "Ranged"),
];

/// The game's item qualities, in order. Friends' apps read these names back.
pub const QUALITIES: [&str; 6] = ["Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary"];

fn quality(q: Option<i64>) -> Cell {
    text(q.and_then(|q| QUALITIES.get(q as usize)).copied().unwrap_or_default())
}

/// Between the lines of a tooltip. Friends' apps split on it.
pub const LINE_BREAK: &str = " · ";

fn details(data: &Data, stack: &Stack) -> Cell {
    let lines = data.tooltip(stack).iter().map(|l| match &l.right {
        Some(right) => format!("{}  {right}", l.left),
        None => l.left.clone(),
    });
    text(lines.collect::<Vec<_>>().join(LINE_BREAK))
}

/// Where Google starts counting days: this many before 1970.
pub const FIRST_DAY: i64 = 25_569;

/// Columns that only friends' apps read. They are in the sheet, but hidden.
pub const FOR_THE_APP: [&str; 7] = ["Icon", "Picture", PLACE, SHEET_VERSION, CONNECTION, MARKS, CHECK];
pub const SHEET_VERSION: &str = "Sheet version";
/// The sheet's public key, see `connect`. Worth nothing to whoever reads it.
pub const CONNECTION: &str = "Connection";
/// By which friends from the game recognize whose sheet it is, see `connect::marks`.
pub const MARKS: &str = "Recognized by";
/// Tells friends' apps whether someone changed the sheet by hand.
pub const CHECK: &str = "Check";

/// What the "What's shared" tab says about a part. Friends' apps read these back.
pub const SHARED: &str = "Shared";
pub const EMPTY: &str = "Shared, but empty";
pub const NOT_RECORDED: &str = "Not recorded yet";
pub const NOT_SHARED: &str = "Not shared";

pub const ONE_NEEDS_IT: &str = "One in the group";
const ALL_NEED_IT: &str = "Everyone";

fn text(s: impl Into<String>) -> Cell {
    Cell::Text(s.into())
}
fn optional(s: &Option<String>) -> Cell {
    text(s.clone().unwrap_or_default())
}
fn number(n: i64) -> Cell {
    Cell::Number(n as f64)
}

/// The columns with the quests or bosses of a progress row, and what they are called there.
pub const DEEDS: [(&str, &str); 4] = [("done", "Finished"), ("active", "In the quest log"), ("missing", "Missing"), ("skipped", "Skipped")];
/// Quests have commas in their names.
pub const BETWEEN: &str = "; ";

/// Where a talent belongs: the tree, its number there, and its place.
pub const PLACE: &str = "Place";
pub const ALL_POINTS: &str = "Points earned by the whole account";
pub const BY_THIS_ONE: &str = "This character";
pub const BY_ANOTHER: &str = "Another character";

/// The columns of the experience, and where someone logged out: rested XP grows faster in an inn.
pub const XP: [&str; 4] = ["XP", "XP for the level", "Rested XP", "Logged out in"];
pub const RESTING: &str = "An inn or city";
const AWAY: &str = "The wild";

/// For someone with two sets of talents.
pub const IN_USE: &str = "In use";
pub const OTHER_SET: &str = "Other set";

fn deeds(a: &crate::model::Milestone, state: &str) -> String {
    a.parts.iter().filter(|p| p.state == state).map(|p| p.name.as_str()).collect::<Vec<_>>().join(BETWEEN)
}

/// The game's own number of a quest, which friends' apps go by.
pub const QUEST_NUMBER: &str = "Quest number";
/// Google takes only so much at once. This is a dozen characters who did nearly everything.
const MOST_PAST: usize = 20_000;

/// "Wolves slain 3/10; Speak with Marshal 1/1"
fn objectives(q: &crate::model::Quest) -> String {
    let count = |s: &crate::model::Step| if s.most > 0 { (s.have, s.most) } else { (i64::from(s.done), 1) };
    q.steps.iter().map(|s| (s, count(s))).map(|(s, (have, most))| format!("{} {have}/{most}", s.text)).collect::<Vec<_>>().join(BETWEEN)
}

/// A bank is often much older than the bags. Friends' apps use these to keep the
/// newest copy of each part.
pub const PART_TIMES: [(&str, &str); 16] = [
    ("gear", "Gear recorded"),
    ("bags", "Bags recorded"),
    ("bank", "Bank recorded"),
    ("mail", "Mail recorded"),
    ("professions", "Professions recorded"),
    ("recipes", "Recipes recorded"),
    ("progress", "Progress recorded"),
    ("talents", "Talents recorded"),
    ("reputation", "Reputation recorded"),
    ("legacy", "Legacy recorded"),
    ("challenges", "Challenges recorded"),
    ("gold", "Gold recorded"),
    ("history", "Gold history recorded"),
    ("experience", "Experience recorded"),
    ("quests", "Quest log recorded"),
    ("pastquests", "Quest history recorded"),
];

/// "2026-12-27 17:05 UTC", which people can read and friends' apps can too.
pub(crate) fn time(at: i64) -> String {
    if at <= 0 {
        return String::new();
    }
    // Civil date from days since 1970 (Howard Hinnant's algorithm).
    let days = at.div_euclid(86_400) + 719_468;
    let era = days.div_euclid(146_097);
    let doe = days.rem_euclid(146_097);
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let (day, month) = (doy - (153 * mp + 2) / 5 + 1, if mp < 10 { mp + 3 } else { mp - 9 });
    let year = yoe + era * 400 + i64::from(month <= 2);
    let clock = at.rem_euclid(86_400);
    format!("{year:04}-{month:02}-{day:02} {:02}:{:02} UTC", clock / 3600, clock / 60 % 60)
}

/// The other way around. Anything that isn't such a time is None.
pub fn read_time(text: &str) -> Option<i64> {
    let (date, clock) = text.strip_suffix(" UTC")?.split_once(' ')?;
    let mut parts = date.split('-').map(|p| p.parse::<i64>().ok());
    let (year, month, day) = (parts.next()??, parts.next()??, parts.next()??);
    let (hour, minute) = clock.split_once(':')?;
    let (hour, minute): (i64, i64) = (hour.parse().ok()?, minute.parse().ok()?);
    if !(1970..3000).contains(&year) || !(1..=12).contains(&month) || !(1..=31).contains(&day) || !(0..24).contains(&hour) || !(0..60).contains(&minute) {
        return None;
    }
    let y = if month <= 2 { year - 1 } else { year };
    let (era, yoe) = (y / 400, y % 400);
    let doy = (153 * (if month > 2 { month - 3 } else { month + 9 }) + 2) / 5 + day - 1;
    let days = era * 146_097 + yoe * 365 + yoe / 4 - yoe / 100 + doy - 719_468;
    Some(days * 86_400 + hour * 3600 + minute * 60)
}

/// Only what was recorded on the accounts in this sheet. Item details from
/// another account could otherwise fill gaps and give that account away.
pub fn data_for(accounts: &BTreeMap<String, Data>, everyone: &Data, share: &Share) -> Data {
    // `everyone` leaves out the accounts that are turned off.
    let chosen = accounts.iter().filter(|(id, _)| everyone.characters.iter().any(|c| c.account == **id && share.includes(c)));
    // Newer copies that only an account outside this sheet has stay out as well: the
    // sheet would otherwise change whenever that account was played.
    Data::together(chosen.map(|(_, account)| account))
}

/// The same for the same tabs, so a sheet isn't touched when nothing in it
/// changed: Google shows when a file was last edited, and that would tell when
/// an account that isn't shared was played. A new `LAYOUT` changes it, so
/// existing sheets follow.
pub fn checksum(tabs: &[Tab], canvases: &[Canvas]) -> String {
    let sum = format!("{LAYOUT} {tabs:?}{canvases:?}").bytes().fold(0xcbf2_9ce4_8422_2325_u64, |sum, b| (sum ^ u64::from(b)).wrapping_mul(0x0100_0000_01b3));
    format!("{sum:016x}")
}

/// `names` maps each WoW account to the name the person gave it.
pub fn tabs(data: &Data, share: &Share, names: &BTreeMap<String, String>) -> Vec<Tab> {
    let chosen: Vec<&Character> = data.characters.iter().filter(|c| share.includes(c)).collect();
    let having = |part: &'static str| chosen.iter().copied().filter(move |c| share.shares(c, part));
    let any = |part: &'static str| having(part).next().is_some() || (chosen.is_empty() && share.usually(part));
    let item = |s: &Stack| Cell::Item(data.item_name(s), data.items.get(&s.id).and_then(|i| i.quality));
    let info = |s: &Stack| data.items.get(&s.id).cloned().unwrap_or_default();
    let icon = |s: &Stack| info(s).icon.map_or(text(""), number);

    let mut tabs = vec![Tab {
        id: TAB_IDS[0],
        title: "Characters",
        header: vec!["Character", "Level", "Race", "Class", "Faction", "Guild"],
        rows: chosen
            .iter()
            .map(|c| {
                vec![
                    text(c.full_name()),
                    number(c.level),
                    optional(&c.race),
                    optional(&c.class),
                    optional(&c.faction),
                    optional(&c.guild),
                ]
            })
            .collect(),
    }];
    if any("experience") {
        tabs[0].header.extend(XP);
        for (row, c) in tabs[0].rows.iter_mut().zip(&chosen) {
            let one = if share.shares(c, "legacy") { c.experience.clone() } else { c.experience.usual() };
            // Nothing at the highest level.
            if share.shares(c, "experience") && one.most > 0 {
                row.extend([number(one.now), number(one.most), number(one.rested), text(if one.resting { RESTING } else { AWAY })]);
            } else {
                row.extend([text(""), text(""), text(""), text("")]);
            }
        }
    }
    if any("gold") {
        tabs[0].header.push("Gold");
        for (row, c) in tabs[0].rows.iter_mut().zip(&chosen) {
            row.push(if share.shares(c, "gold") { Cell::Number(c.money as f64 / 10_000.0) } else { text("") });
        }
    }

    // One account's name alone would only hint that there are more.
    let account_names = share.account_names && chosen.iter().any(|c| c.account != chosen[0].account);
    if account_names {
        tabs[0].header.push("Account");
        for (row, c) in tabs[0].rows.iter_mut().zip(&chosen) {
            row.push(optional(&names.get(&c.account).cloned()));
        }
    }

    if chosen.iter().any(|c| c.picture.is_some()) {
        tabs[0].header.push("Picture");
        for (row, c) in tabs[0].rows.iter_mut().zip(&chosen) {
            row.push(text(c.picture.as_ref().map(|p| format!("{p}{FULL_PICTURE}")).unwrap_or_default()));
        }
    }

    if any("gear") {
        let mut rows = Vec::new();
        for c in having("gear") {
            for (slot, slot_name) in SLOTS {
                if let Some(s) = c.gear.get(&slot) {
                    let level = info(s).item_level.map_or(text(""), number);
                    rows.push(vec![text(c.full_name()), text(slot_name), item(s), level, quality(info(s).quality), details(data, s), icon(s)]);
                }
            }
        }
        tabs.push(Tab { id: TAB_IDS[1], title: "Gear", header: vec!["Character", "Slot", "Item", "Item level", "Quality", "Details", "Icon"], rows });
    }

    if any("bags") || any("bank") || any("mail") {
        let mut rows = Vec::new();
        for c in &chosen {
            let mut places: Vec<(&str, Vec<&Stack>)> = Vec::new();
            if share.shares(c, "bags") {
                places.push(("Bags", c.bags.iter().flat_map(|b| b.slots.values()).collect()));
            }
            if share.shares(c, "bank") {
                places.push(("Bank", c.bank.iter().flat_map(|b| b.slots.values()).collect()));
            }
            if share.shares(c, "mail") {
                // Only the items: senders and subjects are other people's words.
                places.push(("Mail", c.mail.iter().flat_map(|m| m.items.iter()).collect()));
            }
            for (place, stacks) in places {
                // Several stacks of one item in one place become one row.
                let mut totals: BTreeMap<(String, i64), (&Stack, i64)> = BTreeMap::new();
                for s in stacks {
                    totals.entry((data.item_name(s), s.id)).or_insert((s, 0)).1 += s.count;
                }
                for (s, count) in totals.into_values() {
                    let i = info(s);
                    rows.push(vec![
                        item(s),
                        number(count),
                        text(c.full_name()),
                        text(place),
                        optional(&i.kind),
                        optional(&i.sub_kind),
                        quality(i.quality),
                        details(data, s),
                        icon(s),
                    ]);
                }
            }
        }
        tabs.push(Tab {
            id: TAB_IDS[2],
            title: "Items",
            header: vec!["Item", "Count", "Character", "Where", "Type", "Kind", "Quality", "Details", "Icon"],
            rows,
        });
    }

    if any("professions") {
        let rows = having("professions")
            .flat_map(|c| {
                c.professions
                    .iter()
                    .map(|p| vec![text(c.full_name()), text(&p.name), number(p.rank), number(p.max_rank)])
            })
            .collect();
        tabs.push(Tab {
            id: TAB_IDS[3],
            title: "Professions",
            header: vec!["Character", "Profession", "Skill", "Maximum"],
            rows,
        });
    }

    if any("recipes") {
        let mut crafters: BTreeMap<(bool, &str, i64), Vec<String>> = BTreeMap::new();
        for c in having("recipes") {
            for p in &c.professions {
                for recipe in &p.recipes {
                    crafters.entry((is_secondary(p.id, &p.name), &p.name, *recipe)).or_default().push(c.full_name());
                }
            }
        }
        let rows = crafters
            .into_iter()
            .map(|((_, profession, id), who)| {
                let recipe = data.recipes.get(&id).cloned().unwrap_or_default();
                let made = Stack { id: recipe.item_id.unwrap_or(0), ..Default::default() };
                let materials: Vec<String> = recipe
                    .reagents
                    .iter()
                    .map(|r| format!("{} × {}", r.count, data.item_name(r)))
                    .collect();
                vec![
                    Cell::Item(recipe.name, info(&made).quality),
                    text(profession),
                    text(who.join(", ")),
                    text(materials.join(", ")),
                    quality(info(&made).quality),
                    details(data, &made),
                    info(&made).icon.or(recipe.icon).map_or(text(""), number),
                ]
            })
            .collect();
        tabs.push(Tab {
            id: TAB_IDS[4],
            title: "Recipes",
            header: vec!["Recipe", "Profession", "Who can make it", "Materials", "Quality", "Details", "Icon"],
            rows,
        });
    }

    if any("progress") {
        let rows = having("progress")
            .flat_map(|c| c.progress.iter().filter(|a| !a.is_untouched()).map(move |a| (c, a)))
            .map(|(c, a)| {
                vec![
                    text(c.full_name()),
                    text(a.group_name()),
                    text(&a.name),
                    text(a.state_name()),
                    if a.steps > 0 { number(a.step) } else { text("") },
                    if a.steps > 0 { number(a.steps) } else { text("") },
                    a.week.map_or(text(""), number),
                    text(a.reset.map(time).unwrap_or_default()),
                    optional(&a.note),
                    text(&a.key),
                    text(if !a.is_key() { "" } else if a.one { ONE_NEEDS_IT } else { ALL_NEED_IT }),
                    a.icon.map_or(text(""), number),
                    text(deeds(a, "done")),
                    text(deeds(a, "active")),
                    text(deeds(a, "missing")),
                    text(deeds(a, "skipped")),
                ]
            })
            .collect();
        tabs.push(Tab {
            id: TAB_IDS[7],
            title: "Progress list",
            header: vec!["Character", "Kind", "What", "Status", "Done", "Out of", "Done this week", "Week ends", "Next", "Details", "Who needs it", "Icon", DEEDS[0].1, DEEDS[1].1, DEEDS[2].1, DEEDS[3].1],
            rows,
        });
    }

    if any("talents") {
        let rows = having("talents")
            .flat_map(|c| c.talents.iter().flat_map(move |tree| tree.talents.iter().map(move |one| (c, tree, one))))
            .map(|(c, tree, one)| {
                vec![
                    text(c.full_name()),
                    text(if tree.active { IN_USE } else { OTHER_SET }),
                    text(&tree.name),
                    text(&one.name),
                    number(one.rank),
                    number(one.max),
                    number(tree.spent),
                    optional(&one.about),
                    one.icon.map_or(text(""), number),
                    text(format!("{} {} {} {} {} {}", tree.id, one.id, one.x, one.y, tree.set, tree.icon.unwrap_or(0))),
                ]
            })
            .collect();
        tabs.push(Tab {
            id: TAB_IDS[10],
            title: "Talents list",
            header: vec!["Character", "Set", "Tree", "Talent", "Points", "Maximum", "Points in tree", "Details", "Icon", PLACE],
            rows,
        });
    }

    if any("reputation") {
        let rows = having("reputation")
            .flat_map(|c| c.reputation.iter().map(move |r| (c, r)))
            .map(|(c, r)| {
                let far = |n: i64| if r.most > 0 { number(n) } else { text("") };
                vec![text(c.full_name()), text(&r.group), text(&r.name), text(&r.label), far(r.value), far(r.most), text(format!("{} {}", r.id, r.standing))]
            })
            .collect();
        tabs.push(Tab { id: TAB_IDS[11], title: "Reputation list", header: vec!["Character", "Kind", "Faction", "Standing", "Reputation", "Out of", PLACE], rows });
    }

    if any("legacy") {
        let rows = having("legacy")
            .flat_map(|c| c.legacy.iter().flat_map(move |tree| tree.talents.iter().map(move |one| (c, tree, one))))
            .map(|(c, tree, one)| {
                vec![
                    text(c.full_name()),
                    text(&tree.name),
                    text(&one.name),
                    number(one.rank),
                    number(one.max),
                    number(tree.spent),
                    optional(&one.about),
                    one.icon.map_or(text(""), number),
                    text(format!("{} {} {} {}", tree.id, one.id, one.x, one.y)),
                ]
            })
            .collect();
        tabs.push(Tab {
            id: TAB_IDS[8],
            title: "Legacy talents",
            header: vec!["Character", "Tree", "Talent", "Points", "Maximum", "Points in tree", "Details", "Icon", PLACE],
            rows,
        });
    }

    if any("challenges") {
        // The first row of a character has what the whole account earned.
        let rows = having("challenges")
            .filter(|c| c.recorded("challenges"))
            .flat_map(|c| {
                let all = &c.challenges;
                let most = all.most.map(|most| format!("Out of {most}"));
                let earned = vec![text(c.full_name()), text(""), text(""), text(ALL_POINTS), number(all.points), text(""), text(""), optional(&most), text("")];
                std::iter::once(earned).chain(all.done.iter().map(move |one| {
                    vec![
                        text(c.full_name()),
                        text(one.group.as_ref().unwrap_or(&one.category)),
                        text(&one.category),
                        text(&one.name),
                        number(one.points),
                        text(if one.mine { BY_THIS_ONE } else { BY_ANOTHER }),
                        one.day.filter(|_| one.mine).map_or(text(""), Cell::Day),
                        optional(&one.about),
                        one.icon.map_or(text(""), number),
                    ]
                }))
            })
            .collect();
        tabs.push(Tab {
            id: TAB_IDS[9],
            title: "Legacy challenges",
            header: vec!["Character", "Group", "Kind", "Challenge", "Points", "Finished by", "Finished on", "Details", "Icon"],
            rows,
        });
    }

    if any("history") {
        // The last row of each is the gold they have now.
        let rows = having("history")
            .filter(|c| c.recorded("history"))
            .flat_map(|c| gold::points(c).into_iter().map(move |(day, copper)| vec![text(c.full_name()), Cell::Day(day), Cell::Number(copper as f64 / 10_000.0)]))
            .collect();
        tabs.push(Tab { id: TAB_IDS[12], title: "Gold history", header: vec!["Character", "Day", "Gold"], rows });
    }

    if any("quests") {
        let rows = having("quests")
            .flat_map(|c| c.quests.iter().map(move |q| (c, q)))
            .map(|(c, q)| {
                let place = q.group.clone().or_else(|| quests::known(q.id).map(|about| about.place.clone()));
                let level = if q.level > 0 { number(q.level) } else { text("") };
                vec![text(c.full_name()), Cell::Quest(q.name.clone(), q.id), level, optional(&place), text(q.state_name()), text(objectives(q)), number(q.id)]
            })
            .collect();
        tabs.push(Tab { id: TAB_IDS[13], title: "Quest log", header: vec!["Character", "Quest", "Level", "Where", "Status", "Objectives", QUEST_NUMBER], rows });
    }

    if any("pastquests") {
        let mut rows = Vec::new();
        for c in having("pastquests") {
            let mut past: Vec<_> = c.pastquests.iter().enumerate().map(|(order, (id, day))| (order, *id, *day, data.quests.get(id).cloned().unwrap_or_default())).collect();
            // The newest first, then those without a day by place.
            past.sort_by(|a, b| {
                let undated = |one: &(usize, i64, i64, quests::About)| (one.2 == 0, if one.2 == 0 { 0 } else { usize::MAX - one.0 });
                undated(a).cmp(&undated(b)).then_with(|| (&a.3.place, a.3.level, &a.3.name, a.1).cmp(&(&b.3.place, b.3.level, &b.3.name, b.1)))
            });
            for (_, id, day, about) in past {
                let level = if about.level > 0 { number(about.level) } else { text("") };
                let day = if day > 0 { Cell::Day(day) } else { text("") };
                rows.push(vec![text(c.full_name()), Cell::Quest(about.name, id), level, text(about.place), day, number(id)]);
            }
        }
        rows.truncate(MOST_PAST);
        tabs.push(Tab { id: TAB_IDS[14], title: "Quest history", header: vec!["Character", "Quest", "Level", "Where", "Finished on", QUEST_NUMBER], rows });
    }

    if having("gold").count() > 1 {
        let gold = |copper: i64| Cell::Number(copper as f64 / 10_000.0);
        let mut accounts: BTreeMap<&str, i64> = BTreeMap::new();
        for c in having("gold") {
            *accounts.entry(names.get(&c.account).map_or("", String::as_str)).or_default() += c.money;
        }
        let mut rows = Vec::new();
        // Which account someone is on is a choice of its own.
        let by_account = account_names && accounts.len() > 1;
        if by_account {
            rows.extend(accounts.iter().map(|(name, copper)| vec![text(*name), gold(*copper)]));
        }
        rows.push(vec![text("Total"), gold(accounts.values().sum())]);
        tabs.push(Tab { id: TAB_IDS[5], title: "Gold", header: vec![if by_account { "Account" } else { "Characters" }, "Gold"], rows });
    }

    // Friends who share in the game too see whichever copy is newer.
    // A missing bank could be private, never opened or empty. This says which.
    let yes_no = |on: bool| text(if on { SHARED } else { NOT_SHARED });
    let state = |c: &Character, part: &str| match () {
        _ if !share.shares(c, part) => NOT_SHARED,
        _ if !c.recorded(part) => NOT_RECORDED,
        _ if c.is_empty(part) => EMPTY,
        _ => SHARED,
    };
    tabs.push(Tab {
        id: TAB_IDS[6],
        title: "What's shared",
        header: ["Character", "Gear", "Bags", "Bank", "Mail", "Professions", "Recipes", "Progress", "Talents", "Reputation", "Legacy talents", "Legacy challenges", "Gold history", "Experience", "Quest log", "Quest history", "Gold", "Last recorded", SHEET_VERSION]
            .into_iter()
            .chain(PART_TIMES.map(|(_, title)| title))
            .chain([CONNECTION, MARKS])
            .collect(),
        rows: chosen
            .iter()
            .enumerate()
            .map(|(row, c)| {
                std::iter::once(text(c.full_name()))
                    .chain(PARTS.iter().map(|part| text(state(c, part))))
                    .chain([yes_no(share.shares(c, "gold")), text(time(c.last_seen())), number(LAYOUT.into())])
                    .chain(PART_TIMES.map(|(part, _)| {
                        let there = share.shares(c, part) && c.recorded(part);
                        text(if there { time(c.part_seen(part)) } else { String::new() })
                    }))
                    // Long, so only once.
                    .chain([optional(&share.public_key), if row == 0 { optional(&share.marks) } else { text("") }])
                    .collect()
            })
            .collect(),
    });
    tabs
}
