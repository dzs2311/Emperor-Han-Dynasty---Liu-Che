# 爵位 / 晋升图标 —— 原图与出图流程

> 这个文件夹把所有「晋升图标」相关的东西收在一处：**原图在哪、规格是什么、怎么出图、怎么校验**。
> 规格的唯一来源是 `spec/MERIT_ICON_PIPELINE.md`（工作区 `10_modprojects/han_assets/docs/` 里的同一份）。

## 目录

```
docs/merit_icons/
├── README.md                 ← 本文件
├── MASTERS.md                ← 24 张原图的路径清单（2048² 母图，不进 git）
├── spec/
│   └── MERIT_ICON_PIPELINE.md   ← 规格原文（尺寸、预制 alpha、DDS 头、坑）
├── base/                     ← 小体积基础素材（会随工程走）
│   ├── ball_glass_blue.png     蓝球（173²，圆铺满画布）
│   ├── plate32_dark.png        32 档军功底板（23²）
│   └── plate32_wugong.png      32 档武功底板
├── preview/
│   ├── masters_contact.png     24 张原图总览
│   └── tier_spec_check.png     各档「公士 vs 大夫」实测徽章像素（验证 ×0.85）
└── scripts/
    └── gen_merit_icons.py      唯一的出图脚本（严格按 spec）
```

原图本体在 `E:\CIV5MOD\10_modprojects\han_assets\merit_icons\final\`（每个 1.5–2 MB，2048² 透明 PNG），
**不复制进工程**，避免 git 膨胀；路径见 `MASTERS.md`。

## 规格（硬性）

| 档 | 背景 | 徽章 | 大夫 05–08 |
|---|---|---|---|
| 256 | 球 **170** 居中（四角 43 透明） | **149**（=172×0.87） | **127**（×0.85） |
| 128 | 球 **85** 居中（我们加的档，卡片主徽章用） | **74** | **63** |
| 64 | **无球** | **32**（64×0.50） | **27** |
| 45 | **无球** | **22**（45×0.50） | **19** |
| 32 | `plate32_*` **23@(4,4)** | **21** | **18** |
| 16 | **无球** | **8**（16×0.50） | **7** |

- 图集 8×8：**格 0–11 = 军功爵 12 级，格 12–22 = 武功爵 11 级**，其余格透明；
- DDS：未压缩 BGRA32 + 完整 mip 链，传统 128 字节头（`dwSize=124`、`caps=0x401008`）；
- 合成：**预乘 alpha** → alpha 用 BOX、RGB（已预乘）用 LANCZOS → 每次缩放后 `clamp RGB ≤ alpha`。

## 出图

```powershell
cd docs\merit_icons\scripts

# 只看每档每格的徽章像素（不写文件），用来核对是否守规格
python gen_merit_icons.py --check-only

# 正式出图（默认写到工程 Art\Icons）
python gen_merit_icons.py

# 先出到临时目录做 A/B，不动工程
python gen_merit_icons.py --out E:\CIV5MOD\.tmp\merit_rebuild

# 只重出某几档
python gen_merit_icons.py --tiers 32,64
```

脚本会打印每个档位的徽章尺寸，`--check-only` 的输出应正好是：

```
16 档：0:8 … 4:7 …      32 档：0:21 … 4:18 …
45 档：0:22 … 4:19 …     64 档：0:32 … 4:27 …
128 档：0:74 … 4:63 …    256 档：0:149 … 4:127 …
```

## 校验

```powershell
# 1) DDS 规格审计（alpha/mip/尺寸/命名）
python E:\CIV5MOD\21_art_tools\scripts\dds_audit.py <Art\Icons 目录>

# 2) 256 档结构核对：第 0 格 alpha bbox 应为 (43,43)-(212,212)，球径 170
#    格 4–7（大夫）徽章应比同档其它格小 15%
```

## 已知偏差（出图前先看）

1. **原图文件名与爵位名不一致**：`qing/09_五大夫`、`10_大庶长`、`11_关内侯` 这三张的名字
   和卡面用的爵名（9 右庶长 / 10 大上造 / 11 大庶长）对不上；图按顺序进格（8/9/10），
   **名字以 `NUMERIC_SPEC.md` 为准**，出图不受影响，但换图时要按格位对，不要按文件名对。
2. 原版/VP 的 32 档底板都是 **23 落在 32 格里**（VP 实测 bbox 23×23，偏移 (4,5)），
   所以 32 格之间**天然有 8px 缝**；要贴合只能靠 Stack 的**负 Padding**（原版 UnitPanel 用 -7），
   不是把底板改大。
3. 我们额外用了 **128 档**（原版规格里只有 16/32/45/64/256），按 256 档等比减半（球 85 / 徽章 74）。
---

> **标准流程入口**：E:\\CIV5MOD\\10_modprojects\\han_assets\\docs\\ICON_STANDARD_PIPELINE\\README.md
> （原图 → PSD → 切格 → DDS → 校验 的完整规范、脚本与坑，都在那个文件夹）
