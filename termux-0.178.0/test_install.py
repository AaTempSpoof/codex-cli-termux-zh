import json
from pathlib import Path
import re
import tempfile
import unittest

import install


class InstallTests(unittest.TestCase):
    def test_catalog(self):
        rows = json.loads(install.CATALOG.read_text(encoding="utf-8"))
        section = bytearray(install.END - install.START)
        for offset, original, translated in rows:
            index = int(offset, 16) - install.START
            section[index:index + len(original.encode())] = original.encode()
            for pattern in (r"\{key:[^}]+\}", r"`[^`]+`", r"https://[^) ]+"):
                self.assertEqual(re.findall(pattern, original), re.findall(pattern, translated))
        install.translate(section, rows)
        self.assertEqual(len(section), install.END - install.START)
        for offset, original, translated in rows:
            index = int(offset, 16) - install.START
            data = section[index:index + len(original.encode())]
            self.assertEqual(data.decode().rstrip(), translated.rstrip())

    def test_invalid_entries(self):
        start = hex(install.START)
        for rows in (
            [(start, "abc", "中文")],
            [(start, "abd", "中")],
            [(hex(install.START - 1), "abc", "中")],
            [(start, "abc", "中"), (start, "中", "文")],
        ):
            with self.subTest(rows=rows), self.assertRaises(ValueError):
                install.translate(bytearray(b"abc"), rows)

    def test_wrong_version_and_existing_entry_are_untouched(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp)
            prefix = home / "usr"
            (prefix / "bin").mkdir(parents=True)
            host = prefix / "bin/codex-code-mode-host"
            host.touch(mode=0o700)
            source = prefix / "bin/codex"
            source.write_bytes(b"not a supported build")
            with self.assertRaisesRegex(ValueError, "SHA-256"):
                install.install(prefix, home, False)
            entry = home / ".local/bin/codex-zh"
            self.assertFalse(entry.exists())
            entry.parent.mkdir(parents=True, exist_ok=True)
            entry.write_bytes(b"existing")
            with self.assertRaisesRegex(ValueError, "未覆盖"):
                install.install(prefix, home, False)
            self.assertEqual(entry.read_bytes(), b"existing")
            self.assertEqual(source.read_bytes(), b"not a supported build")


if __name__ == "__main__":
    unittest.main()
