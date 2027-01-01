//! The messages and values HouHub's programs exchange: the desktop app and
//! `houhub-server` on one side, `houhub-cli`, the `houhub-mcp` companion and the
//! computer-use helper on the other. Wire types, frames, constants and the
//! pure rules around them — nothing that needs the app's database, event
//! bus or webviews.
//!
//! Each module keeps the path it had in the app crate (`houhub_lib`), which
//! re-exports it there.

pub mod acp;
pub mod agent;
pub mod browser;
pub mod cli_run;
pub mod computer;
pub mod intern;
pub mod models;
pub mod runtime_lock;
pub mod speech;
