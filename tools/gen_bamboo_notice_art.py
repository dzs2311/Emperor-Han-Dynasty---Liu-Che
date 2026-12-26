#!/usr/bin/env python3
"""Generate the single-scroll bamboo HUD event notice image set (pure image).

The key idea: ONE AI-painted bamboo scroll, partially unrolled: the left end is
still a rolled cylinder, the right side is already flat.  In the UI the image
is revealed from left to right by changing the Image control's visible width
(crop at TextureOffset 0,0), so there is never a seam between "a roll" and
"another mat" - it is literally the same scroll opening and closing.

Assets (UI/Art/Notice):
  HanEventNotice_BambooScroll.dds   137x80  full partially-unrolled scroll
  HanEventNotice_Arrow.dds           16x24  golden chevron at the unrolled end

The first ROLL_W=24 px of the scroll texture is the rolled cylinder shown in
the collapsed state.  Hovering grows the visible width from 24 to 137 px,
revealing the flat bamboo slips; leaving shrinks it back to 24 px.

Source artwork: tools/han_event_notice_bamboo_scroll.png (ComfyUI Qwen-Image
2.1 文生图 增强; blank bamboo, no text).
Run: python tools/gen_bamboo_notice_art.py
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
sys.path.insert(0, HERE)
from gen_han_popup_images import write_dds_rgba  # noqa: E402

SCROLL_SRC = os.path.join(HERE, "han_event_notice_bamboo_scroll.png")
FULL_SIZE = (137, 80)
ROLL_W = 24  # left rolled cylinder width inside the 137px texture


def read_rgba(path):
    raw = open(path, "rb").read()
    h = int.from_bytes(raw[12:16], "little")
    w = int.from_bytes(raw[16:20], "little")
    arr = np.frombuffer(raw, np.uint8, offset=128).reshape(h, w, 4)
    return Image.fromarray(arr[..., [2, 1, 0, 3]], "RGBA")


def cutout(ai_path, bbox, target_size):
    im = Image.open(ai_path).convert("RGB")
    x0, y0, x1, y1 = bbox
    crop = im.crop((x0, y0, x1, y1))
    a = np.array(crop, dtype=np.float32)
    lum = a.max(axis=2)
    alpha = np.clip((lum - 8.0) / 38.0, 0.0, 1.0)
    rgba = np.dstack([a, alpha * 255.0])
    src = Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")
    tw, th = target_size
    return src.resize((tw, th), Image.LANCZOS)


def make_arrow(size=(16, 24)):
    w, h = size
    ss = 4
    img = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    W, H = w * ss, h * ss
    d.line([(W * 0.28, H * 0.18), (W * 0.70, H * 0.50), (W * 0.28, H * 0.82)],
           fill=(52, 24, 8, 255), width=int(W * 0.34), joint="curve")
    d.line([(W * 0.28, H * 0.18), (W * 0.70, H * 0.50), (W * 0.28, H * 0.82)],
           fill=(255, 224, 140, 255), width=int(W * 0.18), joint="curve")
    d.line([(W * 0.29, H * 0.18), (W * 0.69, H * 0.50)], fill=(255, 246, 206, 255), width=max(1, int(W * 0.06)))
    return img.resize((w, h), Image.LANCZOS)


def draw_digit(ch, size=(14, 20)):
    """Baked cream digit with dark outline (transparent), same style as before."""
    w, h = size
    s = 4
    img = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    font_path = r"C:\Windows\Fonts\方正兰亭圆_GBK_准.ttf"
    if not os.path.isfile(font_path):
        font_path = r"C:\Windows\Fonts\TCM_____.TTF"
    font = ImageFont.truetype(font_path, int(h * s * 0.95))
    bbox = d.textbbox((0, 0), ch, font=font, stroke_width=int(s * 0.6))
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    x = (w * s - tw) // 2 - bbox[0]
    y = (h * s - th) // 2 - bbox[1] - int(s * 0.3)
    d.text((x + int(s * 0.5), y + int(s * 0.6)), ch, font=font, fill=(24, 8, 6, 255),
           stroke_width=int(s * 1.1), stroke_fill=(24, 8, 6, 255))
    d.text((x, y), ch, font=font, fill=(255, 244, 210, 255),
           stroke_width=int(s * 0.55), stroke_fill=(96, 40, 18, 255))
    return img.resize((w, h), Image.LANCZOS)


def preview(scroll, arrow):
    W, H = 660, 390
    bg = Image.new("RGBA", (W, H), (14, 18, 17, 255))
    d = ImageDraw.Draw(bg)

    def digits(x, y, text):
        for i, ch in enumerate(text):
            bg.alpha_composite(read_rgba(os.path.join(OUT, "HanEventNotice_Digit%s.dds" % ch)), (x + i * 13, y))

    def frame(y, label, vis_w, arrow_on):
        d.rounded_rectangle((40, y, 330, y + 88), radius=6, fill=(24, 22, 19, 255), outline=(150, 122, 72, 255), width=1)
        d.text((52, y + 34), "HAN CHRONICLE HUD (mock)", fill=(180, 160, 120, 255))
        d.text((40, y - 15), label, fill=(150, 150, 140, 255))
        tab_w = 3 + vis_w + 4 + 14 + 6 + (24 if arrow_on else 0)
        x = 330
        d.rounded_rectangle((x, y, x + tab_w - 1, y + 87), radius=6, fill=(22, 19, 16, 255), outline=(196, 158, 82, 255), width=2)
        d.rounded_rectangle((x + 3, y + 3, x + tab_w - 4, y + 84), radius=4, outline=(78, 58, 34, 255), width=1)
        # ONE scroll image cropped to its currently visible width
        bg.alpha_composite(scroll.crop((0, 0, vis_w, 80)), (x + 3, y + 4))
        dx = x + 3 + vis_w + 4
        digits(dx, y + 34, "2")
        if arrow_on:
            bg.alpha_composite(arrow, (dx + 14 + 4, y + 32))

    frame(34, "collapsed: only the rolled left end of the SAME scroll + count", ROLL_W, False)
    frame(150, "hovering: the same scroll unrolls to the right", 82, False)
    frame(266, "expanded: full scroll revealed, count + arrow at the end", FULL_SIZE[0], True)

    out = os.path.join(os.path.dirname(os.path.dirname(ROOT)), "Archive", "闪退", "_diag", "bamboo_notice_preview.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bg.convert("RGB").save(out)
    print("preview:", out)


def main():
    os.makedirs(OUT, exist_ok=True)
    # AI full partially-unrolled scroll: bbox 16..988 x 212..781
    scroll = cutout(SCROLL_SRC, (16, 212, 988, 781), FULL_SIZE)
    arrow = make_arrow((16, 24))
    write_dds_rgba(os.path.join(OUT, "HanEventNotice_BambooScroll.dds"), np.array(scroll))
    write_dds_rgba(os.path.join(OUT, "HanEventNotice_Arrow.dds"), np.array(arrow))
    for d in range(10):
        write_dds_rgba(os.path.join(OUT, "HanEventNotice_Digit%d.dds" % d), np.array(draw_digit(str(d))))
    print("wrote HanEventNotice_BambooScroll %dx%d (roll region 0..%d), Arrow 16x24, Digits 0..9 14x20" % (FULL_SIZE[0], FULL_SIZE[1], ROLL_W))
    preview(scroll, arrow)


if __name__ == "__main__":
    main()
