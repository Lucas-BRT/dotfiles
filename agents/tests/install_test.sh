#!/usr/bin/env bash
# Runs install.sh against a throwaway HOME with fake agent binaries.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
mkdir -p "$t/bin" "$t/home/.codex" "$t/xdg/toly/profiles/codex/p1" "$t/xdg/toly/profiles/claude/c1"
for a in claude codex opencode agy copilot; do printf '#!/bin/sh\n' >"$t/bin/$a"; chmod +x "$t/bin/$a"; done
printf '# Existing\n\nkeep me\n' >"$t/home/.codex/AGENTS.md"
cp "$t/home/.codex/AGENTS.md" "$t/orig"
ln -s "$t/home/.codex/AGENTS.md" "$t/xdg/toly/profiles/codex/p1/AGENTS.md"

run() { env -i HOME="$t/home" XDG_DATA_HOME="$t/xdg" PATH="$t/bin:/usr/bin:/bin" bash "$repo/install.sh" "$@"; }
fail() { echo "FAIL: $1" >&2; exit 1; }

run --dry-run >/dev/null
[[ ! -e $t/home/.claude/CLAUDE.md ]] || fail "dry run wrote files"
run >/dev/null
run --check >/dev/null || fail "check after install"
[[ -x $t/home/.config/furnarius/bin/visual-check.sh ]] || fail "visual check script not installed"
# shellcheck disable=SC2016 # the backticks are literal Markdown, not a command substitution
for f in $(grep -oE '`[a-z-]+\.md`' "$repo/AGENTS.md" | tr -d '`' | grep -v '^AGENTS'); do
  [[ -f $t/home/.config/furnarius/rules/$f ]] || fail "core points to a missing rule file: $f"
done
grep -q '@~/.config/furnarius/AGENTS.md' "$t/xdg/toly/profiles/claude/c1/CLAUDE.md" || fail "claude profile import"
grep -q 'keep me' "$t/home/.codex/AGENTS.md" || fail "existing content lost"
[[ -L $t/xdg/toly/profiles/codex/p1/AGENTS.md ]] || fail "symlink replaced"
[[ $(grep -c 'furnarius:begin' "$t/home/.codex/AGENTS.md") == 1 ]] || fail "duplicated block"
[[ $(run | grep -c '^wrote') == 0 ]] || fail "second run is not a no-op"
run --uninstall >/dev/null
cmp -s "$t/orig" "$t/home/.codex/AGENTS.md" || fail "uninstall did not restore the original"
[[ ! -e $t/home/.claude/CLAUDE.md ]] || fail "uninstall left a created file"
# A not-yet-migrated install (tayassu tree only) is still managed.
rm -rf "$t/xdg"
mkdir -p "$t/xdg/tayassu/profiles/codex/p2"
run >/dev/null
grep -q 'furnarius:begin' "$t/xdg/tayassu/profiles/codex/p2/AGENTS.md" || fail "legacy tayassu profile not managed"
printf '<!-- furnarius:begin broken\nimportant\n' >"$t/home/.codex/AGENTS.md"
if run >/dev/null; then fail "unbalanced markers accepted"; fi
grep -q important "$t/home/.codex/AGENTS.md" || fail "unbalanced file was modified"
# With no agent on PATH, every mode must fail without touching anything.
run >/dev/null 2>&1 || true
rm "$t"/bin/*
mkdir -p "$t/empty"
snapshot() { find "$t/home" "$t/xdg" -type f -exec sha256sum {} + | sort; }
before=$(snapshot)
for mode in "" --dry-run --check --uninstall; do
  if run ${mode:+"$mode"} >"$t/out" 2>&1; then fail "no agents accepted in mode '${mode:-install}'"; fi
  grep -q 'no supported agent' "$t/out" || fail "missing message in mode '${mode:-install}'"
done
[[ $(snapshot) == "$before" ]] || fail "files changed with no agent on PATH"
echo "install tests passed"
