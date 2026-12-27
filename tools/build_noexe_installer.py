#!/usr/bin/env python3
"""Build the no-EXE (PowerShell + batch) installer package.

The PyInstaller one-file installer is routinely flagged by Kaspersky as
HEUR:Trojan.Win32.Generic (self-extracting bootloader + bundled 7z + unsigned).
This variant ships plain data zips and a readable PowerShell script instead:

  Packages/大汉帝国 - 刘彻 V11 alpha2 免EXE安装包.zip
    └─ 大汉帝国 - 刘彻 V11 alpha2 免EXE安装包/
         一键安装.cmd
         install.ps1
         安装说明.txt
         payload_common.zip
         payload_font_overlay.zip
         payload_image_overlay.zip

The payloads are produced by tools/build_installer.py from the two variant zips,
so both installers always carry the same files.

Run: python tools/build_noexe_installer.py
"""
from __future__ import annotations

import hashlib
import os
import shutil
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PKG = ROOT / "Packages"
PAYLOAD_DIR = ROOT / ".tmp" / "han_installer_payload"
SRC_DIR = ROOT / "installer" / "noexe"
STAGE_ROOT = ROOT / ".tmp" / "han_noexe_installer"
APP_VERSION = "V11 alpha2"
ROOT_NAME = "大汉帝国 - 刘彻 %s 免EXE安装包" % APP_VERSION
OUT = PKG / (ROOT_NAME + ".zip")

TEXT_FILES = [
    ("一键安装.cmd", "ascii"),
    ("install.ps1", "utf-8-sig"),
    ("安装说明.txt", "utf-8-sig"),
]


def main():
    sys.path.insert(0, str(ROOT / "tools"))
    import build_installer  # noqa: E402

    build_installer.build_payloads()

    stage = STAGE_ROOT / ROOT_NAME
    if stage.exists():
        shutil.rmtree(stage)
    stage.mkdir(parents=True)

    for name, _encoding in TEXT_FILES:
        src = SRC_DIR / name
        if not src.is_file():
            raise SystemExit("missing template: %s" % src)
        text = src.read_text(encoding="utf-8")
        # Normalise to CRLF; PowerShell 5.1 needs the BOM for Chinese strings,
        # cmd.exe is fine with pure ASCII content.
        text = text.replace("\r\n", "\n").replace("\r", "\n").replace("\n", "\r\n")
        if name.endswith(".cmd"):
            data = text.encode("ascii")
        else:
            data = b"\xef\xbb\xbf" + text.encode("utf-8")
        (stage / name).write_bytes(data)

    payloads = [
        "payload_common.zip",
        "payload_font_overlay.zip",
        "payload_image_overlay.zip",
    ]
    for name in payloads:
        src = PAYLOAD_DIR / name
        if not src.is_file():
            raise SystemExit("missing payload: %s" % src)
        shutil.copyfile(src, stage / name)

    if OUT.exists():
        OUT.unlink()
    PKG.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for name, _encoding in TEXT_FILES:
            p = stage / name
            z.write(p, ROOT_NAME + "/" + name, compress_type=zipfile.ZIP_DEFLATED)
        for name in payloads:
            p = stage / name
            # payload zips are already compressed; store them to keep the build fast
            z.write(p, ROOT_NAME + "/" + name, compress_type=zipfile.ZIP_STORED)

    digest = hashlib.sha256(OUT.read_bytes()).hexdigest()
    print("script installer:", OUT.name, "%.2f MB" % (OUT.stat().st_size / 1048576.0))
    print("sha256:", digest)
    print("contents:")
    with zipfile.ZipFile(OUT) as z:
        for info in z.infolist():
            print("  %10d  %s" % (info.file_size, info.filename))


if __name__ == "__main__":
    main()
