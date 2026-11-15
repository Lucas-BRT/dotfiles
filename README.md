# dotfiles

Skills de agentes de IA compartilhadas entre o notebook e o PC.

- `skills/`: chisle, ui-craft, web-asset-generator, script-blender-automation
- `sync.sh`: copia para ~/.claude/skills, ~/.agents/skills e as pastas do Gemini/Antigravity que existirem

`sync.sh` também deixa o chisle sempre ligado: hook `SessionStart` no Claude Code (`~/.claude/chisle-rules.md`) e arquivo global no Codex (`~/.codex/AGENTS.md`), Gemini (`~/.gemini/GEMINI.md`) e OpenCode (`~/.config/opencode/AGENTS.md`). Arquivos existentes que não são gerenciados por ele não são sobrescritos.

`sync.sh` também configura o Rust: `~/.cargo/config.toml` (rustc-wrapper `sccache` e `build.build-dir` compartilhado em `~/.cache/cargo-build/shared`) e `~/.config/sccache/config` (cache em disco, 30 GiB). Em btrfs, `~/.cache/cargo-build` é criado como subvolume, fora dos snapshots do /home. `rust/install-sccache.sh` instala o sccache fixado (v0.19.0) conferindo o sha256. Nada disso entra nos repositórios dos projetos: é configuração de usuário, quem clonar usa o `target/` padrão.

Atualizar uma máquina: `git pull && ./sync.sh`. Alterou uma skill: edite em `skills/`, commit e push, depois `git pull && ./sync.sh` na outra.

Não versionado de propósito: skills do ai-memory (geradas pelo `ai-memory setup`), `~/.claude/skills/synced` (sincronizada pela conta), segredos e configs de agentes.
