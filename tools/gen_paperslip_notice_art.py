#!/usr/bin/env python3
"""Generate the paper-slip illustration for the event-count digits.

The count now sits on a small aged-paper slip that emerges from the right edge
of the bamboo scroll (like a paper slip tied onto the roll), instead of a
separate bookmark card.  Artwork: Seedream 5.5 (doubao-seedream-5-5-261028):
aged ivory parchment with a rolled left end tied by crimson silk cord and
deckled edges, matching the bamboo scroll's palette; no text. Black backdrop
removed.

Output: UI/Art/Notice/HanEventNotice_PaperSlip.dds  (74x26 RGBA, opaque paper)
Run: python tools/gen_paperslip_notice_art.py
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
SRC = os.path.join(HERE, "han_event_notice_paperslip.png")
SLIP_W, SLIP_H = 74, 26
sys.path.insert(0, HERE)
from gen_han_popup_images import write_dds_rgba  # noqa: E402


def main():
    os.makedirs(OUT, exist_ok=True)
    im = Image.open(SRC).convert("RGB").crop((320, 225, 2680, 1095))
    a = np.array(im, dtype=np.float32)
    lum = a.max(axis=2)
    alpha = np.clip((lum - 10.0) / 35.0, 0.0, 1.0)
    rgba = np.dstack([a, alpha * 255.0])
    src = Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")
    slip = src.resize((SLIP_W, SLIP_H), Image.LANCZOS)
    write_dds_rgba(os.path.join(OUT, "HanEventNotice_PaperSlip.dds"), np.array(slip))
    print("wrote HanEventNotice_PaperSlip.dds %dx%d" % (SLIP_W, SLIP_H))

    # Preview: fully unrolled frame + paper slip emerging from its right edge + digits
    raw = open(os.path.join(OUT, "HanEventNotice_BambooFrames.dds"), "rb").read()
    w = int.from_bytes(raw[16:20], "little")
    h = int.from_bytes(raw[12:16], "little")
    atlas = np.frombuffer(raw, np.uint8, offset=128).reshape(h, w, 4)
    frame = Image.fromarray(atlas[:, 25 * 137:26 * 137, [2, 1, 0, 3]], "RGBA")

    def read_rgba(path):
        r = open(path, "rb").read()
        hh = int.from_bytes(r[12:16], "little")
        ww = int.from_bytes(r[16:20], "little")
        arr = np.frombuffer(r, np.uint8, offset=128).reshape(hh, ww, 4)
        return Image.fromarray(arr[..., [2, 1, 0, 3]], "RGBA")

    sheet = Image.new("RGBA", (240, 100), (20, 24, 22, 255))
    sheet.alpha_composite(frame, (10, 10))
    slip_left = 3 + 137 - 10  # NoticeRoot x of paper slip
    sheet.alpha_composite(slip, (10 + slip_left, 10 + 31))
    center = slip_left + 44
    for i, ch in enumerate("12"):
        d = read_rgba(os.path.join(OUT, "HanEventNotice_Digit%s.dds" % ch))
        sheet.alpha_composite(d, (10 + center - 14 + i * 14, 10 + 34))
    out = os.path.join(os.path.dirname(os.path.dirname(ROOT)), "Archive", "闪退", "_diag", "paperslip_notice_preview.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.convert("RGB").resize((sheet.width * 3, sheet.height * 3), Image.LANCZOS).save(out)
    print("preview:", out)


if __name__ == "__main__":
    main()
