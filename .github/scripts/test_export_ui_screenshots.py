#!/usr/bin/env python3
"""Unit tests for the keepAlways screenshot export."""

from __future__ import annotations

import contextlib
import io
import json
import tempfile
import unittest
from pathlib import Path

import export_ui_screenshots as export


UUID = "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE"


class ExportUiScreenshotsTests(unittest.TestCase):
    def test_keep_always_names_are_copied_and_other_lifetimes_are_not(self) -> None:
        manifest = [
            {
                "attachments": [
                    {
                        "suggestedHumanReadableName": "reminders-off-en",
                        "exportedFileName": "aaa.png",
                        "lifetime": "keepAlways",
                    },
                    {
                        "suggestedHumanReadableName": f"import-confirm-en_1_{UUID}.png",
                        "exportedFileName": "nested/bbb.png",
                        "lifetime": "keep_always",
                    },
                    {
                        "suggestedHumanReadableName": "scratch",
                        "exportedFileName": "ccc.png",
                        "lifetime": "deleteOnSuccess",
                    },
                    {
                        "suggestedHumanReadableName": "notes.txt",
                        "exportedFileName": "ddd.txt",
                    },
                    *[
                        {
                            "suggestedHumanReadableName": name,
                            "exportedFileName": f"extra-{name}.png",
                            "lifetime": "keepAlways",
                        }
                        for name in export.EXPECTED
                        if name not in {"reminders-off-en", "import-confirm-en"}
                    ],
                ]
            }
        ]
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            raw = root / "raw"
            named = root / "named"
            raw.mkdir()
            (raw / "aaa.png").write_bytes(b"off")
            (raw / "bbb.png").write_bytes(b"confirm")
            (raw / "ccc.png").write_bytes(b"scratch")
            for name in export.EXPECTED:
                if name in {"reminders-off-en", "import-confirm-en"}:
                    continue
                (raw / f"extra-{name}.png").write_bytes(name.encode())
            (raw / "manifest.json").write_text(json.dumps(manifest), encoding="utf-8")
            written = export.export_keep_always(raw, named)
            self.assertEqual(
                sorted(path.name for path in written),
                sorted(f"{name}.png" for name in export.EXPECTED),
            )
            self.assertEqual((named / "reminders-off-en.png").read_bytes(), b"off")
            self.assertEqual((named / "import-confirm-en.png").read_bytes(), b"confirm")
            self.assertFalse((named / "scratch.png").exists())
            self.assertEqual(export.main(["export", str(raw), str(named)]), 0)

    def test_missing_expected_png_fails(self) -> None:
        present = [name for name in export.EXPECTED if name != "reminders-2x-de"]
        manifest = {
            "attachments": [
                {
                    "suggestedHumanReadableName": name,
                    "exportedFileName": f"{name}.png",
                    "lifetime": "keepAlways",
                }
                for name in present
            ]
        }
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            raw = root / "raw"
            named = root / "named"
            raw.mkdir()
            for name in present:
                (raw / f"{name}.png").write_bytes(b"png")
            (raw / "manifest.json").write_text(json.dumps(manifest), encoding="utf-8")
            err = io.StringIO()
            with contextlib.redirect_stderr(err):
                code = export.main(["export", str(raw), str(named)])
            self.assertEqual(code, 1)
            self.assertIn("missing reminders-2x-de.png", err.getvalue())
            self.assertTrue((named / "reminders-2x-en.png").is_file())
            self.assertFalse((named / "reminders-2x-de.png").exists())

    def test_missing_lifetime_is_kept(self) -> None:
        manifest = {
            "attachments": [
                {
                    "suggestedHumanReadableName": "import-confirm-de",
                    "exportedFileName": "de.png",
                }
            ]
        }
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            raw = root / "raw"
            raw.mkdir()
            (raw / "de.png").write_bytes(b"de")
            (raw / "manifest.json").write_text(json.dumps(manifest), encoding="utf-8")
            written = export.export_keep_always(raw, root / "named")
            self.assertEqual([path.name for path in written], ["import-confirm-de.png"])

    def test_no_attachments_exits_1(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            raw = root / "raw"
            raw.mkdir()
            (raw / "manifest.json").write_text("[]", encoding="utf-8")
            err = io.StringIO()
            with contextlib.redirect_stderr(err):
                code = export.main(["export", str(raw), str(root / "named")])
            self.assertEqual(code, 1)
            self.assertIn("missing reminders-2x-de.png", err.getvalue())


if __name__ == "__main__":
    unittest.main()
