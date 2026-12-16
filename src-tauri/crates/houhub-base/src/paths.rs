//! Centralized resolution of houhub-owned filesystem paths.
//!
//! Mirrors the conventions already used by `preferences.rs` (`~/.houhub/`)
//! and `experts.rs` (`~/.houhub/skills/`). New features that need a
//! user-scoped persistent directory should call into this module instead of
//! re-deriving `dirs::home_dir().join(".houhub")` themselves.
//!
//! The `houhub_*_root` data directories resolve `$HOUHUB_HOME`, then
//! `$HOUHUB_DATA_DIR`, then `~/.houhub`. Both binaries export `HOUHUB_DATA_DIR`
//! before anything reads it — the desktop app from [`desktop_data_dir`] at the
//! top of `run()`, `houhub-server` in `main` — so the data directory is what
//! they resolve to, and `~/.houhub` only serves a process started without
//! either variable.

use std::path::{Path, PathBuf};

const HOUHUB_DIR_NAME: &str = ".houhub";
const PETS_DIR_NAME: &str = "pets";
const BROWSER_PROFILES_DIR_NAME: &str = "browser-profiles";
const UPLOADS_DIR_NAME: &str = "uploads";
const LOGS_DIR_NAME: &str = "logs";
const TURN_TIMINGS_DIR_NAME: &str = "turn-timings";
const ACP_TRANSCRIPTS_DIR_NAME: &str = "acp-transcripts";
const BACKGROUNDS_DIR_NAME: &str = "backgrounds";
const TEXT_GENERATION_DIR_NAME: &str = "text-generation";

/// `$HOUHUB_HOME` if set (and non-empty), else `~/.houhub/`.
///
/// Returns the relative `.houhub` path when no home directory is available;
/// callers must still handle creation failures gracefully.
pub fn houhub_home_dir() -> PathBuf {
    if let Some(custom) = std::env::var_os("HOUHUB_HOME").filter(|s| !s.is_empty()) {
        return PathBuf::from(custom);
    }
    dirs::home_dir()
        .map(|h| h.join(HOUHUB_DIR_NAME))
        .unwrap_or_else(|| PathBuf::from(HOUHUB_DIR_NAME))
}

/// Root directory for desktop-pet assets.
///
/// Resolution order:
/// 1. `$HOUHUB_HOME/pets` (explicit override, used in tests and custom installs)
/// 2. `$HOUHUB_DATA_DIR/pets` (the data directory, see the module docs)
/// 3. `~/.houhub/pets` (neither set)
pub fn houhub_pets_root() -> PathBuf {
    if let Some(custom) = std::env::var_os("HOUHUB_HOME").filter(|s| !s.is_empty()) {
        return PathBuf::from(custom).join(PETS_DIR_NAME);
    }
    if let Some(data) = std::env::var_os("HOUHUB_DATA_DIR").filter(|s| !s.is_empty()) {
        return PathBuf::from(data).join(PETS_DIR_NAME);
    }
    dirs::home_dir()
        .map(|h| h.join(HOUHUB_DIR_NAME).join(PETS_DIR_NAME))
        .unwrap_or_else(|| PathBuf::from(HOUHUB_DIR_NAME).join(PETS_DIR_NAME))
}

/// Root directory for built-in browser profiles (WebView2 user-data folders
/// on Windows, WebKitGTK data directories on Linux; macOS keeps profiles in
/// WebKit's own store and never reads this).
///
/// Resolution order matches `houhub_pets_root()`.
pub fn houhub_browser_profiles_root() -> PathBuf {
    if let Some(custom) = std::env::var_os("HOUHUB_HOME").filter(|s| !s.is_empty()) {
        return PathBuf::from(custom).join(BROWSER_PROFILES_DIR_NAME);
    }
    if let Some(data) = std::env::var_os("HOUHUB_DATA_DIR").filter(|s| !s.is_empty()) {
        return PathBuf::from(data).join(BROWSER_PROFILES_DIR_NAME);
    }
    dirs::home_dir()
        .map(|h| h.join(HOUHUB_DIR_NAME).join(BROWSER_PROFILES_DIR_NAME))
        .unwrap_or_else(|| PathBuf::from(HOUHUB_DIR_NAME).join(BROWSER_PROFILES_DIR_NAME))
}

/// Root directory for attachments uploaded from the web client.
///
/// Resolution order matches `houhub_pets_root()`:
/// 1. `$HOUHUB_HOME/uploads`
/// 2. `$HOUHUB_DATA_DIR/uploads` (the data directory, see the module docs)
/// 3. `~/.houhub/uploads` (neither set)
///
/// Files in this directory are not garbage-collected by houhub itself —
/// later conversations may still reference them via `file://` URIs
/// embedded in session history. To bound the long-term footprint on
/// shared / multi-tenant servers, operators can set
/// `HOUHUB_UPLOAD_MAX_TOTAL_BYTES` (see `web::handlers::files`): new
/// uploads beyond the cap are rejected at the API boundary while
/// existing files stay readable.
///
/// **Concurrency contract:** the quota check uses a process-local
/// in-flight reservation counter to make `HOUHUB_UPLOAD_MAX_TOTAL_BYTES`
/// a hard ceiling within one `houhub-server` process. Multiple
/// `houhub-server` processes sharing the same uploads root (e.g.
/// horizontally-scaled containers mounted on the same volume) will
/// each enforce the cap independently and can collectively exceed it.
/// houhub is designed for single-process deployments; horizontal
/// scaling would require external coordination (file lock, Redis,
/// reverse-proxy quota) that this codebase does not provide.
pub fn houhub_uploads_root() -> PathBuf {
    if let Some(custom) = std::env::var_os("HOUHUB_HOME").filter(|s| !s.is_empty()) {
        return PathBuf::from(custom).join(UPLOADS_DIR_NAME);
    }
    if let Some(data) = std::env::var_os("HOUHUB_DATA_DIR").filter(|s| !s.is_empty()) {
        return PathBuf::from(data).join(UPLOADS_DIR_NAME);
    }
    dirs::home_dir()
        .map(|h| h.join(HOUHUB_DIR_NAME).join(UPLOADS_DIR_NAME))
        .unwrap_or_else(|| PathBuf::from(HOUHUB_DIR_NAME).join(UPLOADS_DIR_NAME))
}

/// Disposable forge image files, beside uploads under the active data root.
/// Entries expire after seven days and the cache has a bounded disk budget.
pub fn houhub_forge_images_root() -> PathBuf {
    houhub_uploads_root().with_file_name("cache").join("forge-images")
}

/// Root directory for the user-selected workspace background image.
///
/// Resolution mirrors [`houhub_pets_root`] exactly:
/// 1. `$HOUHUB_HOME/backgrounds` (explicit override)
/// 2. `$HOUHUB_DATA_DIR/backgrounds` (the data directory, see the module docs)
/// 3. `~/.houhub/backgrounds` (neither set)
pub fn houhub_backgrounds_root() -> PathBuf {
    if let Some(custom) = std::env::var_os("HOUHUB_HOME").filter(|s| !s.is_empty()) {
        return PathBuf::from(custom).join(BACKGROUNDS_DIR_NAME);
    }
    if let Some(data) = std::env::var_os("HOUHUB_DATA_DIR").filter(|s| !s.is_empty()) {
        return PathBuf::from(data).join(BACKGROUNDS_DIR_NAME);
    }
    dirs::home_dir()
        .map(|h| h.join(HOUHUB_DIR_NAME).join(BACKGROUNDS_DIR_NAME))
        .unwrap_or_else(|| PathBuf::from(HOUHUB_DIR_NAME).join(BACKGROUNDS_DIR_NAME))
}

/// Root directory for application diagnostic logs (rotating files written by
/// the `tracing` file appender; see `crate::logging`).
///
/// Resolution mirrors [`houhub_uploads_root`] exactly so logs land on the same
/// filesystem root as uploads/pets/the database:
/// 1. `$HOUHUB_HOME/logs` (explicit override)
/// 2. `$HOUHUB_DATA_DIR/logs` (the data directory, see the module docs)
/// 3. `~/.houhub/logs` (neither set)
///
/// Pure env + `dirs::home_dir()`, so it is callable at the very start of a
/// process — before the database (or, in `houhub-server`, the tokio runtime)
/// exists — which is exactly when the subscriber must be installed. Both
/// binaries export the data directory before that point, so the logs sit
/// beside the database however the process was started.
pub fn houhub_logs_root() -> PathBuf {
    if let Some(custom) = std::env::var_os("HOUHUB_HOME").filter(|s| !s.is_empty()) {
        return PathBuf::from(custom).join(LOGS_DIR_NAME);
    }
    if let Some(data) = std::env::var_os("HOUHUB_DATA_DIR").filter(|s| !s.is_empty()) {
        return PathBuf::from(data).join(LOGS_DIR_NAME);
    }
    dirs::home_dir()
        .map(|h| h.join(HOUHUB_DIR_NAME).join(LOGS_DIR_NAME))
        .unwrap_or_else(|| PathBuf::from(HOUHUB_DIR_NAME).join(LOGS_DIR_NAME))
}

/// Root directory for houhub's own per-turn timing observations (see
/// `crate::turn_timings`) — wall-clock turn spans the ACP connection layer
/// records for agents whose native session store carries no per-turn
/// timestamps (Cursor). Written by the live connection, read back by the
/// history parser.
///
/// Resolution mirrors [`houhub_uploads_root`]:
/// 1. `$HOUHUB_HOME/turn-timings`
/// 2. `$HOUHUB_DATA_DIR/turn-timings` (the data directory, see the module docs)
/// 3. `~/.houhub/turn-timings` (neither set)
pub fn houhub_turn_timings_root() -> PathBuf {
    if let Some(custom) = std::env::var_os("HOUHUB_HOME").filter(|s| !s.is_empty()) {
        return PathBuf::from(custom).join(TURN_TIMINGS_DIR_NAME);
    }
    if let Some(data) = std::env::var_os("HOUHUB_DATA_DIR").filter(|s| !s.is_empty()) {
        return PathBuf::from(data).join(TURN_TIMINGS_DIR_NAME);
    }
    dirs::home_dir()
        .map(|h| h.join(HOUHUB_DIR_NAME).join(TURN_TIMINGS_DIR_NAME))
        .unwrap_or_else(|| PathBuf::from(HOUHUB_DIR_NAME).join(TURN_TIMINGS_DIR_NAME))
}

/// Root directory for houhub's own ACP transcripts (see
/// `crate::acp_transcript`) — the raw `session/update` stream and outgoing
/// prompts recorded for **custom ACP agents**, which have no houhub-side
/// transcript parser of their own. Written by the live connection, read back
/// by `crate::parsers::acp_native`.
///
/// Resolution mirrors [`houhub_turn_timings_root`]:
/// 1. `$HOUHUB_HOME/acp-transcripts`
/// 2. `$HOUHUB_DATA_DIR/acp-transcripts` (the data directory, see the module docs)
/// 3. `~/.houhub/acp-transcripts` (neither set)
pub fn houhub_acp_transcripts_root() -> PathBuf {
    if let Some(custom) = std::env::var_os("HOUHUB_HOME").filter(|s| !s.is_empty()) {
        return PathBuf::from(custom).join(ACP_TRANSCRIPTS_DIR_NAME);
    }
    if let Some(data) = std::env::var_os("HOUHUB_DATA_DIR").filter(|s| !s.is_empty()) {
        return PathBuf::from(data).join(ACP_TRANSCRIPTS_DIR_NAME);
    }
    dirs::home_dir()
        .map(|h| h.join(HOUHUB_DIR_NAME).join(ACP_TRANSCRIPTS_DIR_NAME))
        .unwrap_or_else(|| PathBuf::from(HOUHUB_DIR_NAME).join(ACP_TRANSCRIPTS_DIR_NAME))
}

/// Working directory of the throwaway sessions houhub starts to have an agent
/// write a piece of text for it (see `crate::acp::one_shot`). Kept empty: the
/// agent gets everything it needs in the prompt, and running here rather than
/// in the user's repository keeps those sessions out of the repository's own
/// resume lists, its project instructions and its project MCP servers.
///
/// Resolution mirrors [`houhub_acp_transcripts_root`]:
/// 1. `$HOUHUB_HOME/text-generation`
/// 2. `$HOUHUB_DATA_DIR/text-generation` (the data directory, see the module docs)
/// 3. `~/.houhub/text-generation` (neither set)
pub fn houhub_text_generation_root() -> PathBuf {
    if let Some(custom) = std::env::var_os("HOUHUB_HOME").filter(|s| !s.is_empty()) {
        return PathBuf::from(custom).join(TEXT_GENERATION_DIR_NAME);
    }
    if let Some(data) = std::env::var_os("HOUHUB_DATA_DIR").filter(|s| !s.is_empty()) {
        return PathBuf::from(data).join(TEXT_GENERATION_DIR_NAME);
    }
    dirs::home_dir()
        .map(|h| h.join(HOUHUB_DIR_NAME).join(TEXT_GENERATION_DIR_NAME))
        .unwrap_or_else(|| PathBuf::from(HOUHUB_DIR_NAME).join(TEXT_GENERATION_DIR_NAME))
}

/// Make a path absolute without requiring it to exist on disk. Falls back
/// to the original path if the current directory is unreadable.
pub fn absolutize(p: &Path) -> PathBuf {
    if p.is_absolute() {
        return p.to_path_buf();
    }
    std::env::current_dir()
        .map(|cwd| cwd.join(p))
        .unwrap_or_else(|_| p.to_path_buf())
}

/// Expand a leading `~`, `~/...`, or `~\...` against the current user's home
/// directory (`dirs::home_dir()`). Paths that do not start with a home prefix
/// (including `~user/...` and environment variables) or when no home directory
/// can be determined are returned unchanged.
pub fn expand_home_path(path: &str) -> PathBuf {
    expand_home_path_with(path, dirs::home_dir().as_deref())
}

/// Pure version of [`expand_home_path`] accepting an explicit `home_dir` for
/// deterministic testing.
///
/// Sub-path segments after `~/` or `~\` are split on both `/` and `\` and
/// pushed individually onto `home_dir`, so `~/code/rust` yields native
/// separators on Windows (`C:\Users\alice\code\rust`) as well as Unix
/// (`/Users/alice/code/rust`), and `~//foo` cannot accidentally replace
/// `home_dir` via `Path::join`.
pub fn expand_home_path_with(path: &str, home_dir: Option<&Path>) -> PathBuf {
    let Some(home) = home_dir else {
        return PathBuf::from(path);
    };
    if path == "~" {
        return home.to_path_buf();
    }
    let Some(rest) = path.strip_prefix("~/").or_else(|| path.strip_prefix(r"~\")) else {
        return PathBuf::from(path);
    };
    let mut expanded = home.to_path_buf();
    for segment in rest.split(['/', '\\']) {
        if !segment.is_empty() {
            expanded.push(segment);
        }
    }
    expanded
}

/// The data directory the desktop app exports as `HOUHUB_DATA_DIR` at the top
/// of `run()`, before the logging init or anything else reads it: a preset
/// `HOUHUB_DATA_DIR` (the operator's, or inherited from the houhub that launched
/// this one), else the platform data directory joined with the bundle
/// identifier — exactly what Tauri's `app_data_dir()` returns, which is not
/// available until `setup`. Absolutized either way, like
/// [`resolve_effective_data_dir`]; `None` when there is no platform data
/// directory, where `setup` fails on `app_data_dir()` all the same.
///
/// Exporting it only in `setup`, as the desktop app used to, left the log
/// directory to depend on how the process was started: a launch from the
/// Start menu or the Dock wrote to `~/.houhub/logs`, while an instance houhub
/// restarted (after an update) inherited the variable and wrote beside the
/// database — and the Settings page always opened the latter.
pub fn desktop_data_dir(
    preset: Option<&std::ffi::OsStr>,
    platform_data_dir: Option<&Path>,
    identifier: &str,
) -> Option<PathBuf> {
    if let Some(custom) = preset.filter(|s| !s.is_empty()) {
        return Some(absolutize(Path::new(custom)));
    }
    platform_data_dir.map(|dir| absolutize(&dir.join(identifier)))
}

/// Single source of truth for "where does the database live, and where
/// do `paths::*` resolve their roots against."
///
/// Resolution:
/// 1. If `HOUHUB_DATA_DIR` is set and non-empty, return its absolutized
///    form. Honors the operator's choice even on desktop, where a
///    pre-set env var should override Tauri's identifier-derived path.
/// 2. Otherwise return the absolutized form of `tauri_fallback` —
///    typically `app.path().app_data_dir()` on desktop or the
///    server's default data dir.
///
/// Always returns an absolute path (`absolutize` re-bases against the
/// process CWD if needed). Callers should treat the result as
/// authoritative and not re-read `HOUHUB_DATA_DIR` themselves; the
/// startup code in `lib.rs` / `bin/houhub_server.rs` writes the
/// resolved value back to the env so subprocess inheritance works,
/// but the in-process source of truth is this function.
///
/// This exists because Tauri's `app.path().app_data_dir()` does **not**
/// consult `HOUHUB_DATA_DIR` — it returns the identifier-derived path
/// unconditionally. Call sites that pass `app_data_dir()` straight
/// into git credential helpers, ACP, terminal sessions, etc. would
/// otherwise generate scripts pointing at an empty DB when the
/// operator pre-set `HOUHUB_DATA_DIR` to a custom location.
pub fn resolve_effective_data_dir(tauri_fallback: &Path) -> PathBuf {
    if let Some(custom) = std::env::var_os("HOUHUB_DATA_DIR").filter(|s| !s.is_empty()) {
        return absolutize(Path::new(&custom));
    }
    absolutize(tauri_fallback)
}

/// Drop the Windows extended-length ("verbatim") prefix from a path, so the
/// plain form is what leaves this process.
///
/// `fs::canonicalize` on Windows resolves through `GetFinalPathNameByHandleW`
/// and **always** returns the verbatim form — `\\?\C:\…`, or `\\?\UNC\server\
/// share\…` for a network share. That is the right thing to keep feeding back
/// into Rust filesystem calls, but it must not escape into a value some other
/// layer parses: the frontend's `buildFileUri` normalizes `\` to `/`, which
/// turns `\\?\C:\…` into `//?/C:/…` and trips its UNC-authority branch,
/// yielding a uri that decodes back to the bogus path `?/C:/…` (issue #392).
/// Callers that hand a canonical path to a client should route it through
/// here first; the canonical value itself stays in use for jail checks.
///
/// Only the two prefixes with a plain equivalent are rewritten. `\\?\Volume{…}`
/// and other device paths have none, so they pass through untouched — as does
/// every path that never had a verbatim prefix, which on Unix is all of them
/// (the prefix is not valid syntax there, and an upload path cannot acquire
/// one: `sanitize_upload_filename` strips backslashes and the bucket name is
/// alphanumeric). Non-UTF-8 paths are returned as-is rather than risk a lossy
/// rewrite.
pub fn simplify_verbatim_path(path: &Path) -> PathBuf {
    let Some(text) = path.to_str() else {
        return path.to_path_buf();
    };
    if let Some(rest) = strip_prefix_ignore_ascii_case(text, r"\\?\UNC\") {
        return PathBuf::from(format!(r"\\{rest}"));
    }
    if let Some(rest) = text.strip_prefix(r"\\?\") {
        let bytes = rest.as_bytes();
        if bytes.len() >= 2 && bytes[0].is_ascii_alphabetic() && bytes[1] == b':' {
            return PathBuf::from(rest);
        }
    }
    path.to_path_buf()
}

/// `str::strip_prefix` with an ASCII-case-insensitive comparison. Windows
/// accepts `\\?\unc\` as readily as `\\?\UNC\`, and the casing a path picked
/// up is not ours to predict.
fn strip_prefix_ignore_ascii_case<'a>(text: &'a str, prefix: &str) -> Option<&'a str> {
    let head = text.get(..prefix.len())?;
    head.eq_ignore_ascii_case(prefix)
        .then(|| &text[prefix.len()..])
}

// The resolver functions above depend on global env vars (`HOUHUB_HOME`,
// `HOUHUB_DATA_DIR`), so unit tests would need cross-test serialization to
// avoid races. The behaviour is covered end-to-end by `pets::*` tests which
// set `HOUHUB_HOME` inside a serialized test mutex; we deliberately don't
// duplicate that here. `simplify_verbatim_path` reads no env, so it is
// tested directly.
#[cfg(test)]
mod tests {
    use super::*;

    /// The desktop app's data directory, decided before anything reads it: a
    /// preset `HOUHUB_DATA_DIR` wins, else the platform data directory joined
    /// with the bundle identifier — Tauri's `app_data_dir()`. Absolute either
    /// way, since it is exported to every subprocess.
    #[test]
    fn the_desktop_data_dir_is_the_preset_else_the_identifier_dir() {
        let platform = std::env::temp_dir().join("platform-data");
        let preset = std::env::temp_dir().join("preset-data");
        assert_eq!(
            desktop_data_dir(None, Some(&platform), "com.houflow.houhub"),
            Some(platform.join("com.houflow.houhub"))
        );
        assert_eq!(
            desktop_data_dir(Some(std::ffi::OsStr::new("")), Some(&platform), "com.houflow.houhub"),
            Some(platform.join("com.houflow.houhub")),
            "an empty preset is no preset"
        );
        assert_eq!(
            desktop_data_dir(Some(preset.as_os_str()), Some(&platform), "com.houflow.houhub"),
            Some(preset.clone())
        );
        assert_eq!(
            desktop_data_dir(Some(preset.as_os_str()), None, "com.houflow.houhub"),
            Some(preset)
        );
        assert_eq!(desktop_data_dir(None, None, "com.houflow.houhub"), None);
        let relative = desktop_data_dir(Some(std::ffi::OsStr::new("data")), None, "com.houflow.houhub")
            .expect("a relative preset");
        assert!(relative.is_absolute(), "{}", relative.display());
        assert!(relative.ends_with("data"));
    }

    /// The shape `fs::canonicalize` hands back on Windows, and the one that
    /// broke image attachments in issue #392.
    #[test]
    fn simplifies_a_verbatim_drive_path() {
        assert_eq!(
            simplify_verbatim_path(Path::new(r"\\?\C:\Users\song\.houhub\uploads\b\img.png")),
            PathBuf::from(r"C:\Users\song\.houhub\uploads\b\img.png")
        );
    }

    #[test]
    fn simplifies_a_verbatim_unc_path_in_either_casing() {
        assert_eq!(
            simplify_verbatim_path(Path::new(r"\\?\UNC\srv\share\img.png")),
            PathBuf::from(r"\\srv\share\img.png")
        );
        assert_eq!(
            simplify_verbatim_path(Path::new(r"\\?\unc\srv\share\img.png")),
            PathBuf::from(r"\\srv\share\img.png")
        );
    }

    /// Everything without a rewritable prefix must come back byte-identical —
    /// this is what keeps the Linux/macOS/Docker upload response unchanged.
    #[test]
    fn leaves_every_other_shape_untouched() {
        for path in [
            "/home/u/.houhub/uploads/b/img.png",
            "/data/uploads/b/img.png",
            r"C:\Users\song\img.png",
            r"\\srv\share\img.png",
            r"\\?\Volume{7b2f1c40-0000-0000-0000-100000000000}\img.png",
            "relative/path.png",
        ] {
            assert_eq!(
                simplify_verbatim_path(Path::new(path)),
                PathBuf::from(path),
                "rewrote a path that has no verbatim prefix: {path}"
            );
        }
    }

    #[test]
    fn expands_home_tilde_prefixes_across_separators() {
        let home = PathBuf::from("/Users/alice");
        assert_eq!(expand_home_path_with("~", Some(&home)), home);
        assert_eq!(expand_home_path_with("~/", Some(&home)), home);
        assert_eq!(expand_home_path_with(r"~\", Some(&home)), home);

        let expected = home.join("code").join("rust").join("houhub");
        assert_eq!(
            expand_home_path_with("~/code/rust/houhub", Some(&home)),
            expected
        );
        assert_eq!(
            expand_home_path_with(r"~\code\rust\houhub", Some(&home)),
            expected
        );
        assert_eq!(
            expand_home_path_with(r"~//code\rust//houhub/", Some(&home)),
            expected,
            "extra leading/trailing/mixed separators must stay under home"
        );
    }

    #[test]
    fn expands_tilde_with_windows_style_home_dir() {
        let home = PathBuf::from(r"C:\Users\alice");
        assert_eq!(expand_home_path_with("~", Some(&home)), home);
        assert_eq!(
            expand_home_path_with("~/code/rust/houhub", Some(&home)),
            home.join("code").join("rust").join("houhub")
        );
        assert_eq!(
            expand_home_path_with(r"~\code\rust\houhub", Some(&home)),
            home.join("code").join("rust").join("houhub")
        );
    }

    #[test]
    fn leaves_non_home_tilde_and_other_paths_unchanged() {
        let home = PathBuf::from("/Users/alice");
        for path in [
            "",
            "~bob",
            "~bob/code",
            "$HOME/code",
            r"%USERPROFILE%\code",
            "/var/tmp",
            r"C:\Projects\houhub",
            "relative/path",
        ] {
            assert_eq!(
                expand_home_path_with(path, Some(&home)),
                PathBuf::from(path),
                "unexpectedly modified path: {path}"
            );
        }
        assert_eq!(
            expand_home_path_with("~/code", None),
            PathBuf::from("~/code"),
            "when home_dir is unavailable, path must pass through unchanged"
        );
    }
}
