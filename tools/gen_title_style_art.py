#!/usr/bin/env python3
"""Generate the art used by the three event-title style candidates (A/B/C).

  HanEventNotice_TitleBand.dds  142x34 aged paper strip behind style B text
  HanEventNotice_Seal.dds       18x18  small cinnabar/gold seal for style A

Both from Seedream 5.5 (doubao-seedream-5-5-261028), black backdrop removed.
Also renders a local preview sheet A/B/C on the integrated moon-white bamboo
frame (design review only; in-game titles remain Label text).

Run: python tools/gen_title_style_art.py
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
MOD = os.path.join(ROOT, "大汉帝国 - 刘彻")
OUT = os.path.join(MOD, "UI", "Art", "Notice")
BAND_SRC = os.path.join(HERE, "han_event_notice_titleband.png")
SEAL_SRC = os.path.join(HERE, "han_event_notice_seal.png")
CJK_TOOLS = r"D:\Civ5Projects\CivV2k4kMod\tools"
GLYPH_DIR = r"D:\Civ5Projects\CivV2k4kMod\release\cjkfont_x1\Assets\UI\Fonts\Tw Cent MT"
BAND_SIZE = (142, 34)
sys.path.insert(0, HERE)
sys.path.insert(0, CJK_TOOLS)

import cjkfont as cjk  # noqa: E402
from gen_han_popup_images import write_dds_rgba, load_atlas, render_text  # noqa: E402


def cutout(path, bbox, target):
    im = Image.open(path).convert("RGB").crop(bbox)
    a = np.array(im, dtype=np.float32)
    lum = a.max(axis=2)
    alpha = np.clip((lum - 10.0) / 32.0, 0.0, 1.0)
    rgba = np.dstack([a, alpha * 255.0])
    src = Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")
    return src.resize(target, Image.LANCZOS)


def read_rgba(path):
    raw = open(path, "rb").read()
    h = int.from_bytes(raw[12:16], "little")
    w = int.from_bytes(raw[16:20], "little")
    arr = np.frombuffer(raw, np.uint8, offset=128).reshape(h, w, 4)
    return Image.fromarray(arr[..., [2, 1, 0, 3]], "RGBA")


def main():
    os.makedirs(OUT, exist_ok=True)
    band = cutout(BAND_SRC, (312, 350, 2792, 996), BAND_SIZE)
    seal = cutout(SEAL_SRC, (290, 330, 1692, 1722), (18, 18))
    write_dds_rgba(os.path.join(OUT, "HanEventNotice_TitleBand.dds"), np.array(band))
    write_dds_rgba(os.path.join(OUT, "HanEventNotice_Seal.dds"), np.array(seal))
    print("wrote HanEventNotice_TitleBand.dds %dx%d, HanEventNotice_Seal.dds 18x18" % BAND_SIZE)

    # ---- preview sheet A/B/C on the moon-white integrated bamboo frame ----
    theme_path = os.path.join(MOD, "UI", "HanEventNoticeTheme.lua")
    txt = open(theme_path, encoding="utf-8").read()
    import re
    fw = int(re.search(r"frameW = (\d+)", txt).group(1))
    fh = int(re.search(r"frameH = (\d+)", txt).group(1))
    tcx = int(re.search(r"titleCx = (\d+)", txt).group(1))
    tcy = int(re.search(r"titleCy = (\d+)", txt).group(1))
    raw = open(os.path.join(OUT, "HanEventNotice_BambooFrames.dds"), "rb").read()
    w = int.from_bytes(raw[16:20], "little")
    h = int.from_bytes(raw[12:16], "little")
    atlas = np.frombuffer(raw, np.uint8, offset=128).reshape(h, w, 4)
    frame = Image.fromarray(atlas[:, (w // fw - 1) * fw:(w // fw) * fw, [2, 1, 0, 3]], "RGBA")
    digit1 = read_rgba(os.path.join(OUT, "HanEventNotice_Digit1.dds"))
    a24 = load_atlas(cjk, GLYPH_DIR, "TwCenMT24")

    def text_img(atlas_, text, cw, ch, top, color, shadow):
        return Image.fromarray(render_text(atlas_, text, cw, ch, top, color, 255, shadow), "RGBA")

    W, H = 300, 330
    sheet = Image.new("RGBA", (W, H), (18, 22, 20, 255))
    d = ImageDraw.Draw(sheet)
    try:
        lf = ImageFont.truetype(r"C:\Windows\Fonts\msyh.ttc", 14)
    except Exception:
        lf = ImageFont.load_default()
    rows = [("A 淡墨大字 + 小朱印", "A"), ("B 题签纸带 + 墨字", "B"), ("C 烫金浮雕字", "C")]
    for row, (label, key) in enumerate(rows):
        x0, y0 = 24, 26 + row * 104
        d.text((12, y0 - 20), label, font=lf, fill=(220, 205, 170, 255))
        sheet.alpha_composite(frame, (x0, y0))
        sheet.alpha_composite(digit1, (x0 + 223, y0 + 33))
        if key == "A":
            timg = text_img(a24, "汗血马入汉", 140, 28, 1, (58, 36, 20), 130)
            sheet.alpha_composite(timg, (x0 + 35, y0 + 23))
            sheet.alpha_composite(seal, (x0 + tcx + 47, y0 + tcy - 8))
        elif key == "B":
            sheet.alpha_composite(band, (x0 + tcx - 71, y0 + tcy - 17))
            timg = text_img(a24, "汗血马入汉", 140, 28, 1, (48, 28, 12), 110)
            sheet.alpha_composite(timg, (x0 + tcx - 70, y0 + tcy - 14))
        else:
            timg = text_img(a24, "汗血马入汉", 140, 28, 1, (255, 232, 170), 190)
            sheet.alpha_composite(timg, (x0 + tcx - 70, y0 + tcy - 14))
    out = os.path.join(os.path.dirname(os.path.dirname(ROOT)), "Archive", "闪退", "_diag", "title_style_abc_preview.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.convert("RGB").resize((W * 2, H * 2), Image.LANCZOS).save(out)
    print("preview:", out)


if __name__ == "__main__":
    main()
