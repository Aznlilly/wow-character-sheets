#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

mod desktop;
mod state;

use sheets_core::google::SignIn;
use sheets_core::locate;
use sheets_core::share::Share;
use sheets_core::updates::SELF_CHECK;
use state::{App, Preview, View};
use std::sync::atomic::Ordering;
use std::time::Duration;
use tauri::menu::{Menu, MenuItem};
use tauri::tray::{MouseButton, MouseButtonState, TrayIconBuilder, TrayIconEvent};
use tauri::{AppHandle, Emitter, Manager, State, WindowEvent};
use tauri_plugin_autostart::ManagerExt;
use tauri_plugin_dialog::DialogExt;

type Reply<T> = Result<T, String>;

/// Off the main thread, because the password store on Linux may ask for a password first.
#[tauri::command(async)]
fn view(app: State<App>) -> View {
    app.view()
}

#[tauri::command(async)]
fn choose_game(handle: AppHandle, app: State<App>) -> Reply<()> {
    let Some(picked) = handle.dialog().file().set_title("Choose your World of Warcraft folder").blocking_pick_folder() else {
        return Ok(());
    };
    let path = picked.into_path().map_err(|e| e.to_string())?;
    let game = locate::forever_folder(&path)
        .ok_or("That folder doesn't contain WoW: Forever. Choose the folder that has \"_forever_\" in it.")?;
    app.set_game(game)
}

#[tauri::command(async)]
fn accept_lost(app: State<App>) -> Reply<()> {
    app.accept_lost()
}

#[tauri::command(async)]
fn save_account(app: State<App>, id: String, name: String, used: bool) -> Reply<()> {
    app.save_account(&id, &name, used)
}

#[tauri::command(async)]
fn install_addon(app: State<App>) -> Reply<()> {
    app.install_addon()
}

/// Whether anything is wrong is in the view, next to the versions.
#[tauri::command(async)]
fn look_for_updates(app: State<App>) -> Reply<()> {
    app.check_now()
}

#[tauri::command(async)]
fn set_update_hours(app: State<App>, hours: u64) -> Reply<()> {
    app.set_update_hours(hours)
}

#[tauri::command(async)]
fn restart(handle: AppHandle) -> Reply<()> {
    start_new_version(&handle, false)
}

const AFTER_UPDATE: &str = "--after-update";

/// Only one copy of the app can run, so the new one waits for this one to end.
fn start_new_version(handle: &AppHandle, hidden: bool) -> Reply<()> {
    let app = handle.state::<App>();
    let program = app.program().ok_or("The app couldn't find its own file. Start it again yourself.")?;
    // Lets a sheet that is being updated finish first.
    let busy = app.google();
    let mut next = std::process::Command::new(program);
    #[cfg(target_os = "linux")]
    sheets_core::linux::like_the_desktop(&mut next);
    next.arg(AFTER_UPDATE).args(hidden.then_some("--hidden"));
    next.spawn().map_err(|e| format!("Couldn't start the new version: {e}"))?;
    drop(busy);
    handle.exit(0);
    Ok(())
}

#[tauri::command(async)]
fn sign_in(handle: AppHandle, app: State<App>) -> Reply<()> {
    let client = app.client().ok_or(state::NO_CLIENT)?;
    let sign_in = SignIn::start(&Default::default(), &client)?;
    desktop::open_url(&handle, &sign_in.url).map_err(|e| format!("Couldn't open your browser: {e}"))?;
    app.gave_up.store(false, Ordering::Relaxed);
    let grant = sign_in.wait(&app.gave_up)?;
    app.google().complete(&client, &grant)?;
    show(&handle);
    Ok(())
}

/// Stops waiting for the browser.
#[tauri::command]
fn give_up(app: State<App>) {
    app.gave_up.store(true, Ordering::Relaxed);
}

/// Shows a friend's sheet in the browser, to see whether this person can open it.
#[tauri::command]
fn open_link(handle: AppHandle, link: String) -> Reply<()> {
    // Only ever Google's own address, whatever was pasted.
    let sheet = sheets_core::friends::id_from_link(&link).ok_or("That isn't a link to a Google Sheet.")?;
    desktop::open_url(&handle, &format!("https://docs.google.com/spreadsheets/d/{sheet}/edit"))
}

/// Shows a quest on Wowhead. Only its number comes from the page, so it can't lead anywhere else.
#[tauri::command]
fn open_quest(handle: AppHandle, id: u32) -> Reply<()> {
    desktop::open_url(&handle, &sheets_core::quests::link(id.into()))
}

/// Opens Google's file window. `link` narrows it to one sheet.
#[tauri::command(async)]
fn add_friend(handle: AppHandle, app: State<App>, link: String, name: String, in_game: Option<String>) -> Reply<Option<String>> {
    let client = app.client().ok_or(state::NO_CLIENT)?;
    let only = match link.trim() {
        "" => None,
        link => Some(sheets_core::friends::id_from_link(link).ok_or("That isn't a link to a Google Sheet.")?),
    };
    let sign_in = SignIn::start_pick(&Default::default(), &client, only.as_deref())?;
    desktop::open_url(&handle, &sign_in.url).map_err(|e| format!("Couldn't open your browser: {e}"))?;
    app.gave_up.store(false, Ordering::Relaxed);
    let grant = sign_in.wait(&app.gave_up)?;
    let result = app.add_friends(&client, &grant, name.trim(), in_game.as_deref());
    show(&handle);
    result
}

#[tauri::command(async)]
fn refresh_friends(app: State<App>) -> Reply<()> {
    app.refresh_friends()
}

#[tauri::command(async)]
fn rename_friend(app: State<App>, id: String, name: String) -> Reply<()> {
    app.rename_friend(&id, &name)
}

#[tauri::command(async)]
fn keep_sheet(app: State<App>, id: String) -> Reply<()> {
    app.keep_sheet(&id)
}

#[tauri::command(async)]
fn move_sheet(app: State<App>, id: String) -> Reply<()> {
    app.move_sheet(&id)
}

#[tauri::command(async)]
fn remove_friend(app: State<App>, id: String) -> Reply<()> {
    app.remove_friend(&id)
}

#[tauri::command(async)]
fn set_friend_minutes(app: State<App>, minutes: u64) -> Reply<()> {
    app.set_friend_minutes(minutes)
}

#[tauri::command(async)]
fn sign_out(app: State<App>) {
    app.google().sign_out();
}

#[tauri::command(async)]
fn save_share(app: State<App>, share: Share) -> Reply<String> {
    app.save_share(share)
}

#[tauri::command(async)]
fn remove_share(app: State<App>, id: String) -> Reply<()> {
    app.remove_share(&id)
}

/// Returns whether someone may still be able to open it.
#[tauri::command(async)]
fn delete_share(app: State<App>, id: String) -> Reply<bool> {
    app.delete_share(&id)
}

#[tauri::command]
fn open_trash(handle: AppHandle) -> Reply<()> {
    desktop::open_url(&handle, "https://drive.google.com/drive/trash")
}

#[tauri::command(async)]
fn recreate_share(app: State<App>, id: String) -> Reply<()> {
    app.recreate_share(&id)
}

#[tauri::command(async)]
fn publish(app: State<App>, id: String) -> Reply<()> {
    app.publish(&id)
}

#[tauri::command]
fn preview(app: State<App>, share: Share) -> Vec<Preview> {
    app.preview(&share)
}

#[tauri::command(async)]
fn figure(app: State<App>, picture: String) -> Option<String> {
    app.figure(&picture)
}

#[tauri::command]
fn open_sheet(handle: AppHandle, app: State<App>, id: String) -> Reply<()> {
    let sheet = app.sheet_id(&id).ok_or("This sheet hasn't been published yet.")?;
    let url = format!("https://docs.google.com/spreadsheets/d/{sheet}/edit");
    desktop::open_url(&handle, &url)
}

#[tauri::command]
fn autostart(handle: AppHandle) -> bool {
    handle.autolaunch().is_enabled().unwrap_or(false)
}

#[tauri::command]
fn set_autostart(handle: AppHandle, on: bool) -> Reply<()> {
    let launch = handle.autolaunch();
    if on { launch.enable() } else { launch.disable() }.map_err(|e| e.to_string())
}

/// Whether the app is in the system's list of apps. Nothing where that isn't up to the app.
#[tauri::command]
fn app_menu(app: State<App>) -> Option<bool> {
    desktop::in_app_menu(&app.program()?)
}

#[tauri::command]
fn set_app_menu(app: State<App>, on: bool) -> Reply<()> {
    desktop::set_app_menu(&app.program().ok_or("The app couldn't find its own file.")?, on)
}

#[tauri::command]
fn set_quit_on_close(app: State<App>, on: bool) -> Reply<()> {
    app.set_quit_on_close(on)
}

#[tauri::command(async)]
fn set_hide_in_game(app: State<App>, on: bool) -> Reply<()> {
    app.set_hide_in_game(on)
}

fn show(handle: &AppHandle) {
    if let Some(window) = handle.get_webview_window("main") {
        let _ = window.show();
        let _ = window.unminimize();
        let _ = window.set_focus();
    }
}

/// Out of the way but still running.
fn put_away(window: &tauri::WebviewWindow) {
    let _ = if desktop::has_tray() { window.hide() } else { window.minimize() };
}

fn main() {
    let context = tauri::generate_context!();
    if std::env::args().any(|a| a == SELF_CHECK) {
        println!("{}", context.package_info().version);
        return;
    }
    if std::env::args().any(|a| a == AFTER_UPDATE) {
        std::thread::sleep(Duration::from_secs(3));
    }
    desktop::prepare();
    tauri::Builder::default()
        .plugin(tauri_plugin_single_instance::init(|handle, _, _| show(handle)))
        .plugin(tauri_plugin_autostart::init(Default::default(), Some(vec!["--hidden"])))
        .plugin(tauri_plugin_dialog::init())
        .plugin(tauri_plugin_opener::init())
        .setup(|app| {
            app.manage(App::load(app.path().app_config_dir()?, app.package_info().version.to_string()));

            let open = MenuItem::with_id(app, "open", "Open Character Sheets", true, None::<&str>)?;
            let quit = MenuItem::with_id(app, "quit", "Quit", true, None::<&str>)?;
            let mut tray = TrayIconBuilder::new()
                .tooltip("Character Sheets")
                .menu(&Menu::with_items(app, &[&open, &quit])?)
                .show_menu_on_left_click(false)
                .on_menu_event(|handle, event| match event.id().as_ref() {
                    "open" => show(handle),
                    "quit" => handle.exit(0),
                    _ => {}
                })
                .on_tray_icon_event(|tray, event| {
                    if let TrayIconEvent::Click { button: MouseButton::Left, button_state: MouseButtonState::Up, .. } = event {
                        show(tray.app_handle());
                    }
                });
            if let Some(icon) = app.default_window_icon() {
                tray = tray.icon(icon.clone());
            }
            tray.build(app)?;

            if std::env::args().any(|a| a == "--hidden") {
                if let Some(window) = app.get_webview_window("main") {
                    put_away(&window);
                }
            }
            desktop::keep_current(app.handle());

            // Waits a little first, so the characters have been read.
            let handle = app.handle().clone();
            std::thread::spawn(move || loop {
                std::thread::sleep(Duration::from_secs(20));
                if handle.state::<App>().refresh_figures() {
                    let _ = handle.emit("changed", ());
                }
            });
            let handle = app.handle().clone();
            std::thread::spawn(move || {
                // The addon this app comes with goes in right away. A newer one follows.
                if handle.state::<App>().keep_addon_at_start() {
                    let _ = handle.emit("changed", ());
                }
                loop {
                    std::thread::sleep(Duration::from_secs(if cfg!(debug_assertions) { 3 } else { 30 }));
                    let app = handle.state::<App>();
                    if app.update() {
                        let _ = handle.emit("changed", ());
                    }
                    let hidden = handle.get_webview_window("main").is_some_and(|w| !w.is_visible().unwrap_or(true) || (w.is_minimized().unwrap_or(false) && !desktop::has_tray()));
                    if hidden && app.may_restart() {
                        let _ = start_new_version(&handle, true);
                    }
                }
            });
            // On its own, so a slow connection doesn't delay noticing new saves.
            let handle = app.handle().clone();
            std::thread::spawn(move || loop {
                let app = handle.state::<App>();
                let (deleted, read, repaired) = (app.find_deleted_when_due(), app.refresh_friends_when_due(), app.repair_sheets_when_due());
                if deleted || read || repaired {
                    let _ = handle.emit("changed", ());
                }
                std::thread::sleep(Duration::from_secs(5));
            });
            let handle = app.handle().clone();
            std::thread::spawn(move || loop {
                if handle.state::<App>().tick() {
                    let _ = handle.emit("changed", ());
                }
                std::thread::sleep(Duration::from_secs(1));
            });
            Ok(())
        })
        .on_window_event(|window, event| {
            if let WindowEvent::Focused(true) = event {
                window.state::<App>().window_in_use();
            }
            if let WindowEvent::CloseRequested { api, .. } = event {
                if window.state::<App>().quit_on_close() {
                    window.app_handle().exit(0);
                } else {
                    // Stays in the tray, so sheets keep up to date.
                    api.prevent_close();
                    if let Some(window) = window.get_webview_window(window.label()) {
                        put_away(&window);
                    }
                }
            }
        })
        .invoke_handler(tauri::generate_handler![
            view, choose_game, accept_lost, save_account, install_addon, look_for_updates, set_update_hours, restart, sign_in, sign_out, save_share, remove_share, delete_share, recreate_share, open_trash, publish, preview, figure,
            open_sheet, open_link, open_quest, give_up, add_friend, refresh_friends, rename_friend, keep_sheet, move_sheet, remove_friend, set_friend_minutes, autostart, set_autostart, app_menu, set_app_menu, set_quit_on_close, set_hide_in_game
        ])
        .run(context)
        .expect("the app could not start");
}
