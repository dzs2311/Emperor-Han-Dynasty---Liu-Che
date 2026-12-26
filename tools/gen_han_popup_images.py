#!/usr/bin/env python3
"""Bake every HanEvents popup label into transparent RGBA DDS textures.

The original Civ5 engine cannot add new bitmapped fonts through a mod, and its
runtime GDI glyph cache crashes on the groupmate's default SimSun setup.  So the
popup stops asking the font engine to draw Chinese at all: title, body, options
and early-achievement hint are pre-rendered from CivV2k4kMod's own cjkfont_x1
baked glyphs (方正兰亭圆 + Resource Han Rounded fallback), read straight from
the upstream reference directory (not from a mod font).

Outputs (all under <mod>/UI/Art/Events, flat names so the existing VFS texture
lookup by basename works):
  HanEvtT_<locale>_<id>_body.dds      500x96   event name/title/poem/source? (see below)
  HanEvtT_<locale>_<id>_a.dds        440x34
  HanEvtT_<locale>_<id>_alock.dds    440x34
  HanEvtT_<locale>_<id>_b.dds        440x34
  HanEvtT_<locale>_<id>_block.dds    440x34
  HanEvtT_<locale>_early.dds         560x20
  HanEvtT_<locale>_name_<id>.dds     500x24   top green-bar poem name
"""
from __future__ import annotations

import argparse
import os
import re
import struct
import sys
import xml.etree.ElementTree as ET

import numpy as np

LOCALES = ("zh_CN", "zh_Hant_HK", "en_US")
BEIGE = (255, 255, 200)
LOCK_GRAY = (200, 200, 150)
BLACK = (0, 0, 0)


def args():
    here = os.path.dirname(os.path.abspath(__file__))
    repo = os.path.dirname(here)
    ap = argparse.ArgumentParser()
    ap.add_argument("--mod-root", default=os.path.join(repo, "大汉帝国 - 刘彻"))
    ap.add_argument("--cjk-tools", default=r"D:\Civ5Projects\CivV2k4kMod\tools")
    ap.add_argument("--glyph-dir", default=r"D:\Civ5Projects\CivV2k4kMod\release\cjkfont_x1\Assets\UI\Fonts\Tw Cent MT",
                    help="upstream cjkfont_x1 folder with TwCenMT*.ggxml + cjk*.dds")
    return ap.parse_args()


def load_atlas(cjk, font_dir, stem):
    root = ET.parse(os.path.join(font_dir, stem + ".ggxml")).getroot()
    glyphs = {int(g.attrib["ch"]): {k: int(v) for k, v in g.attrib.items()} for g in root.find("glyphs")}
    attrs = {k: int(v) for k, v in root.find("glyphs").attrib.items()}
    textures = {t.attrib["name"]: t.attrib["src"] for t in root.find("textures")}
    base = cjk.read_dds_a8(os.path.join(font_dir, textures.get("CJKBase", stem + ".dds")))
    shadow = cjk.read_dds_a8(os.path.join(font_dir, textures.get("CJKShadow", stem + "Shadow.dds")))
    return {"glyphs": glyphs, "attrs": attrs, "base": base, "shadow": shadow}


def render_text(atlas, text, width, height, top, color, alpha=255, shadow_alpha=210):
    """Return RGBA uint8 (straight alpha) with base+shadow layers from the baked atlas."""
    rgb = np.zeros((height, width, 3), np.float32)  # premultiplied
    amask = np.zeros((height, width), np.float32)
    x = 0
    total = sum(atlas["glyphs"].get(ord(c), {}).get("b", 0) for c in text)
    x = (width - total) // 2
    asc = atlas["attrs"].get("ascent", 14)
    gmap = atlas["glyphs"]
    for c in text:
        g = gmap.get(ord(c))
        if g is None:
            x += 7
            continue
        gx = x
        gy = top + asc - g["originy"]
        u, v, w, h = g["u"], g["v"], g["width"], g["height"]
        if w and h:
            for mask, col, mul in ((atlas["shadow"], BLACK, shadow_alpha / 255.0),
                                    (atlas["base"], color, alpha / 255.0)):
                cell = mask[v:v + h, u:u + w].astype(np.float32) / 255.0 * mul
                # clip to canvas
                x0, y0, x1, y1 = gx, gy, gx + w, gy + h
                sx0 = max(0, -x0); sy0 = max(0, -y0)
                x0 = max(0, x0); y0 = max(0, y0)
                x1 = min(width, x1); y1 = min(height, y1)
                if x1 <= x0 or y1 <= y0:
                    continue
                cell = cell[sy0:sy0 + (y1 - y0), sx0:sx0 + (x1 - x0)]
                a = cell
                cvec = np.array(col, np.float32) / 255.0
                dst_rgb = rgb[y0:y1, x0:x1]
                dst_a = amask[y0:y1, x0:x1]
                dst_rgb *= (1.0 - a)[..., None]
                dst_rgb += cvec * a[..., None]
                dst_a *= (1.0 - a)
                dst_a += a
        x += g["b"]
    out = np.zeros((height, width, 4), np.uint8)
    nz = amask > 1e-6
    for c in range(3):
        ch = np.zeros_like(amask)
        ch[nz] = rgb[..., c][nz] / amask[nz]
        out[..., c] = np.clip(ch * 255.0 + 0.5, 0, 255).astype(np.uint8)
    out[..., 3] = np.clip(amask * 255.0 + 0.5, 0, 255).astype(np.uint8)
    return out


def write_dds_rgba(path, rgba):
    """Uncompressed A8R8G8B8 DDS (same masks as the game's UI textures), BGRA bytes."""
    h, w = rgba.shape[:2]
    data = rgba[..., [2, 1, 0, 3]].tobytes()  # little-endian masks R=0xff0000 G=0xff00 B=0xff A=0xff000000
    flags = 0x00081007  # CAPS|HEIGHT|WIDTH|PIXELFORMAT|PITCH
    header = struct.pack("<4sIIIIIII44x", b"DDS ", 124, flags, h, w, w * 4, 0, 0)
    # The 44x above covers reserved; build DDS_PIXELFORMAT + caps manually for clarity.
    pf = struct.pack("<II4sIIIII", 32, 0x41, b"\0\0\0\0", 32,
                     0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000)
    caps = struct.pack("<IIIII", 0x1000, 0, 0, 0, 0)
    # Rebuild exact fixed-size header (128 bytes including magic).
    header = b"DDS " + struct.pack("<IIIIIII44x", 124, flags, h, w, w * 4, 0, 0) + pf + caps
    assert len(header) == 128, len(header)
    with open(path, "wb") as f:
        f.write(header)
        f.write(data)


def load_locale(path):
    root = ET.parse(path).getroot()
    d = {}
    for row in root.iter("Row"):
        tag = row.attrib.get("Tag", "")
        if tag.startswith("TXT_KEY_HAN_EVT_"):
            d[tag[len("TXT_KEY_HAN_EVT_"):]] = row.findtext("Text") or ""
    return d


def strip_icons(s):
    return re.sub(r"\[[A-Z0-9_]+\]", "", s or "")


def split_poem(s):
    s = s or ""
    lines = s.split("[NEWLINE]")
    if len(lines) > 2:
        lines = [lines[0], lines[1] + " " + " ".join(lines[2:])]
    while len(lines) < 2:
        lines.append("")
    return lines[:2]


def main():
    a = args()
    repo = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    sys.path.insert(0, a.cjk_tools)
    import cjkfont as cjk
    mod = a.mod_root
    # The 957 baked text textures belong to the backup image variant only;
    # build_variants.py overlays this folder into the mod when building it.
    out_dir = os.path.join(repo, "variants", "events_image", "UI", "Art", "Events")
    os.makedirs(out_dir, exist_ok=True)
    # Same native 1x rounded glyphs as upstream cjkfont_x1: 16 px for body/options,
    # 21 px for the top green-bar poem name.
    a16 = load_atlas(cjk, a.glyph_dir, "TwCenMT16")
    a20 = load_atlas(cjk, a.glyph_dir, "TwCenMT20")
    text_dir = os.path.join(mod, "XML", "Text")

    # Glyph-coverage probe used by the installer's font-pack detection (and by
    # tests): non-ASCII codepoints the original Label popup can display.
    all_probe = set()
    for loc in ("zh_CN", "zh_Hant_HK"):
        ld = load_locale(os.path.join(text_dir, "Han_Events_Text_%s.xml" % loc))
        for k, v in ld.items():
            txt = strip_icons(v)
            all_probe.update(ord(c) for c in txt if ord(c) >= 0x80)
    all_probe.update(ord(c) for c in "\u3000\u00b7\u2014")
    # The default (font) variant carries the runtime glyph-coverage probe in UI/.
    main_ui = os.path.join(a.mod_root, "UI")
    os.makedirs(main_ui, exist_ok=True)
    with open(os.path.join(main_ui, "HanEvtProbe.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write("-- AUTO-GENERATED by tools/gen_han_popup_images.py; do not edit.\n")
        f.write("-- Non-ASCII glyphs used by the Chinese event popup, as decimal codepoints.\n")
        f.write('HanEvtGlyphProbe = "%s"\n' % ",".join(str(c) for c in sorted(all_probe)))
    print("wrote UI/HanEvtProbe.lua with", len(all_probe), "codepoints")

    # texts needed in labels
    suffixes = ("_POEMNAME", "_TITLE", "_ERA", "_SRC", "_POEM", "_A_PHRASE", "_B_PHRASE")
    total = 0
    for locale in LOCALES:
        d = load_locale(os.path.join(text_dir, "Han_Events_Text_%s.xml" % locale))
        ids = sorted(k[:-len("_POEMNAME")] for k in d if k.endswith("_POEMNAME"))
        for eid in ids:
            def get(s):
                return d.get(eid + s, "")
            # top green bar poem name (HanEvt20; same x1 21px metrics)
            img = render_text(a20, strip_icons(get("_POEMNAME")), 500, 24, 1, BEIGE, 255, 220)
            write_dds_rgba(os.path.join(out_dir, "HanEvtT_%s_name_%s.dds" % (locale, eid)), img); total += 1
            # one body texture: title (y0..22), poem line1 (y28..50), line2 (y50..72), source (y78..96)
            canvas = np.zeros((96, 500, 4), np.uint8)
            title = get("_TITLE") + "\u3000\u00b7\u3000" + get("_ERA")
            lines = split_poem(get("_POEM"))
            src = "\u2014\u2014 " + get("_SRC") + " \u2014\u2014"
            parts = [
                (render_text(a16, strip_icons(title), 500, 22, 3, BEIGE, 255, 210), 0),
                (render_text(a16, strip_icons(lines[0]), 500, 22, 3, BEIGE, 255, 210), 28),
                (render_text(a16, strip_icons(lines[1]), 500, 22, 3, BEIGE, 255, 210), 50),
                (render_text(a16, strip_icons(src), 500, 18, 1, BEIGE, 220, 190), 78),
            ]
            for part, yy in parts:
                hh = min(part.shape[0], 96 - yy)
                canvas[yy:yy + hh] = part[:hh]
            write_dds_rgba(os.path.join(out_dir, "HanEvtT_%s_%s_body.dds" % (locale, eid)), canvas); total += 1
            # option phrases normal + locked
            for slot, key in (("a", "_A_PHRASE"), ("b", "_B_PHRASE")):
                phrase = get(key)
                img = render_text(a16, strip_icons(phrase), 440, 34, 9, BEIGE, 255, 210)
                write_dds_rgba(os.path.join(out_dir, "HanEvtT_%s_%s_%s.dds" % (locale, eid, slot)), img); total += 1
                locked = phrase + "\u3000" + d.get("LOCKED", "")
                img = render_text(a16, strip_icons(locked), 440, 34, 9, LOCK_GRAY, 230, 170)
                write_dds_rgba(os.path.join(out_dir, "HanEvtT_%s_%s_%slock.dds" % (locale, eid, slot)), img); total += 1
        # early hint: drop [ICON_...] markup (no image sprite in text bake)
        early = strip_icons(d.get("EARLY", ""))
        img = render_text(a16, early, 560, 20, 2, BEIGE, 255, 190)
        write_dds_rgba(os.path.join(out_dir, "HanEvtT_%s_early.dds" % locale), img); total += 1
        print(locale, "events", len(ids), "done")
    print("wrote", total, "DDS textures to", out_dir)


if __name__ == "__main__":
    main()
