# Skill installation

## ai-memory

[GitHub source](https://github.com/akitaonrails/ai-memory)

```sh
mise --cd / exec github:akitaonrails/ai-memory -- ai-memory install-skills --scope global
```

## Own skills

Written in the private repo [Lucas-BRT/skills](https://github.com/Lucas-BRT/skills).
`./setup.sh --agents-only` clones it and syncs every `skills/<name>/SKILL.md` to
local agents and registered Toly accounts. A failed clone only skips them.
`--check` verifies the ai-memory skills in `names.txt`; own skills are checked in that repo.
