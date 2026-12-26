#!/usr/bin/env python3
"""Generate the bamboo-slip HUD event notice image set (pure images, no text).

Assets (UI/Art/Notice):
  HanEventNotice_BambooRolled.dds      44x44  rolled bamboo bundle (collapsed icon)
  HanEventNotice_BambooRolledHot.dds   44x44  brighter hover variant
  HanEventNotice_BambooSlat1..5.dds    20x64  five slices of the unrolled bamboo mat
  HanEventNotice_Arrow.dds             16x24  golden chevron (click hint)

The rolled bundle and unrolled mat come from ComfyUI/Qwen-Image 2.1 artwork
(tools/han_event_notice_bamboo_rolled.png / _mat.png); black backdrop removed,
then cut into five equal slices so the pieces can slide out one by one and
reassemble into the complete mat.

Run: python tools/gen_bamboo_notice_art.py
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
MOD = os.path.join(ROOT, "大汉帝国 - 刘彻")
OUT = os.path.join(MOD, "UI", "Art", "Notice")
sys.path.insert(0, HERE)
from gen_han_popup_images import write_dds_rgba  # noqa: E402

ROLLED_SRC = os.path.join(HERE, "han_event_notice_bamboo_rolled.png")
MAT_SRC = os.path.join(HERE, "han_event_notice_bamboo_mat.png")


def read_rgba(path):
    raw = open(path, "rb").read()
    h = int.from_bytes(raw[12:16], "little")
    w = int.from_bytes(raw[16:20], "little")
    arr = np.frombuffer(raw, np.uint8, offset=128).reshape(h, w, 4)
    return Image.fromarray(arr[..., [2, 1, 0, 3]], "RGBA")


def cutout(ai_path, bbox, target_size):
    """Crop bbox from AI artwork, remove black backdrop, fit into target_size."""
    im = Image.open(ai_path).convert("RGB")
    x0, y0, x1, y1 = bbox
    crop = im.crop((x0, y0, x1, y1))
    a = np.array(crop, dtype=np.float32)
    lum = a.max(axis=2)
    # black backdrop -> transparent; keep warm edges
    alpha = np.clip((lum - 8.0) / 38.0, 0.0, 1.0)
    rgba = np.dstack([a, alpha * 255.0])
    src = Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")
    tw, th = target_size
    scale = min(tw / src.width, th / src.height)
    nw, nh = max(1, int(round(src.width * scale))), max(1, int(round(src.height * scale)))
    resized = src.resize((nw, nh), Image.LANCZOS)
    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    canvas.alpha_composite(resized, ((tw - nw) // 2, (th - nh) // 2))
    return canvas


def make_arrow(size=(16, 24)):
    w, h = size
    ss = 4
    img = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    W, H = w * ss, h * ss
    # right-pointing chevron
    pts = [(W * 0.20, H * 0.12), (W * 0.80, H * 0.50), (W * 0.20, H * 0.88),
           (W * 0.38, H * 0.50)]
    # dark outline via slightly larger polygon
    d.line([(W * 0.28, H * 0.18), (W * 0.70, H * 0.50), (W * 0.28, H * 0.82)],
           fill=(52, 24, 8, 255), width=int(W * 0.34), joint="curve")
    d.line([(W * 0.28, H * 0.18), (W * 0.70, H * 0.50), (W * 0.28, H * 0.82)],
           fill=(255, 224, 140, 255), width=int(W * 0.18), joint="curve")
    d.line([(W * 0.29, H * 0.18), (W * 0.69, H * 0.50)], fill=(255, 246, 206, 255), width=max(1, int(W * 0.06)))
    return img.resize((w, h), Image.LANCZOS)


def preview(rolled, hot, slats, arrow):
    W, H = 640, 330
    bg = Image.new("RGBA", (W, H), (14, 18, 17, 255))
    d = ImageDraw.Draw(bg)

    def tab(x, y, w, h):
        d.rounded_rectangle((x, y, x + w - 1, y + h - 1), radius=6, fill=(22, 19, 16, 255), outline=(196, 158, 82, 255), width=2)
        d.rounded_rectangle((x + 3, y + 3, x + w - 4, y + h - 4), radius=4, outline=(78, 58, 34, 255), width=1)

    def digits(x, y, text):
        for i, ch in enumerate(text):
            img = read_rgba(os.path.join(OUT, "HanEventNotice_Digit%s.dds" % ch))
            bg.alpha_composite(img, (x + i * 13, y))

    # mock HUD
    d.rounded_rectangle((40, 24, 330, 112), radius=6, fill=(24, 22, 19, 255), outline=(150, 122, 72, 255), width=1)
    d.text((52, 42), "HAN CHRONICLE HUD (mock)", fill=(180, 160, 120, 255))
    # collapsed tab attached right
    x0 = 330
    tab(x0, 24, 68, 88)
    bg.alpha_composite(rolled, (x0 + 5, 24 + 22))
    digits(x0 + 52, 24 + 34, "2")

    # expanded tab
    y2 = 170
    d.rounded_rectangle((40, y2, 330, y2 + 88), radius=6, fill=(24, 22, 19, 255), outline=(150, 122, 72, 255), width=1)
    d.text((52, y2 + 18), "expanded on hover", fill=(180, 160, 120, 255))
    x1 = 330
    w_exp = 212
    tab(x1, y2, w_exp, 88)
    bg.alpha_composite(rolled, (x1 + 5, y2 + 22))
    digits(x1 + 52, y2 + 34, "2")
    sx = x1 + 74
    for i, s in enumerate(slats):
        bg.alpha_composite(s, (sx + i * 20, y2 + 12))
    bg.alpha_composite(arrow, (sx + 100 + 12, y2 + 32))

    # mid-unroll frame
    y3 = 270
    d.text((40, y3 - 8), "unrolling (mid-animation):", fill=(150, 150, 140, 255))
    x2 = 250
    tab(x2, y3, 110, 46)
    bg.alpha_composite(rolled.resize((32, 32), Image.LANCZOS), (x2 + 5, y3 + 7))
    for i in range(2):
        bg.alpha_composite(slats[i], (x2 + 42 + i * 20, y3 - 9))

    out = os.path.join(os.path.dirname(os.path.dirname(ROOT)), "Archive", "闪退", "_diag", "bamboo_notice_preview.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bg.convert("RGB").save(out)
    print("preview:", out)


def main():
    os.makedirs(OUT, exist_ok=True)
    # rolled bundle: AI bbox 109..918 x 163..808
    rolled = cutout(ROLLED_SRC, (108, 162, 919, 809), (44, 44))
    arr = np.array(rolled, dtype=np.float32)
    hot_arr = np.clip(arr[..., :3] * 1.13 + np.array([10, 7, 0], np.float32), 0, 255)
    hot = Image.fromarray(np.dstack([hot_arr, arr[..., 3]]).astype(np.uint8), "RGBA")
    # unrolled mat: AI bbox 46..976 x 207..807; fit to height 64 -> width 100
    mat = cutout(MAT_SRC, (46, 207, 977, 807), (100, 64))
    slats = [mat.crop((i * 20, 0, (i + 1) * 20, 64)) for i in range(5)]
    arrow = make_arrow((16, 24))

    write_dds_rgba(os.path.join(OUT, "HanEventNotice_BambooRolled.dds"), np.array(rolled))
    write_dds_rgba(os.path.join(OUT, "HanEventNotice_BambooRolledHot.dds"), np.array(hot))
    for i, s in enumerate(slats, 1):
        write_dds_rgba(os.path.join(OUT, "HanEventNotice_BambooSlat%d.dds" % i), np.array(s))
    write_dds_rgba(os.path.join(OUT, "HanEventNotice_Arrow.dds"), np.array(arrow))
    print("wrote BambooRolled/Hot 44x44, Slat1..5 20x64, Arrow 16x24")
    preview(rolled, hot, slats, arrow)


if __name__ == "__main__":
    main()
