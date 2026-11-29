#!/usr/bin/env python3
"""Updates only the chisle block of a global instruction file; other content is kept.

Usage: chisle_block.py RULES_FILE TARGET...
"""
import os
import re
import shutil
import sys
import time
from pathlib import Path

BEGIN = "<!-- managed by dotfiles/sync.sh: chisle -->"
END = "<!-- end dotfiles/sync.sh: chisle -->"
# Start of a block owned by another tool, e.g. "<!-- gortex:rules:start -->" or "<!-- furnarius:begin ...".
OTHER_BLOCK = re.compile(r"^<!-- [\w.-]+(:[\w-]+)*:(begin|start)\b")


def merged(text, rules):
    """Returns the new file content, or None when replacing could lose text."""
    block = [BEGIN, *rules.rstrip("\n").split("\n"), END]
    lines = text.rstrip("\n").split("\n")
    if lines.count(BEGIN) != 1 or lines.count(END) > 1:
        return None
    start = lines.index(BEGIN)
    if END in lines:
        stop = lines.index(END) + 1
        if stop <= start:
            return None
    else:
        # Legacy file without an end marker: the block runs to the next foreign block or to the end.
        stop = next((i for i in range(start + 1, len(lines)) if OTHER_BLOCK.match(lines[i])), len(lines))
        old = [line for line in lines[start + 1:stop] if line.strip()]
        # Anything in that range that is not the current rules may be hand-written: refuse to drop it.
        if old != [line for line in block[1:-1] if line.strip()]:
            return None
    rest = lines[stop:]
    if rest and rest[0] != "":
        rest = ["", *rest]
    return "\n".join([*lines[:start], *block, *rest]) + "\n"


def main(rules_file, targets):
    rules = Path(rules_file).read_text()
    for target in map(Path, targets):
        if not target.parent.is_dir():
            continue
        if not target.exists():
            target.write_text(f"{BEGIN}\n{rules.rstrip()}\n{END}\n")
            print(f"ok: {target} (criado)")
            continue
        text = target.read_text()
        if BEGIN not in text.split("\n"):
            print(f"AVISO: {target} existe e não é gerenciado, não alterado")
            continue
        new = merged(text, rules)
        if new is None:
            print(f"AVISO: {target} tem marcadores ou texto que eu não posso substituir com segurança, não alterado")
        elif new == text:
            print(f"ok: {target} (sem mudanças)")
        else:
            backups = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local/state")) / "dotfiles/backups"
            backups.mkdir(parents=True, exist_ok=True)
            shutil.copy2(target, backups / f"{time.strftime('%Y%m%d-%H%M%S')}{str(target).replace('/', '_')}")
            target.write_text(new)  # writes through symlinks, keeping profile links intact
            print(f"ok: {target}")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
