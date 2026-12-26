#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""大汉帝国 · 刘彻 V11 一键安装程序（自动选择 高清字体版 / 贴图兼容版）.

图形界面：直接运行。
命令行（自动化/测试）：
  han_installer.py --cli --detect-only --report out.json
  han_installer.py --cli --install --mods-dir D:\\tmp\\MODS --yes --report out.json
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
TITLE = "大汉帝国 · 刘彻 V11 安装程序"
MOD_FOLDER = "大汉帝国 - 刘彻 (v 11)"
MOD_DISPLAY = "大汉帝国 - 刘彻"
LABEL = {"font": "高清字体版", "image": "贴图兼容版"}
PAYLOAD_COMMON = "payload_common.zip"
PAYLOAD_VARIANT = {"font": "payload_font_overlay.zip", "image": "payload_image_overlay.zip"}
LOCAL_DIR = Path(os.environ.get("LOCALAPPDATA") or os.environ.get("TEMP") or ".") / APP_NAME
LOG_PATH = LOCAL_DIR / "install.log"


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
        # CSIDL_PERSONAL = 5
        if ctypes.windll.shell32.SHGetFolderPathW(None, 5, None, 0, buf) == 0 and buf.value:
            return Path(buf.value)
    except Exception:
        pass
    return Path.home() / "Documents"


def default_mods_dir():
    return find_documents_dir() / "My Games" / "Sid Meier's Civilization 5" / "MODS"


def find_game_dir():
    """Registry last-known path, then common Steam locations; user can browse."""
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


def detect_variant(game_dir):
    """Return (variant, reason). Fail-safe: anything uncertain -> image."""
    if not game_dir or not (Path(game_dir) / "CivilizationV_DX11.exe").is_file():
        return "image", "未定位到 Civilization V 游戏目录，无法确认预烘焙字库，改用贴图兼容版。"
    try:
        probe = load_probe()
    except Exception as e:
        return "image", "字形探针读取失败（%s），改用贴图兼容版。" % e
    gd = Path(game_dir)
    reasons = []
    txt_dir = gd / "UIScale" / "Fonts" / "x2" / "Assets" / "UI" / "Fonts" / "Tw Cent MT"
    ok, reason = check_font_dir(txt_dir, probe, True, gd)
    if ok:
        return "font", ("已检测到完整预烘焙中文字库（UIScale 2x）：%s。将安装高清字体版，高分辨率/UI 缩放下保持原生清晰。" % reason)
    reasons.append("UIScale：" + reason)
    phys_dir = gd / "Assets" / "UI" / "Fonts" / "Tw Cent MT"
    ok, reason = check_font_dir(phys_dir, probe, False, gd)
    if ok:
        return "font", ("已检测到游戏实体目录中的完整预烘焙中文字库：%s。将安装高清字体版。" % reason)
    reasons.append("游戏本体：" + reason)
    return "image", ("未检测到完整预烘焙中文字库（%s）。高清字体版依赖 CivVUIScale-CJK 等预烘焙中文字库，"
                     "本机将安装贴图兼容版；如果之后安装了中文字库，重新运行本安装器即可切换高清字体版。" % "；".join(reasons))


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
        flags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        out = subprocess.check_output(["tasklist", "/FI", "IMAGENAME eq CivilizationV_DX11.exe"],
                                      creationflags=flags).decode("mbcs", "ignore")
        return "CivilizationV_DX11.exe" in out
    except Exception:
        return False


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
    log("开始安装：%s" % LABEL[variant])
    log("目标目录：%s" % target)
    try:
        for zname in (PAYLOAD_COMMON, PAYLOAD_VARIANT[variant]):
            log("解压 " + zname + " ...")
            with zipfile.ZipFile(resource_path(zname)) as z:
                z.extractall(str(tmp))
        if not (tmp / "UI" / "HanEvents.lua").is_file():
            raise RuntimeError("安装载荷不完整")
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
        log("安装完成：" + LABEL[variant])
        log_line("INSTALL OK variant=%s target=%s" % (variant, target))
        return {"variant": variant, "label": LABEL[variant], "target": str(target),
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


def cli_mode(a):
    game_dir = a.game_dir or find_game_dir()
    mods_dir = a.mods_dir or str(default_mods_dir())
    variant, reason = detect_variant(game_dir)
    if a.force:
        variant = a.force
    report = {"game_dir": game_dir, "mods_dir": mods_dir, "detected_variant": detect_variant(game_dir)[0],
              "variant": variant, "reason": reason, "installed_before": installed_variant(mods_dir)}
    lines = []
    def log(msg):
        lines.append(str(msg))
        try:
            print(msg, flush=True)
        except Exception:
            pass
    log("游戏目录：" + str(game_dir))
    log("MODS 目录：" + str(mods_dir))
    log("检测结果：" + reason)
    log("当前已安装：" + str(report["installed_before"]))
    log("将安装：" + LABEL[variant])
    try:
        if a.uninstall:
            if a.yes or (a.install and a.yes):
                uninstall_mod(mods_dir, log)
                report["action"] = "uninstall"
            else:
                raise RuntimeError("卸载需要 --yes")
        elif a.install:
            if not a.yes:
                raise RuntimeError("命令行安装需要 --yes")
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


# ---------------------------------------------------------------------------------------------
# GUI
# ---------------------------------------------------------------------------------------------
def gui():
    import tkinter as tk
    from tkinter import filedialog, messagebox

    try:
        ctypes.windll.shcore.SetProcessDpiAwareness(1)
    except Exception:
        pass

    BG = "#17110f"
    CARD = "#241a15"
    CARD2 = "#2d2019"
    GOLD = "#e6b85c"
    BEIGE = "#f0e6d2"
    MUTED = "#b8a996"
    RED = "#8f2c23"
    RED_H = "#b33a2e"
    GREEN = "#7fd19a"
    AMBER = "#f0b45c"

    root = tk.Tk()
    root.title(TITLE)
    root.configure(bg=BG)
    root.geometry("820x650")
    root.minsize(760, 620)
    try:
        root.tk.call("tk", "scaling", 1.2)
    except Exception:
        pass

    emblem_png = asset_path("han_setup.png")
    emblem_img = None
    try:
        emblem_img = tk.PhotoImage(file=str(emblem_png))
        root.iconphoto(True, emblem_img)
    except Exception:
        pass
    try:
        root.iconbitmap(default=str(asset_path("han_setup.ico")))
    except Exception:
        pass

    # ---------------- header ----------------
    header = tk.Frame(root, bg=BG)
    header.pack(fill="x", padx=24, pady=(18, 8))
    if emblem_img is not None:
        try:
            small = emblem_img.subsample(2, 2)
        except Exception:
            small = emblem_img
        lbl_icon = tk.Label(header, image=small, bg=BG, bd=0)
        lbl_icon.image = small
        lbl_icon.pack(side="left", padx=(0, 16))
    htext = tk.Frame(header, bg=BG)
    htext.pack(side="left", fill="x", expand=True)
    tk.Label(htext, text="大汉帝国 · 刘彻", font=("Microsoft YaHei UI", 22, "bold"),
             fg=GOLD, bg=BG, anchor="w").pack(fill="x")
    tk.Label(htext, text="V11 一键安装程序  ·  高清字体版 / 贴图兼容版 自动选择", font=("Microsoft YaHei UI", 11),
             fg=BEIGE, bg=BG, anchor="w").pack(fill="x", pady=(4, 0))
    tk.Label(htext, text="安装到  Documents\\My Games\\Sid Meier's Civilization 5\\MODS", font=("Microsoft YaHei UI", 9),
             fg=MUTED, bg=BG, anchor="w").pack(fill="x", pady=(4, 0))

    body = tk.Frame(root, bg=BG)
    body.pack(fill="both", expand=True, padx=24, pady=(4, 12))

    # ---------------- paths ----------------
    paths_card = tk.Frame(body, bg=CARD, highlightbackground="#3a2a20", highlightthickness=1)
    paths_card.pack(fill="x")
    ctl = {}

    def add_path_row(row, label, initial, browse_title, browse_cmd):
        tk.Label(paths_card, text=label, font=("Microsoft YaHei UI", 10, "bold"), fg=GOLD, bg=CARD,
                 width=10, anchor="w").grid(row=row, column=0, sticky="w", padx=(14, 6), pady=6)
        var = tk.StringVar(value=str(initial))
        entry = tk.Entry(paths_card, textvariable=var, font=("Microsoft YaHei UI", 9), bg=CARD2, fg=BEIGE,
                         insertbackground=BEIGE, relief="flat", highlightthickness=1, highlightbackground="#4a3526",
                         highlightcolor=GOLD)
        entry.grid(row=row, column=1, sticky="ew", padx=6, pady=6, ipady=4)
        btn = tk.Button(paths_card, text="浏览…", font=("Microsoft YaHei UI", 9), fg=BEIGE, bg="#3a2920",
                        activebackground="#4a3526", activeforeground=BEIGE, relief="flat", padx=10,
                        command=lambda: browse_cmd(var, browse_title))
        btn.grid(row=row, column=2, padx=(6, 12), pady=6)
        return var
    paths_card.columnconfigure(1, weight=1)

    def browse_dir(var, title):
        d = filedialog.askdirectory(title=title, initialdir=var.get() if Path(var.get()).is_dir() else None)
        if d:
            var.set(os.path.normpath(d))

    game_var = add_path_row(0, "游戏目录", find_game_dir() or "", "选择包含 CivilizationV_DX11.exe 的游戏目录", browse_dir)
    mods_var = add_path_row(1, "MODS 目录", default_mods_dir(), "选择 Documents\\My Games\\Sid Meier's Civilization 5\\MODS", browse_dir)

    # ---------------- detection banner ----------------
    banner = tk.Frame(body, bg=CARD, highlightbackground="#3a2a20", highlightthickness=1)
    banner.pack(fill="x", pady=(12, 0))
    lab_badge = tk.Label(banner, text="", font=("Microsoft YaHei UI", 13, "bold"), fg=GOLD,
                         bg=CARD, anchor="w", justify="left")
    lab_badge.pack(fill="x", padx=14, pady=(12, 2))
    lab_reason = tk.Label(banner, text="", font=("Microsoft YaHei UI", 9), fg=BEIGE, bg=CARD,
                          anchor="w", justify="left", wraplength=740)
    lab_reason.pack(fill="x", padx=14, pady=(0, 6))
    lab_prompt = tk.Label(banner, text="", font=("Microsoft YaHei UI", 9), fg=AMBER, bg=CARD,
                          anchor="w", justify="left", wraplength=740)
    lab_prompt.pack(fill="x", padx=14, pady=(0, 12))
    ctl["variant"] = None

    # ---------------- buttons ----------------
    btnrow = tk.Frame(body, bg=BG)
    btnrow.pack(fill="x", pady=(14, 8))
    status_var = tk.StringVar(value="")

    def refresh_detection(*_):
        variant, reason = detect_variant(game_var.get().strip().strip('"'))
        ctl["variant"] = variant
        ctl["reason"] = reason
        before = installed_variant(mods_var.get().strip().strip('"'))
        if variant == "font":
            lab_badge.config(text="将安装：高清字体版  ·  原版 Label + TwCenMT 高清渲染", fg=GREEN)
            lab_prompt.config(text="已检测到可用的预烘焙中文字库，事件弹窗将使用原生字体渲染，在高分辨率/UI 缩放下保持清晰。", fg=MUTED)
        else:
            lab_badge.config(text="将安装：贴图兼容版  ·  预烘焙文字贴图，免字库", fg=AMBER)
            lab_prompt.config(text="提示：高清字体版需要电脑上已安装 CivVUIScale-CJK 等预烘焙中文字库。本机未检测到完整字库，"
                                    "将安装不依赖字库的贴图兼容版；如果稍后安装了中文字库，重新运行本安装器即可切换为高清字体版。",
                               fg=AMBER)
        lab_reason.config(text=reason)
        btn_install.config(text="安装 / 更新为" + LABEL[variant])
        if before:
            status_var.set("当前已安装：" + LABEL[before] + ("（已是最新推荐版本）" if before == variant else "（点击安装可切换为" + LABEL[variant] + "）"))
        else:
            status_var.set("当前 MODS 目录中尚未安装。")

    def browse_game():
        browse_dir(game_var, "选择包含 CivilizationV_DX11.exe 的游戏目录")
    def browse_mods():
        browse_dir(mods_var, "选择 Documents\\My Games\\Sid Meier's Civilization 5\\MODS")

    # override browse buttons for proper initial dir; recreate not needed: commands in entries call generic browse_dir
    status_lbl = tk.Label(body, textvariable=status_var, font=("Microsoft YaHei UI", 9), fg=MUTED, bg=BG, anchor="w")
    status_lbl.pack(fill="x")

    # ---------------- log ----------------
    log_card = tk.Frame(body, bg=CARD, highlightbackground="#3a2a20", highlightthickness=1)
    log_card.pack(fill="both", expand=True, pady=(8, 0))
    logbox = tk.Text(log_card, height=9, wrap="word", state="disabled", font=("Microsoft YaHei UI", 9),
                     bg="#120d0b", fg="#d8cdb8", insertbackground=BEIGE, relief="flat", padx=10, pady=8)
    logbox.pack(fill="both", expand=True, padx=1, pady=1)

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

    buttons = {}
    def set_busy(busy):
        state = "disabled" if busy else "normal"
        for b in buttons.values():
            b.config(state=state)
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

    def do_install():
        variant = ctl.get("variant") or "image"
        mods = mods_var.get().strip().strip('"')
        if not mods:
            messagebox.showwarning(TITLE, "请先选择 MODS 目录。")
            return
        if not messagebox.askyesno(TITLE, "将 %s 安装到：\n%s\n\n继续吗？" % (LABEL[variant], mods)):
            return
        ui_log("—— 开始安装 %s ——" % LABEL[variant])
        def task():
            res = install_variant(variant, mods, ui_log)
            def done():
                refresh_detection()
                messagebox.showinfo(TITLE, "安装完成：%s\n\n%s\n\n启动 Civilization V，在 MOD 菜单启用「%s」即可。\n旧版本备份：%s"
                                    % (res["label"], res["target"], MOD_DISPLAY, res.get("backup") or "无"))
            root.after(0, done)
        run_task(task)

    def do_open_mods():
        p = mods_var.get().strip().strip('"')
        try:
            Path(p).mkdir(parents=True, exist_ok=True)
            os.startfile(p)
        except Exception as e:
            messagebox.showwarning(TITLE, str(e))

    btn_install = tk.Button(btnrow, text="安装 / 更新", font=("Microsoft YaHei UI", 11, "bold"), fg="#fff6e0",
                            bg=RED, activebackground=RED_H, activeforeground="#fff6e0", relief="flat",
                            padx=22, pady=8, cursor="hand2", command=do_install)
    btn_install.pack(side="left")
    btn_open = tk.Button(btnrow, text="打开 MODS 目录", font=("Microsoft YaHei UI", 10), fg=BEIGE, bg="#3a2920",
                         activebackground="#4a3526", activeforeground=BEIGE, relief="flat", padx=14, pady=8,
                         cursor="hand2", command=do_open_mods)
    btn_open.pack(side="left", padx=(10, 0))
    btn_close = tk.Button(btnrow, text="关闭", font=("Microsoft YaHei UI", 10), fg=BEIGE, bg="#2a1f19",
                          activebackground="#3a2920", activeforeground=BEIGE, relief="flat", padx=16, pady=8,
                          cursor="hand2", command=root.destroy)
    btn_close.pack(side="right")
    buttons.update({"install": btn_install, "open": btn_open, "close": btn_close})

    # make path entries trigger redetection
    for var in (game_var, mods_var):
        var.trace_add("write", lambda *_: refresh_detection())
    # add quick browse buttons are already per-row; generic browse works for both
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
    a = ap.parse_args()
    if a.cli or a.detect_only or a.report or a.install or a.uninstall:
        sys.exit(cli_mode(a))
    try:
        gui()
    except Exception as e:
        messagebox = None
        try:
            import tkinter.messagebox as mb
            mb.showerror(TITLE, "界面启动失败：%s" % e)
        except Exception:
            pass
        log_line("GUI FAILED: %s" % e)
        sys.exit(1)


if __name__ == "__main__":
    main()
