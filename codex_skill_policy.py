"""Apply the dotfiles allowlist to skills discovered by the Codex app server."""

import itertools
import json
import shutil
import subprocess


def apply_codex_policy(home, allowed, dry_run, backup):
    executable = shutil.which("codex")
    if not executable:
        candidate = home / ".local/bin/codex"
        if not candidate.is_file():
            return
        executable = str(candidate)
    with subprocess.Popen(
        [executable, "app-server"], cwd=home, text=True,
        stdin=subprocess.PIPE, stdout=subprocess.PIPE,
    ) as server:
        ids = itertools.count(1)

        def send(message):
            server.stdin.write(json.dumps(message) + "\n")
            server.stdin.flush()

        def call(method, params):
            request_id = next(ids)
            send({"id": request_id, "method": method, "params": params})
            for line in server.stdout:
                response = json.loads(line)
                if response.get("id") == request_id:
                    if "error" in response:
                        raise RuntimeError(response["error"])
                    return response["result"]
            raise RuntimeError("Codex app server stopped before replying")

        def extras():
            result = call("skills/list", {"cwds": [str(home)], "forceReload": True})
            return {
                skill["path"]: skill["name"]
                for entry in result["data"]
                for skill in entry["skills"]
                if skill["enabled"] and skill["name"] not in allowed
            }

        try:
            call("initialize", {
                "clientInfo": {"name": "dotfiles-skills", "version": "1"},
                "capabilities": None,
            })
            send({"method": "initialized"})
            upcoming = extras()
            if upcoming and not dry_run:
                config = home / ".codex/config.toml"
                if config.exists():
                    target = backup / config.relative_to(home)
                    target.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(config, target)
            for path, name in sorted(upcoming.items()):
                print(f"disable (Codex): {name}")
                if not dry_run:
                    call("skills/config/write", {"path": path, "enabled": False})
            if not dry_run and extras():
                raise RuntimeError("Codex still reports skills outside the allowlist")
        finally:
            server.terminate()
