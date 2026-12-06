#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
export HOME
HOME=$(mktemp -d)
trap 'rm -rf -- "$HOME"' EXIT
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share"
export PATH="$HOME/bin:$PATH" TEST_SKILL_NAMES="$root/agents/skills/names.txt"
profile="$XDG_DATA_HOME/toly/profiles/claude/test-account"
codex_profile="$XDG_DATA_HOME/toly/profiles/codex/test-codex"
mkdir -p "$HOME/bin" "$profile" "$codex_profile" "$HOME/.claude/skills"
ln -s "$HOME/.claude/skills" "$profile/skills"
printf '%s\n' '{"mcpServers":{"existing":{"command":"user-tool"},"alphaxiv":{"url":"https://existing.invalid"}},"userSetting":true}' > "$profile/.claude.json"
printf '%s\n' 'Local instructions.' > "$profile/CLAUDE.md"

cat > "$HOME/bin/toly" <<'TOLY'
#!/bin/sh
[ "$*" = 'ls --json' ] || exit 2
printf '%s\n' '{"accounts":[{"provider":"claude","id":"test-account"},{"provider":"codex","id":"test-codex"}]}'
TOLY
cat > "$HOME/bin/mise" <<'MISE'
#!/usr/bin/env bash
set -euo pipefail
[[ $1 == --cd && $2 == / ]]
case $3 in
  which) [[ $4 == ai-memory ]]; printf '%s\n' "$HOME/bin/ai-memory" ;;
  exec)
    [[ $4 == github:akitaonrails/ai-memory && $5 == -- && $6 == ai-memory ]]
    shift 6
    exec "$HOME/bin/ai-memory" "$@" ;;
  *) exit 2 ;;
esac
MISE
cat > "$HOME/bin/ai-memory" <<'MEMORY'
#!/usr/bin/env bash
set -euo pipefail
[[ $1 == install-skills ]]
if [[ $2 == --target-dir ]]; then
  while IFS= read -r name; do
    [[ $name == ai-memory-* ]] || continue
    mkdir -p "$3/$name"
    printf '%s\n' '<!-- ai-memory-managed: routing-skill -->' > "$3/$name/SKILL.md"
  done < "$TEST_SKILL_NAMES"
else
  [[ "$*" == 'install-skills --scope global --agent grok' ]]
  mkdir -p "$HOME/.grok/rules"
  touch "$HOME/.grok/rules/ai-memory-handoff.md"
fi
MEMORY
cat > "$HOME/bin/git" <<'GIT'
#!/usr/bin/env bash
set -euo pipefail
[[ $1 == clone ]]
while IFS= read -r name; do
  case "$5:$name" in
    */charles-skills.git:charles-*|*/Chisle.git:chisle|*/deep-research.git:deep-research|*/modern-web-guidance.git:modern-web-guidance)
      mkdir -p "$6/skills/$name"
      printf '# %s\n' "$name" > "$6/skills/$name/SKILL.md" ;;
  esac
done < "$TEST_SKILL_NAMES"
GIT
cat > "$HOME/bin/codex" <<'MCP'
#!/usr/bin/env bash
set -euo pipefail
[[ $1 == mcp ]]
config="${CODEX_HOME:-${GROK_HOME:?}}/config.toml"
if [[ $2 == list ]]; then
  if [[ -f $config ]]; then
    sed -n 's/^\[mcp_servers\.\([a-zA-Z0-9_-]*\)\]$/\1/p' "$config" | jq -Rn '[inputs|{name:.}]'
  else
    printf '[]\n'
  fi
else
  [[ $2 == add ]]
  printf '\n[mcp_servers.%s]\n# %s\n' "$3" "${*:4}" >> "$config"
fi
MCP
cp "$HOME/bin/codex" "$HOME/bin/grok"
chmod +x "$HOME/bin/"*
unset CODEX_HOME GROK_HOME

setup() { "$root/setup.sh" --agents-only "$@"; }

setup --dry-run >/dev/null
if setup --check > "$HOME/check.log"; then exit 1; fi
grep -q 'test-account' "$HOME/check.log"
[[ ! -e $HOME/.codex && ! -e $XDG_CONFIG_HOME ]]
setup > "$HOME/apply.log"
setup --check
[[ -f $profile/skills/deep-research/SKILL.md && -L $profile/skills ]]
[[ -f $codex_profile/skills/chisle/SKILL.md ]]
[[ -f $profile/skills/modern-web-guidance/SKILL.md && -f $codex_profile/skills/modern-web-guidance/SKILL.md ]]
grep -Fxq '[mcp_servers.toly_statusline]' "$codex_profile/config.toml"
grep -q '__statusline-codex test-codex$' "$codex_profile/config.toml"
jq -e '.userSetting and (.mcpServers.existing.command == "user-tool")
      and (.mcpServers.alphaxiv.url == "https://existing.invalid")
      and (.mcpServers["ai-memory"].command | endswith("/mise"))
      and (.mcpServers["ai-memory"].args | index("github:akitaonrails/ai-memory") != null)' "$profile/.claude.json" >/dev/null
grep -Fxq 'Local instructions.' "$profile/CLAUDE.md"
[[ $(grep -c 'dotfiles:shared-agent-instructions:start' "$profile/CLAUDE.md") == 1 ]]
find "$XDG_CONFIG_HOME/dotfiles/backups" -name .claude.json -type f | grep -q .
setup > "$HOME/repeat.log"
! grep -Eq '^(Updated|Synced|Agent backups):? ' "$HOME/repeat.log"
printf '%s\n' 'Agent setup smoke test passed.'
