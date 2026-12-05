#!/usr/bin/env bash
# furnarius: installs the agent workflow for every coding agent found on this machine.
# No dependencies beyond bash and coreutils. Idempotent.
#
#   ./install.sh             install or update
#   ./install.sh --dry-run   show what would change
#   ./install.sh --check     verify every target carries the current version
#   ./install.sh --uninstall remove the managed blocks and the installed rules
#
# Existing instruction files are never replaced: only the block between the
# markers is managed. Run again after creating a new toly profile.
set -euo pipefail

SRC=$(cd "$(dirname "$0")" && pwd)
DEST="$HOME/.config/furnarius"
# toly owns the profiles; tayassu is its former name and still works unmigrated.
PROFILES="${XDG_DATA_HOME:-$HOME/.local/share}/toly/profiles"
[[ -d $PROFILES ]] || PROFILES="${XDG_DATA_HOME:-$HOME/.local/share}/tayassu/profiles"
BEGIN='<!-- furnarius:begin'
END='<!-- furnarius:end -->'
MODE=${1:-install}
case $MODE in install|--dry-run|--check|--uninstall) ;; *) sed -n '2,13p' "$0"; exit 2 ;; esac

VERSION=fu-$(cd "$SRC" && cat AGENTS.md rules/*.md bin/*.sh | sha256sum | cut -c1-8)
STAMP=$(date +%Y%m%d-%H%M%S)
declare -A SEEN=()
FAILED=0

# add <kind> <file>: register a target once, following symlinks
TARGETS=()
add() {
  local real
  real=$(readlink -m "$2")
  [[ -n ${SEEN[$real]:-} ]] && return 0
  SEEN[$real]=1
  TARGETS+=("$1:$real")
}

has() { command -v "$1" >/dev/null 2>&1; }

shopt -s nullglob
if has claude; then
  add claude "$HOME/.claude/CLAUDE.md"
  for p in "$PROFILES"/claude/*/; do add claude "${p}CLAUDE.md"; done
fi
if has codex; then
  add inline "$HOME/.codex/AGENTS.md"
  for p in "$PROFILES"/codex/*/; do add inline "${p}AGENTS.md"; done
fi
if has opencode; then
  add inline "$HOME/.config/opencode/AGENTS.md"
  for p in "$PROFILES"/opencode/*/; do add inline "${p}home/.config/opencode/AGENTS.md"; done
fi
if has agy || has gemini; then
  add inline "$HOME/.gemini/GEMINI.md"
  for p in "$PROFILES"/agy/*/; do add inline "${p}home/.gemini/GEMINI.md"; done
fi
if has copilot; then
  add inline "$HOME/.copilot/copilot-instructions.md"
  for p in "$PROFILES"/copilot/*/; do add inline "${p}copilot-instructions.md"; done
fi

# Refuse to edit a file whose markers are unbalanced: stripping it could lose text.
balanced() {
  [[ ! -f $1 ]] && return 0
  local b e
  b=$(grep -cF "$BEGIN" "$1" || true)
  e=$(grep -cxF "$END" "$1" || true)
  [[ $b == "$e" && $b -le 1 ]]
}

strip_block() {
  awk -v b="$BEGIN" -v e="$END" '
    index($0, b) == 1 { skip = 1; next }
    skip && $0 == e   { skip = 0; next }
    !skip             { lines[++n] = $0 }
    END { while (n && lines[n] == "") n--; for (i = 1; i <= n; i++) print lines[i] }
  ' "$1"
}

block() {
  printf '%s %s (managed by install.sh, do not edit) -->\n' "$BEGIN" "$VERSION"
  if [[ $1 == claude ]]; then
    printf 'Workflow version: %s\n@~/.config/furnarius/AGENTS.md\n' "$VERSION"
  else
    printf 'Workflow version: %s\n\n' "$VERSION"
    cat "$SRC/AGENTS.md"
  fi
  printf '%s\n' "$END"
}

# Without targets every mode would "succeed" while doing nothing, and --uninstall
# would delete the rules that installed blocks still point to.
if ((${#TARGETS[@]} == 0)); then
  echo "error: no supported agent found on PATH (claude, codex, opencode, agy, gemini, copilot); nothing was changed" >&2
  exit 1
fi

if [[ $MODE == install ]]; then
  mkdir -p "$DEST/rules" "$DEST/bin"
  install -m 755 "$SRC"/bin/*.sh "$DEST/bin/"
  install -m 644 "$SRC/AGENTS.md" "$DEST/AGENTS.md"
  rm -f "$DEST"/rules/*.md
  install -m 644 "$SRC"/rules/*.md "$DEST/rules/"
fi

for target in "${TARGETS[@]}"; do
  kind=${target%%:*}
  file=${target#*:}
  if ! balanced "$file"; then
    echo "SKIP (unbalanced markers, fix by hand): $file"
    FAILED=1
    continue
  fi
  case $MODE in
    --dry-run) echo "would manage [$kind] $file$([[ -f $file ]] && echo ' (keeps existing content)' || echo ' (new)')" ;;
    --check)
      if [[ -f $file ]] && grep -qF "$BEGIN $VERSION " "$file"; then echo "ok      $file"; else echo "MISSING $file"; FAILED=1; fi ;;
    *)
      [[ $MODE == --uninstall && ! -f $file ]] && continue
      new=$(mktemp)
      [[ -f $file ]] && strip_block "$file" >"$new"
      if [[ $MODE == install ]]; then
        [[ -s $new ]] && echo >>"$new"
        block "$kind" >>"$new"
      fi
      if [[ -f $file ]]; then
        if cmp -s "$new" "$file"; then rm -f "$new"; echo "unchanged $file"; continue; fi
        mkdir -p "$DEST/backups/$STAMP"
        cp -p "$file" "$DEST/backups/$STAMP/$(echo "$file" | tr / _)"
      fi
      mkdir -p "$(dirname "$file")"
      if [[ $MODE == --uninstall && ! -s $new ]]; then
        rm -f "$file"; echo "removed $file"
      else
        cat "$new" >"$file"; echo "wrote   $file"
      fi
      rm -f "$new" ;;
  esac
done

if [[ $MODE == --uninstall ]]; then
  rm -f "$DEST/AGENTS.md" "$DEST"/rules/*.md "$DEST"/bin/*.sh
  echo "backups kept in $DEST/backups"
fi
echo "version $VERSION, ${#TARGETS[@]} targets"
exit $FAILED
