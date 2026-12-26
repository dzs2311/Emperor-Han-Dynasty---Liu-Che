#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Han_IconAtlas 基础圆盘归一化：每个图标按自身圆盘等比例缩放，256 档圆盘 = 176 px。

做法：
  0. 修复外沿发黑：早期重建把半透明边缘的 RGB 压暗/重复预乘了，导致直通色在边缘趋近 0。
     以 alpha==255 的不透明像素为种子，把直通色向 0<alpha<255 的外沿扩散（alpha bleed），
     再按 alpha 重新预乘；alpha 本身不改，所以圆盘直径/轮廓不受影响。原本就有深色描边的图标
     （镜框类）不受影响——它们的不透明边缘本来就是深色。
  1. 对每个非空格子，沿 1440 条射线取 alpha=0.5（50% 覆盖）的外沿交点，稳健拟合圆，
     自动剔除伸出圆盘之外的画面（例如乌孙弓骑兵的马头/长矛、玄女战机的机翼）。
  2. 当前圆盘直径 D -> 目标直径 target*s/256，缩放系数 k = target_s / D；
     以圆盘圆心为中心、一次性重采样到格子正中（预乘 alpha，LANCZOS，clamp RGB <= alpha）。
  3. 逐档处理 256/128/80/64/45/32，各档圆盘直径按 s/256 等比例（176 -> 88/55/44/30.94/22）。
  4. 写未压缩 BGRA32 + 完整 mip 链（与现行 Han_IconAtlas*.dds 头一致），并回读校验。

用法（在仓库根目录）：
    python .github/skills/civ5-icon-atlas/scripts/normalize_disc_176.py --out <临时目录>
    python .github/skills/civ5-icon-atlas/scripts/normalize_disc_176.py          # 覆盖 Art/Icons
    python .github/skills/civ5-icon-atlas/scripts/normalize_disc_176.py --dry-run
    python .github/skills/civ5-icon-atlas/scripts/normalize_disc_176.py --no-repair-rim
"""
from __future__ import annotations

import argparse
import os
import shutil
import struct
from pathlib import Path

import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parents[4]
DEFAULT_DIR = REPO_ROOT / "大汉帝国 - 刘彻" / "Art" / "Icons"
DEFAULT_SIZES = (256, 128, 80, 64, 45, 32)
GRID = 8


# ------------------------------------------------------------------ 圆盘测量
def _bilinear(a: np.ndarray, xs: np.ndarray, ys: np.ndarray) -> np.ndarray:
    """双线性采样；xs/ys 为边坐标（像素中心在 +0.5）。"""
    h, w = a.shape
    fx, fy = xs - 0.5, ys - 0.5
    x0 = np.floor(fx).astype(int)
    y0 = np.floor(fy).astype(int)
    x1, y1 = x0 + 1, y0 + 1
    valid = (x0 >= 0) & (y0 >= 0) & (x1 < w) & (y1 < h)
    x0c, x1c = np.clip(x0, 0, w - 1), np.clip(x1, 0, w - 1)
    y0c, y1c = np.clip(y0, 0, h - 1), np.clip(y1, 0, h - 1)
    wx, wy = fx - x0, fy - y0
    v = (a[y0c, x0c] * (1 - wx) * (1 - wy) + a[y0c, x1c] * wx * (1 - wy)
         + a[y1c, x0c] * (1 - wx) * wy + a[y1c, x1c] * wx * wy)
    return np.where(valid, v, 0.0)


def _fit_circle(pts: np.ndarray):
    x, y = pts[:, 0], pts[:, 1]
    sol, *_ = np.linalg.lstsq(np.c_[2 * x, 2 * y, np.ones(len(x))], x * x + y * y, rcond=None)
    cx, cy, c = sol
    return cx, cy, float(np.sqrt(c + cx * cx + cy * cy))


def fit_disc(alpha: np.ndarray, s: int, thr: float = 0.5):
    """稳健拟合基础圆盘。

    alpha: s×s，0..1。沿 1440 条射线取 alpha=thr 的最外交点；初始只用较内侧的一簇点
    （圆盘边缘）拟合，再按残差剔除伸出圆外的画面。返回 (cx, cy, R, 保留点数, 总点数)。
    """
    c0 = s / 2.0
    ang = np.deg2rad(np.arange(0.0, 360.0, 0.25))
    rs = np.arange(0.25 * s, 0.56 * s, 0.02)
    xs = c0 + np.cos(ang)[:, None] * rs[None, :]
    ys = c0 + np.sin(ang)[:, None] * rs[None, :]
    vals = _bilinear(alpha, xs, ys)
    pts, radii = [], []
    for k in range(len(ang)):
        idx = np.where(vals[k] >= thr)[0]
        if len(idx) == 0:
            continue
        j = int(idx.max())
        if j >= len(rs) - 1:
            continue
        a0, a1 = vals[k, j], vals[k, j + 1]
        r = rs[j] + (rs[j + 1] - rs[j]) * (a0 - thr) / (a0 - a1) if a0 != a1 else rs[j]
        radii.append(r)
        pts.append((c0 + r * np.cos(ang[k]), c0 + r * np.sin(ang[k])))
    pts = np.asarray(pts)
    radii = np.asarray(radii)
    if len(pts) < 50:
        raise RuntimeError("射线交点太少，无法拟合圆盘")
    tol = max(0.25, 0.6 * s / 256.0)
    keep = radii <= np.percentile(radii, 55)
    cx = cy = r = None
    for _ in range(12):
        cx, cy, r = _fit_circle(pts[keep])
        res = np.hypot(pts[:, 0] - cx, pts[:, 1] - cy) - r
        nk = np.abs(res) < tol
        if int(nk.sum()) < 50:
            break
        if np.array_equal(nk, keep):
            break
        keep = nk
    return float(cx), float(cy), float(r), int(keep.sum()), int(len(keep))


# ------------------------------------------------------------------ 重采样 / 写 DDS
def repair_edge_rgb(cell: np.ndarray) -> np.ndarray:
    """用不透明区（alpha==255）的直通色重建半透明外沿的 RGB，消除发黑。alpha 不变。

    输入/输出均为预乘 RGBA（uint8）。只改 0<alpha<255 且与不透明区连通的像素；
    与不透明区不连通的极低 alpha 噪点保持原样。
    """
    a = cell[..., 3].astype(np.float64)
    h, w = a.shape
    rgbp = cell[..., :3].astype(np.float64)
    known = a >= 255
    if not known.any():
        return cell
    C = np.zeros_like(rgbp)
    C[known] = rgbp[known]          # alpha==255：预乘值就是直通色
    target = a > 0
    unknown = target & ~known
    for _ in range(64):
        if not unknown.any():
            break
        acc = np.zeros_like(C)
        cnt = np.zeros((h, w), dtype=np.float64)
        kf = known.astype(np.float64)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dx == 0 and dy == 0:
                    continue
                ys = slice(max(0, dy), h + min(0, dy))
                xs = slice(max(0, dx), w + min(0, dx))
                yk = slice(max(0, -dy), h + min(0, -dy))
                xk = slice(max(0, -dx), w + min(0, -dx))
                acc[ys, xs] += C[yk, xk] * kf[yk, xk, None]
                cnt[ys, xs] += kf[yk, xk]
        fill = unknown & (cnt > 0)
        if not fill.any():
            break
        C[fill] = acc[fill] / cnt[fill][:, None]
        known |= fill
        unknown = target & ~known
    out = cell.copy()
    m = target & (a < 255) & known
    if m.any():
        pr = np.round(C[m] * (a[m, None] / 255.0))
        pr = np.clip(pr, 0, a[m, None])
        out[m, :3] = pr.astype(np.uint8)
    return out


def resample_cell(cell: np.ndarray, s: int, cx: float, cy: float, k: float) -> np.ndarray:
    """把 s×s 预乘 RGBA 格子绕圆盘圆心 (cx,cy) 放大 k 倍并居中到格子正中。"""
    half = (s / 2.0) / k
    box = (cx - half, cy - half, cx + half, cy + half)
    rgb = np.array(Image.fromarray(cell[..., :3], "RGB").resize((s, s), Image.LANCZOS, box=box),
                   dtype=np.float64)
    a = np.array(Image.fromarray(cell[..., 3], "L").resize((s, s), Image.LANCZOS, box=box),
                 dtype=np.float64)
    rgb = np.minimum(rgb, a[..., None])
    out = np.empty((s, s, 4), np.uint8)
    out[..., :3] = np.clip(np.round(rgb), 0, 255).astype(np.uint8)
    out[..., 3] = np.clip(np.round(a), 0, 255).astype(np.uint8)
    return out


def _downscale_premult(rgba: np.ndarray, w: int, h: int) -> np.ndarray:
    rgb = Image.fromarray(rgba[..., :3], "RGB").resize((w, h), Image.LANCZOS)
    a = Image.fromarray(rgba[..., 3], "L").resize((w, h), Image.BOX)
    pr = np.minimum(np.array(rgb, dtype=np.int32), np.array(a, dtype=np.int32)[..., None])
    return np.dstack([pr, np.array(a, dtype=np.int32)]).astype(np.uint8)


def _to_bgra(rgba: np.ndarray) -> np.ndarray:
    out = np.empty_like(rgba)
    out[..., 0] = rgba[..., 2]
    out[..., 1] = rgba[..., 1]
    out[..., 2] = rgba[..., 0]
    out[..., 3] = rgba[..., 3]
    return out


def write_dds(path: Path, base_rgba: np.ndarray) -> int:
    """未压缩 BGRA32（预乘 alpha）+ 完整 mip 链，头字段与现行 Han_IconAtlas*.dds 一致。"""
    h, w, _ = base_rgba.shape
    levels = [base_rgba]
    cur = base_rgba
    while min(cur.shape[0], cur.shape[1]) > 1:
        cur = _downscale_premult(cur, max(1, cur.shape[1] // 2), max(1, cur.shape[0] // 2))
        levels.append(cur)
    header = bytearray(128)
    header[0:4] = b"DDS "
    struct.pack_into("<I", header, 4, 124)
    struct.pack_into("<I", header, 8, 0xA1007)
    struct.pack_into("<I", header, 12, h)
    struct.pack_into("<I", header, 16, w)
    struct.pack_into("<I", header, 20, w * h * 4)
    struct.pack_into("<I", header, 24, 0)
    struct.pack_into("<I", header, 28, len(levels))
    struct.pack_into("<I", header, 76, 32)
    struct.pack_into("<I", header, 80, 0x41)
    struct.pack_into("<I", header, 88, 32)
    struct.pack_into("<I", header, 92, 0xFF0000)
    struct.pack_into("<I", header, 96, 0x00FF00)
    struct.pack_into("<I", header, 100, 0x0000FF)
    struct.pack_into("<I", header, 104, 0xFF000000)
    struct.pack_into("<I", header, 108, 0x401008)
    with open(path, "wb") as fh:
        fh.write(header)
        for lvl in levels:
            fh.write(_to_bgra(lvl).tobytes())
    return len(levels)


def check_dds(path: Path):
    """解析 DDS 全部 mip：返回 (w,h,mips,alpha0_RGB非0数,RGB>alpha+2数)。"""
    raw = path.read_bytes()
    w = struct.unpack("<I", raw[16:20])[0]
    h = struct.unpack("<I", raw[12:16])[0]
    mips = struct.unpack("<I", raw[28:32])[0]
    off, cw, ch = 128, w, h
    bad0 = bad1 = 0
    for _ in range(mips):
        n = cw * ch * 4
        lvl = np.frombuffer(raw[off:off + n], dtype=np.uint8).reshape(ch, cw, 4)
        rgb = lvl[..., :3].astype(np.int32)
        a = lvl[..., 3].astype(np.int32)
        bad1 += int((rgb.max(axis=2) > a + 2).sum())
        m = a == 0
        if m.any():
            bad0 += int((rgb[m].max(axis=1) > 0).sum())
        off += n
        cw, ch = max(1, cw // 2), max(1, ch // 2)
    return w, h, mips, bad0, bad1


def main() -> None:
    ap = argparse.ArgumentParser(description="Han_IconAtlas 基础圆盘归一化（256 档 = 176 px）")
    ap.add_argument("--src", type=Path, default=DEFAULT_DIR, help="现行图集目录（默认 Art/Icons）")
    ap.add_argument("--out", type=Path, default=None, help="输出目录（默认覆盖 src）")
    ap.add_argument("--target", type=float, default=176.0, help="256 档基础圆盘直径（px）")
    ap.add_argument("--sizes", default=",".join(str(s) for s in DEFAULT_SIZES))
    ap.add_argument("--dry-run", action="store_true", help="只测量并打印，不写文件")
    ap.add_argument("--no-repair-rim", action="store_true", help="不修复半透明外沿的发黑 RGB")
    args = ap.parse_args()
    sizes = [int(x) for x in args.sizes.split(",") if x.strip()]
    out_dir = args.out if args.out is not None else args.src

    src_arrays = {}
    for s in sizes:
        p = args.src / f"Han_IconAtlas{s:03d}.dds"
        im = Image.open(p).convert("RGBA")
        if im.size != (GRID * s, GRID * s):
            raise SystemExit(f"{p.name}: 尺寸 {im.size} 不是 {GRID * s}x{GRID * s}")
        src_arrays[s] = np.array(im)
    ref_s = max(sizes)
    ref = src_arrays[ref_s]
    indices = [i for i in range(GRID * GRID)
               if ref[(i // GRID) * ref_s:(i // GRID + 1) * ref_s,
                      (i % GRID) * ref_s:(i % GRID + 1) * ref_s, 3].sum() > 0]
    print(f"图集目录: {args.src}")
    print(f"非空图标: {len(indices)} 个，索引 {indices}")
    print(f"目标：{ref_s} 档基础圆盘 {args.target:g} px（alpha=0.5 外沿拟合直径），其余档位按 s/{ref_s} 等比例")
    print()

    if not args.dry_run:
        out_dir.mkdir(parents=True, exist_ok=True)

    reports = {}
    for s in sizes:
        base = src_arrays[s]
        out = np.zeros_like(base)
        target_d = args.target * s / ref_s
        rows = []
        for i in indices:
            r, c = divmod(i, GRID)
            cell = base[r * s:(r + 1) * s, c * s:(c + 1) * s]
            if cell[..., 3].sum() == 0:
                raise SystemExit(f"{s} 档缺少索引 {i}")
            if not args.no_repair_rim:
                cell = repair_edge_rgb(cell)
            cx, cy, R, kept, total = fit_disc(cell[..., 3].astype(np.float64) / 255.0, s)
            k = (target_d / 2.0) / R
            new = resample_cell(cell, s, cx, cy, k)
            out[r * s:(r + 1) * s, c * s:(c + 1) * s] = new
            # 回测新格子的圆盘
            ncx, ncy, nR, nkept, ntotal = fit_disc(new[..., 3].astype(np.float64) / 255.0, s)
            rows.append(dict(idx=i, cx=cx, cy=cy, d0=2 * R, k=k, d1=2 * nR,
                             c1x=ncx, c1y=ncy, kept=nkept, total=ntotal))
        reports[s] = rows
        worst = max(rows, key=lambda x: abs(x["d1"] - target_d))
        print(f"[{s:3d}] 目标圆盘 {target_d:7.3f} px | 原直径 {min(x['d0'] for x in rows):7.3f}~{max(x['d0'] for x in rows):7.3f}"
              f" | 放大 {min(x['k'] for x in rows):.4f}~{max(x['k'] for x in rows):.4f}"
              f" | 新直径 {min(x['d1'] for x in rows):7.3f}~{max(x['d1'] for x in rows):7.3f}"
              f" | 最大偏差 {abs(worst['d1'] - target_d):.3f} (idx {worst['idx']})")
        if not args.dry_run:
            p = out_dir / f"Han_IconAtlas{s:03d}.dds"
            mips = write_dds(p, out)
            w, h, mm, bad0, bad1 = check_dds(p)
            print(f"       -> {p}  {w}x{h}  mips={mips}  alpha0-RGB非0={bad0}  RGB>alpha+2={bad1}")
            if bad0 or bad1:
                raise SystemExit(f"{p.name} 校验失败")
    if args.dry_run:
        print("\n(dry-run，未写文件)")
        return
    print("\n256 档逐图标：")
    for x in reports[ref_s]:
        print(f"  idx{x['idx']:2d}  原 D={x['d0']:7.3f}  k={x['k']:.5f}  新 D={x['d1']:7.3f}  圆心=({x['c1x']:.2f},{x['c1y']:.2f})  拟合点 {x['kept']}/{x['total']}")
    print("\n完成。")


if __name__ == "__main__":
    main()
