//! `houhub-cli`: run a prompt through a running houhub from a script or CI.
//! Everything is in the `houhub_cli` library; see `docs/cli.md`.

fn main() -> std::process::ExitCode {
    houhub_cli::main()
}
