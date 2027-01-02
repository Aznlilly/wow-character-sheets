//! The app's settings and data, shared by the window and the background check.
use base64::{engine::general_purpose::STANDARD, Engine};
use serde::{Deserialize, Serialize};
use sheets_core::connect;
use sheets_core::whose::{whose, Added, Whose};
use sheets_core::addon::{is_newer, version_number, Addon};
use sheets_core::figure::{self, Figure};
use sheets_core::friends::{self, Shared, Sheet};
use sheets_core::google::{Google, Grant, OauthClient, SystemStore, FRIEND_DELETED, NOTHING_CHOSEN, SHEET_GONE, SHEET_TRASHED, TAKEN_BACK};
use sheets_core::handoff;
use sheets_core::locate::{self, AddonState, Kept, NextStep, SavedFile};
use sheets_core::model::{Character, Data, LiveFriend, SheetFriend, PARTS, SCHEMA};
use sheets_core::share::{checksum, data_for, tabs, Cell, Gone, Scope, Share, Tab, FOR_THE_APP, LAYOUT};
use sheets_core::updates::{self, New, Updates};
use sheets_core::visual::{canvases, day_text, Canvas};
use std::collections::{BTreeMap, BTreeSet, HashMap};
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::atomic::AtomicBool;
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

const RETRY: Duration = Duration::from_secs(300);
const BUILT_IN_CLIENT: &str = include_str!(concat!(env!("OUT_DIR"), "/google-client.json"));
pub const NO_CLIENT: &str = "This copy of the app was built without its Google connection.";
const CLIENT_FILE: &str = "google-client.json";
const SETTINGS_FILE: &str = "settings.json";
/// The addon that was downloaded last.
const ADDON_FILE: &str = "addon.json";
/// How often to look for new versions, unless someone chose otherwise.
const UPDATE_HOURS: u64 = 6;
const LOOK_ON_OPENING: Duration = Duration::from_secs(600);
/// How often to look whether the person's sheets are still in their Drive.
const CHECK_DELETED: Duration = Duration::from_secs(10 * 60);
/// The same when someone comes back to the window.
const DELETED_ON_OPENING: Duration = Duration::from_secs(20);
const LOOK_AGAIN: Duration = Duration::from_secs(3600);

#[derive(Default, Serialize, Deserialize)]
#[serde(default, rename_all = "camelCase")]
struct Settings {
    game: Option<PathBuf>,
    /// The addon was in that game before. Whoever removes it doesn't get it back
    /// until they ask.
    addon_placed: bool,
    shares: Vec<Share>,
    /// Every WoW account seen so far, in the order they appeared.
    accounts: Vec<Account>,
    /// What was recorded of each character, by account. Whatever goes missing from the
    /// game's files was lost there, because the addon never removes anything.
    recorded: BTreeMap<String, BTreeMap<String, Recorded>>,
    friends: Vec<Friend>,
    /// Friends in the game that a sheet was added for, and the key of that sheet, which
    /// turned out to be someone else's. It must not confirm them there.
    not_theirs: Vec<NotTheirs>,
    /// The halves of the sheets' keys that stay here, by the share's id. See `connect`.
    sheet_keys: BTreeMap<String, String>,
    /// What the owner's own accounts on this computer know each other by in the game.
    own_key: Option<String>,
    /// How often friends' sheets are read again. 0 is never, only when asked.
    friend_minutes: Option<u64>,
    /// Off by default: closing the window leaves the app in the tray.
    quit_on_close: bool,
    /// Off by default: the addon gets the other accounts and friends as well.
    hide_in_game: bool,
    /// Off by default: new versions of the app and the addon come by themselves.
    manual_updates: bool,
    /// How often to look for them.
    update_hours: Option<u64>,
    /// The app version that was put in place last. When it still isn't the one
    /// running, trying again would go on forever.
    tried_update: Option<String>,
    /// The version of the app that last used these settings.
    app_version: Option<String>,
    /// Settings of a newer app. Kept, so going back a version loses nothing.
    #[serde(flatten)]
    rest: BTreeMap<String, serde_json::Value>,
}

impl Settings {
    fn equip(&mut self) {
        connect::equip(&mut self.shares, &mut self.sheet_keys);
        self.own_key = self.own_key.take().or_else(connect::own);
    }

    /// 0 when nothing should happen by itself.
    fn update_hours(&self) -> u64 {
        if self.manual_updates { 0 } else { self.update_hours.unwrap_or(UPDATE_HOURS).max(1) }
    }
}

#[derive(Clone, Serialize, Deserialize)]
struct Account {
    id: String,
    /// Chosen by the person. The id can be a login name, so it isn't shown in sheets.
    name: String,
    used: bool,
}

#[derive(Clone, Default, PartialEq, Serialize, Deserialize)]
struct Recorded {
    name: String,
    parts: BTreeSet<String>,
}

fn recorded(data: &Data) -> BTreeMap<String, Recorded> {
    let parts = |c: &Character| PARTS.iter().filter(|p| c.recorded(p)).map(|p| p.to_string()).collect();
    data.characters.iter().map(|c| (c.guid.clone(), Recorded { name: c.full_name(), parts: parts(c) })).collect()
}

const PREVIEW_ROWS: usize = 14;

#[derive(Serialize)]
pub struct Preview {
    title: &'static str,
    header: Vec<&'static str>,
    rows: Vec<Vec<Cell>>,
    total: usize,
    /// For a tab with pictures, instead of rows.
    canvas: Option<Canvas>,
}

#[derive(Default)]
struct Inner {
    settings: Settings,
    /// Everyone from the accounts in use, put together from `by_account`.
    data: Data,
    by_account: BTreeMap<String, Data>,
    data_error: Option<String>,
    /// What was last read, and what the previous check saw. The file is only
    /// read once it has stopped changing.
    loaded: Option<Vec<SavedFile>>,
    seen: Vec<SavedFile>,
    share_errors: HashMap<String, String>,
    retry_after: HashMap<String, Instant>,
    shared: HashMap<String, Shared>,
    friend_errors: HashMap<String, String>,
    friends_checked: Option<Instant>,
    sheets_checked: Option<Instant>,
    deleted_checked: Option<Instant>,
    /// What was found in a sheet the last time it was repaired.
    repaired: HashMap<String, String>,
    /// When to write the addon's copy again. None while it's up to date.
    hand_off_at: Option<Instant>,
    /// The last version that changed the addon this app has ready, for the notice in the game.
    newest_addon: String,
    /// Whether the game has to be closed for it.
    newest_needs_close: bool,
    /// Whoever runs an older version than this one has to restart the game for it.
    restart_before: Option<String>,
    /// Figures the armory didn't have, and when it was asked.
    no_figure: HashMap<String, Instant>,
}

/// The armory takes hours to notice new gear, so asking more often is no use.
const FIGURE_AGE: Duration = Duration::from_secs(6 * 3600);
const NO_FIGURE: Duration = Duration::from_secs(3600);

const FRIEND_MINUTES: u64 = 15;
const CHECK_SHEETS: Duration = Duration::from_secs(15 * 60);

#[derive(Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
struct Friend {
    /// The Google Sheet's id.
    id: String,
    name: String,
    refreshed_at: Option<i64>,
    /// Whom in the game it was added for, by the name they were added with there.
    #[serde(default)]
    in_game: Option<String>,
    /// The person said that it's really this friend's, whatever it looks like.
    #[serde(default)]
    sure: bool,
    /// Added since the app looks whose sheet it is, so it may ask when nothing tells.
    #[serde(default)]
    ask: bool,
}

#[derive(Clone, PartialEq, Serialize, Deserialize)]
struct NotTheirs {
    in_game: String,
    key: String,
}

/// Why a sheet may not be from the friend it was added for.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct Doubt {
    /// Whose it looks like. None when nothing tells.
    other: Option<String>,
    /// Who is in it, so the person can see for themselves.
    characters: Vec<String>,
}

impl Inner {
    /// Told by the account that saved last.
    fn addon_step(&self) -> Option<NextStep> {
        let last = self.loaded.iter().flatten().max_by_key(|f| f.modified)?;
        let saved_by = self.by_account.get(&last.account)?.saved_by.as_deref();
        locate::next_step(self.settings.game.as_deref()?, saved_by, last.modified)
    }

    fn combine(&mut self) {
        self.data = Data::together(self.settings.accounts.iter().filter(|a| a.used).filter_map(|a| self.by_account.get(&a.id)));
        self.hand_off_at = Some(Instant::now());
    }

    /// Everything the addon can't see for itself: it only knows one WoW account.
    fn hand_off(&mut self) {
        if !self.hand_off_at.is_some_and(|at| at <= Instant::now()) {
            return;
        }
        let Some(game) = &self.settings.game else { return };
        let live = self.live_friends();
        let figures = locate::figures(game);
        let figures = &figures;
        let mut sources = Vec::new();
        // Each account with whatever is newer in the copies the others got in the game.
        let used: Vec<&Data> = self.settings.accounts.iter().filter(|a| a.used).filter_map(|a| self.by_account.get(&a.id)).collect();
        let current: BTreeMap<&str, Data> = self
            .settings
            .accounts
            .iter()
            .filter(|a| a.used && !self.settings.hide_in_game)
            .filter_map(|a| {
                let mut data = self.by_account.get(&a.id)?.clone();
                used.iter().for_each(|other| data.freshen(other));
                Some((a.id.as_str(), data))
            })
            .collect();
        if !self.settings.hide_in_game {
            for account in self.settings.accounts.iter().filter(|a| a.used) {
                if let Some(data) = current.get(account.id.as_str()) {
                    sources.push(handoff::Source { friend: None, account: Some(&account.name), account_id: Some(&account.id), data, sections: None, live: false, figures });
                }
            }
            let wrong = self.wrong_sheets();
            for friend in self.settings.friends.iter().filter(|f| !wrong.contains(&f.id)) {
                if let Some(shared) = self.shared.get(&friend.id) {
                    sources.push(handoff::Source { friend: Some(&friend.name), account: None, account_id: None, data: &shared.data, sections: Some(&shared.sections), live: false, figures });
                }
            }
            // The addon already has its own copy of the owner's other accounts.
            for (_, friend, name) in live.iter().filter(|(_, f, _)| !f.own) {
                sources.push(handoff::Source { friend: Some(name), account: None, account_id: None, data: &friend.data, sections: Some(&friend.sections), live: true, figures });
            }
        }
        let mut text = handoff::lua(&sources, &self.settings.shares, &self.data, now());
        if !self.settings.hide_in_game {
            // An own account that is played on another computer.
            let own = live.iter().filter(|(_, f, _)| f.own).flat_map(|(_, f, _)| f.dressed());
            text += &handoff::own_figures(own, figures);
        }
        text += &handoff::links(&self.links(), self.settings.own_key.as_deref(), &self.wrong_links());
        text += &handoff::newest(&self.newest_addon, self.settings.manual_updates, self.newest_needs_close, self.restart_before.as_deref());
        let written = locate::write_shared(game, &text);
        // The game may be reading the file right now, so a failure is tried again.
        self.hand_off_at = written.is_err().then(|| Instant::now() + Duration::from_secs(30));
    }

    /// The numbers that friends in the game know the owner by. Only those who were shown a
    /// character from an account in this sheet: for anyone else it would give away that the
    /// sheet is from the same person.
    fn numbers(&self, share: &Share) -> BTreeSet<&str> {
        let accounts: BTreeSet<&str> = self.data.characters.iter().filter(|c| share.includes(c)).map(|c| c.account.as_str()).collect();
        let files = accounts.into_iter().filter_map(|id| self.by_account.get(id));
        files
            .flat_map(|data| data.friends.iter().filter(|f| !f.own && f.told.iter().any(|guid| data.characters.iter().any(|c| c.guid == *guid))))
            .flat_map(|f| f.numbers.iter().map(String::as_str))
            .collect()
    }

    /// Whose a friend's sheet is, as far as it can be told. None while it wasn't read.
    fn whose(&self, id: &str) -> Option<Whose> {
        let all: Vec<Added> = self
            .settings
            .friends
            .iter()
            .filter_map(|f| Some(Added { id: &f.id, name: &f.name, in_game: f.in_game.as_deref(), shared: self.shared.get(&f.id)? }))
            .collect();
        let live: Vec<&LiveFriend> = self.settings.accounts.iter().filter(|a| a.used).filter_map(|a| self.by_account.get(&a.id)).flat_map(|d| &d.friends).collect();
        Some(whose(*all.iter().find(|s| s.id == id)?, &all, &live))
    }

    /// What the person has to decide about a friend's sheet, if anything.
    fn doubt(&self, friend: &Friend) -> Option<Doubt> {
        if friend.sure {
            return None;
        }
        let other = match self.whose(&friend.id)? {
            Whose::Other { name, .. } => Some(name),
            Whose::Unclear { odd } if odd || friend.ask => None,
            _ => return None,
        };
        let characters = self.shared.get(&friend.id)?.data.characters.iter().map(Character::full_name).collect();
        Some(Doubt { other, characters })
    }

    /// Sheets on the card of someone they aren't from. Nothing of them is used before the
    /// person decided.
    fn wrong_sheets(&self) -> BTreeSet<String> {
        self.settings.friends.iter().filter(|f| self.doubt(f).is_some_and(|d| d.other.is_some())).map(|f| f.id.clone()).collect()
    }

    /// What those sheets could have confirmed in the game.
    fn wrong_links(&self) -> Vec<(&str, String)> {
        let keys = &self.settings.sheet_keys;
        self.settings.not_theirs.iter().flat_map(|n| keys.values().filter_map(|own| Some((n.in_game.as_str(), connect::secret(own, &n.key)?)))).collect()
    }

    /// Remembers that a sheet isn't from whom it was added for, before it goes to someone else.
    fn disown(&mut self, id: &str) {
        let Some(friend) = self.settings.friends.iter().find(|f| f.id == id) else { return };
        let (Some(in_game), Some(key)) = (friend.in_game.clone(), self.shared.get(id).and_then(|s| s.key.clone())) else { return };
        let wrong = NotTheirs { in_game, key };
        if !self.settings.not_theirs.contains(&wrong) {
            self.settings.not_theirs.push(wrong);
        }
    }

    /// The person says that this sheet is from that friend after all.
    fn own_up(&mut self, id: &str) {
        let Some(friend) = self.settings.friends.iter().find(|f| f.id == id) else { return };
        let Some(key) = self.shared.get(id).and_then(|s| s.key.as_ref()) else { return };
        self.settings.not_theirs.retain(|n| n.key != *key || friend.in_game.as_ref() != Some(&n.in_game));
    }

    /// Nothing that was read from a friend's sheet stays here, or in the game.
    fn forget_sheet(&mut self, folder: &Path, id: &str) {
        if self.settings.friends.iter().any(|f| f.id == id) {
            let _ = fs::remove_file(friend_file(folder, id));
        }
        if self.shared.remove(id).is_some() {
            self.hand_off_at = Some(Instant::now());
        }
    }

    /// Every pair of a friend's sheet and one of the owner's. The friend's app comes to the
    /// same secret once they added that one.
    fn links(&self) -> Vec<handoff::Link<'_>> {
        let mut links = Vec::new();
        for friend in self.settings.friends.iter().filter(|f| self.doubt(f).is_none()) {
            let Some(shared) = self.shared.get(&friend.id).filter(|s| !s.edited) else { continue };
            let Some(theirs) = &shared.key else { continue };
            for share in self.settings.shares.iter().filter(|s| s.sheet_id.is_some()) {
                let Some(mine) = &share.public_key else { continue };
                let Some(secret) = self.settings.sheet_keys.get(&share.id).and_then(|own| connect::secret(own, theirs)) else { continue };
                let accounts = self.data.characters.iter().filter(|c| share.includes(c)).map(|c| c.account.as_str()).collect();
                links.push(handoff::Link {
                    friend: &friend.name,
                    in_game: friend.in_game.as_deref(),
                    data: &shared.data,
                    mine: connect::name(mine),
                    theirs: connect::name(theirs),
                    secret,
                    accounts: (share.scope != Scope::All || !share.skip.is_empty()).then_some(accounts),
                });
            }
        }
        links
    }

    /// Friends who share in the game, with the account they share with and their
    /// name. Someone who also shares a sheet goes by the name given to that sheet.
    fn live_friends(&self) -> Vec<(&str, &LiveFriend, String)> {
        let used = self.settings.accounts.iter().filter(|a| a.used);
        let all = used.filter_map(|a| Some((a.id.as_str(), self.by_account.get(&a.id)?))).flat_map(|(id, data)| data.friends.iter().map(move |f| (id, f)));
        // The owner's other accounts are read from their own files.
        let mine = |f: &LiveFriend| f.own && f.data.characters.iter().any(|c| self.by_account.values().any(|d| d.characters.iter().any(|m| m.guid == c.guid)));
        let known = all.filter(|(_, f)| !f.data.characters.is_empty() && !mine(f));
        // A sheet on the wrong card still has the name of the friend it was added for, but
        // whoever is in it must not get that name.
        let wrong = self.wrong_sheets();
        let sheets: Vec<SheetFriend> =
            self.settings.friends.iter().map(|f| SheetFriend { name: &f.name, in_game: f.in_game.as_deref(), data: self.shared.get(&f.id).filter(|_| !wrong.contains(&f.id)).map(|s| &s.data) }).collect();
        known
            .map(|(id, friend)| {
                let sheet = friend.sheet_name(&sheets).map(str::to_string);
                let name = sheet.or_else(|| friend.label.clone()).unwrap_or_else(|| if friend.own { "My other account".into() } else { friend.added.clone() });
                (id, friend, name)
            })
            .collect()
    }

    /// Everyone whose gear can be seen, so whose figure can be too.
    fn pictures(&self) -> BTreeSet<String> {
        let mine = self.data.characters.iter();
        let wrong = self.wrong_sheets();
        let friends = self.shared.iter().filter(|(id, _)| !wrong.contains(*id)).map(|(_, s)| s).filter(|s| s.sections.contains(&"gear")).flat_map(|s| &s.data.characters);
        let shown = friends.filter(|c| !c.private.iter().any(|p| p == "gear"));
        let live = self.live_friends();
        let live = live.iter().flat_map(|(_, friend, _)| friend.dressed());
        mine.chain(shown).chain(live).filter_map(|c| c.picture.clone()).collect()
    }

    /// Characters that were recorded before and now aren't, or not as much of them: the game
    /// was reinstalled, or its files were deleted or damaged.
    fn lost(&self) -> Vec<String> {
        if self.loaded.is_none() {
            return Vec::new();
        }
        let used = self.settings.accounts.iter().filter(|a| a.used).filter_map(|a| self.settings.recorded.get_key_value(&a.id));
        let lost = used.flat_map(|(id, before)| {
            let now = self.by_account.get(id).map(recorded).unwrap_or_default();
            before.iter().filter(move |(guid, was)| now.get(*guid).is_none_or(|is| !was.parts.is_subset(&is.parts))).map(|(_, was)| was.name.clone())
        });
        lost.collect()
    }

    /// The sheets to update by themselves now.
    fn due(&self) -> Vec<String> {
        // A sheet can be the only place that still has what was lost.
        if !self.lost().is_empty() {
            return Vec::new();
        }
        let newest = self.saved_at();
        let waiting = |id: &str| self.retry_after.get(id).is_some_and(|t| Instant::now() < *t);
        let shares = self.settings.shares.iter();
        let due = shares.filter(|s| s.auto && s.sheet_id.is_some() && s.gone.is_none() && (s.stale || s.published_sum.is_none() || newest > s.published_at) && !waiting(&s.id));
        due.map(|s| s.id.clone()).collect()
    }

    /// Adds what was recorded since. Returns whether there was anything.
    fn remember(&mut self) -> bool {
        let mut changed = false;
        for (id, data) in &self.by_account {
            let known = self.settings.recorded.entry(id.clone()).or_default();
            for (guid, is) in recorded(data) {
                let was = known.entry(guid).or_default();
                let all = Recorded { name: is.name, parts: was.parts.union(&is.parts).cloned().collect() };
                if *was != all {
                    (*was, changed) = (all, true);
                }
            }
        }
        changed
    }

    fn saved_at(&self) -> Option<i64> {
        self.seen.iter().filter_map(|f| seconds(f.modified?)).max()
    }
}

pub struct App {
    folder: PathBuf,
    version: String,
    /// This program's file. Asked early, because it is renamed during an update.
    program: Option<PathBuf>,
    /// The addon this app installs: its own, or a newer one that was downloaded.
    addon: Mutex<Arc<Addon>>,
    updates: Mutex<UpdateState>,
    /// One look for new versions at a time: by itself, or because someone asked.
    looking: Mutex<()>,
    inner: Mutex<Inner>,
    google: Mutex<Google>,
    /// Someone gave up on what they were doing in the browser.
    pub gave_up: AtomicBool,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
pub struct View {
    game: Option<PathBuf>,
    addon: Option<AddonState>,
    /// It was there before, and someone took it out.
    addon_removed: bool,
    /// The version in the game's folder, if any.
    addon_version: Option<String>,
    /// What to do in the game before a new addon is in use.
    addon_step: Option<NextStep>,
    versions: Versions,
    updates: UpdateState,
    /// 0 is never, only when asked.
    update_hours: u64,
    accounts: Vec<AccountView>,
    /// When the game last saved new data.
    saved_at: Option<i64>,
    data: Data,
    data_error: Option<String>,
    /// Characters whose saved data is gone, while sheets wait for an answer.
    lost: Vec<String>,
    google_ready: bool,
    signed_in: bool,
    /// Something about how the sign-in is kept on this computer.
    sign_in_problem: Option<&'static str>,
    /// "windows", "linux" or "macos", for the words that differ.
    system: &'static str,
    /// Whether the app replaces itself with new versions.
    updates_itself: bool,
    shares: Vec<Share>,
    share_errors: HashMap<String, String>,
    friends: Vec<FriendView>,
    live_friends: Vec<LiveView>,
    friend_minutes: u64,
    quit_on_close: bool,
    hide_in_game: bool,
}

/// While working on the app, and in its tests, updates can come from a test server instead.
fn update_source() -> Updates {
    match std::env::var("CHARACTER_SHEETS_UPDATES") {
        Ok(test) if cfg!(any(test, debug_assertions)) => Updates::at(&test, &test),
        _ => Updates::default(),
    }
}

#[derive(Default, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
struct UpdateState {
    /// The new version of the app that starts next time.
    app: Option<String>,
    /// A new addon goes in once the game is closed.
    waiting: bool,
    /// It went in while the game was running.
    needs_reload: bool,
    checked_at: Option<i64>,
    problem: Option<String>,
    /// Why the addon couldn't be put in the game.
    addon_problem: Option<String>,
    #[serde(skip)]
    next: Option<Instant>,
    /// The last version a friend's addon mentioned. Each is a reason to look once.
    #[serde(skip)]
    heard_of: Option<String>,
    /// When it last tried, also without an answer.
    #[serde(skip)]
    looked: Option<Instant>,
    /// Someone who only updates when they ask did ask, and the game was open.
    #[serde(skip)]
    asked: bool,
}

#[derive(Serialize)]
struct Versions {
    app: String,
    /// The one this app installs.
    addon: String,
}

#[derive(Serialize)]
struct FriendView {
    #[serde(flatten)]
    friend: Friend,
    #[serde(flatten)]
    shared: Shared,
    error: Option<String>,
    doubt: Option<Doubt>,
}

/// A friend who shares in the game, in the same shape as one with a sheet.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct LiveView {
    id: String,
    name: String,
    live: bool,
    added: String,
    /// Another account of the owner's own.
    own: bool,
    refreshed_at: Option<i64>,
    #[serde(flatten)]
    shared: Shared,
}

#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct AccountView {
    #[serde(flatten)]
    account: Account,
    characters: usize,
    /// Every account has its own file, which the game writes when that account logs out.
    saved_at: Option<i64>,
}

fn seconds(time: SystemTime) -> Option<i64> {
    Some(time.duration_since(UNIX_EPOCH).ok()?.as_secs() as i64)
}

fn now() -> i64 {
    seconds(SystemTime::now()).unwrap_or(0)
}

/// Writes to a second file first, so a crash can't leave half a settings file.
fn write_safely(path: &Path, text: &str) -> Result<(), String> {
    let write = || -> std::io::Result<()> {
        fs::create_dir_all(path.parent().unwrap_or(Path::new(".")))?;
        let temporary = path.with_extension("tmp");
        fs::write(&temporary, text)?;
        fs::rename(temporary, path)
    };
    write().map_err(|e| format!("Couldn't save {}: {e}", path.display()))
}

/// What a sheet would hold right now.
fn contents(inner: &Inner, share: &Share) -> (Vec<Tab>, Vec<Canvas>) {
    let names = inner.settings.accounts.iter().map(|a| (a.id.clone(), a.name.clone())).collect();
    let data = data_for(&inner.by_account, &inner.data, share);
    let secret = inner.settings.sheet_keys.get(&share.id);
    let share = &Share { marks: secret.and_then(|own| connect::marks(inner.numbers(share).into_iter(), own)), ..share.clone() };
    (tabs(&data, share, &names), canvases(&data, share, &names))
}

fn friend_file(folder: &Path, id: &str) -> PathBuf {
    folder.join("friends").join(format!("{id}.json"))
}

impl App {
    pub fn load(folder: PathBuf, version: String) -> App {
        let settings_file = folder.join(SETTINGS_FILE);
        let mut settings = Settings::default();
        if let Ok(text) = fs::read_to_string(&settings_file) {
            match serde_json::from_str(&text) {
                Ok(read) => settings = read,
                // Keep the unreadable file: it holds the links to published sheets.
                Err(_) => drop(fs::rename(&settings_file, settings_file.with_extension("broken.json"))),
            }
        }
        let updated = settings.app_version.as_ref() != Some(&version);
        if updated {
            // In case the new version turns out to have a problem with them.
            let before = settings.app_version.as_deref().filter(|v| version_number(v).is_some()).unwrap_or("first");
            let _ = fs::copy(&settings_file, folder.join(format!("settings-before-{version}-from-{before}.json")));
            settings.app_version = Some(version.clone());
        }
        settings.shares.iter_mut().for_each(Share::upgrade);
        let keys = (settings.sheet_keys.clone(), settings.own_key.clone());
        settings.equip();
        // New ones have to be saved, or friends would get others after every start.
        let equipped = keys != (settings.sheet_keys.clone(), settings.own_key.clone());
        if !settings.game.as_ref().is_some_and(|g| g.is_dir()) {
            settings.game = locate::find_game();
        }
        settings.friends.retain(|f| friends::valid_id(&f.id));
        // Shows what was read last time until the first refresh.
        let shared = settings
            .friends
            .iter()
            .filter_map(|f| {
                let text = fs::read_to_string(friend_file(&folder, &f.id)).ok()?;
                let sheet: Sheet = serde_json::from_str(&text).ok()?;
                Some((f.id.clone(), friends::read(&f.id, &sheet).ok()?))
            })
            .collect();
        let mut addon = Addon::built_in();
        let downloaded = fs::read_to_string(folder.join(ADDON_FILE)).ok().and_then(|text| Addon::from_package(&text).ok());
        if let Some(newer) = downloaded.filter(|a| is_newer(&a.version, &addon.version) && a.schema <= SCHEMA) {
            addon = newer;
        }
        let (newest_addon, restart_before) = (addon.changed(), addon.restart_before().map(str::to_string));
        let app = App {
            folder,
            version,
            program: updates::own_program(),
            addon: Mutex::new(Arc::new(addon)),
            updates: Mutex::default(),
            looking: Mutex::default(),
            inner: Mutex::new(Inner { settings, shared, newest_addon, restart_before, ..Default::default() }),
            google: Mutex::new(Google::new(Default::default(), Box::new(SystemStore))),
            gave_up: AtomicBool::new(false),
        };
        if updated || equipped {
            let _ = app.save(&app.inner());
        }
        if let Some(program) = &app.program {
            updates::tidy(program);
        }
        app
    }

    fn inner(&self) -> MutexGuard<'_, Inner> {
        self.inner.lock().unwrap_or_else(|e| e.into_inner())
    }

    pub fn google(&self) -> MutexGuard<'_, Google> {
        self.google.lock().unwrap_or_else(|e| e.into_inner())
    }

    fn save(&self, inner: &Inner) -> Result<(), String> {
        let text = serde_json::to_string_pretty(&inner.settings).map_err(|e| e.to_string())?;
        write_safely(&self.folder.join(SETTINGS_FILE), &text)
    }

    pub fn view(&self) -> View {
        let google_ready = self.client().is_some();
        // Reads the saved sign-in directly, so the window never waits for a
        // publish that is in progress.
        let signed_in = sheets_core::google::TokenStore::load(&SystemStore).is_some();
        let (addon, updates) = (self.addon(), self.updates().clone());
        let inner = self.inner();
        View {
            addon: inner.settings.game.as_deref().map(|game| locate::addon_state(game, &addon)),
            addon_removed: inner.settings.addon_placed && inner.settings.game.as_deref().is_some_and(|g| locate::addon_state(g, &addon) == AddonState::Missing),
            addon_version: inner.settings.game.as_deref().and_then(locate::addon_version),
            addon_step: inner.addon_step(),
            versions: Versions { app: self.version.clone(), addon: addon.version.clone() },
            updates,
            update_hours: inner.settings.update_hours(),
            game: inner.settings.game.clone(),
            accounts: inner
                .settings
                .accounts
                .iter()
                .map(|a| AccountView {
                    account: a.clone(),
                    characters: inner.by_account.get(&a.id).map_or(0, |d| d.characters.len()),
                    saved_at: inner.seen.iter().filter(|f| f.account == a.id).filter_map(|f| seconds(f.modified?)).max(),
                })
                .collect(),
            saved_at: inner.saved_at(),
            data: inner.data.clone(),
            data_error: inner.data_error.clone(),
            lost: if inner.settings.shares.iter().any(|s| s.auto && s.sheet_id.is_some()) { inner.lost() } else { Vec::new() },
            google_ready,
            signed_in,
            sign_in_problem: SystemStore::problem(),
            system: std::env::consts::OS,
            updates_itself: self.program.is_some(),
            shares: inner.settings.shares.clone(),
            share_errors: inner.share_errors.clone(),
            friends: inner
                .settings
                .friends
                .iter()
                .map(|f| {
                    let doubt = inner.doubt(f);
                    let shared = inner.shared.get(&f.id);
                    FriendView {
                        friend: f.clone(),
                        shared: if doubt.as_ref().is_some_and(|d| d.other.is_some()) {
                            Shared { title: shared.map(|s| s.title.clone()).unwrap_or_default(), ..Default::default() }
                        } else {
                            shared.cloned().unwrap_or_default()
                        },
                        error: inner.friend_errors.get(&f.id).cloned(),
                        doubt,
                    }
                })
                .collect(),
            live_friends: inner
                .live_friends()
                .into_iter()
                .map(|(account, f, name)| LiveView {
                    id: format!("game:{account}:{}", f.added),
                    name,
                    live: true,
                    added: f.added.clone(),
                    own: f.own,
                    refreshed_at: f.at,
                    shared: Shared { title: String::new(), data: f.data.clone(), sections: f.sections.clone(), ..Default::default() },
                })
                .collect(),
            friend_minutes: inner.settings.friend_minutes.unwrap_or(FRIEND_MINUTES),
            quit_on_close: inner.settings.quit_on_close,
            hide_in_game: inner.settings.hide_in_game,
        }
    }

    pub fn game(&self) -> Option<PathBuf> {
        self.inner().settings.game.clone()
    }

    pub fn set_game(&self, game: PathBuf) -> Result<(), String> {
        let mut inner = self.inner();
        if inner.settings.game.as_ref() != Some(&game) {
            inner.settings.addon_placed = false;
        }
        inner.settings.game = Some(game);
        inner.hand_off_at = Some(Instant::now());
        self.save(&inner)?;
        drop(inner);
        self.keep_addon();
        Ok(())
    }

    pub fn save_account(&self, id: &str, name: &str, used: bool) -> Result<(), String> {
        let name = name.trim();
        if name.is_empty() {
            return Err("Give the account a name.".into());
        }
        let mut inner = self.inner();
        let account = inner.settings.accounts.iter_mut().find(|a| a.id == id).ok_or("That account is gone.")?;
        account.name = name.to_string();
        account.used = used;
        // Sheets have to follow, also when the game has nothing new to say.
        inner.settings.shares.iter_mut().for_each(|s| s.stale = true);
        inner.combine();
        self.save(&inner)
    }

    pub fn quit_on_close(&self) -> bool {
        self.inner().settings.quit_on_close
    }

    pub fn set_quit_on_close(&self, on: bool) -> Result<(), String> {
        let mut inner = self.inner();
        inner.settings.quit_on_close = on;
        self.save(&inner)
    }

    pub fn set_hide_in_game(&self, on: bool) -> Result<(), String> {
        let mut inner = self.inner();
        inner.settings.hide_in_game = on;
        inner.hand_off_at = Some(Instant::now());
        self.save(&inner)
    }

    fn addon(&self) -> Arc<Addon> {
        self.addon.lock().unwrap_or_else(|e| e.into_inner()).clone()
    }

    fn updates(&self) -> MutexGuard<'_, UpdateState> {
        self.updates.lock().unwrap_or_else(|e| e.into_inner())
    }

    /// 0 turns it off.
    pub fn set_update_hours(&self, hours: u64) -> Result<(), String> {
        let mut inner = self.inner();
        let was_off = inner.settings.manual_updates;
        inner.settings.manual_updates = hours == 0;
        if hours > 0 {
            inner.settings.update_hours = Some(hours);
        }
        inner.hand_off_at = Some(Instant::now());
        self.save(&inner)?;
        drop(inner);
        // Turned on again: look right away. A shorter wait counts from now.
        let mut state = self.updates();
        let soonest = Instant::now() + Duration::from_secs(hours * 3600);
        state.next = if was_off { None } else { state.next.map(|at| at.min(soonest)) };
        Ok(())
    }

    /// Whether to start the new version now, without anyone noticing.
    pub fn may_restart(&self) -> bool {
        self.updates().app.is_some() && !self.inner().settings.manual_updates
    }

    pub fn program(&self) -> Option<PathBuf> {
        self.program.clone()
    }

    /// Runs every half minute. Returns true when the window should redraw.
    pub fn update(&self) -> bool {
        let _turn = self.looking.lock().unwrap_or_else(|e| e.into_inner());
        let before = serde_json::to_string(&*self.updates()).ok();
        let mut installed = false;
        if self.inner().settings.manual_updates {
            if self.updates().asked {
                installed = self.finish_asked();
            } else {
                self.look_at_files();
                self.updates().waiting = false;
            }
        } else {
            let due = self.updates().next.is_none_or(|at| at <= Instant::now());
            if due {
                installed = self.find_missing_game();
                let _ = self.look_for_updates();
            }
            installed |= self.keep_addon();
        }
        installed || before != serde_json::to_string(&*self.updates()).ok()
    }

    /// Someone is looking at the window, so it should know what is new. Not more often
    /// than every ten minutes, and the look itself happens in `update`.
    pub fn window_in_use(&self) {
        let mut state = self.updates();
        if state.looked.is_some_and(|at| at.elapsed() > LOOK_ON_OPENING) {
            state.next = None;
        }
        drop(state);
        // They may come from deleting a sheet in the browser.
        let mut inner = self.inner();
        if inner.deleted_checked.is_some_and(|at| at.elapsed() > DELETED_ON_OPENING) {
            inner.deleted_checked = None;
        }
    }

    /// When someone presses the button: looks for both parts, and an addon that is
    /// newer than the one in the game goes in right away if it can.
    pub fn check_now(&self) -> Result<(), String> {
        let _turn = self.looking.lock().unwrap_or_else(|e| e.into_inner());
        self.find_missing_game();
        let result = self.look_for_updates();
        // Also when GitHub didn't answer: the app may have a newer one already.
        self.finish_asked();
        result
    }

    /// For those who only update when they ask, it goes on until the addon is in.
    fn finish_asked(&self) -> bool {
        let installed = self.keep_addon();
        let mut state = self.updates();
        state.asked = state.waiting;
        installed
    }

    /// The sheets may go on with what there is now.
    pub fn accept_lost(&self) -> Result<(), String> {
        let mut inner = self.inner();
        inner.settings.recorded.clear();
        inner.remember();
        self.save(&inner)
    }

    /// The game may have been installed after this app, or again somewhere else.
    fn find_missing_game(&self) -> bool {
        match (!self.game().is_some_and(|g| g.is_dir())).then(locate::find_game).flatten() {
            Some(game) => self.set_game(game).is_ok(),
            None => false,
        }
    }

    /// Downloads whatever is newer. The app is replaced on disk and starts next time.
    fn look_for_updates(&self) -> Result<(), String> {
        let result = self.download_updates(&update_source());
        let wait = Duration::from_secs(self.inner().settings.update_hours().max(1) * 3600);
        let mut state = self.updates();
        state.next = Some(Instant::now() + if result.is_ok() { wait } else { LOOK_AGAIN });
        state.looked = Some(Instant::now());
        state.problem = result.as_ref().err().cloned();
        if result.is_ok() {
            state.checked_at = Some(now());
        }
        result
    }

    /// Each part on its own: a problem with one doesn't hold up the other.
    fn download_updates(&self, updates: &Updates) -> Result<(), String> {
        let app = self.updates().app.clone().unwrap_or_else(|| self.version.clone());
        let mut result = Ok(());
        let addon = self.addon().version.clone();
        let parts = [("addon", addon.as_str()), ("app", app.as_str())];
        // Without its own file, something else keeps the app up to date.
        let parts = if self.program.is_some() { &parts[..] } else { &parts[..1] };
        for new in updates.newest(parts)? {
            let done = if new.part == "addon" { self.take_addon(updates, &new) } else { self.take_app(updates, new) };
            result = result.and(done);
        }
        result
    }

    fn take_addon(&self, updates: &Updates, new: &New) -> Result<(), String> {
        let text = String::from_utf8(updates.download(new)?).map_err(|e| e.to_string())?;
        let addon = Addon::from_package(&text)?;
        if addon.version != new.version {
            return Err("The new addon doesn't match its description, so it wasn't used.".into());
        }
        // It saves in a way this app can't read yet. The new app comes first.
        if addon.schema > SCHEMA {
            return Ok(());
        }
        write_safely(&self.folder.join(ADDON_FILE), &text)?;
        let mut inner = self.inner();
        (inner.newest_addon, inner.hand_off_at) = (addon.changed(), Some(Instant::now()));
        inner.restart_before = addon.restart_before().map(str::to_string);
        drop(inner);
        *self.addon.lock().unwrap_or_else(|e| e.into_inner()) = Arc::new(addon);
        Ok(())
    }

    fn take_app(&self, updates: &Updates, new: New) -> Result<(), String> {
        if self.inner().settings.tried_update.as_ref() == Some(&new.version) {
            return Ok(());
        }
        let program = self.program.as_ref().ok_or("The app couldn't find its own file.")?;
        updates::replace_program(program, &updates.download(&new)?, &new.version)?;
        let mut inner = self.inner();
        inner.settings.tried_update = Some(new.version.clone());
        self.save(&inner)?;
        drop(inner);
        self.updates().app = Some(new.version);
        Ok(())
    }

    /// Lets the addon say what its next version needs.
    fn look_at_files(&self) {
        let (addon, game) = (self.addon(), self.game());
        let close = game.is_some_and(|game| locate::needs_close(&game, &addon));
        let mut inner = self.inner();
        if inner.newest_needs_close != close {
            (inner.newest_needs_close, inner.hand_off_at) = (close, Some(Instant::now()));
        }
    }

    /// Not for those who only update when they ask.
    pub fn keep_addon_at_start(&self) -> bool {
        !self.inner().settings.manual_updates && self.keep_addon()
    }

    /// Installs the addon where it's missing, and keeps it whole and up to date.
    /// Returns true when it went in.
    pub fn keep_addon(&self) -> bool {
        let addon = self.addon();
        let (game, before) = {
            let inner = self.inner();
            let Some(game) = inner.settings.game.clone() else { return false };
            // Gone with the whole game isn't the same as taken out by someone.
            let started_over = locate::started_over(&game, inner.settings.accounts.iter().map(|a| a.id.as_str()));
            (game, inner.settings.addon_placed && !started_over)
        };
        let mut placed = before;
        self.look_at_files();
        let kept = locate::keep_addon(&game, &addon, &mut placed);
        let mut state = self.updates();
        state.waiting = kept == Ok(Kept::Waiting);
        state.asked &= state.waiting;
        drop(state);
        let installed = matches!(kept, Ok(Kept::Installed | Kept::NeedsReload | Kept::Renumbered));
        // With only a new number, whatever the last one needed still counts.
        if installed && kept != Ok(Kept::Renumbered) {
            self.updates().needs_reload = kept == Ok(Kept::NeedsReload);
        }
        let mut inner = self.inner();

        if placed != before && inner.settings.game.as_ref() == Some(&game) {
            inner.settings.addon_placed = placed;
            let _ = self.save(&inner);
        }
        if installed {
            inner.hand_off_at = Some(Instant::now());
        }
        drop(inner);
        let mut updates = self.updates();
        match kept {
            Err(e) => updates.addon_problem = Some(e),
            Ok(_) => updates.addon_problem = None,
        }
        installed
    }

    /// When someone presses the button.
    pub fn install_addon(&self) -> Result<(), String> {
        let addon = self.addon();
        let mut inner = self.inner();
        let game = inner.settings.game.clone().ok_or("Choose your WoW folder first.")?;
        let running = locate::addon_state(&game, &addon) != AddonState::Missing && locate::game_running(&game);
        if running && locate::needs_close(&game, &addon) {
            return Err("This version brings new files, so WoW has to be closed completely first. Close it, then try again.".into());
        }
        let renumbered = locate::only_renumbers(&game, &addon);
        locate::install_addon(&game, &addon)?;
        inner.settings.addon_placed = true;
        inner.hand_off_at = Some(Instant::now());
        self.save(&inner)?;
        drop(inner);
        let mut updates = self.updates();
        (updates.addon_problem, updates.needs_reload, updates.waiting) = (None, if renumbered { updates.needs_reload } else { running }, false);
        Ok(())
    }

    /// The Google client built into the app. A file beside the program replaces
    /// it, for trying another client without a new build.
    pub fn client(&self) -> Option<OauthClient> {
        let beside = self
            .program()
            .or_else(|| std::env::current_exe().ok())
            .and_then(|exe| fs::read_to_string(exe.parent()?.join(CLIENT_FILE)).ok())
            .and_then(|text| OauthClient::from_json(&text).ok());
        beside.or_else(|| OauthClient::from_json(BUILT_IN_CLIENT).ok())
    }

    /// Saves the choices a person made. What the app itself tracks about a
    /// published sheet is kept from the stored copy.
    pub fn save_share(&self, mut share: Share) -> Result<String, String> {
        if share.name.trim().is_empty() {
            return Err("Give the sheet a name.".into());
        }
        let mut inner = self.inner();
        if share.id.is_empty() {
            share.id = format!("{:x}", SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_nanos()));
        }
        let id = share.id.clone();
        match inner.settings.shares.iter_mut().find(|s| s.id == id) {
            Some(stored) => {
                share.sheet_id = stored.sheet_id.take();
                share.gone = stored.gone;
                share.published_at = stored.published_at;
                share.published_sum = None;
                share.title = stored.title.take();
                share.layout = stored.layout;
                share.rest = std::mem::take(&mut stored.rest);
                *stored = share;
            }
            None => {
                share.sheet_id = None;
                share.gone = None;
                share.published_at = None;
                share.published_sum = None;
                share.layout = None;
                share.rest.clear();
                inner.settings.shares.push(share);
            }
        }
        inner.settings.equip();
        inner.hand_off_at = Some(Instant::now());
        self.save(&inner)?;
        Ok(id)
    }

    pub fn remove_share(&self, id: &str) -> Result<(), String> {
        let mut inner = self.inner();
        inner.settings.shares.retain(|s| s.id != id);
        inner.settings.equip();
        inner.hand_off_at = Some(Instant::now());
        inner.share_errors.remove(id);
        self.save(&inner)
    }

    /// Deletes a sheet in Google and here. Returns whether someone may still be able to open it.
    pub fn delete_share(&self, id: &str) -> Result<bool, String> {
        if self.sheet_id(id).is_none() {
            return self.remove_share(id).map(|_| false);
        }
        self.delete_with(&self.client().ok_or(NO_CLIENT)?, id)
    }

    fn delete_with(&self, client: &OauthClient, id: &str) -> Result<bool, String> {
        // Held until it's gone here too, so an update can't come in between.
        let mut google = self.google();
        let sheet = self.sheet_id(id).ok_or("That sheet was removed.")?;
        match google.discard(client, &sheet) {
            Ok(open) => self.remove_share(id).map(|_| open),
            Err(e) => {
                if e == SHEET_GONE {
                    self.mark_gone(id, &sheet, Some(Gone::Missing));
                }
                Err(e)
            }
        }
    }

    /// Makes a new sheet in place of one that was deleted, with the same choices.
    pub fn recreate_share(&self, id: &str) -> Result<(), String> {
        let client = self.client().ok_or(NO_CLIENT)?;
        self.let_go(&client, id)?;
        self.publish(id)
    }

    /// Forgets a deleted sheet, but not one that was put back in the meantime.
    fn let_go(&self, client: &OauthClient, id: &str) -> Result<(), String> {
        let mut google = self.google();
        let Some(sheet) = self.sheet_id(id) else { return Ok(()) };
        // Without an answer there is no telling, and there shouldn't be two.
        if google.gone(client, &sheet)?.is_none() {
            self.mark_gone(id, &sheet, None);
            return Ok(());
        }
        self.update_share(id, |s| {
            s.sheet_id = None;
            s.gone = None;
            s.layout = None;
            s.published_at = None;
            s.published_sum = None;
        });
        Ok(())
    }

    /// Returns whether that is news.
    fn mark_gone(&self, id: &str, sheet: &str, gone: Option<Gone>) -> bool {
        let mut inner = self.inner();
        let Some(share) = inner.settings.shares.iter_mut().find(|s| s.id == id && s.sheet_id.as_deref() == Some(sheet) && s.gone != gone) else { return false };
        share.gone = gone;
        // Back again: it missed what happened since.
        share.stale |= gone.is_none();
        inner.share_errors.remove(id);
        inner.retry_after.remove(id);
        if let Err(e) = self.save(&inner) {
            inner.share_errors.insert(id.to_string(), e);
        }
        true
    }

    /// Looks whether any of the person's own sheets were deleted in Google, or put back.
    /// Returns true when something changed.
    pub fn find_deleted_when_due(&self) -> bool {
        {
            let mut inner = self.inner();
            if inner.deleted_checked.is_some_and(|at| at.elapsed() < CHECK_DELETED) || inner.settings.shares.iter().all(|s| s.sheet_id.is_none()) {
                return false;
            }
            inner.deleted_checked = Some(Instant::now());
        }
        if sheets_core::google::TokenStore::load(&SystemStore).is_none() {
            return false;
        }
        self.client().is_some_and(|client| self.find_deleted(&client))
    }

    fn find_deleted(&self, client: &OauthClient) -> bool {
        let sheets: Vec<(String, String)> = self.inner().settings.shares.iter().filter_map(|s| Some((s.id.clone(), s.sheet_id.clone()?))).collect();
        let mut news = false;
        for (id, sheet) in sheets {
            let found = self.google().gone(client, &sheet);
            // No answer says nothing about the sheet.
            news |= found.is_ok_and(|gone| self.mark_gone(&id, &sheet, gone));
        }
        news
    }

    pub fn sheet_id(&self, id: &str) -> Option<String> {
        self.inner().settings.shares.iter().find(|s| s.id == id)?.sheet_id.clone()
    }

    fn update_share(&self, id: &str, change: impl FnOnce(&mut Share)) {
        let mut inner = self.inner();
        if let Some(share) = inner.settings.shares.iter_mut().find(|s| s.id == id) {
            change(share);
        }
        if let Err(e) = self.save(&inner) {
            inner.share_errors.insert(id.to_string(), e);
        }
    }

    pub fn publish(&self, id: &str) -> Result<(), String> {
        self.publish_if(id, true)
    }

    /// Without `always`, a sheet that already holds the same is left alone.
    fn publish_if(&self, id: &str, always: bool) -> Result<(), String> {
        let result = self.try_publish(id, always);
        let mut inner = self.inner();
        match &result {
            Ok(()) => {
                inner.share_errors.remove(id);
                inner.retry_after.remove(id);
            }
            Err(e) => {
                inner.share_errors.insert(id.to_string(), e.clone());
                inner.retry_after.insert(id.to_string(), Instant::now() + RETRY);
            }
        }
        result
    }

    /// The start of every tab a sheet would have, straight from what gets published.
    pub fn preview(&self, share: &Share) -> Vec<Preview> {
        let inner = self.inner();
        let names = inner.settings.accounts.iter().map(|a| (a.id.clone(), a.name.clone())).collect();
        let data = data_for(&inner.by_account, &inner.data, share);
        let drawn = canvases(&data, share, &names).into_iter().map(|mut c| {
            // Enough to fill the preview, and to scroll a little.
            c.rows.truncate(PREVIEW_ROWS * 4);
            c.spots.retain(|s| s.row + s.rows <= c.rows.len());
            c.graphs.retain(|g| g.row < c.rows.len());
            Preview { title: c.title, header: Vec::new(), rows: Vec::new(), total: 0, canvas: Some(c) }
        });
        drawn
            .chain(tabs(&data, share, &names).into_iter().map(|mut t| {
                let total = t.rows.len();
                t.rows.truncate(PREVIEW_ROWS);
                let seen: Vec<bool> = t.header.iter().map(|h| !FOR_THE_APP.contains(h)).collect();
                for row in &mut t.rows {
                    let mut seen = seen.iter();
                    row.retain(|_| *seen.next().unwrap());
                    for cell in row {
                        match cell {
                            Cell::Day(day) => *cell = Cell::Text(day_text(*day)),
                            Cell::Quest(name, _) => *cell = Cell::Text(std::mem::take(name)),
                            _ => {}
                        }
                    }
                }
                t.header.retain(|h| !FOR_THE_APP.contains(h));
                Preview { title: t.title, header: t.header, rows: t.rows, total, canvas: None }
            }))
            .collect()
    }

    fn try_publish(&self, id: &str, always: bool) -> Result<(), String> {
        let client = self.client().ok_or(NO_CLIENT)?;
        // Taken before reading the share, so two updates can't create two sheets.
        let mut google = self.google();
        let started = now();
        let (share, content) = {
            let inner = self.inner();
            let share = inner.settings.shares.iter().find(|s| s.id == id).ok_or("That sheet was removed.")?.clone();
            if share.layout.is_some_and(|l| l > LAYOUT) {
                return Err("A newer version of the app made this sheet. Use that version to update it.".into());
            }
            if inner.data.characters.is_empty() {
                return Err("There is no character data to publish yet.".into());
            }
            let content = contents(&inner, &share);
            (share, content)
        };
        let sum = checksum(&content.0, &content.1);
        if !always && share.published_sum.as_ref() == Some(&sum) {
            self.update_share(id, |s| {
                s.published_at = Some(started);
                s.stale = false;
            });
            return Ok(());
        }
        if let Some(sheet) = &share.sheet_id {
            // Without an answer, writing to it tells enough.
            if let Ok(gone) = google.gone(&client, sheet) {
                self.mark_gone(id, sheet, gone);
                match gone {
                    Some(Gone::Trashed) => return Err(SHEET_TRASHED.into()),
                    Some(Gone::Missing) => return Err(SHEET_GONE.into()),
                    None => {}
                }
            }
        }
        // Cleared first, so a change made during the update marks it again.
        self.update_share(id, |s| s.stale = false);
        let mut created = |sheet: &str| self.update_share(id, |s| s.sheet_id = Some(sheet.to_string()));
        let result = google.publish(&client, share.sheet_id.as_deref(), share.title.as_deref().unwrap_or(&share.name).trim(), &content.0, &content.1, &mut created);
        match result {
            Ok(_) => {
                self.update_share(id, |s| {
                    s.published_at = Some(started);
                    s.published_sum = Some(sum);
                    s.layout = Some(LAYOUT);
                });
                Ok(())
            }
            Err(e) => {
                self.update_share(id, |s| s.stale = true);
                if let (true, Some(sheet)) = (e == SHEET_GONE, &share.sheet_id) {
                    // Updates stop until the person chooses: a new sheet has a new link.
                    self.mark_gone(id, sheet, Some(Gone::Missing));
                }
                Err(e)
            }
        }
    }

    /// Adds the sheets a person chose in Google's file window.
    /// `name` is what the person calls this friend. When empty, the sheet's name is used.
    /// `in_game` is whom in the game it is for, by the name they were added with there.
    /// Returns what to look at when a sheet may be from someone else.
    pub fn add_friends(&self, client: &OauthClient, grant: &Grant, name: &str, in_game: Option<&str>) -> Result<Option<String>, String> {
        let own: Vec<String> = self.inner().settings.shares.iter().filter_map(|s| s.sheet_id.clone()).collect();
        self.google().complete_pick(client, grant, &own)?;
        if grant.picked.is_empty() {
            return Err(NOTHING_CHOSEN.into());
        }
        let mut problems = Vec::new();
        let mut doubts = None;
        for id in &grant.picked {
            // It would silently leave the card it's on.
            let there = self.inner().settings.friends.iter().find(|f| f.id == *id).map(|f| f.name.clone()).filter(|there| !name.is_empty() && there != name);
            if own.contains(id) {
                problems.push("That's one of your own sheets. Its characters are already here.".to_string());
            } else if let Some(there) = there {
                problems.push(format!("You already have that sheet, from {there}, so nothing changed. If it's really from {name}, remove it there first."));
            } else if let Err(e) = self.refresh_friend(client, id, true) {
                problems.push(e);
            } else {
                doubts = self.place(id, name, in_game)?.or(doubts);
            }
        }
        if problems.is_empty() { Ok(doubts) } else { Err(problems.join(" ")) }
    }

    /// Puts a sheet that was just read on a friend's card, and looks whether it's theirs.
    fn place(&self, id: &str, name: &str, in_game: Option<&str>) -> Result<Option<String>, String> {
        let mut inner = self.inner();
        for f in inner.settings.friends.iter_mut().filter(|f| f.id == id) {
            if let Some(added) = in_game {
                f.in_game = Some(added.to_string());
            }
            if !name.is_empty() {
                f.name = name.to_string();
            }
            f.ask = true;
        }
        inner.hand_off_at = Some(Instant::now());
        self.save(&inner)?;
        let Some(friend) = inner.settings.friends.iter().find(|f| f.id == id).cloned() else { return Ok(None) };
        let doubt = inner.doubt(&friend);
        if doubt.is_none() {
            inner.own_up(id);
            self.save(&inner)?;
        }
        Ok(doubt.map(|d| match d.other {
            Some(other) => format!("That looks like {other}'s sheet, not {}'s. Choose what to do with it on their card.", friend.name),
            None => format!("Is that really {}'s sheet? Have a look at their card.", friend.name),
        }))
    }

    /// The person looked, and it is from this friend.
    pub fn keep_sheet(&self, id: &str) -> Result<(), String> {
        let mut inner = self.inner();
        inner.settings.friends.iter_mut().filter(|f| f.id == id).for_each(|f| f.sure = true);
        inner.own_up(id);
        inner.hand_off_at = Some(Instant::now());
        self.save(&inner)
    }

    /// Puts a sheet on the card of whoever it is from.
    pub fn move_sheet(&self, id: &str) -> Result<(), String> {
        let mut inner = self.inner();
        let Some(Whose::Other { name, in_game }) = inner.whose(id) else { return Err("It can't be told any more whose sheet that is.".into()) };
        inner.disown(id);
        for f in inner.settings.friends.iter_mut().filter(|f| f.id == id) {
            (f.name, f.in_game) = (name.clone(), in_game.clone());
        }
        inner.own_up(id);
        inner.hand_off_at = Some(Instant::now());
        self.save(&inner)
    }

    fn refresh_friend(&self, client: &OauthClient, id: &str, add: bool) -> Result<(), String> {
        let result = {
            let mut google = self.google();
            // In the trash it can still be read, but it was taken back all the same.
            google.read(client, id).and_then(|sheet| match google.gone(client, id) {
                Ok(Some(Gone::Trashed)) => Err(FRIEND_DELETED.to_string()),
                _ => Ok((friends::read(id, &sheet), sheet)),
            })
        };
        let mut inner = self.inner();
        let known = inner.settings.friends.iter().position(|f| f.id == id);
        // What was read before their sheet was changed by hand is worth more than what's
        // there now. Their app puts it right with its next update.
        let result = result.and_then(|(read, sheet)| Ok((friends::worth_keeping(inner.shared.get(id), read)?, sheet)));
        let (shared, sheet) = match result {
            Ok(read) => read,
            Err(e) => {
                // Keeps showing what was read before, unless they took it back.
                if known.is_some() {
                    if e == TAKEN_BACK || e == FRIEND_DELETED {
                        inner.forget_sheet(&self.folder, id);
                    }
                    inner.friend_errors.insert(id.to_string(), e.clone());
                }
                return Err(e);
            }
        };
        let at = match known {
            Some(at) => at,
            None if add => {
                inner.settings.friends.push(Friend { id: id.to_string(), name: sheet.title.clone(), refreshed_at: None, in_game: None, sure: false, ask: true });
                inner.settings.friends.len() - 1
            }
            // Removed while it was being read.
            None => return Ok(()),
        };
        inner.settings.friends[at].refreshed_at = Some(now());
        inner.friend_errors.remove(id);
        inner.shared.insert(id.to_string(), shared);
        inner.hand_off_at = Some(Instant::now());
        write_safely(&friend_file(&self.folder, id), &serde_json::to_string(&sheet).map_err(|e| e.to_string())?)?;
        self.save(&inner)
    }

    pub fn refresh_friends(&self) -> Result<(), String> {
        let ids: Vec<String> = {
            let mut inner = self.inner();
            inner.friends_checked = Some(Instant::now());
            inner.settings.friends.iter().map(|f| f.id.clone()).collect()
        };
        let client = self.client().ok_or(NO_CLIENT)?;
        let failed = ids.iter().filter(|id| self.refresh_friend(&client, id, false).is_err()).count();
        match failed {
            0 => Ok(()),
            1 => Err("Couldn't refresh one sheet. The reason is next to it.".into()),
            n => Err(format!("Couldn't refresh {n} sheets. The reasons are next to them.")),
        }
    }

    /// Looks whether someone changed one of the person's own sheets by hand, and writes it
    /// again if so. Goes by the clock alone: a repair right after playing would tell
    /// friends that someone played, maybe on an account that isn't in the sheet.
    /// Returns true when it did something.
    pub fn repair_sheets_when_due(&self) -> bool {
        let shares: Vec<Share> = {
            let mut inner = self.inner();
            if inner.sheets_checked.is_some_and(|at| at.elapsed() < CHECK_SHEETS) {
                return false;
            }
            inner.sheets_checked = Some(Instant::now());
            // The others wait for the person anyway, or are about to be written.
            inner.settings.shares.iter().filter(|s| s.auto && s.gone.is_none() && !s.stale && s.layout == Some(LAYOUT)).cloned().collect()
        };
        if shares.is_empty() || sheets_core::google::TokenStore::load(&SystemStore).is_none() {
            return false;
        }
        let Some(client) = self.client() else { return false };
        let mut repaired = false;
        for share in shares {
            let Some(sheet) = &share.sheet_id else { continue };
            let (tabs, canvases) = contents(&self.inner(), &share);
            // Only what was written last can be compared. Something newer gets written anyway.
            if share.published_sum.as_ref() != Some(&checksum(&tabs, &canvases)) {
                continue;
            }
            let Ok(Some(found)) = self.google().changed(&client, sheet, &tabs, &canvases) else { continue };
            // Still the same after a repair: then it isn't from someone's hand, and writing
            // it over and over helps nobody.
            if self.inner().repaired.insert(share.id.clone(), found.clone()) == Some(found) {
                continue;
            }
            repaired |= self.publish_if(&share.id, true).is_ok();
        }
        repaired
    }

    /// Returns true when friends' sheets were read again because it was time.
    pub fn refresh_friends_when_due(&self) -> bool {
        {
            let inner = self.inner();
            let every = Duration::from_secs(60 * inner.settings.friend_minutes.unwrap_or(FRIEND_MINUTES));
            let waiting = inner.friends_checked.is_some_and(|at| at.elapsed() < every);
            if inner.settings.friends.is_empty() || every.is_zero() || waiting {
                return false;
            }
        }
        if sheets_core::google::TokenStore::load(&SystemStore).is_none() {
            return false;
        }
        let _ = self.refresh_friends();
        true
    }

    pub fn rename_friend(&self, id: &str, name: &str) -> Result<(), String> {
        let name = name.trim();
        if name.is_empty() {
            return Err("Give your friend a name.".into());
        }
        let mut inner = self.inner();
        inner.settings.friends.iter_mut().filter(|f| f.id == id).for_each(|f| f.name = name.to_string());
        inner.hand_off_at = Some(Instant::now());
        self.save(&inner)
    }

    pub fn remove_friend(&self, id: &str) -> Result<(), String> {
        let mut inner = self.inner();
        if inner.settings.friends.iter().any(|f| f.id == id && inner.doubt(f).is_some()) {
            inner.disown(id);
        }
        inner.forget_sheet(&self.folder, id);
        inner.settings.friends.retain(|f| f.id != id);
        inner.friend_errors.remove(id);
        self.save(&inner)
    }

    pub fn set_friend_minutes(&self, minutes: u64) -> Result<(), String> {
        let mut inner = self.inner();
        inner.settings.friend_minutes = Some(minutes.min(24 * 60));
        self.save(&inner)
    }

    fn figure_file(&self, name: &str) -> PathBuf {
        self.folder.join("figures").join(format!("{name}.png"))
    }

    /// The figure from the app's folder, or from the armory when it isn't there
    /// yet or `fresh` is set.
    fn load_figure(&self, picture: &str, fresh: bool) -> Option<Vec<u8>> {
        const TALLEST: usize = 1000;
        let name = figure::file_name(picture)?;
        let file = self.figure_file(&name);
        let kept = fs::read(&file).ok();
        if kept.is_some() && !fresh {
            return kept;
        }
        if self.inner().no_figure.get(&name).is_some_and(|at| at.elapsed() < NO_FIGURE) {
            return kept;
        }
        let cut = |bytes: Vec<u8>| -> Option<Vec<u8>> {
            let whole = Figure::from_png(&bytes).ok()?.cropped()?;
            let small = if whole.height > TALLEST { whole.scaled((whole.width * TALLEST / whole.height).max(1), TALLEST) } else { whole };
            small.png().ok()
        };
        match figure::download(picture).ok().flatten().and_then(cut) {
            Some(png) => {
                let _ = fs::create_dir_all(self.folder.join("figures"));
                let _ = fs::write(&file, &png);
                Some(png)
            }
            None => {
                self.inner().no_figure.insert(name, Instant::now());
                kept
            }
        }
    }

    /// For the window, as an address an image can show.
    pub fn figure(&self, picture: &str) -> Option<String> {
        Some(format!("data:image/png;base64,{}", STANDARD.encode(self.load_figure(picture, false)?)))
    }

    /// Keeps the figures up to date and gives the game its copies. Returns true
    /// when the window has something new to show.
    pub fn refresh_figures(&self) -> bool {
        let (pictures, game, hidden) = {
            let inner = self.inner();
            (inner.pictures(), inner.settings.game.clone(), inner.settings.hide_in_game)
        };
        let in_game = game.as_deref().map(locate::figures).unwrap_or_default();
        let (mut wanted, mut news, mut moved) = (BTreeSet::new(), false, false);
        for picture in pictures {
            let Some(name) = figure::file_name(&picture) else { continue };
            let age = |file: &Path| fs::metadata(file).and_then(|m| m.modified()).ok().and_then(|at| at.elapsed().ok());
            let before = fs::read(self.figure_file(&name)).ok();
            let old = age(&self.figure_file(&name)).is_none_or(|age| age > FIGURE_AGE);
            let Some(png) = self.load_figure(&picture, old) else { continue };
            let changed = before.as_ref() != Some(&png);
            news |= changed;
            let Some(game) = game.as_deref().filter(|_| !hidden) else { continue };
            if changed || !in_game.contains(&name) {
                if let Ok(figure) = Figure::from_png(&png) {
                    // Skin.lua shows the middle 412 of the 512 columns.
                    moved |= locate::write_figure(game, &name, &figure.standing_in(512, 512, 412).tga()).is_ok();
                }
            }
            wanted.insert(name);
        }
        if let Some(game) = &game {
            for name in in_game.difference(&wanted) {
                moved |= locate::remove_figure(game, name).is_ok();
            }
        }
        if moved {
            self.inner().hand_off_at = Some(Instant::now());
        }
        news
    }

    /// Runs every second. Returns true when the window should redraw.
    pub fn tick(&self) -> bool {
        let mut changed = false;
        let files = self.game().map(|g| locate::saved_files(&g)).unwrap_or_default();
        let ready = {
            let mut inner = self.inner();
            let steady = inner.loaded.is_none() || inner.seen == files;
            inner.seen = files.clone();
            steady && inner.loaded.as_ref() != Some(&files)
        };
        if ready {
            let results: Vec<_> = files.iter().map(|f| (f.account.clone(), locate::load(f))).collect();
            let mut inner = self.inner();
            inner.by_account.retain(|id, _| files.iter().any(|f| f.account == *id));
            inner.data_error = None;
            let mut discovered = false;
            for (id, result) in results {
                if !inner.settings.accounts.iter().any(|a| a.id == id) {
                    let name = format!("Account {}", inner.settings.accounts.len() + 1);
                    inner.settings.accounts.push(Account { id: id.clone(), name, used: true });
                    discovered = true;
                }
                match result {
                    Ok(data) => drop(inner.by_account.insert(id, data)),
                    // Keep what was read before, and the other accounts.
                    Err(e) => inner.data_error = Some(e),
                }
            }
            // Characters that were put in a sheet, or left out, in the game.
            let adds: Vec<_> = inner.by_account.values_mut().flat_map(|d| std::mem::take(&mut d.sheet_adds)).collect();
            for (id, guid, wanted) in adds {
                if let Some(share) = inner.settings.shares.iter_mut().find(|s| s.id == id) {
                    discovered |= share.decide(&guid, wanted);
                }
            }
            discovered |= inner.remember();
            inner.combine();
            inner.loaded = Some(files.clone());
            if discovered {
                if let Err(e) = self.save(&inner) {
                    inner.data_error = Some(e);
                }
            }
            let heard = inner.by_account.values().filter_map(|d| d.heard_of.clone()).max_by_key(|v| version_number(v));
            let newer = heard.filter(|v| is_newer(v, &inner.newest_addon));
            drop(inner);
            let mut state = self.updates();
            if newer.is_some() && state.heard_of != newer {
                (state.heard_of, state.next) = (newer, None);
            }
            changed = true;
        }

        let due: Vec<String> = {
            let mut inner = self.inner();
            inner.hand_off();
            if inner.loaded.as_ref() != Some(&files) || inner.data_error.is_some() {
                return changed;
            }
            inner.due()
        };
        for id in due {
            let _ = self.publish_if(&id, false);
            changed = true;
        }
        changed
    }
}

#[cfg(all(test, unix))]
mod tests {
    use super::*;
    use std::io::{Read, Write};
    use std::net::TcpListener;

    /// Stands in for GitHub, with these releases: the tag, the file's name and what is in it.
    fn github(releases: Vec<(String, &'static str, Vec<u8>)>) -> String {
        let list: Vec<_> = releases
            .iter()
            .map(|(tag, name, content)| serde_json::json!({"tag_name": tag, "assets": [{"name": name, "size": content.len(), "digest": format!("sha256:{}", updates::sha256(content))}]}))
            .collect();
        let list = serde_json::to_vec(&list).unwrap();
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let address = format!("http://{}", listener.local_addr().unwrap());
        std::thread::spawn(move || {
            for mut stream in listener.incoming().flatten() {
                let mut asked = [0; 4096];
                let size = stream.read(&mut asked).unwrap_or(0);
                let asked = String::from_utf8_lossy(&asked[..size]).into_owned();
                let body = if asked.contains("/releases?") {
                    &list
                } else {
                    releases.iter().find(|(tag, name, _)| asked.contains(&format!("/{tag}/{name} "))).map_or(&list, |(_, _, content)| content)
                };
                let _ = write!(stream, "HTTP/1.1 200 OK\r\nContent-Length: {}\r\nConnection: close\r\n\r\n", body.len());
                let _ = stream.write_all(body);
            }
        });
        address
    }

    /// The addon that comes with the app, as another version.
    fn addon(version: &str) -> Addon {
        let mut files = Addon::built_in().files;
        let old = Addon::built_in().version;
        for content in files.values_mut() {
            if let Ok(text) = std::str::from_utf8(content) {
                *content = text.replace(&old, version).into_bytes();
            }
        }
        Addon::from_package(&Addon { files, ..Addon::built_in() }.package()).unwrap()
    }

    #[test]
    fn a_check_updates_the_addon_on_its_own() {
        let folder = std::env::temp_dir().join(format!("check-now-{}", std::process::id()));
        let game = folder.join("_forever_");
        fs::create_dir_all(&game).unwrap();
        let known = |app: &App| app.updates().clone();
        let installed = || locate::addon_version(&game).unwrap();
        let start = |manual: bool| {
            let app = App::load(folder.clone(), "1.0.0".into());
            let mut inner = app.inner();
            (inner.settings.game, inner.settings.manual_updates) = (Some(game.clone()), manual);
            drop(inner);
            app
        };
        let package = |version: &str| (format!("addon-v{version}"), "addon.json", addon(version).package().into_bytes());
        for manual in [false, true] {
            let _ = fs::remove_file(folder.join(ADDON_FILE));
            let _ = fs::remove_dir_all(game.join("Interface"));
            let app = start(manual);
            locate::install_addon(&game, &addon("90.0.0")).unwrap();

            // The app is the newest already, and only the addon is behind.
            std::env::set_var("CHARACTER_SHEETS_UPDATES", github(vec![package("91.0.0")]));
            app.check_now().unwrap();
            assert_eq!((installed().as_str(), known(&app).waiting, known(&app).app), ("91.0.0", false, None));

            // A broken app in the list doesn't keep a good addon away.
            std::env::set_var("CHARACTER_SHEETS_UPDATES", github(vec![("app-v2.0.0".into(), updates::APP_FILE, b"broken".to_vec()), package("92.0.0")]));
            let mut app = start(manual);
            let program = folder.join(updates::APP_FILE);
            fs::write(&program, "the old one").unwrap();
            app.program = Some(program.clone());
            assert!(app.check_now().is_err() && fs::read_to_string(&program).unwrap() == "the old one");
            assert_eq!(installed(), "92.0.0");

            // The game is open and has to be closed: it goes in by itself after that,
            // also for those who only update when they ask.
            fs::write(game.join("running"), "").unwrap();
            fs::remove_file(game.join("Interface/AddOns/CharacterSheets/Gold.lua")).unwrap();
            std::env::set_var("CHARACTER_SHEETS_UPDATES", github(vec![package("93.0.0")]));
            app.check_now().unwrap();
            app.update();
            assert_eq!((installed().as_str(), known(&app).waiting), ("92.0.0", true));
            fs::remove_file(game.join("running")).unwrap();
            assert!(app.update());
            assert_eq!((installed().as_str(), known(&app).waiting, known(&app).asked), ("93.0.0", false, false));

            // Someone who only updates when they ask gets nothing without asking.
            std::env::set_var("CHARACTER_SHEETS_UPDATES", github(vec![package("94.0.0")]));
            app.updates().next = None;
            app.update();
            assert_eq!(installed(), if manual { "93.0.0" } else { "94.0.0" });
        }
        fs::remove_dir_all(folder).unwrap();
    }

    #[test]
    fn sheets_keep_their_keys_and_a_friend_gets_the_same_secret() {
        let folder = std::env::temp_dir().join(format!("sheet-keys-{}", std::process::id()));
        fs::create_dir_all(&folder).unwrap();
        let share = |id: &str| Share { id: id.into(), name: id.into(), sheet_id: Some(id.into()), ..Default::default() };
        let before = Settings { shares: vec![share("one"), share("two")], ..Default::default() };
        fs::write(folder.join("settings.json"), serde_json::to_string(&before).unwrap()).unwrap();
        let keys = || {
            let app = App::load(folder.clone(), "1.0.0".into());
            let inner = app.inner();
            (inner.settings.shares.iter().map(|s| s.public_key.clone().unwrap()).collect::<Vec<_>>(), inner.settings.own_key.clone().unwrap())
        };
        let first = keys();
        assert!(first == keys() && first.0[0] != first.0[1]);

        let (mut friends, mut secrets) = (vec![share("theirs")], BTreeMap::new());
        connect::equip(&mut friends, &mut secrets);
        let app = App::load(folder.clone(), "1.0.0".into());
        let mut inner = app.inner();
        inner.settings.friends = vec![serde_json::from_value(serde_json::json!({ "id": "theirs", "name": "Pip" })).unwrap()];
        inner.shared.insert("theirs".into(), Shared { key: friends[0].public_key.clone(), ..Default::default() });
        let links = inner.links();
        let expected: Vec<_> = first.0.iter().map(|mine| connect::secret(&secrets["theirs"], mine).unwrap()).collect();
        assert_eq!(links.iter().map(|l| l.secret.clone()).collect::<Vec<_>>(), expected);
        drop(links);

        // The friend takes the sheet back: what was read from it goes, here and in the game.
        let kept = friend_file(&folder, "theirs");
        fs::create_dir_all(kept.parent().unwrap()).unwrap();
        fs::write(&kept, "{}").unwrap();
        let before = inner.shared["theirs"].clone();
        inner.hand_off_at = None;
        inner.forget_sheet(&folder, "theirs");
        assert!(!kept.exists() && inner.links().is_empty() && inner.hand_off_at.is_some() && inner.settings.friends.len() == 1);
        inner.shared.insert("theirs".into(), before);

        // A sheet that someone changed by hand vouches for nobody.
        inner.shared.get_mut("theirs").unwrap().edited = true;
        assert!(inner.links().is_empty());
        drop(inner);
        fs::remove_dir_all(folder).unwrap();
    }

    #[test]
    fn a_sheet_on_the_wrong_card_is_held_back_until_someone_chooses() {
        let folder = std::env::temp_dir().join(format!("whose-{}", std::process::id()));
        fs::create_dir_all(&folder).unwrap();
        let app = App::load(folder.clone(), "1.0.0".into());
        let character = |name: &str, account: &str| Character { guid: format!("P-{name}"), name: name.into(), account: account.into(), picture: Some(format!("eu/{name}")), ..Default::default() };
        let data = |names: &[&str]| Data { characters: names.iter().map(|n| character(n, "")).collect(), ..Default::default() };
        let live = |added: &str, number: &str, told: &str| LiveFriend { added: added.into(), theirs: Some(number.into()), numbers: vec![format!("{number}0")], told: vec![told.into()], data: data(&[added]), ..Default::default() };
        // Each sheet has its owner's mark, and characters that aren't shared in the game.
        let sheet = |number: &str, names: &[&str]| {
            let (mut shares, mut secrets) = (vec![Share { id: "s".into(), ..Default::default() }], BTreeMap::new());
            connect::equip(&mut shares, &mut secrets);
            let marks = connect::marks([number].into_iter(), &secrets["s"]).unwrap();
            Shared { key: shares[0].public_key.clone(), marks: marks.split(' ').map(str::to_string).collect(), sections: vec!["gear"], title: names[0].into(), data: data(names), ..Default::default() }
        };
        {
            let mut inner = app.inner();
            inner.settings.shares = vec![Share { id: "mine".into(), name: "Mine".into(), sheet_id: Some("mine".into()), scope: Scope::Accounts, accounts: vec!["ONE".into()], ..Default::default() }];
            inner.settings.equip();
            inner.settings.accounts = ["ONE", "TWO"].map(|id| Account { id: id.into(), name: id.into(), used: true }).into();
            inner.by_account.insert("ONE".into(), Data { characters: vec![character("Main", "ONE")], friends: vec![live("Mira", "aaaaaaaa", "P-Main"), live("Pip", "bbbbbbbb", "P-Main")], ..Default::default() });
            // Someone who only knows the other account, and the same friend from there.
            inner.by_account.insert("TWO".into(), Data { characters: vec![character("Alt", "TWO")], friends: vec![live("Wren", "cccccccc", "P-Alt")], ..Default::default() });
            inner.combine();
            let share = inner.settings.shares[0].clone();
            assert_eq!(inner.numbers(&share).into_iter().collect::<Vec<_>>(), ["aaaaaaaa0", "bbbbbbbb0"], "nothing about the other account's friends");
            let of = |id: &str| serde_json::from_value::<Friend>(serde_json::json!({ "id": id, "name": "Mira" })).unwrap();
            inner.settings.friends = vec![of("good"), of("bad")];
            inner.shared.insert("good".into(), sheet("aaaaaaaa", &["Hers"]));
            inner.shared.insert("bad".into(), sheet("bbbbbbbb", &["His", "Pip"]));
        }
        assert_eq!(app.place("good", "Mira", Some("Mira")).unwrap(), None);
        assert!(app.place("bad", "Mira", Some("Mira")).unwrap().unwrap().contains("Pip's sheet, not Mira's"));
        let seen = || {
            let view = serde_json::to_value(app.view()).unwrap();
            let friends: Vec<_> = view["friends"].as_array().unwrap().iter().map(|f| (f["name"].as_str().unwrap().to_string(), f["data"]["characters"].as_array().unwrap().len(), f["doubt"]["other"].as_str().map(str::to_string))).collect();
            let live: Vec<_> = view["liveFriends"].as_array().unwrap().iter().map(|f| f["name"].as_str().unwrap().to_string()).collect();
            (friends, live)
        };
        let live_names = ["Mira", "Pip", "Wren"].map(String::from).to_vec();
        assert_eq!(seen(), (vec![("Mira".into(), 1, None), ("Mira".into(), 0, Some("Pip".into()))], live_names.clone()));
        {
            let inner = app.inner();
            assert!(!inner.pictures().contains("eu/His") && inner.pictures().contains("eu/Hers"));
            assert_eq!(inner.links().iter().map(|l| (l.in_game, l.data.characters[0].name.as_str())).collect::<Vec<_>>(), [(Some("Mira"), "Hers")]);
        }

        // To the right card: it confirms him from now on, and never her.
        app.move_sheet("bad").unwrap();
        assert_eq!(seen(), (vec![("Mira".into(), 1, None), ("Pip".into(), 2, None)], live_names.clone()));
        {
            let inner = app.inner();
            let links = inner.links();
            assert_eq!(links.iter().map(|l| l.in_game).collect::<Vec<_>>(), [Some("Mira"), Some("Pip")]);
            assert_eq!(inner.wrong_links(), [("Mira", links[1].secret.clone())]);
        }
        assert!(app.move_sheet("bad").is_err());

        // Or they insist. That takes back the other, and is kept.
        app.place("bad", "Mira", Some("Mira")).unwrap();
        app.keep_sheet("bad").unwrap();
        assert_eq!(seen().0[1], ("Mira".into(), 2, None));
        assert!(app.inner().wrong_links().is_empty() && app.inner().links().len() == 2);
        assert!(fs::read_to_string(folder.join("settings.json")).unwrap().contains(r#""sure": true"#));

        // Removed while in doubt: what it may have confirmed doesn't count.
        app.inner().settings.friends[1].sure = false;
        app.remove_friend("bad").unwrap();
        assert_eq!(app.inner().wrong_links().len(), 1);
        fs::remove_dir_all(folder).unwrap();
    }

    struct SignedIn;
    impl sheets_core::google::TokenStore for SignedIn {
        fn load(&self) -> Option<String> { Some("R".into()) }
        fn save(&self, _: &str) -> Result<(), String> { Ok(()) }
        fn clear(&self) {}
    }

    /// Stands in for Google Drive: what it says about each file, and what was asked of it.
    type Drive = Arc<Mutex<(HashMap<String, &'static str>, Vec<String>)>>;
    fn drive() -> (Google, Drive) {
        let drive = Drive::default();
        let listener = TcpListener::bind("127.0.0.1:0").unwrap();
        let base = format!("http://{}", listener.local_addr().unwrap());
        let files = drive.clone();
        std::thread::spawn(move || {
            for mut stream in listener.incoming().flatten() {
                let mut asked = [0; 4096];
                let size = stream.read(&mut asked).unwrap_or(0);
                let asked = String::from_utf8_lossy(&asked[..size]).into_owned();
                let line = asked.lines().next().unwrap_or("").to_string();
                let mut files = files.lock().unwrap();
                let (status, body) = if line.contains("/token") {
                    (200, r#"{"access_token":"A","expires_in":3600}"#)
                } else if line.contains("/permissions") {
                    (200, r#"{"permissions":[{"id":"me","role":"owner"},{"id":"pip","role":"reader"}]}"#)
                } else {
                    let id = line.split(['/', '?', ' ']).nth(3).unwrap_or("").to_string();
                    match files.0.get(&id) {
                        Some(&"offline") => (500, "{}"),
                        Some(about) => (200, *about),
                        None => (404, "{}"),
                    }
                };
                files.1.push(line);
                let _ = write!(stream, "HTTP/1.1 {status} X\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{body}", body.len());
            }
        });
        let at = |path: &str| format!("{base}/{path}");
        let endpoints = sheets_core::google::Endpoints { auth: at("auth"), token: at("token"), revoke: at("revoke"), sheets: at("sheets"), drive: at("files") };
        (Google::new(endpoints, Box::new(SignedIn)), drive)
    }

    #[test]
    fn a_deleted_sheet_is_noticed_and_waits_for_a_choice() {
        let folder = std::env::temp_dir().join(format!("deleted-{}", std::process::id()));
        fs::create_dir_all(&folder).unwrap();
        let (google, drive) = drive();
        let app = App::load(folder.clone(), "1.0.0".into());
        *app.google() = google;
        let client = OauthClient { client_id: "me".into(), client_secret: None };
        let share = |id: &str| Share { id: id.into(), name: id.into(), sheet_id: Some(format!("file-{id}")), auto: true, layout: Some(LAYOUT), ..Default::default() };
        {
            let mut inner = app.inner();
            inner.settings.shares = vec![share("one"), share("two")];
            inner.loaded = Some(Vec::new());
        }
        let say = |id: &str, what: &'static str| drop(drive.lock().unwrap().0.insert(id.into(), what));
        let gone = || app.inner().settings.shares.iter().map(|s| s.gone).collect::<Vec<_>>();
        let (here, trashed) = (r#"{"trashed":false}"#, r#"{"trashed":true}"#);
        say("file-one", here);
        say("file-two", here);
        assert!(!app.find_deleted(&client) && app.inner().due() == ["one", "two"]);

        say("file-one", trashed);
        assert!(app.find_deleted(&client) && !app.find_deleted(&client));
        assert!(gone() == [Some(Gone::Trashed), None] && app.inner().due() == ["two"]);
        // No answer changes nothing. Put back, it goes on with what it missed.
        say("file-one", "offline");
        assert!(!app.find_deleted(&client) && gone()[0] == Some(Gone::Trashed));
        assert!(app.let_go(&client, "one").is_err() && app.sheet_id("one").is_some());
        say("file-one", here);
        assert!(app.find_deleted(&client) && gone()[0].is_none() && app.inner().settings.shares[0].stale);

        // Deleted for good. The choice is kept over a change to the sheet, and a restart.
        drive.lock().unwrap().0.remove("file-one");
        assert!(app.find_deleted(&client) && gone()[0] == Some(Gone::Missing));
        let changed = Share { id: "one".into(), name: "New name".into(), ..Default::default() };
        app.save_share(changed).unwrap();
        assert_eq!(App::load(folder.clone(), "1.0.0".into()).inner().settings.shares[0].gone, Some(Gone::Missing));

        // A new one may take its place, but not if it was put back just before.
        say("file-one", here);
        app.let_go(&client, "one").unwrap();
        assert!(app.sheet_id("one").is_some() && gone()[0].is_none());
        drive.lock().unwrap().0.remove("file-one");
        app.let_go(&client, "one").unwrap();
        assert!(app.sheet_id("one").is_none() && gone()[0].is_none());

        // Deleting: nothing is forgotten here unless Google did it.
        say("file-two", "offline");
        assert!(app.delete_with(&client, "two").is_err() && app.sheet_id("two").is_some());
        say("file-two", here);
        drive.lock().unwrap().1.clear();
        assert_eq!(app.delete_with(&client, "two"), Ok(false));
        assert!(app.inner().settings.shares.iter().all(|s| s.id != "two"));
        let asked: Vec<String> = drive.lock().unwrap().1.iter().map(|l| l.split(['?', ' ']).take(2).collect::<Vec<_>>().join(" ")).collect();
        assert_eq!(asked, ["GET /files/file-two/permissions", "DELETE /files/file-two/permissions/pip", "PATCH /files/file-two"]);

        // One Google can't find stays, so the person can choose.
        app.inner().settings.shares.push(share("three"));
        assert_eq!(app.delete_with(&client, "three"), Err(SHEET_GONE.into()));
        assert_eq!(app.inner().settings.shares.last().unwrap().gone, Some(Gone::Missing));
        fs::remove_dir_all(folder).unwrap();
    }

    #[test]
    fn a_reinstalled_game_gets_the_addon_back_and_empties_no_sheet() {
        let folder = std::env::temp_dir().join(format!("reinstalled-{}", std::process::id()));
        let game = folder.join("_forever_");
        let account = game.join("WTF/Account/SOMEONE");
        let saved = account.join("SavedVariables/CharacterSheets.lua");
        let save = |text: &str| {
            fs::create_dir_all(saved.parent().unwrap()).unwrap();
            fs::write(&saved, text).unwrap();
        };
        let everything = include_str!("../../core/tests/data/CharacterSheets.lua");
        let little = r#"CharacterSheetsDB = { ["characters"] = { ["Player-1-0001"] = { ["name"] = "Bram", ["surname"] = "Oakhollow", ["level"] = 60, ["scanned"] = { ["character"] = 1 } } } }"#;
        save(everything);
        let app = App::load(folder.clone(), "1.0.0".into());
        {
            let mut inner = app.inner();
            inner.settings.game = Some(game.clone());
            inner.settings.shares = vec![Share { id: "one".into(), name: "One".into(), sheet_id: Some("sheet".into()), ..Default::default() }];
        }
        // Never automatic while the app runs its checks, so this test can't reach Google.
        let due = || {
            (0..3).for_each(|_| {
                app.tick();
            });
            let mut inner = app.inner();
            inner.settings.shares[0].auto = true;
            let due = !inner.due().is_empty();
            inner.settings.shares[0].auto = false;
            due
        };
        assert!(due() && app.inner().lost().is_empty() && app.keep_addon());

        // Someone takes the addon out, with its data: it stays out.
        let installed = || locate::addon_version(&game).is_some();
        fs::remove_dir_all(game.join("Interface")).unwrap();
        assert!(!app.keep_addon() && !installed());

        // The whole game is gone, and comes back empty.
        fs::remove_dir_all(&game).unwrap();
        assert!(!app.keep_addon() && !due());
        fs::create_dir_all(&game).unwrap();
        assert!(app.keep_addon() && installed());
        let all = app.inner().lost();
        assert!(all.len() > 1 && !due());

        // One character is back, with little. Then all of it.
        save(little);
        assert!(!due() && app.inner().lost() == all && app.inner().data.characters.len() == 1);
        save(everything);
        assert!(due() && app.inner().lost().is_empty());

        // Or they go on with what there is.
        save(little);
        assert!(!due());
        app.accept_lost().unwrap();
        assert!(due());
        fs::remove_dir_all(folder).unwrap();
    }
}
