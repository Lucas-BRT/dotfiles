# Git flow for every repository

This is the standard for every real project. Repositories that do not follow it yet (for example a `dev` branch instead of `develop`, merging locally without a PR, or pushing to `main`) were left that way by oversight and should be brought in line, not copied.

- Branches: create `feat/<slug>` or `fix/<slug>` from `develop`. Open a PR to `develop`, then promote `develop` to `main` with a PR.
- `main` is protected, including for administrators (`enforce_admins`): never push to it directly.
- Commits: Conventional Commits (`feat|fix|chore|docs|refactor|test|ci|build|perf|style|revert`), small and focused. Enforce it in a versioned `commit-msg` hook under `.githooks/`.
- `pre-push` hook: formatting and lint checks (for Rust, `cargo fmt --check` and `cargo clippy --locked --workspace --all-targets -- -D warnings`).
- CI runs on pushes and PRs to `develop` and `main`. Production deploys happen only on `v*` tags or a manual `workflow_dispatch`, never on a plain push.

## Atomic commits

Always make atomic commits: each commit represents one cohesive, self-contained logical change, including its relevant tests and documentation, and never mixes unrelated edits, refactors, or features.

- Split work across small focused commits (e.g., workspace/infra, core domain, adapter/store, CLI wiring) rather than one monolithic commit.
- Keep each commit following Conventional Commits and passing formatting and lint checks on its own whenever practical.
- Applies to every repository.

## Exempt: throwaway experiments

Small throwaway experiment repositories do not need the full flow (no `develop`, protection or hooks). If one of them grows into a real project, apply the flow then. When unsure whether a repository is an experiment, ask.

Rust details (toolchain, lints, hooks, CI): see `rust.md`.
