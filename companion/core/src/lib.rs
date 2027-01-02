//! Everything the companion app does that isn't drawing a window.
pub mod addon;
pub mod connect;
pub mod figure;
pub mod friends;
pub mod gold;
pub mod google;
pub mod handoff;
#[cfg(target_os = "linux")]
pub mod linux;
pub mod locate;
pub mod luadata;
pub mod model;
pub mod quests;
pub mod share;
pub mod updates;
pub mod visual;
pub mod whose;
