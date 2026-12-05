# When one AI model calls another: keep the session, no subagents

When the user asks Claude (or any agent) to call another AI model's CLI, for example `codex exec`, follow these rules every time.

1. **Never pass `--ephemeral`**, or any other option that stops the session being saved to disk. A saved session can be resumed (`codex exec resume`) after a usage limit or an error; an unsaved one loses all the tokens already spent.
2. **Never ask the called model to use subagents** or to delegate to other agents, and tell it not to in the prompt. Each subagent reloads the whole context, so the usage limit runs out very fast. Skills are allowed.
3. Do the work in a single thread, and write the final answer to a file (`-o <file>` for `codex exec`) so a crash at the last step does not lose it.
4. Pick the strongest model on purpose by reading the CLI's model list (`~/.codex/models_cache.json` for Codex), not by guessing from names, and say which model and effort were used.
