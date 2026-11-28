#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""军功爵 / 武功爵晋升图标 —— 标准出图脚本（唯一入口）

流程（详见 docs/ICON_STANDARD_PIPELINE/）：
    母图 2048² → 裁内容 → 预乘 → **线性光 + 精确面积等比降采样**
    → 边缘锐化 + 对比 → 细线补偿 + 1px 内描边（16 档关）
    → 压到底板/球上 → 8×8 图集 → 未压缩 BGRA + 完整 mip

档位规格（按 Vox Populi 实测比例修正）：
    16 : 徽章 12        32 : 底板 23@(4,4) + 徽章 21
    45 : 徽章 28        52 : 徽章 32
    64 : 徽章 40        80 : 徽章 50
    96 : 徽章 60       128 : 球 85 + 徽章 80
   256 : 球 170 + 徽章 149
    大夫档（05–08）徽章一律 ×0.85

32 档底板按「阶」上色（保留原版高光带）：
    军功：士 深蓝 / 大夫 钢灰 / 卿 深紫 / 侯 深朱
    武功：士 深青 / 大夫 深铜 / 卿 深靛（军卫属卿段）

用法：
    python gen_merit_icons.py                 # 全部档位 → 工程 Art\\Icons
    python gen_merit_icons.py --out <目录>     # 出到别处对比
    python gen_merit_icons.py --tiers 32,64   # 只出某几档
    python gen_merit_icons.py --check-only    # 只打印每档徽章尺寸
    python gen_merit_icons.py --flat-plates   # 32 档用统一深蓝/深青底板（不分阶）
"""
import argparse
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
DOCS = os.path.dirname(HERE)                       # docs/merit_icons
BASE = os.path.join(DOCS, "base")
MASTER_ROOT = r"E:\CIV5MOD\10_modprojects\han_assets\merit_icons\final"
ORIG_BASE = r"E:\CIV5MOD\10_modprojects\han_assets\merit_icons\base"
DEFAULT_OUT = (r"D:\Civ5Projects\Civilizations\Han_Liuche\大汉帝国 - 刘彻"
               r"\Art\Icons")

MIL = [
    ("shi", "01_公士"), ("shi", "02_上造"), ("shi", "03_簪袅"), ("shi", "04_不更"),
    ("dafu", "05_大夫"), ("dafu", "06_官大夫"), ("dafu", "07_公乘"), ("dafu", "08_五大夫"),
    ("qing", "09_右庶长"), ("qing", "10_大上造"), ("qing", "11_大庶长"),
    ("hou", "12_列侯"),
]
WU = [("wugong", "%02d_%s" % (i, n)) for i, n in enumerate(
    ["造士", "闲舆卫", "良士", "元戎士", "官首", "秉铎", "千夫", "乐卿", "执戎", "政戾庶长", "军卫"], start=1)]

DAFU_CELLS = {4, 5, 6, 7}

# 32 档专用：底板压暗 + 徽记按线提亮（A+B，2026-11-29 实测）
PLATE_DARK = 0.78
def badge_boost(idx):
    if idx >= 12:
        return 1.08, 1.10          # 武功（铜）提亮提纯
    if idx in DAFU_CELLS:
        return 1.05, 1.00          # 军功·大夫（银）
    if idx < 4:
        return 1.02, 1.02          # 军功·士（金）
    return 1.00, 1.00
DAFU_SHRINK = 0.85

# 档位 → (球/底板, 徽章, 锐化, 对比, 内描边)
TIERS = {
    16:  (0,   12,  0.5, 1.08, False),
    32:  (23,  21,  0.8, 1.12, True),
    45:  (0,   28,  0.7, 1.10, True),
    52:  (0,   32,  0.6, 1.09, True),
    64:  (0,   40,  0.5, 1.08, True),
    80:  (0,   50,  0.5, 1.06, True),
    96:  (0,   60,  0.4, 1.05, True),
    128: (85,  80,  0.3, 1.00, False),
    256: (170, 149, 0.2, 1.00, False),
}

MIL_STAGE = {"士": (36, 56, 79), "大夫": (44, 51, 62), "卿": (58, 44, 74), "侯": (76, 32, 28)}
WU_STAGE = {"士": (30, 66, 57), "大夫": (66, 50, 26), "卿": (44, 40, 72), "侯": (76, 32, 28)}
MIL_SEGS = ["士"] * 4 + ["大夫"] * 4 + ["卿"] * 3 + ["侯"]
WU_SEGS = ["士"] * 4 + ["大夫"] * 3 + ["卿"] * 4   # 军卫属卿段；列侯为共用顶点，不单设侯段


# ---------------- 预乘与合成 ----------------
def premultiply(im):
    a = np.array(im.convert("RGBA")).astype(np.float64) / 255.0
    return np.dstack([a[:, :, :3] * a[:, :, 3:4], a[:, :, 3:4]])


def resize_premul(pm, w, h):
    alpha = Image.fromarray((pm[:, :, 3] * 255).astype(np.uint8), "L").resize((w, h), Image.BOX)
    rgb = Image.fromarray((pm[:, :, :3] * 255).astype(np.uint8), "RGB").resize((w, h), Image.LANCZOS)
    a = np.array(alpha).astype(np.float64) / 255.0
    c = np.array(rgb).astype(np.float64) / 255.0 * a[:, :, None]
    return np.dstack([np.minimum(c, a[:, :, None]), a])


def over(bottom, top):
    a = top[:, :, 3:4]
    rgb = top[:, :, :3] + bottom[:, :, :3] * (1 - a)
    al = a + bottom[:, :, 3:4] * (1 - a)
    return np.dstack([np.minimum(rgb, al), al])


def crop_content(im):
    a = np.array(im)[:, :, 3]
    ys, xs = np.where(a > 8)
    return im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


# ---------------- 新缩放：线性光 + 面积精确 + 锐化 + 描边 ----------------
def srgb_to_lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def lin_to_srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def area_resize(pm, tw, th):
    h, w = pm.shape[:2]
    sat = np.zeros((h + 1, w + 1, 4), np.float64)
    sat[1:, 1:] = pm.cumsum(0).cumsum(1)
    out = np.zeros((th, tw, 4), np.float64)
    sy, sx = h / float(th), w / float(tw)
    for j in range(th):
        y0, y1 = j * sy, (j + 1) * sy
        iy0, iy1 = int(np.floor(y0)), min(h, int(np.ceil(y1)))
        for i in range(tw):
            x0, x1 = i * sx, (i + 1) * sx
            ix0, ix1 = int(np.floor(x0)), min(w, int(np.ceil(x1)))
            s = sat[iy1, ix1] - sat[iy0, ix1] - sat[iy1, ix0] + sat[iy0, ix0]
            out[j, i] = s / max(1e-6, (min(y1, iy1) - max(y0, iy0)) * (min(x1, ix1) - max(x0, ix0)))
    return out


def refine(arr, sharpen, contrast, outline):
    rgb = arr[:, :, :3].copy()
    a = arr[:, :, 3]
    edge = (a > 0.05) & (a < 0.95)
    if edge.any() and sharpen > 0:
        blur = np.array(Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))
                        .filter(ImageFilter.GaussianBlur(0.6))).astype(np.float64) / 255.0
        rgb = np.where(edge[..., None], np.clip(rgb + (rgb - blur) * sharpen, 0, 1), rgb)
    body = a > 0.5
    if body.any():
        rgb = np.where(body[..., None], np.clip((rgb - 0.5) * contrast + 0.5, 0, 1), rgb)
        mx = rgb.max(axis=2, keepdims=True)
        mn = rgb.min(axis=2, keepdims=True)
        sat = np.where(mx > 1e-4, (mx - mn) / np.maximum(mx, 1e-4), 0)
        boost = np.clip(0.55 - sat, 0, 0.20) / 0.55
        rgb = np.clip(rgb + (rgb - mn) * boost, 0, 1)
    if outline:
        m = a > 0.5
        if m.any():
            top = m & ~np.roll(m, 1, 0)
            left = m & ~np.roll(m, 1, 1)
            bottom = m & ~np.roll(m, -1, 0)
            right = m & ~np.roll(m, -1, 1)
            rgb[top | left] = np.clip(rgb[top | left] * 1.08, 0, 1)
            rgb[bottom | right] = np.clip(rgb[bottom | right] * 0.88, 0, 1)
    rgb = np.minimum(rgb, a[..., None])
    return np.dstack([rgb, a])


def apply_boost(arr, bright, sat_mul):
    a = arr[:, :, 3:4]
    if a.max() <= 0:
        return arr
    rgb = np.divide(arr[:, :, :3], np.maximum(a, 1e-6))
    rgb = np.clip(rgb * bright, 0, 1)
    mn = rgb.min(axis=2, keepdims=True)
    rgb = np.clip(mn + (rgb - mn) * sat_mul, 0, 1)
    out = np.dstack([rgb * a, a])
    out[:, :, :3] = np.minimum(out[:, :, :3], out[:, :, 3:4])
    return out


def resize_c4(pm, tw, th, sharpen, contrast, outline):
    a = pm[:, :, 3:4]
    rgb = np.divide(pm[:, :, :3], np.maximum(a, 1e-6))
    lin = srgb_to_lin(np.clip(rgb, 0, 1)) * a
    small = area_resize(np.dstack([lin, a]), tw, th)
    aa = small[:, :, 3:4]
    rgb_t = lin_to_srgb(np.divide(small[:, :, :3], np.maximum(aa, 1e-6)))
    return refine(np.dstack([np.minimum(rgb_t * aa, aa), aa]), sharpen, contrast, outline)


def fit(w, h, target):
    k = target / float(max(w, h))
    return max(1, int(round(w * k))), max(1, int(round(h * k)))


# ---------------- 底板按阶上色（保留高光带） ----------------
def tint_plate(path, rgb):
    im = Image.open(path).convert("RGBA")
    a = np.array(im).astype(np.float32)
    lum = 0.2126 * a[:, :, 0] + 0.7152 * a[:, :, 1] + 0.0722 * a[:, :, 2]
    body = lum[a[:, :, 3] > 8]
    mean = float(body.mean()) if body.size else 1.0
    k = lum / max(mean, 1e-3)
    out = np.zeros_like(a)
    for i in range(3):
        out[:, :, i] = np.clip(rgb[i] * k, 0, 255)
    out[:, :, 3] = a[:, :, 3]
    out = out / 255.0
    out[:, :, :3] = np.minimum(out[:, :, :3], out[:, :, 3:4])
    return out


# ---------------- DDS ----------------
def write_dds(path, mips):
    h, w, _ = mips[0].shape
    flags = 0x1 | 0x2 | 0x4 | 0x1000 | 0x20000 | 0x80000
    b = bytearray(b"DDS ")
    b += struct.pack("<I", 124) + struct.pack("<I", flags)
    b += struct.pack("<I", h) + struct.pack("<I", w)
    b += struct.pack("<I", w * h * 4) + struct.pack("<I", 0)
    b += struct.pack("<I", len(mips)) + b"\x00" * 44
    b += struct.pack("<I", 32) + struct.pack("<I", 0x41) + struct.pack("<I", 0)
    b += struct.pack("<I", 32) + struct.pack("<I", 0xFF0000) + struct.pack("<I", 0xFF00)
    b += struct.pack("<I", 0xFF) + struct.pack("<I", 0xFF000000)
    b += struct.pack("<I", 0x401008) + struct.pack("<I", 0) * 4
    assert len(b) == 128
    with open(path, "wb") as f:
        f.write(bytes(b))
        for m in mips:
            bgra = np.dstack([m[:, :, 2], m[:, :, 1], m[:, :, 0], m[:, :, 3]])
            f.write((np.clip(bgra, 0, 1) * 255).astype(np.uint8).tobytes())


def mip_chain(cell):
    out = [cell]
    cur, size = cell, cell.shape[0]
    while size > 1:
        size //= 2
        cur = resize_premul(cur, size, size)
        out.append(cur)
    return out


# ---------------- 主流程 ----------------
def load_master(group, name):
    return crop_content(Image.open(os.path.join(MASTER_ROOT, group, name + ".png")).convert("RGBA"))


def build(tier, check_only, out_dir, flat_plates):
    ball_px, badge_px, sharpen, contrast, outline = TIERS[tier]
    ball = premultiply(Image.open(os.path.join(BASE, "ball_glass_blue.png")))
    plate_mil = premultiply(Image.open(os.path.join(BASE, "plate32_dark.png")))
    plate_wu = premultiply(Image.open(os.path.join(BASE, "plate32_wugong.png")))

    stage_plates = {}
    if not flat_plates:
        k = PLATE_DARK if tier == 32 else 1.0
        for seg, rgb in MIL_STAGE.items():
            stage_plates[("MIL", seg)] = tint_plate(
                os.path.join(ORIG_BASE, "plate32_dark_orig.png"),
                tuple(int(c * k) for c in rgb))
        for seg, rgb in WU_STAGE.items():
            stage_plates[("WU", seg)] = tint_plate(
                os.path.join(ORIG_BASE, "plate32_wugong_orig.png"),
                tuple(int(c * k) for c in rgb))

    atlas = np.zeros((8 * tier, 8 * tier, 4), np.float64)
    sizes = []
    for idx, (group, name) in enumerate(MIL + WU):
        bsize = badge_px if idx not in DAFU_CELLS else max(1, int(round(badge_px * DAFU_SHRINK)))
        cell = np.zeros((tier, tier, 4), np.float64)

        if tier == 32:
            if stage_plates:
                key = "MIL" if idx < 12 else "WU"
                seg = (MIL_SEGS if idx < 12 else WU_SEGS)[idx if idx < 12 else idx - 12]
                plate = stage_plates[(key, seg)]
            else:
                plate = plate_mil if idx < 12 else plate_wu
            p = resize_premul(plate, ball_px, ball_px)
            off = (tier - ball_px) // 2
            cell[off:off + ball_px, off:off + ball_px] = p
        elif ball_px:
            b = resize_premul(ball, ball_px, ball_px)
            off = (tier - ball_px) // 2
            cell[off:off + ball_px, off:off + ball_px] = b

        m = load_master(group, name)
        bw, bh = fit(m.size[0], m.size[1], bsize)
        badge = resize_c4(premultiply(m), bw, bh, sharpen, contrast, outline)
        if tier == 32:
            b, sm = badge_boost(idx)
            badge = apply_boost(badge, b, sm)
        ox, oy = (tier - bw) // 2, (tier - bh) // 2
        sub = np.zeros_like(cell)
        sub[oy:oy + bh, ox:ox + bw] = badge
        cell = over(cell, sub)

        r, c = divmod(idx, 8)
        atlas[r * tier:(r + 1) * tier, c * tier:(c + 1) * tier] = cell
        sizes.append(bsize)

    if not check_only:
        os.makedirs(out_dir, exist_ok=True)
        path = os.path.join(out_dir, "Han_Merit_%d.dds" % tier)
        write_dds(path, mip_chain(atlas))
    return sizes


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=DEFAULT_OUT)
    ap.add_argument("--tiers", default="16,32,45,52,64,80,96,128,256")
    ap.add_argument("--check-only", action="store_true")
    ap.add_argument("--flat-plates", action="store_true")
    args = ap.parse_args()

    for tier in [int(t) for t in args.tiers.split(",") if t.strip()]:
        sizes = build(tier, args.check_only, args.out, args.flat_plates)
        if args.check_only:
            print("%-4d 球/底 %-3d 徽章 %-3d 大夫 %-3d 锐化 %.1f" %
                  (tier, TIERS[tier][0], TIERS[tier][1], sizes[4], TIERS[tier][2]))
        else:
            print("写出 Han_Merit_%d.dds（徽章 %d / 大夫 %d）" %
                  (tier, TIERS[tier][1], sizes[4]))


if __name__ == "__main__":
    main()
