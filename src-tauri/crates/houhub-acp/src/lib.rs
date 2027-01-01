// `acp::connection`'s driver future nests deep enough to overflow rustc's
// default query depth (see the note in the root package's lib.rs).
#![recursion_limit = "256"]
// The unoptimized lib test binary can trip macOS's "__eh_frame section too
// large" linker warning (see the root package's lib.rs).
#![cfg_attr(all(test, debug_assertions), allow(linker_messages))]

//! `houhub-acp`: split out of the app's package `houhub` (lib `houhub_lib`); module
//! paths mirror the ones they had there. Modules that also have parts in
//! the crates below are completed by re-exports.

pub mod acp;
pub mod agent_auth;
pub mod agent_turn_files;
pub use houhub_core::agents;
pub use houhub_core::app_error;
pub mod browser;
pub use houhub_core::chat_channel;
pub mod cli_run;
pub mod commands;
pub mod computer;
pub mod conversation_search;
pub mod driver;
pub mod drivers;
pub use houhub_core::db;
pub use houhub_core::folder_links;
pub use houhub_core::forge;
pub use houhub_core::git_credential;
pub use houhub_core::git_repo;
pub use houhub_core::keyring_store;
pub use houhub_core::logging;
pub use houhub_core::models;
pub mod moves;
pub mod native_cutover;
pub use houhub_core::network;
pub use houhub_core::office_watch;
pub mod parsers;
pub use houhub_core::personal_agent;
pub use houhub_core::process_tree;
pub mod readiness;
pub use houhub_core::runtime_lock;
pub mod runtime_store;
pub mod source_conversion;
pub mod sources;
pub mod text_generation;
pub mod terminal;
pub mod trust;
/// Subscription and provider limits on the Token usage page; sessions feed
/// it what their agent reports (`acp::connection`).
pub mod usage_limits;
pub use houhub_core::web;
pub use houhub_core::workspace_transfer;

pub use houhub_history::acp_transcript;
pub use houhub_base::appimage_env;
pub use houhub_protocol::intern;
pub use houhub_base::paths;
pub use houhub_base::process;
pub use houhub_history::turn_timings;
