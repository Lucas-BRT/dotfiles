#!/usr/bin/env bash
set -euo pipefail
umask 077

agents=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}
data=${XDG_DATA_HOME:-$HOME/.local/share}
profiles="$data/toly/profiles"
export PATH="$HOME/.local/bin:$data/mise/shims:$PATH"

mode=${1:-apply}
if (($# > 1)); then exit 2; fi
case $mode in
  --dry-run)
    printf '%s\n' 'Would sync upstream skills, shared instructions, and MCP entries for local agents and registered Toly accounts.'
    exit 0 ;;
  apply|--check) ;;
  *) printf '%s\n' 'Usage: ./setup.sh --agents-only [--dry-run|--check]' >&2; exit 2 ;;
esac

for tool in jq toly; do
  command -v "$tool" >/dev/null || { printf 'Agent setup requires %s.\n' "$tool" >&2; exit 1; }
done

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
backup=
failed=0
declare -A seen_skills seen_instructions seen_mcp
alpha=$(jq -er '.mcpServers.alphaxiv.url' "$agents/mcp/alphaxiv.json")
bridge=$(jq -ce '.mcpServers["ai-memory"]' "$agents/mcp/ai-memory.json")
ai_memory=$(command -v ai-memory || printf '%s\n' "$HOME/.local/bin/ai-memory")
toly_bin=$(command -v toly)
bridge=$(jq -c --arg command "$ai_memory" '.command = $command' <<<"$bridge")

install_ai_memory() {
  [[ -x $ai_memory ]] && return
  local arch checksum archive
  arch=$(uname -m)
  case $arch in
    x86_64) checksum=cde3c286bd81854a6b724746b86fe5def5ffd0c9a46ee7abccfa00796561b791 ;;
    aarch64) checksum=635d537b2ea0118f30c54f0bff813ce187d6664993766d69965447fe1d3253af ;;
    *) printf 'Unsupported ai-memory architecture: %s\n' "$arch" >&2; return 1 ;;
  esac
  archive="$work/ai-memory-linux-$arch.tar.gz"
  curl -fsSL "https://github.com/akitaonrails/ai-memory/releases/download/v3.4.6/${archive##*/}" -o "$archive"
  printf '%s  %s\n' "$checksum" "$archive" | sha256sum -c -
  tar -xzf "$archive" -C "$work" ./ai-memory
  install -D -m 0755 "$work/ai-memory" "$ai_memory"
}

stage_skills() {
  local repo folder file name
  local -a files
  install_ai_memory
  mkdir "$work/skills"
  "$ai_memory" install-skills --target-dir "$work/skills"
  for repo in LemonFace0309/charles-skills JayPokale/Chisle AnEntrypoint/deep-research; do
    folder="$work/${repo##*/}"
    git clone --quiet --depth 1 "https://github.com/$repo.git" "$folder"
    find "$folder/skills" -name SKILL.md -type f -print0 > "$work/skill-paths"
    mapfile -d '' -t files < "$work/skill-paths"
    for file in "${files[@]}"; do
      name=$(basename -- "${file%/*}")
      case "$repo:$name" in
        */charles-skills:charles-*|*/Chisle:chisle|*/deep-research:deep-research)
          mv -- "${file%/*}" "$work/skills/$name" ;;
      esac
    done
  done
  while IFS= read -r name; do
    [[ -f $work/skills/$name/SKILL.md ]] || { printf 'Missing upstream skill: %s\n' "$name" >&2; return 1; }
  done < "$agents/skills/names.txt"
}

resolve() {
  local path
  path=$(realpath -m -- "$1")
  if [[ $path != "$(realpath -m -- "$HOME")/"* ]]; then
    printf 'Agent config path is outside home: %s\n' "$path" >&2
    return 1
  fi
  printf '%s\n' "$path"
}

need() {
  printf 'Missing or drifted: %s\n' "$1"
  failed=1
}

save_backup() {
  local path=$1
  if [[ -z $backup ]]; then
    mkdir -p -- "$config/dotfiles/backups"
    backup=$(mktemp -d "$config/dotfiles/backups/agents-XXXXXXXX")
    printf 'Agent backups: %s\n' "$backup"
  fi
  backup_file="$backup/${path#/}"
  mkdir -p -- "${backup_file%/*}"
}

write_config() {
  local path=$1 src=$2 staged
  if [[ -f $path ]] && cmp -s -- "$path" "$src"; then return; fi
  if [[ $mode == --check ]]; then need "$path"; return; fi
  mkdir -p -- "${path%/*}"
  staged=$(mktemp "${path%/*}/.dotfiles-XXXXXXXX")
  if [[ -e $path ]]; then
    save_backup "$path"
    cp -p -- "$path" "$backup_file"
    chmod --reference="$path" "$staged"
  fi
  cat -- "$src" > "$staged"
  mv -fT -- "$staged" "$path"
  printf 'Updated %s\n' "$path"
}

sync_skills() {
  local path name dst staged previous
  path=$(resolve "$1")
  if [[ ${seen_skills[$path]+yes} ]]; then return; fi
  seen_skills[$path]=1
  while IFS= read -r name; do
    dst="$path/$name"
    if [[ $mode == --check ]]; then
      if [[ ! -f $dst/SKILL.md ]]; then need "$dst/SKILL.md"; fi
      continue
    fi
    if [[ -d $dst ]] && diff -qr "$work/skills/$name" "$dst" >/dev/null; then continue; fi
    if [[ $name == ai-memory-* && ( -e $dst || -L $dst ) ]] &&
       ! grep -qFx '<!-- ai-memory-managed: routing-skill -->' "$dst/SKILL.md" 2>/dev/null; then
      need "unmanaged skill at $dst (preserved)"
      continue
    fi
    mkdir -p -- "$path"
    staged=$(mktemp -d "$path/.dotfiles-skill-XXXXXXXX")
    cp -a -- "$work/skills/$name/." "$staged/"
    previous=
    if [[ -e $dst || -L $dst ]]; then
      save_backup "$dst"
      mv -- "$dst" "$backup_file"
      previous=$backup_file
    fi
    if ! mv -T -- "$staged" "$dst"; then
      if [[ -n $previous ]]; then mv -- "$previous" "$dst"; fi
      return 1
    fi
    printf 'Synced %s\n' "$dst"
  done < "$agents/skills/names.txt"
}

sync_instructions() {
  local path start end raw
  path=$(resolve "$1")
  if [[ ${seen_instructions[$path]+yes} ]]; then return; fi
  seen_instructions[$path]=1
  start='<!-- dotfiles:shared-agent-instructions:start -->'
  end='<!-- dotfiles:shared-agent-instructions:end -->'
  raw=/dev/null
  if [[ -f $path ]]; then raw=$path; fi
  awk -v start="$start" -v end="$end" -v source="$agents/AGENTS.md" '
    function block(   line) {
      print start
      while ((getline line < source) > 0) print line
      close(source)
      print end
    }
    $0 == start { if (seen || open) exit 1; open=1; next }
    $0 == end { if (!open) exit 1; open=0; seen=1; block(); next }
    !open { print }
    END { if (open) exit 1; if (!seen) { if (NR) print ""; block() } }
  ' "$raw" > "$work/instructions" || { printf 'Invalid instruction markers: %s\n' "$path" >&2; return 1; }
  write_config "$path" "$work/instructions"
}

sync_json_mcp() {
  local provider=$1 path=$2 src=/dev/null
  if [[ -f $path ]]; then src=$path; else src="$work/empty.json"; fi
  jq --arg provider "$provider" --arg url "$alpha" --argjson bridge "$bridge" '
    def missing($name; $entry):
      if has($name) then . else .[$name] = $entry end;
    def opencode($local_entry; $remote_entry):
      if has("servers") or length == 0 then
        .servers = ((with_entries(select(.key == "ai-memory" or .key == "alphaxiv"))) + (.servers // {}))
        | del(.["ai-memory"], .alphaxiv)
        | .servers |= (missing("ai-memory"; $local_entry) | missing("alphaxiv"; $remote_entry))
      else
        missing("ai-memory"; $local_entry) | missing("alphaxiv"; $remote_entry)
      end;
    if $provider == "opencode" then
      ($bridge | {type:"local",command:([.command] + .args)}) as $local_entry
      | {type:"remote",url:$url} as $remote_entry
      | .mcp = ((.mcp // {}) | opencode($local_entry; $remote_entry))
    else
      ($bridge + (if $provider == "claude" then {type:"stdio"}
                  elif $provider == "copilot" then {type:"local",tools:["*"]}
                  else {} end)) as $local_entry
      | ({url:$url} + (if $provider == "claude" then {type:"http"}
                       elif $provider == "copilot" then {type:"http",tools:["*"]}
                       else {} end)) as $remote_entry
      | .mcpServers = ((.mcpServers // {}) | missing("ai-memory"; $local_entry)
                       | if $provider == "desktop" then . else missing("alphaxiv"; $remote_entry) end)
    end
  ' "$src" > "$work/mcp.json"
  if jq -e --slurp '.[0] == .[1]' "$src" "$work/mcp.json" >/dev/null; then return; fi
  write_config "$path" "$work/mcp.json"
}

native_mcp() {
  local provider=$1 staged=$2
  shift 2
  if [[ $provider == codex ]]; then
    CODEX_HOME="$staged" codex mcp "$@"
  else
    GROK_HOME="$staged" grok mcp "$@"
  fi
}

sync_native_mcp() {
  local provider=$1 path=$2 profile=$3 name servers staged wrote=0
  staged=$(mktemp -d "$work/mcp-XXXXXXXX")
  if [[ -f $path ]]; then cp -- "$path" "$staged/config.toml"; fi
  servers=$(native_mcp "$provider" "$staged" list --json)
  jq -e 'type == "array" or type == "object"' <<<"$servers" >/dev/null
  for name in ai-memory alphaxiv toly_statusline; do
    if [[ $name == toly_statusline && ( $provider != codex || -z $profile ) ]]; then continue; fi
    if jq -e --arg name "$name" '
      if type == "array" then any(.[]; .name == $name)
      elif (.servers | type) == "array" then any(.servers[]; .name == $name)
      else has($name) end
    ' <<<"$servers" >/dev/null; then continue; fi
    if [[ $mode == --check ]]; then
      need "$name in $path"
      continue
    fi
    case "$provider:$name" in
      *:alphaxiv)
        # Codex starts OAuth during "mcp add --url". Save the endpoint for
        # a later interactive login and validate it via the native reader.
        printf '\n[mcp_servers.alphaxiv]\nurl = %s\n' "$(jq -n --arg url "$alpha" '$url')" >> "$staged/config.toml" ;;
      *:ai-memory) native_mcp "$provider" "$staged" add "$name" -- "$ai_memory" mcp-bridge --no-session-id ;;
      codex:toly_statusline) native_mcp "$provider" "$staged" add "$name" -- "$toly_bin" __statusline-codex "$profile" ;;
    esac
    wrote=1
  done
  if ((wrote)); then
    native_mcp "$provider" "$staged" list --json | jq -e 'type == "array" or type == "object"' >/dev/null
    write_config "$path" "$staged/config.toml"
  fi
}

sync_mcp() {
  local provider=$1 path profile=${3:-}
  path=$(resolve "$2")
  if [[ ${seen_mcp[$path]+yes} ]]; then return; fi
  seen_mcp[$path]=1
  case $provider in
    codex|grok)
      if ! command -v "$provider" >/dev/null; then need "$provider CLI for $path"; return; fi
      sync_native_mcp "$provider" "$path" "$profile" ;;
    *) sync_json_mcp "$provider" "$path" ;;
  esac
}

sync_client() {
  local provider=$1 base=$2 profile=${3:-} dir instruction mcp
  case $provider in
    claude)
      dir=$base; if [[ -z $profile ]]; then dir="$base/.claude"; fi
      instruction="$dir/CLAUDE.md"; mcp="$base/.claude.json" ;;
    codex)
      dir=$base; if [[ -z $profile ]]; then dir="$base/.codex"; fi
      instruction="$dir/AGENTS.md"; mcp="$dir/config.toml" ;;
    copilot)
      dir=$base; if [[ -z $profile ]]; then dir="$base/.copilot"; fi
      instruction="$dir/copilot-instructions.md"; mcp="$dir/mcp-config.json" ;;
    opencode)
      dir="$config/opencode"; if [[ -n $profile ]]; then dir="$base/.config/opencode"; fi
      instruction="$dir/AGENTS.md"; mcp="$dir/opencode.json"
      sync_skills "$base/.agents/skills" ;;
    agy)
      dir="$base/.gemini/config"; instruction="$base/.gemini/GEMINI.md"; mcp="$dir/mcp_config.json"
      sync_skills "$base/.agents/skills"
      sync_skills "$base/.gemini/antigravity-cli/skills" ;;
    pi) dir="$base/.pi/agent"; instruction="$dir/AGENTS.md"; mcp="$dir/mcp.json" ;;
    grok) dir="$base/.grok"; instruction="$dir/AGENTS.md"; mcp="$dir/config.toml" ;;
    *) need "unsupported Toly provider $provider for $profile"; return ;;
  esac
  sync_skills "$dir/skills"
  sync_instructions "$instruction"
  sync_mcp "$provider" "$mcp" "$profile"
}

printf '{}\n' > "$work/empty.json"
# Read the registered accounts through Toly, without inheriting another home.
unset TOLY_HOST_HOME TOLY_HOST_CONFIG_FILE TOLY_HOST_STATE_FILE
unset TOLY_HOST_TELEMETRY_FILE TOLY_HOST_PROFILES_DIR
if [[ $mode == apply ]]; then
  exec {lock}<"$HOME"
  flock -x "$lock"
  stage_skills
elif [[ ! -x $ai_memory ]]; then
  need "$ai_memory"
fi

toly ls --json | jq -er '
  .accounts | if type != "array" then error("missing Toly accounts") else . end
  | map(if (.provider | test("^[a-z][a-z0-9_-]*$")) and (.id | test("^[a-zA-Z0-9][a-zA-Z0-9_.-]*$"))
        then [.provider, .id] | @tsv else error("invalid Toly account") end)
  | join("\n")
' > "$work/accounts"

for provider in claude codex copilot opencode agy pi grok; do
  sync_client "$provider" "$HOME"
done
if [[ -f $config/Claude/claude_desktop_config.json ]]; then
  sync_mcp desktop "$config/Claude/claude_desktop_config.json"
fi
while IFS=$'\t' read -r provider profile; do
  [[ -n $provider ]] || continue
  base="$profiles/$provider/$profile"
  if [[ $provider == agy || $provider == opencode ]]; then base="$base/home"; fi
  if [[ ! -d $base ]]; then need "missing Toly profile: $base"; continue; fi
  sync_client "$provider" "$base" "$profile"
done < "$work/accounts"

if [[ $mode == apply ]]; then
  "$ai_memory" install-skills --scope global --agent grok
elif [[ ! -f $HOME/.grok/rules/ai-memory-handoff.md ]]; then
  need "$HOME/.grok/rules/ai-memory-handoff.md"
fi
if ((failed == 0)); then printf '%s\n' 'Agent configuration checks passed.'; fi
exit "$failed"
