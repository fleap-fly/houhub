//! Which SpaceRing client, origin and keychain entry this build signs in
//! with.
//!
//! Decided the way `harness::origin` decides the origin, which it reuses: a
//! release build is fixed — `https://houflow.com`, the public client
//! `houhub-desktop`, the keychain entry
//! `srn-token:houhub-desktop:https://houflow.com` ([`RELEASE_SECRET_NAME`])
//! — and reads no variable. A development or staging build (one built
//! without `--release`, as `origin::is_release_build` tells) follows
//! `HOUHUB_SRN_ORIGIN` for the origin and [`CLIENT_ID_ENV`] for its client.
//! Unset, that is the release build's own `houhub-desktop`: a public client
//! with a loopback redirect on any port, which every SpaceRing registers
//! (houflow.com, and a local site after its migrations), so a build from
//! source signs in without anything registered for it. A build that should
//! be listed apart names its own `houhub-desktop-<1–24 lowercase letters or
//! digits>`, registered on that SpaceRing.
//!
//! Every development build keeps its token under one entry,
//! [`DEVELOPMENT_SECRET_NAME`], never the release build's, so a release and a
//! development build signed in side by side never read each other's token.
//! The record there names the origin and client it was issued for
//! (`store::kept_for`), so a development build pointed somewhere else does
//! not take it for its own sign-in or send its token there.
//!
//! houhub-server signs in as SpaceRing's public client [`SERVER_CLIENT_ID`],
//! which needs no registration (its redirect is the page that started the
//! sign-in, `<origin>/srn-callback/`), and keeps its token in its data
//! directory's `tokens.json` under [`SERVER_RELEASE_SECRET_NAME`] — or, in a
//! development build, the shared development entry.

use crate::harness::origin::{self, Origin};

/// The release build's client.
pub const RELEASE_CLIENT_ID: &str = "houhub-desktop";

/// Read by development and staging builds only. Not `HOUHUB_SRN_CLIENT_ID`:
/// that names a Web instance's client, which the desktop's embedded Web
/// service has as well.
pub const CLIENT_ID_ENV: &str = "HOUHUB_SRN_DESKTOP_CLIENT_ID";

/// The release build's keychain entry (a named secret, `keyring_store`):
/// `srn-token:<client>:<origin>` for its fixed client and origin.
pub const RELEASE_SECRET_NAME: &str = "srn-token:houhub-desktop:https://houflow.com";

/// Every development build's keychain entry, whatever it talks to.
pub const DEVELOPMENT_SECRET_NAME: &str = "srn-token-dev";

const DEVELOPMENT_PREFIX: &str = "houhub-desktop-";

/// houhub-server's client, in every build.
pub const SERVER_CLIENT_ID: &str = "houhub-server";

/// A release houhub-server's entry in its token store.
pub const SERVER_RELEASE_SECRET_NAME: &str = "srn-token:houhub-server:https://houflow.com";

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Environment {
    pub origin: Origin,
    pub client_id: String,
    /// The named secret the token is kept under.
    pub secret_name: String,
}

impl Environment {
    /// This process's.
    pub fn current() -> Self {
        Self::resolve(
            origin::is_release_build(),
            std::env::var(origin::ORIGIN_ENV).ok().as_deref(),
            std::env::var(CLIENT_ID_ENV).ok().as_deref(),
        )
    }

    /// [`Self::current`], for a build kind and the two variables' values.
    pub fn resolve(release: bool, origin_value: Option<&str>, client_value: Option<&str>) -> Self {
        let origin = origin::resolve(release, origin_value);
        if release {
            return Self {
                origin,
                client_id: RELEASE_CLIENT_ID.to_string(),
                secret_name: RELEASE_SECRET_NAME.to_string(),
            };
        }
        let client_id = match client_value
            .map(str::trim)
            .filter(|value| !value.is_empty())
        {
            None => RELEASE_CLIENT_ID.to_string(),
            Some(value) if is_development_client(value) => value.to_string(),
            Some(_) => {
                tracing::warn!(target: "houhub_lib::srn::environment", 
                    "[srn] {CLIENT_ID_ENV} is ignored (not {DEVELOPMENT_PREFIX}<1-24 lowercase \
                     letters or digits>); using {RELEASE_CLIENT_ID}"
                );
                RELEASE_CLIENT_ID.to_string()
            }
        };
        Self {
            origin,
            client_id,
            secret_name: DEVELOPMENT_SECRET_NAME.to_string(),
        }
    }
}

impl Environment {
    /// This houhub-server process's.
    pub fn current_server() -> Self {
        Self::resolve_server(
            origin::is_release_build(),
            std::env::var(origin::ORIGIN_ENV).ok().as_deref(),
        )
    }

    /// [`Self::current_server`], for a build kind and the origin variable's
    /// value.
    pub fn resolve_server(release: bool, origin_value: Option<&str>) -> Self {
        Self {
            origin: origin::resolve(release, origin_value),
            client_id: SERVER_CLIENT_ID.to_string(),
            secret_name: if release {
                SERVER_RELEASE_SECRET_NAME
            } else {
                DEVELOPMENT_SECRET_NAME
            }
            .to_string(),
        }
    }
}

/// `houhub-desktop-<1–24 lowercase letters or digits>`: SpaceRing's
/// `DESKTOP_ID` without the release client, which is the default anyway.
fn is_development_client(value: &str) -> bool {
    value
        .strip_prefix(DEVELOPMENT_PREFIX)
        .is_some_and(|suffix| {
            (1..=24).contains(&suffix.len())
                && suffix
                    .bytes()
                    .all(|byte| byte.is_ascii_lowercase() || byte.is_ascii_digit())
        })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_release_build_is_fixed() {
        for (origin, client) in [
            (None, None),
            (
                Some("https://staging.houflow.com"),
                Some("houhub-desktop-staging"),
            ),
            (Some("http://127.0.0.1:4321"), Some("houhub-desktop-dev")),
        ] {
            let env = Environment::resolve(true, origin, client);
            assert_eq!(env.origin.as_str(), "https://houflow.com");
            assert_eq!(env.client_id, "houhub-desktop");
            assert_eq!(
                env.secret_name,
                "srn-token:houhub-desktop:https://houflow.com"
            );
        }
    }

    #[test]
    fn a_development_build_keeps_its_token_apart_from_the_release_builds() {
        // the release build's client, which SpaceRing has registered, so a
        // build from source signs in as it is
        let env = Environment::resolve(false, None, None);
        assert_eq!(env.origin.as_str(), "https://houflow.com");
        assert_eq!(env.client_id, RELEASE_CLIENT_ID);
        assert_eq!(env.secret_name, "srn-token-dev");

        let staging = Environment::resolve(
            false,
            Some("https://staging.houflow.com"),
            Some("houhub-desktop-staging"),
        );
        assert_eq!(staging.origin.as_str(), "https://staging.houflow.com");
        assert_eq!(staging.client_id, "houhub-desktop-staging");

        let local = Environment::resolve(false, Some("http://127.0.0.1:4321"), None);
        assert_eq!(local.origin.as_str(), "http://127.0.0.1:4321");
        assert_eq!(local.client_id, RELEASE_CLIENT_ID);

        // one entry for every development build (the record inside says
        // which origin and client it is for), never the release build's
        for env in [env, staging, local] {
            assert_eq!(env.secret_name, DEVELOPMENT_SECRET_NAME);
            assert_ne!(env.secret_name, RELEASE_SECRET_NAME);
        }
    }

    #[test]
    fn a_server_signs_in_as_the_server_client() {
        let release = Environment::resolve_server(true, Some("http://127.0.0.1:4321"));
        assert_eq!(release.origin.as_str(), "https://houflow.com");
        assert_eq!(release.client_id, "houhub-server");
        assert_eq!(
            release.secret_name,
            "srn-token:houhub-server:https://houflow.com"
        );
        let local = Environment::resolve_server(false, Some("http://127.0.0.1:4321"));
        assert_eq!(local.origin.as_str(), "http://127.0.0.1:4321");
        assert_eq!(local.client_id, "houhub-server");
        assert_eq!(local.secret_name, DEVELOPMENT_SECRET_NAME);
    }

    #[test]
    fn a_client_that_is_not_a_development_one_is_not_followed() {
        for bad in [
            "houhub-desktop",
            "houhub-desktop-",
            "houhub-desktop-Dev",
            "houhub-desktop-dev_1",
            "houhub-desktop-dev-1",
            "houhub-desktop-0123456789012345678901234",
            "houhub-web-abcdefghijklmnop",
            "other",
        ] {
            assert_eq!(
                Environment::resolve(false, None, Some(bad)).client_id,
                RELEASE_CLIENT_ID,
                "{bad}"
            );
        }
        assert_eq!(
            Environment::resolve(false, None, Some(" houhub-desktop-qa1 ")).client_id,
            "houhub-desktop-qa1"
        );
        assert_eq!(
            Environment::resolve(false, None, Some("houhub-desktop-012345678901234567890123"))
                .client_id,
            "houhub-desktop-012345678901234567890123"
        );
    }
}
