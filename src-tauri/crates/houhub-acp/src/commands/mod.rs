//! `commands` in this crate: the parts of it that live here, and re-exports of the parts below (the module's own file is in houhub).

pub mod acp;
pub mod codex_catalog;
pub use houhub_core::commands::config_sync;
pub use houhub_core::commands::conversation_ops;
pub use houhub_core::commands::folders;
pub mod inbox;
pub use houhub_core::commands::logging;
pub mod mcp;
pub mod mcp_engine;
pub mod model_provider;
pub use houhub_core::commands::officecli;
pub mod opencode_credentials;
#[cfg(feature = "tauri-runtime")]
pub use houhub_core::commands::notification;
pub use houhub_core::commands::system_settings_store;
pub mod terminal;
pub use houhub_core::commands::token_usage;
pub use houhub_core::commands::worktree_convergence;
