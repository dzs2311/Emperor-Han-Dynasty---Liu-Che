# 大汉帝国 · 刘彻 — 设计文档索引

> 最后整理：2026-12-07

本目录存放各子系统的设计文档，按系统分目录。
`docs/` 根目录原有的文档（`CHRONICLE_DESIGN.md`、`HOU_DESIGN.md`、`MERIT_UI_PLAN.md` 等）保持原位。

---

## 目录结构

```
docs/
├─ 01_总体/            ROADMAP、HANDOFF、NUMERIC_SPEC、UI_GEOMETRY、DESIGN(总览)
├─ 02_编年与事件/       EVENTS_SYSTEM_DESIGN（本仓）、EVENTS_44/55 表与诗库、艺术提示词
├─ 03_功勋与爵位/       MERIT_SYSTEM_DESIGN（本仓）、12 阶设计、武功爵、士四级、UI 规格、图标管线
├─ 04_SP适配/          SPV11 城邦与间谍评估、威望与城邦UA增强设计、晋升能力、单位面板参考
├─ 05_参考手册/        原版/VP/SP 的单位与晋升全表、图标解剖
├─ 06_美术管线/        Seedream 5.5 出图规范
├─ 07_秘府宝物/        MIFU_RELICS_DESIGN（本仓）
├─ 08_都护府/          DUHU_DESIGN（本仓）
├─ CHRONICLE_DESIGN.md 编年界面设计（原有）
├─ HOU_DESIGN.md       侯国设计（原有）
├─ HOU_DATA.md         侯国数据说明（原有）
├─ MERIT_UI_PLAN.md    爵位 UI 方案（原有）
├─ merit_icons/        爵位图标母图与脚本（原有）
└─ proto/              界面原型 HTML（原有）
```

---

## 按系统查文档

| 系统 | 主要文档 |
|---|---|
| **总体路线** | `01_总体/ROADMAP.md`、`01_总体/HANDOFF.md` |
| **数值总表** | `01_总体/NUMERIC_SPEC.md` |
| **编年 / 纪年** | `CHRONICLE_DESIGN.md`、`01_总体/UI_GEOMETRY.md` |
| **历史事件（53 条）** | `02_编年与事件/EVENTS_SYSTEM_DESIGN.md`、`EVENTS_55_PLAN.md`、`EVENTS_55_POETRY.md` |
| **功勋 / 爵位** | `03_功勋与爵位/MERIT_SYSTEM_DESIGN.md`、`MERIT_12_DESIGN_PLAN.md`、`MERIT_WUGONG_11_DESIGN.md`、`MERIT_UI_SPEC.md` |
| **秘府 / 宝物** | `07_秘府宝物/MIFU_RELICS_DESIGN.md` |
| **都护府** | `08_都护府/DUHU_DESIGN.md` |
| **侯国** | `HOU_DESIGN.md`、`HOU_DATA.md` |
| **大汉总览 / HUD** | `01_总体/DESIGN.md`、`01_总体/UI_GEOMETRY.md` |
| **SP V11 适配** | `04_SP适配/SPV11_城邦与间谍适配评估.md`、`04_SP适配/SPV11_威望与城邦UA增强_设计.md` |
| **美术 / 图标** | `06_美术管线/SEEDREAM55_SKILL.md`、`03_功勋与爵位/MERIT_ICON_PIPELINE.md`、`05_参考手册/VP_ICON_ANATOMY_3LAYERS.md` |

---

## 关键结论速查

### 依赖

汉 MOD **显式依赖** 两个 Mod（写在 `.civ5proj` 的 `<ModDependencies>`）：

| 依赖 | id | 版本 |
|---|---|---|
| `(1) CIV5MPDLL` | `a2969a0a-e4da-41cc-9e0b-19b29aa971d8` | ≥ 72（2026-12-26 最新正式版） |
| `(2) Super Power - Pillars of Sovereignty` | `f9b9c8aa-b6d1-4188-9239-c1de2207ab7c` | ≥ 11（当前正式版 v11.1，其 modinfo version 仍为 11） |

MPDLL 源码：`D:\Civ5Projects\SP\MPDLL`（`CvGameCoreDLL.vs2022.sln`）。

### 三条容易踩的硬约束

1. **每个 `InGameUIAddin` 是独立 Lua State** —— 用到的全局必须自己 `include`
2. **`Game` 的方法必须点号调用** `Game.X(...)`，冒号会让参数整体错位
3. **UI 纹理必须 BGRA32 + 完整 mip 链**（`texconv -m 0`），`-m 1` 会加载失败

### 数值

- 满功勋 = 战功 138 + 勤功 124 = **262**
- 时代阈值：`0 / 24 / 42 / 60 / 80 / 102 / 120 / 140 / 160 / 180 / 208`
- 秘府三馆：洛阳武库 3 槽、麒麟阁 4 槽、尚方 3 槽（每馆 ≤ 4，规避 SP 的 CityView 越界崩溃）

---

## 待办（设计已定、未实装）

| 项 | 文档 |
|---|---|
| 威望：爵位政策 + 秘府三馆加 `DiplomaticPrestige`（纯 SQL） | `04_SP适配/SPV11_威望与城邦UA增强_设计.md` §1.3 |
| 都护府增强城邦 UA（需改 MPDLL） | 同上 §2、`08_都护府/DUHU_DESIGN.md` §5 |
| 都护府范围的 63 城邦实测 | `08_都护府/DUHU_DESIGN.md` §3 |
