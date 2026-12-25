#!/usr/bin/env bash
#
# The workspace's dependency direction (the workspace section of `CLAUDE.md`).
#
# The crates split out below the app's middle layer (`crates/houhub-base`,
# `houhub-protocol`, `houhub-db-schema`, `houhub-history`), the extension
# contract beside them (`crates/houhub-extension`, which every layer above and
# `houhub-cli` use) and the programs (`apps/`) may not reach the app's package
# `houhub`, the middle-layer crates (`houhub-core` … `houhub-personal-agent`),
# the desktop runtime (`tauri*`, `wry`), the web server (`axum*`) or the
# database layer (`sea-orm*`) — except `houhub-db-schema`, which is the
# entities and migrations and so needs sea-orm, and `houhub-history`, whose
# Hermes and OpenCode parsers read those agents' own SQLite stores through it
# (never houhub's database). A dependency on any of them would put that whole
# graph back into the small programs (`houhub-mcp`, `houhub-cli`,
# `houhub-computer-helper`).
#
# The middle layer, bottom to top: houhub-core → houhub-acp → {houhub-work,
# houhub-harness} → houhub-personal-agent → houhub. Cargo refuses cycles; this
# also keeps the two crates of one level apart (work and harness do not see
# each other, personal-agent does not see harness). They may use axum and
# sea-orm, and tauri only as the optional dependency of their
# `tauri-runtime` feature: the server build (`houhub-server`, without that
# feature) must not contain tauri at all.
#
# The relay (`apps/houhub-relay`) and its protocol crate
# (`crates/houhub-relay-proto`) are released on their own and are meant to be
# movable to a repository of their own: they reach no other houhub crate. The
# protocol crate is pure (codecs, Noise, signatures), linked into the app as
# well as the relay, and stays free of any runtime: no tokio, no axum, no
# database, no tauri. The relay is a web server (axum, tokio) but has no
# database and no tauri.
#
# The push gateway (`apps/houhub-push`) is released on its own like the relay
# and reaches no other workspace package at all: it only seals tokens and
# forwards ciphertext to APNs and FCM. No database, no tauri. Nothing depends
# on it but the app's package, as a dev-dependency of its end-to-end tests
# (`tests/push_e2e.rs`, which also drive the phone's `houhub-mobile-core`):
# neither the desktop nor the server build contains the gateway or the
# phone's core.
#
# The Device side of the relay protocol (`crates/houhub-relay-client`) is
# linked into the mobile app (iOS, Android): it builds on the protocol crate
# (and may use `houhub-base`) and reaches no other houhub crate, no web
# server, no database and no tauri.
#
# The speech engine (`apps/houhub-speech`) is a process of its own so that its
# C++ library is never part of houhub: it reaches `houhub-protocol` and no other
# houhub crate, with its engine feature on as releases build it, and neither
# the desktop nor the server build contains `transcribe-cpp`.
#
# Checks the normal and build dependencies (not dev-dependencies, but for who
# may use the gateway) of every target platform, so a macOS- or Windows-only edge is caught on Linux too.
# Only resolves the graph: nothing is compiled.
#
# Run from anywhere; CI runs it in the Linux `crates` cell.

set -euo pipefail

cd "$(dirname "$0")/.."

# `cargo tree --prefix none` prints one `name vX.Y.Z (...)` per line.
mid='houhub(-core|-acp|-work|-harness|-personal-agent)? v'
forbidden="^($mid|tauri|wry v|axum|sea-orm)"
forbidden_with_sea_orm="^($mid|tauri|wry v|axum)"
# Every houhub crate other than the relay's own two.
other_houhub='houhub(-(base|protocol|db-schema|history|macros|extension|core|acp|work|harness|personal-agent|mcp|cli|computer-helper|speech|push))? v'

status=0

check() {
  local pkg="$1"
  local pattern="$2"
  local tree hits
  tree="$(cargo tree --locked -p "$pkg" -e normal,build --target all --prefix none)"
  hits="$(grep -E "$pattern" <<<"$tree" | sort -u || true)"
  if [ -n "$hits" ]; then
    echo "::error::${pkg} depends on crates it must not reach (see the workspace section of CLAUDE.md):"
    echo "$hits"
    status=1
  else
    echo "${pkg}: ok"
  fi
}

for pkg in houhub-base houhub-protocol houhub-extension houhub-macros houhub-cli houhub-mcp houhub-computer-helper; do
  check "$pkg" "$forbidden"
done
for pkg in houhub-db-schema houhub-history; do
  check "$pkg" "$forbidden_with_sea_orm"
done

# The speech engine, with its engine: `houhub-protocol` alone of houhub's.
speech_tree="$(cargo tree --locked -p houhub-speech --features engine -e normal,build --target all --prefix none)"
speech_hits="$(grep -E '^(houhub|tauri|wry v|axum|sea-orm)' <<<"$speech_tree" | grep -Ev '^houhub-(speech|protocol) v' | sort -u || true)"
if [ -n "$speech_hits" ]; then
  echo "::error::houhub-speech depends on crates it must not reach (see the workspace section of CLAUDE.md):"
  echo "$speech_hits"
  status=1
elif ! grep -q '^transcribe-cpp v' <<<"$speech_tree"; then
  # Then the checks below that nothing else contains it prove nothing.
  echo "::error::houhub-speech no longer builds on transcribe-cpp; update this script"
  status=1
else
  echo "houhub-speech: ok"
fi

# The relay and its protocol crate.
check houhub-relay-proto "^($other_houhub|tauri|wry v|axum|sea-orm|tokio)"
check houhub-relay "^($other_houhub|tauri|wry v|sea-orm)"
check houhub-relay-client "^(houhub(-(protocol|db-schema|history|macros|extension|core|acp|work|harness|personal-agent|mcp|cli|computer-helper|speech|relay|push))? v|tauri|wry v|axum|sea-orm)"

# The push gateway: no houhub package but itself (its own line starts the
# tree), no tauri, no database.
push_tree="$(cargo tree --locked -p houhub-push -e normal,build --target all --prefix none)"
push_hits="$(grep -E '^(houhub|tauri|wry v|sea-orm)' <<<"$push_tree" | grep -v '^houhub-push v' | sort -u || true)"
if [ -n "$push_hits" ]; then
  echo "::error::houhub-push depends on crates it must not reach (see the workspace section of CLAUDE.md):"
  echo "$push_hits"
  status=1
else
  echo "houhub-push: ok"
fi

# Who depends on the gateway: through normal or build edges nobody; through a
# dev edge only the app's package (its end-to-end tests). `-i … --depth 1`
# lists the gateway and the packages that name it directly.
push_rdeps="$(cargo tree --locked --workspace -i houhub-push -e normal,build --target all --prefix none --depth 1)"
push_dev_rdeps="$(cargo tree --locked --workspace -i houhub-push -e normal,build,dev --target all --prefix none --depth 1)"
push_users="$(grep -v '^houhub-push v' <<<"$push_rdeps" | sort -u || true)"
push_dev_users="$(grep -Ev '^houhub(-push)? v' <<<"$push_dev_rdeps" | sort -u || true)"
if [ -n "$push_users$push_dev_users" ]; then
  echo "::error::only the app's package may depend on houhub-push, and only as a dev-dependency:"
  printf '%s\n' "$push_users" "$push_dev_users" | grep -v '^$' | sort -u
  status=1
else
  echo "houhub-push dependents: ok"
fi

# The desktop build (default features) contains neither the gateway nor the
# phone's core, nor the speech engine; the server build is checked with its tauri check below.
desktop_tree="$(cargo tree --locked -p houhub -e normal,build --target all --prefix none)"
desktop_hits="$(grep -E '^(houhub-(push|mobile-core|speech) v|transcribe-cpp)' <<<"$desktop_tree" | sort -u || true)"
if [ -n "$desktop_hits" ]; then
  echo "::error::the desktop build (houhub) contains test-only packages or the speech engine:"
  echo "$desktop_hits"
  status=1
else
  echo "houhub (desktop build): ok"
fi

# The mobile app (`apps/houhub-mobile`, a Tauri app of its own) and its core
# (`crates/houhub-mobile-core`, the loopback proxy, free of Tauri so the
# crates cell tests it) reach no houhub crate but the relay's device side
# (`houhub-relay-client`, `houhub-relay-proto`): the app shows each computer's
# own page and never links the computer's code (nor the relay server's).
mobile_other_houhub='houhub(-(base|protocol|db-schema|history|macros|extension|core|acp|work|harness|personal-agent|mcp|cli|computer-helper|speech|relay|push))? v'
check houhub-mobile-core "^($mobile_other_houhub|tauri|wry v|axum|sea-orm)"
check houhub-mobile "^($mobile_other_houhub|axum|sea-orm)"

# The middle layer: no edge upward or sideways. Each pattern is what the
# crate must not reach (its own line in `cargo tree` starts the tree, so the
# crate itself is never in its pattern).
check houhub-core '^houhub(-acp|-work|-harness|-personal-agent)? v'
check houhub-acp '^houhub(-work|-harness|-personal-agent)? v'
check houhub-work '^houhub(-harness|-personal-agent)? v'
check houhub-harness '^houhub(-work|-personal-agent)? v'
check houhub-personal-agent '^houhub(-harness)? v'

# The server build: no tauri anywhere in it, nor the test-only push gateway
# and phone core, nor the speech engine.
server_tree="$(cargo tree --locked -p houhub --no-default-features --features server-bin -e normal,build --target all --prefix none)"
tauri_hits="$(grep -E '^(tauri|wry v|houhub-(push|mobile-core|speech) v|transcribe-cpp)' <<<"$server_tree" | sort -u || true)"
if [ -n "$tauri_hits" ]; then
  echo "::error::the server build (houhub --no-default-features --features server-bin) contains the desktop runtime, test-only packages or the speech engine:"
  echo "$tauri_hits"
  status=1
else
  echo "houhub (server build): ok"
fi

exit "$status"
