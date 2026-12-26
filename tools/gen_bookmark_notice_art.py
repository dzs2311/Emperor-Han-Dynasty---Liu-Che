#!/usr/bin/env python3
"""Generate the opaque bookmark illustration behind the event-count digits.

Source artwork: tools/han_event_notice_bookmark.png (ComfyUI Qwen-Image 2.1,
full-bleed crimson lacquer bookmark card with gold border, cloud motifs and a
red tassel; no text).  It fills the whole frame, so the result is fully opaque
(alpha 255 everywhere) - no translucent backing.

Output: UI/Art/Notice/HanEventNotice_Bookmark.dds  (44x54 RGBA, opaque)
Run: python tools/gen_bookmark_notice_art.py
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
SRC = os.path.join(HERE, "han_event_notice_bookmark.png")
BOOKMARK_W, BOOKMARK_H = 44, 54
sys.path.insert(0, HERE)
from gen_han_popup_images import write_dds_rgba  # noqa: E402


def main():
    os.makedirs(OUT, exist_ok=True)
    im = Image.open(SRC).convert("RGB")
    im = im.resize((BOOKMARK_W, BOOKMARK_H), Image.LANCZOS)
    arr = np.dstack([np.array(im, np.uint8), np.full((BOOKMARK_H, BOOKMARK_W), 255, np.uint8)])
    write_dds_rgba(os.path.join(OUT, "HanEventNotice_Bookmark.dds"), arr)
    print("wrote HanEventNotice_Bookmark.dds %dx%d opaque" % (BOOKMARK_W, BOOKMARK_H))

    # Preview: fully unrolled frame + bookmark + one/two digits
    raw = open(os.path.join(OUT, "HanEventNotice_BambooFrames.dds"), "rb").read()
    w = int.from_bytes(raw[16:20], "little")
    h = int.from_bytes(raw[12:16], "little")
    atlas = np.frombuffer(raw, np.uint8, offset=128).reshape(h, w, 4)
    frame = Image.fromarray(atlas[:, 25 * 137:26 * 137, [2, 1, 0, 3]], "RGBA")

    def read_rgba(path):
        r = open(path, "rb").read()
        hh = int.from_bytes(r[12:16], "little")
        ww = int.from_bytes(r[16:20], "little")
        a = np.frombuffer(r, np.uint8, offset=128).reshape(hh, ww, 4)
        return Image.fromarray(a[..., [2, 1, 0, 3]], "RGBA")

    sheet = Image.new("RGBA", (220, 100), (20, 24, 22, 255))
    sheet.alpha_composite(frame, (10, 10))
    sheet.alpha_composite(Image.fromarray(arr, "RGBA"), (10 + 141, 10 + 17))
    for i, ch in enumerate("12"):
        d = read_rgba(os.path.join(OUT, "HanEventNotice_Digit%s.dds" % ch))
        sheet.alpha_composite(d, (10 + 163 - 14 + i * 14, 10 + 34))
    out = os.path.join(os.path.dirname(os.path.dirname(ROOT)), "Archive", "闪退", "_diag", "bookmark_notice_preview.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.convert("RGB").resize((sheet.width * 3, sheet.height * 3), Image.LANCZOS).save(out)
    print("preview:", out)


if __name__ == "__main__":
    main()
