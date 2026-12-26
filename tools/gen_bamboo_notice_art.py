#!/usr/bin/env python3
"""Generate the bamboo-scroll HUD event notice sprite frames (pure image).

ONE AI-painted bamboo scroll, partially unrolled: the left end is still a
rolled cylinder, the right side is already flat.  Civ5's Image control samples
a fixed source region (XML Size) and stretches it when Lua calls SetSizeVal,
so resizing a 24px-wide source region stretches the roll instead of revealing
more of the scroll.  The reliable way is a pre-baked horizontal sprite atlas:

  HanEventNotice_BambooFrames.dds
      26 frames side by side, each cell 137x80.
      Frame i shows the first FRAME_WIDTHS[i] pixels of the same scroll,
      padded with transparent pixels to 137x80.
      Frame widths are aligned to the dark grooves between bamboo slats so
      the free right edge of the unrolling mat lands cleanly between slats.

In the UI the Image control stays 137x80 (native 1:1) and Lua only changes
TextureOffsetVal(frame * 137, 0).  Frame 0 = rolled cylinder (24px);
frame 25 = fully unrolled mat (137px).  The same scroll opens and closes.

Also outputs:
  HanEventNotice_Digit0..9.dds  14x20  baked count digits

Source artwork: tools/han_event_notice_bamboo_scroll.png (Seedream 5.5 /
doubao-seedream-5-5-261028; blank bamboo, no text, same painterly style as
the paper slip).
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
FULL_W, FULL_H = 137, 80
ROLL_W = 24  # left rolled cylinder width inside the 137px texture
# Free-edge positions from the rolled cylinder (24px) to the full mat (137px)
FRAME_WIDTHS = [24, 29, 33, 38, 42, 47, 52, 56, 61, 66, 70, 75, 80, 84, 89,
                94, 99, 103, 108, 113, 117, 122, 127, 132, 136, 137]
ATLAS_NAME = "HanEventNotice_BambooFrames.dds"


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


def draw_digit(ch, size=(14, 20)):
    """Baked dark-ink digit for the parchment paper slip (transparent outside glyph)."""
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
    d.text((x + int(s * 0.4), y + int(s * 0.5)), ch, font=font, fill=(30, 14, 6, 150),
           stroke_width=int(s * 0.9), stroke_fill=(30, 14, 6, 150))
    d.text((x, y), ch, font=font, fill=(58, 30, 12, 255),
           stroke_width=int(s * 0.35), stroke_fill=(34, 16, 8, 255))
    return img.resize((w, h), Image.LANCZOS)


def frame_image(scroll, width):
    """One atlas cell: the same scroll revealed up to width, padded transparent."""
    cell = Image.new("RGBA", (FULL_W, FULL_H), (0, 0, 0, 0))
    cell.paste(scroll.crop((0, 0, width, FULL_H)), (0, 0))
    return cell


def build_atlas(scroll):
    frames = [frame_image(scroll, w) for w in FRAME_WIDTHS]
    atlas = Image.new("RGBA", (FULL_W * len(frames), FULL_H), (0, 0, 0, 0))
    for i, cell in enumerate(frames):
        atlas.paste(cell, (i * FULL_W, 0))
    return atlas, frames


def preview(scroll, frames):
    W, H = 660, 390
    bg = Image.new("RGBA", (W, H), (14, 18, 17, 255))
    d = ImageDraw.Draw(bg)

    def digits(x, y, text):
        for i, ch in enumerate(text):
            bg.alpha_composite(read_rgba(os.path.join(OUT, "HanEventNotice_Digit%s.dds" % ch)), (x + i * 13, y))

    def frame(y, label, idx):
        vis_w = FRAME_WIDTHS[idx]
        d.rounded_rectangle((40, y, 330, y + 88), radius=6, fill=(24, 22, 19, 255), outline=(150, 122, 72, 255), width=1)
        d.text((52, y + 34), "HAN CHRONICLE HUD (mock)", fill=(180, 160, 120, 255))
        d.text((40, y - 15), label, fill=(150, 150, 140, 255))
        tab_w = vis_w + 51
        x = 330
        d.rounded_rectangle((x, y, x + tab_w - 1, y + 87), radius=6, fill=(22, 19, 16, 255), outline=(196, 158, 82, 255), width=2)
        d.rounded_rectangle((x + 3, y + 3, x + tab_w - 4, y + 84), radius=4, outline=(78, 58, 34, 255), width=1)
        # exactly what the game shows: atlas cell idx at native 137x80, offset 3,4
        bg.alpha_composite(frames[idx], (x + 3, y + 4))
        dx = x + 3 + vis_w + 10
        digits(dx + 6, y + 34, "2")

    frame(34, "frame 0 (24px): collapsed rolled scroll + count", 0)
    frame(150, "frame 10 (68px): free edge advances to a slat groove", 10)
    frame(266, "frame 25 (137px): fully unrolled, count", len(FRAME_WIDTHS) - 1)

    out = os.path.join(os.path.dirname(os.path.dirname(ROOT)), "Archive", "闪退", "_diag", "bamboo_notice_preview.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bg.convert("RGB").save(out)
    print("preview:", out)


def main():
    os.makedirs(OUT, exist_ok=True)
    # Seedream 5.5 partially-unrolled scroll: crop left roll + flat mat, right edge at a slat groove
    scroll = cutout(SCROLL_SRC, (157, 227, 2024, 1337), (FULL_W, FULL_H))
    atlas, frames = build_atlas(scroll)
    write_dds_rgba(os.path.join(OUT, ATLAS_NAME), np.array(atlas))
    for d in range(10):
        write_dds_rgba(os.path.join(OUT, "HanEventNotice_Digit%d.dds" % d), np.array(draw_digit(str(d))))
    print("wrote %s %dx%d (%d frames x %dx%d), Digits 0..9 14x20"
          % (ATLAS_NAME, atlas.width, atlas.height, len(frames), FULL_W, FULL_H))
    print("frame widths:", FRAME_WIDTHS)
    preview(scroll, frames)


if __name__ == "__main__":
    main()
