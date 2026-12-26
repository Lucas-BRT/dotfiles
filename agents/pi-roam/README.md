# Pi Roam templates (local LLM + search MCP)

Manual templates for [Pi Roam](https://github.com/earendil-works/pi) using a local
OpenAI-compatible `llama-server` (configured in `decode-lab` / `iniciar-mini.sh`)
and web search MCP without requiring Radius sign-in.

No secrets are stored here.

## Install

```sh
mkdir -p ~/.config/pi/server/default
cp agents/pi-roam/models.json ~/.config/pi/server/default/models.json
cp agents/pi-roam/mcp.json ~/.config/pi/server/default/mcp.json
cp agents/pi-roam/AGENTS.md ~/.config/pi/AGENTS.md
chmod 600 ~/.config/pi/server/default/models.json ~/.config/pi/server/default/mcp.json
```

Optional Firecrawl primary search (reads `FIRECRAWL_API_KEY` at runtime because
Pi Roam's `mcp.json` rejects an `env` block):

```sh
cp agents/pi-roam/firecrawl-mcp.sh.example ~/.config/pi/server/default/firecrawl-mcp.sh
chmod 700 ~/.config/pi/server/default/firecrawl-mcp.sh
```

Update the `command` paths in `mcp.json` if your `uvx` path or home directory differs.
If you only want zero-key local search, remove the `firecrawl` entry from `mcp.json`.

## Validate

```sh
XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share" pi-roam config check --json
```

Expected: `models.json` (`/providers/llamacpp-local`) and `mcp.json` entries show
`"status": "applied"` with `"problems": []`.

## Notes

- Pi Roam reads global `AGENTS.md` from `~/.config/pi/AGENTS.md` (not `~/.pi/agent/AGENTS.md`).
- Local server profile (`14 512 64k cv0.3`, `DRY=0`, pure `mini-corte`, no `b16`) lives in
  `decode-lab` / `~/Projects/loyal-test/perfil-mini`.
- For Pi CLI compaction (`36k` trigger inside `64k`), set `reserveTokens: 29536` and
  `keepRecentTokens: 4000` in `~/.pi/agent/settings.json`.
