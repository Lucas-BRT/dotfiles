#!/usr/bin/env bash
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

. "$root/setup-user.sh"

usage() {
  cat <<'HELP'
Usage: ./setup.sh [--dry-run] [--user-only]
       ./setup.sh --config-only | --check | --uninstall
       ./setup.sh --agents-only [--dry-run|--check]
       ./setup.sh --skills-only [list|install|update] [--dry-run]

Default: install Pop!_OS 24.04 packages and Flatpaks, bootstrap mise,
install Toly from the preview channel, and apply user configuration and tools.
--user-only skips APT and Flatpak. --check checks user configuration files.
HELP
}

if [[ ${1:-} == --skills-only ]]; then
  shift
  (($#)) || set -- install
  exec bash "$root/skills.sh" "$@"
fi

dry_run=0
user_only=0
case ${1:-} in
  --agents-only)
    shift
    exec bash "$root/agents/sync.sh" "$@"
    ;;
  --config-only|--check|--uninstall)
    configure_user "$@"
    exit
    ;;
  --help|-h) usage; exit 0 ;;
esac
for arg in "$@"; do
  case $arg in
    --dry-run) dry_run=1 ;;
    --user-only) user_only=1 ;;
    *) usage >&2; exit 2 ;;
  esac
done

if ((EUID == 0 && !dry_run)); then
  printf '%s\n' 'Run setup as your user. It uses sudo for APT.' >&2
  exit 1
fi

run() {
  if ((dry_run)); then
    printf 'would run'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

if ((!user_only && !dry_run)); then
  . /etc/os-release
  if [[ $ID != pop || $VERSION_ID != 24.04 || $(dpkg --print-architecture) != amd64 ]]; then
    printf '%s\n' 'Full setup targets Pop!_OS 24.04 amd64. Use --user-only elsewhere.' >&2
    exit 1
  fi
fi

scratch='<temporary directory>'
if ((!dry_run)); then
  scratch=$(mktemp -d)
  trap 'rm -rf -- "$scratch"' EXIT
fi

install_packages() {
  local -a apt_packages flatpaks
  mapfile -t apt_packages < <(awk 'NF && $1 !~ /^#/ && $1 != "hydralauncher" {print $1}' "$root"/packages/apt/*/*.txt)
  mapfile -t flatpaks < <(awk 'NF && $1 !~ /^#/ {print $1}' "$root/packages/flatpaks.txt")

  run sudo dpkg --add-architecture i386
  run sudo apt-get -o APT::Update::Error-Mode=any update
  run sudo apt-get install -y ca-certificates curl flatpak git jq
  if ((dry_run)) || ! apt-cache policy docker-ce | grep -F 'https://download.docker.com/linux/ubuntu' >/dev/null; then
    run curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o "$scratch/docker.asc"
    run sudo install -D -m 0644 "$scratch/docker.asc" /etc/apt/keyrings/docker.asc
    if ((!dry_run)); then
      printf '%s\n' 'deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu noble stable' > "$scratch/docker.list"
    fi
    run sudo install -D -m 0644 "$scratch/docker.list" /etc/apt/sources.list.d/docker.list
  fi
  if ((dry_run)) || ! apt-cache policy tailscale | grep -F 'https://pkgs.tailscale.com/stable/ubuntu' >/dev/null; then
    local tailscale_base=https://pkgs.tailscale.com/stable/ubuntu
    run curl -fsSL "$tailscale_base/noble.noarmor.gpg" -o "$scratch/tailscale.gpg"
    run curl -fsSL "$tailscale_base/noble.tailscale-keyring.list" -o "$scratch/tailscale.list"
    run sudo install -D -m 0644 "$scratch/tailscale.gpg" /usr/share/keyrings/tailscale-archive-keyring.gpg
    run sudo install -D -m 0644 "$scratch/tailscale.list" /etc/apt/sources.list.d/tailscale.list
  fi
  run sudo apt-get -o APT::Update::Error-Mode=any update
  run sudo apt-get install -y "${apt_packages[@]}"

  if ((dry_run)) || [[ $(dpkg-query -W -f='${db:Status-Status}' hydralauncher 2>/dev/null || true) != installed ]]; then
    local hydra="$scratch/hydralauncher_4.4.0_amd64.deb"
    run curl -fsSL https://github.com/hydralauncher/hydra/releases/download/v4.4.0/hydralauncher_4.4.0_amd64.deb -o "$hydra"
    if ((!dry_run)); then
      printf '%s  %s\n' 7d27db73e8390afd05b59c2c10da56082b2287ce7a95f68c655861a500c75df6 "$hydra" | sha256sum -c -
    fi
    run sudo apt-get install -y "$hydra"
  fi

  run flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  run flatpak install --user --noninteractive -y flathub "${flatpaks[@]}"
}

install_toly() (
  # Toly-launched agents can inherit paths for a different home.
  unset TOLY_HOST_HOME TOLY_HOST_CONFIG_FILE TOLY_HOST_STATE_FILE
  unset TOLY_HOST_TELEMETRY_FILE TOLY_HOST_PROFILES_DIR
  local target="$HOME/.local/bin/toly"
  if [[ -x $target ]]; then
    run "$target" update --channel preview
  else
    local installer=https://raw.githubusercontent.com/Lucas-BRT/toly/7ced0b5e1a523437d2d62fa8d458260647d13909/install.sh
    run curl -fsSL "$installer" -o "$scratch/install-toly.sh"
    run env TOLY_CHANNEL=preview TOLY_VERSION=preview TOLY_INSTALL_DIR="$HOME/.local/bin" bash "$scratch/install-toly.sh"
  fi
  run "$target" config set update-channel preview
)

if ((!user_only)); then
  install_packages
fi

if ! command -v mise >/dev/null && [[ ! -x $HOME/.local/bin/mise ]]; then
  run curl -fsSL https://mise.run -o "$scratch/install-mise.sh"
  run env MISE_VERSION=v2026.10.11 MISE_INSTALL_PATH="$HOME/.local/bin/mise" sh "$scratch/install-mise.sh"
fi

install_toly

if ((dry_run)); then
  configure_user --dry-run
  bash "$root/agents/sync.sh" --dry-run
else
  configure_user
  bash "$root/agents/sync.sh"
fi
