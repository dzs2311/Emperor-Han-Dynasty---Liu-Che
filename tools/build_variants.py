#!/usr/bin/env python3
"""Build and package the two mutually-exclusive HanEvents font variants.

Default tracked source (大汉帝国 - 刘彻) = 高清字体版:
  original Label/TwCenMT popup, startup glyph-coverage gate, no 957 text DDS.
Backup variant (variants/events_image/UI) = 贴图兼容版:
  image-only popup with UI/Art/Events/HanEvtT_*.dds, no baked-font requirement.

Both variants share the HUD event notice (UI/HanEventNotice.* + UI/Art/Notice/*)
and all gameplay/DB/C++ logic.  This script builds the default font variant,
temporarily overlays the image variant to build its package, then restores the
default source in a finally block.

Usage:
  python tools/build_variants.py --quick    # 只构建并部署默认高清字体版（不打包、不重建安装器）
  python tools/build_variants.py            # build both packages, deploy font variant locally
  python tools/build_variants.py --deploy image
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MOD_NAME = "大汉帝国 - 刘彻"
SRC = ROOT / MOD_NAME
PROJ = SRC / (MOD_NAME + ".civ5proj")
UI = SRC / "UI"
BUILD = ROOT / "Build" / MOD_NAME
PACKAGES = ROOT / "Packages"
IMAGE_OVERLAY = ROOT / "variants" / "events_image" / "UI"
DEFAULT_MSBUILD = r"C:\Windows\Microsoft.NET\Framework\v4.0.30319\MSBuild.exe"
DEFAULT_GAME = r"F:\SteamLibrary\steamapps\common\Sid Meier's Civilization V"
DEFAULT_USER = r"E:\Documents\My Games\Sid Meier's Civilization 5"

LABEL = {"image": "贴图兼容版", "font": "高清字体版"}
README = {
    "image": (
        "大汉帝国 - 刘彻 V11 alpha2 · 事件弹窗贴图兼容版（备用变体）\n"
        "============================================================\n\n"
        "安装器首选「高清字体版」；本包仅在未安装中文字库、或暂时无法安装字体包时作为备用。\n\n"
        "本包事件弹窗的文字（诗名/标题/诗句/出处/选项/提前达成提示）使用预烘焙的透明 DDS 贴图，\n"
        "不依赖任何预烘焙中文字库，适合默认宋体、未安装 UIScale/CivVUIScale-CJK 的玩家。\n\n"
        "特点：\n"
        "  * 不经过 GDI 动态字形，规避默认宋体环境下的事件弹窗字形缓存闪退；\n"
        "  * 字形取自 CivV2k4kMod 同款方正兰亭圆（x1 烘焙字形）；\n"
        "  * 1x 贴图，在高分辨率/UI 缩放环境下弹窗文字会偏糊，追求高清请使用「高清字体版」。\n\n"
        "与「高清字体版」互斥，只安装其中一个即可。\n"
    ),
    "font": (
        "大汉帝国 - 刘彻 V11 alpha2 · 事件弹窗高清字体版（默认）\n"
        "========================================================\n\n"
        "本包事件弹窗使用原版 Label + TwCenMT14/16/20 渲染，高分辨率/UI 缩放由预烘焙 2x 中文字库提供清晰字形。\n\n"
        "【强制前置条件】\n"
        "  必须已安装覆盖完整的预烘焙中文 TwCenMT 字库，例如：\n"
        "    - CivVUIScale-CJK-Setup（UIScale/Fonts/x2 + msimg32.dll 代理），或\n"
        "    - 在游戏 Assets/UI/Fonts/Tw Cent MT 下实际替换为含中文字形的 TwCenMT14/16/20。\n\n"
        "【说明】\n"
        "  本包不含运行时字体门禁，也不回退到 GDI 动态字形。一键安装程序首选安装本高清字体版（即使暂未检测到字库）；\n"
        "  若缺少字库，安装器会优先推荐安装字体包（CivVUIScale-CJK / CivV5-Font1x），\n"
        "  「贴图兼容版」仅作为暂时无法安装字体包时的备用选择。\n\n"
        "本包不包含任何 HanEvtT_*.dds 兜底贴图；没有预烘焙字库的玩家请安装「贴图兼容版」。\n"
        "两个版本互斥，只安装其中一个即可。\n"
    ),
}


def args():
    ap = argparse.ArgumentParser()
    ap.add_argument("--msbuild", default=DEFAULT_MSBUILD)
    ap.add_argument("--game-dir", default=DEFAULT_GAME)
    ap.add_argument("--user-dir", default=DEFAULT_USER)
    ap.add_argument("--deploy", choices=("font", "image", "none"), default="font")
    ap.add_argument("--quick", action="store_true",
                    help="只构建并部署默认高清字体版：跳过贴图变体、zip/civ5mod 打包和安装器重建")
    return ap.parse_args()


def run_build(a, log_name):
    log_dir = ROOT / ".tmp" / "build_variants"
    log_dir.mkdir(parents=True, exist_ok=True)
    cmd = [a.msbuild, str(PROJ), "/nologo", "/t:Package", "/p:Configuration=Default",
           "/p:SafeName=" + MOD_NAME, "/p:Civ5UserPath=" + a.user_dir, "/p:Civ5Path=" + a.game_dir]
    with open(log_dir / log_name, "wb") as f:
        rc = subprocess.call(cmd, stdout=f, stderr=subprocess.STDOUT)
    if rc != 0:
        raise SystemExit("MSBuild failed (%s), see %s" % (rc, log_dir / log_name))
    return rc


def make_zip(variant):
    build = BUILD
    root_name = "大汉帝国 - 刘彻 (v 11-alpha2) " + LABEL[variant]
    out = PACKAGES / (root_name + ".zip")
    tmp = out.with_suffix(".zip.tmp")
    if tmp.exists():
        tmp.unlink()
    files = sorted(p for p in build.rglob("*") if p.is_file())
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED, compresslevel=6, allowZip64=True) as z:
        for p in files:
            z.write(p, root_name + "/" + p.relative_to(build).as_posix())
        z.writestr(root_name + "/版本说明.txt", ("\ufeff" + README[variant]).encode("utf-8"))
    os.replace(tmp, out)
    with zipfile.ZipFile(out) as z:
        bad = z.testzip()
        if bad:
            raise SystemExit("bad zip entry: " + bad)
    print("zip:", out.name, out.stat().st_size, "entries:", len(files) + 1)
    return out


def overlay_image_project(proj_text):
    # remove the font variant's probe entry
    s = re.sub(r'[ \t]*<Content Include="UI\\HanEvtProbe\.lua">.*?</Content>\r?\n', '', proj_text, flags=re.S)
    # add all text textures for the image variant
    images = sorted((IMAGE_OVERLAY / "Art" / "Events").glob("HanEvtT_*.dds"))
    blocks = []
    for p in images:
        rel = "UI\\Art\\Events\\" + p.name
        if ('Include="%s"' % rel) in s:
            continue
        blocks.append('    <Content Include="%s">\n      <SubType>Lua</SubType>\n      <ImportIntoVFS>True</ImportIntoVFS>\n    </Content>\n' % rel)
    if blocks:
        marker = '  </ItemGroup>\n  <Import Project='
        if marker not in s:
            marker = '  </ItemGroup>\r\n  <Import Project='
        if marker in s:
            s = s.replace(marker, "".join(blocks) + marker, 1)
        else:
            # fallback: wrap before Import
            marker = '  <Import Project='
            i = s.index(marker)
            s = s[:i] + "  <ItemGroup>\n" + "".join(blocks) + "  </ItemGroup>\n" + s[i:]
    return s


def package_variant(variant, package_name):
    canonical = PACKAGES / (MOD_NAME + " (v 11).civ5mod")
    if not canonical.exists():
        raise SystemExit("missing ModBuddy package: " + str(canonical))
    dst = PACKAGES / package_name
    shutil.copyfile(canonical, dst)
    canonical.unlink()
    print("civ5mod:", dst.name, dst.stat().st_size)
    return dst


def validate_build(variant):
    lua = (BUILD / "UI" / "HanEvents.lua").read_text(encoding="utf-8", errors="ignore")
    xml = (BUILD / "UI" / "HanEvents.xml").read_text(encoding="utf-8", errors="ignore")
    events_dir = BUILD / "UI" / "Art" / "Events"
    imgs = list(events_dir.glob("HanEvtT_*.dds")) if events_dir.exists() else []
    probe = (BUILD / "UI" / "HanEvtProbe.lua").exists()
    notice = (BUILD / "UI" / "HanEventNotice.xml").exists() and (BUILD / "UI" / "HanEventNotice.lua").exists()
    notice_art = list((BUILD / "UI" / "Art" / "Notice").glob("*.dds")) if (BUILD / "UI" / "Art" / "Notice").exists() else []
    assert notice, "HUD event notice missing in build"
    assert len(notice_art) == 2, [p.name for p in notice_art]
    assert (BUILD / "UI" / "Art" / "Notice" / "HanEventNotice_BambooFrames.dds").is_file()
    assert (BUILD / "UI" / "Art" / "Notice" / "HanEventNotice_Seal.dds").is_file()
    for gone in ("HanEventNotice_PaperSlip.dds", "HanEventNotice_TitleBand.dds", "HanEventNotice_Arrow.dds", "HanEventNotice_Digit0.dds"):
        assert not (BUILD / "UI" / "Art" / "Notice" / gone).exists(), gone
    notice_lua = (BUILD / "UI" / "HanEventNotice.lua").read_text(encoding="utf-8", errors="ignore")
    assert "SetTextureOffsetVal" in notice_lua and "Controls.Scroll:SetSizeVal(FRAME_W, FRAME_H)" in notice_lua
    assert "Controls.Scroll:SetSizeVal(visW" not in notice_lua
    assert "incTurnTimerSemaphore" in notice_lua and "TurnBlock" in notice_lua
    assert "TitleBox" in notice_lua and "SetText" in notice_lua and "EventTitle" in notice_lua
    assert "CycleStyle" not in notice_lua and "TitleBand" not in notice_lua and "HanEventNotice_Digit" not in notice_lua
    assert "CountText:SetText" in notice_lua and "MeasureTitleWidth" in notice_lua and "Seal:SetOffsetVal" in notice_lua
    notice_xml = (BUILD / "UI" / "HanEventNotice.xml").read_text(encoding="utf-8", errors="ignore")
    assert "Grid9FrameBlack" not in notice_xml and 'ID="PaperSlip"' not in notice_xml
    assert "CountBacking" not in notice_xml and "Arrow" not in notice_xml
    assert 'ID="CountTens"' not in notice_xml and 'ID="CountOnes"' not in notice_xml
    assert 'ID="TitleA"' in notice_xml and 'ID="TitleEN"' in notice_xml
    assert 'ID="TitleB"' not in notice_xml and 'ID="TitleC"' not in notice_xml and 'ID="TitleBand"' not in notice_xml
    assert 'ID="Seal"' in notice_xml and 'ID="CountText"' in notice_xml and 'Size="24,24"' in notice_xml
    assert not (BUILD / "Assets").exists(), "no baked font files may be bundled in either variant"
    if variant == "image":
        assert not probe, "image variant must not carry probe"
        assert len(imgs) == 957, len(imgs)
        assert "<Label" not in xml, "image variant still has Label"
        assert "HanEvtT_" in lua and "SetTexture" in lua
        theme = (BUILD / "UI" / "HanEventNoticeTheme.lua").read_text(encoding="utf-8", errors="ignore")
        assert 'name = "moonwhite"' in theme, "backup variant HUD notice must match the default (moon-white)"
        assert "contentWidths" in theme and "digitCxs" in theme and "titleCx = 127.0" in theme
        expected_w = 247
    else:
        assert not imgs, "font variant must not carry text images"
        assert probe, "font variant probe missing"
        assert "Label" in xml and "TwCenMT16" in xml
        assert "g_FontGate" not in lua and "EventPopup font-gate" not in lua
        theme = (BUILD / "UI" / "HanEventNoticeTheme.lua").read_text(encoding="utf-8", errors="ignore")
        assert 'name = "moonwhite"' in theme, "default variant must use the moon-white bamboo theme"
        assert "contentWidths" in theme and "digitCxs" in theme and "titleCx = 127.0" in theme
        expected_w = 247
    import struct
    raw_dds = (BUILD / "UI" / "Art" / "Notice" / "HanEventNotice_BambooFrames.dds").read_bytes()[:20]
    hh, ww = struct.unpack_from("<II", raw_dds, 12)
    assert ww == expected_w * 16 and hh == 80, ("atlas size", ww, hh)
    print("validated", variant, "images", len(imgs), "probe", probe, "notice", notice, "notice art", len(notice_art))


def deploy(build_dir, a):
    inst = Path(a.user_dir) / "MODS" / (MOD_NAME + " (v 11)")
    try:
        out = subprocess.check_output(["tasklist", "/FI", "IMAGENAME eq CivilizationV_DX11.exe"], text=True, errors="ignore")
        if "CivilizationV_DX11.exe" in out:
            raise SystemExit("Civ5 is running; not deploying. Close it and rerun, or use --deploy none.")
    except SystemExit:
        raise
    except Exception:
        pass
    if inst.exists():
        shutil.rmtree(inst)
    shutil.copytree(build_dir, inst)
    print("deployed to", inst)


def main():
    a = args()
    theme_dst = UI / "HanEventNoticeTheme.lua"
    atlas_dst = UI / "Art" / "Notice" / "HanEventNotice_BambooFrames.dds"
    saved = {p: p.read_bytes() for p in (UI / "HanEvents.lua", UI / "HanEvents.xml", PROJ, theme_dst, atlas_dst)}
    probe_dst = UI / "HanEvtProbe.lua"
    saved_probe = probe_dst.read_bytes() if probe_dst.exists() else None
    try:
        # ---- default: high-res font variant (tracked source already font) ----
        assert saved_probe is not None, "default source must contain UI/HanEvtProbe.lua"
        run_build(a, "font.log")
        validate_build("font")
        if a.quick:
            # 快速迭代：只部署默认高清字体版，不生成 zip / civ5mod，也不重建安装器。
            canonical = PACKAGES / (MOD_NAME + " (v 11).civ5mod")
            if canonical.exists():
                canonical.unlink()
            if a.deploy == "font":
                deploy(BUILD, a)
            print("QUICK: built + deployed default high-res font variant only (packages/installer untouched)")
            return
        font_zip = make_zip("font")
        font_pkg = package_variant("font", MOD_NAME + " (v 11) 高清字体版.civ5mod")
        if a.deploy == "font":
            deploy(BUILD, a)

        # ---- backup: image variant overlay ----
        for name in ("HanEvents.lua", "HanEvents.xml"):
            shutil.copyfile(IMAGE_OVERLAY / name, UI / name)
        img_src = IMAGE_OVERLAY / "Art" / "Events"
        img_dst = UI / "Art" / "Events"
        img_dst.mkdir(parents=True, exist_ok=True)
        for p in sorted(img_src.glob("HanEvtT_*.dds")):
            shutil.copyfile(p, img_dst / p.name)
        if probe_dst.exists():
            probe_dst.unlink()
        proj_text = saved[PROJ].decode("utf-8-sig")
        new_proj = overlay_image_project(proj_text)
        with open(PROJ, "w", encoding="utf-8-sig", newline="") as f:
            f.write(new_proj)
        run_build(a, "image.log")
        validate_build("image")
        image_zip = make_zip("image")
        image_pkg = package_variant("image", MOD_NAME + " (v 11) 贴图兼容版.civ5mod")
        if a.deploy == "image":
            deploy(BUILD, a)

        for old_name in (MOD_NAME + " (v 11-alpha1).zip", MOD_NAME + " (v 11-alpha1).civ5mod",
                         MOD_NAME + " (v 11-alpha1) 高清字体版.zip", MOD_NAME + " (v 11-alpha1) 贴图兼容版.zip"):
            old_zip = PACKAGES / old_name
            if old_zip.exists():
                old_zip.unlink()
        print("DONE")
        print(" font :", font_pkg.name, "|", font_zip.name)
        print(" image:", image_pkg.name, "|", image_zip.name)
    finally:
        for p, data in saved.items():
            p.write_bytes(data)
        if saved_probe is None:
            if probe_dst.exists():
                probe_dst.unlink()
        else:
            probe_dst.write_bytes(saved_probe)
        # remove the temporarily overlaid image-variant textures from default source
        for p in (UI / "Art" / "Events").glob("HanEvtT_*.dds"):
            try:
                p.unlink()
            except OSError:
                pass


if __name__ == "__main__":
    main()
