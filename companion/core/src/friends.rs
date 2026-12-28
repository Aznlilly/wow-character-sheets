//! Reads a sheet this app published on a friend's computer back into characters.
//! People can edit their sheets, so columns are found by name and anything
//! unexpected is skipped.
use crate::model::{is_secondary, picture_from_link, Challenge, Character, Deed, TalentTree, Milestone, Reputation, Talent, Container, Data, ItemInfo, Line, Message, Profession, Recipe, Stack, PROGRESS_GROUPS, PROGRESS_STATES, DONE, PARTS};
use crate::share::{read_time, ALL_POINTS, BETWEEN, BY_THIS_ONE, DEEDS, IN_USE, LAYOUT, SHEET_VERSION, LINE_BREAK, NOT_RECORDED, NOT_SHARED, ONE_NEEDS_IT, PART_TIMES, PLACE, QUALITIES, SLOTS, TAB_IDS};
use serde::{Deserialize, Serialize};
use serde_json::Value;
use std::collections::{BTreeMap, HashMap};

/// The cells of a published sheet, by tab id.
#[derive(Debug, Clone, Default, Serialize, Deserialize)]
pub struct Sheet {
    pub title: String,
    pub tabs: BTreeMap<i64, Vec<Vec<Value>>>,
}

#[derive(Debug, Clone, Default, Serialize)]
pub struct Shared {
    /// The Google Sheet's own name, which tells one person's sheets apart.
    pub title: String,
    pub data: Data,
    /// The parts the friend chose to share, so the rest isn't shown as empty.
    pub sections: Vec<&'static str>,
    /// Made by a newer app: what this one knows is shown, the rest is left out.
    pub newer: bool,
}

/// Google file ids. Anything else must not end up in a path or an address.
pub fn valid_id(id: &str) -> bool {
    (20..=100).contains(&id.len()) && id.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
}

/// Finds the file id in a pasted link, or takes the text as an id.
pub fn id_from_link(text: &str) -> Option<String> {
    let text = text.trim();
    let id = match text.split_once("/d/") {
        Some((_, rest)) => rest.split(['/', '?', '#']).next()?,
        None => text,
    };
    valid_id(id).then(|| id.to_string())
}

struct Table<'a> {
    columns: HashMap<String, usize>,
    rows: &'a [Vec<Value>],
}

impl<'a> Table<'a> {
    fn new(cells: &'a [Vec<Value>]) -> Option<Table<'a>> {
        let (header, rows) = cells.split_first()?;
        let columns = header.iter().enumerate().filter_map(|(i, v)| Some((v.as_str()?.trim().to_string(), i))).collect();
        Some(Table { columns, rows })
    }
    fn has(&self, column: &str) -> bool {
        self.columns.contains_key(column)
    }
    fn text(&self, row: &[Value], column: &str) -> Option<String> {
        let text = match row.get(*self.columns.get(column)?)? {
            Value::String(s) => s.trim().to_string(),
            Value::Number(n) => n.to_string(),
            _ => return None,
        };
        (!text.is_empty()).then_some(text)
    }
    fn number(&self, row: &[Value], column: &str) -> Option<f64> {
        match row.get(*self.columns.get(column)?)? {
            Value::Number(n) => n.as_f64(),
            Value::String(s) => s.trim().parse().ok(),
            _ => None,
        }
    }
    fn int(&self, row: &[Value], column: &str) -> i64 {
        self.number(row, column).map_or(0, |n| n as i64)
    }
}

/// Sheets hold names, not the game's item ids, so each name gets its own number.
#[derive(Default)]
struct Items {
    ids: HashMap<String, i64>,
    known: BTreeMap<i64, ItemInfo>,
    tooltips: BTreeMap<String, Vec<Line>>,
}

impl Items {
    fn id(&mut self, name: &str) -> i64 {
        let next = self.ids.len() as i64 + 1;
        let id = *self.ids.entry(name.to_string()).or_insert(next);
        self.known.entry(id).or_insert_with(|| ItemInfo { name: Some(name.to_string()), ..Default::default() });
        id
    }
    /// Returns the link that leads to the row's tooltip, if it has one.
    fn describe(&mut self, id: i64, table: &Table, row: &[Value]) -> Option<String> {
        let item = self.known.entry(id).or_default();
        if let Some(q) = table.text(row, "Quality").and_then(|q| QUALITIES.iter().position(|known| *known == q)) {
            item.quality = Some(q as i64);
        }
        item.item_level = item.item_level.or(table.number(row, "Item level").map(|n| n as i64));
        item.kind = item.kind.take().or(table.text(row, "Type"));
        item.sub_kind = item.sub_kind.take().or(table.text(row, "Kind"));
        item.icon = item.icon.or(table.number(row, "Icon").map(|n| n as i64));
        let details = table.text(row, "Details")?;
        let lines = details.split(LINE_BREAK).map(|l| match l.split_once("  ") {
            Some((left, right)) => Line { left: left.into(), right: Some(right.into()), ..Default::default() },
            None => Line { left: l.into(), ..Default::default() },
        });
        let link = format!("row:{}", self.tooltips.len());
        self.tooltips.insert(link.clone(), lines.collect());
        Some(link)
    }
}

/// "3 × Wool Cloth, 1 × Coarse Thread". Item names can contain commas too.
fn materials(text: &str, items: &mut Items) -> Vec<Stack> {
    let mut found: Vec<(i64, String)> = Vec::new();
    for part in text.split(", ") {
        let counted = part.split_once(" × ").and_then(|(n, name)| Some((n.trim().parse().ok()?, name.to_string())));
        match (counted, found.last_mut()) {
            (Some(material), _) => found.push(material),
            (None, Some((_, name))) => *name = format!("{name}, {part}"),
            (None, None) => {}
        }
    }
    found.into_iter().map(|(count, name)| Stack { id: items.id(&name), count, ..Default::default() }).collect()
}

/// Apps up to 0.14.0 took some empty slots for "Item 0", and sheets can still say so.
fn item_of(table: &Table, row: &[Value]) -> Option<String> {
    table.text(row, "Item").filter(|name| name != "Item 0")
}

pub fn read(sheet_id: &str, sheet: &Sheet) -> Result<Shared, String> {
    let table = |tab: usize| sheet.tabs.get(&TAB_IDS[tab]).and_then(|cells| Table::new(cells));
    let people = table(0)
        .filter(|t| t.has("Character"))
        .ok_or("That sheet wasn't made by Character Sheets.")?;

    let mut characters: Vec<Character> = Vec::new();
    let mut index: HashMap<String, usize> = HashMap::new();
    for row in people.rows {
        let Some(full) = people.text(row, "Character") else { continue };
        if index.contains_key(&full) {
            continue;
        }
        let (name, surname) = match full.split_once(' ') {
            Some((name, surname)) => (name.to_string(), Some(surname.to_string())),
            None => (full.clone(), None),
        };
        let class = people.text(row, "Class");
        index.insert(full.clone(), characters.len());
        characters.push(Character {
            guid: format!("{sheet_id}:{full}"),
            picture: people.text(row, "Picture").and_then(|link| picture_from_link(&link)),
            // The name the friend gave their WoW account, when they share it.
            account: people.text(row, "Account").unwrap_or_default(),
            name,
            surname,
            level: people.int(row, "Level"),
            class_file: class.as_ref().map(|c| c.to_uppercase().replace(' ', "")),
            class,
            race: people.text(row, "Race"),
            faction: people.text(row, "Faction"),
            guild: people.text(row, "Guild"),
            money: people.number(row, "Gold").map_or(0, |g| (g * 10_000.0).round() as i64),
            ..Default::default()
        });
    }

    let mut sections = Vec::new();
    if people.has("Gold") {
        sections.push("gold");
    }
    let states = table(6);
    for (part, tab, column) in
        PARTS.iter().zip([1, 2, 2, 2, 3, 4, 7, 10, 11, 8, 9]).zip(["Gear", "Bags", "Bank", "Mail", "Professions", "Recipes", "Progress", "Talents", "Reputation", "Legacy talents", "Legacy challenges"]).map(|((p, t), c)| (*p, t, c))
    {
        let Some(contents) = table(tab) else { continue };
        let shared = match &states {
            Some(t) => t.rows.iter().any(|r| t.text(r, column).is_some_and(|state| state != NOT_SHARED)),
            // Without that tab, a place in the item list counts once something is in it.
            None => tab != 2 || contents.rows.iter().any(|r| contents.text(r, "Where").as_deref() == Some(column)),
        };
        if !shared {
            continue;
        }
        sections.push(part);
        for row in states.iter().flat_map(|t| t.rows) {
            let state = states.as_ref().and_then(|t| Some((index.get(&t.text(row, "Character")?)?, t.text(row, column)?)));
            if let Some((&who, state)) = state {
                if state == NOT_RECORDED {
                    characters[who].unrecorded.push(part.to_string());
                } else if state == NOT_SHARED {
                    characters[who].private.push(part.to_string());
                }
            }
        }
    }
    if let Some(t) = &states {
        for row in t.rows {
            let at = t.text(row, "Last recorded").and_then(|time| read_time(&time));
            if let (Some(who), Some(at)) = (t.text(row, "Character").and_then(|who| index.get(&who).copied()), at) {
                characters[who].scanned.insert("sheet".into(), at);
            }
            // Sheets before version 10 only have the one time.
            if let Some(&who) = t.text(row, "Character").and_then(|who| index.get(&who)) {
                for (part, title) in PART_TIMES {
                    if let Some(at) = t.text(row, title).and_then(|time| read_time(&time)) {
                        characters[who].scanned.insert(part.into(), at);
                    }
                }
            }
            if let (Some(who), Some(NOT_SHARED)) = (t.text(row, "Character").and_then(|who| index.get(&who).copied()), t.text(row, "Gold").as_deref()) {
                if people.has("Gold") {
                    characters[who].private.push("gold".into());
                }
            }
        }
    }
    if people.has("Account") {
        sections.push("account");
    }
    // Sheets from before version 5 don't say which one they are.
    let newer = states.as_ref().is_some_and(|t| t.rows.iter().any(|r| t.int(r, SHEET_VERSION) > i64::from(LAYOUT)));
    let mut items = Items::default();

    if let Some(t) = table(1) {
        for row in t.rows {
            let (Some(who), Some(slot), Some(item)) = (t.text(row, "Character"), t.text(row, "Slot"), item_of(&t, row)) else { continue };
            let (Some(&who), Some((slot, _))) = (index.get(&who), SLOTS.iter().find(|(_, name)| *name == slot)) else { continue };
            let id = items.id(&item);
            let link = items.describe(id, &t, row);
            characters[who].gear.insert(*slot, Stack { id, count: 1, name: None, link });
        }
    }

    if let Some(t) = table(2) {
        for row in t.rows {
            let (Some(who), Some(place), Some(item)) = (t.text(row, "Character"), t.text(row, "Where"), item_of(&t, row)) else { continue };
            let Some(&who) = index.get(&who) else { continue };
            let id = items.id(&item);
            let link = items.describe(id, &t, row);
            let stack = Stack { id, count: t.int(row, "Count").max(1), name: None, link };
            let c = &mut characters[who];
            let places = match place.as_str() {
                "Bags" => &mut c.bags,
                "Bank" => &mut c.bank,
                "Mail" => {
                    if c.mail.is_empty() {
                        c.mail.push(Message { subject: Some("Items in the mail".into()), ..Default::default() });
                    }
                    c.mail[0].items.push(stack);
                    continue;
                }
                _ => continue,
            };
            if places.is_empty() {
                places.push(Container::default());
            }
            places[0].size += 1;
            let slot = places[0].size;
            places[0].slots.insert(slot, stack);
        }
    }

    if let Some(t) = table(3) {
        for row in t.rows {
            let (Some(who), Some(name)) = (t.text(row, "Character"), t.text(row, "Profession")) else { continue };
            let Some(&who) = index.get(&who) else { continue };
            characters[who].professions.push(Profession {
                id: 0,
                name,
                rank: t.int(row, "Skill"),
                max_rank: t.int(row, "Maximum"),
                recipes: Vec::new(),
            });
        }
    }

    if let Some(t) = table(7) {
        for row in t.rows {
            let (Some(who), Some(name)) = (t.text(row, "Character"), t.text(row, "What")) else { continue };
            let Some(&who) = index.get(&who) else { continue };
            // The words back to what the addon calls them.
            let known = |names: &[(&str, &str)], column: &str| {
                let text = t.text(row, column);
                names.iter().find(|(_, name)| Some(*name) == text.as_deref()).map(|(key, _)| key.to_string())
            };
            characters[who].progress.push(Milestone {
                name,
                key: t.text(row, "Details").unwrap_or_default(),
                group: known(&PROGRESS_GROUPS, "Kind").unwrap_or_default(),
                state: known(&PROGRESS_STATES, "Status").or_else(|| (t.text(row, "Status").as_deref() == Some(DONE)).then(|| "ready".into())).unwrap_or_else(|| "none".into()),
                step: t.int(row, "Done"),
                steps: t.int(row, "Out of"),
                note: t.text(row, "Next"),
                icon: t.number(row, "Icon").map(|n| n as i64),
                one: t.text(row, "Who needs it").as_deref() == Some(ONE_NEEDS_IT),
                bank: false,
                week: t.number(row, "Done this week").map(|n| n as i64),
                reset: t.text(row, "Week ends").and_then(|time| read_time(&time)),
                parts: DEEDS
                    .iter()
                    .flat_map(|(state, column)| {
                        let names = t.text(row, column).unwrap_or_default();
                        names.split(BETWEEN).filter(|n| !n.is_empty()).map(|n| Deed::new(n, Some(state))).collect::<Vec<_>>()
                    })
                    .collect(),
            });
        }
    }

    if let Some(t) = table(10) {
        for row in t.rows {
            let (Some(who), Some(tree), Some(name)) = (t.text(row, "Character"), t.text(row, "Tree"), t.text(row, "Talent")) else { continue };
            let Some(&who) = index.get(&who) else { continue };
            let place: Vec<i64> = t.text(row, PLACE).unwrap_or_default().split(' ').filter_map(|n| n.parse().ok()).collect();
            let [id, talent, x, y, set, picture] = place[..] else { continue };
            let trees = &mut characters[who].talents;
            let at = trees.iter().position(|one| (one.id, one.set) == (id, set)).unwrap_or_else(|| {
                let active = t.text(row, "Set").as_deref() == Some(IN_USE);
                trees.push(TalentTree { id, name: tree, set, active, icon: Some(picture).filter(|n| *n > 0), spent: t.int(row, "Points in tree"), ..Default::default() });
                trees.len() - 1
            });
            let icon = t.number(row, "Icon").map(|n| n as i64);
            trees[at].talents.push(Talent { id: talent, name, icon, rank: t.int(row, "Points"), max: t.int(row, "Maximum"), x, y, about: t.text(row, "Details") });
        }
    }

    if let Some(t) = table(11) {
        for row in t.rows {
            let (Some(who), Some(name)) = (t.text(row, "Character"), t.text(row, "Faction")) else { continue };
            let Some(&who) = index.get(&who) else { continue };
            let place: Vec<i64> = t.text(row, PLACE).unwrap_or_default().split(' ').filter_map(|n| n.parse().ok()).collect();
            let [id, standing] = place[..] else { continue };
            let (group, label) = (t.text(row, "Kind").unwrap_or_default(), t.text(row, "Standing").unwrap_or_default());
            characters[who].reputation.push(Reputation { id, name, group, standing, label, value: t.int(row, "Reputation"), most: t.int(row, "Out of") });
        }
    }

    if let Some(t) = table(8) {
        for row in t.rows {
            let (Some(who), Some(tree), Some(name)) = (t.text(row, "Character"), t.text(row, "Tree"), t.text(row, "Talent")) else { continue };
            let Some(&who) = index.get(&who) else { continue };
            let place: Vec<i64> = t.text(row, PLACE).unwrap_or_default().split(' ').filter_map(|n| n.parse().ok()).collect();
            let [id, talent, x, y] = place[..] else { continue };
            let trees = &mut characters[who].legacy;
            let at = trees.iter().position(|one| one.id == id).unwrap_or_else(|| {
                trees.push(TalentTree { id, name: tree, spent: t.int(row, "Points in tree"), ..Default::default() });
                trees.len() - 1
            });
            let icon = t.number(row, "Icon").map(|n| n as i64);
            trees[at].talents.push(Talent { id: talent, name, icon, rank: t.int(row, "Points"), max: t.int(row, "Maximum"), x, y, about: t.text(row, "Details") });
        }
    }

    if let Some(t) = table(9) {
        for (order, row) in t.rows.iter().enumerate() {
            let (Some(who), Some(name)) = (t.text(row, "Character"), t.text(row, "Challenge")) else { continue };
            let Some(&who) = index.get(&who) else { continue };
            let all = &mut characters[who].challenges;
            let (points, about) = (t.int(row, "Points"), t.text(row, "Details"));
            if name == ALL_POINTS {
                (all.points, all.most) = (points, about.and_then(|text| text.rsplit(' ').next()?.parse().ok()));
                continue;
            }
            let mine = t.text(row, "Finished by").as_deref() == Some(BY_THIS_ONE);
            let icon = t.number(row, "Icon").map(|n| n as i64);
            // Below zero, so it's never taken for one of the game's own numbers.
            all.done.push(Challenge { id: -1 - order as i64, name, category: t.text(row, "Kind").unwrap_or_default(), points, icon, about, order: order as i64, mine });
        }
    }

    let mut recipes = BTreeMap::new();
    if let Some(t) = table(4) {
        for (number, row) in t.rows.iter().enumerate() {
            let (Some(name), Some(profession), Some(who)) = (t.text(row, "Recipe"), t.text(row, "Profession"), t.text(row, "Who can make it")) else { continue };
            let made = items.id(&name);
            if let Some(link) = items.describe(made, &t, row) {
                let lines = items.tooltips[&link].clone();
                items.tooltips.insert(format!("item:{made}"), lines);
            }
            let id = number as i64 + 1;
            let reagents = materials(&t.text(row, "Materials").unwrap_or_default(), &mut items);
            recipes.insert(id, Recipe { name, item_id: Some(made), icon: None, reagents });
            for who in who.split(", ") {
                let Some(&who) = index.get(who) else { continue };
                let known = &mut characters[who].professions;
                match known.iter_mut().find(|p| p.name == profession) {
                    Some(p) => p.recipes.push(id),
                    None => known.push(Profession { name: profession.clone(), recipes: vec![id], ..Default::default() }),
                }
            }
        }
    }
    // Only the known names move, because the sheet has them in order already and
    // may be in another language.
    characters.iter_mut().for_each(|c| c.professions.sort_by_key(|p| is_secondary(p.id, &p.name)));
    Ok(Shared { title: sheet.title.clone(), data: Data { characters, items: items.known, recipes, tooltips: items.tooltips, ..Default::default() }, sections, newer })
}
