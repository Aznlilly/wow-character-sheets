//! What differs between desktops: opening the browser, the tray and the list of apps.
//! On Windows the system does all of this for the app.
use tauri::AppHandle;

#[cfg(not(target_os = "linux"))]
mod system {
    use super::AppHandle;
    use std::path::Path;
    use tauri_plugin_opener::OpenerExt;

    pub fn prepare() {}

    pub fn keep_current(_: &AppHandle) {}

    pub fn open_url(handle: &AppHandle, url: &str) -> Result<(), String> {
        handle.opener().open_url(url, None::<&str>).map_err(|e| e.to_string())
    }

    pub fn has_tray() -> bool {
        true
    }

    pub fn in_app_menu(_: &Path) -> Option<bool> {
        None
    }

    pub fn set_app_menu(_: &Path, _: bool) -> Result<(), String> {
        Ok(())
    }
}

#[cfg(target_os = "linux")]
mod system {
    use super::AppHandle;
    use std::fs;
    use std::path::{Path, PathBuf};
    use std::process::{Command, Stdio};
    use std::time::Duration;
    use tauri::Manager;
    use tauri_plugin_autostart::ManagerExt;

    /// What the window calls itself. A desktop finds its icon by a file of the same name.
    const ID: &str = "character-sheets";
    const ICON: &[u8] = include_bytes!("../icons/icon.png");

    /// The browser engine can't share pictures with NVIDIA's driver on many computers,
    /// and then the window stays empty. Going without costs a little speed.
    pub fn prepare() {
        const SHARING: &str = "WEBKIT_DISABLE_DMABUF_RENDERER";
        if Path::new("/proc/driver/nvidia").exists() && std::env::var_os(SHARING).is_none() {
            std::env::set_var(SHARING, "1");
        }
    }

    /// The file may have been moved since these were made.
    pub fn keep_current(handle: &AppHandle) {
        let launch = handle.autolaunch();
        if launch.is_enabled().unwrap_or(false) {
            let _ = launch.enable();
        }
        if let Some(program) = handle.state::<crate::state::App>().program().filter(|_| entry().is_some_and(|e| e.exists())) {
            let _ = set_app_menu(&program, true);
        }
    }

    pub fn open_url(_: &AppHandle, url: &str) -> Result<(), String> {
        let mut last = String::new();
        for (program, first) in [("xdg-open", None), ("gio", Some("open"))] {
            let mut command = Command::new(program);
            sheets_core::linux::like_the_desktop(&mut command);
            match command.args(first).arg(url).stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).spawn() {
                Ok(mut opening) => {
                    // It ends soon, or stays for as long as the browser does.
                    std::thread::spawn(move || opening.wait());
                    return Ok(());
                }
                Err(e) => last = format!("{program}: {e}"),
            }
        }
        Err(last)
    }

    /// Whether this desktop shows tray icons. GNOME doesn't without an extension.
    pub fn has_tray() -> bool {
        use dbus::blocking::{stdintf::org_freedesktop_dbus::Properties, Connection};
        const WATCHER: &str = "org.kde.StatusNotifierWatcher";
        let Ok(bus) = Connection::new_session() else { return false };
        let watcher = bus.with_proxy(WATCHER, "/StatusNotifierWatcher", Duration::from_millis(500));
        watcher.get(WATCHER, "IsStatusNotifierHostRegistered").unwrap_or(false)
    }

    fn data_home() -> Option<PathBuf> {
        let chosen = std::env::var_os("XDG_DATA_HOME").map(PathBuf::from).filter(|p| p.is_absolute());
        chosen.or_else(|| Some(PathBuf::from(std::env::var_os("HOME")?).join(".local/share")))
    }

    fn entry() -> Option<PathBuf> {
        Some(data_home()?.join("applications").join(format!("{ID}.desktop")))
    }

    pub fn in_app_menu(_: &Path) -> Option<bool> {
        Some(entry()?.exists())
    }

    /// A path the way these files want it: quoted, and with their special characters
    /// escaped twice, once for the text and once for the quotes.
    pub fn quoted(program: &str) -> String {
        let escaped: String = program.chars().flat_map(|c| if "\"`$\\".contains(c) { vec!['\\', c] } else { vec![c] }).collect();
        format!("\"{}\"", escaped.replace('\\', "\\\\").replace('%', "%%"))
    }

    pub fn set_app_menu(program: &Path, on: bool) -> Result<(), String> {
        let explain = |e: std::io::Error| format!("Couldn't change the app menu: {e}");
        let (entry, data) = entry().zip(data_home()).ok_or("Couldn't find your home folder.")?;
        let icon = data.join("icons/hicolor/512x512/apps").join(format!("{ID}.png"));
        if !on {
            let _ = fs::remove_file(icon);
            return fs::remove_file(entry).map_err(explain);
        }
        let program = program.to_str().filter(|p| !p.contains('\n')).ok_or("The app is in a folder with an odd name. Move it somewhere else first.")?;
        let text = format!(
            "[Desktop Entry]\nType=Application\nName=Character Sheets\nComment=Your World of Warcraft: Forever characters\nExec={}\nIcon={ID}\nCategories=Utility;\nStartupWMClass={ID}\nTerminal=false\n",
            quoted(program)
        );
        if fs::read_to_string(&entry).is_ok_and(|old| old == text) && icon.exists() {
            return Ok(());
        }
        for (file, content) in [(&icon, ICON), (&entry, text.as_bytes())] {
            fs::create_dir_all(file.parent().unwrap_or(&data)).map_err(explain)?;
            fs::write(file, content).map_err(explain)?;
        }
        Ok(())
    }

    #[cfg(test)]
    #[test]
    fn odd_folders_survive_in_the_app_menu() {
        assert_eq!(quoted("/opt/My Apps/a.AppImage"), "\"/opt/My Apps/a.AppImage\"");
        assert_eq!(quoted("/a$b/100%"), "\"/a\\\\$b/100%%\"");
    }
}

pub use system::*;
