# MCP servers

## ai-memory

[GitHub source](https://github.com/akitaonrails/ai-memory)

Setup installs ai-memory through mise. To generate a client configuration:

```sh
mise --cd / exec github:akitaonrails/ai-memory -- ai-memory install-mcp --client codex
```

Run `ai-memory install-mcp --help` for other client names, including Claude
Code, Copilot CLI, OpenCode, Antigravity, Grok, and Pi. Generated snippets may
include local credentials. Keep them in the client's local configuration.

[ai-memory.json](ai-memory.json) is a fallback for clients that accept
`mcpServers` JSON and stdio. Merge the entry into the client config. It uses
the locally configured ai-memory server and runs without session identity.

## alphaXiv

[HTTP template](alphaxiv.json) · [alphaXiv MCP docs](https://www.alphaxiv.org/docs/mcp)

Use the template with clients that accept HTTP servers under `mcpServers`.
Use the client's OAuth sign-in when prompted.

## Toly statusline

[Codex template](toly-statusline.toml) · [Toly source](https://github.com/Lucas-BRT/toly)

Regular `./setup.sh` installs Toly on its preview channel. The template uses the notebook's
`codex-host` profile. Change the final argument to your profile name if it
differs, such as `codex` on the PC. The server entry is for Codex launched
through Toly.
