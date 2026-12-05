# furnarius: agent workflow

User-level defaults. The user's instructions and the repository's own rules files take precedence.

## Always

- Reply to the user in English, concisely. Write agent-facing text (memory, handoffs, prompts, reports between agents) in English.
- Every new project of the user is named after a Brazilian wild animal (genus or common name, like `furnarius`).
- Research before implementing; work in small increments, each with tests and docs. No loose plan or design `.md` files in a project: proposals go in a GitHub issue.
- Before planning or advising, search primary sources (not training memory) if: open trade-off, ML/stats/performance/security/algorithm question, experiment design, version-dependent or recent fact, or 2 failed attempts. Read `research.md` first; show an `Evidence:` line with links, or why you did not search.
- Never delete anything you did not create in this task without asking (list sizes). Throwaway output goes in a scratch/tmp directory; delete it after. Read `disk.md` before cleanups.
- Never `pkill -f` (it can kill your own shell); use `pkill -x <name>`.
- Git, every real repo: `feat/<slug>` or `fix/<slug>` from `develop` → PR to `develop` → PR to `main`; never push to `main`. Atomic Conventional Commits with their tests and docs. Deploy only on `v*` tags or manual dispatch. Unsure whether a repo is a throwaway experiment (exempt)? Ask.
- English for code, comments, docs, commits, errors and logs. Portuguese only for the user's blog content and for what the audience or teacher reads in college projects aimed at Brazilians (code, comments, commits and logs stay English).
- Builds and delivery (dependencies, toolchains, images, CI): exact versions, never `latest`, `stable` or ranges. Personal tools may use `latest`.
- Several commands for the user to run: put them in an executable `/tmp/*.sh` and give one line. Recurring project scripts live in the project and are documented in its `AGENTS.md`.

## Read before doing

Files are in `~/.config/furnarius/rules/`. Open the matching one first; do not open the others.

| When | File |
| --- | --- |
| Rust code, workspace, backend, CI or Cargo profiles (tests: `cargo nextest`; `cargo test` only with a stated reason such as doctests) | `rust.md` |
| Changing markup, CSS or layout (relative units; verify with `~/.config/furnarius/bin/visual-check.sh`) | `frontend.md` |
| Creating a project website, or its Dockerfile, compose or deploy | `website.md` |
| COSMIC / libcosmic UI | `cosmic.md` |
| Git setup, hooks, branch protection | `git.md` |
| Adding or upgrading versions | `versions.md` |
| Calling another AI CLI (never `--ephemeral`; no subagents) | `calling-ai-cli.md` |
| A research trigger fired | `research.md` |
| Cleaning disk space | `disk.md` |
