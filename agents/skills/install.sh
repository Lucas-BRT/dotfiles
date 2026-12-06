#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
CATALOG="$ROOT/README.md"

usage() {
  printf 'Usage: %s [list|install|update] [--dry-run]\n' "${0##*/}" >&2
}

run_commands() {
  local dry_run=$1
  local -a ai_memory=(mise --cd / exec github:akitaonrails/ai-memory -- ai-memory install-skills --scope global)

  if ((dry_run)); then
    printf '%s\n' "${ai_memory[*]}"
    return
  fi

  command -v mise >/dev/null 2>&1 || {
    printf 'error: mise is required; see %s\n' \
      'https://mise.jdx.dev/installing-mise.html' >&2
    return 1
  }
  "${ai_memory[@]}"
}

action=${1:-list}
if (($#)); then shift; fi

case $action in
  list)
    (($# == 0)) || { usage; exit 2; }
    cat "$CATALOG"
    ;;
  install|update)
    dry_run=0
    if (($#)); then
      [[ $# == 1 && $1 == --dry-run ]] || { usage; exit 2; }
      dry_run=1
    fi
    run_commands "$dry_run"
    ;;
  --help|-h)
    (($# == 0)) || { usage; exit 2; }
    printf 'Usage: %s [list|install|update] [--dry-run]\n' "${0##*/}"
    ;;
  *)
    usage
    exit 2
    ;;
esac
