# Rust

## Rust workspace layout

In every Rust project with a workspace, use these directories at the root:

- `apps/` for executable binaries.
- `crates/` for library crates.
- `tools/` for development utilities and internal automation (for example, generating examples). Never name it `xtask`: the name does not say what the component does.

Pin the toolchain to an exact version in `rust-toolchain.toml` (today `1.99.1`), never a floating `stable` or `nightly`. A fixed version keeps CI from breaking when a new toolchain ships.

## Rust code style

### Rust: methods over free functions

Model domain values as real types with methods, not type aliases plus free functions. Example: `Rgb` becomes a struct with `luminance`, `contrast`, `saturation`, `FromStr` (parse `#rrggbb`) and `Display` (write hex), replacing the loose `parse_hex`, `hex`, `luminance`, `contrast` and `saturation` functions over `[u8; 3]`.

- Prefer standard traits for conversions: `FromStr`, `Display`, `From`/`TryFrom`.
- Add a custom trait only when several types must share one interface.
- Keep a free function only when no type owns the behaviour (for example axum handlers, small private helpers).

How to apply: when writing or touching code, ask which type a function operates on and make it a method or trait impl there.

### Rust: named constants, no bare literals

Never leave bare numeric (or other magic) literals in code. Limits, sizes, durations, defaults, pool sizes, retry delays, test settings and fixture values all become `const NAME` declarations with a doc comment, in the file that uses them. A value shared by several files lives once and is imported.

- Error messages that mention a limit are built from the constant (`format!`), not retyped.
- HTTP statuses in tests use `StatusCode::…`, not numbers.
- A range such as `1..=MAX_LEN` may keep the literal lower bound only when it just means "non-empty".

How to apply: declare constants before use in every file written or ported; when touching older code, convert the literals in the parts you change.

## Rust backends: the usual crates

In Rust backend services, use:

- `anyhow` for application and binary errors, with `.context`.
- `thiserror` for typed errors exposed by modules or rendered as API responses.
- `tracing` + `tracing-subscriber` (env filter) for logging.
- `tower-http` layers (for example `TraceLayer`) and other established backend crates.

No `Box<dyn Error>` plumbing and no `println!` logging. Pin each crate once in `[workspace.dependencies]`.

## Rust: CI and build-time rules

Standing rules for every Rust project. Follow them when creating or changing CI, `Cargo.toml` profiles or Dockerfiles; say so if a repo has a good reason to differ.

Tests: always use `cargo nextest`. Use `cargo test` only with a stated, valid reason, such as doctests, which nextest does not run.

### CI (GitHub Actions)
- `concurrency: group: ci-${{ github.workflow }}-${{ github.ref }}` with `cancel-in-progress: true` on CI. Not on release workflows.
- `permissions: contents: read` by default; widen per job only.
- `env`: `CARGO_TERM_COLOR: always`, `CARGO_INCREMENTAL: "0"`, `CARGO_NET_RETRY: "10"`.
- `Swatinem/rust-cache@v2` in every Rust job, pinned to a commit SHA with the version in a comment; give jobs of one workspace the same `shared-key`.
- `--locked` on every `cargo` call. One `cargo clippy --workspace --all-targets -- -D warnings` and one `cargo nextest run --locked --workspace` (instead of `cargo test` to speed up test runs; keep `cargo test --doc --locked --workspace` only when doc-tests exist), not one job per crate.
- Install `cargo-nextest` with a pinned version (e.g. `taiki-e/install-action` pinned by commit SHA with `tool: nextest@<version>` or cached `cargo install cargo-nextest --version <version> --locked`).
- Cache other installed tools by version (`actions/cache` keyed on the tool version) and run `cargo install <tool> --version X --locked` only on a cache miss.
- Pin third-party actions by commit SHA.

### Cargo profiles
- `[profile.dev]`: `debug = 0` (or `"line-tables-only"`) and `[profile.dev.package."*"] debug = false`. Raise `opt-level` for dependencies or a hot crate only when a dev run is visibly slow.
- `[profile.release]`: `strip = true`. Where release build time matters, `lto = "thin"` and `codegen-units = 16`.
- Servers shipped in images get their own profile, e.g. `[profile.website]` that `inherits = "release"` with `opt-level = "s"`, `lto = "fat"`, `codegen-units = 1`: I/O-bound, so size beats speed.

### Not adopted yet
`sccache` and a faster linker (`mold`/`lld`) are not used in these repos. Measure on the repo before proposing them.
