//! The sheet tabs made to be looked at, with portraits, figures and item icons.
//! The plain tabs hold the same data for sorting, and friends' apps read those.
use crate::gold::{chart_days, chart_scale, points, Line};
use crate::model::{is_secondary, Challenge, Character, Data, Milestone, Reputation, Stack, Talent, TalentTree, FULL_PICTURE, PROGRESS_GROUPS, PROGRESS_STATES};
use crate::share::{time, Share, LAYOUT, SLOTS};
use serde::Serialize;
use std::collections::{BTreeMap, BTreeSet};

/// Every tab id used here, in the order of the tabs.
pub const CANVAS_IDS: [i64; 9] = [71101, 71102, 71103, 71104, 71105, 71106, 71107, 71108, 71109];
/// The same for charts.
pub const GRAPH_IDS: [i64; 4] = [71201, 71202, 71203, 71204];

/// A tab where every spot has its own place and look, instead of rows of data.
#[derive(Debug, Clone, PartialEq, Serialize)]
pub struct Canvas {
    pub id: i64,
    pub title: &'static str,
    /// Widths and heights in pixels.
    pub columns: Vec<i64>,
    pub rows: Vec<i64>,
    /// Later ones cover earlier ones.
    pub spots: Vec<Spot>,
    pub graphs: Vec<Graph>,
}

/// Lines over time, on top of the cells from `row` and `column` on.
#[derive(Debug, Clone, PartialEq, Serialize)]
pub struct Graph {
    pub id: i64,
    pub row: usize,
    pub column: usize,
    pub width: i64,
    pub height: i64,
    pub title: String,
    /// Filled down to the bottom, which is then nothing at all.
    pub area: bool,
    /// Days since 1970.
    pub days: Vec<i64>,
    pub lines: Vec<GraphLine>,
    /// Where the side begins and ends.
    pub bottom: f64,
    pub top: f64,
}

#[derive(Debug, Clone, PartialEq, Serialize)]
pub struct GraphLine {
    pub name: String,
    pub color: u32,
    /// In gold, for each of the days. None before the first record.
    pub values: Vec<Option<f64>>,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize)]
pub struct Spot {
    pub row: usize,
    pub column: usize,
    /// How many rows and columns it covers. They become one cell.
    pub rows: usize,
    pub columns: usize,
    pub content: Content,
    pub fill: Option<u32>,
    pub color: u32,
    pub size: i64,
    pub bold: bool,
    /// The typeface for names and titles.
    pub display: bool,
    /// 0 is left or top, 1 the middle, 2 right or bottom.
    pub across: usize,
    pub down: usize,
    pub wrap: bool,
    pub underline: Option<u32>,
    /// Shows when the pointer is on it.
    pub note: Option<String>,
}

#[derive(Debug, Clone, Default, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub enum Content {
    /// Only a color, so nothing is merged.
    #[default]
    Fill,
    Text(String),
    /// Pieces of one text, each in its own color.
    Colored(Vec<(String, u32)>),
    /// Always one of Blizzard's own picture addresses, built from numbers.
    Picture(String),
    /// A whole character, drawn larger than its spot, which cuts off the edges.
    Figure(String),
    /// How many of `BAR` squares are filled.
    Bar(usize),
    /// How many of `BAR` pieces of a level are done, how many more are rested, and how
    /// much is left for the levels after it, in percent.
    Level(usize, usize, i64),
}

/// How large a figure's picture is drawn. Blizzard's are 1600 by 1200, and out of
/// 48 real ones no character left the middle 820 by 820. The stage shows a bit more.
pub const FIGURE: [i64; 2] = [1000, 750];

pub const BAR: usize = 20;
/// Rested XP: a violet no class has, and a lighter one for its text.
pub const REST: u32 = 0x8B4DF0;
const REST_TEXT: u32 = 0xC3A5FF;
pub const BAR_REST: u32 = 0x3A3D42;
pub const BACK: u32 = 0x121314;
const PANEL: u32 = 0x1D1F22;
const TILE: u32 = 0x282B2F;
const TEXT: u32 = 0xF1EFE9;
const DIM: u32 = 0xA3A29C;
const GOLD: u32 = 0xF0C75E;
const GOOD: u32 = 0x63D08C;
const BAD: u32 = 0xFF8B7B;
/// Behind charts.
pub const PAPER: u32 = 0xF7F5F0;
/// For lines on it, always handed out in this order. Checked for people who see fewer colors.
const LINES: [u32; 7] = [0x257DE0, 0xF47230, 0x00B894, 0xF2A600, 0xEE7FAC, 0x008A17, 0x6A4CE2];
const OTHERS: u32 = 0x85837D;
const GOLD_LINE: u32 = 0xB07A00;

fn class_color(c: &Character) -> u32 {
    let class = c.class_file.as_deref().or(c.class.as_deref()).unwrap_or_default();
    match class.to_uppercase().as_str() {
        "WARRIOR" => 0xD0A67A,
        "PALADIN" => 0xF48CBA,
        "HUNTER" => 0xAAD372,
        "ROGUE" => 0xFFF468,
        "SHAMAN" => 0x4C9BF5,
        "MAGE" => 0x3FC7EB,
        "WARLOCK" => 0x9C9DF5,
        "DRUID" => 0xFF8A24,
        _ => TEXT,
    }
}

fn quality_color(quality: Option<i64>) -> u32 {
    match quality {
        Some(0) => 0x9D9D9D,
        Some(2) => 0x3FD65B,
        Some(3) => 0x4A9EFF,
        Some(4) => 0xB97AFF,
        Some(5) => 0xFF9433,
        _ => TEXT,
    }
}

/// `color` at `part` of 100 over the panel.
fn tint(color: u32, part: u32) -> u32 {
    [16, 8, 0].iter().fold(0, |all, shift| {
        let mix = (((color >> shift) & 255) * part + ((PANEL >> shift) & 255) * (100 - part)) / 100;
        all | mix << shift
    })
}

/// Names in their class colors, as many as fit in `room` letters, then how many more.
fn who(characters: &[&Character], room: usize) -> Vec<(String, u32)> {
    let (mut pieces, mut used) = (Vec::new(), 0);
    for (at, c) in characters.iter().enumerate() {
        let name = c.full_name();
        used += name.chars().count() + 2;
        if at > 0 && used > room {
            pieces.push((format!("  +{} more", characters.len() - at), DIM));
            break;
        }
        if at > 0 {
            pieces.push((", ".into(), DIM));
        }
        pieces.push((name, class_color(c)));
    }
    pieces
}

fn thousands(n: i64) -> String {
    let digits = n.to_string();
    let first = digits.len() % 3;
    let groups = digits.as_bytes()[first..].chunks(3).map(|c| std::str::from_utf8(c).unwrap());
    std::iter::once(&digits[..first]).chain(groups).filter(|g| !g.is_empty()).collect::<Vec<_>>().join(",")
}

fn money(copper: i64) -> String {
    match (copper / 10_000, copper / 100 % 100, copper % 100) {
        (0, 0, copper) => format!("{copper}c"),
        (0, silver, _) => format!("{silver}s"),
        (gold, 0, _) => format!("{}g", thousands(gold)),
        (gold, silver, _) => format!("{}g {silver}s", thousands(gold)),
    }
}

impl Canvas {
    fn new(at: usize, title: &'static str, columns: &[i64]) -> Canvas {
        Canvas { id: CANVAS_IDS[at], title, columns: columns.to_vec(), rows: vec![24], spots: Vec::new(), graphs: Vec::new() }
    }

    fn row(&mut self, height: i64) -> usize {
        self.rows.push(height);
        self.rows.len() - 1
    }

    fn put(&mut self, row: usize, column: usize, rows: usize, columns: usize, content: Content) -> &mut Spot {
        self.spots.push(Spot { row, column, rows, columns, content, color: TEXT, size: 10, down: 1, ..Default::default() });
        self.spots.last_mut().unwrap()
    }

    fn text(&mut self, row: usize, column: usize, columns: usize, text: impl Into<String>, size: i64, color: u32) -> &mut Spot {
        let spot = self.put(row, column, 1, columns, Content::Text(text.into()));
        (spot.size, spot.color) = (size, color);
        spot
    }

    fn fill(&mut self, row: usize, column: usize, rows: usize, columns: usize, color: u32) {
        self.put(row, column, rows, columns, Content::Fill).fill = Some(color);
    }

    /// An item's icon on a tile, with its name and details as the note.
    fn icon(&mut self, data: &Data, row: usize, column: usize, rows: usize, stack: &Stack, icon: Option<i64>) {
        let info = data.items.get(&stack.id);
        let content = match icon.or(info.and_then(|i| i.icon)) {
            Some(icon) => Content::Picture(format!("https://render.worldofwarcraft.com/forever-us/icons/56/{icon}.jpg")),
            None => Content::Text("?".into()),
        };
        let lines = data.tooltip(stack).iter().map(|l| match &l.right {
            Some(right) => format!("{}   {right}", l.left),
            None => l.left.clone(),
        });
        let note = std::iter::once(data.item_name(stack)).chain(lines).collect::<Vec<_>>().join("\n");
        let spot = self.put(row, column, rows, 1, content);
        (spot.fill, spot.across, spot.color, spot.note) = (Some(TILE), 1, DIM, Some(note));
        spot.underline = Some(quality_color(info.and_then(|i| i.quality)));
    }

    fn heading(&mut self, title: &str, columns: usize) -> usize {
        let row = self.row(52);
        self.text(row, 1, columns, title, 24, TEXT).display = true;
        row
    }

    /// The empty edge below everything, so the last row doesn't touch the end.
    fn done(mut self) -> Canvas {
        self.row(40);
        self
    }
}

fn about(c: &Character) -> String {
    let level = (c.level > 0).then(|| format!("Level {}", c.level));
    [level, c.race.clone(), c.class.clone()].into_iter().flatten().collect::<Vec<_>>().join(" ")
}

/// In UTC and saying so: a sheet has one clock for everyone who opens it.
fn saved(c: &Character) -> String {
    let at = time(c.last_seen());
    if at.is_empty() { at } else { format!("Saved {at}") }
}

fn average_level(data: &Data, c: &Character) -> Option<i64> {
    // A shirt and a tabard don't count.
    let worn = c.gear.iter().filter(|(slot, _)| !matches!(slot, 4 | 19));
    let levels: Vec<i64> = worn.map(|(_, s)| data.items.get(&s.id).and_then(|i| i.item_level).unwrap_or(0)).collect();
    let sum: i64 = levels.iter().sum();
    (sum > 0).then(|| (sum as f64 / levels.len() as f64).round() as i64)
}

/// The same choices as `share::tabs`: nothing here that isn't there as well.
pub fn canvases(data: &Data, share: &Share, names: &BTreeMap<String, String>) -> Vec<Canvas> {
    let chosen: Vec<&Character> = data.characters.iter().filter(|c| share.includes(c)).collect();
    if chosen.is_empty() {
        return Vec::new();
    }
    let shows = |c: &Character, part: &str| share.shares(c, part) && c.recorded(part) && !c.is_empty(part);
    let mut out = vec![overview(data, share, names, &chosen)];
    let armed: Vec<&Character> = chosen.iter().copied().filter(|c| shows(c, "gear")).collect();
    if !armed.is_empty() {
        out.push(armory(data, share, &armed));
    }
    if chosen.iter().any(|c| ["bags", "bank", "mail"].iter().any(|p| shows(c, p))) {
        out.push(storage(data, &chosen, &shows));
    }
    if chosen.iter().any(|c| shows(c, "professions") || shows(c, "recipes")) {
        out.push(crafting(data, &chosen, &shows));
    }
    let known: Vec<&Character> = chosen.iter().copied().filter(|c| shows(c, "progress")).collect();
    if !known.is_empty() {
        out.push(progress(&known));
    }
    let known: Vec<&Character> = chosen.iter().copied().filter(|c| shows(c, "talents")).collect();
    if !known.is_empty() {
        out.push(talents(data, &known));
    }
    let known: Vec<&Character> = chosen.iter().copied().filter(|c| shows(c, "reputation")).collect();
    if !known.is_empty() {
        out.push(reputation(&known));
    }
    out.extend(gold(share, names, &chosen));
    if chosen.iter().any(|c| shows(c, "legacy") || shows(c, "challenges")) {
        out.push(legacy(&chosen, &shows));
    }
    out
}

fn overview(data: &Data, share: &Share, names: &BTreeMap<String, String>, chosen: &[&Character]) -> Canvas {
    let mut page = Canvas::new(0, "Overview", &[24, 5, 76, 16, 290, 300, 110, 170, 16, 24]);
    let title = page.heading("Characters", 4);
    let golden: Vec<&Character> = chosen.iter().copied().filter(|c| share.shares(c, "gold")).collect();
    let sum = |some: &[&Character]| money(some.iter().map(|c| c.money).sum());
    if golden.len() > 1 {
        page.text(title, 5, 4, format!("{}  in all", sum(&golden)), 14, GOLD).across = 2;
    }
    let row = page.row(22);
    page.text(row, 1, 5, format!("Made by Character Sheets, sheet version {LAYOUT}"), 9, DIM).down = 0;
    // One account's name alone would only hint that there are more.
    let by_account = share.account_names && chosen.iter().any(|c| c.account != chosen[0].account);
    let accounts: Vec<Option<&String>> = if by_account {
        let mut seen: Vec<Option<&String>> = Vec::new();
        for c in chosen {
            if !seen.contains(&Some(&c.account)) {
                seen.push(Some(&c.account));
            }
        }
        seen
    } else {
        vec![None]
    };
    for account in accounts {
        let people: Vec<&Character> = chosen.iter().copied().filter(|c| account.is_none_or(|a| c.account == *a)).collect();
        if let Some(name) = account.and_then(|a| names.get(a)) {
            page.row(14);
            let row = page.row(34);
            page.text(row, 1, 4, name.as_str(), 15, TEXT).display = true;
            let golden: Vec<&Character> = people.iter().copied().filter(|c| share.shares(c, "gold")).collect();
            if golden.len() > 1 {
                page.text(row, 5, 4, sum(&golden), 11, GOLD).across = 2;
            }
        }
        for c in people {
            let color = class_color(c);
            page.row(10);
            let (row, below, last) = (page.row(38), page.row(22), page.row(24));
            page.fill(row, 1, 3, 8, tint(color, 14));
            page.fill(row, 1, 3, 1, color);
            if let Some(picture) = &c.picture {
                page.put(row, 2, 3, 1, Content::Picture(format!("{picture}-avatar.jpg"))).across = 1;
            } else {
                let spot = page.put(row, 2, 3, 1, Content::Text(c.name.chars().take(1).collect()));
                (spot.size, spot.display, spot.across, spot.color) = (28, true, 1, color);
            }
            let name = page.text(row, 4, 1, c.full_name(), 17, color);
            (name.display, name.down) = (true, 2);
            let guild = c.guild.as_ref().map(|g| format!("  <{g}>")).unwrap_or_default();
            page.text(below, 4, 1, about(c) + &guild, 9, DIM).down = 0;
            page.text(last, 4, 1, saved(c), 8, DIM).down = 0;
            // What it was then, and the text says so: a sheet can't work out how rested
            // someone is by now. That holds for someone who is still playing too.
            let open = share.shares(c, "legacy");
            let one = if open { c.experience.clone() } else { c.experience.usual() };
            let ranks = c.legacy.iter().filter(|_| open).flat_map(|t| &t.talents).find(|t| t.name == "Well Rested").map_or(0, |t| t.rank.clamp(0, 5));
            if share.shares(c, "experience") && one.most > 0 {
                let part = |n: i64| (n as usize * BAR + one.most as usize / 2) / one.most as usize;
                let done = part(one.now).min(BAR);
                let percent = |n: i64| n * 100 / one.most;
                // The highest level needs none.
                let over = if c.level < 59 { percent(one.now + one.rested - one.most).max(0) } else { 0 };
                let spot = page.put(last, 5, 1, 1, Content::Level(done, part(one.rested).min(BAR - done), over));
                (spot.color, spot.size, spot.down) = (color, 9, 0);
                let rest = if one.rested >= one.most * (150 + 6 * ranks) / 100 { format!("fully rested {}% when saved", percent(one.rested)) } else { format!("rested {}% when saved", percent(one.rested)) };
                let next = if c.level > 0 { format!(" to level {}", c.level + 1) } else { String::new() };
                let spot = page.put(last, 6, 1, 2, Content::Colored(vec![(format!("{}%{next}, ", percent(one.now)), DIM), (rest, if one.rested * 200 >= one.most { REST_TEXT } else { DIM })]));
                spot.size = 9;
                (spot.across, spot.down) = (2, 0);
            }
            if share.shares(c, "professions") {
                let known: Vec<_> = c.professions.iter().filter(|p| p.max_rank > 0).collect();
                let line = |some: &[&crate::model::Profession]| some.iter().map(|p| format!("{} {}", p.name, p.rank)).collect::<Vec<_>>().join(",  ");
                // Primary ones on the first line, the others below.
                let first = known.iter().filter(|p| !is_secondary(p.id, &p.name)).count();
                let half = if first == 0 { known.len().min(2) } else { first };
                page.text(row, 5, 1, line(&known[..half]), 10, TEXT).down = 2;
                page.text(below, 5, 1, line(&known[half..]), 9, DIM).down = 0;
            }
            let mut fact = |column: usize, value: String, label: &str, color: u32| {
                let spot = page.text(row, column, 1, value, 14, color);
                (spot.across, spot.down, spot.display) = (2, 2, true);
                let spot = page.text(below, column, 1, label, 9, DIM);
                (spot.across, spot.down) = (2, 0);
            };
            if let Some(level) = average_level(data, c).filter(|_| share.shares(c, "gear")) {
                fact(6, level.to_string(), "Item level", TEXT);
            }
            if share.shares(c, "gold") {
                fact(7, money(c.money), "Gold", GOLD);
            }
        }
    }
    page.done()
}

const LEFT: [i64; 8] = [1, 2, 3, 15, 5, 4, 19, 9];
const RIGHT: [i64; 8] = [10, 6, 7, 8, 11, 12, 13, 14];
const WEAPONS: [i64; 3] = [16, 17, 18];

fn armory(data: &Data, share: &Share, people: &[&Character]) -> Canvas {
    // The middle four columns are the stage.
    let mut page = Canvas::new(1, "Armory", &[24, 16, 42, 200, 140, 140, 140, 140, 200, 42, 16, 24]);
    let slot_name = |slot: i64| SLOTS.iter().find(|(id, _)| *id == slot).map_or("", |(_, name)| name);
    for c in people {
        let color = class_color(c);
        let first = page.rows.len();
        page.row(4);
        let (row, below) = (page.row(50), page.row(28));
        let name = page.text(row, 2, 5, c.full_name(), 26, color);
        (name.display, name.down) = (true, 2);
        let guild = c.guild.as_ref().map(|g| format!(" of <{g}>")).unwrap_or_default();
        page.text(below, 2, 5, about(c) + &guild, 10, DIM).down = 0;
        let last = page.row(20);
        page.text(last, 2, 5, saved(c), 9, DIM).down = 0;
        let mut fact = |column: usize, columns: usize, value: String, label: &str, color: u32| {
            let spot = page.text(row, column, columns, value, 18, color);
            (spot.across, spot.down, spot.display) = (2, 2, true);
            let spot = page.text(below, column, columns, label, 9, DIM);
            (spot.across, spot.down) = (2, 0);
        };
        if let Some(level) = average_level(data, c) {
            fact(7, 1, level.to_string(), "Item level", TEXT);
        }
        if share.shares(c, "gold") {
            fact(8, 2, money(c.money), "Gold", GOLD);
        }
        let stage = page.rows.len();
        page.row(14);
        let worn = |page: &mut Canvas, rows: (usize, usize), icon: usize, words: usize, slot: i64, mirrored: bool| {
            let across = if mirrored { 2 } else { 0 };
            let pad = |s: &str| if mirrored { format!("{s}  ") } else { format!("  {s}") };
            let Some(stack) = c.gear.get(&slot) else {
                page.fill(rows.0, icon, 2, 1, tint(color, 8));
                let spot = page.text(rows.0, words, 1, pad(slot_name(slot)), 9, 0x6E6D69);
                (spot.across, spot.down) = (across, 2);
                return;
            };
            page.icon(data, rows.0, icon, 2, stack, None);
            let info = data.items.get(&stack.id);
            let spot = page.text(rows.0, words, 1, pad(&data.item_name(stack)), 10, quality_color(info.and_then(|i| i.quality)));
            (spot.bold, spot.across, spot.down) = (true, across, 2);
            let level = info.and_then(|i| i.item_level).filter(|l| *l > 1 && !matches!(slot, 4 | 19));
            let place = level.map_or(slot_name(slot).to_string(), |l| format!("{}, level {l}", slot_name(slot)));
            let spot = page.text(rows.1, words, 1, pad(&place), 8, DIM);
            (spot.across, spot.down) = (across, 0);
        };
        for (left, right) in LEFT.into_iter().zip(RIGHT) {
            let rows = (page.row(22), page.row(20));
            page.row(6);
            worn(&mut page, rows, 2, 3, left, false);
            worn(&mut page, rows, 9, 8, right, true);
        }
        page.row(16);
        for (left, right) in [(WEAPONS[0], Some(WEAPONS[2])), (WEAPONS[1], None)] {
            let rows = (page.row(22), page.row(20));
            page.row(6);
            worn(&mut page, rows, 2, 3, left, false);
            if let Some(right) = right {
                worn(&mut page, rows, 9, 8, right, true);
            }
        }
        page.row(12);
        let tall = page.rows.len() - stage;
        let figure = match &c.picture {
            Some(picture) => Content::Figure(format!("{picture}{FULL_PICTURE}")),
            None => Content::Text(c.name.chars().take(1).collect()),
        };
        let spot = page.put(stage, 4, tall, 4, figure);
        (spot.across, spot.size, spot.display, spot.color) = (1, 120, true, tint(color, 35));
        // Behind everything of this character, so it goes first.
        let last = page.rows.len();
        let columns = page.columns.len() - 2;
        let behind = |row: usize, rows: usize, fill: u32| Spot { row, column: 1, rows, columns, fill: Some(fill), ..Default::default() };
        let at = page.spots.iter().position(|s| s.row >= first).unwrap_or(page.spots.len());
        page.spots.splice(at..at, [behind(first, last - first, tint(color, 7)), behind(first, 1, color)]);
        page.row(26);
    }
    page.done()
}

/// Several stacks of one item become one.
fn totals<'a>(data: &Data, stacks: impl Iterator<Item = &'a Stack>) -> Vec<(&'a Stack, i64)> {
    let mut all: BTreeMap<(String, i64), (&Stack, i64)> = BTreeMap::new();
    for s in stacks {
        all.entry((data.item_name(s), s.id)).or_insert((s, 0)).1 += s.count;
    }
    let mut all: Vec<_> = all.into_values().collect();
    // Things of one kind together, the best first.
    all.sort_by_key(|(s, _)| {
        let info = data.items.get(&s.id);
        (info.and_then(|i| i.kind.clone()), info.and_then(|i| i.sub_kind.clone()), info.and_then(|i| i.quality).map(|q| -q))
    });
    all
}

fn storage(data: &Data, chosen: &[&Character], shows: &dyn Fn(&Character, &str) -> bool) -> Canvas {
    const ACROSS: usize = 16;
    let mut columns = vec![24];
    for _ in 0..ACROSS {
        // The narrow ones keep the icons apart.
        columns.extend([52, 8]);
    }
    columns.push(16);
    let mut page = Canvas::new(2, "Storage", &columns);
    page.heading("Bags, bank and mail", ACROSS);
    for c in chosen {
        if !["bags", "bank", "mail"].iter().any(|p| shows(c, p)) {
            continue;
        }
        page.row(10);
        let row = page.row(38);
        let spot = page.text(row, 1, ACROSS * 2 - 1, c.full_name(), 18, class_color(c));
        (spot.display, spot.underline) = (true, Some(tint(class_color(c), 45)));
        for (at, (part, label)) in [("bags", "Bags"), ("bank", "Bank"), ("mail", "Mail")].into_iter().filter(|(p, _)| shows(c, p)).enumerate() {
            let all = match part {
                "bags" => totals(data, c.bags.iter().flat_map(|b| b.slots.values())),
                "bank" => totals(data, c.bank.iter().flat_map(|b| b.slots.values())),
                _ => totals(data, c.mail.iter().flat_map(|m| m.items.iter())),
            };
            let row = page.row(34);
            let mut title = vec![(label.to_string(), DIM)];
            if at > 0 {
                // The name on top can be far out of sight by now.
                title.extend([("   ".into(), DIM), (c.full_name(), class_color(c))]);
            }
            if let Some((day, _)) = crate::share::time(c.part_seen(part)).split_once(' ') {
                title.push((format!("   recorded {day}"), DIM));
            }
            page.put(row, 1, 1, ACROSS * 2 - 1, Content::Colored(title)).bold = true;
            for line in all.chunks(ACROSS) {
                let (row, below) = (page.row(52), page.row(20));
                page.row(6);
                for (i, (stack, count)) in line.iter().enumerate() {
                    page.icon(data, row, 1 + i * 2, 1, stack, None);
                    if let Some(note) = page.spots.last_mut().and_then(|s| s.note.as_mut()) {
                        note.push_str(&format!("\n\n{}, {label}", c.full_name()));
                    }
                    if *count > 1 {
                        page.text(below, 1 + i * 2, 1, thousands(*count), 9, TEXT).across = 1;
                    }
                }
            }
        }
        page.row(16);
    }
    page.done()
}

fn crafting(data: &Data, chosen: &[&Character], shows: &dyn Fn(&Character, &str) -> bool) -> Canvas {
    const ACROSS: usize = 3;
    let mut page = Canvas::new(3, "Crafting", &[24, 46, 296, 20, 46, 296, 20, 46, 296, 24]);
    page.heading("Crafting", 5);
    let mut names: BTreeSet<(bool, &str)> = BTreeSet::new();
    for c in chosen {
        let known = c.professions.iter().filter(|p| (shows(c, "professions") && p.max_rank > 0) || (shows(c, "recipes") && !p.recipes.is_empty()));
        names.extend(known.map(|p| (is_secondary(p.id, &p.name), p.name.as_str())));
    }
    for (_, name) in names {
        page.row(10);
        let row = page.row(40);
        let spot = page.text(row, 1, 8, name, 18, TEXT);
        (spot.display, spot.underline) = (true, Some(0x3A3D42));
        let skilled: Vec<_> = chosen.iter().filter(|c| shows(c, "professions")).filter_map(|c| Some((c, c.professions.iter().find(|p| p.name == name && p.max_rank > 0)?))).collect();
        for line in skilled.chunks(ACROSS) {
            page.row(8);
            let (row, below) = (page.row(22), page.row(18));
            for (i, (c, p)) in line.iter().enumerate() {
                page.text(row, 1 + i * 3, 2, format!("{}   {} / {}", c.full_name(), p.rank, p.max_rank), 10, class_color(c)).bold = true;
                let filled = (p.rank.clamp(0, p.max_rank) as usize * BAR).div_ceil(p.max_rank as usize);
                let spot = page.put(below, 1 + i * 3, 1, 2, Content::Bar(filled));
                (spot.color, spot.size) = (class_color(c), 10);
            }
        }
        let mut recipes: BTreeMap<(&str, i64), Vec<&Character>> = BTreeMap::new();
        for c in chosen.iter().filter(|c| shows(c, "recipes")) {
            for id in c.professions.iter().filter(|p| p.name == name).flat_map(|p| &p.recipes) {
                if let Some(recipe) = data.recipes.get(id) {
                    recipes.entry((&recipe.name, *id)).or_default().push(c);
                }
            }
        }
        let recipes: Vec<_> = recipes.into_iter().collect();
        if !recipes.is_empty() {
            page.row(12);
        }
        for line in recipes.chunks(ACROSS) {
            let (row, known, below) = (page.row(18), page.row(16), page.row(16));
            page.row(12);
            for (i, ((name, id), makers)) in line.iter().enumerate() {
                let recipe = &data.recipes[id];
                let made = Stack { id: recipe.item_id.unwrap_or(0), name: Some(name.to_string()), ..Default::default() };
                let info = data.items.get(&made.id);
                page.icon(data, row, 1 + i * 3, 3, &made, info.and_then(|i| i.icon).or(recipe.icon));
                let spot = page.text(row, 2 + i * 3, 1, format!("  {name}"), 10, quality_color(info.and_then(|i| i.quality)));
                spot.bold = true;
                let mut names = vec![("  Known by ".to_string(), DIM)];
                names.extend(who(makers, 40));
                let spot = page.put(known, 2 + i * 3, 1, 1, Content::Colored(names));
                (spot.size, spot.bold) = (8, true);
                spot.note = (makers.len() > 1).then(|| format!("Known by\n{}", makers.iter().map(|c| c.full_name()).collect::<Vec<_>>().join("\n")));
                let materials: Vec<String> = recipe.reagents.iter().map(|r| format!("{} {}", r.count, data.item_name(r))).collect();
                page.text(below, 2 + i * 3, 1, format!("  {}", materials.join(", ")), 8, DIM);
            }
        }
    }
    page.done()
}

const TREES: usize = 3;
const TREE_COLUMNS: [i64; 13] = [24, 46, 236, 70, 24, 46, 236, 70, 24, 46, 236, 70, 24];

/// Trees next to each other, with the talents that have points below each name.
fn draw_trees(page: &mut Canvas, trees: &[&TalentTree]) {
    page.row(8);
    let row = page.row(26);
    let trees = &trees[..trees.len().min(TREES)];
    for (i, tree) in trees.iter().enumerate() {
        page.text(row, 1 + i * 4, 2, &tree.name, 11, TEXT).bold = true;
        page.text(row, 3 + i * 4, 1, tree.spent.to_string(), 11, if tree.spent > 0 { GOLD } else { DIM }).across = 2;
    }
    for line in 0..trees.iter().map(|tree| tree.talents.len()).max().unwrap_or(0) {
        let row = page.row(46);
        page.row(6);
        for (i, one) in trees.iter().enumerate().filter_map(|(i, tree)| Some((i, tree.talents.get(line)?))) {
            let picture = one.icon.map_or(Content::Text(String::new()), |icon| Content::Picture(format!("https://render.worldofwarcraft.com/forever-us/icons/56/{icon}.jpg")));
            let spot = page.put(row, 1 + i * 4, 1, 1, picture);
            (spot.fill, spot.across) = (Some(TILE), 1);
            spot.note = Some([Some(&one.name), one.about.as_ref()].into_iter().flatten().cloned().collect::<Vec<_>>().join("\n"));
            page.text(row, 2 + i * 4, 1, format!("  {}", one.name), 10, TEXT).bold = true;
            page.text(row, 3 + i * 4, 1, format!("{} of {}", one.rank, one.max), 10, if one.rank >= one.max { GOLD } else { TEXT }).across = 2;
        }
    }
}

/// The name of a character over a part of a page. `wide` is how many columns that and the right side take.
fn person(page: &mut Canvas, c: &Character, right: String, wide: [usize; 2]) {
    page.row(10);
    let row = page.row(40);
    let spot = page.text(row, 1, wide[0], c.full_name(), 18, class_color(c));
    (spot.display, spot.underline) = (true, Some(0x3A3D42));
    let spot = page.text(row, 1 + wide[0], wide[1], right, 10, DIM);
    (spot.across, spot.underline) = (2, Some(0x3A3D42));
}

const MOST_COLUMNS: usize = 6;

/// One tree of a class with every talent in the row and column of the game.
struct Placed<'a> {
    name: &'a str,
    spent: i64,
    columns: usize,
    /// The talent, how many points it has here, its column and its row.
    talents: Vec<(&'a Talent, i64, usize, usize)>,
}

/// The game says where a talent is in small steps. What is close together is in the same
/// row or column. The same as in the addon (`Talents.lua`) and the app (`core.js`).
fn step(places: impl Iterator<Item = i64>) -> Option<i64> {
    let mut all: Vec<i64> = places.collect();
    all.sort_unstable();
    all.windows(2).map(|pair| pair[1] - pair[0]).filter(|gap| *gap >= 200).min()
}

/// The trees of one set, also the talents without points as far as this computer's own game
/// has shown that class, and how many rows they take.
fn places<'a>(data: &'a Data, c: &'a Character, set: &[&'a TalentTree]) -> (usize, Vec<Placed<'a>>) {
    let shapes = c.class_file.as_ref().and_then(|class| data.talents.get(class)).map_or(&[][..], |trees| trees);
    let whole: Vec<(&TalentTree, Vec<(&Talent, i64)>)> = set
        .iter()
        .map(|tree| {
            let mut all: Vec<(&Talent, i64)> = tree.talents.iter().map(|one| (one, one.rank)).collect();
            let empty = shapes.iter().find(|shape| shape.id == tree.id).map_or(&[][..], |shape| &shape.talents);
            all.extend(empty.iter().filter(|one| tree.talents.iter().all(|own| own.id != one.id)).map(|one| (one, 0)));
            all.sort_by_key(|(one, _)| (one.y, one.x, one.id));
            (*tree, all)
        })
        .collect();
    let every = || whole.iter().flat_map(|(_, all)| all.iter());
    let top = every().map(|(one, _)| one.y).min().unwrap_or(0);
    let down = step(every().map(|(one, _)| one.y)).unwrap_or(600);
    let across = whole.iter().filter_map(|(_, all)| step(all.iter().map(|(one, _)| one.x))).min().unwrap_or(600);
    let near = |far: i64, step: i64| ((far * 2 + step) / (step * 2)) as usize;
    let mut rows = 1;
    let trees = whole
        .iter()
        .map(|(tree, all)| {
            let left = all.iter().map(|(one, _)| one.x).min().unwrap_or(0);
            let mut talents: Vec<_> = all.iter().map(|(one, rank)| (*one, *rank, near(one.x - left, across), near(one.y - top, down))).collect();
            if talents.iter().any(|one| one.2 >= MOST_COLUMNS) {
                // No columns to speak of, so each row is filled from the left.
                let mut last = (usize::MAX, 0);
                for one in &mut talents {
                    last = if last.0 == one.3 { (one.3, last.1 + 1) } else { (one.3, 0) };
                    one.2 = last.1;
                }
                talents.retain(|one| one.2 < MOST_COLUMNS);
            }
            rows = rows.max(talents.iter().map(|one| one.3 + 1).max().unwrap_or(1));
            Placed { name: &tree.name, spent: tree.spent, columns: talents.iter().map(|one| one.2 + 1).max().unwrap_or(1), talents }
        })
        .collect();
    (rows, trees)
}

/// The trees as in the game, as far as a sheet can: icons where there are points, tiles
/// where there are none, and arrows that go straight down. The notes say what each one is.
fn class_trees(page: &mut Canvas, data: &Data, c: &Character, set: &[&TalentTree], wide: usize) {
    let (rows, trees) = places(data, c, &set[..set.len().min(TREES)]);
    let shapes = c.class_file.as_ref().and_then(|class| data.talents.get(class)).map_or(&[][..], |trees| trees);
    let left = |tree: usize| 1 + tree * wide * 2;
    page.row(6);
    let row = page.row(28);
    for (i, tree) in trees.iter().enumerate() {
        page.text(row, left(i), wide * 2 - 2, tree.name, 11, TEXT).bold = true;
        let spot = page.text(row, left(i) + wide * 2 - 2, 1, tree.spent.to_string(), 11, if tree.spent > 0 { GOLD } else { DIM });
        (spot.across, spot.bold) = (2, true);
    }
    page.row(4);
    // For each row of talents: the icons, the points, and room for an arrow.
    let lines: Vec<[usize; 3]> = (0..rows).map(|_| [page.row(44), page.row(18), page.row(16)]).collect();
    for (i, tree) in trees.iter().enumerate() {
        let start = left(i) + wide - tree.columns.min(wide);
        let links = shapes.iter().flat_map(|shape| &shape.talents).flat_map(|one| one.to.iter().map(move |to| (one.id, *to)));
        let find = |id: i64| tree.talents.iter().find(|one| one.0.id == id);
        let links: Vec<_> = links.filter_map(|(from, to)| Some((find(from)?, find(to)?))).collect();
        // Google refuses cells that are used twice, so what has points comes first.
        let mut used = std::collections::BTreeSet::new();
        let mut talents: Vec<_> = tree.talents.iter().collect();
        talents.sort_by_key(|one| one.1 == 0);
        for (one, rank, column, line) in talents {
            if !used.insert((lines[*line][0], *column)) {
                continue;
            }
            let color = if *rank >= one.max { GOLD } else if *rank > 0 { GOOD } else { DIM };
            let picture = one.icon.filter(|_| *rank > 0).map_or(Content::Text(String::new()), |icon| Content::Picture(format!("https://render.worldofwarcraft.com/forever-us/icons/56/{icon}.jpg")));
            let needs = links.iter().find(|(_, to)| to.0.id == one.id).map(|(from, _)| format!("Needs {}", from.0.name));
            let spot = page.put(lines[*line][0], start + column * 2, 1, 1, picture);
            (spot.fill, spot.across, spot.underline) = (Some(TILE), 1, Some(if *rank > 0 { color } else { TILE }));
            spot.note = Some([Some(one.name.clone()), needs, one.about.clone()].into_iter().flatten().collect::<Vec<_>>().join("\n"));
            page.text(lines[*line][1], start + column * 2, 1, format!("{rank}/{}", one.max), 9, color).across = 1;
        }
        for (from, to) in links.iter().filter(|(from, to)| from.2 == to.2 && from.3 < to.3) {
            let color = if to.1 > 0 { GOLD } else { DIM };
            let empty = |line: usize| tree.talents.iter().all(|one| (one.2, one.3) != (from.2, line));
            for line in from.3..to.3 {
                let last = line + 1 == to.3;
                if used.insert((lines[line][2], from.2)) {
                    page.text(lines[line][2], start + from.2 * 2, 1, if last { "\u{25BC}" } else { "\u{2502}" }, 8, color).across = 1;
                }
                for part in lines[line][..2].iter().filter(|_| line > from.3 && empty(line)) {
                    if !used.insert((*part, from.2)) {
                        continue;
                    }
                    page.text(*part, start + from.2 * 2, 1, "\u{2502}", 8, color).across = 1;
                }
            }
        }
    }
}

/// Where everyone's talent points are. Someone can have two sets, and uses one of them.
fn talents(data: &Data, known: &[&Character]) -> Canvas {
    // As many columns as the widest tree of anyone here, so that all of them line up.
    let wide = known.iter().flat_map(|c| places(data, c, &c.talents.iter().collect::<Vec<_>>()).1).map(|tree| tree.columns).max().unwrap_or(0).clamp(4, MOST_COLUMNS);
    let mut columns = vec![24];
    for tree in 0..TREES {
        // A narrow column between those with talents.
        columns.extend((0..wide * 2 - 1).map(|at| if at % 2 == 0 { 46 } else { 12 }));
        columns.push(if tree + 1 < TREES { 40 } else { 24 });
    }
    let mut page = Canvas::new(6, "Talents", &columns);
    page.heading("Talents", wide * 4);
    for c in known {
        let mut sets: Vec<Vec<&TalentTree>> = Vec::new();
        for tree in &c.talents {
            match sets.iter_mut().find(|set| set[0].set == tree.set) {
                Some(set) => set.push(tree),
                None => sets.push(vec![tree]),
            }
        }
        sets.sort_by_key(|set| !set[0].active);
        let points = |set: &[&TalentTree]| set.iter().map(|tree| tree.spent.to_string()).collect::<Vec<_>>().join(" / ");
        person(&mut page, c, sets.first().map(|set| points(set)).unwrap_or_default(), [wide * 4, wide * 2 - 1]);
        for (at, set) in sets.iter().enumerate() {
            if sets.len() > 1 {
                page.row(if at > 0 { 14 } else { 4 });
                let row = page.row(28);
                let name = if set[0].set == 2 { "Second set" } else { "First set" };
                let state = if set[0].active { ("   In use".to_string(), GOOD) } else { (format!("   Not in use   {}", points(set)), DIM) };
                let spot = page.put(row, 1, 1, wide * 4, Content::Colored(vec![(name.into(), TEXT), state]));
                (spot.size, spot.bold) = (12, true);
            }
            class_trees(&mut page, data, c, set, wide);
        }
        page.row(16);
    }
    page.done()
}

/// How everyone's gold went, with charts. It counts up to the last day anything here was
/// recorded and not to today: a sheet that changed by itself would be sent every day.
fn gold(share: &Share, names: &BTreeMap<String, String>, chosen: &[&Character]) -> Option<Canvas> {
    let known: Vec<&Character> = chosen.iter().copied().filter(|c| share.shares(c, "history") && c.recorded("history")).collect();
    let all = Line::of(known.iter().map(|c| points(c)).collect());
    let today = all.last();
    if known.is_empty() || all.first >= today {
        return None;
    }
    let mut page = Canvas::new(8, "Gold over time", &[24, 190, 190, 190, 190, 190, 24]);
    let title = page.heading("Gold over time", 3);
    page.text(title, 4, 2, format!("Up to {}", day_text(today)), 10, DIM).across = 2;
    page.row(8);
    let change = |copper: i64| match copper {
        -99..=99 => ("No change".to_string(), DIM),
        1.. => (format!("+{}", money(copper - copper % 100)), GOOD),
        _ => (format!("\u{2212}{}", money(-copper - -copper % 100)), BAD),
    };
    let whole = |copper: i64| money(if copper >= 100 { copper - copper % 100 } else { copper });
    let (label, value, under) = (page.row(26), page.row(34), page.row(24));
    let (most, when) = all.peak(today);
    let tiles = [
        ("Now", whole(all.now), GOLD, String::new()),
        ("7 days", change(all.change(today, 7)).0, change(all.change(today, 7)).1, String::new()),
        ("30 days", change(all.change(today, 30)).0, change(all.change(today, 30)).1, String::new()),
        ("Since the start", change(all.now - all.at(all.first)).0, change(all.now - all.at(all.first)).1, day_text(all.first)),
        ("Highest", whole(most), TEXT, day_text(when)),
    ];
    page.fill(label, 1, 3, 5, PANEL);
    for (at, (name, text, color, more)) in tiles.into_iter().enumerate() {
        page.text(label, at + 1, 1, format!("   {name}"), 9, DIM).down = 2;
        page.text(value, at + 1, 1, format!("  {text}"), 17, color).display = true;
        page.text(under, at + 1, 1, format!("   {more}"), 9, DIM).down = 0;
    }

    let graph = |page: &mut Canvas, title: String, first: i64, lines: Vec<(String, u32, Line)>| {
        page.row(14);
        let row = page.row(300);
        let days = chart_days(first, today, 120);
        let values: Vec<Vec<Option<i64>>> = lines.iter().map(|(_, _, line)| days.iter().map(|day| (*day >= line.first || *day == today).then(|| line.at(*day))).collect()).collect();
        let all = || values.iter().flatten().flatten().copied();
        let (bottom, top) = chart_scale(all().min().unwrap_or(0), all().max().unwrap_or(0));
        page.graphs.push(Graph {
            id: GRAPH_IDS[page.graphs.len()],
            row, column: 1, width: 950, height: 300, title,
            area: lines.len() == 1 && bottom == 0,
            days,
            lines: lines.into_iter().zip(values).map(|((name, color, _), values)| GraphLine {
                name, color, values: values.into_iter().map(|v| v.map(|copper| (copper / 100) as f64 / 100.0)).collect(),
            }).collect(),
            bottom: bottom as f64 / 10_000.0, top: top as f64 / 10_000.0,
        });
    };
    let who = if known.len() > 1 { "Everyone together".to_string() } else { known[0].full_name() };
    if today - all.first > 100 {
        graph(&mut page, format!("{who}, the last 3 months"), today - 90, vec![(who.clone(), GOLD_LINE, all.clone())]);
    }
    graph(&mut page, format!("{who}, since {}", day_text(all.first)), all.first, vec![(who, GOLD_LINE, all.clone())]);
    // Which account someone is on is a choice of its own.
    let mut accounts: Vec<(&str, Vec<&Character>)> = Vec::new();
    for c in known.iter().filter(|_| share.account_names) {
        match accounts.iter_mut().find(|(id, _)| *id == c.account) {
            Some((_, list)) => list.push(c),
            None => accounts.push((&c.account, vec![c])),
        }
    }
    accounts.sort_by_key(|(id, _)| names.get(*id));
    let line = |list: &[&Character]| Line::of(list.iter().map(|c| points(c)).collect());
    if accounts.len() > 1 {
        let lines = accounts.iter().map(|(id, list)| (names.get(*id).cloned().unwrap_or_default(), line(list))).collect();
        graph(&mut page, "Each account".into(), all.first, colored(lines));
    }
    if known.len() > 1 {
        graph(&mut page, "Each character".into(), all.first, colored(known.iter().map(|c| (c.full_name(), line(&[c]))).collect()));
        page.row(16);
        let row = page.row(28);
        for (at, name) in ["Who gained and who lost", "Now", "7 days", "30 days", "Highest"].into_iter().enumerate() {
            let spot = page.text(row, at + 1, 1, name, 9, DIM);
            (spot.across, spot.underline) = (if at == 0 { 0 } else { 2 }, Some(BAR_REST));
        }
        let mut lines: Vec<(&Character, Line)> = known.iter().map(|c| (*c, line(&[c]))).collect();
        lines.sort_by_key(|(_, l)| std::cmp::Reverse(l.change(today, 30)));
        for (c, l) in lines {
            let row = page.row(28);
            page.text(row, 1, 1, c.full_name(), 11, class_color(c)).bold = true;
            let (week, month) = (change(l.change(today, 7)), change(l.change(today, 30)));
            for (at, (text, color)) in [(whole(l.now), TEXT), week, month, (whole(l.peak(today).0), DIM)].into_iter().enumerate() {
                page.text(row, at + 2, 1, text, 10, color).across = 2;
            }
        }
    }
    Some(page.done())
}

/// "27 Dec 2026"
pub fn day_text(day: i64) -> String {
    let text = crate::share::time(day * 86_400);
    let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    let mut parts = text.split([' ', '-']).map(|p| p.parse::<usize>().unwrap_or(0));
    let (year, month, day) = (parts.next().unwrap_or(0), parts.next().unwrap_or(0), parts.next().unwrap_or(0));
    format!("{day} {} {year}", months.get(month.wrapping_sub(1)).unwrap_or(&""))
}

/// Everyone's color goes by their place in the list and not by who has the most. With
/// many, the largest get their own line and the others share one.
fn colored(lines: Vec<(String, Line)>) -> Vec<(String, u32, Line)> {
    let mut order: Vec<usize> = (0..lines.len()).collect();
    order.sort_by_key(|at| std::cmp::Reverse(lines[*at].1.now));
    let alone = if lines.len() > LINES.len() + 1 { LINES.len() } else { lines.len() };
    let own: BTreeSet<usize> = order.into_iter().take(alone).collect();
    let (mut out, mut rest) = (Vec::new(), Vec::new());
    for (at, (name, line)) in lines.into_iter().enumerate() {
        if own.contains(&at) {
            out.push((name, *LINES.get(out.len()).unwrap_or(&OTHERS), line));
        } else {
            rest.push(line);
        }
    }
    if !rest.is_empty() {
        out.push(("All others".into(), OTHERS, Line::together(rest)));
    }
    out
}

/// What every faction thinks of everyone.
fn reputation(known: &[&Character]) -> Canvas {
    let mut page = Canvas::new(7, "Reputation", &[24, 190, 180, 24, 190, 180, 24, 190, 180, 24]);
    page.heading("Reputation", 5);
    for c in known {
        page.row(10);
        let row = page.row(40);
        let spot = page.text(row, 1, 8, c.full_name(), 18, class_color(c));
        (spot.display, spot.underline) = (true, Some(0x3A3D42));
        let mut kinds: Vec<(&str, Vec<&Reputation>)> = Vec::new();
        for one in &c.reputation {
            match kinds.iter_mut().find(|(kind, _)| *kind == one.group) {
                Some((_, list)) => list.push(one),
                None => kinds.push((&one.group, vec![one])),
            }
        }
        for (kind, list) in kinds {
            page.row(8);
            let row = page.row(24);
            page.text(row, 1, 5, kind, 10, DIM).bold = true;
            for line in list.chunks(3) {
                let row = page.row(26);
                for (i, one) in line.iter().enumerate() {
                    page.text(row, 1 + i * 3, 1, &one.name, 10, TEXT);
                    let far = if one.most > 0 { format!("   {} / {}", thousands(one.value), thousands(one.most)) } else { String::new() };
                    page.text(row, 2 + i * 3, 1, format!("{}{far}", one.label), 10, standing_color(one.standing)).across = 2;
                }
            }
        }
        page.row(16);
    }
    page.done()
}

fn standing_color(standing: i64) -> u32 {
    match standing {
        ..=2 => 0xE8695A,
        3 => 0xE69A4C,
        4 => DIM,
        8.. => GOLD,
        _ => 0x7FC98A,
    }
}

/// Where everyone's Legacy points are, a tree in each column, and below that which
/// challenges are finished.
fn legacy(chosen: &[&Character], shows: &dyn Fn(&Character, &str) -> bool) -> Canvas {
    let mut page = Canvas::new(5, "Legacy", &TREE_COLUMNS);
    page.heading("Legacy", 5);
    for c in chosen.iter().filter(|c| shows(c, "legacy") || shows(c, "challenges")) {
        let mut right = Vec::new();
        if shows(c, "legacy") {
            right.push(format!("{} points spent", c.legacy.iter().map(|tree| tree.spent).sum::<i64>()));
        }
        if shows(c, "challenges") {
            let most = c.challenges.most.map(|most| format!(" of {most}")).unwrap_or_default();
            right.push(format!("{}{most} earned by the whole account", c.challenges.points));
        }
        person(&mut page, c, right.join(",  "), [7, 4]);
        if shows(c, "legacy") {
            draw_trees(&mut page, &c.legacy.iter().collect::<Vec<_>>());
        }
        if shows(c, "challenges") && !c.challenges.done.is_empty() {
            page.row(8);
            let row = page.row(26);
            page.text(row, 1, 7, "Challenges finished", 11, TEXT).bold = true;
            // In the groups of the game, with this character's own ones by name.
            let mut groups: Vec<(&str, Vec<&Challenge>)> = Vec::new();
            for one in &c.challenges.done {
                let name = one.group.as_ref().unwrap_or(&one.category);
                match groups.iter_mut().find(|(group, _)| group == name) {
                    Some((_, list)) => list.push(one),
                    None => groups.push((name, vec![one])),
                }
            }
            for (group, list) in groups {
                let (own, others): (Vec<&Challenge>, Vec<&Challenge>) = list.into_iter().partition(|one| one.mine);
                page.row(6);
                let row = page.row(26);
                page.text(row, 1, 2, group, 10, DIM).bold = true;
                if !others.is_empty() {
                    let spot = page.text(row, 5, 7, format!("{} finished by another character", others.len()), 9, DIM);
                    spot.across = 2;
                    let more = (others.len() > 25).then(|| format!("and {} more", others.len() - 25));
                    spot.note = Some(others.iter().take(25).map(|one| one.name.clone()).chain(more).collect::<Vec<_>>().join("\n"));
                }
                for line in own.chunks(TREES) {
                    let row = page.row(34);
                    page.row(4);
                    for (i, one) in line.iter().enumerate() {
                        let picture = one.icon.map_or(Content::Text(String::new()), |icon| Content::Picture(format!("https://render.worldofwarcraft.com/forever-us/icons/56/{icon}.jpg")));
                        let spot = page.put(row, 1 + i * 4, 1, 1, picture);
                        (spot.fill, spot.across) = (Some(TILE), 1);
                        let kind = one.group.is_some().then_some(&one.category);
                        spot.note = Some([Some(&one.name), kind, one.about.as_ref()].into_iter().flatten().cloned().collect::<Vec<_>>().join("\n"));
                        page.text(row, 2 + i * 4, 1, format!("  {}", one.name), 10, TEXT).bold = true;
                        // The day alone, without a time.
                        let day: String = one.day.map(|day| time(day * 86_400).chars().take(10).collect()).unwrap_or_default();
                        page.text(row, 3 + i * 4, 1, day, 9, DIM).across = 2;
                    }
                }
            }
        }
        page.row(16);
    }
    page.done()
}

/// "Missing: this, that", as far as it fits in a note.
fn missing(o: &Milestone) -> String {
    let names: Vec<_> = o.parts.iter().filter(|p| p.state == "missing").map(|p| p.name.as_str()).collect();
    match names.len() {
        0 => String::new(),
        1..=8 => format!("\n  Missing: {}", names.join("; ")),
        n => format!("\n  Missing: {}; and {} more", names[..7].join("; "), n - 7),
    }
}

/// Who can enter what, and how far everyone is with raids, quests and unlocks.
fn progress(people: &[&Character]) -> Canvas {
    let mut page = Canvas::new(4, "Progress", &[24, 46, 290, 20, 330, 20, 330, 20, 80, 24]);
    page.heading("Progress", 4);
    // In the order of the addon, which every character follows.
    let mut all: Vec<(&Milestone, Vec<(&Character, &Milestone)>)> = Vec::new();
    for c in people {
        for a in &c.progress {
            match all.iter_mut().find(|(first, _)| (&first.group, &first.name) == (&a.group, &a.name)) {
                Some((_, owners)) => owners.push((c, a)),
                None => all.push((a, vec![(c, a)])),
            }
        }
    }
    let groups = PROGRESS_GROUPS.iter().map(|(_, name)| *name).chain(["More"]);
    for group in groups {
        let rows: Vec<_> = all.iter().filter(|(a, owners)| a.group_name() == group && owners.iter().any(|(_, o)| !o.is_untouched())).collect();
        if rows.is_empty() {
            continue;
        }
        page.row(10);
        let row = page.row(40);
        for (column, columns, title, size, color) in [(1, 2, group, 18, TEXT), (4, 1, if rows[0].0.is_key() { "Ready" } else { "Done" }, 10, DIM), (6, 1, "On the way", 10, DIM)] {
            let spot = page.text(row, column, columns, title, size, color);
            (spot.display, spot.down) = (size > 10, 1);
        }
        for (a, owners) in rows {
            let (row, below) = (page.row(22), page.row(20));
            page.row(10);
            let picture = match a.icon.or_else(|| owners.iter().find_map(|(_, o)| o.icon)) {
                Some(icon) => Content::Picture(format!("https://render.worldofwarcraft.com/forever-us/icons/56/{icon}.jpg")),
                None => Content::Text(String::new()),
            };
            if !matches!(&picture, Content::Text(_)) {
                let spot = page.put(row, 1, 2, 1, picture);
                (spot.fill, spot.across, spot.color) = (Some(TILE), 1, DIM);
            }
            let spot = page.text(row, 2, 1, format!("  {}", a.name), 10, TEXT);
            (spot.bold, spot.down) = (true, 2);
            page.text(below, 2, 1, format!("  {}{}", a.key, if a.one { ", one is enough" } else { "" }), 8, DIM).down = 0;
            let ready: Vec<&Character> = owners.iter().filter(|(_, o)| o.state == "ready").map(|(c, _)| *c).collect();
            if !ready.is_empty() {
                let spot = page.put(row, 4, 2, 1, Content::Colored(who(&ready, 48)));
                (spot.bold, spot.size) = (true, 9);
                spot.note = Some(format!("{}\n{}", if a.is_key() { "Ready" } else { "Done" }, ready.iter().map(|c| c.full_name()).collect::<Vec<_>>().join("\n")));
            }
            let place = |o: &Milestone| PROGRESS_STATES.iter().position(|(key, _)| *key == o.state).unwrap_or(9);
            let mut begun: Vec<_> = owners.iter().filter(|(_, o)| o.state == "missing" || o.state == "started").collect();
            begun.sort_by_key(|(_, o)| (place(o), -o.step));
            if !begun.is_empty() {
                let far = |o: &Milestone| match o.state.as_str() {
                    "started" if o.steps > 1 => format!(" {} of {}", o.step, o.steps),
                    _ => format!(" {}", o.state_name().to_lowercase()),
                };
                let (mut pieces, mut used) = (Vec::new(), 0);
                for (at, (c, o)) in begun.iter().enumerate() {
                    used += c.full_name().chars().count() + far(o).len() + 2;
                    if at > 0 && used > 48 {
                        pieces.push((format!("  +{} more", begun.len() - at), DIM));
                        break;
                    }
                    if at > 0 {
                        pieces.push((", ".into(), DIM));
                    }
                    pieces.extend([(c.full_name(), class_color(c)), (far(o), DIM)]);
                }
                let spot = page.put(row, 6, 2, 1, Content::Colored(pieces));
                spot.size = 9;
                spot.note = Some(begun.iter().map(|(c, o)| {
                    let week = o.week.zip(o.reset).map(|(week, reset)| format!("\n  {week} in the week until {}", crate::share::time(reset))).unwrap_or_default();
                    format!("{}{}{week}{}", c.full_name(), far(o), o.note.as_ref().map(|n| format!("\n  {n}")).unwrap_or_default())
                        + &missing(o)
                }).collect::<Vec<_>>().join("\n"));
            }
            let spot = page.put(row, 8, 2, 1, Content::Text(format!("{} of {}", ready.len(), owners.len())));
            (spot.across, spot.color) = (2, if ready.is_empty() { DIM } else { 0x3FD65B });
        }
    }
    page.done()
}
