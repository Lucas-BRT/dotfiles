# Web

## Frontend: visual verification before done

After any change to markup, CSS, assets or text that affects layout, verify the result visually at three widths before declaring the task done:

- Desktop: 1280 px
- Tablet: 820 px
- Mobile: 390 px

Capture screenshots with a headless browser on a clean profile (so cached CSS does not hide problems) and look for broken layout, unwanted horizontal scroll and spacing problems at each width. Prefer relative, fluid units (`rem`, `clamp()`, `flex-wrap`) over fixed pixel sizes.

## A project's website lives in the project's workspace

Unless I say otherwise, when I ask for a website for a project it is integrated into that project, not a separate repository.

- **Rust project (the likely case):** the site is a crate in the project's Cargo workspace. Use Rust + Topcoat, server-rendered HTML, unless told otherwise. Its facts (versions, numbers, install command) are read from the product's own files at build time, not typed into the site.
- **Not a Rust project:** do not guess. Ask which framework and which hosting and layout constraints apply before creating anything.
- Whatever the stack, the site gets a `Dockerfile` and a `compose.yml` as described below; for Rust, the CI and profile rules in `rust.md` apply to the site crate too.
- A separate repository, a standalone static site or another framework only when I say so.

### Dockerfile and compose.yml

Every website I create ships a `Dockerfile` and a `compose.yml`, with no exception unless I say so.

#### Dockerfile: multi-stage, built for the layer cache
- First line `# syntax=docker/dockerfile:1`. Build context is the workspace root, so the shared `Cargo.lock` resolves; a `.dockerignore` (or `Dockerfile.dockerignore`) keeps the context small.
- Stages, in this order: tools, recipe or manifests, dependencies, sources, runtime.
  - Each tool (`cargo-chef`, `wasm-bindgen-cli`, `topcoat-cli`) in its own stage with a pinned `--version` and `--locked`, so it rebuilds only when the version changes.
  - Dependencies in their own layer, rebuilt only when a manifest or `Cargo.lock` changes: `cargo chef prepare` in a planner stage, then `cargo chef cook`; or manifests plus stub `main.rs`/`lib.rs`, then touch the real sources afterwards because their mtimes can be older than the stubs.
  - Independent builds (the native site and the WebAssembly module) in separate stages so BuildKit runs them in parallel.
- `RUN --mount=type=cache,target=/usr/local/cargo/registry` on every cargo step. `--locked` always. Build only the site crate (`-p <name>-site`).
- Runtime stage is small: `debian:bookworm-slim` or, for a static musl binary, `scratch`. Run as a non-root user (uid 10001). Set `HOST=0.0.0.0` and `PORT`. `HEALTHCHECK` calls the binary's own flag (`--healthcheck` or `--health`), not curl.

#### compose.yml
- One service for the site: `build: .`, `init: true`, `restart: unless-stopped`, a healthcheck that mirrors the image's.
- Behind Dokploy's Traefik use `expose`, not `ports`, and join the external `dokploy-network`; the domain is set in Dokploy, service and container port. Public URL and similar settings come from `${VAR:-default}` environment variables.
- A separate `compose.local.yml` (or `compose.override.yaml`) for running locally with a published port.
