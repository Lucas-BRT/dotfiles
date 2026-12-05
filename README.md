# dotfiles

User-level configuration for the coding agents on this machine — instructions,
skills, Chisle and Rust — installed by one idempotent script. No service
required, nothing beyond `bash`, coreutils and `python3`.

- `agents/`: the agent workflow (formerly the separate `furnarius` repo).
  `AGENTS.md` is the short core every agent loads each session; `rules/` holds
  the detail pages it opens only when needed; `bin/visual-check.sh` screenshots
  a page at three widths with headless Firefox, as the frontend rule asks.
  `agents/install.sh` writes a marker-delimited block into the global
  instruction file of every agent it finds on `PATH` — Claude Code, Codex,
  OpenCode, Antigravity/Gemini and Copilot CLI — and into every toly profile.
  Existing text is kept; only the managed block is replaced. Claude Code gets a
  one-line import of `~/.config/furnarius/AGENTS.md`, so project `AGENTS.md`
  files keep loading.
- `skills/`: the global skill allowlist (the six ai-memory skills, `chisle`,
  `rupicola`, `deep-research`). The installer copies the versioned files; the
  apps themselves are installed separately.
- `chisle_block.py`, `sync-skills.py`, `codex_skill_policy.py`: the skill
  allowlist, the Chisle block merger and the Codex skill policy.
- `rust/`: `~/.cargo/config.toml` (sccache wrapper, shared build dir) and
  `~/.config/sccache/config` (30 GiB disk cache, sccache v0.19.0 pinned by
  sha256).

## Usage

```bash
./install.sh --dry-run   # preview agent blocks and skills
./install.sh             # install or update everything
./install.sh --check     # every agent block carries the current version?
./install.sh --uninstall # remove the managed agent blocks

./install.sh --agents-only [--dry-run|--check|--uninstall]
./install.sh --skills-only [--dry-run]
```

Run the full installer again after creating a new toly profile. The agent CLIs
must be on `PATH` (check non-interactive SSH sessions); with none found every
mode fails without changing anything.

Skills are copied into the user-wide roots of each agent. Global skills outside
the allowlist, and extra synced copies inside agent roots, are moved to
`~/.local/state/dotfiles/skill-backups/` rather than deleted; project checkouts
are untouched. In Codex the extra skills discovered by the app server are
disabled while plugins are preserved, and unlisted skills in the Antigravity CLI
internal directory are archived (an Antigravity update may recreate them).

Chisle is always on: a Claude Code `SessionStart` hook prints
`~/.claude/chisle-rules.md`, and the same rules are merged as a block into the
global instruction file of Codex (`~/.codex/AGENTS.md`), Gemini
(`~/.gemini/GEMINI.md`) and OpenCode (`~/.config/opencode/AGENTS.md`). In a
managed file only the Chisle block is updated, other tools' blocks are preserved,
and the previous file is copied to `~/.local/state/dotfiles/backups/`. A file
whose old block cannot be identified safely is skipped with a warning.

Rust setup only writes `~/.cargo/config.toml` and `~/.config/sccache/config`
when they are missing or already managed by this repo; the shared build
directory lives in `~/.cache/cargo-build` (a btrfs subvolume on btrfs, so the
constant rewrites stay out of `/home` snapshots). Nothing here enters a project
repository.

Secrets and private agent configuration stay out of this repository.

## Development

```bash
git config core.hooksPath .githooks
bash agents/tests/install_test.sh
python3 -m unittest discover -s tests
```

The pre-push hook needs `shellcheck` and runs both suites.

To refresh the committed skills, use `ai-memory install-skills --target-dir
"$PWD/skills"`; for Rupicola, copy its `SKILL.md` and `reference/` directory
from the upstream checkout into `skills/rupicola/`.
