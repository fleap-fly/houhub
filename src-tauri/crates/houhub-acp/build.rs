fn main() {
    // `computer::protocol::SOURCE_FINGERPRINT` (`HOUHUB_COMPUTER_SOURCE`), which
    // a development houhub compares with the one compiled into
    // `houhub-computer-helper`: the same computation over the same sources as
    // the helper's build script and the root package's (see
    // `build_support/helper_fingerprint.rs`). The workspace root is two levels
    // up from this package.
    let manifest_dir = std::path::PathBuf::from(
        std::env::var_os("CARGO_MANIFEST_DIR").unwrap_or_default(),
    );
    let workspace_root = manifest_dir
        .ancestors()
        .nth(2)
        .unwrap_or(&manifest_dir)
        .to_path_buf();
    fingerprint_helper_sources(&workspace_root);
}

include!("../../build_support/helper_fingerprint.rs");
