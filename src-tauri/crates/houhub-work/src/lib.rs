// The unoptimized lib test binary can trip macOS's "__eh_frame section too
// large" linker warning (see the root package's lib.rs).
#![cfg_attr(all(test, debug_assertions), allow(linker_messages))]

//! `houhub-work`: split out of the app's package `houhub` (lib `houhub_lib`); module
//! paths mirror the ones they had there. Modules that also have parts in
//! the crates below are completed by re-exports.

pub use houhub_acp::acp;
pub use houhub_acp::agent_turn_files;
pub use houhub_core::app_error;
pub use houhub_acp::browser;
pub use houhub_core::chat_channel;
pub use houhub_acp::cli_run;
pub mod commands;
pub mod commit_message;
pub use houhub_acp::computer;
pub use houhub_core::db;
pub use houhub_core::folder_links;
pub mod forge;
pub use houhub_core::git_credential;
pub use houhub_core::git_repo;
pub use houhub_core::keyring_store;
pub use houhub_core::logging;
pub use houhub_core::models;
pub use houhub_core::network;
pub use houhub_core::office_watch;
pub use houhub_acp::parsers;
pub use houhub_core::personal_agent;
pub use houhub_core::process_tree;
pub use houhub_core::runtime_lock;
pub use houhub_acp::text_generation;
pub use houhub_acp::terminal;
pub use houhub_core::voice;
pub mod voice_polish;
pub use houhub_core::web;
pub mod work_task;
pub use houhub_core::workspace_transfer;

pub use houhub_history::acp_transcript;
pub use houhub_base::appimage_env;
pub use houhub_protocol::intern;
pub use houhub_base::paths;
pub use houhub_base::process;
pub use houhub_history::turn_timings;
