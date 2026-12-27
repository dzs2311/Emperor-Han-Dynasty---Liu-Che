#!/usr/bin/env python3
"""Generate integrated bamboo-scroll + tucked-bookmark HUD notice atlases.

Two Seedream 5.5 (doubao-seedream-5-5-261028) one-piece artworks:
  * moon-white bamboo + cream bookmark  -> default HUD theme (both release variants)
  * celadon-green bamboo + cream bookmark -> optional backup theme kept in variants/

Every frame shows the bookmark: the scroll unrolls from the rolled left cylinder
and the bookmark is tied to the right end of the mat, moving with it.  In the
collapsed frame (0) the rolled cylinder is drawn ON TOP of the bookmark so the
roll is never covered and the bookmark peeks out from behind it.

Atlas cell = frameW x 80, 16 frames side by side.  Each cell contains the
revealed scroll (mat edge at matWidths[i]) plus the bookmark chunk placed at
matEdge-30 so that the paper protrudes 20px (moon) / 19px (green) beyond the mat
edge.  The full frame (i=15) is pixel-identical to the AI artwork.

Outputs per theme:
  HanEventNotice_BambooFrames.dds  (moon: 247*16 x 80, green: 224*16 x 80)
  HanEventNoticeTheme.lua          (frameW/H, contentWidths, digitCxs, digitCy,
                                    titleCx/Cy, sealPx, gap)
The count digits are NO LONGER baked as textures - they are Label text.

Run: python tools/gen_bamboo_notice_art.py
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
MOD = os.path.join(ROOT, "大汉帝国 - 刘彻")
OUT = os.path.join(MOD, "UI", "Art", "Notice")
VAR_UI = os.path.join(ROOT, "variants", "events_image", "UI")
VAR_NOTICE = os.path.join(VAR_UI, "Art", "Notice")
sys.path.insert(0, HERE)
from gen_han_popup_images import write_dds_rgba  # noqa: E402

FULL_H = 80
FRAME_COUNT = 16
SEAL_PX = 24
GAP = 4

THEMES = {
    "moonwhite": {
        "src": os.path.join(HERE, "han_event_notice_moonwhite.png"),
        "box": (243, 237, 2897, 1096),
        "roll_w": 27,          # rolled cylinder right edge in the 247px frame
        "mat_edge": 227,       # flat mat right edge in the full frame
        "chunk_x0": 197, "chunk_x1": 247,   # bookmark chunk (cord loop + paper) in the full frame
        "paper_dx": 29.5,      # paper centre offset from chunk left edge
        "protrude": 20,        # paper protrusion beyond the mat right edge
        "digit_cy": 39.5,
        "title_cy": 40.5,
        "atlas": os.path.join(OUT, "HanEventNotice_BambooFrames.dds"),
        "theme_lua": os.path.join(MOD, "UI", "HanEventNoticeTheme.lua"),
    },
    "green": {
        "src": os.path.join(HERE, "han_event_notice_green.png"),
        "box": (157, 149, 3009, 1167),
        "roll_w": 24,
        "mat_edge": 205,
        "chunk_x0": 175, "chunk_x1": 224,
        "paper_dx": 32,
        "protrude": 19,
        "digit_cy": 40.0,
        "title_cy": 40.0,
        "atlas": os.path.join(VAR_NOTICE, "HanEventNotice_BambooFrames.dds"),
        "theme_lua": os.path.join(VAR_UI, "HanEventNoticeTheme.lua"),
    },
}


def load_theme_rgba(cfg):
    im = Image.open(cfg["src"]).convert("RGB").crop(cfg["box"])
    h = FULL_H
    w = int(round(im.width * h / im.height))
    im = im.resize((w, h), Image.LANCZOS)
    a = np.array(im, dtype=np.float32)
    lum = a.max(axis=2)
    alpha = np.clip((lum - 12.0) / 35.0, 0.0, 1.0)
    rgba = np.dstack([a, alpha * 255.0])
    return Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")


def plan(cfg, W):
    """Return (mat_widths, content_widths, digit_cxs, collapsed_ox, ox_list)."""
    roll = cfg["roll_w"]
    mat_edge = cfg["mat_edge"]
    chunk_w = cfg["chunk_x1"] - cfg["chunk_x0"]
    # paper centre = chunk_x0 + paper_dx, paper right edge = chunk_x1 (frame right edge),
    # so paper left inside chunk = paper_dx - (chunk_w - paper_dx) = 2*paper_dx - chunk_w.
    paper_left_in_chunk = 2 * cfg["paper_dx"] - chunk_w
    ox0 = int(round(roll + 3 - paper_left_in_chunk))   # collapsed: paper left edge 3px right of the roll
    vis1 = ox0 + 30                                # first expansion frame: bookmark starts sliding with the mat edge
    mat_widths = [roll]
    for i in range(1, FRAME_COUNT):
        if i == 1:
            mat_widths.append(vis1)
        else:
            mat_widths.append(int(round(vis1 + (mat_edge - vis1) * (i - 1) / (FRAME_COUNT - 2))))
    mat_widths[-1] = mat_edge
    for i in range(1, len(mat_widths)):
        if mat_widths[i] <= mat_widths[i - 1]:
            mat_widths[i] = mat_widths[i - 1] + 1
    oxs = [ox0] + [m - 30 for m in mat_widths[1:]]
    content_widths = [min(W, ox + chunk_w) for ox in oxs]
    digit_cxs = [ox + cfg["paper_dx"] for ox in oxs]
    return mat_widths, content_widths, digit_cxs, oxs


def build_atlas(img, cfg, W, mat_widths, oxs):
    chunk = img.crop((cfg["chunk_x0"], 0, cfg["chunk_x1"], FULL_H))
    roll = img.crop((0, 0, cfg["roll_w"], FULL_H))
    atlas = Image.new("RGBA", (W * len(mat_widths), FULL_H), (0, 0, 0, 0))
    for i, visW in enumerate(mat_widths):
        cell = Image.new("RGBA", (W, FULL_H), (0, 0, 0, 0))
        if i == 0:
            # collapsed: bookmark behind the rolled cylinder, roll painted on top
            cell.paste(chunk, (oxs[i], 0), chunk)
            cell.paste(roll, (0, 0), roll)
        else:
            cell.paste(img.crop((0, 0, visW, FULL_H)), (0, 0))
            cell.paste(chunk, (oxs[i], 0), chunk)
            cell.paste(roll, (0, 0), roll)   # keep the roll on top where the chunk overlaps it
        atlas.paste(cell, (i * W, 0))
    return atlas


def fmt_list(vals, fmt="%d"):
    return ", ".join(fmt % v for v in vals)


def write_theme_lua(cfg, name, W, content_widths, digit_cxs, title_cx):
    lines = [
        "-- AUTO-GENERATED by tools/gen_bamboo_notice_art.py; do not edit.",
        "HanEventNoticeTheme = {",
        '    name = "%s",' % name,
        "    frameW = %d," % W,
        "    frameH = %d," % FULL_H,
        "    contentWidths = {%s}," % fmt_list(content_widths),
        "    digitCxs = {%s}," % fmt_list(digit_cxs, "%.1f"),
        "    digitCy = %.1f," % cfg["digit_cy"],
        "    titleCx = %.1f," % title_cx,
        "    titleCy = %.1f," % cfg["title_cy"],
        "    sealPx = %d," % SEAL_PX,
        "    gap = %d," % GAP,
        "}",
        "",
    ]
    os.makedirs(os.path.dirname(cfg["theme_lua"]), exist_ok=True)
    with open(cfg["theme_lua"], "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(VAR_NOTICE, exist_ok=True)
    for name, cfg in THEMES.items():
        img = load_theme_rgba(cfg)
        W, H = img.size
        mat_widths, content_widths, digit_cxs, oxs = plan(cfg, W)
        atlas = build_atlas(img, cfg, W, mat_widths, oxs)
        os.makedirs(os.path.dirname(cfg["atlas"]), exist_ok=True)
        write_dds_rgba(cfg["atlas"], np.array(atlas))
        title_cx = (cfg["roll_w"] + cfg["mat_edge"]) / 2.0
        write_theme_lua(cfg, name, W, content_widths, digit_cxs, title_cx)
        print("%s: frame %dx%d, atlas %dx%d" % (name, W, H, atlas.width, atlas.height))
        print("   mat widths    :", mat_widths)
        print("   contentWidths :", content_widths)
        print("   digitCxs      :", [round(v, 1) for v in digit_cxs])
        print("   titleCx       :", title_cx)


if __name__ == "__main__":
    main()
