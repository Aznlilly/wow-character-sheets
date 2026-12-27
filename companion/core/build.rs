use std::{env, fmt::Write, fs, path::Path};

/// Builds the whole addon folder into the program, pictures and fonts included,
/// so the app can install it and there is nothing else to download.
fn main() {
    let root = Path::new(&env::var("CARGO_MANIFEST_DIR").unwrap()).join("../../addon/CharacterSheets");
    let mut list = String::from("[\n");
    for folder in ["", "Media"] {
        let folder_path = root.join(folder);
        println!("cargo:rerun-if-changed={}", folder_path.display());
        let mut names: Vec<_> = fs::read_dir(&folder_path)
            .unwrap()
            .map(|entry| entry.unwrap())
            .filter(|entry| entry.file_type().unwrap().is_file())
            .map(|entry| entry.file_name().into_string().unwrap())
            .collect();
        names.sort();
        for name in names {
            let path = folder_path.join(&name);
            println!("cargo:rerun-if-changed={}", path.display());
            let inside = if folder.is_empty() { name } else { format!("{folder}/{name}") };
            writeln!(list, "    ({inside:?}, include_bytes!({:?})),", path.to_str().unwrap()).unwrap();
        }
    }
    list.push(']');
    fs::write(Path::new(&env::var("OUT_DIR").unwrap()).join("addon.rs"), list).unwrap();
}
