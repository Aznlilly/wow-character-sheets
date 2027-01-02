//! Finds out whether a sheet belongs to the friend it was added for.
//!
//! What counts most is the number each friendship in the game has, which a sheet carries a
//! mark of (see `connect::marks`). Without one, such as from an older version, the names of
//! characters have to do.
use crate::connect;
use crate::friends::Shared;
use crate::model::{Data, LiveFriend};

/// A friend's sheet that was read.
#[derive(Clone, Copy)]
pub struct Added<'a> {
    pub id: &'a str,
    /// What the person calls this friend. Sheets with the same name are on one card.
    pub name: &'a str,
    /// Whom in the game it was added for.
    pub in_game: Option<&'a str>,
    pub shared: &'a Shared,
}

#[derive(Debug, PartialEq)]
pub enum Whose {
    /// Theirs, or there is nobody to mistake them for.
    Theirs,
    /// It fits someone else: what the person calls them, and whom in the game they added.
    Other { name: String, in_game: Option<String> },
    /// Nothing tells. `odd` when it should, because both sides have a number.
    Unclear { odd: bool },
}

fn same(a: &str, b: &str) -> bool {
    a.eq_ignore_ascii_case(b)
}

fn has(data: &Data, name: &str) -> bool {
    data.characters.iter().any(|c| same(&c.full_name(), name))
}

fn overlap(a: &Data, b: &Data) -> bool {
    a.characters.iter().any(|c| has(b, &c.full_name()))
}

impl Added<'_> {
    /// Its owner gave this number in the game.
    fn knows(&self, friend: &LiveFriend) -> bool {
        let (Some(number), Some(key)) = (&friend.theirs, &self.shared.key) else { return false };
        connect::marked(&self.shared.marks, number, key)
    }
    fn names(&self, friend: &LiveFriend) -> bool {
        has(&self.shared.data, &friend.added) || overlap(&self.shared.data, &friend.data)
    }
    fn fits(&self, friend: &LiveFriend) -> bool {
        self.knows(friend) || self.names(friend)
    }
    fn is_for(&self, friend: &LiveFriend) -> bool {
        self.in_game.is_some_and(|name| same(name, &friend.added))
    }
}

/// `all` are all friends' sheets, and `live` everyone who shares in the game.
pub fn whose(sheet: Added, all: &[Added], live: &[&LiveFriend]) -> Whose {
    let others = || all.iter().filter(|s| s.id != sheet.id);
    // The owner's own accounts aren't friends.
    let live = || live.iter().copied().filter(|f| !f.own);
    let chosen = live().any(|f| sheet.is_for(f));
    // On a card without anyone from the game, the other sheets there say who it is.
    let card: Vec<&Added> = others().filter(|s| s.name == sheet.name && (!chosen || live().any(|f| sheet.is_for(f) && s.fits(f)))).collect();
    let meant = |f: &LiveFriend| if chosen { sheet.is_for(f) } else { card.iter().any(|s| s.is_for(f) || s.in_game.is_none() && s.fits(f)) };
    if card.is_empty() && !live().any(meant) {
        return Whose::Theirs;
    }
    let other = |f: &LiveFriend| {
        let called = others().find(|s| s.name != sheet.name && (s.is_for(f) || s.in_game.is_none() && s.fits(f))).map(|s| s.name.to_string());
        Whose::Other { name: called.or_else(|| f.label.clone()).unwrap_or_else(|| f.added.clone()), in_game: Some(f.added.clone()) }
    };
    if live().any(|f| meant(f) && sheet.knows(f)) {
        return Whose::Theirs;
    }
    if let Some(f) = live().find(|f| sheet.knows(f)) {
        return other(f);
    }
    if live().any(|f| meant(f) && sheet.names(f)) || card.iter().any(|s| overlap(&s.shared.data, &sheet.shared.data)) {
        return Whose::Theirs;
    }
    if let Some(f) = live().find(|f| sheet.names(f)) {
        return other(f);
    }
    if let Some(s) = others().find(|s| s.name != sheet.name && overlap(&s.shared.data, &sheet.shared.data)) {
        return Whose::Other { name: s.name.to_string(), in_game: s.in_game.map(str::to_string) };
    }
    Whose::Unclear { odd: !sheet.shared.marks.is_empty() && live().any(|f| meant(f) && f.theirs.is_some()) }
}
