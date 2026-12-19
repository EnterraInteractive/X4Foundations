#!/usr/bin/env python3
"""Validate X4 CAT/DAT catalog payload sizes and MD5 checksums."""

from __future__ import annotations

import hashlib
import re
import sys
from pathlib import Path

ROOT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("x4ui")
ENTRY = re.compile(r"^(.+?)\\s+(\\d+)\\s+\\d+\\s+([0-9a-fA-F]{32})$")


def fail(message: str) -> None:
    print(f"ERROR: {message}", file=sys.stderr)
    raise SystemExit(1)


def main() -> None:
    catalogs = sorted(ROOT.glob("ext_*.cat"))
    if not catalogs:
        fail(f"No ext_*.cat catalogs found in {ROOT}")

    for cat_path in catalogs:
        dat_path = cat_path.with_suffix(".dat")
        if not dat_path.is_file():
            fail(f"{cat_path}: matching {dat_path.name} is missing")

        try:
            lines = cat_path.read_text(encoding="utf-8-sig").splitlines()
            payload = dat_path.read_bytes()
        except OSError as exc:
            fail(f"Could not read {cat_path} / {dat_path}: {exc}")

        offset = 0
        entries = 0
        for line_number, line in enumerate(lines, 1):
            if not line.strip():
                continue
            match = ENTRY.fullmatch(line.strip())
            if not match:
                fail(f"{cat_path}:{line_number}: malformed catalog entry")

            name, size_text, expected_md5 = match.groups()
            size = int(size_text)
            end = offset + size
            chunk = payload[offset:end]
            if len(chunk) != size:
                fail(
                    f"{cat_path}:{line_number}: {name} declares {size} bytes, "
                    f"but only {len(chunk)} bytes remain"
                )

            actual_md5 = hashlib.md5(chunk).hexdigest()
            if actual_md5.lower() != expected_md5.lower():
                fail(
                    f"{cat_path}:{line_number}: {name} MD5 mismatch "
                    f"(expected {expected_md5}, got {actual_md5})"
                )

            offset = end
            entries += 1

        if offset != len(payload):
            fail(
                f"{dat_path}: catalog indexes {offset} bytes, "
                f"but archive contains {len(payload)} bytes"
            )

        print(f"OK: {cat_path.name} / {dat_path.name}: {entries} entries, {offset} bytes")


if __name__ == "__main__":
    main()
