# Dotfiles

Bash workstation setup for Pop!_OS 24.04 amd64. Run as your normal user.
The system package phase uses sudo.

| Path | Purpose |
| --- | --- |
| `git/config` | Shared Git settings included from `~/.gitconfig` |
| `git/ignore` | Global Git ignore patterns |
| `mise/config.toml` | Global mise tools |
| [packages/](packages/README.md) | Pop!_OS package manifests and manual install commands |
| [agents/AGENTS.md](agents/AGENTS.md) | Shared agent instructions for manual use |
| [agents/skills/](agents/skills/README.md) | Skill sources and install commands |
| [agents/mcp/](agents/mcp/README.md) | MCP configuration templates |

## Install

From the checkout:
Run with `./setup.sh` or `sh setup.sh`. The script uses Bash on Linux.

```bash
./setup.sh --dry-run
./setup.sh
./setup.sh --check
```

The default run configures APT for Steam, Docker and Tailscale, installs the
package manifests and user Flatpaks, bootstraps mise if missing, installs
Toly from the rolling preview channel built from `develop`, applies
Git and Bash configuration, and runs `mise install` for the configured tools.
Setup saves the preview channel for future `toly update` runs. A new Bash
session activates mise. Sign in to services separately.

- `--user-only` skips APT and Flatpak. Requires curl if mise needs bootstrapping.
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

## Optional setup

Run `./skills.sh list` for the catalog. `./skills.sh install` installs the
ai-memory skills. Use the catalog commands for the other packs.
`./setup.sh --skills-only` provides the same entry point.

Use the [MCP templates](agents/mcp/README.md) when configuring a client.
Workstation setup leaves MCP registration to each client.

## Verify

```bash
bash tests/setup-test.sh
```
