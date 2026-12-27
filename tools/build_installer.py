#!/usr/bin/env python3
"""Build the folder-form (PyInstaller onedir) Han Liuche V11 GUI installer.

Steps:
  1. Deduplicate the two share zips into one common payload + two small overlays.
  2. Bundle payload zips, icon and app into a windowed PyInstaller onedir
     folder (EXE + _internal, current Python / PyInstaller 6).  onedir is used instead of onefile
     because the onefile bootloader self-extracts to %TEMP% and is routinely
     flagged by Kaspersky as HEUR:Trojan.Win32.Generic.
  3. Copy the folder to Packages/<TITLE>/ and also pack it as a zip.
"""
from __future__ import annotations

import argparse
import hashlib
import os
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PKG = ROOT / "Packages"
PAYLOAD_DIR = ROOT / ".tmp" / "han_installer_payload"
BUILD_DIR = ROOT / ".tmp" / "han_installer_pyinstaller"
INSTALLER = ROOT / "installer"
DEFAULT_PYTHON = sys.executable
ICON = INSTALLER / "assets" / "han_setup.ico"
ICON_PNG = INSTALLER / "assets" / "han_setup.png"
TITLE = "大汉帝国 - 刘彻 V11 alpha2 一键安装程序"
DEFAULT_ICON = INSTALLER / "assets" / "han_setup.ico"


def variant_zips():
    return {
        "font": PKG / "大汉帝国 - 刘彻 (v 11-alpha2) 高清字体版.zip",
        "image": PKG / "大汉帝国 - 刘彻 (v 11-alpha2) 贴图兼容版.zip",
    }


def read_variant(zip_path):
    out = {}
    with zipfile.ZipFile(zip_path) as z:
        for info in z.infolist():
            if info.is_dir():
                continue
            name = info.filename
            rel = name.split("/", 1)[1] if "/" in name else name
            if not rel:
                continue
            out[rel] = z.read(info)
    return out


def write_payload_zip(path, entries):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".zip.tmp")
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for name in sorted(entries):
            zi = zipfile.ZipInfo(name, date_time=(2026, 12, 27, 0, 0, 0))
            zi.compress_type = zipfile.ZIP_DEFLATED
            zi.external_attr = 0o644 << 16
            z.writestr(zi, entries[name], compress_type=zipfile.ZIP_DEFLATED, compresslevel=6)
    os.replace(tmp, path)


def build_payloads():
    zips = variant_zips()
    for k, p in zips.items():
        if not p.is_file():
            raise SystemExit("missing variant zip: %s" % p)
    font = read_variant(zips["font"])
    image = read_variant(zips["image"])
    common = {k: v for k, v in font.items() if k in image and image[k] == v}
    only_font = {k: v for k, v in font.items() if k not in common}
    only_image = {k: v for k, v in image.items() if k not in common}
    PAYLOAD_DIR.mkdir(parents=True, exist_ok=True)
    for old in PAYLOAD_DIR.glob("payload_*.zip"):
        old.unlink()
    write_payload_zip(PAYLOAD_DIR / "payload_common.zip", common)
    write_payload_zip(PAYLOAD_DIR / "payload_font_overlay.zip", only_font)
    write_payload_zip(PAYLOAD_DIR / "payload_image_overlay.zip", only_image)
    print("common files", len(common), "font overlay", len(only_font), "image overlay", len(only_image))
    for p in sorted(PAYLOAD_DIR.glob("payload_*.zip")):
        print(" ", p.name, "%.2f MB" % (p.stat().st_size / 1048576.0))


def directory_size(path):
    return sum(p.stat().st_size for p in Path(path).rglob("*") if p.is_file())


def build_exe(py, no_build=False):
    if no_build:
        build_out = BUILD_DIR / "dist" / "HanLiuche_Setup"
    else:
        if BUILD_DIR.exists():
            shutil.rmtree(BUILD_DIR)
        for sub in ("work", "dist", "spec"):
            (BUILD_DIR / sub).mkdir(parents=True, exist_ok=True)
        cmd = [
            str(py), "-m", "PyInstaller", "--noconfirm", "--clean", "--onedir", "--windowed",
            "--name", "HanLiuche_Setup",
            "--icon", str(ICON),
            "--distpath", str(BUILD_DIR / "dist"),
            "--workpath", str(BUILD_DIR / "work"),
            "--specpath", str(BUILD_DIR / "spec"),
            "--paths", str(INSTALLER),
            "--add-data", str(PAYLOAD_DIR / "payload_common.zip") + ";.",
            "--add-data", str(PAYLOAD_DIR / "payload_font_overlay.zip") + ";.",
            "--add-data", str(PAYLOAD_DIR / "payload_image_overlay.zip") + ";.",
            "--add-data", str(ICON_PNG) + ";.",
            "--add-data", str(ICON) + ";.",
            "--add-data", str(INSTALLER / "7z" / "7z.exe") + ";7z",
            "--add-data", str(INSTALLER / "7z" / "7z.dll") + ";7z",
            "--add-data", str(INSTALLER / "7z" / "License.txt") + ";7z",
            "--hidden-import", "tkinter",
            str(INSTALLER / "han_installer.py"),
        ]
        print("Running PyInstaller (onedir) ...")
        rc = subprocess.call(cmd)
        if rc != 0:
            raise SystemExit("PyInstaller failed: %s" % rc)
        build_out = BUILD_DIR / "dist" / "HanLiuche_Setup"
    built_exe = build_out / "HanLiuche_Setup.exe"
    built_internal = build_out / "_internal"
    if not built_exe.is_file() or not built_internal.is_dir():
        raise SystemExit("missing onedir build: %s" % build_out)

    # Remove the old single-file installers; the folder form is the only EXE release now.
    for old_name in ("大汉帝国 - 刘彻 V11 一键安装程序.exe",
                     "大汉帝国 - 刘彻 V11 alpha1 一键安装程序.exe",
                     TITLE + ".exe"):
        old = PKG / old_name
        if old.exists():
            old.unlink()

    out_dir = PKG / TITLE
    if out_dir.exists():
        shutil.rmtree(out_dir)
    shutil.copytree(build_out, out_dir)
    out_exe = out_dir / (TITLE + ".exe")
    # The bootloader locates _internal relative to the EXE, so renaming the EXE is safe.
    os.replace(out_dir / "HanLiuche_Setup.exe", out_exe)

    zip_path = PKG / (TITLE + "（onedir）.zip")
    if zip_path.exists():
        zip_path.unlink()
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for p in sorted(out_dir.rglob("*")):
            if p.is_file():
                z.write(p, TITLE + "/" + p.relative_to(out_dir).as_posix())

    size_mb = directory_size(out_dir) / 1048576.0
    print("installer folder:", out_dir.name, "%.2f MB" % size_mb, "(%d files)" % sum(1 for p in out_dir.rglob("*") if p.is_file()))
    print("installer exe   :", out_exe.name, "%.2f MB" % (out_exe.stat().st_size / 1048576.0))
    print("exe sha256      :", hashlib.sha256(out_exe.read_bytes()).hexdigest())
    print("zip             :", zip_path.name, "%.2f MB" % (zip_path.stat().st_size / 1048576.0))
    print("zip sha256      :", hashlib.sha256(zip_path.read_bytes()).hexdigest())
    return out_dir


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--pyinstaller-python", default=DEFAULT_PYTHON)
    ap.add_argument("--skip-payload", action="store_true")
    ap.add_argument("--reuse-exe", action="store_true")
    a = ap.parse_args()
    if not a.skip_payload:
        build_payloads()
    build_exe(a.pyinstaller_python, no_build=a.reuse_exe)


if __name__ == "__main__":
    main()
