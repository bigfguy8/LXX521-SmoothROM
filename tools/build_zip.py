#!/usr/bin/env python3
"""Build the SmoothROM module ZIP deterministically.

The release artifact must be byte-identical on every clean build.  This
builder stores entries uncompressed (the payload is already-compressed media
plus small scripts), sorts every path, and writes fixed timestamps and Unix
permission bits instead of inheriting them from the checkout, the host umask,
or the wall clock.

Usage: python3 tools/build_zip.py OUTPUT.zip STAGING_DIR
"""

from __future__ import annotations

import os
import stat
import sys
import zipfile

# Only these paths are executable in the installed module. Once the KernelSU
# installer has run, it normalises module permissions anyway; these bits are
# for deterministic archive metadata and non-KernelSU inspection.
EXECUTABLES = frozenset(
    {
        "customize.sh",
        "install-fonts.sh",
        "service.sh",
        "system/bin/srom_lib.sh",
        "uninstall.sh",
    }
)

# ZIP cannot represent timestamps before 1980. A fixed value keeps the
# archive independent of the host clock.
DEFAULT_DATE_TIME = (1980, 1, 1, 0, 0, 0)


def _mode_for(relative: str, is_dir: bool) -> int:
    if is_dir:
        return stat.S_IFDIR | 0o755
    if relative in EXECUTABLES:
        return stat.S_IFREG | 0o755
    return stat.S_IFREG | 0o644


def _collect(staging: str) -> list[tuple[str, str]]:
    entries: list[tuple[str, str]] = []
    for dirpath, dirnames, filenames in os.walk(staging):
        dirnames.sort()
        for dirname in dirnames:
            full = os.path.join(dirpath, dirname)
            if os.path.islink(full):
                raise SystemExit(f"refusing symlinked directory: {full}")
            rel = os.path.relpath(full, staging).replace(os.sep, "/")
            entries.append((rel + "/", full))
        for filename in sorted(filenames):
            full = os.path.join(dirpath, filename)
            if os.path.islink(full):
                raise SystemExit(f"refusing symlinked file: {full}")
            rel = os.path.relpath(full, staging).replace(os.sep, "/")
            entries.append((rel, full))
    entries.sort(key=lambda item: item[0])
    return entries


def build(output: str, staging: str) -> None:
    if not os.path.isdir(staging):
        raise SystemExit(f"staging directory not found: {staging}")

    date_time = DEFAULT_DATE_TIME
    entries = _collect(staging)
    tmp = output + ".tmp"
    try:
        with zipfile.ZipFile(tmp, "w", compression=zipfile.ZIP_STORED) as archive:
            for relative, full in entries:
                is_dir = relative.endswith("/")
                info = zipfile.ZipInfo(relative, date_time=date_time)
                info.create_system = 3  # Unix
                info.create_version = 20
                info.extract_version = 20
                info.compress_type = zipfile.ZIP_STORED
                info.internal_attr = 0
                info.external_attr = _mode_for(relative, is_dir) << 16
                if is_dir:
                    info.external_attr |= 0x10  # DOS directory attribute
                    archive.writestr(info, b"")
                else:
                    with open(full, "rb") as handle:
                        archive.writestr(info, handle.read())
        os.replace(tmp, output)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)

    print(f"built {output}: {len(entries)} entries (deterministic, stored)")


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    build(argv[1], argv[2])
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
