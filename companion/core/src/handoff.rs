//! Writes other WoW accounts and friends as a Lua file the addon loads, so they
//! show up in the game too. Friends' sheets are other people's text, so every
//! string is escaped and nothing from them can become code.
use crate::figure;
use crate::model::{Character, Container, Data, Stack, PARTS};
use crate::quests;
use crate::share::{Scope, Share};
use std::collections::{BTreeMap, BTreeSet};
use std::fmt::Write;

/// Characters that came from one place: a WoW account or a friend's sheet.
pub struct Source<'a> {
    /// What the person calls this friend. None for their own accounts.
    pub friend: Option<&'a str>,
    /// The name the person gave the account. Never its folder name.
    pub account: Option<&'a str>,
    /// The account's folder name, to tell accounts apart. Only a checksum is written.
    pub account_id: Option<&'a str>,
    pub data: &'a Data,
    /// What a friend shares. None means everything.
    pub sections: Option<&'a [&'static str]>,
    /// Sent by the friend's addon to another of the person's accounts.
    pub live: bool,
    /// Whole-body pictures that are in the addon's folder, by file name.
    pub figures: &'a BTreeSet<String>,
}

/// A Lua string. Vertical bars are doubled, because the game would otherwise
/// read colors, links and pictures out of them.
fn quoted(text: &str) -> String {
    let mut out = String::from("\"");
    for ch in text.chars() {
        match ch {
            '"' | '\\' => {
                out.push('\\');
                out.push(ch);
            }
            '|' => out.push_str("||"),
            c if c.is_control() => out.push(' '),
            c => out.push(c),
        }
    }
    out.push('"');
    out
}

/// A table that leaves out what isn't there.
#[derive(Default)]
struct Table(String);

impl Table {
    fn raw(&mut self, key: &str, value: &str) -> &mut Self {
        let _ = write!(self.0, "{key}={value},");
        self
    }
    fn text(&mut self, key: &str, value: Option<&str>) -> &mut Self {
        match value.filter(|v| !v.is_empty()) {
            Some(v) => self.raw(key, &quoted(v)),
            None => self,
        }
    }
    fn number(&mut self, key: &str, value: Option<i64>) -> &mut Self {
        match value {
            Some(v) => self.raw(key, &v.to_string()),
            None => self,
        }
    }
    fn end(&self) -> String {
        format!("{{{}}}", self.0)
    }
}

fn list(values: impl Iterator<Item = String>) -> String {
    format!("{{{}}}", values.map(|v| v + ",").collect::<String>())
}

fn numbered<'a, T: 'a>(values: impl Iterator<Item = (&'a i64, T)>, show: impl Fn(T) -> String) -> String {
    list(values.map(|(id, v)| format!("[{id}]={}", show(v))))
}

fn stack(s: &Stack) -> String {
    let mut t = Table::default();
    t.number("id", Some(s.id)).number("count", Some(s.count)).text("link", s.link.as_deref()).text("name", s.name.as_deref());
    t.end()
}

fn containers(bags: &[Container]) -> String {
    list(bags.iter().map(|b| format!("{{size={},slots={}}}", b.size, numbered(b.slots.iter(), stack))))
}

fn character(c: &Character, source: &Source) -> String {
    let shares = |part: &str| source.sections.is_none_or(|s| s.contains(&part)) && !c.private.iter().any(|p| p == part);
    let has = |part: &str| shares(part) && c.recorded(part);
    let mut t = Table::default();
    t.text("name", Some(&c.name))
        .text("surname", c.surname.as_deref())
        .number("level", Some(c.level))
        .text("race", c.race.as_deref())
        .text("class", c.class.as_deref())
        .text("classFile", c.class_file.as_deref())
        .text("guild", c.guild.as_deref())
        .text("faction", c.faction.as_deref())
        .number("at", Some(c.last_seen()).filter(|at| *at > 0))
        .raw("times", &list(PARTS.iter().chain(&["gold"]).filter(|p| if **p == "gold" { shares(p) } else { has(p) }).map(|p| format!("{p}={}", c.part_seen(p)))))
        .number("money", shares("gold").then_some(c.money))
        .number("goldDay", Some(c.gold_day).filter(|day| shares("gold") && *day > 0));
    if source.friend.is_some() {
        t.text("account", Some(&c.account));
    }
    // It shows what the character wears, so it goes with the gear.
    if shares("gear") {
        let figure = c.picture.as_deref().and_then(figure::file_name).filter(|f| source.figures.contains(f));
        t.text("figure", figure.as_deref());
    }
    if has("gear") {
        t.raw("gear", &numbered(c.gear.iter(), stack));
    }
    if has("bags") {
        t.raw("bags", &containers(&c.bags));
    }
    if has("bank") {
        t.raw("bank", &containers(&c.bank));
    }
    if has("mail") {
        let messages = list(c.mail.iter().map(|m| {
            let mut t = Table::default();
            t.text("sender", m.sender.as_deref())
                .text("subject", m.subject.as_deref())
                .number("money", Some(m.money))
                .raw("items", &list(m.items.iter().map(stack)));
            t.end()
        }));
        t.raw("mail", &format!("{{total={},messages={messages}}}", c.mail_total));
    }
    if has("professions") {
        let known = c.professions.iter().filter(|p| p.max_rank > 0).map(|p| {
            let mut t = Table::default();
            t.text("name", Some(&p.name)).number("rank", Some(p.rank)).number("maxRank", Some(p.max_rank));
            t.end()
        });
        t.raw("professions", &list(known));
    }
    if has("recipes") {
        let known = c.professions.iter().filter(|p| !p.recipes.is_empty()).map(|p| {
            format!("{{name={},known={}}}", quoted(&p.name), list(p.recipes.iter().map(|id| format!("[{id}]=true"))))
        });
        t.raw("recipes", &list(known));
    }
    if has("progress") {
        t.raw("progress", &list(c.progress.iter().map(|a| {
            let mut t = Table::default();
            t.text("name", Some(&a.name)).text("key", Some(&a.key)).text("group", Some(&a.group)).text("state", Some(&a.state));
            t.number("step", Some(a.step)).number("steps", Some(a.steps)).text("note", a.note.as_deref()).number("icon", a.icon);
            t.number("week", a.week).number("reset", a.reset);
            if !a.parts.is_empty() {
                t.raw("parts", &list(a.parts.iter().map(|p| {
                    let mut part = Table::default();
                    part.text("name", Some(&p.name)).text("state", Some(p.state.as_str()).filter(|s| *s != "missing"));
                    part.end()
                })));
            }
            for (key, on) in [("one", a.one), ("bank", a.bank)] {
                if on {
                    t.raw(key, "true");
                }
            }
            t.end()
        })));
    }
    for (part, trees) in [("talents", &c.talents), ("legacy", &c.legacy)] {
        if !has(part) {
            continue;
        }
        t.raw(part, &list(trees.iter().map(|tree| {
            let mut t = Table::default();
            t.number("id", Some(tree.id)).text("name", Some(&tree.name)).number("spent", Some(tree.spent));
            if tree.set > 0 {
                t.number("set", Some(tree.set)).number("icon", tree.icon);
            }
            if tree.active {
                t.raw("active", "true");
            }
            t.raw("talents", &list(tree.talents.iter().map(|one| {
                let mut t = Table::default();
                t.number("id", Some(one.id)).text("name", Some(&one.name)).number("icon", one.icon).number("rank", Some(one.rank)).number("max", Some(one.max));
                t.number("x", Some(one.x)).number("y", Some(one.y)).text("about", one.about.as_deref());
                t.end()
            })));
            t.end()
        })));
    }
    if has("reputation") {
        t.raw("reputation", &list(c.reputation.iter().map(|r| {
            let mut t = Table::default();
            t.number("id", Some(r.id)).text("name", Some(&r.name)).text("group", Some(&r.group)).number("standing", Some(r.standing)).text("label", Some(&r.label));
            t.number("value", Some(r.value)).number("most", Some(r.most));
            t.end()
        })));
    }
    if has("experience") {
        let one = &c.experience;
        let mut all = Table::default();
        all.number("now", Some(one.now)).number("most", Some(one.most)).number("rested", Some(one.rested));
        if one.resting {
            all.raw("resting", "true");
        }
        t.raw("experience", &all.end());
    }
    if has("quests") {
        t.raw("quests", &list(c.quests.iter().map(|q| {
            let mut t = Table::default();
            t.number("id", Some(q.id)).text("name", Some(&q.name)).number("level", Some(q.level)).text("group", q.group.as_deref()).text("state", Some(&q.state));
            t.raw("steps", &list(q.steps.iter().map(|s| {
                let mut t = Table::default();
                t.raw("text", &quoted(&s.text)).number("have", Some(s.have)).number("most", Some(s.most));
                if s.done {
                    t.raw("done", "true");
                }
                t.end()
            })));
            t.end()
        })));
    }
    if has("pastquests") {
        let past = &c.pastquests;
        // The addon has the same list of names.
        let new = past.iter().filter_map(|(id, _)| Some((id, source.data.quests.get(id)?))).filter(|(id, about)| quests::known(**id).is_none_or(|known| known.name != about.name));
        let ids = list(past.iter().map(|(id, _)| id.to_string()));
        let days = list(past.iter().filter(|(_, day)| *day > 0).map(|(id, day)| format!("[{id}]={day}")));
        t.raw("pastquests", &format!("{{ids={ids},days={days},names={}}}", numbered(new, |about| quoted(&about.name))));
    }
    if has("history") {
        t.raw("history", &list(c.history.iter().map(|(day, silver)| format!("{{{day},{silver}}}"))));
    }
    if has("challenges") {
        let done = list(c.challenges.done.iter().map(|one| {
            let mut t = Table::default();
            t.number("id", Some(one.id)).text("name", Some(&one.name)).text("category", Some(&one.category)).text("group", one.group.as_deref()).number("points", Some(one.points));
            t.number("icon", one.icon).text("about", one.about.as_deref());
            if one.mine {
                t.raw("mine", "true").number("day", one.day);
            }
            t.end()
        }));
        let mut all = Table::default();
        all.number("points", Some(c.challenges.points)).number("most", c.challenges.most).raw("done", &done);
        t.raw("challenges", &all.end());
    }
    let waiting = PARTS.iter().filter(|p| shares(p) && !c.recorded(p));
    t.raw("unrecorded", &list(waiting.map(|p| format!("{p}=true"))));
    t.end()
}

fn write_source(out: &mut String, source: &Source) {
    let data = source.data;
    let mut head = Table::default();
    match source.friend {
        Some(name) => head.text("person", Some(name)),
        None => head.raw("mine", "true").text("person", Some("Me")).text("account", source.account),
    };
    if let Some(id) = source.account_id {
        head.text("key", Some(&account_key(id)));
    }
    if source.live {
        head.raw("live", "true");
    }
    let _ = writeln!(out, "s={}", head.end());
    // Each table gets its own function: Lua limits how much one can hold.
    let mut part = |name: &str, table: String| {
        let _ = writeln!(out, "s.{name}=(function() return {table} end)()");
    };
    part("characters", list(data.characters.iter().map(|c| format!("[{}]={}", quoted(&c.guid), character(c, source)))));
    part("items", numbered(data.items.iter(), |i| {
        let mut t = Table::default();
        t.text("name", i.name.as_deref()).number("quality", i.quality).number("itemLevel", i.item_level).number("icon", i.icon);
        t.end()
    }));
    part("recipes", numbered(data.recipes.iter(), |r| {
        let mut t = Table::default();
        t.text("name", Some(&r.name))
            .number("itemID", r.item_id)
            .number("icon", r.icon)
            .raw("reagents", &list(r.reagents.iter().map(stack)));
        t.end()
    }));
    // The game can show its own tooltips for real item ids, but friends' sheets have none.
    if source.friend.is_some() {
        let lines: BTreeMap<_, _> = data.tooltips.iter().collect();
        part("tooltips", list(lines.into_iter().map(|(link, lines)| {
            let lines = lines.iter().map(|l| {
                let mut t = Table::default();
                t.raw("left", &quoted(&l.left)).text("right", l.right.as_deref());
                t.end()
            });
            format!("[{}]={}", quoted(link), list(lines))
        })));
    }
    out.push_str("all[#all+1]=s\n");
}

/// Stays the same when an account is renamed, so choices made in the game keep
/// pointing at the right one (FNV-1a).
fn account_key(id: &str) -> String {
    let sum = id.bytes().fold(0xcbf2_9ce4_8422_2325_u64, |sum, b| (sum ^ u64::from(b)).wrapping_mul(0x0100_0000_01b3));
    format!("a{sum:016x}")
}

/// The owner's sheets, so the same choices can be used for sharing in the game.
fn sheet(share: &Share, mine: &Data) -> String {
    let mut t = Table::default();
    t.text("id", Some(&share.id)).text("name", Some(share.name.trim()));
    let parts = || PARTS.iter().copied().chain(["gold"]);
    for part in parts().filter(|p| share.usually(p)).chain(share.account_names.then_some("accountNames")) {
        t.raw(part, "true");
    }
    // The addon can't tell which account a character it finds later is on. With
    // different choices per account, only characters known here are shared.
    if share.scope != Scope::All || !share.own.is_empty() || !share.skip.is_empty() {
        let own = mine.characters.iter().filter(|c| share.includes(c) && share.own.contains_key(&c.account));
        t.raw("own", &list(own.map(|c| {
            let parts = parts().filter(|p| share.shares(c, p)).map(|p| format!("{p}=true"));
            format!("[{}]={}", quoted(&c.guid), list(parts))
        })));
        let chosen = mine.characters.iter().filter(|c| share.includes(c));
        t.raw("only", &list(chosen.map(|c| format!("[{}]=true", quoted(&c.guid)))));
        // Nothing to ask in the game when new characters come in by themselves, or
        // when the person already decided.
        if share.scope != Scope::Characters {
            t.raw("joins", "true");
        }
        let known = mine.characters.iter().filter(|c| share.skip.contains(&c.guid) || share.known.contains(&c.guid));
        t.raw("known", &list(known.map(|c| format!("[{}]=true", quoted(&c.guid)))));
    }
    t.end()
}

/// Pictures of characters the addon knows by itself, which only the app can fetch.
pub fn own_figures<'a>(characters: impl Iterator<Item = &'a Character>, in_game: &BTreeSet<String>) -> String {
    let known = characters.filter_map(|c| Some((c, c.picture.as_deref().and_then(figure::file_name).filter(|f| in_game.contains(f))?)));
    format!("ns.shared.figures={}\n", list(known.map(|(c, figure)| format!("[{}]={}", quoted(&c.guid), quoted(&figure)))))
}

/// `at` is when this was written, in seconds since 1970.
pub fn lua(sources: &[Source], shares: &[Share], mine: &Data, at: i64) -> String {
    let mut out = String::from("-- Written by the Character Sheets app. Changes made here are lost.\nlocal _, ns = ...\nlocal all, s = {}, nil\n");
    for source in sources {
        write_source(&mut out, source);
    }
    let _ = writeln!(out, "ns.shared={{at={at},sources=all,sheets={}}}", list(shares.iter().map(|s| sheet(s, mine))));
    out
}

/// A friend who can prove in the game that they own a sheet, see `connect`.
pub struct Link<'a> {
    /// What the person calls this friend, and whom in the game they added the sheet for.
    pub friend: &'a str,
    pub in_game: Option<&'a str>,
    pub data: &'a Data,
    /// The names of the two sheets: the owner's own and the friend's.
    pub mine: String,
    pub theirs: String,
    pub secret: String,
    /// The accounts in the owner's sheet. None for all of them.
    pub accounts: Option<BTreeSet<&'a str>>,
}

/// `own` is for the owner's own accounts, which all read this file. `wrong` has secrets from
/// sheets that turned out not to be from whom they were added for in the game.
pub fn links(links: &[Link], own: Option<&str>, wrong: &[(&str, String)]) -> String {
    let all = list(links.iter().map(|l| {
        let mut t = Table::default();
        t.text("person", Some(l.friend)).text("inGame", l.in_game).text("mine", Some(&l.mine)).text("theirs", Some(&l.theirs)).text("key", Some(&l.secret));
        t.raw("names", &list(l.data.characters.iter().map(|c| quoted(&c.full_name()))));
        if let Some(accounts) = &l.accounts {
            t.raw("accounts", &list(accounts.iter().map(|id| format!("[{}]=true", quoted(&account_key(id))))));
        }
        t.end()
    }));
    let own = own.map(|key| format!("ns.shared.ownKey={}\n", quoted(key))).unwrap_or_default();
    let wrong = list(wrong.iter().map(|(in_game, key)| format!("{{inGame={},key={}}}", quoted(in_game), quoted(key))));
    format!("ns.shared.links={all}\nns.shared.wrong={wrong}\n{own}")
}

/// Tells the addon which version of it this app has ready, and whether the app puts
/// it in by itself. `close` is about the files in the game's folder. `before` is about
/// versions, for a game that is still running an older one than is in its folder.
pub fn newest(addon: &str, manual: bool, close: bool, before: Option<&str>) -> String {
    let before = before.map(|b| format!(",before={}", quoted(b))).unwrap_or_default();
    format!("ns.shared.app={{addon={},manual={manual},close={close}{before}}}\n", quoted(addon))
}
