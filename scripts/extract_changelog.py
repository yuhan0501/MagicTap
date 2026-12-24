#!/usr/bin/env python3
"""Extract release notes for a given version from CHANGELOG.md and append verification commands."""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CHANGELOG = ROOT / "CHANGELOG.md"


def extract_section(text: str, version: str) -> str:
    heading_pattern = re.compile(rf"^## \[{re.escape(version)}\](?:\s.*)?$")
    next_heading_pattern = re.compile(r"^## \[")
    link_def_pattern = re.compile(r"^\[[^\]]+\]:\s")

    lines = text.splitlines()
    start_idx = None
    for idx, line in enumerate(lines):
        if heading_pattern.match(line):
            start_idx = idx + 1
            break

    if start_idx is None:
        return ""

    collected: list[str] = []
    for line in lines[start_idx:]:
        if next_heading_pattern.match(line) or link_def_pattern.match(line):
            break
        collected.append(line)

    return "\n".join(collected).strip()


def main() -> int:
    if len(sys.argv) < 2 or len(sys.argv) > 3:
        print(f"Usage: {sys.argv[0]} <version> [sha256sums_file]", file=sys.stderr)
        return 1

    version = sys.argv[1].lstrip("v").strip()
    checksums_path = Path(sys.argv[2]) if len(sys.argv) == 3 else None

    changelog_text = CHANGELOG.read_text(encoding="utf-8") if CHANGELOG.exists() else ""
    notes = extract_section(changelog_text, version)
    if not notes:
        notes = f"Release v{version}"

    parts = [notes, "", "## Checksums & Build Verification", ""]

    if checksums_path is not None and checksums_path.is_file():
        checksums_content = checksums_path.read_text(encoding="utf-8").strip()
        if checksums_content:
            parts.extend(["```text", checksums_content, "```", ""])

    parts.extend(
        [
            "Verify the downloaded artifacts locally:",
            "",
            "```bash",
            "shasum -a 256 -c SHA256SUMS.txt",
            f"gh attestation verify MagicTap-{version}-universal.dmg --owner yuhan0501",
            "```",
        ]
    )

    print("\n".join(parts))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
