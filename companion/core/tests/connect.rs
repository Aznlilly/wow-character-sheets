//! Two friends with the app, and someone who can open their sheets.
use sheets_core::connect::{equip, name, secret, valid};
use sheets_core::friends::{self, Sheet};
use sheets_core::handoff::{links, Link};
use sheets_core::model::{Character, Data};
use sheets_core::share::{tabs, Cell, Scope, Share, FOR_THE_APP};
use std::collections::{BTreeMap, BTreeSet};

fn shares(ids: &[&str]) -> (Vec<Share>, BTreeMap<String, String>) {
    let mut all: Vec<Share> = ids.iter().map(|id| Share { id: id.to_string(), scope: Scope::All, ..Default::default() }).collect();
    let mut secrets = BTreeMap::new();
    equip(&mut all, &mut secrets);
    (all, secrets)
}

#[test]
fn both_get_the_same_and_nobody_else_does() {
    let (mira, hers) = shares(&["a", "b"]);
    let (pip, his) = shares(&["a"]);
    let (stranger, other) = shares(&["a"]);
    let public = |s: &Share| s.public_key.clone().unwrap();
    let key = secret(&hers["a"], &public(&pip[0])).unwrap();
    assert_eq!(key.len(), 32);
    assert_eq!(Some(&key), secret(&his["a"], &public(&mira[0])).as_ref());
    // Whoever only reads both sheets has the public keys, and their own.
    for seen in [public(&pip[0]), public(&mira[0]), public(&stranger[0])] {
        assert_ne!(Some(&key), secret(&other["a"], &seen).as_ref());
    }
    // Two sheets of one person have nothing in common that a friend could see.
    assert_ne!(public(&mira[0]), public(&mira[1]));
    assert_ne!(name(&public(&mira[0])), name(&public(&mira[1])));
    assert_ne!(Some(key), secret(&hers["b"], &public(&pip[0])));
    // Keys that would give everyone the same secret, and things that aren't keys.
    for bad in ["0".repeat(64), format!("01{}", "0".repeat(62)), "x".repeat(64), "é".repeat(32), String::new()] {
        assert_eq!(secret(&hers["a"], &bad), None, "{bad}");
    }
}

#[test]
fn keys_stay_with_their_sheet() {
    let (mut all, mut secrets) = shares(&["a", "b"]);
    let before = all[0].public_key.clone();
    all[0].public_key = Some("typed over".into());
    all.remove(1);
    equip(&mut all, &mut secrets);
    assert_eq!(all[0].public_key, before);
    assert_eq!(secrets.keys().collect::<Vec<_>>(), ["a"]);
}

fn character() -> Character {
    Character { guid: "P-1".into(), name: "Pip".into(), surname: Some("Oakhollow".into()), account: "LOGIN#1".into(), ..Default::default() }
}

#[test]
fn a_sheet_carries_only_the_public_one() {
    let (all, secrets) = shares(&["a"]);
    let data = Data { characters: vec![character()], ..Default::default() };
    let made = friends::with_check("SHEET", &tabs(&data, &all[0], &BTreeMap::new()));
    assert!(!format!("{made:?}").contains(&secrets["a"]));
    assert!(made.iter().any(|t| t.header.contains(&"Connection")) && FOR_THE_APP.contains(&"Connection"), "there, and hidden");
    let cell = |c: &Cell| match c {
        Cell::Number(n) => serde_json::json!(n),
        Cell::Text(s) | Cell::Item(s, _) | Cell::Quest(s, _) => serde_json::json!(s),
        Cell::Day(d) => serde_json::json!(d),
    };
    let values = made.iter().map(|t| (t.id, std::iter::once(t.header.iter().map(|h| serde_json::json!(h)).collect()).chain(t.rows.iter().map(|r| r.iter().map(cell).collect())).collect()));
    let sheet = Sheet { title: "Pip".into(), tabs: values.collect() };
    let read = friends::read("SHEET", &sheet).unwrap();
    assert!(!read.edited);
    assert_eq!(read.key, all[0].public_key);
    assert!(valid(&read.key.unwrap()));
}

#[test]
fn the_addon_gets_what_it_needs() {
    let data = Data { characters: vec![character()], ..Default::default() };
    let link = |accounts| Link { friend: "Pip\"]] os.exit()", in_game: None, data: &data, mine: "aa".into(), theirs: "bb".into(), secret: "cc".into(), accounts };
    let text = links(&[link(None), link(Some(BTreeSet::from(["LOGIN#1"])))], Some("dd"), &[("Mira Vale", "ee".into())]);
    assert!(text.contains("ns.shared.wrong={{inGame=\"Mira Vale\",key=\"ee\"},}"), "{text}");
    assert!(text.contains(r#"names={"Pip Oakhollow",}"#) && text.contains("ns.shared.ownKey=\"dd\""), "{text}");
    assert!(text.contains(r#"person="Pip\"]] os.exit()""#), "{text}");
    assert!(!text.contains("LOGIN"), "folder names stay here: {text}");
    assert_eq!(text.matches("accounts=").count(), 1);
}
