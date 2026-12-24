#!/usr/bin/env python3
"""Validate localization strings parity and property list integrity."""

import plistlib
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

EN_STRINGS = ROOT / "resources/loc/en.lproj/Localizable.strings"
ZH_STRINGS = ROOT / "resources/loc/zh-Hans.lproj/Localizable.strings"
PLIST_FILES = [
    EN_STRINGS,
    ZH_STRINGS,
    ROOT / "resources/PrivacyInfo.xcprivacy",
    ROOT / "resources/MagicTap.entitlements",
]


def load_strings(path: Path) -> dict[str, str]:
    xml_bytes = subprocess.check_output(["plutil", "-convert", "xml1", "-o", "-", str(path)])
    data = plistlib.loads(xml_bytes)
    if not isinstance(data, dict):
        raise ValueError(f"{path} did not decode to a dictionary")
    return data


def main() -> int:
    # 1. Lint all localization and plist files.
    subprocess.run(["plutil", "-lint", *[str(p) for p in PLIST_FILES]], check=True)

    # 2. Check key parity and non-empty values between English and Simplified Chinese.
    en_map = load_strings(EN_STRINGS)
    zh_map = load_strings(ZH_STRINGS)

    en_keys = set(en_map.keys())
    zh_keys = set(zh_map.keys())

    errors: list[str] = []
    missing_in_zh = sorted(en_keys - zh_keys)
    missing_in_en = sorted(zh_keys - en_keys)
    if missing_in_zh:
        errors.append(f"Keys missing in zh-Hans: {', '.join(missing_in_zh)}")
    if missing_in_en:
        errors.append(f"Keys missing in en: {', '.join(missing_in_en)}")

    empty_en = sorted(k for k, v in en_map.items() if not isinstance(v, str) or not v.strip())
    empty_zh = sorted(k for k, v in zh_map.items() if not isinstance(v, str) or not v.strip())
    if empty_en:
        errors.append(f"Empty values in en: {', '.join(empty_en)}")
    if empty_zh:
        errors.append(f"Empty values in zh-Hans: {', '.join(empty_zh)}")

    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1

    print(f"Localization & plist validation OK ({len(en_keys)} keys verified across en and zh-Hans)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
