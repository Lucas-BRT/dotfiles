# furnarius

My working defaults for coding agents (Claude Code, Codex, OpenCode, Antigravity, Copilot CLI), installable on any Linux machine without extra services.

- `AGENTS.md`: the short core every agent loads in every session.
- `rules/`: detail pages the core tells the agent to open only when needed.
- `bin/visual-check.sh`: screenshots a page at three widths with headless Firefox; the frontend rule tells agents to run it.
- `install.sh`: adds a managed block to each agent's global instruction file, including [tayassu](https://github.com/Lucas-BRT/tayassu) profiles. Existing content is kept.

```bash
./install.sh --dry-run   # preview
./install.sh             # install or update
./install.sh --check     # verify every target has the current version
./install.sh --uninstall
```

Run it again after creating a new tayassu profile. The agent CLIs must be on `PATH` (check this in non-interactive SSH sessions); with none found, every mode fails without changing anything. Claude Code gets a one-line import of `AGENTS.md` in its user `CLAUDE.md`; project `AGENTS.md` files keep loading.

## Development

`git config core.hooksPath .githooks`, then `bash tests/install_test.sh`. The pre-push hook needs `shellcheck`.
