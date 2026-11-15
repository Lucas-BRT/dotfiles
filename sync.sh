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
