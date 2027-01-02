use sheets_core::google::{requests, Endpoints, Google, OauthClient, SignIn, TokenStore, NO_DRIVE, SHEET_GONE, SIGNED_OUT};
use sheets_core::luadata::{parse, Value};
use sheets_core::model::{sort_professions, Data, PARTS, Profession, Line, Stack};
use sheets_core::addon::{is_newer, Addon};
use sheets_core::figure::{self, Figure};
use sheets_core::share::{Gone, Cell, Scope, Share, Tab, LAYOUT, TAB_IDS};
use sheets_core::updates::{self, Updates, REPO};
use sheets_core::visual::{canvases, Canvas, Content};
use sheets_core::{friends, google, handoff, locate, model::Character, share};
use std::collections::{BTreeMap, BTreeSet};
use std::io::{Read, Write};
use std::net::{TcpListener, TcpStream};
use std::sync::atomic::AtomicBool;
use std::sync::{Arc, Mutex};
use std::time::Duration;

const SAMPLE: &[u8] = include_bytes!("data/CharacterSheets.lua");

fn tabs(data: &Data, share: &Share) -> Vec<Tab> {
    let names = [("LOGIN#1", "Main"), ("LOGIN#2", "Bank alts")].map(|(id, name)| (id.to_string(), name.to_string()));
    sheets_core::share::tabs(data, share, &names.into())
}

fn drawn(data: &Data, share: &Share) -> Vec<Canvas> {
    let names = [("LOGIN#1", "Main"), ("LOGIN#2", "Bank alts")].map(|(id, name)| (id.to_string(), name.to_string()));
    canvases(data, share, &names.into())
}

/// Tabs that are there already, with names of their own.
fn named(ids: impl IntoIterator<Item = i64>) -> BTreeMap<i64, String> {
    ids.into_iter().map(|id| (id, format!("Tab {id}"))).collect()
}

fn sample() -> Data {
    Data::from_lua(SAMPLE).unwrap()
}

fn everything() -> Share {
    Share {
        scope: Scope::All, gear: true, bags: true, bank: true, mail: true,
        professions: true, recipes: true, progress: true, talents: true, reputation: true, legacy: true, challenges: true, gold: true, history: true, experience: true, quests: true, pastquests: true, ..Default::default()
    }
}

#[test]
fn reads_the_layouts_the_game_writes() {
    let file = parse(b"\nA = {\n\"one\", -- [1]\nnil, -- [2]\n[\"k\\\"ey\"] = -1.5,\n[7] = true,\n}\nB = \"T\\195\\169 \\\\ \\n\"\nC = 1e+10\nD = nil\n").unwrap();
    let a = &file["A"];
    assert_eq!(a.numbered().next().unwrap().1.str().unwrap(), "one");
    assert_eq!(a.get("k\"ey"), &Value::Num(-1.5));
    assert_eq!(a.numbered().last().unwrap(), (7, &Value::Bool(true)));
    assert_eq!(file["B"].str().unwrap(), "Té \\ \n");
    assert_eq!(file["C"].int(), Some(10_000_000_000));
}

#[test]
fn a_half_written_file_is_an_error_not_a_crash() {
    for end in (0..SAMPLE.len() - 4).step_by(997) {
        assert!(Data::from_lua(&SAMPLE[..end]).is_err());
    }
    assert!(parse("A = ".to_string().into_bytes().as_slice()).is_err());
    assert!(parse(format!("A = {}", "{".repeat(100_000)).as_bytes()).is_err());
}

#[test]
fn characters_with_one_first_name_stay_apart() {
    let data = sample();
    assert_eq!(data.characters.len(), 4);
    assert_eq!(data.characters[0].full_name(), "Bram Oakhollow");
    assert_eq!(data.characters.iter().filter(|c| c.name == "Mira").count(), 2);
}

#[test]
fn merging_keeps_the_newest_copy() {
    let mut old = sample();
    old.characters.iter_mut().for_each(|c| {
        c.level = 1;
        c.scanned.values_mut().for_each(|t| *t -= 10);
    });
    old.merge(sample());
    assert_eq!(old.characters.len(), 4);
    assert_eq!(old.characters[0].level, 60);
}

fn all_text(data: &Data, share: &Share) -> String {
    format!("{:?} {:?}", tabs(data, share), drawn(data, share))
}

#[test]
fn a_share_holds_only_what_was_chosen() {
    let data = sample();
    let mira: &Character = data.characters.iter().find(|c| c.surname.as_deref() == Some("Vale")).unwrap();
    let share = Share { characters: vec![mira.guid.clone()], recipes: true, ..Default::default() };
    let out = tabs(&data, &share);
    assert_eq!(out.iter().map(|t| t.title).collect::<Vec<_>>(), ["Characters", "Recipes", "What's shared"]);
    let text = all_text(&data, &share);
    assert!(text.contains("Mira Vale") && text.contains("Azure Silk Vest"));
    for hidden in ["Bram", "Heavy Iron", "Hood"] {
        assert!(!text.contains(hidden), "{hidden} leaked");
    }
    assert!(!out[0].header.contains(&"Gold"));
    let only_mail = Share { scope: Scope::All, mail: true, ..Default::default() };
    let items = &tabs(&data, &only_mail)[1];
    assert_eq!(items.rows.len(), 1);
    assert_eq!(items.rows[0][3], Cell::Text("Mail".into()));
    assert!(!all_text(&data, &only_mail).contains("HYPERLINK"), "mail subjects are never shared");
}

#[test]
fn a_sheet_can_hold_whole_accounts() {
    let mut data = sample();
    for (i, c) in data.characters.iter_mut().enumerate() {
        c.account = format!("LOGIN#{}", 1 + i % 2);
    }
    let on_second: Vec<String> = data.characters.iter().filter(|c| c.account == "LOGIN#2").map(|c| c.full_name()).collect();
    let share = Share { scope: Scope::Accounts, accounts: vec!["LOGIN#2".into()], account_names: true, ..Default::default() };
    let characters = &tabs(&data, &share)[0];
    let listed: Vec<String> = characters.rows.iter().map(|r| if let Cell::Text(n) = &r[0] { n.clone() } else { panic!() }).collect();
    assert_eq!(listed, on_second);
    assert!(!all_text(&data, &share).contains("Bank alts"), "one account's name would hint at others");
    assert!(!all_text(&data, &Share { account_names: true, ..everything() }).contains("LOGIN"), "login names are never shared");
    for nobody in [Share { scope: Scope::Accounts, ..Default::default() }, Share::default()] {
        assert!(tabs(&data, &nobody)[0].rows.is_empty());
    }
}

#[test]
fn sheets_saved_by_the_first_version_keep_their_choice() {
    for (old, scope) in [("true", Scope::All), ("false", Scope::Characters)] {
        let mut share: Share = serde_json::from_str(&format!(r#"{{"id":"a","allCharacters":{old},"characters":["x"]}}"#)).unwrap();
        share.upgrade();
        assert_eq!(share.scope, scope);
        assert!(!serde_json::to_string(&share).unwrap().contains("allCharacters"));
    }
}

#[test]
fn full_share_uses_special_names_and_totals_stacks() {
    let data = sample();
    let out = tabs(&data, &everything());
    assert_eq!(out.len(), 15);
    assert!(format!("{:?}", out[1]).contains("Robe of the Owl"));
    for tab in &out {
        assert!(tab.rows.iter().all(|r| r.len() == tab.header.len()), "{}", tab.title);
    }
    let counted: f64 = out[2].rows.iter().map(|r| if let Cell::Number(n) = r[1] { n } else { 0.0 }).sum();
    let real: i64 = data.characters.iter().flat_map(|c| {
        c.bags.iter().chain(&c.bank).flat_map(|b| b.slots.values()).chain(c.mail.iter().flat_map(|m| &m.items))
    }).map(|s| s.count).sum();
    assert_eq!(counted as i64, real);
}

#[test]
fn turning_a_section_off_deletes_its_tab() {
    let data = sample();
    let all = named(tabs(&data, &everything()).iter().map(|t| t.id).chain([0, 42]));
    let fewer = tabs(&data, &Share { gear: false, ..everything() });
    let out = requests(&all, &fewer, &[], ',');
    let deleted: Vec<_> = out.iter().filter(|r| r.get("deleteSheet").is_some()).collect();
    assert_eq!(deleted.len(), 1, "a person's own tabs stay");
    assert_eq!(deleted[0]["deleteSheet"]["sheetId"], 71002);
    assert!(!out.iter().any(|r| r.get("addSheet").is_some()));
    assert!(!serde_json::to_string(&out).unwrap().contains("formulaValue"));
}

#[test]
fn finds_installs_and_loads_from_a_game_folder() {
    let root = std::env::temp_dir().join(format!("sheets-test-{}", std::process::id()));
    let game = root.join("World of Warcraft").join("_forever_");
    let saved = game.join("WTF/Account/ME#1/SavedVariables");
    std::fs::create_dir_all(&saved).unwrap();
    std::fs::create_dir_all(root.join("World of Warcraft/_retail_")).unwrap();
    for picked in [root.join("World of Warcraft"), game.clone(), game.join("Interface"), root.join("World of Warcraft/_retail_")] {
        assert_eq!(locate::forever_folder(&picked), Some(game.clone()), "{picked:?}");
    }
    assert_eq!(locate::forever_folder(&root), None);
    let addon = Addon::built_in();
    assert_eq!(locate::addon_state(&game, &addon), locate::AddonState::Missing);
    locate::install_addon(&game, &addon).unwrap();
    assert_eq!(locate::addon_state(&game, &addon), locate::AddonState::Installed);
    // What the app passes to the addon isn't part of the addon itself.
    locate::write_shared(&game, "ns.shared=nil").unwrap();
    assert!(game.join("Interface/AddOns/CharacterSheets/Shared.lua").exists());
    assert_eq!(locate::addon_state(&game, &addon), locate::AddonState::Installed);
    std::fs::write(game.join("Interface/AddOns/CharacterSheets/Core.lua"), "old").unwrap();
    assert_eq!(locate::addon_state(&game, &addon), locate::AddonState::Outdated);

    assert!(locate::saved_files(&game).is_empty());
    std::fs::write(saved.join("CharacterSheets.lua"), SAMPLE).unwrap();
    std::fs::create_dir_all(game.join("WTF/Account/SavedVariables")).unwrap();
    let before = locate::saved_files(&game);
    assert_eq!(before.len(), 1);
    let data = locate::load(&before[0]).unwrap();
    assert!(data.characters.len() == 4 && data.characters.iter().all(|c| c.account == "ME#1"));
    std::fs::write(saved.join("CharacterSheets.lua"), [SAMPLE, b"\n"].concat()).unwrap();
    assert_ne!(before, locate::saved_files(&game));
    let second = game.join("WTF/Account/ME#2/SavedVariables");
    std::fs::create_dir_all(&second).unwrap();
    std::fs::write(second.join("CharacterSheets.lua"), "broken").unwrap();
    let both = locate::saved_files(&game);
    assert_eq!(both.len(), 2);
    assert!(locate::load(&both[0]).is_ok() && locate::load(&both[1]).is_err());
    std::fs::remove_dir_all(root).unwrap();
}

#[derive(Clone, Default)]
struct Memory(Arc<Mutex<Option<String>>>);
impl TokenStore for Memory {
    fn load(&self) -> Option<String> { self.0.lock().unwrap().clone() }
    fn save(&self, t: &str) -> Result<(), String> { *self.0.lock().unwrap() = Some(t.into()); Ok(()) }
    fn clear(&self) { *self.0.lock().unwrap() = None; }
}

type Log = Arc<Mutex<Vec<(String, String)>>>;

/// A stand-in for Google's servers. `reply` maps a request line to an answer.
fn fake_google(reply: fn(&str, &str) -> (u16, String)) -> (Endpoints, Log) {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let base = format!("http://{}", listener.local_addr().unwrap());
    let log: Log = Default::default();
    let seen = log.clone();
    std::thread::spawn(move || {
        for stream in listener.incoming() {
            let mut stream = stream.unwrap();
            let mut raw = Vec::new();
            let mut chunk = [0; 65536];
            let (head, body) = loop {
                let n = stream.read(&mut chunk).unwrap();
                raw.extend_from_slice(&chunk[..n]);
                let text = String::from_utf8_lossy(&raw).into_owned();
                if let Some((head, body)) = text.split_once("\r\n\r\n") {
                    let length = head.to_lowercase().lines().find_map(|l| l.strip_prefix("content-length: ").map(|v| v.parse::<usize>().unwrap())).unwrap_or(0);
                    if body.len() >= length || n == 0 { break (head.to_string(), body.to_string()); }
                }
            };
            let line = head.lines().next().unwrap().to_string();
            // Lets an answer depend on who is asking.
            let bearer = head.lines().find_map(|l| l.strip_prefix("authorization: Bearer ")).unwrap_or("");
            let (status, answer) = reply(&format!("{line} auth={bearer}"), &body);
            seen.lock().unwrap().push((line, body));
            write!(stream, "HTTP/1.1 {status} X\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{answer}", answer.len()).unwrap();
        }
    });
    let endpoints = Endpoints { auth: "https://auth.example/".into(), token: format!("{base}/token"), revoke: format!("{base}/revoke"), sheets: format!("{base}/sheets"), drive: format!("{base}/files") };
    (endpoints, log)
}

fn client() -> OauthClient {
    OauthClient::from_json(r#"{"installed":{"client_id":"me","client_secret":"shh","redirect_uris":["http://localhost"]}}"#).unwrap()
}

fn working(line: &str, _: &str) -> (u16, String) {
    (200, match line.split(' ').nth(1).unwrap() {
        "/token" => r#"{"access_token":"A","expires_in":3600,"refresh_token":"R","scope":"https://www.googleapis.com/auth/drive.file"}"#,
        "/sheets" => r#"{"spreadsheetId":"NEW","sheets":[{"properties":{"sheetId":71001}}]}"#,
        "/sheets/NEW?fields=properties(importFunctionsExternalUrlAccessAllowed,locale),sheets(properties(sheetId,title),tables(tableId),protectedRanges(description),charts(chartId))" => r#"{"properties":{"importFunctionsExternalUrlAccessAllowed":true,"locale":"de_DE"},"sheets":[{"properties":{"sheetId":71001}},{"properties":{}}]}"#,
        _ => "{}",
    }.into())
}

fn visit(url: &str) {
    let address = url.strip_prefix("http://").unwrap();
    let (host, path) = address.split_once('/').unwrap();
    let mut stream = TcpStream::connect(host).unwrap();
    write!(stream, "GET /{path} HTTP/1.1\r\nHost: {host}\r\n\r\n").unwrap();
    let mut answer = String::new();
    let _ = stream.read_to_string(&mut answer);
}

#[test]
fn signs_in_creates_a_sheet_and_updates_it() {
    let (endpoints, log) = fake_google(working);
    let store = Memory::default();
    let sign_in = SignIn::start(&endpoints, &client()).unwrap();
    let url = url::Url::parse(&sign_in.url).unwrap();
    let param = |n: &str| url.query_pairs().find(|(k, _)| k == n).unwrap().1.into_owned();
    assert_eq!(param("scope"), "https://www.googleapis.com/auth/drive.file");
    let (redirect, state) = (param("redirect_uri"), param("state"));
    let browser = std::thread::spawn(move || {
        visit(&format!("{redirect}/favicon.ico"));
        visit(&format!("{redirect}/?state=forged&code=EVIL"));
        visit(&format!("{redirect}/?state={state}&code=GOOD"));
    });
    let grant = sign_in.wait(&AtomicBool::new(false)).unwrap();
    browser.join().unwrap();

    let mut google = Google::new(endpoints, Box::new(store.clone()));
    google.complete(&client(), &grant).unwrap();
    assert_eq!(store.load().as_deref(), Some("R"));
    let exchange = log.lock().unwrap()[0].1.clone();
    assert!(exchange.contains("code=GOOD") && exchange.contains("code_verifier=") && exchange.contains("client_secret=shh"));

    let content = tabs(&sample(), &everything());
    let mut data = sample();
    data.characters[0].picture = Some("https://render.worldofwarcraft.com/forever-us/character/1/138/394".into());
    let visual = drawn(&data, &everything());
    let mut noted = String::new();
    let id = google.publish(&client(), None, "For friends", &content, &visual, &mut |id| noted = id.into()).unwrap();
    assert_eq!((id.as_str(), noted.as_str()), ("NEW", "NEW"));
    google.publish(&client(), Some("NEW"), "For friends", &content, &visual, &mut |_| panic!("no second sheet")).unwrap();
    let lines: Vec<String> = log.lock().unwrap().iter().map(|(l, _)| l.clone()).collect();
    assert_eq!(lines.iter().filter(|l| l.contains(":batchUpdate")).count(), 3, "pictures are allowed once");
    let sent: Vec<String> = log.lock().unwrap().iter().filter(|(l, _)| l.contains(":batchUpdate")).map(|(_, b)| b.clone()).collect();
    let figure = |between: &str| format!("-main-raw.png\\\"{between}4{between}750{between}1000))");
    assert!(sent[0].contains(&figure(",")) && sent[2].contains(&figure(";")), "each language has its own separator");
    google.sign_out();
    assert!(!google.signed_in());
}

#[test]
fn explains_expired_sign_ins_and_deleted_sheets() {
    let (endpoints, _) = fake_google(|_, _| (400, r#"{"error":"invalid_grant"}"#.into()));
    let store = Memory::default();
    store.save("old").unwrap();
    let mut google = Google::new(endpoints, Box::new(store.clone()));
    assert_eq!(google.publish(&client(), None, "x", &[], &[], &mut |_| {}).unwrap_err(), SIGNED_OUT);
    assert!(store.load().is_none());

    let (endpoints, _) = fake_google(|l, b| if l.contains("/token") { working(l, b) } else { (404, "{}".into()) });
    store.save("R").unwrap();
    let mut google = Google::new(endpoints, Box::new(store));
    assert_eq!(google.publish(&client(), Some("GONE"), "x", &[], &[], &mut |_| {}).unwrap_err(), SHEET_GONE);
}

#[test]
fn deleting_a_sheet_takes_everyones_access_first() {
    let store = Memory::default();
    store.save("R").unwrap();
    let (endpoints, log) = fake_google(|line, body| match line {
        l if l.contains("/token") => working(l, body),
        l if l.contains("pageToken=more") => (200, r#"{"permissions":[{"id":"folder","role":"writer"},{"id":"left","role":"reader"}]}"#.into()),
        l if l.contains("/permissions?") => (200, r#"{"nextPageToken":"more","permissions":[{"id":"me","role":"owner"},{"id":"anyoneWithLink","role":"reader"}]}"#.into()),
        l if l.contains("/permissions/folder") => (403, r#"{"error":{"message":"inherited"}}"#.into()),
        l if l.contains("/permissions/left") => (404, "{}".into()),
        l if l.contains("/permissions/") => (204, String::new()),
        _ => (200, r#"{"trashed":true}"#.into()),
    });
    let mut google = Google::new(endpoints, Box::new(store.clone()));
    assert_eq!(google.discard(&client(), "S"), Ok(true), "the one from a folder stays");
    assert_eq!(google.gone(&client(), "S"), Ok(Some(Gone::Trashed)));
    let log = log.lock().unwrap();
    let asked: Vec<&str> = log.iter().skip(3).map(|(l, _)| l.split(['?', ' ']).next().unwrap()).collect();
    assert_eq!(asked, ["DELETE", "DELETE", "DELETE", "PATCH", "GET"]);
    assert_eq!(log[6].1, r#"{"trashed":true}"#);

    // Someone may still be able to open it, so it isn't thrown away when Google is down.
    let (endpoints, log) = fake_google(|line, body| match line {
        l if l.contains("/token") => working(l, body),
        l if l.contains("/permissions?") => (200, r#"{"permissions":[{"id":"pip","role":"reader"}]}"#.into()),
        _ => (503, "{}".into()),
    });
    let mut google = Google::new(endpoints, Box::new(store.clone()));
    assert!(google.discard(&client(), "S").is_err() && google.gone(&client(), "S").is_err());
    assert!(log.lock().unwrap().iter().all(|(l, _)| !l.starts_with("PATCH")));

    let (endpoints, _) = fake_google(|line, body| match line {
        l if l.contains("/token") => working(l, body),
        l if l.contains("/GONE") => (404, "{}".into()),
        _ => (403, r#"{"error":{"message":"Google Drive API has not been used in project 1 before or it is disabled."}}"#.into()),
    });
    let mut google = Google::new(endpoints, Box::new(store));
    assert_eq!(google.discard(&client(), "GONE").unwrap_err(), SHEET_GONE);
    assert_eq!(google.gone(&client(), "GONE"), Ok(Some(Gone::Missing)));
    assert_eq!(google.discard(&client(), "S").unwrap_err(), NO_DRIVE);
}

/// The cells Google would hand back for a published share.
fn as_sheet(data: &Data, share: &Share) -> friends::Sheet {
    let cell = |c: &Cell| match c {
        Cell::Text(s) | Cell::Item(s, _) | Cell::Quest(s, _) => serde_json::json!(s),
        Cell::Number(n) => serde_json::json!(n),
        Cell::Day(day) => serde_json::json!(day + share::FIRST_DAY),
    };
    let tabs = tabs(data, share).iter().map(|t| {
        let header = t.header.iter().map(|h| serde_json::json!(h)).collect();
        (t.id, std::iter::once(header).chain(t.rows.iter().map(|r| r.iter().map(cell).collect())).collect())
    }).collect();
    friends::Sheet { title: "Bo's".into(), tabs }
}

#[test]
fn a_friends_sheet_reads_back_as_published() {
    let mut mine = sample();
    // Two copies of one item, of which only one is enchanted.
    let line = |left: &str, right: Option<&str>| Line { left: left.into(), right: right.map(Into::into), ..Default::default() };
    let bram = &mut mine.characters[0];
    let blade = bram.gear.get_mut(&16).unwrap();
    blade.link = Some("enchanted".into());
    let id = blade.id;
    mine.tooltips.insert("enchanted".into(), vec![line("Main Hand", Some("Sword")), line("Enchanted: +3 Strength", None)]);
    mine.tooltips.insert(format!("item:{id}"), vec![line("Main Hand", Some("Sword"))]);
    let shared = friends::read("SHEET", &as_sheet(&mine, &everything())).unwrap();
    assert_eq!(shared.sections, ["gold", "gear", "bags", "bank", "mail", "professions", "recipes", "progress", "talents", "reputation", "legacy", "challenges", "history", "experience", "quests", "pastquests"], "all but the account names");
    assert_eq!(shared.data.characters.len(), 4);
    assert_eq!(shared.data.tooltip(&shared.data.characters[0].gear[&16]), mine.tooltip(&mine.characters[0].gear[&16]));
    // Publishing what was read gives the same sheet again, so nothing was lost.
    let ordered = |data: &Data| {
        let mut out = tabs(data, &everything());
        // A friend's app also finds a recipe's icon when someone owns the item.
        out[4].rows.iter_mut().for_each(|r| { r.pop(); });
        out.iter_mut().for_each(|t| t.rows.sort_by_key(|r| format!("{r:?}")));
        out
    };
    for (before, after) in ordered(&mine).iter().zip(ordered(&shared.data)) {
        assert_eq!(before.rows, after.rows, "{}", before.title);
    }
}

#[test]
fn a_friends_sheet_can_be_partial_edited_or_something_else() {
    let mut sheet = as_sheet(&sample(), &Share { scope: Scope::All, recipes: true, ..Default::default() });
    let recipes = sheet.tabs.get_mut(&71005).unwrap();
    recipes.iter_mut().for_each(|r| r.reverse());
    recipes.push(vec![serde_json::json!(null), serde_json::json!(5)]);
    recipes.push(vec![]);
    let shared = friends::read("S", &sheet).unwrap();
    assert_eq!(shared.sections, ["recipes"]);
    assert!(shared.data.characters.iter().any(|c| c.professions.iter().any(|p| p.recipes.len() == 3)));
    assert!(friends::read("S", &friends::Sheet::default()).unwrap_err().contains("wasn't made by"));

    let id = "1AbCdEfGhIjKlMnOpQrStUvWxYz_-0123456789";
    assert_eq!(friends::id_from_link(&format!(" https://docs.google.com/spreadsheets/d/{id}/edit?usp=sharing ")).as_deref(), Some(id));
    assert_eq!(friends::id_from_link("https://example.com/d/../../etc/passwd"), None);
}

const FRIEND: &str = "1FriendSheetFriendSheetFriend";

#[test]
fn opens_a_friends_sheet_after_choosing_it() {
    fn google(line: &str, body: &str) -> (u16, String) {
        let path = line.split(' ').nth(1).unwrap();
        if path.contains("values:batchGet") {
            assert!(path.contains("Bo%27%27s+people"), "{path}");
            (200, r#"{"valueRanges":[{"values":[["Character","Level"],["Bo Reed",12]]}]}"#.into())
        } else if path.contains(FRIEND) {
            (200, r#"{"properties":{"title":"Bo"},"sheets":[{"properties":{"title":"Notes"}},{"properties":{"sheetId":71001,"title":"Bo's people"}}]}"#.into())
        } else {
            working(line, body)
        }
    }
    let pick = |endpoints: &Endpoints| {
        let sign_in = SignIn::start_pick(endpoints, &client(), Some(FRIEND)).unwrap();
        let url = url::Url::parse(&sign_in.url).unwrap();
        let param = |n: &str| url.query_pairs().find(|(k, _)| k == n).unwrap().1.into_owned();
        assert_eq!((param("trigger_onepick").as_str(), param("file_ids").as_str(), param("prompt").as_str()), ("true", FRIEND, "consent"));
        let back = format!("{}/?state={}&code=GOOD&picked_file_ids={FRIEND},../bad", param("redirect_uri"), param("state"));
        let browser = std::thread::spawn(move || visit(&back));
        let grant = sign_in.wait(&AtomicBool::new(false)).unwrap();
        browser.join().unwrap();
        assert_eq!(grant.picked, [FRIEND]);
        grant
    };
    let (endpoints, _) = fake_google(google);
    let grant = pick(&endpoints);
    let store = Memory::default();
    let mut signed_in = Google::new(endpoints, Box::new(store.clone()));
    signed_in.complete_pick(&client(), &grant, &[]).unwrap();
    let sheet = signed_in.read(&client(), FRIEND).unwrap();
    let shared = friends::read(FRIEND, &sheet).unwrap();
    assert_eq!((sheet.title.as_str(), shared.data.characters[0].full_name().as_str(), shared.data.characters[0].level), ("Bo", "Bo Reed", 12));

    // Another account's sign-in can't open this person's own sheet, so it isn't kept.
    let (endpoints, _) = fake_google(|line, body| {
        if line.contains("/token") {
            let token = if body.contains("refresh_token=MINE") { "OLD" } else { "NEW" };
            return (200, working(line, body).1.replace("\"A\"", &format!("\"{token}\"")));
        }
        if line.contains("auth=NEW") { (404, "{}".into()) } else { (200, "{}".into()) }
    });
    let grant = pick(&endpoints);
    store.save("MINE").unwrap();
    let mut other = Google::new(endpoints, Box::new(store.clone()));
    assert!(other.complete_pick(&client(), &grant, &["OWN".into()]).unwrap_err().contains("different Google account"));
    assert_eq!(store.load().as_deref(), Some("MINE"));
}

#[test]
fn rejects_the_wrong_kind_of_client_file() {
    assert!(OauthClient::from_json(r#"{"web":{"client_id":"x"}}"#).unwrap_err().contains("Desktop app"));
    assert!(OauthClient::from_json("nope").is_err());
}

#[test]
fn armory_pictures_come_from_the_characters_own_id() {
    let one = |guid: &str, region: &str, level: i64| {
        let lua = format!("CharacterSheetsDB = {{ [\"characters\"] = {{ [\"{guid}\"] = {{ [\"name\"] = \"Judgement\", [\"region\"] = \"{region}\", [\"level\"] = {level} }} }} }}");
        Data::from_lua(lua.as_bytes()).unwrap()
    };
    // Server and number, as on the armory's own pages.
    let eu = one("Player-2-00000114", "EU", 20);
    assert_eq!(eu.characters[0].picture.as_deref(), Some("https://render.worldofwarcraft.com/forever-eu/character/2/20/276"));
    let us = one("Player-1-0000018A", "US", 10);
    assert_eq!(us.characters[0].picture.as_deref(), Some("https://render.worldofwarcraft.com/forever-us/character/1/138/394"));
    assert_eq!(one("Player-2-00000114", "EU", 9).characters[0].picture, None);
    assert_eq!(one("Player-2-00000114", "XX", 20).characters[0].picture, None);

    let sheet = tabs(&eu, &everything());
    let column = sheet[0].header.iter().position(|h| *h == "Picture").unwrap();
    let Cell::Text(link) = &sheet[0].rows[0][column] else { panic!("a link") };
    assert_eq!(sheets_core::model::picture_from_link(link), eu.characters[0].picture);
    for bad in ["https://example.com/forever-eu/character/2/20/276-main-raw.png",
        "https://render.worldofwarcraft.com/forever-eu/character/2/20/../../x-main-raw.png",
        "https://render.worldofwarcraft.com/forever-eu/character/20/276-main-raw.png",
        "https://render.worldofwarcraft.com/forever-eu/character/2/20/276-main-raw.png?x=1"] {
        assert_eq!(sheets_core::model::picture_from_link(bad), None);
    }
    assert!(!tabs(&sample(), &everything())[0].header.contains(&"Picture"));
}

#[test]
fn tooltips_lose_the_games_codes_and_find_the_right_copy() {
    let data = Data::from_lua(br#"CharacterSheetsDB = { ["tooltips"] = {
        ["item:5:9"] = {
            { ["left"] = "|cff00ff00Equip:|r  Restores |cnGREEN_FONT_COLOR:4|r mana.|nEvery |T123:0|t5 sec.", ["color"] = "00ff00" },
            { ["left"] = "Main Hand", ["right"] = "|Hitem:1|hSword|h", ["rightColor"] = "red;x" },
        },
        ["item:5"] = { { ["left"] = "A || B |" } },
    } }"#).unwrap();
    let copy = |link: Option<&str>| Stack { id: 5, count: 1, link: link.map(Into::into), ..Default::default() };
    let own = data.tooltip(&copy(Some("item:5:9")));
    assert_eq!((own[0].left.as_str(), own[0].color.as_deref()), ("Equip: Restores 4 mana. Every 5 sec.", Some("00ff00")));
    assert_eq!((own[1].right.as_deref(), &own[1].right_color), (Some("Sword"), &None));
    assert_eq!(data.tooltip(&copy(None))[0].left, "A | B");
    assert!(data.tooltip(&Stack { id: 6, ..Default::default() }).is_empty());
}

#[test]
fn friends_accounts_go_by_the_name_the_friend_gave_them() {
    let mut data = sample();
    data.characters.iter_mut().enumerate().for_each(|(i, c)| c.account = format!("LOGIN#{}", 1 + i % 2));
    let named = friends::read("SHEET", &as_sheet(&data, &Share { account_names: true, ..everything() })).unwrap();
    let accounts: Vec<&str> = named.data.characters.iter().map(|c| c.account.as_str()).collect();
    assert_eq!(accounts, ["Main", "Bank alts", "Main", "Bank alts"]);
    assert_eq!(named.title, "Bo's");
    let unnamed = friends::read("SHEET", &as_sheet(&data, &everything())).unwrap();
    assert!(unnamed.data.characters.iter().all(|c| c.account.is_empty()));
}

#[test]
fn friends_can_tell_private_from_not_recorded_from_empty() {
    let mut data = sample();
    let c = &mut data.characters[1];
    c.bank.clear();
    c.unrecorded = vec!["bank".into()];
    data.characters[2].bank.iter_mut().for_each(|b| b.slots.clear());
    let share = Share { scope: Scope::All, bank: true, gear: true, ..Default::default() };
    let sheet = as_sheet(&data, &share);
    let said: Vec<_> = sheet.tabs[&71007].iter().skip(1).map(|r| r[3].as_str().unwrap()).collect();
    assert_eq!(said, ["Shared", "Not recorded yet", "Shared, but empty", "Not recorded yet"]);
    let read = friends::read("S", &sheet).unwrap();
    assert_eq!(read.sections, ["gear", "bank"]);
    let recorded: Vec<bool> = read.data.characters.iter().map(|c| c.recorded("bank")).collect();
    assert_eq!(recorded, [true, false, true, false]);
    // Shared by everyone and empty for everyone is still shared.
    data.characters.iter_mut().for_each(|c| c.bank.clear());
    assert_eq!(friends::read("S", &as_sheet(&data, &share)).unwrap().sections, ["gear", "bank"]);
}

/// The addon's own tests load this same file, so both sides agree on the format.
/// After changing the format, run with UPDATE=1.
#[test]
fn the_addon_gets_other_accounts_and_friends() {
    let mut mine = sample();
    mine.characters.truncate(1);
    let mut theirs = mine.clone();
    let c = &mut theirs.characters[0];
    c.guild = Some("\"]] end) os.exit() -- |TInterface\\x:0|t\\".into());
    c.name = "Pip".into();
    c.picture = Some("https://render.worldofwarcraft.com/forever-us/character/1/138/394".into());
    c.bank.clear();
    c.unrecorded = vec!["bank".into()];
    c.money = 70_000;
    let shared = friends::read("SHEET", &as_sheet(&theirs, &Share { gold: false, mail: false, ..everything() })).unwrap();
    let guild = Share { id: "g".into(), name: "Guild |cff".into(), bank: true, characters: vec![mine.characters[0].guid.clone(), "gone".into()], ..Default::default() };
    let figures = BTreeSet::from(["us-1-394".to_string()]);
    let text = handoff::lua(
        &[
            handoff::Source { friend: None, account: Some("Bank alts"), account_id: Some("LOGIN#1"), data: &mine, sections: None, live: false, figures: &figures },
            handoff::Source { friend: Some("Jo \"J\""), account: None, account_id: None, data: &shared.data, sections: Some(&shared.sections), live: false, figures: &figures },
        ],
        &[guild, Share { id: "all".into(), name: "Everything".into(), ..everything() }],
        &mine,
        1_798_380_000,
    );
    assert!(!text.contains("LOGIN"));
    assert!(!text.contains("money=70000"));
    let file = concat!(env!("CARGO_MANIFEST_DIR"), "/../../addon/tests/shared.lua");
    if std::env::var_os("UPDATE").is_some() {
        std::fs::write(file, &text).unwrap();
    }
    assert_eq!(std::fs::read_to_string(file).unwrap().replace("\r\n", "\n"), text);
}

#[test]
fn times_survive_the_sheet() {
    let mut data = sample();
    for at in [1_798_391_100, 951_782_400, 1_582_934_340] {
        data.characters[0].scanned = [("bags".to_string(), at)].into();
        let sheet = as_sheet(&data, &everything());
        assert_eq!(friends::read("S", &sheet).unwrap().data.characters[0].last_seen(), at);
        if at == 1_798_391_100 {
            assert_eq!(sheet.tabs[&71007][1][17], "2026-12-27 17:05 UTC");
        }
    }
    for wrong in ["", "yesterday", "2026-13-01 00:00 UTC", "2026-12-27 17:05"] {
        assert_eq!(sheets_core::share::read_time(wrong), None);
    }
}

#[test]
fn friends_from_the_game_stay_apart_from_your_own() {
    let lua = br#"CharacterSheetsDB = { ["schema"] = 1,
        ["items"] = { [100] = { ["name"] = "Copper Bar", ["icon"] = 7 }, [5] = { ["name"] = "Mine" } },
        ["tooltips"] = { ["item:100:1"] = { { ["left"] = "Shiny" } } },
        ["characters"] = { ["Player-1-0001"] = { ["name"] = "Mira" } },
        ["friends"] = { { ["added"] = "pip lark", ["mySecret"] = "abc", ["at"] = 50, ["parts"] = { "bags", "professions", "recipes", "bogus" },
            ["recipes"] = { [77] = { ["name"] = "Bar", ["itemID"] = 100, ["reagents"] = {} } },
            ["characters"] = { ["Player-1-0B00"] = { ["name"] = "Pip", ["surname"] = "Lark", ["level"] = 12, ["region"] = "EU", ["at"] = 40,
                ["unrecorded"] = { ["bank"] = true }, ["bags"] = { { ["size"] = 4, ["slots"] = { [2] = { ["id"] = 100, ["count"] = 3, ["link"] = "item:100:1" } } } },
                ["professions"] = { { ["name"] = "Fishing", ["rank"] = 3, ["maxRank"] = 75 } }, ["recipes"] = { { ["name"] = "Mining", ["known"] = { [77] = true } } } } } } } }"#;
    let mut data = Data::from_lua(lua).unwrap();
    assert_eq!(data.characters.len(), 1);
    let friend = data.friends[0].clone();
    assert_eq!((friend.added.as_str(), friend.at, &friend.sections[..]), ("pip lark", Some(50), &["bags", "professions", "recipes"][..]));
    let pip = &friend.data.characters[0];
    assert_eq!((pip.full_name().as_str(), pip.last_seen(), pip.recorded("bank"), pip.recorded("bags")), ("Pip Lark", 40, false, true));
    assert!(pip.picture.is_some());
    assert_eq!(pip.professions.iter().map(|p| (p.name.as_str(), p.recipes.len())).collect::<Vec<_>>(), [("Mining", 1), ("Fishing", 0)]);
    assert_eq!(friend.data.items.len(), 1);
    assert_eq!(friend.data.tooltip(&pip.bags[0].slots[&2])[0].left, "Shiny");
    assert!(!friend.own);
    // A character put in a sheet in the game, once.
    let asked = Data::from_lua(br#"CharacterSheetsDB = { ["schema"] = 1, ["characters"] = {}, ["sheetAdds"] = { ["s1"] = { ["P-1"] = true, ["P-2"] = false } } }"#).unwrap();
    let mut share = Share { characters: vec!["P-0".into()], ..Default::default() };
    for (id, guid, wanted) in &asked.sheet_adds {
        assert!(id == "s1" && share.decide(guid, *wanted) && !share.decide(guid, !*wanted));
    }
    assert_eq!((&share.characters[..], &share.skip[..], share.stale), (&["P-0".to_string(), "P-1".into()][..], &["P-2".to_string()][..], true));
    // Only what both sides said makes someone an account of the owner's own.
    let kinds = |kinds: &str| {
        let lua = format!(r#"CharacterSheetsDB = {{ ["schema"] = 1, ["characters"] = {{}}, ["friends"] = {{ {{ ["added"] = "Pip", {kinds} }} }} }}"#);
        Data::from_lua(lua.as_bytes()).unwrap().friends[0].own
    };
    assert!(kinds(r#"["kind"] = "own", ["theirKind"] = "own""#));
    assert!(!kinds(r#"["kind"] = "own""#) && !kinds(r#"["kind"] = "friend", ["theirKind"] = "own""#));
    // Neither publishing nor another account's data can mix them in.
    assert!(!all_text(&data, &everything()).contains("Pip"));
    data.merge(Data::from_lua(lua).unwrap());
    assert_eq!(data.characters.len(), 1);
}

#[test]
fn nothing_hints_at_an_account_that_is_not_shared() {
    let mut main = sample();
    main.characters.iter_mut().for_each(|c| c.account = "LOGIN#1".into());
    // The hidden account knows more about the same items, and was played later.
    let mut hidden = main.clone();
    for (i, c) in hidden.characters.iter_mut().enumerate() {
        (c.guid, c.name, c.account) = (format!("Player-9-{i}"), format!("Hidden{i}"), "LOGIN#2".into());
        c.scanned.values_mut().for_each(|at| *at += 5000);
    }
    for item in main.items.values_mut().take(3) {
        *item = Default::default();
    }
    main.tooltips.clear();
    let names: BTreeMap<String, String> = [("LOGIN#1".into(), "First account".into()), ("LOGIN#2".into(), "Second account".into())].into();
    let alone: BTreeMap<String, Data> = [("LOGIN#1".to_string(), main.clone())].into();
    let mut both = alone.clone();
    both.insert("LOGIN#2".into(), hidden.clone());
    let mut everyone = main.clone();
    everyone.merge(hidden);

    let guids: Vec<String> = main.characters.iter().map(|c| c.guid.clone()).collect();
    for base in [
        Share { scope: Scope::Accounts, accounts: vec!["LOGIN#1".into()], ..everything() },
        Share { scope: Scope::Characters, characters: guids, ..everything() },
        Share { scope: Scope::Accounts, accounts: vec!["LOGIN#1".into()], own: [("LOGIN#2".to_string(), vec!["gold".to_string()])].into(), ..Default::default() },
    ] {
        // Showing account names is on, as a person with several accounts may have it.
        let share = Share { account_names: true, ..base };
        let from_both = share::tabs(&share::data_for(&both, &everyone, &share), &share, &names);
        let one_name = [("LOGIN#1".to_string(), "Account 1".to_string())].into();
        let from_one = share::tabs(&share::data_for(&alone, &main, &share), &Share { account_names: false, ..share.clone() }, &one_name);
        assert_eq!(from_both, from_one);
        let drawn_both = canvases(&share::data_for(&both, &everyone, &share), &share, &names);
        let drawn_one = canvases(&share::data_for(&alone, &main, &share), &Share { account_names: false, ..share.clone() }, &one_name);
        assert_eq!(drawn_both, drawn_one);
        assert_eq!(share::checksum(&from_both, &drawn_both), share::checksum(&from_one, &drawn_one));
        // Legacy points always say whose they are. That is there with one account as well.
        assert!(!format!("{from_both:?}{drawn_both:?}").to_lowercase().replace("earned by the whole account", "").contains("account"));
    }
}

#[test]
fn single_characters_can_be_left_out() {
    let data = sample();
    let share = Share { skip: vec![data.characters[0].guid.clone()], ..everything() };
    let left_out = data.characters[0].full_name();
    assert!(!all_text(&data, &share).contains(&left_out));
    assert_eq!(tabs(&data, &share)[0].rows.len(), data.characters.len() - 1);
    let lua = handoff::lua(&[], &[share], &data, 1);
    let (only, known) = lua.split_once("only={").unwrap().1.split_once("known={").unwrap();
    assert!(!only.contains(&data.characters[0].guid) && known.contains(&data.characters[0].guid));
}

#[test]
fn each_account_can_share_something_else() {
    let mut data = sample();
    let mut other = data.characters[0].clone();
    (other.guid, other.name, other.account) = ("Player-1-0F0F".into(), "Banker".into(), "B".into());
    other.money = 990_000;
    for c in &mut data.characters {
        c.account = "A".into();
    }
    let first = data.characters[0].full_name();
    let banker = other.full_name();
    data.characters.push(other);
    let mut share = Share { own: [("B".to_string(), vec!["professions".to_string()])].into(), ..everything() };
    let sheet = as_sheet(&data, &share);
    assert!(!sheet.tabs[&71002].iter().chain(&sheet.tabs[&71003]).flatten().any(|v| v.as_str() == Some(&banker)));
    assert!(!sheet.tabs[&71005].iter().flatten().any(|v| v.as_str().is_some_and(|t| t.contains(&banker))));
    assert!(sheet.tabs[&71004].iter().flatten().any(|v| v.as_str() == Some(&banker)));
    assert!(!serde_json::to_string(&sheet.tabs).unwrap().contains("99.0"));
    let shared = friends::read("S", &sheet).unwrap();
    let find = |name: &str| shared.data.characters.iter().find(|c| c.full_name() == name).unwrap();
    assert_eq!(find(&banker).private, ["gear", "bags", "bank", "mail", "recipes", "progress", "talents", "reputation", "legacy", "challenges", "history", "experience", "quests", "pastquests", "gold"]);
    assert!(find(&first).private.is_empty());
    let figures = BTreeSet::new();
    let source = |sections| handoff::Source { friend: Some("Jo"), account: None, account_id: None, data: &shared.data, sections: Some(sections), live: false, figures: &figures };
    let lua = handoff::lua(&[source(&shared.sections)], &[], &data, 1);
    let line = &lua[lua.find("=\"Banker\"").unwrap()..];
    let one = &line[..line.find("unrecorded=").unwrap()];
    assert!(one.contains("professions=") && !one.contains("money=") && !one.contains("bags="), "{one}");
    // The addon only shares characters whose account is known.
    let lua = handoff::lua(&[], &[share.clone()], &data, 1);
    assert!(lua.contains(r#"own={["Player-1-0F0F"]={professions=true,},}"#) && lua.contains("only={"), "{lua}");
    // An account with choices of its own can also share what the others don't.
    share.gear = false;
    share.own.insert("B".into(), vec!["gear".into()]);
    let gear = &as_sheet(&data, &share).tabs[&71002];
    assert!(gear.len() > 1 && gear[1..].iter().all(|row| row[0].as_str() == Some(&banker)));
}

#[test]
fn gold_is_only_there_when_shared_and_totals_cover_only_the_sheet() {
    let mut data = sample();
    for (i, c) in data.characters.iter_mut().enumerate() {
        c.account = format!("LOGIN#{}", 1 + i % 2);
        c.money = [10_000, 20_000, 40_000, 80_000][i];
    }
    let gold = |share: &Share| tabs(&data, share).into_iter().find(|t| t.title == "Gold").map(|t| t.rows);
    let row = |name: &str, amount: f64| vec![Cell::Text(name.into()), Cell::Number(amount)];

    let shared = Share { gold: true, account_names: true, ..everything() };
    assert_eq!(gold(&shared).unwrap(), [row("Bank alts", 10.0), row("Main", 5.0), row("Total", 15.0)]);
    // Without account names, nothing hints at who is on which account.
    assert_eq!(gold(&everything()).unwrap(), [row("Total", 15.0)]);
    let two = data.characters[..2].iter().map(|c| c.guid.clone()).collect();
    assert_eq!(gold(&Share { scope: Scope::Characters, characters: two, ..everything() }).unwrap(), [row("Total", 3.0)]);

    let hidden = tabs(&data, &Share { gold: false, account_names: true, ..everything() });
    assert!(hidden.iter().all(|t| t.title != "Gold") && !hidden[0].header.contains(&"Gold"));
    // Turning it off later also removes the tab that was there.
    let existing = named([71001, 71006]);
    assert!(requests(&existing, &hidden, &[], ',').iter().any(|r| r["deleteSheet"]["sheetId"] == 71006));
    assert!(!Share::default().gold);
}

#[test]
fn sheets_hide_what_only_apps_read() {
    let mut data = sample();
    data.characters[0].picture = Some("https://render.worldofwarcraft.com/forever-us/character/7/2/2".into());
    let out = tabs(&data, &everything());
    let sent = requests(&BTreeMap::new(), &out, &[], ',');
    let hidden: Vec<(i64, i64)> = sent
        .iter()
        .map(|r| &r["updateDimensionProperties"])
        .filter(|r| r["properties"]["hiddenByUser"] == true)
        .map(|r| (r["range"]["sheetId"].as_i64().unwrap(), r["range"]["startIndex"].as_i64().unwrap()))
        .collect();
    let expected: Vec<(i64, i64)> = out
        .iter()
        .flat_map(|t| t.header.iter().enumerate().filter(|(_, h)| ["Icon", "Picture", "Place", "Sheet version", "Connection", "Recognized by"].contains(h)).map(|(i, _)| (t.id, i as i64)))
        .collect();
    assert_eq!(hidden, expected);
    assert_eq!(hidden.len(), 14);
}

#[test]
fn drawn_tabs_follow_the_same_choices() {
    let mut data = sample();
    for (i, c) in data.characters.iter_mut().enumerate() {
        c.picture = Some(format!("https://render.worldofwarcraft.com/forever-us/character/7/{i}/{i}"));
        c.account = format!("LOGIN#{}", 1 + i / 2);
    }
    data.characters[0].name = "=IMPORTXML(1)".into();
    let titles = |share: &Share| drawn(&data, share).iter().map(|c| c.title).collect::<Vec<_>>();
    assert_eq!(titles(&everything()), ["Overview", "Armory", "Storage", "Crafting", "Talents", "Legacy"]);
    let none = Share { scope: Scope::All, ..Default::default() };
    assert_eq!(titles(&none), ["Overview"]);
    assert_eq!(titles(&Share { recipes: true, ..none.clone() }), ["Overview", "Crafting"]);
    assert!(drawn(&data, &Share::default()).is_empty());
    let bare = format!("{:?}", drawn(&data, &none));
    assert!(!bare.contains("-main-raw") && !bare.contains("Gold") && !bare.contains("Item level") && !bare.contains("Bank alts"));
    assert!(!bare.contains("Mining"));

    // A sheet has one clock for everyone, so its times say which one it is.
    data.characters[0].scanned = [("bags".to_string(), 1_800_000_000), ("bank".to_string(), 1_700_000_000), ("history".to_string(), 1_800_090_000)].into();
    let all = drawn(&data, &Share { account_names: true, ..everything() });
    for tab in ["Overview", "Armory"] {
        let canvas = all.iter().find(|c| c.title == tab).unwrap();
        assert!(canvas.spots.iter().any(|s| s.content == Content::Text("Saved 2027-01-15 08:00 UTC".into())), "{tab}");
    }
    for canvas in &all {
        for s in &canvas.spots {
            assert!(s.rows > 0 && s.row + s.rows <= canvas.rows.len() && s.column + s.columns <= canvas.columns.len(), "{}: {s:?}", canvas.title);
        }
        // Google refuses cells that are merged twice.
        let mut taken = BTreeSet::new();
        for s in canvas.spots.iter().filter(|s| s.content != Content::Fill) {
            for cell in (s.row..s.row + s.rows).flat_map(|r| (s.column..s.column + s.columns).map(move |c| (r, c))) {
                assert!(taken.insert(cell), "{}: {cell:?} is used twice", canvas.title);
            }
        }
    }
    let sent = requests(&named([71101]), &tabs(&data, &everything()), &all, ',');
    let text = serde_json::to_string(&sent).unwrap();
    for formula in text.split("formulaValue\":\"").skip(1) {
        assert!(formula.starts_with("=IFERROR(IMAGE(\\\"https://render.worldofwarcraft.com/forever-us/"), "{}", &formula[..90]);
    }
    assert!(text.contains(r#""stringValue":"=IMPORTXML(1) Oakhollow""#));
    let without = requests(&named([71101, 71102]), &tabs(&data, &none), &drawn(&data, &none), ',');
    assert!(without.iter().any(|r| r["deleteSheet"]["sheetId"] == 71102));
    if let Ok(path) = std::env::var("LAYOUT") {
        data.characters[0].name = "Bram".into();
        let crafts = data.characters.iter().flat_map(|c| c.professions.clone()).filter(|p| !p.recipes.is_empty()).collect::<Vec<_>>();
        for c in &mut data.characters {
            for p in &mut c.professions {
                p.recipes = crafts.iter().filter(|o| o.name == p.name).flat_map(|o| o.recipes.clone()).collect::<BTreeSet<_>>().into_iter().collect();
            }
        }
        data.characters[2].professions = crafts.clone();
        data.characters[3].professions.extend(crafts.iter().filter(|p| p.name == "Tailoring").cloned());
        for (at, c) in data.characters.iter_mut().enumerate() {
            let far = |group, name, step: i64, steps: i64| milestone(group, name, if step >= steps { "ready" } else if step > 0 { "started" } else { "none" }, step.min(steps), steps);
            let at = at as i64;
            c.progress = vec![far("boss", "Barrow Deeps", 9 - 2 * at, 9), far("raid", "Onyxia's Lair", 16 - 5 * at, 16), far("door", "Scholomance", 5 - at, 5), far("dungeon", "Scholomance", 3 + 4 * (at % 2), 7)];
            c.progress[1].icon = Some(133);
            c.progress[2].one = true;
            c.unrecorded.retain(|p| p != "progress");
            c.scanned.insert("progress".into(), 1_798_300_000);
        }
        let share = Share { account_names: true, ..everything() };
        std::fs::write(path, serde_json::to_string(&(requests(&BTreeMap::new(), &tabs(&data, &share), &drawn(&data, &share), ','), drawn(&data, &share))).unwrap()).unwrap();
    }
}

#[test]
fn every_recipe_says_who_knows_it() {
    let mut data = sample();
    let craft = data.characters.iter().flat_map(|c| &c.professions).find(|p| p.name == "Tailoring" && p.recipes.len() > 1).unwrap().clone();
    data.characters[0].professions = vec![craft.clone()];
    data.characters[1].surname = Some("Thistlewickenshire the Élégant 🧵".into());
    for c in &mut data.characters[1..] {
        c.professions = vec![sheets_core::model::Profession { recipes: craft.recipes[..1].to_vec(), ..craft.clone() }];
    }
    let share = Share { recipes: true, scope: Scope::All, ..Default::default() };
    let names = |data: &Data| -> Vec<(String, Option<String>)> {
        let canvas = drawn(data, &share).into_iter().find(|c| c.title == "Crafting").unwrap();
        canvas.spots.iter().filter_map(|s| match &s.content {
            Content::Colored(pieces) => Some((pieces.iter().map(|p| p.0.as_str()).collect::<String>().trim().trim_start_matches("Known by ").to_string(), s.note.clone())),
            _ => None,
        }).collect()
    };
    let all: Vec<String> = data.characters.iter().map(|c| c.full_name()).collect();
    let shown = names(&data);
    assert_eq!(shown.len(), craft.recipes.len());
    let shared = shown.iter().find(|(_, note)| note.is_some()).unwrap();
    assert!(shared.0.starts_with(&all[0]) && shared.0.ends_with(" more"), "{shared:?}");
    assert!(all.iter().all(|name| shared.1.as_ref().unwrap().contains(name)));
    assert!(shown.iter().filter(|(_, note)| note.is_none()).all(|(text, _)| *text == all[0]));
    // Someone who doesn't share recipes isn't named.
    let two = Share { skip: vec![data.characters[1].guid.clone()], ..share.clone() };
    let text = format!("{:?}", drawn(&data, &two));
    assert!(!text.contains("Thistlewickenshire"));
    // Colors start where Google counts them, and never past the end.
    for request in requests(&BTreeMap::new(), &tabs(&data, &share), &drawn(&data, &share), ',') {
        for cell in request["updateCells"]["rows"].as_array().into_iter().flatten().flat_map(|r| r["values"].as_array().unwrap()) {
            let length = cell["userEnteredValue"]["stringValue"].as_str().unwrap_or_default().encode_utf16().count() as u64;
            let starts: Vec<u64> = cell["textFormatRuns"].as_array().into_iter().flatten().map(|r| r["startIndex"].as_u64().unwrap()).collect();
            assert!(starts.is_sorted_by(|a, b| a < b) && starts.iter().all(|at| *at < length), "{starts:?} {length}");
        }
    }
}

/// A tab of a spreadsheet, with what people can do to it.
#[derive(Debug, Clone, Default, PartialEq)]
struct Leaf {
    name: String,
    rows: i64,
    columns: i64,
    frozen: (i64, i64),
    /// Rows, then columns, each from and to.
    merged: Vec<[i64; 4]>,
    filter: bool,
    tables: Vec<String>,
    guarded: bool,
    hidden: bool,
    charts: Vec<i64>,
}
type Book = BTreeMap<i64, Leaf>;

/// What Google tells about a spreadsheet.
fn about(book: &Book) -> serde_json::Value {
    let sheets: Vec<_> = book.iter().map(|(id, leaf)| serde_json::json!({
        "properties": {"sheetId": id, "title": leaf.name},
        "tables": leaf.tables.iter().map(|t| serde_json::json!({"tableId": t})).collect::<Vec<_>>(),
        "charts": leaf.charts.iter().map(|id| serde_json::json!({"chartId": id})).collect::<Vec<_>>(),
        "protectedRanges": if leaf.guarded { vec![serde_json::json!({"description": "Character Sheets fills in this tab. Changes made by hand are lost with the next update."})] } else { vec![] },
    })).collect();
    serde_json::json!({"properties": {"locale": "en_US"}, "sheets": sheets})
}

/// Applies an update the way Google does: all of it, or a reason why not. Knows the
/// rules that this app's requests could break.
fn update(book: &mut Book, sent: &[serde_json::Value]) -> Result<(), String> {
    let mut next = book.clone();
    for (at, request) in sent.iter().enumerate() {
        let (kind, body) = request.as_object().unwrap().iter().next().unwrap();
        let wrong = |why: String| Err(format!("Invalid requests[{at}].{kind}: {why}"));
        if kind == "deleteTable" {
            let id = body["tableId"].as_str().unwrap();
            if !next.values().any(|leaf| leaf.tables.iter().any(|t| t == id)) {
                return wrong("no such table".into());
            }
            next.values_mut().for_each(|leaf| leaf.tables.retain(|t| t != id));
            continue;
        }
        if kind == "deleteEmbeddedObject" {
            let Some(leaf) = next.values_mut().find(|leaf| leaf.charts.iter().any(|id| *id == body["objectId"])) else { return wrong("no such chart".into()) };
            leaf.charts.retain(|id| *id != body["objectId"]);
            continue;
        }
        if kind == "addChart" {
            let (id, spec) = (body["chart"]["chartId"].as_i64().unwrap(), &body["chart"]["spec"]["basicChart"]);
            if next.values().any(|leaf| leaf.charts.contains(&id)) {
                return wrong("a chart with that number already exists".into());
            }
            let sources: Vec<_> = spec["domains"].as_array().unwrap().iter().map(|d| &d["domain"]).chain(spec["series"].as_array().unwrap().iter().map(|s| &s["series"])).map(|s| &s["sourceRange"]["sources"][0]).collect();
            for source in &sources {
                let Some(leaf) = next.get(&source["sheetId"].as_i64().unwrap()) else { return wrong("numbers from a tab that isn't there".into()) };
                let number = |key: &str| source[key].as_i64().unwrap();
                if number("endRowIndex") > leaf.rows || number("endColumnIndex") > leaf.columns || number("endRowIndex") - number("startRowIndex") != 1 || number("endColumnIndex") != sources[0]["endColumnIndex"] {
                    return wrong(format!("numbers outside the grid: {source}"));
                }
            }
            let anchor = &body["chart"]["position"]["overlayPosition"]["anchorCell"];
            let Some(leaf) = next.get_mut(&anchor["sheetId"].as_i64().unwrap()) else { return wrong("no such tab".into()) };
            if anchor["rowIndex"].as_i64().unwrap() >= leaf.rows || anchor["columnIndex"].as_i64().unwrap() >= leaf.columns {
                return wrong("placed outside the grid".into());
            }
            leaf.charts.push(id);
            continue;
        }
        if kind == "clearBasicFilter" {
            next.get_mut(&body["sheetId"].as_i64().unwrap()).unwrap().filter = false;
            continue;
        }
        if kind == "addProtectedRange" {
            assert_eq!(body["protectedRange"]["warningOnly"], true, "nobody is locked out");
            let Some(leaf) = next.get_mut(&body["protectedRange"]["range"]["sheetId"].as_i64().unwrap()) else { return wrong("no such tab".into()) };
            assert!(!std::mem::replace(&mut leaf.guarded, true), "once is enough");
            continue;
        }
        if kind == "updateSheetProperties" && body["fields"] == "hidden" {
            next.get_mut(&body["properties"]["sheetId"].as_i64().unwrap()).unwrap().hidden = false;
            continue;
        }
        if kind == "addSheet" || kind == "updateSheetProperties" {
            let look = &body["properties"];
            let id = look["sheetId"].as_i64().unwrap();
            let grid = &look["gridProperties"];
            let (rows, columns) = (grid["rowCount"].as_i64().unwrap_or(1000), grid["columnCount"].as_i64().unwrap_or(26));
            // What isn't in the list of fields stays as it was.
            let before = next.get(&id).map_or((0, 0), |leaf| leaf.frozen);
            let frozen = |key: &str, before: i64| if kind == "addSheet" || body["fields"].as_str().unwrap().contains(key) { grid[key].as_i64().unwrap_or(0) } else { before };
            let still = (frozen("frozenRowCount", before.0), frozen("frozenColumnCount", before.1));
            if rows <= still.0 || columns <= still.1 {
                return wrong("everything is frozen".into());
            }
            if kind == "addSheet" {
                let title = look["title"].as_str().unwrap_or_default();
                if title.is_empty() || next.contains_key(&id) || look["index"].as_i64().unwrap_or(0) > next.len() as i64 {
                    return wrong("no name, a taken id or a place past the end".into());
                }
                if next.values().any(|leaf| leaf.name.to_lowercase() == title.to_lowercase()) {
                    return wrong(format!("A sheet with the name \"{title}\" already exists. Please enter another name."));
                }
                next.insert(id, Leaf { name: title.into(), rows, columns, frozen: still, ..Default::default() });
            } else {
                assert!(!body["fields"].as_str().unwrap().contains("title"), "a name someone gave a tab stays");
                let Some(tab) = next.get_mut(&id) else { return wrong(format!("No grid with id: {id}")) };
                if tab.merged.iter().any(|m| m[1] > rows || m[3] > columns) {
                    return wrong("merged cells in the way".into());
                }
                (tab.rows, tab.columns, tab.frozen) = (rows, columns, still);
            }
            continue;
        }
        if kind == "deleteSheet" {
            if next.remove(&body["sheetId"].as_i64().unwrap()).is_none() || next.values().all(|leaf| leaf.hidden) {
                return wrong("nothing to delete, or nothing left".into());
            }
            continue;
        }
        let range = [&body["range"], &body["filter"]["range"], &body["dimensions"]].into_iter().find(|r| r.is_object()).unwrap();
        let id = range["sheetId"].as_i64().unwrap();
        let Some(leaf) = next.get_mut(&id) else { return wrong(format!("No grid with id: {id}")) };
        let (rows, columns) = (&leaf.rows, &leaf.columns);
        let inside = |start: &str, end: &str, most: i64| {
            let (start, end) = (range[start].as_i64().unwrap_or(0), range[end].as_i64().unwrap_or(most));
            (start < end && end <= most).then_some(start..end)
        };
        let most = if range["dimension"] == "COLUMNS" { *columns } else { *rows };
        let (Some(down), Some(across), Some(_)) = (inside("startRowIndex", "endRowIndex", *rows), inside("startColumnIndex", "endColumnIndex", *columns), inside("startIndex", "endIndex", most)) else {
            return wrong(format!("range outside the grid: {range}"));
        };
        if kind == "mergeCells" {
            if leaf.filter || !leaf.tables.is_empty() {
                return wrong("merging inside a filter or table".into());
            }
            if leaf.merged.iter().any(|m| down.start < m[1] && m[0] < down.end && across.start < m[3] && m[2] < across.end) {
                return wrong("cells merged twice".into());
            }
            leaf.merged.push([down.start, down.end, across.start, across.end]);
            continue;
        }
        if kind == "unmergeCells" {
            leaf.merged.clear();
            continue;
        }
        if kind == "setBasicFilter" {
            if !leaf.tables.is_empty() || leaf.merged.iter().any(|m| m[1] - m[0] > 1) {
                return wrong("a table or merged cells under a filter".into());
            }
            leaf.filter = true;
            continue;
        }
        let cells = body["rows"].as_array().map(Vec::as_slice).unwrap_or_default();
        if cells.len() as i64 > *rows || cells.iter().any(|r| r["values"].as_array().unwrap().len() as i64 > *columns) {
            return wrong("more cells than the grid has".into());
        }
        for cell in cells.iter().flat_map(|r| r["values"].as_array().unwrap()) {
            let length = cell["userEnteredValue"]["stringValue"].as_str().unwrap_or_default().encode_utf16().count() as i64;
            let starts: Vec<i64> = cell["textFormatRuns"].as_array().into_iter().flatten().map(|r| r["startIndex"].as_i64().unwrap()).collect();
            if length > 50_000 || !starts.is_sorted_by(|a, b| a < b) || starts.iter().any(|at| *at >= length) {
                return wrong("text too long, or colored past its end".into());
            }
        }
    }
    *book = next;
    Ok(())
}

/// Gives a character a gold history, with its gold seen on `today`.
fn saved(c: &mut Character, today: i64, history: &[(i64, i64)]) {
    (c.history, c.gold_day) = (history.to_vec(), today);
    c.scanned.insert("history".into(), today * 86_400);
    c.unrecorded.retain(|p| p != "history");
}

/// Characters with something of every part.
fn all_parts() -> Data {
    let mut data = sample();
    for more in [TALENTS, LEGACY] {
        data.characters.extend(Data::from_lua(more.as_bytes()).unwrap().characters);
    }
    let mut progress = data.characters.last().unwrap().clone();
    progress.name = "Goals".into();
    progress.progress = vec![milestone("boss", "Barrow Deeps", "started", 4, 9), milestone("raid", "Onyxia's Lair", "ready", 16, 16), milestone("door", "Scholomance", "none", 0, 5)];
    progress.scanned.insert("progress".into(), 1_798_300_000);
    progress.unrecorded.retain(|p| p != "progress");
    data.characters.push(progress);
    for (at, c) in data.characters.iter_mut().enumerate() {
        saved(c, 20_800 + at as i64, &[(20_600 + at as i64 * 30, 5000), (20_770, 900 * at as i64), (20_795, 7000)]);
    }
    data
}

#[test]
fn no_two_tabs_share_a_name() {
    let data = all_parts();
    let (plain, pages) = (tabs(&data, &everything()), drawn(&data, &everything()));
    assert_eq!((plain.len(), pages.len()), (15, 9), "every tab there is");
    let mut names: Vec<String> = plain.iter().map(|t| t.title.to_lowercase()).chain(pages.iter().map(|c| c.title.to_lowercase())).collect();
    names.sort();
    assert!(names.windows(2).all(|two| two[0] != two[1]), "{names:?}");
}

#[test]
fn google_accepts_every_choice_of_parts() {
    let data = all_parts();
    let share = |parts: usize| {
        let mut share = serde_json::json!({"scope": "all"});
        for (at, part) in PARTS.iter().chain(&["gold"]).enumerate() {
            share[*part] = (parts >> at & 1 == 1).into();
        }
        serde_json::from_value::<Share>(share).unwrap()
    };
    let publish = |book: &mut Book, share: &Share| {
        update(book, &google::update(&about(book), &tabs(&data, share), &drawn(&data, share)))
    };
    let own = |title: &str| Leaf { name: title.into(), rows: 100, columns: 26, ..Default::default() };
    let everything = (1 << (PARTS.len() + 1)) - 1;
    // Each part alone, all but that one, and all: in a new sheet, again, and after other choices.
    let choices: Vec<usize> = (0..=PARTS.len()).flat_map(|at| [1 << at, everything ^ (1 << at)]).chain([0, everything]).collect();
    for from in &choices {
        let mut book = Book::from([(0, own("Notes"))]);
        for step in [from, from, &everything, from] {
            publish(&mut book, &share(*step)).unwrap();
        }
        let (plain, pages) = (tabs(&data, &share(*from)), drawn(&data, &share(*from)));
        assert_eq!(book.len(), 1 + plain.len() + pages.len());
    }
    // Tabs people made or renamed keep their names, and ours go around them.
    let mut book = Book::from([(0, own("progress")), (5, own("Talents list")), (71101, own("Gear"))]);
    publish(&mut book, &share(everything)).unwrap();
    assert_eq!((book[&0].name.as_str(), book[&71101].name.as_str()), ("progress", "Gear"));
    assert_eq!((book[&71105].name.as_str(), book[&71011].name.as_str(), book[&71002].name.as_str()), ("Progress (2)", "Talents list (2)", "Gear (2)"));
}

#[test]
fn a_new_sheet_starts_with_every_tab_once() {
    let data = all_parts();
    let (endpoints, log) = fake_google(|line, body| {
        if line.starts_with("POST /sheets HTTP") {
            let sheets: serde_json::Value = serde_json::from_str(body).unwrap();
            return (200, serde_json::json!({"spreadsheetId": "NEW", "sheets": sheets["sheets"]}).to_string());
        }
        working(line, body)
    });
    let mut google = Google::new(endpoints, Box::new(Memory(Arc::new(Mutex::new(Some("R".into()))))));
    let (plain, pages) = (tabs(&data, &everything()), drawn(&data, &everything()));
    google.publish(&client(), None, "All", &plain, &pages, &mut |_| ()).unwrap();
    let log = log.lock().unwrap();
    let body = |part: &str| serde_json::from_str::<serde_json::Value>(&log.iter().find(|(line, _)| line.contains(part)).unwrap().1).unwrap();
    let mut book = Book::new();
    for tab in body("POST /sheets HTTP")["sheets"].as_array().unwrap() {
        let title = tab["properties"]["title"].as_str().unwrap().to_string();
        assert!(book.values().all(|leaf| leaf.name != title), "{title} twice");
        book.insert(tab["properties"]["sheetId"].as_i64().unwrap(), Leaf { name: title, rows: 1000, columns: 26, ..Default::default() });
    }
    assert_eq!(book.len(), 24);
    update(&mut book, body("NEW:batchUpdate")["requests"].as_array().unwrap()).unwrap();
}

#[test]
fn figures_lose_the_empty_space_around_them() {
    // A tall figure off to one side of a wide, empty picture.
    let (width, height) = (160, 120);
    let mut rgba = vec![0; width * height * 4];
    for y in 20..100 {
        for x in 90..110 {
            rgba[(y * width + x) * 4..][..4].copy_from_slice(&[200, 100, 50, 255]);
        }
    }
    rgba[3] = 5;
    let whole = Figure { width, height, rgba };
    let read = Figure::from_png(&whole.png().unwrap()).unwrap();
    assert_eq!(read, whole);
    let cut = read.cropped().unwrap();
    assert_eq!((cut.width, cut.height), (20, 80));
    assert!(cut.rgba.chunks_exact(4).all(|p| p == [200, 100, 50, 255]));
    let stood = cut.standing_in(64, 64, 64);
    let at = |x: usize, y: usize| &stood.rgba[(y * 64 + x) * 4..][..4];
    assert_eq!((at(32, 0), at(32, 63), at(2, 63)[3], at(61, 63)[3]), (&[200, 100, 50, 255][..], &[200, 100, 50, 255][..], 0, 0));
    let tga = stood.tga();
    assert_eq!(tga.len(), 18 + 64 * 64 * 4);
    assert_eq!(&tga[18 + 32 * 4..][..4], [50, 100, 200, 255]);
    assert!(Figure { width: 2, height: 2, rgba: vec![0; 16] }.cropped().is_none());
    assert!(Figure::from_png(b"not a picture").is_err());

    assert_eq!(figure::file_name("https://render.worldofwarcraft.com/forever-us/character/1/138/394").as_deref(), Some("us-1-394"));
    assert_eq!(figure::file_name("https://render.worldofwarcraft.com/forever-us/character/138/../x"), None);
}

#[test]
fn the_game_only_gets_figures_that_go_with_shared_gear() {
    let mut data = sample();
    data.characters.truncate(1);
    data.characters[0].picture = Some("https://render.worldofwarcraft.com/forever-us/character/1/138/394".into());
    let (figures, none) = (BTreeSet::from(["us-1-394".to_string()]), BTreeSet::new());
    let lua = |sections: &[&'static str], figures: &BTreeSet<String>| {
        let source = handoff::Source { friend: Some("Jo"), account: None, account_id: None, data: &data, sections: Some(sections), live: false, figures };
        handoff::lua(&[source], &[], &data, 1)
    };
    assert!(lua(&["gear"], &figures).contains(r#"figure="us-1-394""#));
    assert!(!lua(&["bags"], &figures).contains("figure="));
    assert!(!lua(&["gear"], &none).contains("figure="));
}

#[test]
fn the_addon_is_installed_and_kept_whole() {
    use locate::{addon_state, keep_addon, AddonState, Kept};
    let root = std::env::temp_dir().join(format!("keep-addon-{}", std::process::id()));
    // There is no Interface folder yet, and another version of the game next to it.
    let game = root.join("_forever_");
    std::fs::create_dir_all(&game).unwrap();
    std::fs::create_dir_all(root.join("_retail_")).unwrap();
    let addon = Addon::built_in();
    let folder = game.join("Interface/AddOns/CharacterSheets");
    let running = game.join("running");
    let mut placed = false;

    // Missing: it goes in, also while the game runs, which only notices when it starts.
    std::fs::write(&running, "").unwrap();
    assert_eq!(keep_addon(&game, &addon, &mut placed), Ok(Kept::Installed));
    assert!(placed && addon_state(&game, &addon) == AddonState::Installed && !root.join("_retail_/Interface").exists());
    assert_eq!(keep_addon(&game, &addon, &mut placed), Ok(Kept::AsIs));

    // Half of it is gone: it's made whole, once the game is closed.
    let other = game.join("Interface/AddOns/Other/Other.toc");
    std::fs::create_dir_all(other.parent().unwrap()).unwrap();
    std::fs::write(&other, "someone else's").unwrap();
    for name in ["Core.lua", "CharacterSheets.toc"] {
        std::fs::remove_file(folder.join(name)).unwrap();
        assert_eq!(addon_state(&game, &addon), AddonState::Damaged);
        // Elsewhere a file called "running" stands for the game.
        if cfg!(not(windows)) {
            assert_eq!(keep_addon(&game, &addon, &mut placed), Ok(Kept::Waiting));
        }
        std::fs::remove_file(&running).unwrap();
        assert_eq!(keep_addon(&game, &addon, &mut placed), Ok(Kept::Installed));
        std::fs::write(folder.join("Data.lua"), "").unwrap();
        assert_eq!(keep_addon(&game, &addon, &mut placed), Ok(Kept::Installed), "an empty file counts as gone");
        std::fs::write(&running, "").unwrap();
    }
    std::fs::remove_file(&running).unwrap();

    // Someone changed a file: theirs stays, until there is a newer version.
    std::fs::write(folder.join("Data.lua"), "-- mine").unwrap();
    assert_eq!(keep_addon(&game, &addon, &mut placed), Ok(Kept::AsIs));
    let toc = std::fs::read_to_string(folder.join("CharacterSheets.toc")).unwrap();
    std::fs::write(folder.join("CharacterSheets.toc"), toc.replace(&addon.version, "0.0.1")).unwrap();
    assert_eq!(keep_addon(&game, &addon, &mut placed), Ok(Kept::Installed));

    // Taken out on purpose, with the app's own file left behind: it stays out.
    locate::write_shared(&game, "ns.shared=nil").unwrap();
    for name in addon.files.keys() {
        std::fs::remove_file(folder.join(name)).unwrap();
    }
    assert_eq!(addon_state(&game, &addon), AddonState::Missing);
    assert_eq!(keep_addon(&game, &addon, &mut placed), Ok(Kept::AsIs));
    locate::install_addon(&game, &addon).unwrap();
    assert_eq!(addon_state(&game, &addon), AddonState::Installed);
    assert_eq!(std::fs::read_to_string(other).unwrap(), "someone else's");

    // No place to write: it says so, and tries again next time.
    let blocked = root.join("blocked");
    std::fs::create_dir_all(blocked.join("Interface")).unwrap();
    std::fs::write(blocked.join("Interface/AddOns"), "a file").unwrap();
    let mut placed = false;
    assert!(keep_addon(&blocked, &addon, &mut placed).is_err() && !placed);
    std::fs::remove_dir_all(root).unwrap();
}

#[test]
fn an_update_goes_in_while_the_game_runs_when_a_reload_is_enough() {
    use locate::{addon_state, keep_addon, needs_close, next_step, AddonState, Kept, NextStep};
    let game = std::env::temp_dir().join(format!("reload-addon-{}", std::process::id()));
    let folder = game.join("Interface/AddOns/CharacterSheets");
    let mut addon = Addon::built_in();
    let mut placed = true;
    locate::install_addon(&game, &addon).unwrap();
    let old = addon.version.clone();
    let update = |addon: &mut Addon, version: &str| {
        for (name, content) in addon.files.iter_mut().filter(|(name, _)| ["Core.lua", "Minimap.lua", "CharacterSheets.toc"].contains(&name.as_str())) {
            *content = String::from_utf8(content.clone()).unwrap().replacen(&addon.version, version, 1).into_bytes();
            assert!(String::from_utf8_lossy(content).contains(version), "{name}");
        }
        addon.version = version.into();
    };
    let changed = |addon: &mut Addon| {
        let core = String::from_utf8(addon.files["Core.lua"].clone()).unwrap();
        let core = core.replacen(&format!("ns.changed = \"{}\"", addon.changed()), &format!("ns.changed = \"{}\"", addon.version), 1);
        addon.files.insert("Core.lua".into(), core.into_bytes());
        assert_eq!(addon.changed(), addon.version);
    };
    std::fs::write(game.join("running"), "").unwrap();
    update(&mut addon, "90.0.0");
    changed(&mut addon);
    assert!(!needs_close(&game, &addon));
    // The newest saved file still comes from the old version.
    let went_in = |file: &str| std::fs::metadata(folder.join(file)).unwrap().modified().unwrap();
    let kept = keep_addon(&game, &addon, &mut placed);
    assert_eq!(kept, Ok(if cfg!(windows) { Kept::Installed } else { Kept::NeedsReload }));
    assert_eq!(addon_state(&game, &addon), AddonState::Installed);
    assert!(std::fs::read_dir(&folder).unwrap().flatten().all(|f| !f.file_name().to_string_lossy().ends_with(".new")));
    let (before, after) = (went_in("CharacterSheets.toc") - Duration::from_secs(5), went_in("CharacterSheets.toc") + Duration::from_secs(5));
    assert_eq!(next_step(&game, Some(&old), Some(before)), Some(NextStep::Load));
    assert_eq!(next_step(&game, Some(&old), Some(after)), Some(NextStep::Save));
    assert_eq!(next_step(&game, Some("90.0.0"), Some(after)), None);
    assert_eq!(next_step(&game, None, None), None, "nobody played yet");

    // The next version of everything, with nothing new in the addon.
    update(&mut addon, "90.0.1");
    assert_eq!((addon.version.as_str(), addon.changed().as_str()), ("90.0.1", "90.0.0"));
    assert_eq!(keep_addon(&game, &addon, &mut placed), Ok(Kept::Renumbered));
    assert_eq!((locate::addon_version(&game).as_deref(), addon_state(&game, &addon)), (Some("90.0.1"), AddonState::Installed));
    assert_eq!(next_step(&game, Some("90.0.0"), Some(before)), None, "nothing to load");
    assert_eq!(next_step(&game, Some(&old), Some(before)), Some(NextStep::Load), "but the one before still counts");
    // Someone who skipped the one that did change something.
    locate::install_addon(&game, &addon).unwrap();
    std::fs::write(folder.join("Core.lua"), String::from_utf8(addon.files["Core.lua"].clone()).unwrap().replace("90.0.", "80.0.")).unwrap();
    std::fs::write(folder.join("CharacterSheets.toc"), String::from_utf8(addon.files["CharacterSheets.toc"].clone()).unwrap().replace("90.0.1", "80.0.1")).unwrap();
    assert_eq!(keep_addon(&game, &addon, &mut placed), Ok(if cfg!(windows) { Kept::Installed } else { Kept::NeedsReload }));

    // Files the game only finds when it starts.
    let picture = addon.files.keys().find(|n| n.ends_with(".tga")).unwrap().clone();
    let toc = String::from_utf8(addon.files["CharacterSheets.toc"].clone()).unwrap();
    for (name, content) in [(picture.as_str(), b"another".to_vec()), ("New.lua", b"-- new".to_vec()), ("CharacterSheets.toc", (toc + "\nNew.lua\n").into_bytes())] {
        let same = addon.files.insert(name.into(), content);
        assert!(needs_close(&game, &addon), "{name}");
        match same {
            Some(same) => addon.files.insert(name.into(), same),
            None => addon.files.remove(name),
        };
    }
    addon.files.insert("Read me.txt".into(), b"other words".to_vec());
    assert!(!needs_close(&game, &addon));
    std::fs::remove_dir_all(game).unwrap();
}

/// A /reload can happen at any point of the change. The addon tells by its first and
/// last file whether it got a mix.
#[test]
fn a_reload_during_an_update_never_goes_unnoticed() {
    let addon = Addon::built_in();
    let order = addon.replace_order();
    assert_eq!(order.last().unwrap().as_str(), "CharacterSheets.toc");
    let toc = String::from_utf8(addon.files["CharacterSheets.toc"].clone()).unwrap();
    let loads: Vec<&str> = toc.lines().map(str::trim).filter(|l| l.ends_with(".lua") && *l != "Shared.lua").collect();
    assert_eq!((loads[0], *loads.last().unwrap()), ("Core.lua", "Minimap.lua"));
    let says = |file: &str, text: &str| String::from_utf8_lossy(&addon.files[file]).contains(&format!("{text} = \"{}\"", addon.version));
    assert!(says("Core.lua", "ns.version") && says("Minimap.lua", "ns.lastFile"));
    let at: Vec<usize> = loads.iter().map(|f| order.iter().position(|o| o == f).unwrap()).collect();
    // The game reads file after file. Between two of them, any number is replaced.
    let mut states: std::collections::BTreeSet<(usize, bool, bool, bool)> = [(0, false, false, false)].into();
    for (n, place) in at.iter().enumerate() {
        let mut next = std::collections::BTreeSet::new();
        for (done, first, old, new) in states {
            for done in done..=order.len() {
                let is_new = *place < done;
                next.insert((done, if n == 0 { is_new } else { first }, old || !is_new, new || is_new));
                if n + 1 == at.len() {
                    let first = if n == 0 { is_new } else { first };
                    let mixed = (old || !is_new) && (new || is_new);
                    assert!(!mixed || first != is_new, "a mix that looks whole");
                }
            }
        }
        states = next;
    }
}

#[test]
fn a_newer_addon_is_left_alone() {
    let game = std::env::temp_dir().join(format!("newer-addon-{}", std::process::id()));
    let mut addon = Addon::built_in();
    locate::install_addon(&game, &addon).unwrap();
    let real = std::mem::replace(&mut addon.version, "0.0.1".into());
    addon.files.insert("Core.lua".into(), b"old".to_vec());
    assert_eq!(locate::addon_version(&game).as_ref(), Some(&real));
    assert_eq!(locate::addon_state(&game, &addon), locate::AddonState::Newer);
    assert!(locate::install_addon(&game, &addon).is_err());
    assert_eq!(locate::addon_state(&game, &Addon::built_in()), locate::AddonState::Installed);
    std::fs::remove_dir_all(game).unwrap();
    assert!(is_newer("0.10.0", "0.9.9") && !is_newer("0.9.0", "0.9.0") && !is_newer("oops", "0.1.0"));
}

#[test]
fn a_sheet_from_a_newer_app_is_read_and_recognized() {
    let mut sheet = as_sheet(&sample(), &everything());
    let id = "a".repeat(30);
    assert!(!friends::read(&id, &sheet).unwrap().newer);
    let tab = sheet.tabs.get_mut(&71007).unwrap();
    let column = tab[0].iter().position(|h| h == "Sheet version").unwrap();
    tab[0].push("Something new".into());
    tab[1][column] = 9999.into();
    let read = friends::read(&id, &sheet).unwrap();
    assert!(read.newer && read.data.characters.len() == 4);
}

#[test]
fn choices_of_a_newer_app_survive() {
    let text = r#"{"name":"A","gear":true,"laterChoice":{"x":1}}"#;
    let share: Share = serde_json::from_str(text).unwrap();
    assert_eq!(serde_json::to_value(&share).unwrap()["laterChoice"]["x"], 1);
}

#[test]
fn primary_professions_come_first() {
    let mut data = sample();
    let known = |id, name: &str, recipes| Profession { id, name: name.into(), rank: 10, max_rank: 300, recipes };
    let mut all = vec![known(0, "Fishing", vec![]), known(333, "Tailoring", vec![5001]), known(185, "Kochkunst", vec![5002]), known(0, "Mining", vec![]), known(0, "First Aid", vec![])];
    sort_professions(&mut all);
    let order = ["Mining", "Tailoring", "First Aid", "Fishing", "Kochkunst"];
    assert_eq!(all.iter().map(|p| p.name.as_str()).collect::<Vec<_>>(), order);
    data.characters.truncate(1);
    data.characters[0].professions = all;
    let out = tabs(&data, &everything());
    let column = |title: &str| out.iter().find(|t| t.title == title).unwrap().rows.iter().map(|r| r[1].clone()).collect::<Vec<_>>();
    assert_eq!(column("Professions"), order.map(|name| Cell::Text(name.into())));
    assert_eq!(column("Recipes"), ["Tailoring", "Kochkunst"].map(|name| Cell::Text(name.into())));
    let read = friends::read(&"a".repeat(30), &as_sheet(&data, &everything())).unwrap();
    assert_eq!(read.data.characters[0].professions[..2].iter().map(|p| p.name.as_str()).collect::<Vec<_>>(), order[..2]);
}

/// Serves files by their path, like GitHub does.
fn site(files: BTreeMap<String, Vec<u8>>) -> String {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let base = format!("http://{}", listener.local_addr().unwrap());
    std::thread::spawn(move || {
        for stream in listener.incoming() {
            let mut stream = stream.unwrap();
            let mut raw = [0; 8192];
            let n = stream.read(&mut raw).unwrap();
            let path = String::from_utf8_lossy(&raw[..n]).split(' ').nth(1).unwrap().to_string();
            let (status, body) = files.get(&path).map_or((404, &[][..]), |b| (200, b));
            write!(stream, "HTTP/1.1 {status} X\r\nContent-Length: {}\r\nConnection: close\r\n\r\n", body.len()).unwrap();
            stream.write_all(body).unwrap();
        }
    });
    base
}

#[derive(Default)]
struct Releases {
    list: Vec<serde_json::Value>,
    files: BTreeMap<String, Vec<u8>>,
}

impl Releases {
    fn add(&mut self, tag: &str, file: &str, content: &[u8]) {
        self.files.insert(format!("/{REPO}/releases/download/{tag}/{file}"), content.to_vec());
        let digest = format!("sha256:{}", updates::sha256(content));
        self.list.push(serde_json::json!({"tag_name": tag, "assets": [{"name": file, "size": content.len(), "digest": digest}]}));
    }
    fn open(mut self) -> Updates {
        self.files.insert(format!("/repos/{REPO}/releases?per_page=100"), serde_json::to_vec(&self.list).unwrap());
        let base = site(self.files);
        Updates::at(&base, &base)
    }
}

#[test]
fn finds_the_newest_release_of_each_part() {
    let mut all = Releases::default();
    all.add("addon-v0.9.0", "addon.json", b"nine");
    all.add("addon-v0.10.0", "addon.json", b"ten");
    all.add("app-v0.9.5", updates::APP_FILE, b"app");
    all.add("app-v0.9.9", "something-else.exe", b"odd");
    all.list.push(serde_json::json!({"tag_name": "sheet-v7", "assets": []}));
    for hidden in ["draft", "prerelease"] {
        all.add("app-v9.0.0", updates::APP_FILE, b"early");
        all.list.last_mut().unwrap()[hidden] = true.into();
    }
    let updates = all.open();
    let found = updates.newest(&[("addon", "0.9.0"), ("app", "0.9.5")]).unwrap();
    assert_eq!(found.iter().map(|m| (m.part.as_str(), m.version.as_str())).collect::<Vec<_>>(), [("addon", "0.10.0")]);
    assert_eq!(updates.download(&found[0]).unwrap(), b"ten");
    assert!(updates.newest(&[("addon", "0.11.0"), ("app", "1.0.0")]).unwrap().is_empty(), "never an older version");
    let nowhere = site(BTreeMap::new());
    assert!(Updates::at(&nowhere, &nowhere).newest(&[("app", "0.1.0")]).unwrap().is_empty(), "no releases yet");
}

#[test]
fn refuses_downloads_that_do_not_match() {
    let refused = |change: &dyn Fn(&mut Releases)| {
        let mut all = Releases::default();
        all.add("app-v2.0.0", updates::APP_FILE, b"new");
        change(&mut all);
        let updates = all.open();
        match &updates.newest(&[("app", "1.0.0")]).unwrap()[..] {
            [new] => updates.download(new).is_err(),
            _ => true,
        }
    };
    let file = format!("/{REPO}/releases/download/app-v2.0.0/{}", updates::APP_FILE);
    assert!(!refused(&|_| {}));
    for other in ["bad", "longer", ""] {
        assert!(refused(&|all| drop(all.files.insert(file.clone(), other.into()))), "{other}");
    }
    assert!(refused(&|all| drop(all.files.remove(&file))));
    assert!(refused(&|all| all.list[0]["assets"][0]["digest"] = serde_json::Value::Null), "nothing to check it against");
}

#[test]
fn the_addon_survives_packing_and_odd_names_are_refused() {
    let addon = Addon::built_in();
    let back = Addon::from_package(&addon.package()).unwrap();
    assert!(back.version == addon.version && back.files == addon.files && back.schema == 1);
    for bad in ["../x.lua", "a/b/c.lua", "/x", "C:x", "a\\b", ".hidden", "Media/..", "x."] {
        let mut odd = Addon::built_in();
        odd.files.insert(bad.into(), Vec::new());
        assert!(Addon::from_package(&odd.package()).is_err(), "{bad}");
    }
}

/// Uses small scripts as programs, so it only runs where those work.
#[cfg(unix)]
#[test]
fn a_new_program_takes_the_place_of_the_old_one() {
    let folder = std::env::temp_dir().join(format!("program-{}", std::process::id()));
    std::fs::create_dir_all(&folder).unwrap();
    let program = folder.join(updates::APP_FILE);
    let version = |text: &str| format!("#!/bin/sh\necho {text}\n").into_bytes();
    std::fs::write(&program, version("1.0.0")).unwrap();
    std::fs::set_permissions(&program, std::os::unix::fs::PermissionsExt::from_mode(0o755)).unwrap();
    for broken in [&b"not a program"[..], b"#!/bin/sh\nexit 1\n", &version("3.0.0")] {
        assert!(updates::replace_program(&program, broken, "2.0.0").is_err());
        assert_eq!(std::fs::read(&program).unwrap(), version("1.0.0"), "the old one stays");
    }
    updates::replace_program(&program, &version("2.0.0"), "2.0.0").unwrap();
    updates::replace_program(&program, &version("2.1.0"), "2.1.0").unwrap();
    assert_eq!(std::fs::read(&program).unwrap(), version("2.1.0"));
    updates::tidy(&program);
    assert_eq!(std::fs::read_dir(&folder).unwrap().count(), 1);
    std::fs::remove_dir_all(folder).unwrap();
}

fn milestone(group: &str, name: &str, state: &str, step: i64, steps: i64) -> sheets_core::model::Milestone {
    sheets_core::model::Milestone { group: group.into(), name: name.into(), state: state.into(), step, steps, key: "Details".into(), ..Default::default() }
}

#[test]
fn progress_goes_through_a_sheet() {
    let mut data = sample();
    let mut raid = milestone("boss", "Barrow Deeps", "started", 4, 9);
    (raid.week, raid.reset) = (Some(2), Some(1_798_390_800));
    let deed = |name: &str, state: &str| sheets_core::model::Deed::new(name, Some(state));
    raid.parts = vec![deed("First", "done"), deed("Second", "missing")];
    let mut key = milestone("raid", "Onyxia's Lair", "ready", 16, 16);
    (key.icon, key.bank) = (Some(133), true);
    let mut door = milestone("door", "Scholomance", "started", 1, 5);
    (door.one, door.note) = (true, Some("Next is “Barov”".into()));
    let mut quests = milestone("dungeon", "Scholomance", "started", 1, 4);
    // Some quests have commas in their names, and some share one.
    quests.parts = vec![deed("Doctor Theolen Krastinov, the Butcher", "done"), deed("Storm, Earth, and Fire", "active"), deed("The Lich, Ras Frostwhisper", "missing"), deed("The Lich, Ras Frostwhisper", "missing"), deed("Barov Family Fortune", "skipped")];
    data.characters[0].progress = vec![raid.clone(), key.clone(), door.clone(), milestone("class", "Epic mount", "none", 0, 0), quests.clone()];
    data.characters.iter_mut().for_each(|c| { c.scanned.insert("progress".into(), 1_798_300_000); c.unrecorded.retain(|p| p != "progress"); });
    let shared = friends::read("S", &as_sheet(&data, &everything())).unwrap();
    // What wasn't started isn't in a sheet, and neither is where a key lies.
    key.bank = false;
    let read = &shared.data.characters.iter().find(|c| c.full_name() == data.characters[0].full_name()).unwrap().progress;
    assert_eq!(format!("{read:?}"), format!("{:?}", [raid, key, door, quests]));
    // The addon gets the same names.
    let source = handoff::Source { friend: Some("Jo"), account: None, account_id: None, data: &shared.data, sections: Some(&shared.sections), live: false, figures: &Default::default() };
    let lua = handoff::lua(&[source], &[], &data, 1);
    assert!(lua.contains(r#"{name="Storm, Earth, and Fire",state="active",}"#) && lua.contains(r#"{name="The Lich, Ras Frostwhisper",}"#) && lua.contains(r#"{name="Barov Family Fortune",state="skipped",}"#), "{lua}");
    let page = format!("{:?}", drawn(&data, &everything()));
    assert!(page.contains("Missing: The Lich, Ras Frostwhisper; The Lich") && !page.contains("Barov Family Fortune"));
    assert!(page.contains("Raid progress") && page.contains("Dungeon quests") && page.contains("2 in the week until 2026-12-27 17:00 UTC"));
    // It stays out unless it was chosen, and the sheet says so.
    let without = as_sheet(&data, &Share { progress: false, ..everything() });
    let text = serde_json::to_string(&without.tabs).unwrap();
    assert!(!text.contains("Barrow Deeps") && !format!("{:?}", drawn(&data, &Share { progress: false, ..everything() })).contains("Barrow Deeps"));
    let shared = friends::read("S", &without).unwrap();
    assert!(!shared.sections.contains(&"progress") && shared.data.characters.iter().all(|c| c.progress.is_empty()));
    // Nobody shares it before choosing to.
    assert!(!serde_json::from_str::<Share>(r#"{"scope":"all","gear":true}"#).unwrap().progress);
}

const LEGACY: &str = r#"CharacterSheetsDB = { ["schema"] = 1,
["legacyTrees"] = { { ["id"] = 1188, ["name"] = "Adventure", ["spent"] = 0, ["talents"] = { { ["id"] = 4, ["name"] = "Well Rested", ["rank"] = 0, ["max"] = 5 }, { ["id"] = 5, ["name"] = "High Alert", ["rank"] = 0, ["max"] = 2 } } } },
["challenges"] = { [101] = { ["name"] = "First Frost", ["category"] = "Mage", ["group"] = "Classes", ["order"] = 2, ["points"] = 1, ["about"] = "Freeze it.", ["needs"] = { { ["name"] = "Freeze a boar", ["most"] = 40 } } }, [102] = { ["name"] = "Cold Hands", ["category"] = "Mage", ["order"] = 1, ["points"] = 2 }, [103] = { ["name"] = "Deep Winter", ["category"] = "Mage", ["order"] = 3 } },
["characters"] = {
["Player-1-0A"] = { ["name"] = "Mira", ["surname"] = "Vale", ["level"] = 60, ["scanned"] = { ["legacy"] = 1798300000, ["challenges"] = 1798300000 },
  ["legacy"] = { { ["id"] = 1188, ["name"] = "Adventure", ["spent"] = 3, ["talents"] = { { ["id"] = 4, ["entry"] = 9, ["name"] = "Well Rested", ["icon"] = 77, ["rank"] = 3, ["max"] = 5, ["x"] = 600, ["y"] = 1200, ["about"] = "Rests |cffffffffwell|r." } } } },
  ["challenges"] = { ["points"] = 7741, ["most"] = 7765, ["done"] = { { ["id"] = 101, ["mine"] = true, ["day"] = 20455 }, { ["id"] = 102, ["day"] = 20456 }, { ["id"] = 999 } } },
  ["challengeSteps"] = { [103] = { [2] = 4321 } } },
["Player-1-0B"] = { ["name"] = "Pip", ["surname"] = "Lark", ["level"] = 9 } } }"#;

#[test]
fn legacy_goes_through_a_sheet() {
    let data = Data::from_lua(LEGACY.as_bytes()).unwrap();
    assert_eq!((data.legacy[0].talents.len(), data.challenges.len()), (2, 3));
    let mira = |data: &Data| data.characters.iter().find(|c| c.name == "Mira").unwrap().clone();
    let own = mira(&data);
    assert_eq!(own.legacy[0].talents[0].about.as_deref(), Some("Rests well."));
    // In the game's order, and only what is known by name.
    assert_eq!(own.challenges.done.iter().map(|d| (d.name.as_str(), d.mine)).collect::<Vec<_>>(), [("Cold Hands", false), ("First Frost", true)]);
    let shared = friends::read("S", &as_sheet(&data, &everything())).unwrap();
    let read = mira(&shared.data);
    assert_eq!(read.legacy, own.legacy);
    assert_eq!((read.challenges.points, read.challenges.most, read.challenges.done.len()), (7741, Some(7765), 2));
    assert_eq!((read.challenges.done[1].name.as_str(), read.challenges.done[1].mine, read.challenges.done[1].points, read.challenges.done[1].about.as_deref()), ("First Frost", true, 1, Some("Freeze it.")));
    assert_eq!((read.challenges.done[1].group.as_deref(), read.challenges.done[1].day, read.challenges.done[0].group.as_deref()), (Some("Classes"), Some(20455), None));
    // What it asks for is known from the game, and how far the owner is stays with the owner.
    assert_eq!((own.challenges.done[1].needs[0].name.as_str(), own.challenges.done[1].needs[0].most, own.challenge_steps[&103][&2]), ("Freeze a boar", Some(40), 4321));
    assert_eq!((own.challenges.done[0].day, read.challenges.done[0].day, read.challenge_steps.len()), (None, None, 0));
    assert!(!serde_json::to_string(&as_sheet(&data, &everything()).tabs).unwrap().contains("4321"));
    let pip = shared.data.characters.iter().find(|c| c.name == "Pip").unwrap();
    assert!(!pip.recorded("legacy") && !pip.recorded("challenges"));
    let source = handoff::Source { friend: Some("Jo"), account: None, account_id: None, data: &shared.data, sections: Some(&shared.sections), live: false, figures: &Default::default() };
    let lua = handoff::lua(&[source], &[], &data, 1);
    assert!(lua.contains(r#"legacy={{id=1188,name="Adventure",spent=3,talents={{id=4,name="Well Rested",icon=77,rank=3,max=5,x=600,y=1200,about="Rests well.",},},},}"#), "{lua}");
    assert!(lua.contains(r#"challenges={points=7741,most=7765,done={"#) && lua.contains(r#"group="Classes""#) && lua.contains("mine=true,day=20455") && !lua.contains("4321"), "{lua}");
    let page = format!("{:?}", drawn(&data, &everything()));
    assert!(page.contains("3 points spent") && page.contains("7741 of 7765 earned by the whole account") && page.contains("1 finished by another character") && page.contains("2026-01-02"));
}

#[test]
fn an_account_that_was_not_played_since_does_not_hide_the_groups() {
    let new = Data::from_lua(LEGACY.as_bytes()).unwrap();
    // The same list from an addon before 0.27, on another account and seen later.
    let old = LEGACY.replace(r#"["group"] = "Classes", "#, "").replace(r#", ["needs"] = { { ["name"] = "Freeze a boar", ["most"] = 40 } }"#, "")
        .replace("Player-1", "Player-2").replace(r#"["challenges"] = 1798300000"#, r#"["challenges"] = 1798390000"#);
    let old = Data::from_lua(old.as_bytes()).unwrap();
    assert!(old.challenges.len() == new.challenges.len() && old.challenges.values().all(|one| one.group.is_none() && one.needs.is_empty()));
    for (first, second) in [(&new, &old), (&old, &new)] {
        let mut both = first.clone();
        both.merge(second.clone());
        assert_eq!(both.challenges, new.challenges);
        let groups: Vec<_> = both.characters.iter().flat_map(|c| &c.challenges.done).filter(|d| d.id == 101).map(|d| (d.group.as_deref(), d.needs.len())).collect();
        assert_eq!(groups, [(Some("Classes"), 1); 2]);
    }
}

#[test]
fn talents_alone_say_nothing_about_the_whole_account() {
    let data = Data::from_lua(LEGACY.as_bytes()).unwrap();
    let share = Share { challenges: false, ..everything() };
    let sheet = as_sheet(&data, &share);
    let text = serde_json::to_string(&sheet.tabs).unwrap() + &format!("{:?}", drawn(&data, &share));
    assert!(text.contains("Well Rested"));
    for word in ["Cold Hands", "First Frost", "7741", "7765", "whole account", "Another character"] {
        assert!(!text.contains(word), "{word}");
    }
    let shared = friends::read("S", &sheet).unwrap();
    assert!(shared.sections.contains(&"legacy") && !shared.sections.contains(&"challenges"));
    assert!(shared.data.characters.iter().all(|c| c.challenges == Default::default()));
    // The points of a tree without the trees themselves would be as much of a hint.
    let only = as_sheet(&data, &Share { legacy: false, ..everything() });
    assert!(!serde_json::to_string(&only.tabs).unwrap().contains("Well Rested"));
    // Nobody shares either before choosing to.
    let old = serde_json::from_str::<Share>(r#"{"scope":"all","gear":true,"progress":true}"#).unwrap();
    assert!(!old.legacy && !old.challenges);
}

const TALENTS: &str = r#"CharacterSheetsDB = { ["schema"] = 1,
["talentTrees"] = { ["WARRIOR"] = { { ["id"] = 11, ["name"] = "Arms", ["icon"] = 5, ["spent"] = 0, ["talents"] = { { ["id"] = 1, ["name"] = "Deflection", ["rank"] = 0, ["max"] = 5, ["to"] = { 2 } }, { ["id"] = 2, ["name"] = "Impale", ["rank"] = 0, ["max"] = 2 } } } } },
["characters"] = {
["Player-1-0A"] = { ["name"] = "Mira", ["surname"] = "Vale", ["level"] = 60, ["class"] = "Warrior", ["classFile"] = "WARRIOR", ["scanned"] = { ["talents"] = 1798300000, ["reputation"] = 1798300000 },
  ["talents"] = {
    { ["id"] = 11, ["name"] = "Arms", ["icon"] = 5, ["spent"] = 4, ["set"] = 1, ["talents"] = { { ["id"] = 1, ["entry"] = 9, ["name"] = "Deflection", ["icon"] = 77, ["rank"] = 4, ["max"] = 5, ["x"] = 600, ["y"] = 1200, ["about"] = "Parries." } } },
    { ["id"] = 11, ["name"] = "Arms", ["icon"] = 5, ["spent"] = 2, ["set"] = 2, ["active"] = true, ["talents"] = { { ["id"] = 2, ["entry"] = 8, ["name"] = "Impale", ["icon"] = 78, ["rank"] = 2, ["max"] = 2, ["x"] = 600, ["y"] = 600 } } } },
  ["reputation"] = { { ["id"] = 72, ["name"] = "Stormwind", ["group"] = "Alliance", ["standing"] = 6, ["label"] = "Honored", ["value"] = 4350, ["most"] = 12000 },
    { ["id"] = 47, ["name"] = "Ironforge", ["group"] = "Alliance", ["standing"] = 8, ["label"] = "Exalted", ["value"] = 0, ["most"] = 0 } } },
["Player-1-0B"] = { ["name"] = "Pip", ["surname"] = "Lark", ["level"] = 9 } } }"#;

#[test]
fn talents_and_reputation_go_through_a_sheet() {
    let data = Data::from_lua(TALENTS.as_bytes()).unwrap();
    assert_eq!(data.talents["WARRIOR"][0].talents.len(), 2);
    assert_eq!(data.talents["WARRIOR"][0].talents[0].to, [2]);
    let find = |data: &Data, name: &str| data.characters.iter().find(|c| c.name == name).unwrap().clone();
    let own = find(&data, "Mira");
    assert_eq!(own.talents.iter().map(|t| (t.set, t.active, t.spent)).collect::<Vec<_>>(), [(1, false, 4), (2, true, 2)]);
    let shared = friends::read("S", &as_sheet(&data, &everything())).unwrap();
    let read = find(&shared.data, "Mira");
    assert_eq!(read.reputation, own.reputation);
    let what = |c: &Character| {
        let mut all: Vec<_> = c.talents.iter().map(|t| (t.set, t.active, t.name.clone(), t.spent, t.talents.clone())).collect();
        all.sort_by_key(|t| t.0);
        all
    };
    assert_eq!(what(&read), what(&own));
    // Someone who wasn't recorded isn't someone without any.
    let pip = find(&shared.data, "Pip");
    assert!(!pip.recorded("talents") && !pip.recorded("reputation"));
    let source = handoff::Source { friend: Some("Jo"), account: None, account_id: None, data: &shared.data, sections: Some(&shared.sections), live: false, figures: &Default::default() };
    let lua = handoff::lua(&[source], &[], &data, 1);
    assert!(lua.contains("talents={{id=11,name=\"Arms\"") && lua.contains("reputation={{id=72,name=\"Stormwind\""), "{lua}");
    let page = format!("{:?}", drawn(&data, &everything()));
    assert!(page.contains("Impale") && page.contains("Not in use") && page.contains("4,350 / 12,000") && page.contains("Exalted"));
}

#[test]
fn talents_are_drawn_in_the_places_of_the_game() {
    use sheets_core::model::{Talent, TalentTree};
    use sheets_core::visual::Content;
    let mut data = Data::from_lua(TALENTS.as_bytes()).unwrap();
    let place = |id: i64, x, y, to: Vec<i64>| Talent { id, name: format!("Talent {id}"), icon: Some(id), max: 5, x, y, to, ..Default::default() };
    let shape = vec![place(1, 600, 1200, vec![]), place(2, 600, 600, vec![3]), place(3, 605, 1805, vec![]), place(4, 2400, 600, vec![]), place(5, 1200, 600, vec![])];
    data.talents.insert("WARRIOR".into(), vec![TalentTree { id: 11, name: "Arms".into(), talents: shape, ..Default::default() }]);
    let pages = drawn(&data, &everything());
    let page = pages.iter().find(|p| p.title == "Talents").unwrap();
    let with = |name: &str| page.spots.iter().filter(|s| s.note.as_deref().is_some_and(|n| n.starts_with(name))).collect::<Vec<_>>();
    let (first, second, far) = (with("Impale"), with("Talent 3"), with("Talent 4"));
    assert_eq!((first.len(), second.len(), far.len()), (1, 2, 2), "both sets have every place");
    assert_eq!(first[0].column, second[0].column, "a little off is the same column");
    assert_eq!(far[0].column, first[0].column + 6, "with a narrow one between them");
    assert!(second[0].row > first[0].row && matches!(second[0].content, Content::Text(_)), "no icon without points");
    assert!(second[0].note.as_ref().unwrap().contains("Needs Impale"));
    let arrows = page.spots.iter().filter(|s| matches!(&s.content, Content::Text(t) if t == "\u{25BC}")).count();
    assert_eq!(arrows, 2, "one in each set");
    // Two in one place, and two arrows over the same cells.
    let more = &mut data.talents.get_mut("WARRIOR").unwrap()[0].talents;
    more.extend([place(6, 610, 600, vec![]), place(7, 600, 3000, vec![])]);
    more[1].to.push(7);
    let mut taken = BTreeSet::new();
    for page in drawn(&data, &everything()).iter().filter(|p| p.title == "Talents") {
        assert!(page.spots.iter().filter(|s| s.content != Content::Fill).all(|s| (s.column..s.column + s.columns).all(|c| taken.insert((s.row, c)))));
    }
    // Without the shapes there are still the talents with points.
    data.talents.clear();
    assert!(format!("{:?}", drawn(&data, &everything())).contains("Impale"));
}

#[test]
fn talents_and_reputation_are_shared_one_by_one() {
    let data = Data::from_lua(TALENTS.as_bytes()).unwrap();
    for (share, there, gone) in [(Share { reputation: false, ..everything() }, "Impale", "Stormwind"), (Share { talents: false, ..everything() }, "Stormwind", "Impale")] {
        let sheet = as_sheet(&data, &share);
        let text = serde_json::to_string(&sheet.tabs).unwrap() + &format!("{:?}", drawn(&data, &share));
        assert!(text.contains(there) && !text.contains(gone));
        // Places without points come from this computer's own game and are never sent.
        assert!(!friends::read("S", &sheet).unwrap().data.talents.contains_key("WARRIOR"));
    }
    let old = serde_json::from_str::<Share>(r#"{"scope":"all","gear":true,"progress":true,"legacy":true}"#).unwrap();
    assert!(!old.talents && !old.reputation, "nobody shares either before choosing to");
}

#[test]
fn a_sheet_joins_the_same_friend_in_the_game() {
    use sheets_core::model::SheetFriend;
    let lua = br#"CharacterSheetsDB = { ["schema"] = 1, ["characters"] = {}, ["friends"] = { { ["added"] = "Pip Lark", ["parts"] = { "gear" },
        ["characters"] = { ["Player-1-0A"] = { ["name"] = "Pip", ["surname"] = "Lark", ["level"] = 12 }, ["Player-1-0B"] = { ["name"] = "Oona", ["surname"] = "Reed", ["level"] = 9 } } } } }"#;
    let friend = Data::from_lua(lua).unwrap().friends.remove(0);
    let sheet = |name: &str| Data { characters: vec![Character { name: name.into(), ..Default::default() }], ..Default::default() };
    let (same, other) = (sheet("oona reed"), sheet("Wren"));
    let one = |name, in_game, data| SheetFriend { name, in_game, data };
    assert_eq!(friend.sheet_name(&[one("Wren's", None, Some(&other)), one("Jo", None, Some(&same))]), Some("Jo"), "a character in both");
    assert_eq!(friend.sheet_name(&[one("Wren's", None, Some(&other)), one("Unread", None, None)]), None);
    // Chosen by hand it holds without a character in common, and after renaming.
    assert_eq!(friend.sheet_name(&[one("Jo", None, Some(&same)), one("My friend", Some("pip lark"), Some(&other))]), Some("My friend"));
}

#[test]
fn friends_in_the_game_have_pictures_when_they_share_gear() {
    let read = |parts: &str, private: &str| {
        let lua = format!(r#"CharacterSheetsDB = {{ ["schema"] = 1, ["characters"] = {{}}, ["friends"] = {{ {{ ["added"] = "Pip Lark", ["parts"] = {{ {parts} }},
            ["characters"] = {{ ["Player-1-018A"] = {{ ["name"] = "Pip", ["level"] = 12, ["region"] = "US", ["private"] = {{ {private} }} }} }} }} }} }}"#);
        Data::from_lua(lua.as_bytes()).unwrap().friends.remove(0)
    };
    let friend = read(r#""gear""#, "");
    assert!(friend.dressed().next().unwrap().picture.as_deref().unwrap().ends_with("/forever-us/character/1/138/394"));
    assert_eq!(read(r#""bags""#, "").dressed().count(), 0);
    assert_eq!(read(r#""gear""#, r#"["gear"] = true"#).dressed().count(), 0);
    let known = BTreeSet::from(["us-1-394".to_string()]);
    assert!(handoff::own_figures(friend.dressed(), &known).contains(r#"ns.shared.figures={["Player-1-018A"]="us-1-394",}"#));
    assert!(handoff::own_figures(friend.dressed(), &BTreeSet::new()).contains("figures={}"));
}

#[test]
fn a_newer_addon_is_only_a_reason_to_look() {
    let heard = |version: &str| {
        Data::from_lua(&format!(r#"CharacterSheetsDB = {{ ["schema"] = 1, ["characters"] = {{}}, ["update"] = {{ ["version"] = {version}, ["seenBy"] = "0.13.0" }} }}"#).as_bytes()).unwrap().heard_of
    };
    assert_eq!(heard(r#""0.14.0""#).as_deref(), Some("0.14.0"));
    assert_eq!([heard(r#""https://example.com""#), heard("nil"), heard("5")], [None, None, None]);
    assert_eq!(handoff::newest("0.14.0", false, true, None), "ns.shared.app={addon=\"0.14.0\",manual=false,close=true}\n");
    assert_eq!(handoff::newest("0.14.0", false, false, Some("0.13.0")), "ns.shared.app={addon=\"0.14.0\",manual=false,close=false,before=\"0.13.0\"}\n");
}

#[test]
fn empty_slots_are_not_items() {
    // How the game saves someone without a helmet, amulet and shoulders.
    let worn = r#"["gear"] = { nil, nil, nil, { ["id"] = 7146, ["count"] = 1, ["name"] = "Plain Shirt" }, [9] = { ["id"] = 7147, ["name"] = "Plain Cuffs" } },
        ["bags"] = { { ["size"] = 4, ["slots"] = { nil, { ["id"] = 2840, ["count"] = 3, ["name"] = "Copper Bar" } } } }"#;
    let person = format!(r#"["name"] = "Pip", ["level"] = 6, ["scanned"] = {{ ["gear"] = 1798300000 }}, {worn}"#);
    let lua = format!(r#"CharacterSheetsDB = {{ ["schema"] = 1, ["characters"] = {{ ["Player-1-018A"] = {{ {person} }} }},
        ["friends"] = {{ {{ ["added"] = "Pip Lark", ["parts"] = {{ "gear", "bags" }}, ["characters"] = {{ ["Player-1-018B"] = {{ {person} }} }} }} }} }}"#);
    let mut data = Data::from_lua(lua.as_bytes()).unwrap();
    for c in [&data.characters[0], &data.friends[0].data.characters[0]] {
        assert_eq!(c.gear.keys().copied().collect::<Vec<_>>(), [4, 9]);
        assert_eq!(c.bags[0].slots.keys().copied().collect::<Vec<_>>(), [2]);
    }
    assert!(!format!("{:?}{:?}", as_sheet(&data, &everything()).tabs, drawn(&data, &everything())).contains("Item 0"));
    // A sheet that an older app wrote can still have them.
    data.characters[0].gear.insert(1, Default::default());
    data.characters[0].bags[0].slots.insert(1, Default::default());
    let sheet = as_sheet(&data, &everything());
    assert!(serde_json::to_string(&sheet.tabs).unwrap().contains("Item 0"));
    let read = &friends::read("S", &sheet).unwrap().data.characters[0];
    assert_eq!((read.gear.keys().copied().collect::<Vec<_>>(), read.bags[0].slots.len()), (vec![4, 9], 1));
}

/// One account's file, where Pip's parts are given as (part, time).
fn pip(times: &[(&str, i64)], stack: i64, extra: &str) -> String {
    let times = times.iter().map(|(part, at)| format!(r#"["{part}"] = {at}, "#)).collect::<String>();
    let bags = |n: i64| format!(r#"{{ {{ ["size"] = 4, ["slots"] = {{ {{ ["id"] = 100, ["count"] = {n} }} }} }} }}"#);
    format!(
        r#"["name"] = "Pip", ["level"] = {stack}, ["money"] = {stack}, ["bags"] = {}, ["bank"] = {}, ["scanned"] = {{ {times} }}, ["times"] = {{ {times} }}, {extra}"#,
        bags(stack),
        bags(stack)
    )
}
fn file(account: &str, characters: &str, friends: &str) -> Data {
    let lua = format!(
        r#"CharacterSheetsDB = {{ ["schema"] = 1, ["items"] = {{ [100] = {{ ["name"] = "Copper Bar" }} }}, ["recipes"] = {{ [2657] = {{ ["name"] = "Smelt Copper", ["itemID"] = 2840, ["reagents"] = {{}} }} }},
        ["characters"] = {{ {characters} }}, ["friends"] = {{ {friends} }} }}"#
    );
    let mut data = Data::from_lua(lua.as_bytes()).unwrap();
    data.characters.iter_mut().for_each(|c| c.account = account.into());
    data
}

#[test]
fn the_newest_copy_of_each_part_wins_between_own_accounts() {
    let recipes = |id: i64| format!(r#"["professions"] = {{ {{ ["name"] = "Mining", ["rank"] = {id}, ["maxRank"] = 9999 }} }}, ["recipes"] = {{ {{ ["name"] = "Mining", ["known"] = {{ [{id}] = true }} }} }}"#);
    // Pip's own file is from before the last login, except for the bank.
    let own = pip(&[("character", 1000), ("bags", 1000), ("bank", 3000), ("professions", 1000), ("recipes", 1000)], 1, &recipes(2657));
    let live = pip(&[("info", 2000), ("gold", 2000), ("bags", 2000), ("bank", 2000), ("professions", 900), ("recipes", 2000)], 2, &recipes(77));
    let friend = |kind: &str, more: &str| {
        format!(
            r#"{{ ["added"] = "Pip", ["kind"] = "{kind}", ["theirKind"] = "{kind}", ["parts"] = {{ "gold", "bags", "bank", "professions", "recipes" }},
            ["recipes"] = {{ [77] = {{ ["name"] = "Smelt Copper", ["itemID"] = 2840 }} }}, ["characters"] = {{ ["Player-1-0B"] = {{ {live} }}, {more} }} }}"#
        )
    };
    let new = r#"["Player-1-0C"] = { ["name"] = "Newling", ["level"] = 3, ["times"] = { ["info"] = 2500 } }"#;
    let first = file("ONE", &format!(r#"["Player-1-0B"] = {{ {own} }}"#), "");
    let second = file("TWO", r#"["Player-1-0A"] = { ["name"] = "Mira", ["scanned"] = { ["character"] = 2600 } }"#, &friend("own", new));
    for order in [[&first, &second], [&second, &first]] {
        let all = Data::together(order);
        let c = all.characters.iter().find(|c| c.name == "Pip").unwrap();
        let count = |bags: &[sheets_core::model::Container]| bags[0].slots[&1].count;
        assert_eq!((c.account.as_str(), c.level, c.money, count(&c.bags), count(&c.bank)), ("ONE", 2, 2, 2, 1));
        assert_eq!((c.part_seen("bags"), c.part_seen("bank"), c.part_seen("gold")), (2000, 3000, 2000));
        // The rank here is newer, and the recipe has the number it has in this account.
        assert_eq!((c.professions.len(), c.professions[0].rank, &c.professions[0].recipes[..]), (1, 2657, &[2657][..]));
        // Made on that account since it last saved. Nothing that hasn't arrived is claimed.
        let newling = all.characters.iter().find(|c| c.name == "Newling").unwrap();
        assert!(newling.account == "ONE" && !newling.recorded("bags") && all.characters.len() == 3);
    }
    // A friend's word never changes an own character, and neither does a time in the future.
    for wrong in [friend("friend", new), friend("own", "").replace("2000", "99999999999")] {
        let all = Data::together([&first, &file("TWO", "", &wrong)]);
        assert_eq!((all.characters.len(), all.characters[0].money), (1, 1));
    }
    // An account that is turned off doesn't come back through the other one's copy.
    assert_eq!(Data::together([&second]).characters.iter().map(|c| c.name.as_str()).collect::<Vec<_>>(), ["Mira"]);
    // A sheet with only the first account is the same whatever the second one knows.
    let share = Share { scope: Scope::Accounts, accounts: vec!["ONE".into()], ..everything() };
    let files: BTreeMap<String, Data> = [("ONE".to_string(), first.clone()), ("TWO".to_string(), second.clone())].into();
    let only = share::data_for(&files, &Data::together([&first, &second]), &share);
    assert_eq!(tabs(&only, &share), tabs(&first, &share));
}

#[test]
fn sheets_say_how_old_each_part_is() {
    let mut data = file("ONE", &format!(r#"["Player-1-0B"] = {{ {} }}"#, pip(&[("character", 1_798_391_100), ("bags", 1_798_391_100), ("bank", 1_797_786_300)], 1, "")), "");
    let read = |data: &Data, share: &Share| friends::read("S", &as_sheet(data, share)).unwrap().data.characters[0].clone();
    let c = read(&data, &everything());
    assert_eq!((c.part_seen("bags"), c.part_seen("gold"), c.part_seen("bank")), (1_798_391_100, 1_798_391_100, 1_797_786_300));
    assert!(all_text(&data, &everything()).contains("recorded 2026-12-20"));
    // The time of something private isn't told.
    let quiet = Share { bank: false, ..everything() };
    assert!(!read(&data, &quiet).scanned.contains_key("bank") && !all_text(&data, &quiet).contains("2026-12-20"));
    data.characters[0].scanned.clear();
    read(&data, &everything());
}

#[test]
fn nothing_done_by_hand_stops_an_update() {
    let data = all_parts();
    let (plain, pages) = (tabs(&data, &everything()), drawn(&data, &everything()));
    let own = |title: &str| Leaf { name: title.into(), rows: 100, columns: 26, ..Default::default() };
    let mut clean = Book::from([(0, own("Notes"))]);
    let publish = |book: &mut Book| update(book, &google::update(&about(book), &plain, &pages));
    publish(&mut clean).unwrap();
    let before = clean.clone();
    publish(&mut clean).unwrap();
    assert_eq!(clean, before, "an update changes nothing about tabs that are fine");
    assert!(clean.iter().all(|(id, leaf)| leaf.guarded == (*id != 0)), "Google asks before someone edits our tabs, not theirs");

    type Hand = (&'static str, fn(&mut Leaf));
    let hands: [Hand; 10] = [
        ("rows and columns added", |l| (l.rows, l.columns) = (l.rows + 40, l.columns + 9)),
        ("rows and columns removed", |l| (l.rows, l.columns) = (2, 2)),
        ("cells merged", |l| l.merged = vec![[0, l.rows, 0, 2]]),
        ("frozen", |l| l.frozen = (l.rows - 1, l.columns - 1)),
        ("frozen after adding rows", |l| (l.rows, l.columns, l.frozen) = (3000, 200, (2500, 150))),
        ("filter added", |l| l.filter = true),
        ("filter removed", |l| l.filter = false),
        ("made a table", |l| (l.filter, l.merged, l.tables) = (false, vec![], vec![format!("table of {}", l.name)])),
        ("our charts taken away", |l| l.charts.clear()),
        ("hidden, protection removed", |l| (l.hidden, l.guarded) = (true, false)),
    ];
    let ours: Vec<i64> = before.keys().copied().filter(|id| *id != 0).collect();
    for (what, hand) in hands {
        // One tab at a time, and all at once.
        for changed in ours.iter().map(|id| vec![*id]).chain([ours.clone()]) {
            let mut book = before.clone();
            changed.iter().for_each(|id| hand(book.get_mut(id).unwrap()));
            publish(&mut book).unwrap_or_else(|e| panic!("{what} in {changed:?}: {e}"));
            // Which of our tabs someone hides is up to them.
            book.iter_mut().for_each(|(_, leaf)| leaf.hidden = false);
            assert_eq!(book, before, "{what} in {changed:?}");
        }
    }
    for gone in ours.iter().map(|id| vec![*id]).chain([ours.clone()]) {
        let mut book = before.clone();
        gone.iter().for_each(|id| drop(book.remove(id)));
        // And someone's own tab took the name.
        book.insert(5, own(&before[&gone[0]].name));
        publish(&mut book).unwrap();
        assert_eq!((book.len(), &book[&0], &book[&5]), (before.len() + 1, &own("Notes"), &own(&before[&gone[0]].name)));
    }

    // Whatever else it was: new tabs, and only ours.
    for mut book in [before.clone(), before.iter().filter(|(id, _)| **id != 0).map(|(id, l)| (*id, l.clone())).collect()] {
        let theirs = book.get(&0).cloned();
        let sent = google::start_over(&about(&book), &plain, &pages);
        update(&mut book, &sent).unwrap();
        assert_eq!(book.get(&0).cloned(), theirs);
        assert!(ours.iter().all(|id| book[id] == before[id]) && book.len() == ours.len() + usize::from(theirs.is_some()));
    }
}

/// A sheet as the app writes it now, with its checksum.
fn checked_sheet(id: &str, data: &Data, share: &Share) -> friends::Sheet {
    let cell = |c: &Cell| match c {
        Cell::Text(s) | Cell::Item(s, _) | Cell::Quest(s, _) => serde_json::json!(s),
        Cell::Number(n) => serde_json::json!(n),
        Cell::Day(day) => serde_json::json!(day + share::FIRST_DAY),
    };
    let mut sheet = as_sheet(data, share);
    for t in friends::with_check(id, &tabs(data, share)) {
        let header = t.header.iter().map(|h| serde_json::json!(h)).collect();
        sheet.tabs.insert(t.id, std::iter::once(header).chain(t.rows.iter().map(|r| r.iter().map(cell).collect())).collect());
    }
    sheet
}

#[test]
fn a_checksum_tells_edits_from_sorting() {
    let mut data = all_parts();
    data.characters[0].guild = Some("'Twas  a  Guild ".into());
    let sheet = checked_sheet("ONE", &data, &everything());
    let edited = |sheet: &friends::Sheet| friends::read("ONE", sheet).unwrap().edited;
    let shared = friends::read("ONE", &sheet).unwrap();
    assert!(shared.checked && !shared.edited);

    let mut same = sheet.clone();
    for cells in same.tabs.values_mut() {
        // Sorted, columns moved, and back from Google: no empty cells at the end, a bit of rounding.
        cells[1..].reverse();
        for row in cells.iter_mut() {
            row.reverse();
            for cell in row.iter_mut() {
                if let Some(n) = cell.as_f64() { *cell = serde_json::json!(n + 1e-9) }
                if let Some(s) = cell.as_str() { *cell = serde_json::json!(s.trim_start_matches('\'')) }
            }
            while row.last().is_some_and(|c| *c == "") { row.pop(); }
        }
        cells.push(vec![]);
    }
    assert!(!edited(&same));

    for (tab, cells) in &sheet.tabs {
        let mut one = sheet.clone();
        let there = one.tabs.get_mut(tab).unwrap();
        there[1][0] = serde_json::json!("Someone Else");
        assert!(edited(&one), "a cell in {tab}");
        let mut one = sheet.clone();
        one.tabs.get_mut(tab).unwrap().push(cells[1].clone());
        assert!(edited(&one), "a row copied in {tab}");
        let mut one = sheet.clone();
        one.tabs.get_mut(tab).unwrap().remove(1);
        assert!(edited(&one), "a row removed in {tab}");
        if ![TAB_IDS[0], TAB_IDS[6]].contains(tab) {
            let mut one = sheet.clone();
            one.tabs.remove(tab);
            assert!(edited(&one), "without {tab}");
        }
    }
    // Someone took the checksum out, or typed over it.
    for typed in ["", "hello", "1-0123"] {
        let mut one = sheet.clone();
        let cells = one.tabs.get_mut(&TAB_IDS[6]).unwrap();
        let at = cells[0].len() - 1;
        cells[1..].iter_mut().for_each(|r| r[at] = serde_json::json!(typed));
        cells[1..].iter_mut().for_each(|r| r[SHEET_VERSION_AT] = serde_json::json!(LAYOUT.max(14)));
        assert!(edited(&one), "{typed:?}");
    }
    // Older sheets don't have one, and that's fine.
    let mut old = as_sheet(&data, &everything());
    old.tabs.get_mut(&TAB_IDS[6]).unwrap()[1..].iter_mut().for_each(|r| r[SHEET_VERSION_AT] = serde_json::json!(13));
    let old = friends::read("ONE", &old).unwrap();
    assert!(!old.checked && !old.edited);

    // An edited sheet doesn't replace a good copy, but is better than nothing.
    let mut one = sheet.clone();
    one.tabs.get_mut(&TAB_IDS[0]).unwrap()[1][2] = serde_json::json!(7);
    let read = |sheet: &friends::Sheet| friends::read("ONE", sheet);
    let bad = read(&one).unwrap();
    assert!(friends::worth_keeping(Some(&shared), read(&one)).is_err() && friends::worth_keeping(Some(&shared), Err("no people".into())).is_err());
    assert!(friends::worth_keeping(Some(&shared), read(&as_sheet(&data, &everything()))).is_err(), "the checksum is gone");
    assert!(friends::worth_keeping(None, read(&one)).is_ok_and(|s| s.edited) && friends::worth_keeping(Some(&bad), read(&one)).is_ok());
    assert!(friends::worth_keeping(Some(&bad), read(&sheet)).is_ok_and(|s| !s.edited) && friends::worth_keeping(Some(&old), read(&sheet)).is_ok());

    // Two sheets with the same in them can't be matched by it.
    let sum = |id: &str| { let s = checked_sheet(id, &data, &everything()); s.tabs[&TAB_IDS[6]][1].last().unwrap().clone() };
    assert_ne!(sum("ONE"), sum("TWO"));
    // Nor does a sheet nobody is in look like someone emptied it.
    let empty = checked_sheet("ONE", &Data::default(), &everything());
    let read = friends::read("ONE", &empty).unwrap();
    assert!(read.checked && !read.edited && read.data.characters.is_empty());
}
const SHEET_VERSION_AT: usize = 18;

#[test]
fn nonsense_in_a_sheet_stays_out_of_the_app_and_the_game() {
    let data = all_parts();
    let good = as_sheet(&data, &everything());
    let long = "x".repeat(60_000);
    let mut nonsense = vec![
        serde_json::json!(null), serde_json::json!(true), serde_json::json!(-1), serde_json::json!(1e300), serde_json::json!(-1e300), serde_json::json!(0.5),
        serde_json::json!("NaN"), serde_json::json!("inf"), serde_json::json!("#REF!"), serde_json::json!("2999-01-01 00:00 UTC"), serde_json::json!("9999999999999999999 1 1 1 1 1"),
        serde_json::json!("\"}} os.exit() --[[ ]] \\ |cffff0000|Hx|h\n<img src=x onerror=alert(1)>"), serde_json::json!(long),
    ];
    let check = |sheet: &friends::Sheet, what: &str| {
        let Ok(shared) = friends::read("SHEET", sheet) else { return };
        let soon = 4_000_000_000;
        for c in &shared.data.characters {
            assert!((0..=100).contains(&c.level) && c.money >= 0 && c.last_seen() < soon, "{what}: {} {} {}", c.level, c.money, c.last_seen());
            assert!(c.scanned.values().all(|at| *at < 4_000_000_000), "{what}");
            assert!(c.full_name().chars().count() <= 60 && !c.name.is_empty(), "{what}");
            assert!(c.bags.iter().chain(&c.bank).flat_map(|b| b.slots.values()).all(|s| (1..=2_000_000_000).contains(&s.count)), "{what}");
        }
        assert!(shared.data.items.values().all(|i| i.icon.is_none_or(|n| n > 0) && i.name.as_ref().is_none_or(|n| n.len() <= 5_000)), "{what}");
        let none = BTreeSet::new();
        let source = handoff::Source { friend: Some("Jo"), account: None, account_id: None, data: &shared.data, sections: Some(&shared.sections), live: false, figures: &none };
        let lua = handoff::lua(&[source], &[], &Data::default(), 1);
        // Its tables, without the few lines of code around them.
        assert_eq!(lua.lines().count(), 10, "{what}: a line break got out");
        for line in lua.lines().filter(|l| l.starts_with("s.")) {
            // Outside of texts there are only names, numbers and tables, and every one ends.
            let (mut inside, mut open, mut letters) = (false, 0, line.strip_prefix("s.").unwrap().split_once("return ").unwrap().1.strip_suffix(" end)()").unwrap().chars());
            while let Some(c) = letters.next() {
                match c {
                    '\\' if inside => assert!(matches!(letters.next(), Some('"' | '\\')), "{what}"),
                    '|' if inside => assert_eq!(letters.next(), Some('|'), "{what}: a color or link got through"),
                    '"' => inside = !inside,
                    _ if inside => {}
                    '{' => open += 1,
                    '}' => open -= 1,
                    c => assert!(c.is_ascii_alphanumeric() || "[]=,-_".contains(c), "{what}: {c} outside a text"),
                }
            }
            assert!(!inside && open == 0, "{what}: a text or table doesn't end");
        }
    };
    for (tab, cells) in &good.tabs {
        for column in 0..cells[0].len() {
            for (kind, value) in nonsense.iter().enumerate() {
                let mut sheet = good.clone();
                sheet.tabs.get_mut(tab).unwrap()[1..].iter_mut().for_each(|r| r[column] = value.clone());
                check(&sheet, &format!("{tab} {} nonsense {kind}", cells[0][column]));
                // The headings too.
                let mut sheet = good.clone();
                sheet.tabs.get_mut(tab).unwrap()[0][column] = value.clone();
                check(&sheet, &format!("{tab} heading {column} nonsense {kind}"));
            }
        }
        for rows in [vec![], vec![vec![]], vec![vec![]; 3], cells[1..].to_vec(), cells[..1].to_vec()] {
            let mut sheet = good.clone();
            sheet.tabs.insert(*tab, rows);
            check(&sheet, &format!("{tab} other rows"));
        }
    }
    nonsense.clear();
    // Times to come don't win over what's really newer.
    let mut sheet = good.clone();
    let states = sheet.tabs.get_mut(&TAB_IDS[6]).unwrap();
    states[1..].iter_mut().for_each(|r| r.iter_mut().filter(|c| c.as_str().is_some_and(|s| s.ends_with(" UTC"))).for_each(|c| *c = serde_json::json!("2999-01-01 00:00 UTC")));
    assert!(friends::read("SHEET", &sheet).unwrap().data.characters.iter().all(|c| c.last_seen() == 0));
}

/// A stand-in for one spreadsheet that keeps what is written to it.
static KEPT: Mutex<BTreeMap<i64, Vec<Vec<serde_json::Value>>>> = Mutex::new(BTreeMap::new());

fn keeping(line: &str, body: &str) -> (u16, String) {
    let mut kept = KEPT.lock().unwrap();
    let address = line.split(' ').nth(1).unwrap();
    if address == "/token" {
        return working(line, body);
    }
    if address.contains(":batchUpdate") {
        let body: serde_json::Value = serde_json::from_str(body).unwrap();
        // Google won't touch a tab with something odd in it until the tab is made anew.
        let starts_over = body["requests"][0]["addSheet"]["properties"]["title"] == "Updating";
        if kept.contains_key(&-1) && !starts_over {
            return (400, r#"{"error":{"message":"something odd"}}"#.into());
        }
        kept.remove(&-1);
        for request in body["requests"].as_array().unwrap() {
            let cells = &request["updateCells"];
            let Some(rows) = cells["rows"].as_array() else { continue };
            let there = kept.entry(cells["range"]["sheetId"].as_i64().unwrap()).or_default();
            let (down, across) = (cells["range"]["startRowIndex"].as_u64().unwrap_or(0) as usize, cells["range"]["startColumnIndex"].as_u64().unwrap_or(0) as usize);
            if down == 0 { there.clear(); }
            for (r, row) in rows.iter().enumerate() {
                if there.len() <= down + r { there.push(vec![]); }
                for (c, cell) in row["values"].as_array().unwrap().iter().enumerate() {
                    let value = &cell["userEnteredValue"];
                    // This Google thinks one name is better written another way.
                    let value = value["stringValue"].as_str().map(|s| serde_json::json!(s.replace("Bram", "Brâm"))).or(value.get("numberValue").cloned()).unwrap_or(serde_json::json!(""));
                    let line = &mut there[down + r];
                    if line.len() <= across + c { line.push(value) } else { line[across + c] = value }
                }
            }
        }
        return (200, "{}".into());
    }
    let wanted = kept.iter().filter(|(id, _)| **id > 0);
    if address.contains("values:batchGet") {
        let asked: Vec<i64> = url::Url::parse(&format!("http://x{address}")).unwrap().query_pairs().filter(|(k, _)| k == "ranges").map(|(_, v)| v.trim_matches('\'').parse().unwrap()).collect();
        let ranges: Vec<_> = asked.iter().map(|id| serde_json::json!({"values": kept[id]})).collect();
        return (200, serde_json::json!({"valueRanges": ranges}).to_string());
    }
    let sheets: Vec<_> = wanted.map(|(id, _)| serde_json::json!({"properties": {"sheetId": id, "title": id.to_string()}})).collect();
    (200, serde_json::json!({"properties": {"title": "Mine"}, "sheets": sheets}).to_string())
}

#[test]
fn an_own_sheet_changed_by_hand_is_noticed_and_put_right() {
    let mut data = all_parts();
    data.characters[0].name = "Bram".into();
    let (plain, pages) = (tabs(&data, &everything()), drawn(&data, &everything()));
    let (endpoints, log) = fake_google(keeping);
    let mut google = Google::new(endpoints, Box::new(Memory(Arc::new(Mutex::new(Some("R".into()))))));
    let id = "AN-ID-THAT-IS-LONG-ENOUGH";
    google.publish(&client(), Some(id), "Mine", &plain, &pages, &mut |_| ()).unwrap();
    // Whatever Google makes of the values, a friend's app agrees that nobody edited it.
    let read = friends::read(id, &google.read(&client(), id).unwrap()).unwrap();
    assert!(read.checked && !read.edited);
    assert!(read.data.characters.iter().any(|c| c.name == "Brâm") && read.data.characters.iter().any(|c| c.scanned.contains_key("gold")), "also the columns after Z");

    // Leaving out the pages, where this Google's own spelling counts as a change.
    let writes = || log.lock().unwrap().iter().filter(|(l, _)| l.contains(":batchUpdate")).count();
    let so_far = writes();
    assert_eq!(google.changed(&client(), id, &plain, &[]).unwrap(), None);
    assert!(google.changed(&client(), id, &plain, &pages).unwrap().is_some());
    assert_eq!(writes(), so_far, "looking changes nothing");
    let clean = KEPT.lock().unwrap().clone();
    type Kept = BTreeMap<i64, Vec<Vec<serde_json::Value>>>;
    let hands: [fn(&mut Kept); 4] = [
        |kept| kept.get_mut(&TAB_IDS[0]).unwrap()[1][2] = serde_json::json!(99),
        |kept| drop(kept.remove(&TAB_IDS[1])),
        |kept| drop(kept.remove(&TAB_IDS[6])),
        // Something Google refuses the update over.
        |kept| { kept.insert(-1, vec![]); kept.get_mut(&TAB_IDS[2]).unwrap().truncate(1) },
    ];
    for hand in hands {
        hand(&mut KEPT.lock().unwrap());
        assert!(google.changed(&client(), id, &plain, &[]).unwrap().is_some());
        google.publish(&client(), Some(id), "Mine", &plain, &pages, &mut |_| ()).unwrap();
        assert_eq!(google.changed(&client(), id, &plain, &[]).unwrap(), None);
        assert!(*KEPT.lock().unwrap() == clean);
    }
}

#[test]
fn closing_googles_window_says_so_and_waiting_can_stop() {
    let (endpoints, _) = fake_google(working);
    let param = |sign_in: &SignIn, n: &str| url::Url::parse(&sign_in.url).unwrap().query_pairs().find(|(k, _)| k == n).unwrap().1.into_owned();
    let answer = |ends: &str| {
        let sign_in = SignIn::start_pick(&endpoints, &client(), Some("AN-ID-THAT-IS-LONG-ENOUGH")).unwrap();
        assert_eq!(param(&sign_in, "file_ids"), "AN-ID-THAT-IS-LONG-ENOUGH");
        let address = format!("{}/?state={}&{ends}", param(&sign_in, "redirect_uri"), param(&sign_in, "state"));
        let browser = std::thread::spawn(move || visit(&address));
        let grant = sign_in.wait(&AtomicBool::new(false));
        browser.join().unwrap();
        grant.map(|g| g.picked)
    };
    // Google can send people back with or without an answer.
    assert_eq!(answer("error=access_denied"), Err(google::NOTHING_CHOSEN.to_string()));
    assert_eq!(answer("code=X"), Ok(vec![]));
    assert_eq!(answer("code=X&picked_file_ids=AN-ID-THAT-IS-LONG-ENOUGH"), Ok(vec!["AN-ID-THAT-IS-LONG-ENOUGH".to_string()]));
    // Or not at all, when they close the tab.
    let sign_in = SignIn::start_pick(&endpoints, &client(), None).unwrap();
    let stop = Arc::new(AtomicBool::new(false));
    let person = std::thread::spawn({ let stop = stop.clone(); move || { std::thread::sleep(Duration::from_millis(200)); stop.store(true, std::sync::atomic::Ordering::Relaxed); } });
    assert_eq!(sign_in.wait(&stop).err().as_deref(), Some("Cancelled."));
    person.join().unwrap();
}

#[test]
fn experience_survives_the_sheet_and_the_game_file() {
    use sheets_core::visual::Content;
    let data = Data::from_lua(LEGACY.replace(r#"["level"] = 60, ["scanned"] = {"#, r#"["level"] = 41, ["experience"] = { ["now"] = 6250, ["most"] = 10000, ["rested"] = 16500, ["resting"] = true }, ["scanned"] = { ["experience"] = 1798300000,"#)
        .replace(r#"["level"] = 9 }"#, r#"["level"] = 60, ["experience"] = { ["now"] = 0, ["most"] = 0, ["rested"] = 0 }, ["scanned"] = { ["experience"] = 1798300000 } }"#).as_bytes()).unwrap();
    let find = |data: &Data, name: &str| data.characters.iter().find(|c| c.name == name).unwrap().clone();
    let mira = find(&data, "Mira").experience;
    assert_eq!((mira.now, mira.most, mira.rested, mira.resting), (6250, 10_000, 16_500, true));
    let read = |share: &Share| friends::read("S", &as_sheet(&data, share)).unwrap();
    let all = read(&everything());
    assert_eq!(find(&all.data, "Mira").experience, mira);
    assert_eq!(find(&all.data, "Mira").part_seen("experience"), 1_798_300_000 / 60 * 60);
    // The highest level has none, which is not the same as not knowing.
    let pip = find(&all.data, "Pip");
    assert!(pip.is_empty("experience") && pip.recorded("experience") && pip.private.is_empty());

    // More rested than anyone is without the Legacy talent, so that stays out with it.
    let apart = Share { legacy: false, ..everything() };
    assert_eq!(find(&read(&apart).data, "Mira").experience.rested, 15_000);
    let words = |share: &Share| format!("{:?}", drawn(&data, share)[0].spots.iter().map(|s| &s.content).collect::<Vec<_>>());
    assert!(!format!("{:?}{:?}", tabs(&data, &apart), drawn(&data, &apart)).contains("16500") && !words(&apart).contains("165%"));
    assert!(words(&everything()).contains("62% to level 42, \", 10723996), (\"rested 165% when saved") && words(&apart).contains("fully rested 150% when saved"));
    assert!(drawn(&data, &everything())[0].spots.iter().any(|s| s.content == Content::Level(13, 7, 127)));

    // Off until it is chosen.
    let none = Share { experience: false, ..everything() };
    assert!(!read(&none).sections.contains(&"experience") && find(&read(&none).data, "Mira").experience.most == 0);
    assert!(!format!("{:?}{:?}", tabs(&data, &none), drawn(&data, &none)).contains("6250") && !words(&none).contains("rested"));
    assert!(!Share::default().experience);

    // Into the game and back.
    let figures = BTreeSet::new();
    let write = |sections| handoff::lua(&[handoff::Source { friend: Some("Jo"), account: None, account_id: None, data: &all.data, sections, live: false, figures: &figures }], &[], &data, 1);
    assert!(write(None).contains("experience={now=6250,most=10000,rested=16500,resting=true,}") && !write(Some(&["gear"][..])).contains("6250"));

    // What someone typed into the sheet.
    let mut sheet = as_sheet(&data, &everything());
    let rows = sheet.tabs.get_mut(&TAB_IDS[0]).unwrap();
    let at = rows[0].iter().position(|cell| cell == "XP").unwrap();
    (rows[1][at], rows[1][at + 1], rows[1][at + 2]) = (serde_json::json!(1e300), serde_json::json!(500), serde_json::json!(-9));
    let odd = friends::read("S", &sheet).unwrap().data.characters[0].experience.clone();
    assert!(odd.now <= odd.most && (0..=1500).contains(&odd.rested));
}

/// Just characters with gold: { name, account, today, copper, history }.
fn rich(all: &[(&str, &str, i64, i64, &[(i64, i64)])]) -> Data {
    let mut data = Data::default();
    for (name, account, today, money, history) in all {
        let mut c = Character { guid: format!("Player-1-{name}"), name: name.to_string(), account: account.to_string(), level: 60, money: *money, ..Default::default() };
        c.scanned.insert("character".into(), today * 86_400);
        saved(&mut c, *today, history);
        data.characters.push(c);
    }
    data
}

#[test]
fn gold_over_time_adds_up_like_in_the_game() {
    use sheets_core::gold::{chart_days, chart_scale, points, Line};
    // The same numbers as in the addon's own test.
    let data = rich(&[("Mira", "LOGIN#1", 4, 95_050, &[(0, 1500), (1, 900)]), ("Alt", "LOGIN#1", -12, 500_000, &[(-12, 5000)])]);
    assert_eq!(points(&data.characters[1]), [(-12, 500_000), (-11, 500_000)], "today comes after the last day that is over");
    let line = Line::of(data.characters.iter().map(points).collect());
    assert_eq!((line.now, line.first, line.last()), (595_050, -12, 4));
    assert_eq!([-12, -1, 0, 3, 4].map(|day| line.at(day)), [650_000, 650_000, 650_000, 590_000, 595_050]);
    assert_eq!((line.change(4, 1), line.change(4, 1000), line.peak(4)), (5050, -54_950, (650_000, -12)));
    for (low, high) in [(0, 0), (0, 90), (4000, 4100), (0, 123_456_789), (99_990_000, 100_000_000), (1, i64::MAX / 1000)] {
        let (bottom, top) = chart_scale(low, high);
        assert!(bottom <= low && top >= high && top > bottom, "{low} {high}");
    }
    for span in [1, 7, 30, 90, 365, 3650] {
        let days = chart_days(100, 100 + span, 120);
        assert!(days.len() <= 122 && days[0] == 100 && days[days.len() - 1] == 100 + span && days.is_sorted_by(|a, b| a < b));
    }
}

#[test]
fn friends_get_the_gold_history_from_a_sheet() {
    let data = rich(&[("Mira", "LOGIN#1", 20_800, 95_050, &[(20_700, 1500), (20_799, 900)]), ("Alt", "LOGIN#2", 20_810, 500_000, &[]), ("Bram", "LOGIN#1", 20_800, 10, &[(20_600, 1)])]);
    let read = |share: &Share| friends::read("S", &as_sheet(&data, share)).unwrap();
    let all = read(&everything());
    for (here, there) in data.characters.iter().zip(&all.data.characters) {
        assert_eq!((&here.history, here.gold_day, here.money), (&there.history, there.gold_day, there.money), "{}", here.name);
    }
    assert!(all.sections.contains(&"history"));
    assert!(!friends::read("S", &checked_sheet("S", &data, &everything())).unwrap().edited);
    // Never without the gold, also when an account has choices of its own.
    let gone = |shared: &friends::Shared, name: &str| shared.data.characters.iter().find(|c| c.name == name).unwrap().history.is_empty();
    let poor = Share { gold: false, ..everything() };
    assert!(!read(&poor).sections.contains(&"history") && gone(&read(&poor), "Mira") && drawn(&data, &poor).iter().all(|c| c.title != "Gold over time"));
    let own = |parts: &[&str]| Share { own: [("LOGIN#1".to_string(), parts.iter().map(|p| p.to_string()).collect())].into(), ..everything() };
    assert!(gone(&read(&own(&["history"])), "Mira") && !gone(&read(&own(&["history", "gold"])), "Mira"));
    let text = |share: &Share| format!("{:?}{:?}", tabs(&data, share), drawn(&data, share));
    assert!(!text(&poor).contains("20799") && !text(&own(&["gold"])).contains("20799"));

    // What someone typed into the sheet.
    let mut sheet = as_sheet(&data, &everything());
    let rows = sheet.tabs.get_mut(&71013).unwrap();
    for (day, gold) in [("x", 5.0), ("99999999", 5.0), ("-4", 5.0), ("46300", f64::MAX), ("46300", -3.0)] {
        rows.push(vec!["Mira".into(), day.into(), gold.into()]);
    }
    rows.push(vec!["Nobody".into(), 46_300.into(), 1.into()]);
    rows.reverse();
    let header = rows.pop().unwrap();
    rows.insert(0, header);
    let read = friends::read("S", &sheet).unwrap();
    let mira = &read.data.characters[0];
    assert!(mira.history.is_sorted_by(|a, b| a.0 < b.0) && mira.history.iter().all(|(day, silver)| *day > 20_000 && (0..=200_000_000_000).contains(silver)));
}

#[test]
fn a_gold_page_says_nothing_about_an_account_outside_the_sheet() {
    let mine: &[(i64, i64)] = &[(20_600, 5000), (20_790, 7000)];
    let one = rich(&[("Mira", "LOGIN#1", 20_800, 900_000, mine), ("Bram", "LOGIN#1", 20_799, 100_000, &[(20_700, 2000)])]);
    let mut both = one.clone();
    // Older, richer and played later, so any trace of it would show.
    both.characters.extend(rich(&[("Hidden", "LOGIN#2", 20_900, 77_770_000, &[(20_000, 660_000), (20_850, 880_000)])]).characters);
    let share = Share { scope: Scope::Accounts, accounts: vec!["LOGIN#1".into()], account_names: true, ..everything() };
    assert_eq!((tabs(&both, &share), drawn(&both, &share)), (tabs(&one, &share), drawn(&one, &share)));
    let page = drawn(&one, &share).into_iter().find(|c| c.title == "Gold over time").unwrap();
    assert_eq!(page.graphs.iter().map(|g| g.title.as_str()).collect::<Vec<_>>(), ["Everyone together, the last 3 months", "Everyone together, since 27 May 2026", "Each character"]);
    // With the other account, each has its line.
    let all = drawn(&both, &Share { account_names: true, ..everything() }).into_iter().find(|c| c.title == "Gold over time").unwrap();
    assert_eq!(all.graphs[2].lines.iter().map(|l| l.name.as_str()).collect::<Vec<_>>(), ["Bank alts", "Main"]);
    assert_eq!(all.graphs[3].lines[0].values[0], None, "nobody's line starts before their first day");
}

#[test]
fn many_years_and_characters_still_fit_on_the_gold_page() {
    let history: Vec<(i64, i64)> = (0..260).map(|at| (17_000 + at * 14, at * 7919 % 100_000)).collect();
    let names: Vec<String> = (0..60).map(|at| format!("Alt{at}")).collect();
    let all: Vec<(&str, &str, i64, i64, &[(i64, i64)])> = names.iter().enumerate().map(|(at, name)| (name.as_str(), "LOGIN#1", 20_700, at as i64 * 10_000, &history[..])).collect();
    let data = rich(&all);
    let page = drawn(&data, &everything()).into_iter().find(|c| c.title == "Gold over time").unwrap();
    let each = page.graphs.last().unwrap();
    assert_eq!((each.lines.len(), each.lines[7].name.as_str()), (8, "All others"));
    let sum = |at: usize| each.lines.iter().filter_map(|l| l.values[at]).sum::<f64>();
    assert!((sum(each.days.len() - 1) - page.graphs[1].lines[0].values.last().unwrap().unwrap()).abs() < 0.01, "nobody is missing");
    let mut book = Book::new();
    book.insert(0, Leaf { name: "Sheet1".into(), rows: 10, columns: 5, ..Default::default() });
    let sent = google::update(&about(&book), &tabs(&data, &everything()), &drawn(&data, &everything()));
    update(&mut book, &sent).unwrap();
    assert!(serde_json::to_string(&sent).unwrap().len() < 9_000_000);
}

#[test]
fn the_app_knows_who_has_to_restart_the_game() {
    let addon = Addon::built_in();
    let before = addon.restart_before().expect("every addon states it");
    assert!(sheets_core::addon::version_number(before) <= sheets_core::addon::version_number(&addon.version));
    let with = |core: &str| Addon { files: [("Core.lua".to_string(), core.as_bytes().to_vec())].into(), ..Addon::built_in() }.restart_before().map(str::to_string);
    assert_eq!(with("local _, ns = ...\nns.closeBefore = \"0.19.0\"\n").as_deref(), Some("0.19.0"));
    assert_eq!([with("ns.version = \"0.9.0\""), with("ns.closeBefore = \"}} evil\"")], [None, None]);
}

#[test]
fn quests_survive_the_sheet_and_the_game_file() {
    let data = sample();
    let find = |data: &Data, name: &str| data.characters.iter().find(|c| c.name == name).unwrap().clone();
    let read = |share: &Share| friends::read("S", &as_sheet(&data, share)).unwrap();
    let all = read(&everything());
    let (own, bram) = (find(&data, "Bram"), find(&all.data, "Bram"));
    assert_eq!((own.quests.len(), own.quests[0].steps.len(), bram.quests[0].clone()), (2, 2, own.quests[0].clone()));
    // Without a heading in the log it goes by the list, which doesn't know this one.
    assert_eq!((bram.quests[1].state.as_str(), bram.quests[1].group.clone(), bram.quests[1].steps.len()), ("ready", None, 0));
    // The same ones, and those with a day in their order.
    assert_eq!(bram.pastquests, [(15, 0), (7, 0), (990_002, 20_800), (33, 20_801)]);
    let name = |data: &Data, id: i64| data.quests[&id].name.clone();
    assert_eq!((name(&data, 7), name(&data, 990_002)), ("Kobold Camp Cleanup".into(), "Another Errand".into()));
    assert_eq!((name(&all.data, 7), name(&all.data, 990_002), all.data.quests[&7].place.as_str()), ("Kobold Camp Cleanup".into(), "Another Errand".into(), "Northshire Valley"));

    // Every name leads to its page, by its number.
    let out = tabs(&data, &everything());
    let book = google::requests(&BTreeMap::new(), &out, &[], ',').iter().map(|r| r.to_string()).collect::<String>();
    assert!(book.contains(r#""link":{"uri":"https://www.wowhead.com/forever/quest=990002"}"#));

    // Each one is a choice of its own, and off until it is chosen.
    assert!(!Share::default().quests && !Share::default().pastquests);
    let (log, past) = (Share { pastquests: false, ..everything() }, Share { quests: false, ..everything() });
    assert!(find(&read(&log).data, "Bram").pastquests.is_empty() && find(&read(&log).data, "Bram").quests.len() == 2);
    assert!(find(&read(&past).data, "Bram").quests.is_empty() && find(&read(&past).data, "Bram").pastquests.len() == 4);
    let words = |share: &Share| format!("{:?}{:?}", tabs(&data, share), drawn(&data, share));
    assert!(!words(&log).contains("Another Errand") && !words(&past).contains("A Threat Within"));

    // Into the game: only names its own list doesn't have.
    let figures = BTreeSet::new();
    let write = |sections| handoff::lua(&[handoff::Source { friend: Some("Jo"), account: None, account_id: None, data: &all.data, sections, live: false, figures: &figures }], &[], &data, 1);
    assert!(write(None).contains(r#"pastquests={ids={15,7,990002,33,},days={[990002]=20800,[33]=20801,},names={[990002]="Another Errand",}}"#));
    assert!(write(None).contains(r#"{text="Wolves slain",have=3,most=10,}"#) && !write(Some(&["gear"][..])).contains("Errand"));

    // What someone typed into the sheet.
    let mut sheet = as_sheet(&data, &everything());
    let rows = sheet.tabs.get_mut(&TAB_IDS[14]).unwrap();
    for (name, day, id) in [("=HYPERLINK(1)", "x", "7"), ("Twice", "46300", "7"), ("None", "46300", "-4"), ("Far", "99999999", "1e300")] {
        rows.push(vec!["Bram Oakhollow".into(), name.into(), "".into(), "".into(), day.into(), id.into()]);
    }
    let odd = friends::read("S", &sheet).unwrap().data;
    let past = find(&odd, "Bram").pastquests;
    assert!(past.iter().filter(|(id, _)| *id == 7).count() == 1 && past.iter().all(|(id, day)| *id > 0 && *day < 30_000), "{past:?}");
}

#[test]
fn a_dozen_characters_with_every_quest_still_fit() {
    let ids: Vec<i64> = (1..10_000).filter(|id| sheets_core::quests::known(*id).is_some()).collect();
    assert!(ids.len() > 3500);
    let mut data = sample();
    let one = data.characters[0].clone();
    for number in 0..10 {
        let past = ids.iter().take(2000).map(|id| (*id, if number < 3 { 20_800 } else { 0 })).collect();
        data.characters.push(Character { guid: format!("Player-9-{number}"), name: format!("Alt{number}"), pastquests: past, ..one.clone() });
    }
    for id in ids {
        data.quests.insert(id, sheets_core::quests::known(id).unwrap().clone());
    }
    let size: usize = google::requests(&BTreeMap::new(), &tabs(&data, &Share { quests: true, pastquests: true, scope: Scope::All, ..Default::default() }), &[], ',').iter().map(|r| r.to_string().len()).sum();
    assert!(size < 9_000_000, "{size}");
    println!("{size}");
}

/// Every launcher with made-up folders, in the places they really use.
#[cfg(target_os = "linux")]
#[test]
fn finds_the_game_of_every_launcher() {
    use std::os::unix::fs::symlink;
    const USUAL: &str = "drive_c/Program Files (x86)/World of Warcraft/_forever_";
    let root = std::fs::canonicalize(std::env::temp_dir()).unwrap().join(format!("launchers-{}", std::process::id()));
    let write = |path: std::path::PathBuf, text: &str| {
        std::fs::create_dir_all(path.parent().unwrap()).unwrap();
        std::fs::write(path, text).unwrap();
    };
    let play = |game: &std::path::Path| write(game.join("Wow.exe"), "MZ");
    // Where the game is, and a settings file that leads to it, if it needs one.
    let cases: &[(&str, &str, &str, &str)] = &[
        ("Lutris", "Games/battlenet", "", ""),
        ("Lutris elsewhere", "disk/wow", ".local/share/lutris/games/battlenet-1.yml", "game:\n  arch: win64\n  prefix: HOME/disk/wow\n"),
        ("Lutris, older", "disk/wow", ".config/lutris/games/battlenet-1.yml", "game:\n  prefix: 'HOME/disk/wow'\n"),
        ("Lutris, Flatpak", "disk/wow", ".var/app/net.lutris.Lutris/config/lutris/games/b.yml", "game:\n  prefix: ~/disk/wow\n"),
        ("Steam", ".local/share/Steam/steamapps/compatdata/123/pfx", "", ""),
        ("Steam, Flatpak", ".var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/compatdata/123/pfx", "", ""),
        ("Steam library", "card/steamapps/compatdata/123/pfx", ".steam/steam/steamapps/libraryfolders.vdf", "\"libraryfolders\" { \"1\" { \"path\"\t\t\"HOME/card\" } }"),
        ("Bottles", ".local/share/bottles/bottles/WoW", "", ""),
        ("Bottles, Flatpak", ".var/app/com.usebottles.bottles/data/bottles/bottles/WoW", "", ""),
        ("Bottles elsewhere", "disk/bottles/WoW", ".var/app/com.usebottles.bottles/data/bottles/data.yml", "a: 1\ncustom_bottles_path: HOME/disk/bottles\n"),
        ("Faugus", "Faugus/battlenet/pfx", "", ""),
        ("Faugus elsewhere", "disk/wow", ".local/share/faugus-launcher/games.json", "[{\"title\": \"WoW\", \"prefix\": \"HOME/disk/wow\", \"path\": \"x\"}]"),
        ("Faugus, Flatpak", "disk/wow", ".var/app/io.github.Faugus.faugus-launcher/data/faugus-launcher/games.json", "[{\"prefix\":\"HOME/disk/wow\"}]"),
        ("Heroic", "Games/Heroic/Prefixes/default/WoW/pfx", "", ""),
        ("Heroic elsewhere", "disk/wow", ".config/heroic/GamesConfig/a.json", "{\"a\": {\"winePrefix\": \"HOME/disk/wow\"}}"),
        ("umu", "Games/umu/umu-default", "", ""),
        ("Wine", ".wine", "", ""),
    ];
    for (name, prefix, settings, content) in cases {
        let home = root.join(name);
        let game = home.join(prefix).join(USUAL);
        play(&game);
        if !settings.is_empty() {
            write(home.join(settings), &content.replace("HOME", home.to_str().unwrap()));
        }
        assert_eq!(locate::find_game_from(&home, None), Some(game), "{name}");
    }

    // Moved to another drive, with other capitals than the registry has.
    let home = root.join("moved");
    let game = home.join("big disk/Spiele/world of warcraft/_forever_");
    play(&game);
    let prefix = home.join(".wine");
    std::fs::create_dir_all(prefix.join("drive_c")).unwrap();
    std::fs::create_dir_all(prefix.join("dosdevices")).unwrap();
    symlink(home.join("big disk"), prefix.join("dosdevices/e:")).unwrap();
    write(prefix.join("system.reg"), r#"WINE REGISTRY Version 2
[Software\\Wow6432Node\\Blizzard Entertainment\\Battle.net] 1
"InstallPath"="C:\\nothing"

[Software\\Wow6432Node\\Blizzard Entertainment\\World of Warcraft] 1798601738
#time=1
"InstallPath"="E:\\Spiele\\World of Warcraft\\_forever_\\"
"#);
    assert_eq!(locate::find_game_from(&home, None), Some(game));

    // Of several, the one played last. One without the program is only a backup.
    let home = root.join("several");
    let (old, new) = (home.join("Games/a").join(USUAL), home.join("Games/b").join(USUAL));
    let saved = |game: &std::path::Path, age: u64| {
        let file = game.join("WTF/Account/ONE/SavedVariables/CharacterSheets.lua");
        write(file.clone(), "");
        std::fs::File::options().write(true).open(file).unwrap().set_modified(std::time::SystemTime::now() - Duration::from_secs(age)).unwrap();
    };
    (play(&old), play(&new));
    assert_eq!(locate::find_game_from(&home, None), Some(old.clone()), "the first, when nobody played");
    (saved(&old, 5000), saved(&new, 50), saved(&home.join("Games/backup").join(USUAL), 5));
    assert_eq!(locate::find_game_from(&home, None), Some(new));
    assert_eq!(locate::find_game_from(&root.join("nobody"), None), None);
    std::fs::remove_dir_all(root).unwrap();
}

#[cfg(target_os = "linux")]
#[test]
fn takes_the_spelling_that_is_there() {
    let game = std::env::temp_dir().join(format!("spelling-{}/_forever_", std::process::id()));
    std::fs::create_dir_all(game.join("interface/Addons")).unwrap();
    std::fs::create_dir_all(game.join("wtf/account/ONE/savedvariables")).unwrap();
    std::fs::write(game.join("wtf/account/ONE/savedvariables/CharacterSheets.lua"), "").unwrap();
    locate::install_addon(&game, &Addon::built_in()).unwrap();
    assert!(game.join("interface/Addons/CharacterSheets/Core.lua").exists() && !game.join("Interface").exists());
    assert_eq!(locate::saved_files(&game).len(), 1);
    std::fs::remove_dir_all(game.parent().unwrap()).unwrap();
}

/// A program that goes by the game's name, the way Wine shows it.
#[cfg(target_os = "linux")]
#[test]
fn notices_the_running_game() {
    use std::os::unix::process::CommandExt;
    let game = std::env::temp_dir().join(format!("running-{}/_forever_", std::process::id()));
    std::fs::create_dir_all(&game).unwrap();
    let program = format!("Sheets{}.exe", std::process::id());
    assert!(!locate::game_running(&game));
    std::fs::write(game.join(&program), "").unwrap();
    assert!(!locate::game_running(&game));
    let mut wine = std::process::Command::new("sleep").arg0(format!(r"C:\Games\_forever_\{}", program.to_uppercase())).arg("30").spawn().unwrap();
    let seen = (0..40).any(|_| { std::thread::sleep(Duration::from_millis(25)); locate::game_running(&game) });
    let _ = (wine.kill(), wine.wait());
    assert!(seen && !locate::game_running(&game));
    std::fs::remove_dir_all(game.parent().unwrap()).unwrap();
}

#[cfg(target_os = "linux")]
#[test]
fn other_programs_do_not_get_the_folders_of_an_appimage() {
    use sheets_core::linux::without_folder;
    let inside = "/tmp/.mount_abc";
    assert_eq!(without_folder("/tmp/.mount_abc/usr/bin:/usr/bin::/bin", inside).as_deref(), Some("/usr/bin:/bin"));
    assert_eq!(without_folder("/tmp/.mount_abc/usr/lib/gtk-3.0", inside), None);
}
