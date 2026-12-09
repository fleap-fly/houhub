//! Frames between houhub and `houhub-computer-helper`: [`houhub_protocol::computer::protocol`],
//! re-exported, plus this crate's own source fingerprint.

pub use houhub_protocol::computer::protocol::*;

/// A fingerprint of the sources the helper is built from, the same in houhub
/// and the helper when both are built from one tree (see `build.rs`). The
/// helper says it in [`HelperReady::source`]; a development houhub checks it.
/// Defined in each package whose build script emits `HOUHUB_COMPUTER_SOURCE`,
/// which is why it is not in `houhub_protocol`.
pub const SOURCE_FINGERPRINT: &str = env!("HOUHUB_COMPUTER_SOURCE");
