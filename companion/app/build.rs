use std::{env, fs, path::Path};

/// Builds the app's Google client into the program, so nobody who uses the app
/// has to know it exists. Without the file the app still builds, but can't
/// connect to Google.
fn main() {
    let source = "../../secrets/google-client.json";
    println!("cargo:rerun-if-changed={source}");
    let client = fs::read_to_string(source).unwrap_or_default();
    if client.is_empty() {
        println!("cargo:warning=secrets/google-client.json is missing: this build can't connect to Google");
    }
    let target = Path::new(&env::var("OUT_DIR").unwrap()).join("google-client.json");
    fs::write(target, client).unwrap();
    tauri_build::build()
}
