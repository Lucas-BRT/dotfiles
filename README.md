# dotfiles

As skills globais gerenciadas são as seis do ai-memory, `chisle`, `rupicola`
e `deep-research`. O instalador usa os arquivos versionados em `skills/` e não
precisa ter o ai-memory ou o Rupicola instalados para copiar as skills. Instale
os aplicativos separadamente para poder usar suas ferramentas.

- `./sync.sh --skills-only --dry-run` mostra o plano.
- `./sync.sh --skills-only` instala a lista e move skills globais substituídas
  ou fora da lista para `~/.local/state/dotfiles/skill-backups/`.
- `./sync.sh` instala as skills e aplica as configurações de Chisle e Rust.

O instalador trabalha nas pastas globais de usuário e arquiva cópias extras
sincronizadas nas pastas globais dos agentes. No Codex, desativa as skills extras descobertas pelo
app server, preservando os plugins. Também arquiva skills fora da lista no
diretório local de skills internas do Antigravity CLI. O Antigravity pode
recriá-las numa atualização. Checkouts de projetos são independentes.

`sync.sh` também deixa o chisle sempre ligado: hook `SessionStart` no Claude Code (`~/.claude/chisle-rules.md`) e arquivo global no Codex (`~/.codex/AGENTS.md`), Gemini (`~/.gemini/GEMINI.md`) e OpenCode (`~/.config/opencode/AGENTS.md`). Arquivos existentes que não são gerenciados por ele não são sobrescritos. Nos arquivos gerenciados, só o bloco do Chisle (entre os marcadores de início e fim) é atualizado por `chisle_block.py`; blocos de outras ferramentas e outros textos são preservados, e o original é copiado para `~/.local/state/dotfiles/backups/`. Se o trecho antigo tiver texto não reconhecido, o arquivo é pulado com um aviso. Teste: `python3 -m unittest discover -s tests`.

`sync.sh` também configura o Rust: `~/.cargo/config.toml` (rustc-wrapper `sccache` e `build.build-dir` compartilhado em `~/.cache/cargo-build/shared`) e `~/.config/sccache/config` (cache em disco, 30 GiB). Em btrfs, `~/.cache/cargo-build` é criado como subvolume, fora dos snapshots do /home. `rust/install-sccache.sh` instala o sccache fixado (v0.19.0) conferindo o sha256. Nada disso entra nos repositórios dos projetos: é configuração de usuário, quem clonar usa o `target/` padrão.

Atualize com `git pull && ./sync.sh --skills-only`. Para atualizar a cópia do
ai-memory, use `ai-memory install-skills --target-dir "$PWD/skills"`. Para
atualizar Rupicola, copie seu `SKILL.md` e o diretório `reference/` do checkout
oficial para `skills/rupicola/`.

Segredos e configurações privadas de agentes ficam fora deste repositório.
