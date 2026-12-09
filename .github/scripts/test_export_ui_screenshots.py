#!/usr/bin/env python3
"""Unit tests for the keepAlways screenshot export."""

from __future__ import annotations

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
            (raw / "manifest.json").write_text(json.dumps(manifest), encoding="utf-8")
            written = export.export_keep_always(raw, named)
            self.assertEqual(
                sorted(path.name for path in written),
                ["import-confirm-en.png", "reminders-off-en.png"],
            )
            self.assertEqual((named / "reminders-off-en.png").read_bytes(), b"off")
            self.assertEqual((named / "import-confirm-en.png").read_bytes(), b"confirm")
            self.assertFalse((named / "scratch.png").exists())
            self.assertEqual(export.main(["export", str(raw), str(named)]), 0)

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
            self.assertEqual(export.main(["export", str(raw), str(root / "named")]), 1)


if __name__ == "__main__":
    unittest.main()
