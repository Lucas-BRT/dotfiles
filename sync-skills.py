#!/usr/bin/env python3
"""Install the dotfiles skill allowlist and archive replaced user skills."""

import argparse
from datetime import datetime, timezone
import filecmp
from pathlib import Path
import shutil
import tempfile

from codex_skill_policy import apply_codex_policy

ALLOWED = (
    "ai-memory-durable-pages", "ai-memory-handoff",
    "ai-memory-learning-maintenance", "ai-memory-messaging",
    "ai-memory-retrieval", "ai-memory-routing-install",
    "chisle", "deep-research", "rupicola",
)
ROOTS = (
    ".agents/skills", ".claude/skills", ".codex/skills", ".copilot/skills",
    ".config/opencode/skills", ".opencode/skills", ".gemini/skills",
    ".gemini/config/skills", ".gemini/antigravity/skills",
    ".gemini/antigravity-cli/skills", ".cursor/skills", ".grok/skills",
    ".devin/skills", ".hermes/skills", ".config/zed/skills",
)


def identical(source, destination):
    if destination.is_symlink() or not destination.is_dir():
        return False
    expected = {p.relative_to(source) for p in source.rglob("*") if p.is_file()}
    actual = {p.relative_to(destination) for p in destination.rglob("*") if p.is_file()}
    return expected == actual and all(
        not (destination / path).is_symlink()
        and filecmp.cmp(source / path, destination / path, shallow=False)
        for path in expected
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    home = Path.home()
    source = Path(__file__).resolve().parent / "skills"
    missing = [name for name in ALLOWED if not (source / name / "SKILL.md").is_file()]
    if missing:
        parser.error(f"missing bundled skills: {', '.join(missing)}")

    backup = home / ".local/state/dotfiles/skill-backups" / datetime.now(timezone.utc).strftime(
        "%Y%m%dT%H%M%S.%fZ"
    )

    def archive(path):
        print(f"backup: {path}")
        if not args.dry_run:
            destination = backup / path.relative_to(home)
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.move(path, destination)

    for relative in ROOTS:
        root = home / relative
        if relative != ".agents/skills" and not root.parent.is_dir():
            continue
        if root.is_symlink() or root.resolve() != root:
            parser.error(f"skill root uses a symlink: {root}")
        if not args.dry_run:
            root.mkdir(parents=True, exist_ok=True)
        if root.is_dir():
            for entry in sorted(root.iterdir()):
                if entry.name not in ALLOWED and not entry.name.startswith(".") and (entry / "SKILL.md").is_file():
                    archive(entry)

        for name in ALLOWED:
            destination = root / name
            if identical(source / name, destination):
                continue
            print(f"install: {destination}")
            if args.dry_run:
                continue
            with tempfile.TemporaryDirectory(prefix=".dotfiles-", dir=root) as temporary:
                staged = Path(temporary) / name
                shutil.copytree(source / name, staged)
                if destination.exists() or destination.is_symlink():
                    archive(destination)
                staged.rename(destination)
        synced = root / "synced"
        if synced.is_dir() and synced.resolve() == synced:
            for entry in sorted(synced.glob("*/*")):
                if (entry.parent.is_symlink() or entry.name in ALLOWED
                        or not (entry / "SKILL.md").is_file()):
                    continue
                archive(entry)

    builtin = home / ".gemini/antigravity-cli/builtin/skills"
    if builtin.is_dir() and builtin.resolve() == builtin:
        for entry in sorted(builtin.iterdir()):
            if entry.name not in ALLOWED and (entry / "SKILL.md").is_file():
                archive(entry)

    apply_codex_policy(home, ALLOWED, args.dry_run, backup)
    if backup.exists():
        print(f"Backup: {backup}")


if __name__ == "__main__":
    main()
