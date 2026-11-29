# Disk hygiene: protect the SSD

I use an SSD and want to avoid needless writes and wasted space, mostly from experiments and dependencies. Apply to every project.

## Check the filesystem first
- With copy-on-write snapshots (btrfs + snapper and similar), deleting frees no space until the snapshots drop. Check `df` after a cleanup and say when snapshots keep the space. Deleting snapshots removes rollback points, so it is the user's decision.
- `du` reports apparent sizes: say "du shows X", not "freed X".

## Rules for what you create
1. Throwaway output (experiment renders, PNGs, benchmark dumps, scratch scripts, downloaded data, ad hoc virtualenvs) goes in the session scratchpad or `/tmp`, never in the repository tree or `~/Projects`. Delete it when the task ends.
2. For small, short-lived, write-heavy temporary files use `/dev/shm`, mindful of RAM.
3. An experiment writes into one directory. Record its result (docs or memory) before deleting its output.
4. Do not regenerate what already exists: skip the write when the output file is already there and its inputs did not change.
5. At the end of a task, report which temporary artifacts remain and how big they are.

## Rules for builds and dependencies
- Prefer `cargo check -p <crate>` for a quick check and `cargo clean -p <crate>` over a full `cargo clean`; a full rebuild rewrites gigabytes. No debug info in dev (see `rust.md`).
- Keep Dockerfiles cache-friendly (see `website.md`); no `--no-cache` unless a stale layer is the proven cause.
- Do not create a `node_modules`, `.venv` or `uv` environment for a one-off experiment inside a repo; use the scratch directory and remove it afterwards.
- Do not download models, datasets or extra quantizations without need; remove a download once an experiment is abandoned.
- Cap noisy output (`| tail`, `| head`) instead of writing long logs to disk.

## Rules for deleting
- Measure first (`du -sh`, `docker system df`) and say the size before deleting.
- Delete without asking only what you created in this task. Anything else (other projects' `target/`, caches, Ollama models, Docker images or volumes) needs my explicit yes, listed with sizes. Stale `target/` of projects not touched for a month is a candidate: list them, do not remove them.
- Before deleting a whole project directory, check for commits that exist only locally (`git log <branch> --not --remotes`, branches with no upstream) and untracked files.
- Suggested commands, not run automatically: `cargo clean -p <crate>`, `docker builder prune`, `docker image prune`, `docker volume prune` (volumes may hold data; check them first).
