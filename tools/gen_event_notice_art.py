#!/usr/bin/env python3
"""Generate the new pure-image HUD event notice asset set.

Outputs (UI/Art/Notice):
  HanEventNotice_Icon.dds       64x64  red-lacquer medallion + golden edict scroll (no text)
  HanEventNotice_IconHot.dds    64x64  brighter variant (reserved / hover)
  HanEventNotice_Glow.dds       84x84  golden radial pulse behind the medallion
  HanEventNotice_Badge.dds      30x30  count badge plate
  HanEventNotice_Digit0..9.dds  14x20  baked cream digits for the count

No fonts/text labels are used at runtime; the HUD notice is Image/AlphaAnim only.
Run: python tools/gen_event_notice_art.py
"""
from __future__ import annotations

import math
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

SS = 4  # supersampling


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


def radial_disc(size, inner, outer, center=(0.5, 0.5), radius=0.5):
    """RGBA radial gradient disc (supersampled by caller)."""
    w = size
    yy, xx = np.mgrid[0:w, 0:w].astype(np.float32)
    dx = (xx + 0.5) / w - center[0]
    dy = (yy + 0.5) / w - center[1]
    dist = np.sqrt(dx * dx + dy * dy) / radius
    t = np.clip(dist, 0, 1)
    rgb = np.zeros((w, w, 4), np.float32)
    for c in range(3):
        rgb[..., c] = inner[c] + (outer[c] - inner[c]) * t
    alpha = np.clip((1.0 - dist) * w * 0.6, 0, 1)
    rgb[..., 3] = alpha
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGBA")


def draw_icon(size, hot=False):
    s = size * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    # soft drop shadow
    shadow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ds = ImageDraw.Draw(shadow)
    ds.ellipse((int(s * 0.07), int(s * 0.10), int(s * 0.93), int(s * 0.96)), fill=(0, 0, 0, 130))
    img.alpha_composite(shadow)

    # lacquer disc: darker bottom, brighter upper-left
    disc = radial_disc(s, (170, 46, 38) if not hot else (205, 70, 52),
                       (58, 12, 12), center=(0.42, 0.38), radius=0.50)
    mask = Image.new("L", (s, s), 0)
    ImageDraw.Draw(mask).ellipse((int(s * 0.06), int(s * 0.06), int(s * 0.94), int(s * 0.94)), fill=255)
    disc.putalpha(Image.composite(disc.getchannel("A"), Image.new("L", (s, s), 0), mask))
    img.alpha_composite(disc)

    d = ImageDraw.Draw(img)
    # gold outer rim + inner line
    rim = (255, 225, 140, 255) if hot else (230, 184, 92, 255)
    d.ellipse((int(s * 0.055), int(s * 0.055), int(s * 0.945), int(s * 0.945)), outline=(60, 22, 10, 255), width=int(s * 0.050))
    d.ellipse((int(s * 0.055), int(s * 0.055), int(s * 0.945), int(s * 0.945)), outline=rim, width=int(s * 0.032))
    d.ellipse((int(s * 0.115), int(s * 0.115), int(s * 0.885), int(s * 0.885)), outline=(150, 104, 48, 230), width=max(1, int(s * 0.012)))

    # subtle top-left highlight arc
    d.arc((int(s * 0.08), int(s * 0.08), int(s * 0.92), int(s * 0.92)), 200, 300, fill=(255, 240, 190, 150), width=max(1, int(s * 0.012)))

    # ---- golden edict scroll (no text) ----
    paper_dark = (214, 174, 102, 255)
    paper_mid = (250, 232, 178, 255)
    paper_light = (255, 247, 214, 255)
    wood_dark = (92, 48, 22, 255)
    wood = (166, 104, 42, 255)
    gold = (255, 220, 120, 255)
    edge = (66, 32, 14, 255)

    # scroll body (slightly inset) with a soft vertical gradient
    x0, x1 = int(s * 0.30), int(s * 0.70)
    y0, y1 = int(s * 0.26), int(s * 0.74)
    for yy in range(y0, y1):
        t = (yy - y0) / max(1, y1 - y0 - 1)
        col = lerp(paper_mid, paper_light, 1.0 - abs(t - 0.35) * 1.4)
        d.line((x0, yy, x1, yy), fill=tuple(col[:3]) + (255,))
    d.rectangle((x0, y0, x1, y1), outline=edge, width=max(2, int(s * 0.014)))

    # top and bottom rollers (rounded bars + knobs)
    for cy in (int(s * 0.25), int(s * 0.75)):
        h = int(s * 0.075)
        d.rounded_rectangle((int(s * 0.23), cy - h // 2, int(s * 0.77), cy + h // 2), radius=h // 2,
                            fill=wood, outline=edge, width=max(2, int(s * 0.012)))
        d.line((int(s * 0.26), cy - h // 4, int(s * 0.74), cy - h // 4), fill=gold, width=max(1, int(s * 0.012)))
        # knobs
        for kx in (int(s * 0.20), int(s * 0.80)):
            r = int(s * 0.045)
            d.ellipse((kx - r, cy - r, kx + r, cy + r), fill=wood_dark, outline=gold, width=max(2, int(s * 0.010)))

    # stylized writing lines (just gold strokes, not glyphs)
    for i, yy in enumerate((0.38, 0.47, 0.56)):
        yy = int(s * yy)
        xa = int(s * 0.35) + (i % 2) * int(s * 0.02)
        xb = int(s * 0.65) - (i % 2) * int(s * 0.025)
        d.line((xa, yy, xb, yy), fill=(178, 132, 66, 220), width=max(2, int(s * 0.018)))
        d.line((xa, yy - 1, xb, yy - 1), fill=(255, 238, 188, 160), width=max(1, int(s * 0.008)))

    # red seal stamp at lower-right of scroll
    sx0, sy0 = int(s * 0.585), int(s * 0.575)
    sx1, sy1 = int(s * 0.685), int(s * 0.675)
    d.rounded_rectangle((sx0, sy0, sx1, sy1), radius=int(s * 0.012), fill=(150, 34, 28, 255),
                        outline=(255, 214, 120, 255), width=max(2, int(s * 0.012)))
    # tiny gold diamond in seal (pure graphic)
    cx, cy = (sx0 + sx1) // 2, (sy0 + sy1) // 2
    rr = int(s * 0.025)
    d.polygon([(cx, cy - rr), (cx + rr, cy), (cx, cy + rr), (cx - rr, cy)], fill=(255, 225, 140, 255))

    return img.resize((size, size), Image.LANCZOS)


def draw_glow(size):
    s = size * SS
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
    dx = (xx + 0.5) / s - 0.5
    dy = (yy + 0.5) / s - 0.5
    r = np.sqrt(dx * dx + dy * dy)
    # ring + soft inner fill, fading out at edges
    ring = np.exp(-((r - 0.37) / 0.085) ** 2)
    fill = np.clip(1.0 - r / 0.46, 0, 1) * 0.35
    alpha = np.clip((ring * 0.9 + fill) * (r < 0.49), 0, 1)
    arr = np.zeros((s, s, 4), np.float32)
    arr[..., 0] = 255
    arr[..., 1] = 205
    arr[..., 2] = 110
    arr[..., 3] = alpha * 255
    return Image.fromarray(arr.astype(np.uint8), "RGBA").resize((size, size), Image.LANCZOS)


def ai_icon_and_glow(ai_path):
    """Cut the AI-painted medallion out of its black backdrop.

    Returns (icon_64, icon_hot_64, glow_84).  The source artwork is
    tools/han_event_notice_ai.png (generated with ComfyUI Qwen-Image 2.1 改图,
    blank scroll + seal, no readable text).
    """
    src = Image.open(ai_path).convert("RGB")
    a = np.array(src, dtype=np.float32)
    lum = a.max(axis=2)
    # medallion centre / outer radius measured on the AI artwork
    cx, cy, radius = 508.0, 477.0, 394.0
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]].astype(np.float32)
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    mask = np.clip((radius - dist) / 2.5 + 0.5, 0.0, 1.0)
    # crop square around the medallion
    half = 420
    x0, y0 = int(cx - half), int(cy - half)
    rgba = np.zeros((2 * half, 2 * half, 4), np.float32)
    rgba[..., :3] = a[y0:y0 + 2 * half, x0:x0 + 2 * half]
    rgba[..., 3] = mask[y0:y0 + 2 * half, x0:x0 + 2 * half] * 255.0
    icon = Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA").resize((64, 64), Image.LANCZOS)
    # hover: slightly brighter, warmer
    hot_arr = np.clip(rgba[..., :3] * 1.12 + np.array([10, 6, 0], np.float32), 0, 255)
    hot_rgba = rgba.copy()
    hot_rgba[..., :3] = hot_arr
    hot = Image.fromarray(np.clip(hot_rgba, 0, 255).astype(np.uint8), "RGBA").resize((64, 64), Image.LANCZOS)
    # glow layer: keep the AI halo outside the medallion; transparent black backdrop
    half_g = 460
    xg, yg = int(cx - half_g), int(cy - half_g)
    g_rgb = a[yg:yg + 2 * half_g, xg:xg + 2 * half_g]
    g_lum = g_rgb.max(axis=2)
    g_alpha = np.clip((g_lum - 5.0) / 95.0, 0.0, 1.0) ** 1.25
    g_rgba = np.zeros((2 * half_g, 2 * half_g, 4), np.float32)
    g_rgba[..., :3] = g_rgb
    g_rgba[..., 3] = g_alpha * 255.0
    glow = Image.fromarray(np.clip(g_rgba, 0, 255).astype(np.uint8), "RGBA").resize((84, 84), Image.LANCZOS)
    return icon, hot, glow


def draw_badge(size):
    s = size * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    disc = radial_disc(s, (155, 42, 34), (48, 10, 10), center=(0.4, 0.35), radius=0.48)
    img.alpha_composite(disc)
    d = ImageDraw.Draw(img)
    d.ellipse((int(s * 0.04), int(s * 0.04), int(s * 0.96), int(s * 0.96)), outline=(60, 20, 10, 255), width=int(s * 0.08))
    d.ellipse((int(s * 0.04), int(s * 0.04), int(s * 0.96), int(s * 0.96)), outline=(246, 206, 112, 255), width=int(s * 0.055))
    d.arc((int(s * 0.10), int(s * 0.10), int(s * 0.90), int(s * 0.90)), 200, 300, fill=(255, 240, 190, 140), width=max(1, int(s * 0.02)))
    return img.resize((size, size), Image.LANCZOS)


def draw_digit(ch, size=(14, 20)):
    w, h = size
    s = SS
    img = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    font_path = r"C:\Windows\Fonts\方正兰亭圆_GBK_准.ttf"
    if not os.path.isfile(font_path):
        font_path = r"C:\Windows\Fonts\TCM_____.TTF"
    # choose size so digit fills ~17/20 px height
    font = ImageFont.truetype(font_path, int(h * s * 0.95))
    bbox = d.textbbox((0, 0), ch, font=font, stroke_width=int(s * 0.6))
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    x = (w * s - tw) // 2 - bbox[0]
    y = (h * s - th) // 2 - bbox[1] - int(s * 0.3)
    # dark shadow/outline for legibility over badge
    d.text((x + int(s * 0.5), y + int(s * 0.6)), ch, font=font, fill=(24, 8, 6, 255),
           stroke_width=int(s * 1.1), stroke_fill=(24, 8, 6, 255))
    d.text((x, y), ch, font=font, fill=(255, 244, 210, 255),
           stroke_width=int(s * 0.55), stroke_fill=(96, 40, 18, 255))
    return img.resize((w, h), Image.LANCZOS)


def save(name, img):
    rgba = np.array(img.convert("RGBA"), dtype=np.uint8)
    write_dds_rgba(os.path.join(OUT, name + ".dds"), rgba)


def preview(images):
    # composite a dark preview sheet
    sheet = Image.new("RGB", (360, 150), (16, 22, 20))
    icon = images["HanEventNotice_Icon"]
    glow = images["HanEventNotice_Glow"]
    badge = images["HanEventNotice_Badge"]
    # big icon at 2x
    big = Image.new("RGBA", (170, 150), (16, 22, 20, 255))
    big.alpha_composite(glow.resize((148, 148), Image.LANCZOS), (10, 0))
    big.alpha_composite(icon.resize((128, 128), Image.LANCZOS), (20, 12))
    big.alpha_composite(badge.resize((60, 60), Image.LANCZOS), (108, 4))
    for i, ch in enumerate("12"):
        d = images["HanEventNotice_Digit" + ch].resize((28, 40), Image.LANCZOS)
        big.alpha_composite(d, (124 + i * 25, 14))
    sheet.paste(big.convert("RGB"), (0, 0))
    # actual-size row
    row = Image.new("RGBA", (360, 80), (16, 22, 20, 255))
    row.alpha_composite(glow.resize((72, 72), Image.LANCZOS), (4, 4))
    row.alpha_composite(icon, (8, 8))
    row.alpha_composite(badge, (46, 2))
    row.alpha_composite(images["HanEventNotice_Digit1"], (52, 6))
    row.alpha_composite(images["HanEventNotice_Digit2"], (65, 6))
    row.alpha_composite(icon, (110, 8))
    row.alpha_composite(badge, (148, 2))
    row.alpha_composite(images["HanEventNotice_Digit7"], (157, 6))
    sheet.paste(row.convert("RGB"), (0, 70))
    out = os.path.join(os.path.dirname(os.path.dirname(ROOT)), "Archive", "闪退", "_diag", "event_notice_preview.png")
    out = os.path.abspath(out)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.save(out)
    print("preview:", out)


def main():
    os.makedirs(OUT, exist_ok=True)
    images = {}
    ai_path = os.path.join(HERE, "han_event_notice_ai.png")
    if os.path.isfile(ai_path):
        icon, hot, glow = ai_icon_and_glow(ai_path)
        images["HanEventNotice_Icon"] = icon
        images["HanEventNotice_IconHot"] = hot
        images["HanEventNotice_Glow"] = glow
        print("icon source: AI artwork", ai_path)
    else:
        images["HanEventNotice_Icon"] = draw_icon(64, hot=False)
        images["HanEventNotice_IconHot"] = draw_icon(64, hot=True)
        images["HanEventNotice_Glow"] = draw_glow(84)
        print("icon source: procedural fallback")
    images["HanEventNotice_Badge"] = draw_badge(30)
    for d in range(10):
        images["HanEventNotice_Digit%d" % d] = draw_digit(str(d))
    for name, img in images.items():
        save(name, img)
        print("wrote", name, img.size)
    preview(images)


if __name__ == "__main__":
    main()
