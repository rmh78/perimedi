#!/usr/bin/env python3
"""Copy keepAlways PNG attachments from an xcresulttool export into named files."""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

_SUFFIX = re.compile(r"_\d+_[0-9A-Fa-f-]{36}(?:\.png)?$", re.IGNORECASE)

# KeepAlways names the pull-request suite writes. A missing file fails the export.
EXPECTED = (
    "cycle-effect-xxl-de",
    "cycle-effect-xxl-en",
    "import-confirm-de",
    "import-confirm-en",
    "more-default-de",
    "more-default-en",
    "reminders-2x-de",
    "reminders-2x-en",
    "reminders-off-de",
    "reminders-off-en",
    "reminders-sound-de",
    "reminders-sound-en",
    "symptom-cap-de",
    "symptom-cap-en",
    "symptom-duplicate-de",
    "symptom-duplicate-en",
    "trends-charts-12-de",
    "trends-charts-12-en",
    "trends-charts-de",
    "trends-charts-en",
    "trends-day-sheet-de",
    "trends-day-sheet-en",
)


def attachment_stem(label: str) -> str | None:
    name = Path(label).name
    name = _SUFFIX.sub("", name)
    if name.lower().endswith(".png"):
        name = name[:-4]
    if not name or name in {".", ".."} or "/" in name or "\\" in name:
        return None
    return name


def is_keep_always(node: dict) -> bool:
    raw = node.get("lifetime")
    if not isinstance(raw, str) or not raw.strip():
        return True
    return raw.replace("_", "").replace("-", "").lower() == "keepalways"


def pairs_from(manifest: object) -> list[tuple[str, str]]:
    found: list[tuple[str, str]] = []

    def walk(node: object) -> None:
        if isinstance(node, dict):
            label = node.get("suggestedHumanReadableName")
            file_name = node.get("exportedFileName")
            if (
                isinstance(label, str)
                and isinstance(file_name, str)
                and Path(file_name).name.lower().endswith(".png")
                and is_keep_always(node)
            ):
                stem = attachment_stem(label)
                if stem:
                    found.append((stem, Path(file_name).name))
            for value in node.values():
                walk(value)
        elif isinstance(node, list):
            for value in node:
                walk(value)

    walk(manifest)
    return found


def missing_expected(named: Path) -> list[str]:
    return [name for name in EXPECTED if not (named / f"{name}.png").is_file()]


def export_keep_always(raw: Path, named: Path) -> list[Path]:
    manifest = json.loads((raw / "manifest.json").read_text(encoding="utf-8"))
    named.mkdir(parents=True, exist_ok=True)
    written: list[Path] = []
    seen: set[str] = set()
    for stem, file_name in pairs_from(manifest):
        source = raw / file_name
        if not source.is_file():
            continue
        target = named / f"{stem}.png"
        target.write_bytes(source.read_bytes())
        if stem not in seen:
            written.append(target)
            seen.add(stem)
    return written


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print("usage: export_ui_screenshots.py RAW_DIR NAMED_DIR", file=sys.stderr)
        return 2
    named = Path(argv[2])
    written = export_keep_always(Path(argv[1]), named)
    missing = missing_expected(named)
    if missing:
        for name in missing:
            print(f"missing {name}.png", file=sys.stderr)
        return 1
    if not written:
        print("no keepAlways attachments", file=sys.stderr)
        return 1
    for path in written:
        print(path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
