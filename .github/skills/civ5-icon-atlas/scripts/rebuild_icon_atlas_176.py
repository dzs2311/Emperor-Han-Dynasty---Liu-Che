#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""从干净源重新切出 Han_IconAtlas（256 档基础圆盘 176 px）。

为什么需要重切：
  2026-12-07 的三馆重建（ae6a6ca）把半透明边缘的 RGB 压暗/重复预乘了，暗边已经烙进
  256 图集；只对成品做 RGB 修补无法恢复被压暗的不透明边缘像素。正确做法是从未被污染的
  源重新切图。

源：
  - idx 0–19：commit e090cf8（三馆重建之前）的 Han_IconAtlas256.dds。它的外沿直通色与内部
    一致（干净），画面与现行一致。逐图标拟合原圆盘，绕圆心等比放大到半径 88.0（直径 176）
    并居中到格子正中。
  - idx 20–22（洛阳武库 / 麒麟阁 / 尚方）：用 1024/1600 母图整图缩到 176×176 居中，
    再用 16×16 超采样的解析圆（R=88.0）生成干净 alpha 并预乘。
  - 128/80/64/45/32 档由新的 256 母版下采样（预乘 RGB LANCZOS、alpha BOX、clamp RGB≤alpha）。
  - 写未压缩 BGRA32 + 完整 mip 链，并回读校验圆盘直径、圆心、alpha0-RGB、RGB≤alpha。

用法：
    python .github/skills/civ5-icon-atlas/scripts/rebuild_icon_atlas_176.py --out <临时目录>
    python .github/skills/civ5-icon-atlas/scripts/rebuild_icon_atlas_176.py      # 覆盖 Art/Icons
"""
from __future__ import annotations

import argparse
import subprocess
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

import normalize_disc_176 as nd

REPO_ROOT = Path(__file__).resolve().parents[4]
DEFAULT_OUT = REPO_ROOT / "大汉帝国 - 刘彻" / "Art" / "Icons"
CLEAN_COMMIT = "e090cf8ff74d1d07fe2f0db134647faa3dea1cf9"
ATLAS_REL = "大汉帝国 - 刘彻/Art/Icons/Han_IconAtlas256.dds"
GRID = 8
SIZES = (256, 128, 80, 64, 45, 32)

# idx -> (母图相对 assets 的路径, 馆名)
THREE_HALLS = {
    20: ("05_出图记录/seedream/20261206_201654_gen.png", "洛阳武库"),
    21: ("05_出图记录/seedream/icon_qilin.png", "麒麟阁"),
    22: ("05_出图记录/seedream/icon_shangfang.png", "尚方"),
}


def load_clean_atlas(path: Path | None = None) -> np.ndarray:
    """载入干净的旧 256 图集（默认从 git 历史取，不依赖工作区旧文件）。"""
    if path is not None:
        return np.array(Image.open(path).convert("RGBA"))
    raw = subprocess.check_output(["git", "-C", str(REPO_ROOT), "show", f"{CLEAN_COMMIT}:{ATLAS_REL}"])
    with tempfile.NamedTemporaryFile(suffix=".dds", delete=False) as fh:
        fh.write(raw)
        tmp = Path(fh.name)
    try:
        return np.array(Image.open(tmp).convert("RGBA"))
    finally:
        tmp.unlink(missing_ok=True)


def circle_coverage(s: int, cx: float, cy: float, R: float, ss: int = 16) -> np.ndarray:
    """解析圆的像素覆盖率（ss×ss 超采样），像素中心在 (x+0.5, y+0.5)。"""
    xs = np.arange(s, dtype=np.float64) + 0.5
    ys = np.arange(s, dtype=np.float64) + 0.5
    XX, YY = np.meshgrid(xs, ys)
    cov = np.zeros((s, s), dtype=np.float64)
    offs = (np.arange(ss, dtype=np.float64) + 0.5) / ss - 0.5
    for oy in offs:
        for ox in offs:
            cov += ((XX + ox - cx) ** 2 + (YY + oy - cy) ** 2 <= R * R)
    return cov / (ss * ss)


def build_from_source_image(path: Path, target: float, s: int = 256) -> np.ndarray:
    """整图缩放居中 + 解析圆蒙版，返回预乘 RGBA（uint8）。"""
    im = Image.open(path).convert("RGB")
    w, h = im.size
    side = min(w, h)
    left, top = (w - side) // 2, (h - side) // 2
    im = im.crop((left, top, left + side, top + side))
    d = int(round(target))
    tile = np.array(im.resize((d, d), Image.LANCZOS)).astype(np.float64)
    rgb = np.zeros((s, s, 3), dtype=np.float64)
    off = (s - d) // 2
    rgb[off:off + d, off:off + d] = tile
    cov = circle_coverage(s, s / 2.0, s / 2.0, target / 2.0)
    alpha = np.clip(np.round(cov * 255.0), 0, 255).astype(np.uint8)
    pr = np.clip(np.round(rgb * cov[..., None]), 0, alpha[..., None]).astype(np.uint8)
    return np.dstack([pr, alpha])


def downscale_premult(cell: np.ndarray, s: int) -> np.ndarray:
    """把单个 256×256 预乘 RGBA 格子下采样到 s（RGB LANCZOS、alpha BOX、clamp RGB≤alpha）。"""
    rgb = Image.fromarray(cell[..., :3], "RGB").resize((s, s), Image.LANCZOS)
    al = Image.fromarray(cell[..., 3], "L").resize((s, s), Image.BOX)
    r = np.array(rgb, dtype=np.int32)
    a = np.array(al, dtype=np.int32)
    r = np.minimum(r, a[..., None])
    return np.dstack([r, a]).astype(np.uint8)


def make_tier(master: np.ndarray, s: int) -> np.ndarray:
    """由 256 母版（2048×2048）生成 s 档 8×8 图集。"""
    if s == 256:
        return master.copy()
    out = np.zeros((GRID * s, GRID * s, 4), np.uint8)
    for i in range(GRID * GRID):
        r, c = divmod(i, GRID)
        cell = master[r * 256:(r + 1) * 256, c * 256:(c + 1) * 256]
        if cell[..., 3].sum() == 0:
            continue
        out[r * s:(r + 1) * s, c * s:(c + 1) * s] = downscale_premult(cell, s)
    return out


def main() -> None:
    ap = argparse.ArgumentParser(description="从干净源重切 Han_IconAtlas（256 档圆盘 176 px）")
    ap.add_argument("--out", type=Path, default=DEFAULT_OUT)
    ap.add_argument("--target", type=float, default=176.0)
    ap.add_argument("--sizes", default=",".join(str(s) for s in SIZES))
    ap.add_argument("--clean-atlas", type=Path, default=None, help="干净的旧 256 图集路径（默认从 git 取 e090cf8）")
    args = ap.parse_args()
    sizes = [int(x) for x in args.sizes.split(",") if x.strip()]
    out_dir: Path = args.out
    out_dir.mkdir(parents=True, exist_ok=True)
    target256 = args.target
    R256 = target256 / 2.0

    clean = load_clean_atlas(args.clean_atlas)
    if clean.shape != (2048, 2048, 4):
        raise SystemExit(f"干净源图集尺寸异常: {clean.shape}")
    master = np.zeros((2048, 2048, 4), np.uint8)
    print(f"干净源: {'git ' + CLEAN_COMMIT[:10] if args.clean_atlas is None else args.clean_atlas}")
    print("--- idx 0–19：由干净旧图集等比放大到圆盘 176 ---")
    for i in range(20):
        r, c = divmod(i, GRID)
        cell = clean[r * 256:(r + 1) * 256, c * 256:(c + 1) * 256]
        if cell[..., 3].sum() == 0:
            raise SystemExit(f"干净源缺少 idx {i}")
        cx, cy, R, kept, total = nd.fit_disc(cell[..., 3].astype(np.float64) / 255.0, 256)
        k = R256 / R
        new = nd.resample_cell(cell, 256, cx, cy, k)
        master[r * 256:(r + 1) * 256, c * 256:(c + 1) * 256] = new
        ncx, ncy, nR, _, _ = nd.fit_disc(new[..., 3].astype(np.float64) / 255.0, 256)
        print(f"  idx{i:2d}: 原 D={2 * R:7.3f}  k={k:.5f}  -> 新 D={2 * nR:7.3f}  圆心=({ncx:.2f},{ncy:.2f})  拟合点 {kept}/{total}")
    print("--- idx 20–22：由母图重新圆形裁切 ---")
    for i, (rel, name) in THREE_HALLS.items():
        p = REPO_ROOT / "assets" / rel
        if not p.is_file():
            raise SystemExit(f"缺少三馆母图: {p}")
        r, c = divmod(i, GRID)
        cell = build_from_source_image(p, target256, 256)
        master[r * 256:(r + 1) * 256, c * 256:(c + 1) * 256] = cell
        ncx, ncy, nR, kept, total = nd.fit_disc(cell[..., 3].astype(np.float64) / 255.0, 256)
        print(f"  idx{i:2d} {name}: 母图 {p.name}  -> 新 D={2 * nR:7.3f}  圆心=({ncx:.2f},{ncy:.2f})")

    print("--- 输出各档 ---")
    for s in sizes:
        arr = make_tier(master, s)
        path = out_dir / f"Han_IconAtlas{s:03d}.dds"
        mips = nd.write_dds(path, arr)
        w, h, mm, bad0, bad1 = nd.check_dds(path)
        target_d = target256 * s / 256.0
        ds = []
        for i in range(23):
            r, c = divmod(i, GRID)
            a = arr[r * s:(r + 1) * s, c * s:(c + 1) * s, 3].astype(np.float64) / 255.0
            _, _, R, _, _ = nd.fit_disc(a, s)
            ds.append(2 * R)
        print(f"  [{s:3d}] {w}x{h} mips={mips} bad0={bad0} bad1={bad1} | 目标 D={target_d:7.3f} | 实测 {min(ds):7.3f}~{max(ds):7.3f} | 最大偏差 {max(abs(d - target_d) for d in ds):.3f}")
        if bad0 or bad1:
            raise SystemExit(f"{path.name} 校验失败")
    print("完成。")


if __name__ == "__main__":
    main()
