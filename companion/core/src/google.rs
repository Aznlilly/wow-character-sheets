//! Google sign-in and writing to Google Sheets.
//!
//! The only permission asked for is `drive.file`: files this app creates. It
//! can't see anything else in the person's Drive.
use crate::quests;
use crate::friends::{fingerprint, plain, valid_id, with_check, Sheet};
use crate::share::{Cell, Gone, Tab, QUEST_NUMBER, CHECK, EMPTY, FOR_THE_APP, NOT_RECORDED, NOT_SHARED, FIRST_DAY, TAB_IDS};
use crate::visual::{Canvas, Content, Graph, BACK, BAR, BAR_REST, REST, CANVAS_IDS, FIGURE, GRAPH_IDS};
use base64::{engine::general_purpose::URL_SAFE_NO_PAD, Engine};
use reqwest::blocking::{Client, Response};
use serde::Deserialize;
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::collections::{BTreeMap, BTreeSet};
use std::io::{BufRead, BufReader, Write};
use std::net::TcpListener;
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::{Duration, Instant};

const SCOPE: &str = "https://www.googleapis.com/auth/drive.file";
const SIGN_IN_TIMEOUT: Duration = Duration::from_secs(300);
/// Shown whenever Google no longer accepts the saved sign-in.
pub const SIGNED_OUT: &str = "Your Google sign-in has expired. Sign in again.";
pub const NOTHING_CHOSEN: &str = "No sheet was chosen.";
pub const TAKEN_BACK: &str = "This sheet was deleted, isn't shared with you any more, or needs to be added again.";
pub const FRIEND_DELETED: &str = "Your friend deleted this sheet.";
pub const SHEET_GONE: &str = "Google can't find this sheet. It was deleted, or belongs to another Google account than the one you're signed in with.";
pub const SHEET_TRASHED: &str = "This sheet is in your Google Drive's trash.";
/// The Drive API isn't turned on for the Google project this copy was built with.
pub const NO_DRIVE: &str = "This copy of the app can't delete sheets in Google. Open the sheet in Google and delete it there.";

/// The identity of this app at Google, from the file Google Cloud downloads.
#[derive(Debug, Clone, Deserialize)]
pub struct OauthClient {
    pub client_id: String,
    /// Google issues one for desktop apps and its server asks for it, though it
    /// isn't treated as confidential. PKCE is what protects the sign-in.
    #[serde(default)]
    pub client_secret: Option<String>,
}

impl OauthClient {
    pub fn from_json(text: &str) -> Result<OauthClient, String> {
        #[derive(Deserialize)]
        struct File {
            installed: Option<OauthClient>,
        }
        let file: File = serde_json::from_str(text).map_err(|_| "That isn't a Google client file.".to_string())?;
        file.installed
            .ok_or_else(|| "That client isn't a desktop one. In Google Cloud, choose the type \"Desktop app\".".into())
    }
}

pub struct Endpoints {
    pub auth: String,
    pub token: String,
    pub revoke: String,
    pub sheets: String,
    /// Files, for what the Sheets API can't do: deleting, and noticing that it happened.
    pub drive: String,
}

impl Default for Endpoints {
    fn default() -> Self {
        Endpoints {
            auth: "https://accounts.google.com/o/oauth2/v2/auth".into(),
            token: "https://oauth2.googleapis.com/token".into(),
            revoke: "https://oauth2.googleapis.com/revoke".into(),
            sheets: "https://sheets.googleapis.com/v4/spreadsheets".into(),
            drive: "https://www.googleapis.com/drive/v3/files".into(),
        }
    }
}

/// Where the long-lived sign-in is kept: Windows Credential Manager, or the password
/// store of the Linux desktop, such as KWallet or GNOME Keyring.
pub trait TokenStore: Send + Sync {
    fn load(&self) -> Option<String>;
    fn save(&self, token: &str) -> Result<(), String>;
    fn clear(&self);
}

pub struct SystemStore;

const STORE_NAME: &str = if cfg!(test) { "Character Sheets test" } else { "Character Sheets" };

impl SystemStore {
    fn entry() -> Result<keyring::Entry, String> {
        keyring::Entry::new(STORE_NAME, "google").map_err(|e| e.to_string())
    }
}

#[cfg(not(target_os = "linux"))]
impl SystemStore {
    /// What the person should know about how the sign-in is kept.
    pub fn problem() -> Option<&'static str> {
        None
    }
}

#[cfg(not(target_os = "linux"))]
impl TokenStore for SystemStore {
    fn load(&self) -> Option<String> {
        Self::entry().ok()?.get_password().ok()
    }
    fn save(&self, token: &str) -> Result<(), String> {
        Self::entry()?
            .set_password(token)
            .map_err(|e| format!("Couldn't save the Google sign-in on this computer: {e}"))
    }
    fn clear(&self) {
        if let Ok(entry) = Self::entry() {
            let _ = entry.delete_credential();
        }
    }
}

/// On Linux the store can be locked, and then every look asks for a password. It can also
/// be missing. So the app looks once, and remembers the answer while it runs.
#[cfg(target_os = "linux")]
#[derive(Default)]
struct Kept {
    token: Option<String>,
    known: bool,
    failed: u32,
    again: Option<Instant>,
    problem: Option<&'static str>,
}

#[cfg(target_os = "linux")]
static KEPT: std::sync::Mutex<Kept> = std::sync::Mutex::new(Kept { token: None, known: false, failed: 0, again: None, problem: None });

#[cfg(target_os = "linux")]
impl SystemStore {
    const LOCKED: &'static str = "Your computer's password store (such as KWallet or GNOME Keyring) didn't open, so the app can't tell whether you're signed in. Unlock it and start the app again, or sign in again.";
    const NOT_SAVED: &'static str = "Your computer's password store (such as KWallet or GNOME Keyring) didn't take your sign-in. It works until the app closes. After that you have to sign in again.";

    fn kept() -> std::sync::MutexGuard<'static, Kept> {
        KEPT.lock().unwrap_or_else(|e| e.into_inner())
    }

    /// What the person should know about how the sign-in is kept.
    pub fn problem() -> Option<&'static str> {
        Self::kept().problem
    }
}

#[cfg(target_os = "linux")]
impl TokenStore for SystemStore {
    fn load(&self) -> Option<String> {
        let mut kept = Self::kept();
        if kept.known || kept.again.is_some_and(|at| Instant::now() < at) {
            return kept.token.clone();
        }
        match Self::entry().map(|entry| entry.get_password()) {
            Ok(Ok(token)) => *kept = Kept { token: Some(token), known: true, ..Default::default() },
            Ok(Err(keyring::Error::NoEntry)) => *kept = Kept { known: true, ..Default::default() },
            _ => {
                // It may still be starting along with the desktop. After a few tries,
                // someone doesn't want to unlock it.
                kept.failed += 1;
                kept.known = kept.failed >= 3;
                kept.again = Some(Instant::now() + Duration::from_secs(300));
                kept.problem = Some(Self::LOCKED);
            }
        }
        kept.token.clone()
    }
    fn save(&self, token: &str) -> Result<(), String> {
        let saved = Self::entry().is_ok_and(|entry| entry.set_password(token).is_ok() && entry.get_password().is_ok_and(|back| back == token));
        *Self::kept() = Kept { token: Some(token.into()), known: true, problem: (!saved).then_some(Self::NOT_SAVED), ..Default::default() };
        Ok(())
    }
    fn clear(&self) {
        if let Ok(entry) = Self::entry() {
            let _ = entry.delete_credential();
        }
        *Self::kept() = Kept { known: true, ..Default::default() };
    }
}

/// Needs a desktop with a password store: `cargo test -- --ignored password_store`.
#[cfg(all(test, target_os = "linux"))]
#[test]
#[ignore]
fn the_password_store_keeps_a_sign_in() {
    let forget = || *SystemStore::kept() = Kept::default();
    SystemStore.save("made up").unwrap();
    assert_eq!(SystemStore::problem(), None);
    forget();
    assert_eq!(SystemStore.load().as_deref(), Some("made up"));
    SystemStore.clear();
    forget();
    assert_eq!((SystemStore.load(), SystemStore::problem()), (None, None));
}

#[derive(Deserialize)]
struct TokenReply {
    access_token: String,
    expires_in: u64,
    refresh_token: Option<String>,
    #[serde(default)]
    scope: String,
}

pub struct Google {
    http: Client,
    endpoints: Endpoints,
    store: Box<dyn TokenStore>,
    access: Option<(String, Instant)>,
}

fn random(bytes: usize) -> Result<String, String> {
    let mut buffer = vec![0u8; bytes];
    getrandom::fill(&mut buffer).map_err(|e| e.to_string())?;
    Ok(URL_SAFE_NO_PAD.encode(buffer))
}

fn offline(e: reqwest::Error) -> String {
    format!("Couldn't reach Google: {}", e.without_url())
}

/// Turns a failed reply into Google's own explanation.
fn accept(reply: Response) -> Result<Value, String> {
    let status = reply.status();
    let body: Value = reply.json().unwrap_or(Value::Null);
    if status.is_success() {
        return Ok(body);
    }
    let reason = body["error"]["message"]
        .as_str()
        .or(body["error_description"].as_str())
        .or(body["error"].as_str())
        .unwrap_or("no reason given");
    Err(format!("Google refused the request ({}): {reason}", status.as_u16()))
}

impl Google {
    pub fn new(endpoints: Endpoints, store: Box<dyn TokenStore>) -> Google {
        let http = Client::builder().timeout(Duration::from_secs(60)).build().expect("HTTP client");
        Google { http, endpoints, store, access: None }
    }

    pub fn signed_in(&self) -> bool {
        self.store.load().is_some()
    }

    fn remember(&mut self, reply: &TokenReply) {
        let lifetime = Duration::from_secs(reply.expires_in.saturating_sub(60));
        self.access = Some((reply.access_token.clone(), Instant::now() + lifetime));
    }

    /// Finishes a sign-in with the code the browser brought back.
    pub fn complete(&mut self, client: &OauthClient, grant: &Grant) -> Result<(), String> {
        let reply = self.exchange(client, grant)?;
        self.keep(&reply)
    }

    /// Finishes choosing a friend's sheets. `own` are sheets this app made: if
    /// the new sign-in can't open those, it's a different Google account, and
    /// keeping it would break the person's own updates.
    pub fn complete_pick(&mut self, client: &OauthClient, grant: &Grant, own: &[String]) -> Result<(), String> {
        let reply = self.exchange(client, grant)?;
        if self.signed_in() && !own.iter().any(|id| self.can_open(&reply.access_token, id)) {
            let current = self.access_token(client).ok();
            if current.is_some_and(|token| own.iter().any(|id| self.can_open(&token, id))) {
                return Err("You chose that sheet with a different Google account than the one you're signed in with. Try again with the same account.".into());
            }
        }
        self.keep(&reply)
    }

    fn can_open(&self, token: &str, id: &str) -> bool {
        let url = format!("{}/{id}?fields=spreadsheetId", self.endpoints.sheets);
        self.http.get(url).bearer_auth(token).send().is_ok_and(|r| r.status().is_success())
    }

    fn keep(&mut self, reply: &TokenReply) -> Result<(), String> {
        let refresh = reply.refresh_token.as_ref().ok_or("Google didn't return a lasting sign-in. Try again.")?;
        self.store.save(refresh)?;
        self.remember(reply);
        Ok(())
    }

    fn exchange(&self, client: &OauthClient, grant: &Grant) -> Result<TokenReply, String> {
        let mut form = vec![
            ("grant_type", "authorization_code"),
            ("code", &grant.code),
            ("code_verifier", &grant.verifier),
            ("redirect_uri", &grant.redirect),
            ("client_id", &client.client_id),
        ];
        if let Some(secret) = &client.client_secret {
            form.push(("client_secret", secret));
        }
        let body = accept(self.http.post(&self.endpoints.token).form(&form).send().map_err(offline)?)?;
        let reply: TokenReply = serde_json::from_value(body).map_err(|e| e.to_string())?;
        if !reply.scope.split(' ').any(|s| s == SCOPE) {
            return Err("Google signed you in without permission to create sheets. Try again and allow it.".into());
        }
        Ok(reply)
    }

    /// Reads a sheet that a friend's copy of this app published.
    pub fn read(&mut self, client: &OauthClient, id: &str) -> Result<Sheet, String> {
        let (title, tabs) = self.cells(client, id, &TAB_IDS)?;
        Ok(Sheet { title: title.unwrap_or_else(|| "Friend".into()), tabs })
    }

    /// Whether someone changed one of this app's own sheets by hand, going by what is
    /// written in it. Only reads, so Google's "last edited" stays as it is.
    /// Returns what it found, to recognize the same thing later.
    pub fn changed(&mut self, client: &OauthClient, id: &str, tabs: &[Tab], canvases: &[Canvas]) -> Result<Option<String>, String> {
        let ids: Vec<i64> = TAB_IDS.into_iter().chain(CANVAS_IDS).collect();
        let (_, mut cells) = self.cells(client, id, &ids)?;
        let same = |canvas: &Canvas| cells.get(&canvas.id).is_some_and(|rows| canvas.spots.iter().all(|spot| {
            let wanted = match &spot.content {
                Content::Text(text) => text.clone(),
                Content::Colored(pieces) => pieces.iter().map(|(piece, _)| piece.as_str()).collect(),
                _ => return true,
            };
            let there = rows.get(spot.row).and_then(|r| r.get(spot.column)).map(plain).unwrap_or_default();
            there == plain(&json!(wanted))
        }));
        let drawn = canvases.iter().all(same);
        let there = cells.values().flatten().flatten().fold(Sha256::new(), |sum, cell| sum.chain_update(plain(cell)).chain_update("\u{1f}"));
        cells.retain(|tab, _| TAB_IDS.contains(tab));
        let sheet = Sheet { title: String::new(), tabs: cells };
        // What Google makes of the values was looked at when they were written.
        let whole = tabs.iter().all(|t| sheet.tabs.contains_key(&t.id)) && written_check(&sheet).is_some_and(|sum| sum == fingerprint(id, &sheet));
        Ok((!whole || !drawn).then(|| URL_SAFE_NO_PAD.encode(there.finalize())))
    }

    /// A request about one file in Drive. None when there is no such file, or none that
    /// this sign-in may see: Google doesn't tell those apart.
    fn file(&self, token: &str, method: reqwest::Method, path: &[&str], query: &[(&str, &str)], body: Option<Value>) -> Result<Option<Value>, String> {
        let mut url = url::Url::parse_with_params(&self.endpoints.drive, query).map_err(|e| e.to_string())?;
        url.path_segments_mut().map_err(|_| "That isn't a web address.")?.extend(path);
        let mut request = self.http.request(method, url).bearer_auth(token);
        if let Some(body) = body {
            request = request.json(&body);
        }
        let reply = request.send().map_err(offline)?;
        if reply.status().as_u16() == 404 {
            return Ok(None);
        }
        accept(reply).map(Some).map_err(|e| if e.contains("(403)") && e.contains("API has not been used") { NO_DRIVE.into() } else { e })
    }

    /// Whether a sheet was deleted. In the trash, the Sheets API still reads and writes it
    /// as if nothing happened.
    pub fn gone(&mut self, client: &OauthClient, id: &str) -> Result<Option<Gone>, String> {
        let token = self.access_token(client)?;
        Ok(match self.file(&token, reqwest::Method::GET, &[id], &[("fields", "trashed")], None)? {
            None => Some(Gone::Missing),
            Some(about) => (about["trashed"] == true).then_some(Gone::Trashed),
        })
    }

    /// Moves one of the person's own sheets to their trash. Everyone else loses access
    /// first, because Google lets them go on opening a file until the trash is emptied.
    /// Returns whether someone may still be able to open it.
    pub fn discard(&mut self, client: &OauthClient, id: &str) -> Result<bool, String> {
        use reqwest::Method;
        let token = self.access_token(client)?;
        let (mut others, mut page) = (Vec::new(), String::new());
        loop {
            let mut query = vec![("fields", "nextPageToken,permissions(id,role)"), ("pageSize", "100")];
            if !page.is_empty() {
                query.push(("pageToken", &page));
            }
            let found = self.file(&token, Method::GET, &[id, "permissions"], &query, None)?.ok_or(SHEET_GONE)?;
            let all = found["permissions"].as_array().into_iter().flatten().filter(|p| p["role"] != "owner");
            others.extend(all.filter_map(|p| p["id"].as_str().map(str::to_string)));
            match found["nextPageToken"].as_str() {
                Some(next) => page = next.to_string(),
                None => break,
            }
        }
        let mut open = false;
        for person in &others {
            match self.file(&token, Method::DELETE, &[id, "permissions", person], &[], None) {
                Ok(_) => {}
                // Access that comes with a shared folder can't be taken away here.
                Err(e) if e.contains("(403)") => open = true,
                Err(e) => return Err(e),
            }
        }
        self.file(&token, Method::PATCH, &[id], &[("fields", "trashed")], Some(json!({"trashed": true})))?.ok_or(SHEET_GONE)?;
        Ok(open)
    }

    /// The values in some of a spreadsheet's tabs, and its title.
    fn cells(&mut self, client: &OauthClient, id: &str, wanted: &[i64]) -> Result<(Option<String>, Cells), String> {
        let token = self.access_token(client)?;
        let get = |url: url::Url| -> Result<Value, String> {
            let reply = self.http.get(url).bearer_auth(&token).send().map_err(offline)?;
            if matches!(reply.status().as_u16(), 403 | 404) {
                return Err(TAKEN_BACK.into());
            }
            accept(reply)
        };
        let base = format!("{}/{id}", self.endpoints.sheets);
        let address = |path: &str, query: &[(&str, &str)]| {
            url::Url::parse_with_params(&format!("{base}{path}"), query).map_err(|e| e.to_string())
        };
        let about = get(address("", &[("fields", "properties.title,sheets.properties(sheetId,title)")])?)?;
        let title = about["properties"]["title"].as_str().map(str::to_string);
        let mut found = Cells::new();
        // Tabs are recognized by id, so a friend can rename them.
        let tabs: Vec<(i64, String)> = about["sheets"]
            .as_array()
            .into_iter()
            .flatten()
            .filter_map(|s| Some((s["properties"]["sheetId"].as_i64()?, s["properties"]["title"].as_str()?.to_string())))
            .filter(|(tab, _)| wanted.contains(tab))
            .collect();
        if tabs.is_empty() {
            return Ok((title, found));
        }
        // Whole tabs: one of them has more columns than there are letters.
        let ranges: Vec<String> = tabs.iter().map(|(_, title)| format!("'{}'", title.replace('\'', "''"))).collect();
        let mut query = vec![("valueRenderOption", "UNFORMATTED_VALUE")];
        query.extend(ranges.iter().map(|r| ("ranges", r.as_str())));
        let mut cells = get(address("/values:batchGet", &query)?)?;
        for ((tab, _), range) in tabs.iter().zip(cells["valueRanges"].as_array_mut().into_iter().flatten()) {
            found.insert(*tab, serde_json::from_value(range["values"].take()).unwrap_or_default());
        }
        Ok((title, found))
    }

    pub fn sign_out(&mut self) {
        if let Some(token) = self.store.load() {
            let _ = self.http.post(&self.endpoints.revoke).form(&[("token", token)]).send();
        }
        self.store.clear();
        self.access = None;
    }

    fn access_token(&mut self, client: &OauthClient) -> Result<String, String> {
        if let Some((token, until)) = &self.access {
            if Instant::now() < *until {
                return Ok(token.clone());
            }
        }
        let refresh = self.store.load().ok_or("Sign in to Google first.")?;
        let mut form = vec![
            ("grant_type", "refresh_token"),
            ("refresh_token", refresh.as_str()),
            ("client_id", &client.client_id),
        ];
        if let Some(secret) = &client.client_secret {
            form.push(("client_secret", secret));
        }
        let reply = self.http.post(&self.endpoints.token).form(&form).send().map_err(offline)?;
        if reply.status().as_u16() == 400 {
            let body: Value = reply.json().unwrap_or(Value::Null);
            if body["error"] == "invalid_grant" {
                self.store.clear();
                return Err(SIGNED_OUT.into());
            }
            return Err(format!("Google refused the sign-in: {}", body["error_description"].as_str().unwrap_or("no reason given")));
        }
        let reply: TokenReply = serde_json::from_value(accept(reply)?).map_err(|e| e.to_string())?;
        self.remember(&reply);
        Ok(reply.access_token)
    }

    /// Creates the sheet if needed, then replaces its contents in one step, so
    /// a reader never sees half an update. Returns the sheet's id.
    pub fn publish(
        &mut self,
        client: &OauthClient,
        sheet_id: Option<&str>,
        title: &str,
        tabs: &[Tab],
        canvases: &[Canvas],
        created: &mut dyn FnMut(&str),
    ) -> Result<String, String> {
        let token = self.access_token(client)?;
        let (id, about) = match sheet_id {
            Some(id) => {
                let url = format!("{}/{id}?fields=properties(importFunctionsExternalUrlAccessAllowed,locale),sheets(properties(sheetId,title),tables(tableId),protectedRanges(description),charts(chartId))", self.endpoints.sheets);
                let reply = self.http.get(url).bearer_auth(&token).send().map_err(offline)?;
                if reply.status().as_u16() == 404 {
                    return Err(SHEET_GONE.into());
                }
                let about = accept(reply)?;
                (id.to_string(), about)
            }
            None => {
                let titles = new_titles(&BTreeMap::new(), tabs, canvases);
                let ids = canvases.iter().map(|c| c.id).chain(tabs.iter().map(|t| t.id));
                let sheets: Vec<Value> = ids.map(|id| json!({"properties": {"sheetId": id, "title": titles[&id]}})).collect();
                let body = json!({"properties": {"title": title}, "sheets": sheets});
                let request = self.http.post(&self.endpoints.sheets).bearer_auth(&token).json(&body);
                let reply = accept(request.send().map_err(offline)?)?;
                let id = reply["spreadsheetId"].as_str().ok_or("Google didn't return the new sheet.")?.to_string();
                // Record it now, so a failure below can't lead to a second sheet.
                created(&id);
                (id, reply)
            }
        };
        let tabs = &with_check(&id, tabs);
        let url = format!("{}/{id}:batchUpdate", self.endpoints.sheets);
        let http = self.http.clone();
        let send = |requests: Vec<Value>| -> Result<Value, String> {
            accept(http.post(&url).bearer_auth(&token).json(&json!({"requests": requests})).send().map_err(offline)?)
        };
        if let Err(e) = send(update(&about, tabs, canvases)) {
            // Something was done to these tabs that gets in the way. New ones don't have it.
            if !e.contains("(400)") || send(start_over(&about, tabs, canvases)).is_err() {
                return Err(e);
            }
        }
        // In case Google gives something back in another way than it was written, which
        // friends would take for a change by hand.
        if let Ok((_, there)) = self.cells(client, &id, &TAB_IDS) {
            let sheet = Sheet { title: String::new(), tabs: there };
            let right = fingerprint(&id, &sheet);
            if written_check(&sheet).is_some_and(|sum| sum != right) {
                let _ = send(correct_check(tabs, &right));
            }
        }
        if !canvases.is_empty() && !pictures_allowed(&about) {
            // Saves everyone who opens the sheet from having to allow its pictures.
            // On its own, because the sheet is fine without it.
            let _ = send(vec![json!({"updateSpreadsheetProperties": {
                "properties": {"importFunctionsExternalUrlAccessAllowed": true},
                "fields": "importFunctionsExternalUrlAccessAllowed",
            }})]);
        }
        Ok(id)
    }
}

type Cells = BTreeMap<i64, Vec<Vec<Value>>>;

/// The checksum in a sheet, when all of its rows say the same.
fn written_check(sheet: &Sheet) -> Option<String> {
    let (header, rows) = sheet.tabs.get(&TAB_IDS[6])?.split_first()?;
    let at = header.iter().position(|h| h == CHECK)?;
    let mut sums = rows.iter().map(|r| r.get(at).and_then(Value::as_str));
    let first = sums.next()??;
    sums.all(|sum| sum == Some(first)).then(|| first.to_string())
}

fn correct_check(tabs: &[Tab], right: &str) -> Vec<Value> {
    let Some(t) = tabs.iter().find(|t| t.id == TAB_IDS[6]) else { return Vec::new() };
    let at = t.header.len() - 1;
    vec![json!({"updateCells": {
        "range": {"sheetId": t.id, "startRowIndex": 1, "endRowIndex": t.rows.len() + 1, "startColumnIndex": at, "endColumnIndex": at + 1},
        "rows": t.rows.iter().map(|_| json!({"values": [{"userEnteredValue": {"stringValue": right}}]})).collect::<Vec<_>>(),
        "fields": "userEnteredValue",
    }})]
}

fn ours(id: i64) -> bool {
    TAB_IDS.contains(&id) || CANVAS_IDS.contains(&id)
}

/// Everything that brings a spreadsheet up to date, whatever people did to it.
pub fn update(about: &Value, tabs: &[Tab], canvases: &[Canvas]) -> Vec<Value> {
    let sheets = || about["sheets"].as_array().into_iter().flatten().map(|s| (s["properties"]["sheetId"].as_i64().unwrap_or(0), s)).filter(|(id, _)| ours(*id));
    // Google's own tables don't go together with a filter. Their cells are written again.
    let mut out: Vec<Value> = sheets()
        .flat_map(|(_, s)| s["tables"].as_array().into_iter().flatten())
        .map(|t| json!({"deleteTable": {"tableId": t["tableId"]}}))
        .collect();
    out.extend(old_charts(about));
    out.extend(requests(&sheet_names(about), tabs, canvases, separator(about)));
    out.extend(canvases.iter().flat_map(charts));
    let guarded: BTreeSet<i64> = sheets().filter(|(_, s)| s["protectedRanges"].as_array().into_iter().flatten().any(|p| p["description"] == GUARD)).map(|(id, _)| id).collect();
    out.extend(guards(tabs, canvases, &guarded));
    out
}

/// The app's own charts, wherever someone moved them. They are made anew every time.
fn old_charts(about: &Value) -> Vec<Value> {
    let all = about["sheets"].as_array().into_iter().flatten().flat_map(|s| s["charts"].as_array().into_iter().flatten());
    all.filter_map(|c| c["chartId"].as_i64()).filter(|id| GRAPH_IDS.contains(id)).map(|id| json!({"deleteEmbeddedObject": {"objectId": id}})).collect()
}

/// What a page's charts are drawn from, in rows below the page that nobody sees: the
/// days, and then a row for each line.
fn numbers_below(canvas: &Canvas) -> Vec<Vec<Value>> {
    let value = |n: Value, pattern: &str, kind: &str| json!({"userEnteredValue": {"numberValue": n}, "userEnteredFormat": {"numberFormat": {"type": kind, "pattern": pattern}}});
    let name = |text: &str| json!({"userEnteredValue": {"stringValue": text}});
    let rows = |graph: &Graph| {
        let days = std::iter::once(name("Day")).chain(graph.days.iter().map(|day| value(json!(day + FIRST_DAY), "d mmm yyyy", "DATE"))).collect();
        let lines = graph.lines.iter().map(|line| {
            std::iter::once(name(&line.name)).chain(line.values.iter().map(|v| v.map_or(json!({}), |v| value(json!(v), "#,##0\"g\"", "NUMBER")))).collect()
        });
        std::iter::once(days).chain(lines.collect::<Vec<_>>()).collect::<Vec<Vec<Value>>>()
    };
    canvas.graphs.iter().flat_map(rows).collect()
}

/// Google's own charts, so that people can point at them. They are light, because Google
/// only draws the names at the side in dark letters.
fn charts(canvas: &Canvas) -> Vec<Value> {
    let mut row = canvas.rows.len();
    canvas.graphs.iter().map(|graph| {
        let source = |row: usize| json!({"sourceRange": {"sources": [{
            "sheetId": canvas.id, "startRowIndex": row, "endRowIndex": row + 1, "startColumnIndex": 0, "endColumnIndex": graph.days.len() + 1,
        }]}});
        let series: Vec<Value> = graph.lines.iter().enumerate().map(|(at, line)| json!({
            "series": source(row + 1 + at),
            "targetAxis": "LEFT_AXIS",
            "colorStyle": rgb(line.color),
            "lineStyle": {"width": 2, "type": "SOLID"},
        })).collect();
        let chart = json!({"addChart": {"chart": {
            "chartId": graph.id,
            "spec": {
                "title": graph.title,
                "titleTextFormat": {"fontFamily": "Figtree", "fontSize": 12, "bold": true, "foregroundColorStyle": rgb(0x24272B)},
                "fontName": "Figtree",
                "backgroundColorStyle": rgb(crate::visual::PAPER),
                "hiddenDimensionStrategy": "SHOW_ALL",
                "basicChart": {
                    "chartType": if graph.area { "AREA" } else { "LINE" },
                    "legendPosition": if graph.lines.len() > 1 { "TOP_LEGEND" } else { "NO_LEGEND" },
                    "headerCount": 1,
                    "axis": [{"position": "LEFT_AXIS", "viewWindowOptions": {"viewWindowMode": "EXPLICIT", "viewWindowMin": graph.bottom, "viewWindowMax": graph.top}}],
                    "domains": [{"domain": source(row)}],
                    "series": series,
                },
            },
            "position": {"overlayPosition": {
                "anchorCell": {"sheetId": canvas.id, "rowIndex": graph.row, "columnIndex": graph.column},
                "widthPixels": graph.width, "heightPixels": graph.height,
            }},
        }}});
        row += graph.lines.len() + 1;
        chart
    }).collect()
}

const GUARD: &str = "Character Sheets fills in this tab. Changes made by hand are lost with the next update.";

/// Google asks "are you sure" before someone changes these tabs by hand.
fn guards(tabs: &[Tab], canvases: &[Canvas], guarded: &BTreeSet<i64>) -> Vec<Value> {
    let ids = canvases.iter().map(|c| c.id).chain(tabs.iter().map(|t| t.id)).filter(|id| !guarded.contains(id));
    ids.map(|id| json!({"addProtectedRange": {"protectedRange": {"range": {"sheetId": id}, "description": GUARD, "warningOnly": true}}})).collect()
}

/// Makes the app's own tabs anew and leaves the others alone. Loses nothing but how
/// people arranged them.
pub fn start_over(about: &Value, tabs: &[Tab], canvases: &[Canvas]) -> Vec<Value> {
    const FOR_NOW: i64 = 71_999;
    let (mine, others): (BTreeMap<_, _>, BTreeMap<_, _>) = sheet_names(about).into_iter().partition(|(id, _)| ours(*id));
    let mut title = String::from("Updating");
    while others.values().chain(mine.values()).any(|t| t.eq_ignore_ascii_case(&title)) {
        title.push('.');
    }
    // A spreadsheet can't be without tabs, not even in between.
    let mut out = vec![json!({"addSheet": {"properties": {"sheetId": FOR_NOW, "title": title}}})];
    out.extend(old_charts(about));
    out.extend(mine.keys().map(|id| json!({"deleteSheet": {"sheetId": id}})));
    let mut there = others;
    there.insert(FOR_NOW, title);
    out.extend(requests(&there, tabs, canvases, separator(about)));
    out.extend(canvases.iter().flat_map(charts));
    out.extend(guards(tabs, canvases, &BTreeSet::new()));
    out.push(json!({"deleteSheet": {"sheetId": FOR_NOW}}));
    out
}

/// The tabs a spreadsheet has: their ids, and what they are called now.
fn sheet_names(spreadsheet: &Value) -> BTreeMap<i64, String> {
    let sheets = spreadsheet["sheets"].as_array().into_iter().flatten();
    // Google leaves the id out when it is 0.
    sheets.map(|s| (s["properties"]["sheetId"].as_i64().unwrap_or(0), s["properties"]["title"].as_str().unwrap_or_default().to_string())).collect()
}

/// What to call the tabs that aren't there yet. Google refuses a whole update when two
/// tabs have the same name, whatever the case, and people can add and rename tabs.
fn new_titles(existing: &BTreeMap<i64, String>, tabs: &[Tab], canvases: &[Canvas]) -> BTreeMap<i64, String> {
    let mut taken: BTreeSet<String> = existing.values().map(|title| title.to_lowercase()).collect();
    let all = canvases.iter().map(|c| (c.id, c.title)).chain(tabs.iter().map(|t| (t.id, t.title)));
    let mut titles = BTreeMap::new();
    for (id, title) in all.filter(|(id, _)| !existing.contains_key(id)) {
        let mut free = title.to_string();
        for number in 2.. {
            if taken.insert(free.to_lowercase()) {
                break;
            }
            free = format!("{title} ({number})");
        }
        titles.insert(id, free);
    }
    titles
}

fn pictures_allowed(spreadsheet: &Value) -> bool {
    spreadsheet["properties"]["importFunctionsExternalUrlAccessAllowed"].as_bool().unwrap_or(false)
}

/// What goes between the parts of a formula. Google takes a semicolon in every
/// language, and a comma where that isn't the decimal sign, as in English.
fn separator(spreadsheet: &Value) -> char {
    let locale = spreadsheet["properties"]["locale"].as_str().unwrap_or("en_US");
    if locale.starts_with("en") && locale != "en_ZA" { ',' } else { ';' }
}

fn rgb(hex: u32) -> Value {
    let part = |shift: u32| ((hex >> shift) & 0xFF) as f64 / 255.0;
    json!({"rgbColor": {"red": part(16), "green": part(8), "blue": part(0)}})
}

/// The game's quality colors, darkened to stay readable on white.
fn quality_color(quality: Option<i64>) -> u32 {
    match quality {
        Some(0) => 0x7A7A7A,
        Some(2) => 0x14801F,
        Some(3) => 0x0060C0,
        Some(4) => 0x8B2FC9,
        Some(5) => 0xC25F00,
        _ => 0x222222,
    }
}

/// Class colors, darkened the same way.
fn class_color(class: &str) -> u32 {
    match class {
        "Warrior" => 0x8A5A2B,
        "Paladin" => 0xB8447E,
        "Hunter" => 0x4F7A1F,
        "Rogue" => 0x8A7400,
        "Shaman" => 0x0058C4,
        "Mage" => 0x0A7C9E,
        "Warlock" => 0x5B52C4,
        "Druid" => 0xC25A00,
        _ => 0x222222,
    }
}

/// What differs from cell to cell. What all of them share is set at once, which
/// keeps an update small.
fn cell(c: &Cell, column: &str) -> Value {
    // Always plain values, never formulas, so an item or guild name can't run
    // anything in the sheet.
    match c {
        Cell::Text(s) if s.is_empty() => json!({}),
        Cell::Text(s) => {
            let color = match s.as_str() {
                _ if column == "Class" => class_color(s),
                NOT_SHARED | NOT_RECORDED | EMPTY if column != "Character" => 0x9AA0A6,
                _ => return json!({"userEnteredValue": {"stringValue": s}}),
            };
            json!({"userEnteredValue": {"stringValue": s}, "userEnteredFormat": {"textFormat": {"foregroundColorStyle": rgb(color)}}})
        }
        // The bare number is the same, and there can be thousands.
        Cell::Number(n) if ["Level", QUEST_NUMBER].contains(&column) => json!({"userEnteredValue": {"numberValue": n}}),
        Cell::Number(n) => {
            let pattern = if column == "Gold" { "#,##0.00\"g\"" } else { "#,##0" };
            json!({
                "userEnteredValue": {"numberValue": n},
                "userEnteredFormat": {"numberFormat": {"type": "NUMBER", "pattern": pattern}},
            })
        }
        Cell::Day(day) => json!({
            "userEnteredValue": {"numberValue": day + FIRST_DAY},
            "userEnteredFormat": {"numberFormat": {"type": "DATE", "pattern": "d mmm yyyy"}, "horizontalAlignment": "LEFT"},
        }),
        Cell::Quest(s, id) => json!({
            "userEnteredValue": {"stringValue": s},
            "userEnteredFormat": {"textFormat": {"link": {"uri": quests::link(*id)}}},
        }),
        Cell::Item(s, quality) => json!({
            "userEnteredValue": {"stringValue": s},
            "userEnteredFormat": {"textFormat": {"bold": true, "foregroundColorStyle": rgb(quality_color(*quality))}},
        }),
    }
}

/// Columns that hold more text than fits, by how wide they are instead.
fn fixed_width(column: &str) -> Option<i64> {
    match column {
        "Details" | "Objectives" => Some(420),
        "Materials" => Some(320),
        "Who can make it" => Some(260),
        _ => None,
    }
}

/// Also what the app never writes, to clear what people put there.
const ALL_OF_A_CELL: &str = "userEnteredValue,userEnteredFormat,textFormatRuns,note,dataValidation,pivotTable";

/// One of the tabs with pictures. Every cell is written, so nothing old stays.
fn draw(new: Option<&String>, at: usize, canvas: &Canvas, between: char, out: &mut Vec<Value>) {
    let below = numbers_below(canvas);
    let wide = below.iter().map(Vec::len).max().unwrap_or(0).max(canvas.columns.len());
    let grid = json!({"rowCount": canvas.rows.len() + below.len(), "columnCount": wide, "hideGridlines": true});
    let look = json!({"sheetId": canvas.id, "index": at, "title": new, "gridProperties": grid, "tabColorStyle": rgb(0xE0B040)});
    if new.is_none() {
        // Merged cells would be in the way of a smaller grid.
        out.push(json!({"unmergeCells": {"range": {"sheetId": canvas.id}}}));
        out.push(json!({"clearBasicFilter": {"sheetId": canvas.id}}));
        out.push(json!({"updateSheetProperties": {
            "properties": look,
            "fields": "tabColorStyle,gridProperties(rowCount,columnCount,frozenRowCount,frozenColumnCount,hideGridlines)",
        }}));
    } else {
        out.push(json!({"addSheet": {"properties": look}}));
    }
    let mut cells = vec![vec![json!({"userEnteredFormat": {"backgroundColorStyle": rgb(BACK)}}); canvas.columns.len()]; canvas.rows.len()];
    let mut merged = Vec::new();
    for spot in &canvas.spots {
        let last = spot.row + spot.rows - 1;
        for (at, row) in cells.iter_mut().enumerate().take(last + 1).skip(spot.row) {
            for cell in &mut row[spot.column..spot.column + spot.columns] {
                let format = &mut cell["userEnteredFormat"];
                if let Some(fill) = spot.fill {
                    format["backgroundColorStyle"] = rgb(fill);
                }
                if let Some(color) = spot.underline.filter(|_| at == last) {
                    format["borders"] = json!({"bottom": {"style": "SOLID_MEDIUM", "colorStyle": rgb(color)}});
                }
            }
        }
        let cell = &mut cells[spot.row][spot.column];
        match &spot.content {
            Content::Fill => continue,
            // Plain values, so a name can't run anything in the sheet.
            Content::Text(text) => cell["userEnteredValue"] = json!({"stringValue": text}),
            Content::Colored(pieces) => {
                // Google counts letters in UTF-16.
                let (mut text, mut at, mut runs) = (String::new(), 0, Vec::new());
                for (piece, color) in pieces.iter().filter(|(piece, _)| !piece.is_empty()) {
                    runs.push(json!({"startIndex": at, "format": {"foregroundColorStyle": rgb(*color)}}));
                    at += piece.encode_utf16().count();
                    text.push_str(piece);
                }
                cell["userEnteredValue"] = json!({"stringValue": text});
                cell["textFormatRuns"] = json!(runs);
            }
            Content::Bar(filled) => {
                cell["userEnteredValue"] = json!({"stringValue": "■".repeat(BAR)});
                let run = |start: usize, color: u32| json!({"startIndex": start, "format": {"foregroundColorStyle": rgb(color)}});
                cell["textFormatRuns"] = match *filled {
                    0 => json!([run(0, BAR_REST)]),
                    BAR.. => json!([run(0, spot.color)]),
                    some => json!([run(0, spot.color), run(some, BAR_REST)]),
                };
            }
            Content::Level(done, rested, over) => {
                let more = if *over > 0 { format!("  +{over}%") } else { String::new() };
                cell["userEnteredValue"] = json!({"stringValue": "■".repeat(BAR) + &more});
                let end = if *over > 0 { BAR + 1 } else { BAR };
                let pieces = [(0, spot.color), (*done, REST), (done + rested, BAR_REST), (BAR, REST)];
                // Two can't start at the same letter, and none after the last.
                let runs = pieces.iter().enumerate().filter(|(at, (start, _))| *start < end && pieces.get(at + 1).is_none_or(|next| next.0 > *start));
                cell["textFormatRuns"] = runs.map(|(_, (start, color))| json!({"startIndex": start, "format": {"foregroundColorStyle": rgb(*color)}})).collect();
            }
            // The only formulas in a sheet. Their addresses are made of numbers
            // the app checked.
            Content::Picture(address) => cell["userEnteredValue"] = json!({"formulaValue": format!("=IFERROR(IMAGE(\"{address}\"))")}),
            Content::Figure(address) => {
                // Way 4 is a size of our own. The cell shows the middle of it.
                let [width, height] = FIGURE;
                let formula = format!("=IFERROR(IMAGE(\"{address}\"{between}4{between}{height}{between}{width}))");
                cell["userEnteredValue"] = json!({"formulaValue": formula});
            }
        }
        let format = &mut cell["userEnteredFormat"];
        format["horizontalAlignment"] = json!(["LEFT", "CENTER", "RIGHT"][spot.across]);
        format["verticalAlignment"] = json!(["TOP", "MIDDLE", "BOTTOM"][spot.down]);
        format["wrapStrategy"] = json!("CLIP");
        format["padding"] = json!({"top": 0, "right": 0, "bottom": 0, "left": 0});
        format["textFormat"] = json!({
            "foregroundColorStyle": rgb(spot.color),
            "fontFamily": if spot.display { "Marcellus" } else { "Figtree" },
            "fontSize": spot.size,
            "bold": spot.bold,
        });
        if let Some(note) = &spot.note {
            cell["note"] = json!(note);
        }
        if spot.rows * spot.columns > 1 {
            merged.push(json!({"mergeCells": {"mergeType": "MERGE_ALL", "range": {
                "sheetId": canvas.id,
                "startRowIndex": spot.row, "endRowIndex": spot.row + spot.rows,
                "startColumnIndex": spot.column, "endColumnIndex": spot.column + spot.columns,
            }}}));
        }
    }
    cells.extend(below.iter().cloned());
    let rows: Vec<Value> = cells.into_iter().map(|values| json!({"values": values})).collect();
    out.push(json!({"updateCells": {
        "range": {"sheetId": canvas.id},
        "rows": rows,
        "fields": ALL_OF_A_CELL,
    }}));
    out.extend(merged);
    for (dimension, sizes) in [("COLUMNS", &canvas.columns), ("ROWS", &canvas.rows)] {
        // Neighbors of one size go together, which keeps the update short.
        let mut start = 0;
        for same in sizes.chunk_by(|a, b| a == b) {
            out.push(json!({"updateDimensionProperties": {
                "range": {"sheetId": canvas.id, "dimension": dimension, "startIndex": start, "endIndex": start + same.len()},
                "properties": {"pixelSize": same[0], "hiddenByUser": false},
                "fields": "pixelSize,hiddenByUser",
            }}));
            start += same.len();
        }
    }
    for (dimension, start, end) in [("COLUMNS", canvas.columns.len(), wide), ("ROWS", canvas.rows.len(), canvas.rows.len() + below.len())] {
        if end > start {
            out.push(json!({"updateDimensionProperties": {
                "range": {"sheetId": canvas.id, "dimension": dimension, "startIndex": start, "endIndex": end},
                "properties": {"hiddenByUser": true},
                "fields": "hiddenByUser",
            }}));
        }
    }
}

/// `existing` are the tabs that are there now, with their names.
pub fn requests(existing: &BTreeMap<i64, String>, tabs: &[Tab], canvases: &[Canvas], between: char) -> Vec<Value> {
    let titles = new_titles(existing, tabs, canvases);
    let mut out = Vec::new();
    // At least one tab has to be visible when others are deleted, and it's the one to open.
    if let Some(id) = canvases.iter().map(|c| c.id).chain(tabs.iter().map(|t| t.id)).next().filter(|id| existing.contains_key(id)) {
        out.push(json!({"updateSheetProperties": {"properties": {"sheetId": id, "hidden": false}, "fields": "hidden"}}));
    }
    for (at, canvas) in canvases.iter().enumerate() {
        draw(titles.get(&canvas.id), at, canvas, between, &mut out);
    }
    for tab in tabs {
        let columns = tab.header.len();
        let range = |start: usize, end: usize| json!({"sheetId": tab.id, "dimension": "COLUMNS", "startIndex": start, "endIndex": end});
        let grid = json!({
            "rowCount": tab.rows.len().max(1) + 1,
            "columnCount": columns,
            "frozenRowCount": 1,
            "frozenColumnCount": 1,
            "hideGridlines": true,
        });
        let look = json!({"sheetId": tab.id, "title": titles.get(&tab.id), "gridProperties": grid, "tabColorStyle": rgb(0x9AA0A6)});
        if existing.contains_key(&tab.id) {
            // A filter can't go over merged cells.
            out.push(json!({"unmergeCells": {"range": {"sheetId": tab.id}}}));
            out.push(json!({"updateSheetProperties": {
                "properties": look,
                "fields": "tabColorStyle,gridProperties(rowCount,columnCount,frozenRowCount,frozenColumnCount,hideGridlines)",
            }}));
        } else {
            out.push(json!({"addSheet": {"properties": look}}));
        }
        let header: Vec<Value> = tab
            .header
            .iter()
            .enumerate()
            .map(|(i, h)| {
                let number = tab.rows.iter().any(|r| matches!(r[i], Cell::Number(_)));
                json!({
                    "userEnteredValue": {"stringValue": h},
                    "userEnteredFormat": {
                        "backgroundColorStyle": rgb(0x24272B),
                        "horizontalAlignment": if number { "RIGHT" } else { "LEFT" },
                        "verticalAlignment": "MIDDLE",
                        "textFormat": {"bold": true, "foregroundColorStyle": rgb(0xFFFFFF)},
                    },
                })
            })
            .collect();
        let mut rows = vec![json!({"values": header})];
        rows.extend(tab.rows.iter().map(|r| {
            json!({"values": r.iter().zip(&tab.header).map(|(c, column)| cell(c, column)).collect::<Vec<_>>()})
        }));
        // Covers the whole tab, so cells not listed here are cleared.
        out.push(json!({"updateCells": {
            "range": {"sheetId": tab.id},
            "rows": rows,
            "fields": ALL_OF_A_CELL,
        }}));
        // A line under every row instead of stripes, so sorting keeps it neat.
        out.push(json!({"repeatCell": {
            "range": {"sheetId": tab.id, "startRowIndex": 1},
            "cell": {"userEnteredFormat": {
                "verticalAlignment": "MIDDLE",
                "wrapStrategy": "CLIP",
                "borders": {"bottom": {"style": "SOLID", "colorStyle": rgb(0xE6E8EB)}},
            }},
            "fields": "userEnteredFormat(verticalAlignment,wrapStrategy,borders)",
        }}));
        out.push(json!({"repeatCell": {
            "range": {"sheetId": tab.id, "startRowIndex": 1, "startColumnIndex": 0, "endColumnIndex": 1},
            "cell": {"userEnteredFormat": {"textFormat": {"bold": true}}},
            "fields": "userEnteredFormat.textFormat.bold",
        }}));
        out.push(json!({"setBasicFilter": {"filter": {"range": {"sheetId": tab.id}}}}));
        for (start, height) in [(0, 34), (1, 27)] {
            out.push(json!({"updateDimensionProperties": {
                "range": {"sheetId": tab.id, "dimension": "ROWS", "startIndex": start, "endIndex": if start == 0 { 1 } else { tab.rows.len().max(1) + 1 }},
                "properties": {"pixelSize": height, "hiddenByUser": false},
                "fields": "pixelSize,hiddenByUser",
            }}));
        }
        // A column that was hidden before can hold something else by now.
        out.push(json!({"updateDimensionProperties": {
            "range": range(0, columns),
            "properties": {"hiddenByUser": false},
            "fields": "hiddenByUser",
        }}));
        out.push(json!({"autoResizeDimensions": {"dimensions": range(0, columns)}}));
        for (i, column) in tab.header.iter().enumerate() {
            let (properties, fields) = if FOR_THE_APP.contains(column) {
                (json!({"hiddenByUser": true}), "hiddenByUser")
            } else if let Some(width) = fixed_width(column) {
                (json!({"pixelSize": width}), "pixelSize")
            } else {
                continue;
            };
            out.push(json!({"updateDimensionProperties": {"range": range(i, i + 1), "properties": properties, "fields": fields}}));
        }
    }
    // Turning a section off has to take its data out of the sheet as well.
    let wanted = |id: i64| tabs.iter().any(|t| t.id == id) || canvases.iter().any(|c| c.id == id);
    for id in TAB_IDS.into_iter().chain(CANVAS_IDS) {
        if existing.contains_key(&id) && !wanted(id) {
            out.push(json!({"deleteSheet": {"sheetId": id}}));
        }
    }
    out
}

/// A sign-in in progress: open `url` in the browser, then `wait` for the answer.
pub struct SignIn {
    pub url: String,
    listener: TcpListener,
    state: String,
    verifier: String,
    redirect: String,
    /// The person also chooses files in Google's window.
    picks: bool,
}

pub struct Grant {
    /// The files the person chose, when they were asked to.
    pub picked: Vec<String>,
    code: String,
    verifier: String,
    redirect: String,
}

impl SignIn {
    /// A sign-in where the person also chooses friends' sheets in Google's own
    /// file window. That is what lets this app open exactly those files. With
    /// `only`, the window shows just that file.
    pub fn start_pick(endpoints: &Endpoints, client: &OauthClient, only: Option<&str>) -> Result<SignIn, String> {
        let mut sign_in = SignIn::start(endpoints, client)?;
        let mut url = url::Url::parse(&sign_in.url).map_err(|e| e.to_string())?;
        url.query_pairs_mut()
            .append_pair("trigger_onepick", "true")
            .append_pair("allow_multiple", "true")
            .append_pair("mimetypes", "application/vnd.google-apps.spreadsheet");
        if let Some(id) = only {
            url.query_pairs_mut().append_pair("file_ids", id);
        }
        sign_in.url = url.into();
        sign_in.picks = true;
        Ok(sign_in)
    }

    pub fn start(endpoints: &Endpoints, client: &OauthClient) -> Result<SignIn, String> {
        let listener = TcpListener::bind("127.0.0.1:0").map_err(|e| format!("Couldn't start the sign-in: {e}"))?;
        let port = listener.local_addr().map_err(|e| e.to_string())?.port();
        let redirect = format!("http://127.0.0.1:{port}");
        let (state, verifier) = (random(24)?, random(48)?);
        let challenge = URL_SAFE_NO_PAD.encode(Sha256::digest(&verifier));
        let url = url::Url::parse_with_params(
            &endpoints.auth,
            [
                ("response_type", "code"),
                ("client_id", client.client_id.as_str()),
                ("redirect_uri", redirect.as_str()),
                ("scope", SCOPE),
                ("code_challenge", challenge.as_str()),
                ("code_challenge_method", "S256"),
                ("state", state.as_str()),
                ("access_type", "offline"),
                ("prompt", "consent"),
            ],
        )
        .map_err(|e| e.to_string())?;
        Ok(SignIn { url: url.into(), listener, state, verifier, redirect, picks: false })
    }

    /// Waits until Google sends the person back, or `stop` says they gave up here.
    pub fn wait(self, stop: &AtomicBool) -> Result<Grant, String> {
        self.listener.set_nonblocking(true).map_err(|e| e.to_string())?;
        let deadline = Instant::now() + SIGN_IN_TIMEOUT;
        while Instant::now() < deadline {
            if stop.load(Ordering::Relaxed) {
                return Err("Cancelled.".into());
            }
            let Ok((mut stream, _)) = self.listener.accept() else {
                std::thread::sleep(Duration::from_millis(100));
                continue;
            };
            let _ = stream.set_nonblocking(false);
            let _ = stream.set_read_timeout(Some(Duration::from_secs(5)));
            let mut line = String::new();
            if BufReader::new(&stream).read_line(&mut line).is_err() {
                continue;
            }
            let path = line.split(' ').nth(1).unwrap_or("/");
            let Ok(url) = url::Url::parse(&self.redirect).and_then(|base| base.join(path)) else {
                continue;
            };
            let param = |name: &str| url.query_pairs().find(|(k, _)| k == name).map(|(_, v)| v.into_owned());
            // Ignore anything that isn't Google answering this sign-in, such as
            // the browser asking for an icon.
            if param("state").as_deref() != Some(&self.state) {
                let _ = stream.write_all(b"HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n");
                continue;
            }
            let code = param("code");
            let picked: Vec<String> = param("picked_file_ids").unwrap_or_default().split(',').filter(|id| valid_id(id)).map(String::from).collect();
            let message = if self.picks && picked.is_empty() {
                "No sheet was chosen. Go back to Character Sheets to see what you can do. You can close this tab."
            } else if code.is_some() {
                "You're signed in. You can close this tab and go back to Character Sheets."
            } else {
                "Sign-in was cancelled. You can close this tab."
            };
            let page = format!(
                "<!doctype html><meta charset=utf-8><title>Character Sheets</title>\
                 <body style=\"font:18px system-ui;background:#0f1420;color:#e8e3d3;display:grid;place-items:center;height:90vh\"><p>{message}</p>"
            );
            let _ = write!(
                stream,
                "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{page}",
                page.len()
            );
            return match code {
                Some(code) => Ok(Grant {
                    picked,
                    code, verifier: self.verifier,
                    redirect: self.redirect,
                }),
                None if self.picks => Err(NOTHING_CHOSEN.into()),
                None => Err("Sign-in was cancelled.".into()),
            };
        }
        Err("Sign-in timed out. Try again.".into())
    }
}
