#!/bin/bash
# dotfiles: installs the agent workflow, skills, Chisle and Rust config on this machine.
# No dependencies beyond bash, coreutils and python3. Idempotent.
#
#   ./install.sh                  install or update everything
#   ./install.sh --dry-run        show what the agent blocks and skills would change
#   ./install.sh --check          verify every agent block carries the current version
#   ./install.sh --uninstall      remove the managed agent blocks
#   ./install.sh --agents-only …  run only agents/install.sh
#   ./install.sh --skills-only …  run only the skill allowlist
set -euo pipefail
cd "$(dirname "$0")"

mode=install
case ${1:-} in
  --agents-only) shift; exec bash agents/install.sh "$@" ;;
  --skills-only) shift; exec python3 ./sync-skills.py "$@" ;;
  --dry-run|--check|--uninstall) mode=$1 ;;
  "") ;;
  *) sed -n '2,11p' "$0" >&2; exit 2 ;;
esac

# --- Agent instructions: AGENTS.md core, rules and visual-check -------------
# Only the block between the markers is managed; existing text is kept.
bash agents/install.sh ${mode:+"$mode"}

if [[ $mode == --check ]]; then exit 0; fi
if [[ $mode == --uninstall ]]; then
  echo "skills, Chisle and Rust config are left in place; remove them by hand if needed"
  exit 0
fi

# --- Skills: allowlist copied into every agent skill root ------------------
python3 ./sync-skills.py ${mode:+"$mode"}

if [[ $mode == --dry-run ]]; then
  echo "dry-run: Chisle hook and Rust config were not touched"
  exit 0
fi

# --- chisle sempre ligado -------------------------------------------------
# Regras = corpo de skills/chisle/SKILL.md sem o frontmatter.
rules=$(awk 'f{print} /^---$/{c++; if(c==2)f=1}' skills/chisle/SKILL.md)

# Claude Code: hook SessionStart imprime as regras (cobre startup, resume, clear e compact).
mkdir -p ~/.claude && printf '%s\n' "$rules" > ~/.claude/chisle-rules.md
python3 -I - <<'P'
import json,os
p=os.path.expanduser("~/.claude/settings.json"); d=json.load(open(p)) if os.path.exists(p) else {}
cmd="cat "+os.path.expanduser("~/.claude/chisle-rules.md")
ss=d.setdefault("hooks",{}).setdefault("SessionStart",[])
if not any(h.get("command")==cmd for g in ss for h in g.get("hooks",[])):
    ss.append({"hooks":[{"type":"command","command":cmd}]})
    json.dump(d,open(p,"w"),indent=2); open(p,"a").write("\n"); print("ok: hook SessionStart (claude)")
else: print("ok: hook já presente (claude)")
P

# Codex, Gemini, OpenCode: arquivo de instrução global. Atualiza só o bloco do chisle;
# blocos de outras ferramentas (furnarius) são preservados.
printf '%s\n' "$rules" | python3 -I ./chisle_block.py /dev/stdin \
  ~/.codex/AGENTS.md ~/.gemini/GEMINI.md ~/.config/opencode/AGENTS.md

# --- Rust: sccache + build-dir compartilhado -------------------------------
# Config só é escrita se o arquivo não existir ou já for gerenciado por este script.
base=~/.cache/cargo-build
if [ ! -d "$base" ]; then
  mkdir -p ~/.cache
  # btrfs: subvolume próprio, fica fora dos snapshots do /home (o build reescreve GBs).
  if [ "$(stat -f -c %T ~/.cache)" = btrfs ]; then btrfs subvolume create "$base" >/dev/null; else mkdir -p "$base"; fi
fi
mkdir -p "$base/shared" "$base/sccache"
install_cfg() { # origem destino marcador
  local src=$1 dst=$2 m=$3
  mkdir -p "$(dirname "$dst")"
  if [ ! -e "$dst" ] || [ "$(head -1 "$dst")" = "$m" ]; then sed "s|@HOME@|$HOME|g" "$src" > "$dst"; echo "ok: $dst"
  else echo "AVISO: $dst existe e não é gerenciado, não alterado"; fi
}
install_cfg rust/cargo-config.toml ~/.cargo/config.toml '# managed by dotfiles/sync.sh: cargo'
install_cfg rust/sccache-config ~/.config/sccache/config '# managed by dotfiles/sync.sh: sccache'
./rust/install-sccache.sh
