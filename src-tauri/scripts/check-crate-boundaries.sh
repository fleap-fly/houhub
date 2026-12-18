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
# Checks the normal and build dependencies (not dev-dependencies) of every
# target platform, so a macOS- or Windows-only edge is caught on Linux too.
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
other_houhub='houhub(-(base|protocol|db-schema|history|macros|extension|core|acp|work|harness|personal-agent|mcp|cli|computer-helper))? v'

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

# The relay and its protocol crate.
check houhub-relay-proto "^($other_houhub|tauri|wry v|axum|sea-orm|tokio)"
check houhub-relay "^($other_houhub|tauri|wry v|sea-orm)"

# The middle layer: no edge upward or sideways. Each pattern is what the
# crate must not reach (its own line in `cargo tree` starts the tree, so the
# crate itself is never in its pattern).
check houhub-core '^houhub(-acp|-work|-harness|-personal-agent)? v'
check houhub-acp '^houhub(-work|-harness|-personal-agent)? v'
check houhub-work '^houhub(-harness|-personal-agent)? v'
check houhub-harness '^houhub(-work|-personal-agent)? v'
check houhub-personal-agent '^houhub(-harness)? v'

# The server build: no tauri anywhere in it.
server_tree="$(cargo tree --locked -p houhub --no-default-features --features server-bin -e normal,build --target all --prefix none)"
tauri_hits="$(grep -E '^(tauri|wry v)' <<<"$server_tree" | sort -u || true)"
if [ -n "$tauri_hits" ]; then
  echo "::error::the server build (houhub --no-default-features --features server-bin) contains the desktop runtime:"
  echo "$tauri_hits"
  status=1
else
  echo "houhub (server build): ok"
fi

exit "$status"
