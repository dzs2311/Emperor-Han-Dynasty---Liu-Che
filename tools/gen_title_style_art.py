# -*- coding: utf-8 -*-
"""Generate the 24x24 cinnabar seal icon (style A) from Seedream 5.5 dragon-head artwork.
Output: UI/Art/Notice/HanEventNotice_Seal.dds (24x24 RGBA, transparent outside the seal).
Run: python tools/gen_title_style_art.py
"""
from __future__ import annotations
import os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
MOD = os.path.join(ROOT, "大汉帝国 - 刘彻")
OUT = os.path.join(MOD, "UI", "Art", "Notice")
SEAL_SRC = os.path.join(HERE, "han_event_notice_seal.png")
SEAL_PX = 24
sys.path.insert(0, HERE)
from gen_han_popup_images import write_dds_rgba

def main():
    os.makedirs(OUT, exist_ok=True)
    im = Image.open(SEAL_SRC).convert("RGB").crop((330, 330, 1700, 1700)).resize((SEAL_PX, SEAL_PX), Image.LANCZOS)
    a = np.array(im, dtype=np.float32)
    lum = a.max(axis=2)
    alpha = np.clip((lum - 18.0) / 40.0, 0.0, 1.0)
    rgba = np.dstack([a, alpha * 255.0]).astype(np.uint8)
    write_dds_rgba(os.path.join(OUT, "HanEventNotice_Seal.dds"), rgba)
    print("wrote HanEventNotice_Seal.dds %dx%d" % (SEAL_PX, SEAL_PX))
    # preview on cream bamboo color
    bg = Image.new("RGBA", (SEAL_PX + 12, SEAL_PX + 12), (232, 214, 188, 255))
    bg.alpha_composite(Image.fromarray(rgba, "RGBA"), (6, 6))
    out = os.path.join(os.path.dirname(os.path.dirname(ROOT)), "Archive", "闪退", "_diag", "seal_24_preview.png")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bg.convert("RGB").resize((bg.width * 8, bg.height * 8), Image.LANCZOS).save(out)
    print("preview:", out)

if __name__ == "__main__":
    main()
