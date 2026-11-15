#!/bin/bash
# Copia skills/* do repositório para as pastas de skills dos agentes desta máquina.
# Uso: git pull && ./sync.sh
set -euo pipefail
cd "$(dirname "$0")"
for dst in ~/.claude/skills ~/.agents/skills ~/.gemini/config/skills ~/.gemini/antigravity-cli/skills; do
  [ -d "$dst" ] || continue   # só agentes instalados
  for s in skills/*/; do
    n=$(basename "$s")
    rsync -a --delete "$s" "$dst/$n/"
  done
  echo "ok: $dst"
done

# --- chisle sempre ligado -------------------------------------------------
# Regras = corpo de skills/chisle/SKILL.md sem o frontmatter.
M='<!-- managed by dotfiles/sync.sh: chisle -->'
rules=$(awk 'f{print} /^---$/{c++; if(c==2)f=1}' skills/chisle/SKILL.md)

# Claude Code: hook SessionStart imprime as regras (cobre startup, resume, clear e compact).
mkdir -p ~/.claude && printf '%s\n' "$rules" > ~/.claude/chisle-rules.md
python3 -I - <<'P'
import json,os
p=os.path.expanduser("~/.claude/settings.json"); d=json.load(open(p))
cmd="cat "+os.path.expanduser("~/.claude/chisle-rules.md")
ss=d.setdefault("hooks",{}).setdefault("SessionStart",[])
if not any(h.get("command")==cmd for g in ss for h in g.get("hooks",[])):
    ss.append({"hooks":[{"type":"command","command":cmd}]})
    json.dump(d,open(p,"w"),indent=2); open(p,"a").write("\n"); print("ok: hook SessionStart (claude)")
else: print("ok: hook já presente (claude)")
P

# Codex, Gemini, OpenCode: arquivo de instrução global (não sobrescreve arquivo que não é nosso).
for f in ~/.codex/AGENTS.md ~/.gemini/GEMINI.md ~/.config/opencode/AGENTS.md; do
  [ -d "$(dirname "$f")" ] || continue
  if [ ! -e "$f" ] || [ "$(head -1 "$f")" = "$M" ]; then
    printf '%s\n%s\n' "$M" "$rules" > "$f"; echo "ok: $f"
  else echo "AVISO: $f existe e não é gerenciado, não alterado"; fi
done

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
