#!/usr/bin/env bash
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

. "$root/setup-user.sh"
for phase in packages toly mise links; do . "$root/phases/$phase.sh"; done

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
    # Not "|| rc=$?": that context disables errexit inside configure_user.
    set +e
    configure_user "$@"
    rc=$?
    if ((rc == 0)); then
      case $1 in
        --config-only) link_configs install; rc=$? ;;
        --uninstall) link_configs uninstall; rc=$? ;;
      esac
    fi
    if [[ $1 == --check ]]; then
      link_configs check || rc=1
    fi
    exit "$rc"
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

if ((!user_only)); then
  install_packages
fi

bootstrap_mise
install_toly

if ((dry_run)); then
  configure_user --dry-run
  link_configs dry-run
  bash "$root/agents/sync.sh" --dry-run
else
  configure_user
  link_configs install
  bash "$root/agents/sync.sh"
fi
