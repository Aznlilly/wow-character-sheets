//! Whether a sheet is from the friend it was added for.
use sheets_core::connect::{equip, marks};
use sheets_core::friends::{self, Shared, Sheet};
use sheets_core::model::{Character, Data, LiveFriend};
use sheets_core::share::{tabs, Cell, Scope, Share, FOR_THE_APP, MARKS};
use sheets_core::whose::{whose, Added, Whose};
use std::collections::BTreeMap;

fn data(names: &[&str]) -> Data {
    Data { characters: names.iter().map(|n| Character { name: n.to_string(), ..Default::default() }).collect(), ..Default::default() }
}
fn live(added: &str, number: Option<&str>) -> LiveFriend {
    LiveFriend { added: added.into(), theirs: number.map(str::to_string), data: data(&[added]), ..Default::default() }
}
fn key() -> (Share, String) {
    let (mut shares, mut secrets) = (vec![Share { id: "a".into(), scope: Scope::All, ..Default::default() }], BTreeMap::new());
    equip(&mut shares, &mut secrets);
    (shares.remove(0), secrets.remove("a").unwrap())
}
/// A sheet whose owner has given out these numbers. None for one from before there were any.
fn sheet(numbers: Option<&[&str]>, names: &[&str]) -> Shared {
    let (share, secret) = key();
    let marks = numbers.map(|n| marks(n.iter().copied(), &secret).unwrap()).unwrap_or_default();
    Shared { key: share.public_key, marks: marks.split_whitespace().map(str::to_string).collect(), data: data(names), ..Default::default() }
}
fn ask(name: &str, in_game: Option<&str>, shared: &Shared, more: &[(&str, Option<&str>, &Shared)], live: &[&LiveFriend]) -> Whose {
    let this = Added { id: "this", name, in_game, shared };
    let ids: Vec<String> = (0..more.len()).map(|i| i.to_string()).collect();
    let all: Vec<Added> = more.iter().zip(&ids).map(|((name, in_game, shared), id)| Added { id, name, in_game: *in_game, shared }).chain([this]).collect();
    whose(this, &all, live)
}
fn other(name: &str, in_game: Option<&str>) -> Whose {
    Whose::Other { name: name.into(), in_game: in_game.map(str::to_string) }
}

#[test]
fn the_number_tells() {
    let (mira, pip) = (live("Mira Vale", Some("aaaaaaaa")), live("Pip Oak", Some("bbbbbbbb")));
    let game = [&mira, &pip];
    // Nobody in them was seen in the game.
    let (hers, his, neither) = (sheet(Some(&["12345678", "aaaaaaaa"]), &["Hers"]), sheet(Some(&["bbbbbbbb"]), &["His"]), sheet(Some(&[]), &["Who"]));
    assert_eq!(ask("Mira", Some("mira vale"), &hers, &[], &game), Whose::Theirs);
    assert_eq!(ask("Mira", Some("Mira Vale"), &his, &[], &game), other("Pip Oak", Some("Pip Oak")));
    assert_eq!(ask("Mira", Some("Mira Vale"), &neither, &[], &game), Whose::Unclear { odd: true });
    // It counts more than a name someone wrote in their sheet.
    let posing = sheet(Some(&["bbbbbbbb"]), &["Mira Vale"]);
    assert_eq!(ask("Mira", Some("Mira Vale"), &posing, &[], &game), other("Pip Oak", Some("Pip Oak")));
    // Goes by what the person calls him. A second wrong sheet doesn't speak for the first.
    let second = sheet(Some(&["bbbbbbbb"]), &["His"]);
    assert_eq!(ask("Mira", Some("Mira Vale"), &his, &[("Pippin", Some("Pip Oak"), &second)], &game), other("Pippin", Some("Pip Oak")));
    assert_eq!(ask("Mira", Some("Mira Vale"), &his, &[("Mira", Some("Mira Vale"), &second)], &game), other("Pip Oak", Some("Pip Oak")));
    // The mark is only good in the sheet it was made for.
    let copied = Shared { marks: hers.marks.clone(), ..sheet(None, &["Who"]) };
    assert_eq!(ask("Mira", Some("Mira Vale"), &copied, &[], &game), Whose::Unclear { odd: true });
}

#[test]
fn without_a_number_the_names_do() {
    let (mira, pip) = (live("Mira Vale", None), live("Pip Oak", Some("bbbbbbbb")));
    let game = [&mira, &pip];
    let (hers, his, neither) = (sheet(None, &["Hers", "Mira Vale"]), sheet(None, &["His", "Pip Oak"]), sheet(None, &["Who"]));
    assert_eq!(ask("Mira", Some("Mira Vale"), &hers, &[], &game), Whose::Theirs);
    assert_eq!(ask("Mira", Some("Mira Vale"), &his, &[], &game), other("Pip Oak", Some("Pip Oak")));
    assert_eq!(ask("Mira", Some("Mira Vale"), &neither, &[], &game), Whose::Unclear { odd: false });
    assert_eq!(ask("Pip", Some("Pip Oak"), &neither, &[], &game), Whose::Unclear { odd: false }, "only one side has one");
}

#[test]
fn the_addon_has_the_numbers() {
    let saved = r#"CharacterSheetsDB = { ["characters"] = {}, ["friends"] = { { ["added"] = "Mira Vale", ["mySecret"] = "0123456789abcdef", ["also"] = { ["fedcba9876543210"] = true, ["not one"] = true }, ["theirSecret"] = "aaaaaaaaaaaaaaaa", ["told"] = { ["P-1"] = true }, ["characters"] = {} } } }"#;
    let friend = &Data::from_lua(saved.as_bytes()).unwrap().friends[0];
    assert_eq!(friend.numbers, ["0123456789abcdef", "fedcba9876543210"]);
    assert_eq!((friend.theirs.as_deref(), &friend.told[..]), (Some("aaaaaaaaaaaaaaaa"), &["P-1".to_string()][..]));
}

#[test]
fn friends_with_only_sheets() {
    let (one, two, his) = (sheet(None, &["Hers", "Alt"]), sheet(None, &["Alt"]), sheet(None, &["His"]));
    assert_eq!(ask("Mira", None, &one, &[], &[]), Whose::Theirs, "the first on a new card");
    assert_eq!(ask("Mira", None, &two, &[("Mira", None, &one)], &[]), Whose::Theirs);
    assert_eq!(ask("Mira", None, &his, &[("Mira", None, &one)], &[]), Whose::Unclear { odd: false });
    assert_eq!(ask("Mira", None, &his, &[("Mira", None, &one), ("Pip", None, &his)], &[]), other("Pip", None));
    let pip = live("His", None);
    assert_eq!(ask("Mira", None, &his, &[("Mira", None, &one)], &[&pip]), other("His", Some("His")));
    assert_eq!(ask("Anyone", None, &his, &[], &[&pip]), Whose::Theirs, "joins him by itself, as before");
    // Whoever was added for in the game isn't there any more, or is the owner.
    assert_eq!(ask("Mira", Some("Gone"), &his, &[], &[&pip]), Whose::Theirs);
    let own = LiveFriend { own: true, ..live("His", None) };
    assert_eq!(ask("Mira", None, &his, &[("Mira", None, &one)], &[&own]), Whose::Unclear { odd: false });
}

#[test]
fn a_sheet_gives_nothing_else_away() {
    let (mut share, secret) = key();
    let count = |numbers: &[&str]| marks(numbers.iter().copied(), &secret).unwrap().split(' ').count();
    assert_eq!((count(&[]), count(&["aaaaaaaa", "bbbbbbbb"])), (32, 32), "nobody can count the friends");
    let many: Vec<String> = (0..40).map(|n| format!("{n:08}")).collect();
    assert_eq!(count(&many.iter().map(String::as_str).collect::<Vec<_>>()), 64);
    assert_eq!(marks(["aaaaaaaa"].into_iter(), &secret), marks(["aaaaaaaa"].into_iter(), &secret), "no update without news");

    share.marks = marks(["aaaaaaaa"].into_iter(), &secret);
    let data = data(&["Mira Vale", "Hers"]);
    let made = friends::with_check("SHEET", &tabs(&data, &share, &BTreeMap::new()));
    assert!(!format!("{made:?}").contains("aaaaaaaa") && FOR_THE_APP.contains(&MARKS), "not the number, and hidden");
    let cell = |c: &Cell| match c {
        Cell::Number(n) => serde_json::json!(n),
        Cell::Text(s) | Cell::Item(s, _) | Cell::Quest(s, _) => serde_json::json!(s),
        Cell::Day(d) => serde_json::json!(d),
    };
    let values = made.iter().map(|t| (t.id, std::iter::once(t.header.iter().map(|h| serde_json::json!(h)).collect()).chain(t.rows.iter().map(|r| r.iter().map(cell).collect())).collect()));
    let read = friends::read("SHEET", &Sheet { title: String::new(), tabs: values.collect() }).unwrap();
    assert!(!read.edited && read.marks.len() == 32);
    let mira = LiveFriend { data: Data::default(), ..live("Someone Else", Some("aaaaaaaa")) };
    assert_eq!(ask("Mira", Some("Someone Else"), &read, &[], &[&mira]), Whose::Theirs);
}
