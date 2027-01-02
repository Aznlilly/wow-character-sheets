//! Lets two friends who added each other's sheets prove in the game who they are. Each
//! sheet has a pair of keys: everyone who can open the sheet sees the public one, and the
//! other stays on its owner's computer. Out of the friend's public key and their own other
//! one, both apps work out the same secret (X25519), which is in neither sheet.
//!
//! Every sheet has its own pair. One for all of someone's sheets would tell friends which
//! of them belong together, and with that about accounts they aren't shown.
use crate::share::Share;
use sha2::{Digest, Sha256};
use std::collections::BTreeMap;
use x25519_dalek::{PublicKey, StaticSecret};

fn hex(bytes: &[u8]) -> String {
    bytes.iter().map(|b| format!("{b:02x}")).collect()
}

fn random<const N: usize>() -> Result<[u8; N], String> {
    let mut bytes = [0; N];
    getrandom::fill(&mut bytes).map_err(|e| format!("This computer gave no random numbers: {e}"))?;
    Ok(bytes)
}

fn key(text: &str) -> Option<[u8; 32]> {
    if !valid(text) {
        return None;
    }
    let mut out = [0; 32];
    for (byte, at) in out.iter_mut().zip((0..64).step_by(2)) {
        *byte = u8::from_str_radix(&text[at..at + 2], 16).ok()?;
    }
    Some(out)
}

/// Whether it looks like a key. Sheets hold whatever someone typed.
pub fn valid(text: &str) -> bool {
    text.len() == 64 && text.bytes().all(|b| matches!(b, b'0'..=b'9' | b'a'..=b'f'))
}

fn public(secret: &str) -> Option<String> {
    Some(hex(PublicKey::from(&StaticSecret::from(key(secret)?)).as_bytes()))
}

/// Makes the missing keys, forgets those of removed sheets, and puts the public one in each.
/// `secrets` are the other halves, by the sheet's id in the app.
pub fn equip(shares: &mut [Share], secrets: &mut BTreeMap<String, String>) {
    secrets.retain(|id, _| shares.iter().any(|s| s.id == *id));
    for share in shares {
        share.public_key = secrets.get(&share.id).and_then(|s| public(s));
        if share.public_key.is_none() {
            // Without random numbers there is no key, and friends compare a code instead.
            let Ok(new) = random::<32>() else { continue };
            secrets.insert(share.id.clone(), hex(&new));
            share.public_key = public(&hex(&new));
        }
    }
}

/// What the addon uses to prove it: the same for both, and nobody else can tell.
pub fn secret(mine: &str, theirs: &str) -> Option<String> {
    let both = StaticSecret::from(key(mine)?).diffie_hellman(&PublicKey::from(key(theirs)?));
    // Some made-up public keys give the same for everyone.
    if !both.was_contributory() {
        return None;
    }
    let mut ends = [public(mine)?, theirs.to_string()];
    ends.sort();
    let mut sum = Sha256::new();
    sum.update(format!("sheets\n{}\n{}\n", ends[0], ends[1]));
    sum.update(both.as_bytes());
    Some(hex(&sum.finalize()[..16]))
}

/// Says which sheet is meant, to someone who knows it already.
pub fn name(public: &str) -> String {
    hex(&Sha256::digest(format!("sheet\n{public}"))[..6])
}

/// For the owner's own WoW accounts on this computer.
pub fn own() -> Option<String> {
    random::<16>().ok().map(|b| hex(&b))
}

/// So many are in a sheet at least, and always a multiple of it.
const STEP: usize = 32;
/// More friends than anyone has. A cell only holds so much.
const MOST: usize = 256;

fn short(text: String) -> String {
    hex(&Sha256::digest(text)[..8])
}

fn mark(number: &str, public: &str) -> String {
    short(format!("friend\n{number}\n{public}"))
}

/// Says whose sheet it is, to friends who share in the game with the same person. Each
/// friendship there has a number that only the two of them know, and the sheet gets a mark
/// made from each. A friend recognizes theirs, and can't tell what the others are, or how
/// many: made-up ones fill them up. One number for a person, or for each WoW account, would
/// tell friends which characters and sheets belong together.
pub fn marks<'a>(numbers: impl Iterator<Item = &'a str>, secret: &str) -> Option<String> {
    let public = public(secret)?;
    let mut all: std::collections::BTreeSet<String> = numbers.map(|n| mark(n, &public)).take(MOST).collect();
    let size = all.len().div_ceil(STEP).max(1) * STEP;
    // Always the same ones, so a sheet without news stays as it is.
    for filler in 0.. {
        if all.len() == size {
            break;
        }
        all.insert(short(format!("nobody\n{filler}\n{secret}")));
    }
    Some(all.into_iter().collect::<Vec<_>>().join(" "))
}

/// Whether the owner of a sheet is who gave this number in the game.
pub fn marked(marks: &[String], number: &str, public: &str) -> bool {
    let mark = mark(number, public);
    marks.contains(&mark)
}
