#!/usr/bin/env python3
"""Generate the art used by the three event-title style candidates.

  HanEventNotice_TitleBand.dds  86x22  aged paper strip behind style B text
  HanEventNotice_Seal.dds       18x18  small cinnabar/gold seal for style A

Both from Seedream 5.5 (doubao-seedream-5-5-261028), black backdrop removed.
Also renders a local preview sheet for styles A/B/C over the Seedream bamboo
frame (for design review only; the in-game titles are still Label text).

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
    band = cutout(BAND_SRC, (312, 350, 2792, 996), (86, 22))
    seal = cutout(SEAL_SRC, (290, 330, 1692, 1722), (18, 18))
    write_dds_rgba(os.path.join(OUT, "HanEventNotice_TitleBand.dds"), np.array(band))
    write_dds_rgba(os.path.join(OUT, "HanEventNotice_Seal.dds"), np.array(seal))
    print("wrote HanEventNotice_TitleBand.dds 86x22, HanEventNotice_Seal.dds 18x18")

    # ---- preview sheet A/B/C ----
    raw = open(os.path.join(OUT, "HanEventNotice_BambooFrames.dds"), "rb").read()
    w = int.from_bytes(raw[16:20], "little")
    h = int.from_bytes(raw[12:16], "little")
    atlas = np.frombuffer(raw, np.uint8, offset=128).reshape(h, w, 4)
    frame = Image.fromarray(atlas[:, 25 * 137:26 * 137, [2, 1, 0, 3]], "RGBA")
    slip = read_rgba(os.path.join(OUT, "HanEventNotice_PaperSlip.dds"))
    digit1 = read_rgba(os.path.join(OUT, "HanEventNotice_Digit1.dds"))
    a16 = load_atlas(cjk, GLYPH_DIR, "TwCenMT16")
    a20 = load_atlas(cjk, GLYPH_DIR, "TwCenMT20")

    def text_img(atlas, text, cw, ch, top, color, shadow):
        arr = render_text(atlas, text, cw, ch, top, color, 255, shadow)
        return Image.fromarray(arr, "RGBA")

    W, H = 280, 330
    sheet = Image.new("RGBA", (W, H), (18, 22, 20, 255))
    d = ImageDraw.Draw(sheet)
    try:
        lf = ImageFont.truetype(r"C:\Windows\Fonts\msyh.ttc", 14)
    except Exception:
        lf = ImageFont.load_default()
    rows = [
        ("A 淡墨小字 + 小朱印", "A"),
        ("B 题签纸带 + 墨字", "B"),
        ("C 烫金浮雕字", "C"),
    ]
    for row, (label, key) in enumerate(rows):
        x0, y0 = 34, 22 + row * 104
        d.text((12, y0 - 18), label, font=lf, fill=(220, 205, 170, 255))
        sheet.alpha_composite(frame, (x0 + 3, y0 + 4))
        # 右侧红绳纸签 + 数字 1（与实机布局一致：NoticeRoot 130,31 / 数字 167,34）
        sheet.alpha_composite(slip, (x0 + 130, y0 + 31))
        sheet.alpha_composite(digit1, (x0 + 167, y0 + 34))
        if key == "A":
            timg = text_img(a16, "汗血马入汉", 100, 22, 1, (58, 36, 20), 130)
            sheet.alpha_composite(timg, (x0 + 30, y0 + 31))
            sheet.alpha_composite(seal, (x0 + 122, y0 + 37))
        elif key == "B":
            sheet.alpha_composite(band, (x0 + 43, y0 + 34))
            timg = text_img(a16, "汗血马入汉", 82, 22, 1, (48, 28, 12), 110)
            sheet.alpha_composite(timg, (x0 + 45, y0 + 34))
        else:
            timg = text_img(a20, "汗血马入汉", 108, 26, 1, (255, 232, 170), 190)
            sheet.alpha_composite(timg, (x0 + 32, y0 + 32))
    out = os.path.join(os.path.dirname(os.path.dirname(ROOT)), "Archive", "闪退", "_diag", "title_style_abc_preview.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.convert("RGB").resize((W * 2, H * 2), Image.LANCZOS).save(out)
    print("preview:", out)


if __name__ == "__main__":
    main()
