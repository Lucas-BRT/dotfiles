"""chisle_block.py must update only its own block and never drop other content."""

import contextlib
import io
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import chisle_block  # noqa: E402

BEGIN, END = chisle_block.BEGIN, chisle_block.END
GORTEX = "<!-- gortex:rules:start -->\nG\n<!-- gortex:rules:end -->"
FURNARIUS = "<!-- furnarius:begin x -->\nF\n<!-- furnarius:end -->"
RULES = "# Chisle\nr1\n"


class ChisleBlockTest(unittest.TestCase):
    def run_tool(self, content, rules=RULES):
        """Runs the tool through a symlink, as tayassu profiles do, and returns the result."""
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "rules").write_text(rules)
            target, link = root / "target", root / "link"
            if content is not None:
                target.write_text(content)
                link.symlink_to(target)
            else:
                link = target
            with mock.patch.dict(os.environ, {"XDG_STATE_HOME": str(root / "state")}):
                with contextlib.redirect_stdout(io.StringIO()):
                    chisle_block.main(str(root / "rules"), [str(link)])
            if content is not None:
                self.assertTrue(link.is_symlink())
            return target.read_text()

    def test_creates_a_missing_file(self):
        self.assertEqual(self.run_tool(None), f"{BEGIN}\n# Chisle\nr1\n{END}\n")

    def test_migrates_legacy_file_and_keeps_other_blocks(self):
        result = self.run_tool(f"{BEGIN}\n{RULES}\n{GORTEX}\n\n{FURNARIUS}\n")
        self.assertIn(GORTEX, result)
        self.assertIn(FURNARIUS, result)
        self.assertEqual(result.count(END), 1)
        self.assertEqual(self.run_tool(result), result)

    def test_updates_only_its_own_block(self):
        first = self.run_tool(f"{BEGIN}\n{RULES}\n{GORTEX}\n")
        updated = self.run_tool(first + "\nmy note\n", "# Chisle\nr2\n")
        self.assertIn("r2", updated)
        self.assertNotIn("r1", updated)
        self.assertIn(GORTEX, updated)
        self.assertIn("my note", updated)

    def test_leaves_files_it_cannot_safely_change(self):
        for content in (
            "# mine\n",
            f"{BEGIN}\n{BEGIN}\n",
            f"{BEGIN}\n# Chisle\nr1\nmy own note\n{FURNARIUS}\n",
        ):
            with self.subTest(content=content):
                self.assertEqual(self.run_tool(content), content)


if __name__ == "__main__":
    unittest.main()
