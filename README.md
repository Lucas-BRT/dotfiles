# Dotfiles

Bash workstation setup for Pop!_OS 24.04 amd64. Run as your normal user.
The system package phase uses sudo.

| Path | Purpose |
| --- | --- |
| `git/config` | Shared Git settings included from `~/.gitconfig` |
| `git/ignore` | Global Git ignore patterns |
| `mise/config.toml` | Global mise tools |
| `zed/` | Zed settings, symlinked into `~/.config/zed` |
| `ssh/config.example` | SSH config template; the real `~/.ssh/config` stays local |
| `phases/` | Setup phases sourced by `setup.sh` (packages, toly, mise, links) |
| [packages/](packages/README.md) | Pop!_OS package manifests and manual install commands |
| [agents/AGENTS.md](agents/AGENTS.md) | Shared agent instructions for manual use |
| [agents/skills/](agents/skills/README.md) | Skill sources and install commands |
| [agents/mcp/](agents/mcp/README.md) | MCP configuration templates |
| [agents/pi-roam/](agents/pi-roam/README.md) | Pi Roam local LLM and search MCP templates |

## Install

On Pop!_OS, run the [curl installer](https://raw.githubusercontent.com/Lucas-BRT/dotfiles/main/install.sh) as your normal user:

```bash
curl -fsSL https://raw.githubusercontent.com/Lucas-BRT/dotfiles/main/install.sh | bash
```

The installer downloads `main` into a temporary directory and forwards any
arguments to `setup.sh`. To preview setup, append `-s -- --dry-run` after
`bash`.

From a local checkout:

```bash
./setup.sh --dry-run
./setup.sh
./setup.sh --check
```

The default run configures APT for Steam, Docker and Tailscale, installs the
package manifests and user Flatpaks, bootstraps mise if missing, installs
Toly from the rolling preview channel built from `develop`, applies
Git and Bash configuration, loads Node for OpenCode’s install, installs the
mise tools, and
syncs agent skills, instructions, and MCP registrations.
Setup saves the preview channel for future `toly update` runs. A new Bash
session activates mise. Sign in to services separately.

- `--user-only` skips APT and Flatpak. Requires `jq`, Git, and curl.
- `--config-only` writes user configuration without installing software.
- `--check` reports user configuration drift. `--dry-run` previews setup
  without writing files or contacting package servers.
- Rerun setup to retry a failed phase. Completed package operations persist.

The installer writes Git and mise assets under `${XDG_CONFIG_HOME:-$HOME/.config}`
and manages one include block in `~/.gitconfig`. It replaces the destination
mise config and global Git ignore with the repository versions. Existing files
that change are backed up under `dotfiles/backups/run-*` in the config directory.
The installer prints the backup directory and preserves existing file modes.

Keep machine-specific Git settings in `~/.gitconfig` after the managed block.
The installer validates marker order and refuses symlinked destination files.
`--check` exits 1 on drift and leaves the filesystem untouched.

`./setup.sh --uninstall` removes managed blocks from Git and from Bash and SSH
if installed by an older checkout. The copied Git and mise files stay in place.
To migrate earlier Bash and SSH settings, move anything you still use into your
local config before removing those blocks. Uninstall also removes the Bash activation block. Installed packages, Flatpaks,
and mise tools stay in place.

## Linked configs

Each directory in `link_packages` (`phases/links.sh`, today only `zed/`) mirrors
`$HOME` and is linked with GNU Stow (`--no-folding`), after other tools are
installed. If `stow` is missing during apply, setup installs it via APT.
Existing files are moved to `dotfiles/backups/links-*`. `--check` reports files
that are not linked, and `--uninstall` removes the links. Edit the files in the
checkout, not through a copy.

## Agent setup

`./setup.sh --agents-only` applies the same agent configuration without
running APT, Flatpak, or mise. It requires Toly, mise, the installed agent CLIs,
`jq`, Git, and curl. It follows Toly's registered profiles, installs ai-memory
skills and your own skills from `Lucas-BRT/skills`, merges the shared instruction block, and adds
missing MCP entries. Mise provides the ai-memory CLI. Existing MCP entries and
unrelated skills are preserved.
Changed files and replaced skills are backed up under `dotfiles/backups`.

`./setup.sh --agents-only --dry-run` previews the scope without downloading.
`./setup.sh --agents-only --check` reports missing skills, instruction drift,
and missing MCP entries. Remote sign-in and connectivity are separate checks.

Run `./skills.sh list` for the catalog, or `./skills.sh install` to refresh
only ai-memory skills.

## Verify

```bash
bash tests/setup-test.sh
bash tests/agents-test.sh
```
