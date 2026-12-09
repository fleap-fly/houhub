//! `commands` in this crate: the parts of it that live here, and re-exports of the parts below (the module's own file is in houhub).

pub use houhub_acp::commands::acp;
pub use houhub_acp::commands::codex_catalog;
pub use houhub_core::commands::config_sync;
pub use houhub_core::commands::conversation_ops;
pub use houhub_core::commands::folders;
pub use houhub_work::commands::forge;
pub use houhub_core::commands::logging;
pub use houhub_acp::commands::mcp;
pub use houhub_acp::commands::mcp_engine;
pub use houhub_acp::commands::model_provider;
pub use houhub_core::commands::officecli;
pub use houhub_acp::commands::opencode_credentials;
pub mod personal_agent;
#[cfg(feature = "tauri-runtime")]
pub use houhub_core::commands::notification;
pub use houhub_core::commands::system_settings_store;
pub use houhub_acp::commands::terminal;
pub use houhub_core::commands::token_usage;
pub use houhub_work::commands::work_task;
pub use houhub_core::commands::worktree_convergence;
