#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""大汉帝国 · 刘彻 V11 alpha2 一键安装程序（首选高清字体版；贴图兼容版为备用）.

安装策略：
  * 首选始终是「高清字体版」，即使本机暂未检测到完整预烘焙中文字库也照常安装；
  * 若缺少字库，优先推荐安装字体包（CivVUIScale-CJK / CivV5-Font1x）；
  * 暂时无法安装字体包时，再使用「贴图兼容版」作为备用。

图形界面：直接运行。
命令行（自动化/测试）：
  han_installer.py --cli --detect-only --report out.json
  han_installer.py --cli --install --mods-dir D:\\tmp\\MODS --yes --report out.json
  han_installer.py --cli --install --auto-font-package --game-dir G --mods-dir M --yes
  han_installer.py --cli --install-font-package --font-package PATH --game-dir G
"""
from __future__ import annotations

import argparse
import ctypes
import json
import os
import re
import shutil
import subprocess
import sys
import threading
import time
import zipfile
from pathlib import Path

APP_NAME = "HanLiucheInstaller"
APP_VERSION = "V11 alpha2"
TITLE = "大汉帝国 · 刘彻 V11 alpha2 安装程序"
EXE_TITLE = "大汉帝国 - 刘彻 V11 alpha2 一键安装程序"
MOD_FOLDER = "大汉帝国 - 刘彻 (v 11)"
MOD_DISPLAY = "大汉帝国 - 刘彻"
LABEL = {"font": "高清字体版", "image": "贴图兼容版"}
PAYLOAD_COMMON = "payload_common.zip"
PAYLOAD_VARIANT = {"font": "payload_font_overlay.zip", "image": "payload_image_overlay.zip"}
LOCAL_DIR = Path(os.environ.get("LOCALAPPDATA") or os.environ.get("TEMP") or ".") / APP_NAME
LOG_PATH = LOCAL_DIR / "install.log"
CREATE_NO_WINDOW = 0x08000000 if os.name == "nt" else 0


def resource_path(name):
    if hasattr(sys, "_MEIPASS"):
        return Path(sys._MEIPASS) / name
    env = os.environ.get("HAN_INSTALLER_PAYLOAD")
    if env:
        return Path(env) / name
    return Path(__file__).resolve().parent.parent / ".tmp" / "han_installer_payload" / name


def asset_path(name):
    if hasattr(sys, "_MEIPASS"):
        return Path(sys._MEIPASS) / name
    return Path(__file__).resolve().parent / "assets" / name


def log_line(msg):
    try:
        LOCAL_DIR.mkdir(parents=True, exist_ok=True)
        with open(LOG_PATH, "a", encoding="utf-8") as f:
            f.write(time.strftime("%Y-%m-%d %H:%M:%S ") + str(msg) + "\n")
    except Exception:
        pass


def find_documents_dir():
    try:
        buf = ctypes.create_unicode_buffer(260)
        if ctypes.windll.shell32.SHGetFolderPathW(None, 5, None, 0, buf) == 0 and buf.value:
            return Path(buf.value)
    except Exception:
        pass
    return Path.home() / "Documents"


def default_mods_dir():
    return find_documents_dir() / "My Games" / "Sid Meier's Civilization 5" / "MODS"


def find_game_dir():
    """Registry last-known path, then common Steam locations; user can browse."""
    env_game = os.environ.get("HAN_INSTALLER_GAME_DIR")
    if env_game:
        return env_game
    try:
        import winreg
        key = winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Firaxis\Civilization5")
        try:
            val, _ = winreg.QueryValueEx(key, "LastKnownPath")
            if val and (Path(val) / "CivilizationV_DX11.exe").is_file():
                return str(val)
        finally:
            winreg.CloseKey(key)
    except Exception:
        pass
    candidates = [
        r"C:\Program Files (x86)\Steam\steamapps\common\Sid Meier's Civilization V",
        r"C:\Program Files\Steam\steamapps\common\Sid Meier's Civilization V",
    ]
    for drive in ("C:", "D:", "E:", "F:", "G:"):
        for lib in ("SteamLibrary", "SteamLibrary2", "Games"):
            candidates.append(drive + "\\" + lib + r"\steamapps\common\Sid Meier's Civilization V")
    for c in candidates:
        if (Path(c) / "CivilizationV_DX11.exe").is_file():
            return c
    return ""


def installer_dir():
    env = os.environ.get("HAN_INSTALLER_SCAN_DIR")
    if env:
        return Path(env)
    if getattr(sys, "frozen", False):
        return Path(sys.executable).resolve().parent
    return Path.cwd()


# =============================================================================
# Variant detection (baked CJK font coverage)
# =============================================================================
def load_probe():
    with zipfile.ZipFile(resource_path(PAYLOAD_VARIANT["font"])) as z:
        text = z.read("UI/HanEvtProbe.lua").decode("utf-8")
    m = re.search(r'HanEvtGlyphProbe\s*=\s*"([0-9,]+)"', text)
    if not m:
        raise RuntimeError("安装包内的字形探针损坏")
    return set(int(x) for x in m.group(1).split(",") if x)


def check_font_dir(directory, probe, require_proxy, game_dir):
    d = Path(directory)
    if not d.is_dir():
        return False, "目录不存在"
    if require_proxy and not (Path(game_dir) / "msimg32.dll").is_file():
        return False, "UIScale 字体目录存在，但 msimg32.dll 代理未启用"
    for fname, style in (("TwCenMT14.ggxml", "Shadow"), ("TwCenMT16.ggxml", "Shadow"),
                         ("TwCenMT20.ggxml", "SoftShadow")):
        p = d / fname
        if not p.is_file():
            return False, "缺少 " + fname
        try:
            xml = p.read_text(encoding="utf-8", errors="ignore")
        except Exception as e:
            return False, "%s 读取失败：%s" % (fname, e)
        if ('name="%s"' % style) not in xml:
            return False, "%s 缺少 %s 样式" % (fname, style)
        have = set(int(x) for x in re.findall(r'ch="(\d+)"', xml))
        miss = len(probe - have)
        if miss:
            return False, "%s 缺少 %d/%d 个弹窗中文字形" % (fname, miss, len(probe))
    return True, "TwCenMT14/16/20 覆盖全部 %d 个字形，Shadow/SoftShadow 样式完整" % len(probe)


def detect_font_status(game_dir):
    """Return (ready, reason): whether a complete baked CJK TwCenMT font is active."""
    if not game_dir or not (Path(game_dir) / "CivilizationV_DX11.exe").is_file():
        return False, "未定位到 Civilization V 游戏目录，无法确认预烘焙字库。"
    try:
        probe = load_probe()
    except Exception as e:
        return False, "字形探针读取失败（%s）。" % e
    gd = Path(game_dir)
    reasons = []
    txt_dir = gd / "UIScale" / "Fonts" / "x2" / "Assets" / "UI" / "Fonts" / "Tw Cent MT"
    ok, reason = check_font_dir(txt_dir, probe, True, gd)
    if ok:
        return True, ("已检测到完整预烘焙中文字库（UIScale 2x）：%s。" % reason)
    reasons.append("UIScale：" + reason)
    phys_dir = gd / "Assets" / "UI" / "Fonts" / "Tw Cent MT"
    ok, reason = check_font_dir(phys_dir, probe, False, gd)
    if ok:
        return True, ("已检测到游戏实体目录中的完整预烘焙中文字库：%s。" % reason)
    reasons.append("游戏本体：" + reason)
    return False, ("未检测到完整预烘焙中文字库（%s）。高清字体版依赖 CivVUIScale-CJK 等预烘焙中文字库；"
                   "建议先安装字体包，安装后即可正常使用首选的高清字体版。" % "；".join(reasons))


def detect_variant(game_dir):
    """Preferred variant is always 'font' (高清字体版), even without baked fonts.

    Returns (variant, reason).  Font readiness is reported separately by
    detect_font_status(); 'image' is only used as the explicit backup variant.
    """
    ready, reason = detect_font_status(game_dir)
    if ready:
        return "font", reason + "首选安装高清字体版，高分辨率/UI 缩放下保持原生清晰。"
    return "font", reason + "首选仍为高清字体版；若无法安装字体包，再使用贴图兼容版作为备用。"


def installed_variant(mods_dir):
    xml = Path(mods_dir) / MOD_FOLDER / "UI" / "HanEvents.xml"
    if not xml.is_file():
        return None
    try:
        text = xml.read_text(encoding="utf-8", errors="ignore")
    except Exception:
        return None
    if "<Label" in text:
        return "font"
    if "<Image" in text:
        return "image"
    return None


def is_game_running():
    try:
        out = subprocess.check_output(["tasklist", "/FI", "IMAGENAME eq CivilizationV_DX11.exe"],
                                      stdin=subprocess.DEVNULL,
                                      creationflags=CREATE_NO_WINDOW).decode("mbcs", "ignore")
        return "CivilizationV_DX11.exe" in out
    except Exception:
        return False


# =============================================================================
# Font package discovery / installation
# =============================================================================
def seven_zip_exe():
    p = resource_path("7z/7z.exe")
    if p.is_file():
        return str(p)
    for cand in (r"C:\Program Files\7-Zip\7z.exe", r"C:\Program Files (x86)\7-Zip\7z.exe"):
        if os.path.isfile(cand):
            return cand
    return None


def _setup_family_from_name(name):
    """Name pattern for archive entry names / fallback when no file content is available."""
    n = os.path.basename(str(name)).lower()
    if "civ5uiscale-cjk-setup" in n or ("uiscale" in n and "cjk" in n and "setup" in n):
        return "uiscale"
    if "civv5-font1x-setup" in n or ("font1x" in n and "setup" in n):
        return "font1x"
    return None


def _read_head_tail(path, size=4 * 1024 * 1024):
    """Read the first and last `size` bytes (PyInstaller exes keep manifest at both ends)."""
    try:
        total = os.path.getsize(path)
        with open(path, "rb") as f:
            head = f.read(min(size, total))
            if total > size:
                f.seek(max(0, total - size))
                tail = f.read(size)
            else:
                tail = b""
        return head + tail
    except Exception:
        return b""


def _is_pe_file(path):
    try:
        with open(path, "rb") as f:
            return f.read(2) == b"MZ"
    except Exception:
        return False


def _is_zip_archive(path):
    try:
        with open(path, "rb") as f:
            return f.read(4) in (b"PK\x03\x04", b"PK\x05\x06", b"PK\x07\x08")
    except Exception:
        return False


def _is_7z_archive(path):
    try:
        with open(path, "rb") as f:
            return f.read(6) == b"7z\xbc\xaf\x27\x1c"
    except Exception:
        return False


def _is_own_installer(path):
    try:
        p = Path(path)
        name = p.name
        if "一键安装程序" in name or p.stem.lower() in ("hanliuche_setup", APP_NAME.lower()):
            return True
        if p.is_file() and _is_pe_file(p):
            blob = _read_head_tail(p, 1024 * 1024)
            if b"HanLiucheInstaller" in blob or b"HanLiuche_Setup" in blob:
                return True
    except Exception:
        pass
    return False


def _setup_family(path_or_name):
    """Identify a CivV2k4kMod font setup exe by embedded manifest/content.

    Not by suffix or filename: real CivVUIScale-CJK-Setup.exe / CivV5-Font1x-Setup.exe
    embed their assemblyIdentity names; renamed copies are still recognised, while a
    dummy/renamed unrelated .exe is not.  For archive entry names (which do not exist
    as files yet) fall back to the name pattern.
    """
    p = Path(str(path_or_name))
    try:
        is_file = p.is_file()
    except OSError:
        is_file = False
    if is_file:
        if _is_own_installer(p) or not _is_pe_file(p):
            return None
        blob = _read_head_tail(p).lower()
        if b"civvuiscale-cjk-setup" in blob or (b"civvuiscale" in blob and b"cjk" in blob and b"setup" in blob):
            return "uiscale"
        if b"civv5-font1x-setup" in blob or b"font1x_app" in blob:
            return "font1x"
        return None
    return _setup_family_from_name(path_or_name)


def _setup_args(setup_exe, game_dir, family):
    exe = str(setup_exe)
    if family == "font1x":
        return [exe, "--cli", "--game", game_dir, "--yes"]
    return [exe, "--cli", "--game", game_dir, "--scale", "2", "--yes"]


def _list_archive(path):
    p = str(path)
    if _is_zip_archive(p):
        with zipfile.ZipFile(p) as z:
            return z.namelist()
    exe = seven_zip_exe()
    if not exe:
        raise RuntimeError("缺少 7z 解压组件，无法读取 " + os.path.basename(p))
    out = subprocess.run([exe, "l", "-slt", p], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                         timeout=120, creationflags=CREATE_NO_WINDOW).stdout
    text = out.decode("mbcs", "ignore") if os.name == "nt" else out.decode("utf-8", "ignore")
    names = []
    for line in text.splitlines():
        if line.startswith("Path = "):
            names.append(line[7:].strip())
    return names


def _classify_names(names):
    setup = None
    family = None
    for n in names:
        fam = _setup_family_from_name(n)
        if fam:
            setup = n
            family = fam
            break
    low = "\n".join(n.replace("\\", "/").lower() for n in names)
    if setup:
        return {"kind": "setup_in", "setup_rel": setup, "family": family}
    if "uiscale/fonts/x2/assets/ui/fonts/tw cent mt/twcenmt16.ggxml" in low:
        return {"kind": "raw_uiscale", "family": "uiscale"}
    if "assets/ui/fonts/tw cent mt/twcenmt16.ggxml" in low:
        return {"kind": "raw_fonts", "family": "font1x"}
    return None


def _find_setup_in_dir(root):
    best = None
    root = Path(root)
    for dirpath, dirnames, filenames in os.walk(str(root)):
        rel_depth = len(Path(dirpath).relative_to(root).parts)
        if rel_depth > 3:
            dirnames[:] = []
            continue
        dirnames[:] = [d for d in dirnames if not d.startswith(".") and d.lower() not in ("backup", "__pycache__")]
        for fn in filenames:
            fam = _setup_family(Path(dirpath) / fn)
            if fam:
                p = Path(dirpath) / fn
                cand = (0 if fam == "uiscale" else 1, len(p.parts), p, fam)
                if best is None or cand[:2] < best[:2]:
                    best = cand
    if best:
        return str(best[2]), best[3]
    return None, None


def describe_font_package(path):
    """Return a package dict for a user-supplied exe/archive/folder, or None."""
    p = Path(path)
    if not p.exists():
        return None
    if p.is_file():
        if _is_own_installer(p):
            return None
        if _is_pe_file(p):
            fam = _setup_family(p)
            if fam:
                return {"path": str(p), "kind": "setup_exe", "family": fam, "name": p.name,
                        "setup_exe": str(p), "desc": "字体安装程序 " + p.name}
            return None
        if _is_zip_archive(p) or _is_7z_archive(p):
            try:
                info = _classify_names(_list_archive(p))
            except Exception as e:
                return {"path": str(p), "kind": "archive", "family": "unknown", "name": p.name,
                        "desc": "%s（读取失败：%s）" % (p.name, e)}
            if info:
                return {"path": str(p), "kind": "archive", "family": info.get("family", "uiscale"),
                        "name": p.name, "desc": "压缩字体包 " + p.name}
        return None
    if p.is_dir():
        setup_exe, fam = _find_setup_in_dir(p)
        if setup_exe:
            return {"path": str(p), "kind": "folder", "family": fam, "name": p.name,
                    "setup_exe": setup_exe, "desc": "文件夹字体包 %s（内含 %s）" % (p.name, Path(setup_exe).name)}
        # Raw font folders: only when the folder name hints at a font pack; never
        # pick up an arbitrary game/test directory that happens to contain fonts.
        low = p.name.lower()
        hint = any(k in low for k in ("uiscale", "cjk", "font1x", "font", "twcen", "字体", "汉化"))
        if hint:
            for candidate, kind, fam in (
                (p, "raw_fonts", "font1x"),
                (p / "Assets" / "UI" / "Fonts" / "Tw Cent MT", "raw_fonts", "font1x"),
                (p, "raw_uiscale", "uiscale"),
            ):
                if kind == "raw_fonts" and (candidate / "TwCenMT16.ggxml").is_file():
                    return {"path": str(candidate), "kind": kind, "family": fam, "name": p.name,
                            "desc": "字体文件夹 %s（直接包含预烘焙字体）" % p.name}
                if kind == "raw_uiscale" and (candidate / "UIScale" / "Fonts" / "x2" / "Assets" / "UI" / "Fonts" / "Tw Cent MT" / "TwCenMT16.ggxml").is_file():
                    return {"path": str(p), "kind": kind, "family": fam, "name": p.name,
                            "desc": "UIScale 字体文件夹 %s" % p.name}
    return None


def scan_font_packages(scan_dir):
    base = Path(scan_dir)
    if not base.is_dir():
        return []
    out = []
    try:
        entries = sorted(base.iterdir(), key=lambda x: x.name.lower())
    except Exception:
        return []
    for p in entries:
        try:
            if p.is_file():
                if _is_own_installer(p):
                    continue
                if _is_pe_file(p):
                    fam = _setup_family(p)
                    if fam:
                        out.append({"path": str(p), "kind": "setup_exe", "family": fam, "name": p.name,
                                    "setup_exe": str(p), "desc": "字体安装程序 " + p.name})
                    continue
                if _is_zip_archive(p) or _is_7z_archive(p):
                    info = _classify_names(_list_archive(p))
                    if info:
                        out.append({"path": str(p), "kind": "archive", "family": info.get("family", "uiscale"),
                                    "name": p.name, "desc": "压缩字体包 " + p.name})
            elif p.is_dir() and not p.name.startswith(".") and p.name.lower() not in ("backup", "__pycache__"):
                d = describe_font_package(p)
                if d:
                    out.append(d)
        except Exception:
            continue

    def rank(pkg):
        kind_rank = {"setup_exe": 0, "folder": 1, "archive": 2, "raw_uiscale": 3, "raw_fonts": 4}.get(pkg.get("kind"), 9)
        fam_rank = 0 if pkg.get("family") == "uiscale" else 1
        return (fam_rank, kind_rank, pkg.get("name", "").lower())
    out.sort(key=rank)
    return out


class _SHELLEXECUTEINFOW(ctypes.Structure):
    _fields_ = [
        ("cbSize", ctypes.c_ulong), ("fMask", ctypes.c_ulong), ("hwnd", ctypes.c_void_p),
        ("lpVerb", ctypes.c_wchar_p), ("lpFile", ctypes.c_wchar_p), ("lpParameters", ctypes.c_wchar_p),
        ("lpDirectory", ctypes.c_wchar_p), ("nShow", ctypes.c_int), ("hInstApp", ctypes.c_void_p),
        ("lpIDList", ctypes.c_void_p), ("lpClass", ctypes.c_wchar_p), ("hkeyClass", ctypes.c_void_p),
        ("dwHotKey", ctypes.c_ulong), ("hIcon", ctypes.c_void_p), ("hProcess", ctypes.c_void_p),
    ]


def _is_admin():
    try:
        return bool(ctypes.windll.shell32.IsUserAnAdmin())
    except Exception:
        return False


def _run_elevated_and_wait(exe_path, args, cwd, log, timeout=900):
    """Run a font setup EXE elevated (UAC) and wait for it. Returns exit code."""
    se = _SHELLEXECUTEINFOW()
    se.cbSize = ctypes.sizeof(_SHELLEXECUTEINFOW)
    se.fMask = 0x00000040 | 0x00000100  # NOCLOSEPROCESS | NOASYNC
    se.lpVerb = "runas"
    se.lpFile = str(exe_path)
    se.lpParameters = subprocess.list2cmdline(args)
    se.lpDirectory = str(cwd)
    se.nShow = 1
    ok = ctypes.windll.shell32.ShellExecuteExW(ctypes.byref(se))
    if not ok:
        err = ctypes.windll.kernel32.GetLastError()
        raise RuntimeError("以管理员身份启动字体安装包失败（错误 %s），请手动右键以管理员身份运行 %s" % (err, Path(exe_path).name))
    kernel32 = ctypes.windll.kernel32
    try:
        kernel32.WaitForSingleObject(se.hProcess, int(timeout * 1000))
        code = ctypes.c_ulong(0)
        kernel32.GetExitCodeProcess(se.hProcess, ctypes.byref(code))
        return int(code.value)
    finally:
        kernel32.CloseHandle(se.hProcess)


def run_font_setup_exe(setup_exe, game_dir, family, log=print, allow_elevation=True):
    setup_exe = Path(setup_exe)
    if not setup_exe.is_file():
        raise RuntimeError("字体安装程序不存在：" + str(setup_exe))
    args = _setup_args(setup_exe, str(game_dir), family)
    log("运行字体安装包：%s ..." % setup_exe.name)
    try:
        r = subprocess.run(args, cwd=str(setup_exe.parent), stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                           timeout=900, creationflags=CREATE_NO_WINDOW)
        rc = r.returncode
        if r.stdout:
            tail = r.stdout.decode("mbcs", "ignore").strip().splitlines()[-6:]
            for line in tail:
                log("  " + line)
    except Exception as e:
        rc = -1
        log("运行字体安装包失败：%s" % e)
    if rc != 0 and os.name == "nt" and allow_elevation and not _is_admin():
        log("字体安装包需要管理员权限，正在请求以管理员身份运行（如弹出 UAC 请选择“是”）...")
        try:
            rc = _run_elevated_and_wait(setup_exe, args[1:], setup_exe.parent, log)
        except Exception as e:
            log(str(e))
            rc = rc or 1
    if rc != 0:
        raise RuntimeError("字体安装包未成功完成（退出码 %s）。可尝试关闭游戏后手动运行 %s。" % (rc, setup_exe.name))
    log("字体安装包执行完成。")


def _backup_and_copy_tree(src, dst, backup_dir, log):
    src, dst = Path(src), Path(dst)
    if dst.exists():
        b = Path(backup_dir)
        b.mkdir(parents=True, exist_ok=True)
        shutil.copytree(str(dst), str(b / dst.name), dirs_exist_ok=True)
    shutil.copytree(str(src), str(dst), dirs_exist_ok=True)


def install_raw_fonts(root, game_dir, kind, log):
    root = Path(root)
    gd = Path(game_dir)
    backup = LOCAL_DIR / "font_backup" / time.strftime("%Y%m%d_%H%M%S")
    if kind == "raw_fonts":
        src = root
        if not (src / "TwCenMT16.ggxml").is_file():
            src = root / "Assets" / "UI" / "Fonts" / "Tw Cent MT"
        dst = gd / "Assets" / "UI" / "Fonts" / "Tw Cent MT"
        if src.resolve() == dst.resolve():
            raise RuntimeError("字体源目录与游戏字体目录是同一个文件夹：" + str(dst))
        dst.mkdir(parents=True, exist_ok=True)
        backup.mkdir(parents=True, exist_ok=True)
        for f in src.iterdir():
            if f.is_file():
                target = dst / f.name
                if target.exists():
                    shutil.copy2(str(target), str(backup / f.name))
                shutil.copy2(str(f), str(target))
        log("已复制预烘焙字体文件到游戏本体目录。")
    elif kind == "raw_uiscale":
        if (root / "msimg32.dll").is_file():
            backup.mkdir(parents=True, exist_ok=True)
            if (gd / "msimg32.dll").is_file():
                shutil.copy2(str(gd / "msimg32.dll"), str(backup / "msimg32.dll"))
            shutil.copy2(str(root / "msimg32.dll"), str(gd / "msimg32.dll"))
        if (root / "UIScale").is_dir():
            _backup_and_copy_tree(root / "UIScale", gd / "UIScale", backup, log)
        log("已复制 UIScale 预烘焙字体文件到游戏目录。")
    else:
        raise RuntimeError("不支持的字体文件夹格式")


def install_font_package(pkg, game_dir, log=print):
    """Install a discovered/described font package (setup exe / archive / folder)."""
    if not game_dir or not (Path(game_dir) / "CivilizationV_DX11.exe").is_file():
        raise RuntimeError("找不到 Civilization V 游戏目录，无法安装字体包。")
    if is_game_running():
        raise RuntimeError("检测到 Civilization V (DX11) 正在运行，请先退出游戏再安装字体包。")
    log("准备安装字体包：%s" % pkg.get("desc", pkg.get("name")))
    kind = pkg.get("kind")
    if kind == "setup_exe":
        run_font_setup_exe(pkg["setup_exe"], game_dir, pkg.get("family", "uiscale"), log)
    elif kind == "folder":
        if pkg.get("setup_exe"):
            run_font_setup_exe(pkg["setup_exe"], game_dir, pkg.get("family", "uiscale"), log)
        else:
            install_raw_fonts(pkg["path"], game_dir, kind, log)
    elif kind == "archive":
        src = Path(pkg["path"])
        work = LOCAL_DIR / "font_pkg" / re.sub(r"[^0-9A-Za-z_.-]+", "_", src.stem)
        if work.exists():
            shutil.rmtree(str(work), ignore_errors=True)
        work.mkdir(parents=True, exist_ok=True)
        log("正在解压字体包 %s（文件较大，请耐心等待）..." % src.name)
        if src.suffix.lower() == ".zip":
            with zipfile.ZipFile(str(src)) as z:
                z.extractall(str(work))
        else:
            exe = seven_zip_exe()
            if not exe:
                raise RuntimeError("缺少 7z 解压组件，无法解压 " + src.name)
            r = subprocess.run([exe, "x", "-y", "-o" + str(work), str(src)], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                               stderr=subprocess.STDOUT, timeout=1800, creationflags=CREATE_NO_WINDOW)
            if r.returncode != 0:
                raise RuntimeError("解压字体包失败（退出码 %s）" % r.returncode)
        log("字体包解压完成。")
        setup_exe, fam = _find_setup_in_dir(work)
        if setup_exe:
            run_font_setup_exe(setup_exe, game_dir, fam, log)
        else:
            # raw payload inside archive
            raw = None
            for dirpath, dirnames, filenames in os.walk(str(work)):
                if "TwCenMT16.ggxml" in filenames and Path(dirpath).name.lower() == "tw cent mt":
                    raw = Path(dirpath)
                    break
            if not raw:
                raise RuntimeError("字体包内未找到字体安装程序或预烘焙字体文件：" + src.name)
            install_raw_fonts(raw, game_dir, "raw_fonts", log)
    elif kind in ("raw_fonts", "raw_uiscale"):
        install_raw_fonts(pkg["path"], game_dir, kind, log)
    else:
        raise RuntimeError("无法识别的字体包类型：" + str(kind))
    # verify fonts now actually cover the popup
    ready, reason = detect_font_status(game_dir)
    log("字体包安装后检测：" + reason)
    if not ready:
        raise RuntimeError("字体包已运行，但未检测到完整预烘焙中文字库：" + reason)
    log("预烘焙中文字库已生效，可以使用高清字体版。")
    log_line("FONT PACKAGE OK: %s" % pkg.get("name"))


# =============================================================================
# Mod install / uninstall
# =============================================================================
def _cleanup_backups():
    bdir = LOCAL_DIR / "backup"
    if not bdir.is_dir():
        return
    items = sorted((p for p in bdir.iterdir() if p.is_dir()), key=lambda p: p.stat().st_mtime, reverse=True)
    for old in items[3:]:
        shutil.rmtree(old, ignore_errors=True)


def install_variant(variant, mods_dir, log=print):
    if variant not in LABEL:
        raise ValueError("unknown variant: %s" % variant)
    if is_game_running():
        raise RuntimeError("检测到 Civilization V (DX11) 正在运行，请先退出游戏再安装。")
    mods = Path(mods_dir)
    mods.mkdir(parents=True, exist_ok=True)
    target = mods / MOD_FOLDER
    tmp = mods / ("_han_install_tmp_%d" % os.getpid())
    if tmp.exists():
        shutil.rmtree(tmp)
    tmp.mkdir(parents=True)
    backup = None
    log("开始安装：%s · %s" % (APP_VERSION, LABEL[variant]))
    log("目标目录：%s" % target)
    try:
        for zname in (PAYLOAD_COMMON, PAYLOAD_VARIANT[variant]):
            log("解压 " + zname + " ...")
            with zipfile.ZipFile(resource_path(zname)) as z:
                z.extractall(str(tmp))
        if not (tmp / "UI" / "HanEvents.lua").is_file():
            raise RuntimeError("安装载荷不完整")
        try:
            (tmp / "安装信息.txt").write_text(
                "大汉帝国 - 刘彻 %s\n安装版本：%s\n安装时间：%s\n" % (APP_VERSION, LABEL[variant], time.strftime("%Y-%m-%d %H:%M:%S")),
                encoding="utf-8")
        except Exception:
            pass
        if target.exists():
            LOCAL_DIR.mkdir(parents=True, exist_ok=True)
            backup = LOCAL_DIR / "backup" / time.strftime("backup_%Y%m%d_%H%M%S")
            backup.parent.mkdir(parents=True, exist_ok=True)
            if backup.exists():
                shutil.rmtree(str(backup))
            log("备份原有版本到 " + str(backup))
            shutil.move(str(target), str(backup))
        shutil.move(str(tmp), str(target))
        _cleanup_backups()
        got = installed_variant(mods)
        if got != variant:
            raise RuntimeError("安装后校验失败：期望 %s，实际 %s" % (variant, got))
        log("安装完成：%s · %s" % (APP_VERSION, LABEL[variant]))
        log_line("INSTALL OK version=%s variant=%s target=%s" % (APP_VERSION, variant, target))
        return {"version": APP_VERSION, "variant": variant, "label": LABEL[variant], "target": str(target),
                "backup": str(backup) if backup else None}
    except Exception:
        if tmp.exists():
            shutil.rmtree(str(tmp), ignore_errors=True)
        if backup and backup.exists() and not target.exists():
            shutil.move(str(backup), str(target))
        log_line("INSTALL FAILED variant=%s: %s" % (variant, sys.exc_info()[1]))
        raise


def uninstall_mod(mods_dir, log=print):
    if is_game_running():
        raise RuntimeError("请先退出 Civilization V (DX11)。")
    target = Path(mods_dir) / MOD_FOLDER
    if target.exists():
        shutil.rmtree(str(target))
        log("已移除：" + str(target))
    else:
        log("未安装：" + str(target))


# =============================================================================
# CLI
# =============================================================================
def cli_mode(a):
    game_dir = a.game_dir or find_game_dir()
    mods_dir = a.mods_dir or str(default_mods_dir())
    scan_dir = a.scan_dir or str(installer_dir())
    packages = scan_font_packages(scan_dir)
    if a.font_package:
        p = describe_font_package(a.font_package)
        if p:
            packages = [p] + packages
    font_ready, reason = detect_font_status(game_dir)
    variant = "font"  # 首选始终为高清字体版，即使本机暂无预烘焙字库
    if a.force:
        variant = a.force
    report = {"version": APP_VERSION, "game_dir": game_dir, "mods_dir": mods_dir,
              "scan_dir": scan_dir, "font_packages": [{"name": p["name"], "desc": p["desc"], "family": p.get("family")} for p in packages],
              "preferred_variant": "font", "backup_variant": "image", "font_ready": font_ready,
              "detected_variant": "font",
              "variant": variant, "reason": reason, "installed_before": installed_variant(mods_dir)}
    lines = []

    def log(msg):
        lines.append(str(msg))
        try:
            print(msg, flush=True)
        except Exception:
            pass

    log("版本：" + APP_VERSION)
    log("游戏目录：" + str(game_dir))
    log("MODS 目录：" + str(mods_dir))
    log("字体检测：" + reason)
    if font_ready:
        log("字库状态：完整预烘焙中文字库可用。")
    else:
        log("字库状态：未检测到完整预烘焙中文字库；首选仍为高清字体版。"
            "建议先安装字体包（CivVUIScale-CJK / CivV5-Font1x）；若暂时无法安装，可改用贴图兼容版（备用，--force image）。")
    log("当前已安装：" + str(report["installed_before"]))
    if packages:
        log("检测到同目录字体包：" + "、".join(p["name"] for p in packages))
    log("将安装：" + LABEL[variant] + ("（首选）" if variant == "font" else "（备用变体）"))
    try:
        if a.uninstall:
            if a.yes:
                uninstall_mod(mods_dir, log)
                report["action"] = "uninstall"
            else:
                raise RuntimeError("卸载需要 --yes")
        elif a.install_font_package and not a.install:
            if not packages:
                raise RuntimeError("未检测到同目录字体包，也未指定 --font-package")
            if not a.yes:
                raise RuntimeError("命令行安装需要 --yes")
            install_font_package(packages[0], game_dir, log)
            report["action"] = "install-font-package"
            report["font_package_installed"] = packages[0]["name"]
            after_ready, after_reason = detect_font_status(game_dir)
            report["font_ready"] = after_ready
            report["reason"] = after_reason
            report["detected_after"] = "font"
        elif a.install:
            if not a.yes:
                raise RuntimeError("命令行安装需要 --yes")
            if a.install_font_package or a.auto_font_package or a.font_package:
                if not packages:
                    raise RuntimeError("未检测到同目录字体包，也未指定 --font-package")
                install_font_package(packages[0], game_dir, log)
                report["font_package_installed"] = packages[0]["name"]
                new_ready, new_reason = detect_font_status(game_dir)
                report["font_ready"] = new_ready
                if not a.force:
                    variant = "font"
                reason = new_reason
                report["detected_variant"] = "font"
                report["variant"] = variant
                report["reason"] = reason
                log("安装字体包后检测：" + reason)
                log("将安装：" + LABEL[variant] + ("（首选）" if variant == "font" else "（备用变体）"))
            if variant == "font" and not report.get("font_ready", font_ready):
                log("提示：未检测到完整预烘焙中文字库，仍按首选安装高清字体版；建议随后安装字体包。"
                    "若遇到事件弹窗显示问题，可改用贴图兼容版（--force image）。")
            report["result"] = install_variant(variant, mods_dir, log)
            report["installed_after"] = installed_variant(mods_dir)
            report["action"] = "install"
        else:
            report["action"] = "detect"
        report["ok"] = True
    except Exception as e:
        report["ok"] = False
        report["error"] = str(e)
        log("错误：" + str(e))
    report["log"] = lines
    if getattr(a, "report", None):
        with open(a.report, "w", encoding="utf-8") as f:
            json.dump(report, f, ensure_ascii=False, indent=2)
    return 0 if report.get("ok") else 1


# =============================================================================
# GUI
# =============================================================================
def _dpi_awareness():
    if os.name != "nt":
        return
    try:
        ctypes.windll.shcore.SetProcessDpiAwareness(2)  # PROCESS_PER_MONITOR_DPI_AWARE
    except Exception:
        try:
            ctypes.windll.user32.SetProcessDPIAware()
        except Exception:
            pass


def gui():
    import tkinter as tk
    from tkinter import filedialog, messagebox

    _dpi_awareness()

    # 深色红金 + 圆角卡片配色
    BG = "#120e0c"
    CARD = "#241a15"
    CARD_TOP = "#2b1f18"
    CARD_BOTTOM = "#1f1510"
    CARD2 = "#2d2019"
    GOLD = "#e6b85c"
    BEIGE = "#f0e6d2"
    MUTED = "#b8a996"
    RED = "#9b2f24"
    RED_H = "#b84031"
    GREEN = "#7fd19a"
    AMBER = "#f0b45c"
    OUTLINE = "#3f2c20"
    BANNER_AMBER_OUTLINE = "#8a5a24"
    BANNER_GREEN_OUTLINE = "#2f6b4a"
    BTN_SECONDARY = "#3a2920"
    BTN_SECONDARY_H = "#4a3526"
    BTN_DISABLED = "#2a211b"

    root = tk.Tk()
    root.title(TITLE)
    root.configure(bg=BG)
    try:
        dpi = float(root.winfo_fpixels("1i"))
    except Exception:
        dpi = 96.0
    s = max(1.0, min(2.5, dpi / 96.0))
    root.tk.call("tk", "scaling", dpi / 72.0)

    sw, sh = root.winfo_screenwidth(), root.winfo_screenheight()
    base_w, base_h = 900, 720
    # 屏幕装不下时整体等比缩小（布局与字体一起缩），正常环境 fit=1
    fit = min(1.0, (sw - 40) / (base_w * s), (sh - 90) / (base_h * s))
    fit = max(0.72, fit)
    k = s * fit

    def u(v):
        return max(1, int(round(v * k)))

    def font(pt, bold=False):
        size = max(7, int(round(pt * fit)))
        return ("Microsoft YaHei UI", size, "bold") if bold else ("Microsoft YaHei UI", size)

    W_px, H_px = u(base_w), u(base_h)
    root.geometry("%dx%d" % (W_px, H_px))
    root.resizable(False, False)

    from PIL import Image, ImageDraw, ImageTk

    def _hex(c):
        c = c.lstrip("#")
        return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))

    def make_round_image(w, h, r, top, bottom, outline, outline_w=1.4):
        """Antialiased rounded rectangle as a transparent PhotoImage."""
        scale = 3
        W, H = max(1, w * scale), max(1, h * scale)
        img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        c1, c2 = _hex(top), _hex(bottom)
        grad = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        gd = ImageDraw.Draw(grad)
        for yy in range(H):
            t = yy / max(1, H - 1)
            col = tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(3)) + (255,)
            gd.line((0, yy, W, yy), fill=col)
        mask = Image.new("L", (W, H), 0)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, W - 1, H - 1), radius=r * scale, fill=255)
        img.paste(grad, (0, 0), mask)
        if outline:
            ow = max(1, int(round(outline_w * scale)))
            inset = ow // 2
            ImageDraw.Draw(img).rounded_rectangle(
                (inset, inset, W - 1 - inset, H - 1 - inset), radius=r * scale,
                outline=_hex(outline) + (255,), width=ow)
        return ImageTk.PhotoImage(img.resize((w, h), Image.LANCZOS))

    canvas = tk.Canvas(root, width=W_px, height=H_px, bg=BG, highlightthickness=0, bd=0)
    canvas.pack(fill="both", expand=True)
    _img_refs = []

    def add_card(x, y, w, h, r=16, top=CARD_TOP, bottom=CARD_BOTTOM, outline=OUTLINE):
        img = make_round_image(u(w), u(h), u(r), top, bottom, outline)
        _img_refs.append(img)
        return canvas.create_image(u(x), u(y), anchor="nw", image=img)

    class RoundButtonItem(object):
        """Rounded pill button drawn directly on the main canvas (no opaque widget box)."""

        def __init__(self, x, y, w, h, text, command, fnt, fg, fill, fill_hover, outline, outline_hover):
            self.x, self.y, self.w, self.h = x, y, w, h
            self.text = text
            self.command = command
            self.fnt = fnt
            self.fg = fg
            self.fill = fill
            self.fill_hover = fill_hover
            self.outline = outline
            self.outline_hover = outline_hover
            self.state = "normal"
            self.hover = False
            self.tag = "roundbtn_%d" % id(self)
            self.images = {}
            self._make_images()
            self.img_item = canvas.create_image(x, y, anchor="nw", image=self.images["normal"], tags=(self.tag,))
            self.text_item = canvas.create_text(x + w / 2, y + h / 2 - 1, text=text, font=fnt, fill=fg,
                                                anchor="center", justify="center", width=max(1, w - u(12)), tags=(self.tag,))
            canvas.tag_bind(self.tag, "<Button-1>", self._on_click)
            canvas.tag_bind(self.tag, "<Enter>", self._on_enter)
            canvas.tag_bind(self.tag, "<Leave>", self._on_leave)

        def _make_images(self):
            r = self.h / 2.0
            self.images["normal"] = make_round_image(self.w, self.h, r, self.fill, self.fill, self.outline, 1.3)
            self.images["hover"] = make_round_image(self.w, self.h, r, self.fill_hover, self.fill_hover, self.outline_hover, 1.3)
            self.images["disabled"] = make_round_image(self.w, self.h, r, BTN_DISABLED, BTN_DISABLED, "#3a2f28", 1.3)

        def _redraw(self):
            if self.state != "normal":
                key, fg = "disabled", "#7d7166"
            elif self.hover:
                key, fg = "hover", self.fg
            else:
                key, fg = "normal", self.fg
            canvas.itemconfig(self.img_item, image=self.images[key])
            canvas.itemconfig(self.text_item, fill=fg)

        def _on_click(self, _event):
            if self.state == "normal" and self.command:
                self.command()

        def _on_enter(self, _event):
            self.hover = True
            self._redraw()

        def _on_leave(self, _event):
            self.hover = False
            self._redraw()

        def config(self, **kw):
            changed = False
            if "text" in kw:
                self.text = kw["text"]
                canvas.itemconfig(self.text_item, text=self.text)
            if "command" in kw:
                self.command = kw["command"]
            if "state" in kw:
                self.state = kw["state"]
                self.hover = False
            if "bg" in kw and kw["bg"] != self.fill:
                self.fill = kw["bg"]
                changed = True
            if "activebackground" in kw and kw["activebackground"] != self.fill_hover:
                self.fill_hover = kw["activebackground"]
                changed = True
            if "outline" in kw and kw["outline"] != self.outline:
                self.outline = kw["outline"]
                changed = True
            if "activeoutline" in kw and kw["activeoutline"] != self.outline_hover:
                self.outline_hover = kw["activeoutline"]
                changed = True
            if changed:
                self._make_images()
            self._redraw()

        configure = config

    # ---------------- header ----------------
    emblem_img = None
    try:
        im = Image.open(str(asset_path("han_setup.png"))).convert("RGBA")
        target_px = u(68)
        im = im.resize((target_px, target_px), Image.LANCZOS)
        emblem_img = ImageTk.PhotoImage(im)
    except Exception:
        try:
            emblem_img = tk.PhotoImage(file=str(asset_path("han_setup.png")))
        except Exception:
            emblem_img = None
    if emblem_img is not None:
        try:
            root.iconphoto(True, emblem_img)
        except Exception:
            pass
    try:
        root.iconbitmap(default=str(asset_path("han_setup.ico")))
    except Exception:
        pass
    if emblem_img is not None:
        _img_refs.append(emblem_img)
        canvas.create_image(u(28), u(18), anchor="nw", image=emblem_img)
    canvas.create_text(u(112), u(16), anchor="nw", text="大汉帝国 · 刘彻", font=font(22, True), fill=GOLD)
    canvas.create_text(u(112), u(54), anchor="nw", text="%s  ·  一键安装程序  ·  首选高清字体版  ·  贴图兼容版备用" % APP_VERSION,
                       font=font(11), fill=BEIGE)
    canvas.create_text(u(112), u(79), anchor="nw", text="安装到  Documents\\My Games\\Sid Meier's Civilization 5\\MODS",
                       font=font(9), fill=MUTED)

    ctl = {"variant": "font", "font_ready": False, "reason": "", "font_pkgs": [], "auto_pkgs": [], "manual_pkg": None}
    scan_dir = str(installer_dir())
    try:
        ctl["auto_pkgs"] = scan_font_packages(scan_dir)
    except Exception:
        ctl["auto_pkgs"] = []
    ctl["font_pkgs"] = list(ctl["auto_pkgs"])

    # ---------------- layout metrics (logical 900x720) ----------------
    M = 28
    CW = base_w - 2 * M
    Y_PATHS, H_PATHS = 110, 104
    Y_BANNER, H_BANNER = 224, 136
    Y_PKG, H_PKG = 370, 118
    Y_STATUS = 496
    Y_BTN, H_BTN = 522, 44
    Y_LOG, H_LOG = 578, 122

    # ---------------- paths card ----------------
    add_card(M, Y_PATHS, CW, H_PATHS)

    def browse_dir(var, title):
        cur = var.get().strip().strip('"')
        d = filedialog.askdirectory(title=title, initialdir=cur if Path(cur).is_dir() else None)
        if d:
            var.set(os.path.normpath(d))

    def add_path_row(row_y, label, initial, browse_title):
        canvas.create_text(u(M + 18), u(Y_PATHS + row_y + 8), anchor="nw", text=label, font=font(10, True), fill=GOLD)
        var = tk.StringVar(value=str(initial))
        entry = tk.Entry(root, textvariable=var, font=font(9), bg=CARD2, fg=BEIGE, insertbackground=BEIGE,
                         relief="flat", highlightthickness=1, highlightbackground="#4a3526", highlightcolor=GOLD)
        canvas.create_window(u(M + 18 + 92), u(Y_PATHS + row_y), anchor="nw",
                             width=u(CW - 36 - 92 - 8 - 78 - 10), height=u(32), window=entry)
        btn = RoundButtonItem(u(M + CW - 18 - 78), u(Y_PATHS + row_y + 1), u(78), u(30), "浏览…",
                              lambda: browse_dir(var, browse_title), font(9), BEIGE,
                              BTN_SECONDARY, BTN_SECONDARY_H, "#5a4030", GOLD)
        return var

    game_var = add_path_row(12, "游戏目录", find_game_dir() or "", "选择包含 CivilizationV_DX11.exe 的游戏目录")
    mods_var = add_path_row(52, "MODS 目录", default_mods_dir(), "选择 Documents\\My Games\\Sid Meier's Civilization 5\\MODS")

    # ---------------- detection banner ----------------
    banner_amber_img = make_round_image(u(CW), u(H_BANNER), u(16), CARD_TOP, CARD_BOTTOM, BANNER_AMBER_OUTLINE)
    banner_green_img = make_round_image(u(CW), u(H_BANNER), u(16), CARD_TOP, CARD_BOTTOM, BANNER_GREEN_OUTLINE)
    _img_refs.extend([banner_amber_img, banner_green_img])
    banner_item = canvas.create_image(u(M), u(Y_BANNER), anchor="nw", image=banner_amber_img)
    lab_badge = canvas.create_text(u(M + 18), u(Y_BANNER + 12), anchor="nw", text="", font=font(13, True), fill=GOLD,
                                   width=u(CW - 36), justify="left")
    lab_reason = canvas.create_text(u(M + 18), u(Y_BANNER + 42), anchor="nw", text="", font=font(9), fill=BEIGE,
                                    width=u(CW - 36), justify="left")
    lab_prompt = canvas.create_text(u(M + 18), u(Y_BANNER + 82), anchor="nw", text="", font=font(9), fill=AMBER,
                                    width=u(CW - 36), justify="left")

    # ---------------- font package card ----------------
    add_card(M, Y_PKG, CW, H_PKG)
    canvas.create_text(u(M + 18), u(Y_PKG + 15), anchor="nw", text="字体包（自动检测 / 手动选择）",
                       font=font(10, True), fill=GOLD)
    btn_choose_file = RoundButtonItem(u(M + 232), u(Y_PKG + 12), u(78), u(30), "选择文件…", lambda: None,
                                      font(9), BEIGE, BTN_SECONDARY, BTN_SECONDARY_H, "#5a4030", GOLD)
    btn_choose_dir = RoundButtonItem(u(M + 316), u(Y_PKG + 12), u(96), u(30), "选择文件夹…", lambda: None,
                                     font(9), BEIGE, BTN_SECONDARY, BTN_SECONDARY_H, "#5a4030", GOLD)
    btn_font_pkg = RoundButtonItem(u(M + CW - 18 - 232), u(Y_PKG + 12), u(232), u(30), "安装字体包并启用高清字体版",
                                   lambda: None, font(9, True), "#fff6e0", "#3d6b4a", "#4f8a5f", "#6fa77f", "#9bd0a9")
    lab_pkg = canvas.create_text(u(M + 18), u(Y_PKG + 52), anchor="nw", text="", font=font(9), fill=BEIGE,
                                 width=u(CW - 36), justify="left")

    # ---------------- status / buttons ----------------
    status_var = tk.StringVar(value="")
    status_lbl = canvas.create_text(u(M + 2), u(Y_STATUS), anchor="nw", text="", font=font(9), fill=MUTED)
    buttons = {}

    btn_install = RoundButtonItem(u(M), u(Y_BTN), u(268), u(H_BTN), "安装 / 更新", lambda: None,
                                  font(11, True), "#fff6e0", RED, RED_H, "#d6a85a", "#f0c878")
    btn_backup = RoundButtonItem(u(M + 268 + 12), u(Y_BTN), u(190), u(H_BTN), "安装贴图兼容版（备用）", lambda: None,
                                 font(10), BEIGE, BTN_SECONDARY, BTN_SECONDARY_H, "#5a4030", GOLD)
    btn_open = RoundButtonItem(u(M + 268 + 12 + 190 + 12), u(Y_BTN), u(150), u(H_BTN), "打开 MODS 目录", lambda: None,
                               font(10), BEIGE, BTN_SECONDARY, BTN_SECONDARY_H, "#5a4030", GOLD)
    btn_close = RoundButtonItem(u(M + CW - 84), u(Y_BTN), u(84), u(H_BTN), "关闭", lambda: None,
                                font(10), BEIGE, "#2a1f19", "#3a2920", "#4a3526", GOLD)
    buttons.update({"install": btn_install, "backup": btn_backup, "open": btn_open, "close": btn_close,
                    "font": btn_font_pkg, "choose_file": btn_choose_file, "choose_dir": btn_choose_dir})

    # ---------------- log card ----------------
    add_card(M, Y_LOG, CW, H_LOG)
    logbox = tk.Text(root, height=1, wrap="word", state="disabled", font=font(9), bg="#120d0b", fg="#d8cdb8",
                     insertbackground=BEIGE, relief="flat", padx=u(10), pady=u(8), highlightthickness=0, bd=0)
    canvas.create_window(u(M + 10), u(Y_LOG + 10), anchor="nw", width=u(CW - 20), height=u(H_LOG - 20), window=logbox)

    def refresh_detection(*_):
        game = game_var.get().strip().strip('"')
        ready, reason = detect_font_status(game)
        ctl["font_ready"] = ready
        ctl["variant"] = "font"  # 首选始终为高清字体版
        ctl["reason"] = reason
        before = installed_variant(mods_var.get().strip().strip('"'))
        if ready:
            canvas.itemconfig(lab_badge, text="首选：高清字体版  ·  原版 Label + TwCenMT 高清渲染", fill=GREEN)
            canvas.itemconfig(lab_prompt, text="已检测到可用的预烘焙中文字库，可直接安装首选的高清字体版；事件弹窗使用原生字体渲染，在高分辨率/UI 缩放下保持清晰。", fill=MUTED)
            canvas.itemconfig(banner_item, image=banner_green_img)
        else:
            canvas.itemconfig(lab_badge, text="首选：高清字体版  ·  当前未检测到完整预烘焙中文字库", fill=AMBER)
            canvas.itemconfig(lab_prompt, text="遇到字库问题时：优先推荐先安装字体包（CivVUIScale-CJK / CivV5-Font1x），装好即可正常使用高清字体版；"
                                               "如果暂时无法安装字体包，再使用「贴图兼容版」作为备用（事件弹窗文字改为预烘焙贴图）。", fill=AMBER)
            canvas.itemconfig(banner_item, image=banner_amber_img)
        canvas.itemconfig(lab_reason, text=reason)
        btn_install.config(text="安装 / 更新为高清字体版（首选）")
        pkgs = ctl.get("font_pkgs") or []
        manual = ctl.get("manual_pkg")
        auto = ctl.get("auto_pkgs") or []
        if pkgs:
            names = "、".join(p["name"] for p in pkgs[:4])
            prefix = "已手动选择字体包：" if manual else "检测到同目录字体包："
            extra = ""
            if manual and auto:
                extra = "（同目录另有：%s）" % "、".join(p["name"] for p in auto[:3])
            if ready:
                canvas.itemconfig(lab_pkg, text=prefix + names + extra + "。当前字库已可用，可直接安装首选的高清字体版，也可重新安装字体包。")
                btn_font_pkg.config(text="重新安装字体包", bg=BTN_SECONDARY, activebackground=BTN_SECONDARY_H,
                                    outline="#5a4030", activeoutline=GOLD)
            else:
                canvas.itemconfig(lab_pkg, text="推荐先安装字体包：" + prefix + names + extra + "。安装后即可正常使用首选的高清字体版。")
                btn_font_pkg.config(text="安装字体包并启用高清字体版（推荐）", bg="#3d6b4a", activebackground="#4f8a5f",
                                    outline="#6fa77f", activeoutline="#9bd0a9")
            btn_font_pkg.config(state="normal")
        else:
            extra_hint = "" if ready else "未安装字体包时仍可安装首选的高清字体版，但事件弹窗可能无法正常显示；也可改用备用的贴图兼容版。"
            canvas.itemconfig(lab_pkg, text="未在安装程序同目录发现字体包，可点「选择文件…」或「选择文件夹…」手动指定。支持的字体包来自 CivV2k4kMod 仓库：CivVUIScale-CJK-Setup.exe / CivV5-Font1x-Setup.exe，或对应的 .7z / .zip / 解压文件夹。" + extra_hint)
            btn_font_pkg.config(state="disabled", bg=BTN_SECONDARY, activebackground=BTN_SECONDARY,
                                outline="#5a4030", activeoutline=GOLD)
        if before:
            if before == "font":
                status_var.set("当前已安装：%s · %s（首选高清字体版）" % (APP_VERSION, LABEL[before]))
            else:
                status_var.set("当前已安装：%s · %s（备用贴图版；建议点击安装切换为首选高清字体版）" % (APP_VERSION, LABEL[before]))
        else:
            status_var.set("当前 MODS 目录中尚未安装。")
        canvas.itemconfig(status_lbl, text=status_var.get())

    def ui_log(msg):
        def put():
            logbox.config(state="normal")
            logbox.insert("end", str(msg) + "\n")
            logbox.see("end")
            logbox.config(state="disabled")
        try:
            root.after(0, put)
        except Exception:
            pass

    def set_busy(busy):
        state = "disabled" if busy else "normal"
        for b in buttons.values():
            b.config(state=state)
        if not busy:
            refresh_detection()

    def run_task(task):
        def work():
            try:
                task()
            except Exception as e:
                ui_log("错误：" + str(e))
                root.after(0, lambda m=str(e): messagebox.showerror(TITLE, m))
            finally:
                root.after(0, lambda: set_busy(False))
        set_busy(True)
        threading.Thread(target=work, daemon=True).start()

    def _install_font_then_mod(task_name):
        """Worker: install detected font package, then optionally the font variant."""
        game = game_var.get().strip().strip('"')
        mods = mods_var.get().strip().strip('"')
        pkgs = ctl.get("font_pkgs") or []
        if not pkgs:
            raise RuntimeError("未检测到同目录字体包")
        ui_log("—— 开始安装字体包：%s ——" % pkgs[0]["name"])
        install_font_package(pkgs[0], game, ui_log)
        if task_name == "both":
            ready, reason = detect_font_status(game)
            ui_log("字体包安装后重新检测：" + reason)
            if not ready:
                raise RuntimeError("字体包已安装，但未检测到完整预烘焙中文字库：" + reason)
            res = install_variant("font", mods, ui_log)
            def done():
                messagebox.showinfo(TITLE, "字体包与模组已安装完成：%s · %s\n\n%s\n\n启动 Civilization V，在 MOD 菜单启用「%s」即可。\n旧版本备份：%s"
                                    % (APP_VERSION, res["label"], res["target"], MOD_DISPLAY, res.get("backup") or "无"))
            root.after(0, done)
        else:
            def done():
                messagebox.showinfo(TITLE, "字体包安装完成，已检测到预烘焙中文字库。\n现在点击「安装 / 更新为高清字体版（首选）」即可安装高清字体版。")
            root.after(0, done)

    def do_install_font_pkg():
        game = game_var.get().strip().strip('"')
        pkgs = ctl.get("font_pkgs") or []
        if not pkgs:
            messagebox.showwarning(TITLE, "未检测到同目录字体包。")
            return
        if not (Path(game) / "CivilizationV_DX11.exe").is_file():
            messagebox.showwarning(TITLE, "请先选择正确的游戏目录。")
            return
        ready, _ = detect_font_status(game)
        if ready:
            if not messagebox.askyesno(TITLE, "字体包：%s\n\n当前字库已可用，是否重新安装该字体包？" % pkgs[0]["name"]):
                return
            run_task(lambda: _install_font_then_mod("font_only"))
        else:
            if not messagebox.askyesno(TITLE, "推荐先安装字体包：%s\n\n将安装该字体包，随后自动安装首选的高清字体版模组。\n安装过程可能需要几分钟，继续吗？" % pkgs[0]["name"]):
                return
            run_task(lambda: _install_font_then_mod("both"))

    def _select_manual_font_package(path):
        pkg = describe_font_package(path)
        if not pkg:
            messagebox.showwarning(TITLE, "无法识别为字体包：\n%s\n\n请选择 CivVUIScale-CJK-Setup.exe / CivV5-Font1x-Setup.exe、对应的 .7z / .zip 压缩包，或包含它们的解压文件夹。" % path)
            return
        ctl["manual_pkg"] = pkg
        pkgs = [pkg]
        for p in ctl.get("auto_pkgs") or []:
            if p.get("path") != pkg.get("path"):
                pkgs.append(p)
        ctl["font_pkgs"] = pkgs
        ui_log("已手动选择字体包：" + pkg["desc"])
        refresh_detection()

    def do_choose_font_file():
        p = filedialog.askopenfilename(title="选择字体包（CivVUIScale-CJK / Font1x 的 exe、7z 或 zip）",
                                       filetypes=[("字体包", "*.exe *.7z *.zip"), ("所有文件", "*.*")])
        if p:
            _select_manual_font_package(p)

    def do_choose_font_dir():
        d = filedialog.askdirectory(title="选择解压后的字体包文件夹（如 CivVUIScale-CJK-4K-Share 或 CivV5-Font1x-Share）")
        if d:
            _select_manual_font_package(d)

    def start_install(variant):
        mods = mods_var.get().strip().strip('"')
        ui_log("—— 开始安装 %s · %s ——" % (APP_VERSION, LABEL[variant]))
        def task():
            res = install_variant(variant, mods, ui_log)
            def done():
                messagebox.showinfo(TITLE, "安装完成：%s · %s\n\n%s\n\n启动 Civilization V，在 MOD 菜单启用「%s」即可。\n旧版本备份：%s"
                                    % (APP_VERSION, res["label"], res["target"], MOD_DISPLAY, res.get("backup") or "无"))
            root.after(0, done)
        run_task(task)

    def do_install():
        """首选高清字体版：即使未检测到字库也安装它；缺字库时先推荐字体包，再推荐贴图版备用。"""
        mods = mods_var.get().strip().strip('"')
        if not mods:
            messagebox.showwarning(TITLE, "请先选择 MODS 目录。")
            return
        ready = ctl.get("font_ready")
        pkgs = ctl.get("font_pkgs") or []
        if not ready:
            if pkgs:
                ans = messagebox.askyesnocancel(TITLE,
                    "未检测到完整预烘焙中文字库。\n\n首选是高清字体版，但缺少字库时事件弹窗可能无法正常显示。\n\n"
                    "检测到字体包：%s\n\n"
                    "是：先安装字体包，再安装高清字体版（推荐）\n"
                    "否：跳过字体包，仍直接安装高清字体版\n"
                    "取消：不安装（如只想先正常游玩，可改用「安装贴图兼容版（备用）」）" % pkgs[0]["name"])
                if ans is None:
                    return
                if ans:
                    run_task(lambda: _install_font_then_mod("both"))
                    return
                start_install("font")
                return
            ans = messagebox.askyesnocancel(TITLE,
                "未检测到完整预烘焙中文字库，也没有发现字体包。\n\n"
                "首选是高清字体版，但缺少字库时事件弹窗可能无法正常显示。\n\n"
                "是：仍安装高清字体版（首选）\n"
                "否：安装贴图兼容版（备用）\n"
                "取消：先不安装（可点「选择文件…」/「选择文件夹…」添加字体包）")
            if ans is None:
                return
            start_install("font" if ans else "image")
            return
        if not messagebox.askyesno(TITLE, "将 %s · %s 安装到：\n%s\n\n继续吗？" % (APP_VERSION, LABEL["font"], mods)):
            return
        start_install("font")

    def do_install_backup():
        mods = mods_var.get().strip().strip('"')
        if not mods:
            messagebox.showwarning(TITLE, "请先选择 MODS 目录。")
            return
        ready = ctl.get("font_ready")
        tip = ("当前字库已可用，一般无需使用备用版。" if ready else
               "当前未检测到完整字库；这是备用方案，仍建议优先安装字体包以使用首选的高清字体版。")
        msg = ("将安装：%s · %s（备用变体）\n\n%s\n\n"
               "贴图兼容版不依赖预烘焙中文字库，事件弹窗文字使用预烘焙贴图；高分辨率/UI 缩放下清晰度不如高清字体版。\n\n"
               "安装到：\n%s\n\n继续吗？" % (APP_VERSION, LABEL["image"], tip, mods))
        if messagebox.askyesno(TITLE, msg):
            start_install("image")

    def do_open_mods():
        p = mods_var.get().strip().strip('"')
        try:
            Path(p).mkdir(parents=True, exist_ok=True)
            os.startfile(p)
        except Exception as e:
            messagebox.showwarning(TITLE, str(e))

    # ---------------- wire commands ----------------
    btn_install.config(command=do_install)
    btn_backup.config(command=do_install_backup)
    btn_open.config(command=do_open_mods)
    btn_close.config(command=root.destroy)
    btn_font_pkg.config(command=do_install_font_pkg)
    btn_choose_file.config(command=do_choose_font_file)
    btn_choose_dir.config(command=do_choose_font_dir)

    for var in (game_var, mods_var):
        var.trace_add("write", lambda *_: refresh_detection())
    refresh_detection()
    root.mainloop()


def main():
    ap = argparse.ArgumentParser(add_help=True)
    ap.add_argument("--cli", action="store_true")
    ap.add_argument("--detect-only", action="store_true")
    ap.add_argument("--install", action="store_true")
    ap.add_argument("--uninstall", action="store_true")
    ap.add_argument("--yes", action="store_true")
    ap.add_argument("--game-dir")
    ap.add_argument("--mods-dir")
    ap.add_argument("--force", choices=("font", "image"))
    ap.add_argument("--report")
    ap.add_argument("--scan-dir", help="目录：扫描同目录字体包（默认安装器所在目录）")
    ap.add_argument("--font-package", help="字体包路径（exe/7z/zip/文件夹）")
    ap.add_argument("--auto-font-package", action="store_true", help="安装前自动安装同目录检测到的字体包")
    ap.add_argument("--install-font-package", action="store_true", help="仅安装同目录检测到的字体包")
    a = ap.parse_args()
    if a.cli or a.detect_only or a.report or a.install or a.uninstall or a.install_font_package or a.auto_font_package:
        sys.exit(cli_mode(a))
    try:
        gui()
    except Exception as e:
        try:
            import tkinter.messagebox as mb
            mb.showerror(TITLE, "界面启动失败：%s" % e)
        except Exception:
            pass
        log_line("GUI FAILED: %s" % e)
        sys.exit(1)


if __name__ == "__main__":
    main()
