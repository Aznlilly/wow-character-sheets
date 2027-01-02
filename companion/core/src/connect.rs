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
