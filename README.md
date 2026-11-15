# dotfiles

Skills de agentes de IA compartilhadas entre o notebook e o PC.

- `skills/`: chisle, ui-craft, web-asset-generator, script-blender-automation
- `sync.sh`: copia para ~/.claude/skills, ~/.agents/skills e as pastas do Gemini/Antigravity que existirem

Atualizar uma máquina: `git pull && ./sync.sh`. Alterou uma skill: edite em `skills/`, commit e push, depois `git pull && ./sync.sh` na outra.

Não versionado de propósito: skills do ai-memory (geradas pelo `ai-memory setup`), `~/.claude/skills/synced` (sincronizada pela conta), segredos e configs de agentes.
