//! Prints a saved file the way the app's window receives it.
fn main() {
    let path = std::env::args().nth(1).expect("path to CharacterSheets.lua");
    let source = std::fs::read(path).expect("readable file");
    let data = sheets_core::model::Data::from_lua(&source).expect("addon data");
    println!("{}", serde_json::to_string(&data).unwrap());
}
