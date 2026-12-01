# 设施（改良）资产完整构建规范

> 2026-12 侯国（列侯封邑）全过程沉淀。覆盖：**模型 → 贴图 → 骨骼/冒烟 → 贴花 → 图标 → ArtDefine 接线 → 验证**。
>
> 适用：任何 Civ5 改良设施（`IMPROVEMENT_*`）。汉 Mod 的侯国、驿馆、汉塞都按这份做。
>
> 配套技能：`civ5-model`（模型/骨骼）、`civ5-icon`（图标）、`civ5-icon-atlas`（图集排版）。

## 零、先看这张总览

```
                    ┌── 模型 ─────────────────────────────────┐
  外来 obj ─────────┤ ① 清理（清法线/三角化/EdgeSplit）        │
  (Humankind等)     │ ② 缩放 45 / UV 归一化 / 旋转 / 居中      │
                    │ ③ [可选] 加 FX 骨架（冒烟用）            │
                    └────────────────┬───────────────────────┘
                                     ▼
                              FBX（Blender 5.3 导出）
                                     ▼
                        NB2CLI --fbx-model → gr2
                                     ▼
                    ┌── 贴图 ─────────────────────────────────┐
  PBR 五通道 ───────┤ DIFF = albedo × AO（AO 在 alpha 通道！） │
  (Albedo/AO/       │ SREF = 高光色 + 光泽度（通常全黑）        │
   Metallic/        │ 焦黑版 = 去饱和+压暗+焦痕+余烬            │
   Roughness)       └────────────┬──────────────────────────┘
                                 ▼
                          texconv → DDS（-m 0 全 mip）
                                 ▼
                    ┌── fxsxml + ArtDefine + SQL ─────────────┐
                    │ 三状态：Constructed / Pillaged / (建造中)│
                    │ PortraitIndex + IconAtlas               │
                    └────────────┬──────────────────────────┘
                                 ▼
                    构建部署 → check_asset_reg → 进游戏验证
```

## 一、模型：obj → gr2

### 1.1 六个连环坑（每个都会让模型「不显示/发白/躺平/埋地」）

| # | 坑 | 症状 | 修法 |
|---|---|---|---|
| 1 | **OBJ 自带 custom split normals** | 大面积平滑渐变、发白、像白模；改 `shade_smooth`/`shade_auto_smooth`/`EdgeSplit` 全无效 | 导入后第一件事：`bpy.ops.mesh.customdata_custom_splitnormals_clear()` |
| 2 | `shade_auto_smooth` 的法线过不了 FBX | Blender 里对，导出就糊 | 用 **EdgeSplit modifier**（30°）几何拆边 |
| 3 | **fxsxml 没登记进 .civ5proj** | 模型完全不渲染、无报错 | 跑 `check_asset_reg.py` |
| 4 | 轴向错 | 模型躺平 | obj 的 Z 是高度，gr2 的 Z 也是高度 → 导入导出都用 Z-up，**净变换为零** |
| 5 | 原点错 | 只剩屋顶露出 / 完全看不见 | Civ5 把模型中心贴地块表面，几何全在 Z=0 之上 |
| 6 | 尺寸/UV | 过大 / 大片白色 | 缩到 XY 跨度 45；UV 逐面归一化到 0~1 |

### 1.2 标准流程（脚本）

```python
① bpy.ops.wm.obj_import(filepath=src, forward_axis="NEGATIVE_Y", up_axis="Z")
② bpy.ops.mesh.customdata_custom_splitnormals_clear()   # ★ 必须最先
③ normals_make_consistent(inside=False) + quads_convert_to_tris
④ EdgeSplit modifier(30°) + apply + shade_smooth
⑤ 缩放到 XY 跨度 45
⑥ UV 逐面归一化：每面整体平移 floor(面中心 uv) → 不撕裂
⑦ 绕 Z 旋转（可选，如 -150° 让门洞错开网格）
⑧ 居中 XY，主体底面 = -2.0（原版地基也略沉）
⑨ 导出 FBX(axis_forward="-Y", axis_up="Z", apply_unit_scale=False)
```

### 1.3 FBX → gr2 的两条路（**尺寸行为不同！**）

| 场景 | 命令 | 尺寸 |
|---|---|---|
| **无骨骼** | `--fbx-model <fbx> <gr2> BuildingShader <材质名> --tex DIFF [SREF]` | **×100**，需 `--scale-mesh all 0.01` |
| **带骨骼** | 同上 | **不乘**，尺寸天然正确，**不要 scale-mesh**（会破坏蒙皮） |

验收（读 nb2）：`X ±25` 左右、`Z -2 ~ 26` 表示正确。

### 1.4 贴图绑定在 gr2 的材质里，不在 fxsxml

```powershell
# 查材质
NexusBuddy2.exe --gsd <gsd> --list-textures model.gr2
# 多 mesh 分别绑材质（主体 BuildingShader + 贴花 LandmarkShader）
NexusBuddy2.exe --gsd <gsd> --fbx-multi in.fbx out.gr2 spec.txt
# spec 每行：<mesh前缀>|<shader 或 @ref.gr2#材质名>|<材质名>|<diff>|<sref>
```

## 二、贴图：PBR → Civ5 DDS

### 2.1 Humankind / Civ6 的通道布局（最容易错）

```
AlbedoTransparency : RGB = 颜色（本来就偏暖，不要调色）  A = 透明度
AmbientOcclusion   : RGB 恒 255，★AO 的真实值在 ALPHA 通道
Metallic           : RGB 恒 255，值在 ALPHA
Roughness          : RGB 恒 255，值在 ALPHA
```

> **用 `convert("L")` 读 AO 会得到全 255**（等于没做 AO）。必须 `np.array(im.convert("RGBA"))[:,:,3]`。

### 2.2 DIFF 配方

```python
ao   = RGBA(AO)[:, :, 3] / 255.0            # ★ 从 alpha 读
img  = albedo_rgb * (0.55 + 0.45 * ao)       # AO 乘算，出体积感
img *= 1.06                                  # 亮度还原
img  = S曲线(img, 0.15)                       # 提对比
img  = 饱和度(img, 1.12)                      # +12%
```

参考数值（原版改良 DIFF 实测）：
```
fort_mid_diff      512²  RGB 均值 58   中位 54
norman_fort_diff   512×256 RGB 均值 84
亚洲村落            2048²  RGB 均值 92
```
**不要为了"对齐原版"而压暗到 58** —— 我们的模型细节更少，压暗就死黑。取 85~95。

### 2.3 SREF 配方

| 用途 | 值 |
|---|---|
| 完全无高光（推荐，最稳） | **RGB 0 / A 0**，64×64 即可 |
| 有微弱高光 | RGB 85 / A 252（对齐原版 fort_mid_sref） |

**A 通道 = 高光锐度**，不是透明度。A=40 会把高光糊满整面 → 整体泛白。

### 2.4 焦黑（被劫掠）配方

```python
img = 去饱和(albedo, 0.45)          # 保留 45% 原色 → 能分辨材质
img *= (0.62 + 0.38 * ao)           # ★ 保留 AO，这是结构的来源
img *= 0.62                          # 整体压暗
img *= (1 - 焦痕斑块 * 0.55)         # 低频噪声，局部焦黑（不要全局）
img *= (1 - 底部加重 * 0.28)         # 火从下烧
img += 余烬高光                      # 高频噪声峰值 +120，把 max 推到 200+
```

| | RGB 均值 | 中位 | 范围 |
|---|---|---|---|
| 原版 `pl_fort_mid_diff` | 34 | 29 | 0~206 |
| **我们的焦黑（可用）** | **63** | **58** | **5~255** |
| ❌ 压太狠的版本 | 33 | 32 | 0~162（一片死黑，结构消失） |

**教训**：数值对齐原版不等于视觉正确。原版是「暗底+亮高光」的高对比，我们是「全暗」→ 必须提亮。

### 2.5 DDS 输出铁律

```powershell
texconv -f BC1_UNORM -m 0 -y -o <dir> in.png    # DIFF / H 图（无 alpha）
texconv -f BC3_UNORM -m 0 -y -o <dir> in.png    # SREF / DECAL（要 alpha）
```

- **`-m 1` 只出 1 级 mip，`-m 0` 才是全链**（缺 mip → 远处闪烁、摩尔纹）
- 验 mip 数：2048→12、1024→11、512→10、360→9、256→9、64→7
- 图标图集是 **未压缩 BGRA32**（`pfFlags=0x41, bitcount=32`），不是 DXT

## 三、骨骼与冒烟（被劫掠状态）

### 3.1 原版结构（实测 pl_fort_mid / pl_anc_academy）

```
RootBone（= gr2 的 model 名，如 "Building" / "PL Fort MID"）
├── Material
└── Scene Root
    └── FX_PillagedSmoke      ← 冒烟挂点
```

### 3.2 fxsxml 三件套

```xml
<DecisionTree file="StaticLandmarkDecisionTree.ddtxml" source="Tool" />
<BoneUsage>
  <Bone name="FX_PillagedSmoke" />
</BoneUsage>
<TimedTrigger file="FX_Triggers_PL_Fort_MID.ftsxml" source="Tool"
              model="<gr2 的 model 名>" state="0,1,2,3" />
```

★ `model=` 填 **model 名**（不是骨骼名）。
★ `FX_Triggers_PL_Fort_MID.ftsxml` 是**原版现成的**，直接引用，不用自己做。

### 3.3 加骨骼的两个致命坑

**坑 1：`parent_set(type="ARMATURE_NAME")` 只建空顶点组，不赋权重**

```python
# ❌ 错误：组已存在 → 权重从未添加 → 导出后权重全 0 → 蒙皮矩阵退化 → 顶点塌成 (0,0,0)
bpy.ops.object.parent_set(type="ARMATURE_NAME")
if "HouguoBody" not in vgs:
    vg.add(...)

# ✅ 正确：手动建组赋权重
vg = main.vertex_groups.new(name="Houguo")
vg.add(list(range(len(verts))), 1.0, "REPLACE")
mod = main.modifiers.new("Armature", "ARMATURE")
mod.object = arm_obj
main.parent = arm_obj
```

**坑 2：带骨骼的 gr2 绝对不能 `--scale-mesh`**

| | 缩放后 | 不缩放 |
|---|---|---|
| X 跨度 | ±0.3 ❌ | **±25.2 ✓** |
| Z | 0~0.3 ❌ | **-2.0~26.2 ✓** |

FBX 导出带骨架时不会乘 100，尺寸天然正确；`--scale-mesh` 会破坏 bind pose。

**导出前必检**：
```python
zero = sum(1 for v in verts if sum(g.weight for g in v.groups) < 0.01)
print("权重为 0 的顶点:", zero)   # 必须是 0
```

### 3.4 正常态也要带骨骼（保持一致）

岳飞的 B 和 PL 两个 gr2 都是 4 骨结构，但：
- `_B.fxsxml` **不含** DecisionTree/TimedTrigger/BoneUsage
- `_PL.fxsxml` **含**三件套

## 四、地面贴花（decal）

### 4.1 六条硬规则

| # | 规则 | 违反后果 |
|---|---|---|
| 1 | **必须借用原版材质实例**：spec 写 `@<原版gr2>#Standard_7` | alpha 混合失效，贴花被不透明绘制，**可见边界就是矩形本身** |
| 2 | `#1` 槽必须填 H 图（`HeightTextureMap`） | 留空 → 光照异常 → 地面黑斑 |
| 3 | 贴花平面 **Z = 0**，主体底面 **Z 略负** | 做成「中心在原点」→ 一半埋地下 |
| 4 | alpha 在**距边缘 15~20%** 处归零 | BC3 压缩黑晕 + 地形穿插 → 黑缝 |
| 5 | 形状用**圆**不用超椭圆 | 圆角方看着就是方框 |
| 6 | 颜色要**淡且暗**（RGB 104 / alpha 峰值 85） | 亮土黄补丁 → 边界一亮一绿，接缝极明显 |

### 4.2 无混合时的诊断特征

如果看到的贴花边界**是直方角、大小等于平面尺寸**，说明 alpha 完全没生效 —— 检查材质来源，不要浪费时间调 alpha/颜色/尺寸。

### 4.3 侯国最终决定：不要贴花

贴花在 Civ5 里维护成本高（材质借用 + H 图 + alpha 曲线 + 与地形穿插），收益有限。
侯国改为**用镜像几何沉到地下当地基**，效果更稳。

## 五、裙边（解决地形起伏悬空）

### 5.1 原理

```
        ┌─────────┐  ← 地面 Z=0
   ─────┘         └─────
        │ 裙边    │  ← 平时埋地下看不见
        │ 6~8 单位 │     坡地露出 = 城墙根/地基
        └─────────┘
```

### 5.2 沿真实底部轮廓生成（不是造方框！）

```python
# ① 取底面附近顶点
zmin = min(v.co.z for v in bm.verts)
cand = [v for v in bm.verts if v.co.z <= zmin + BOTTOM_EPS]

# ② 只要「两端都在底部集合内」的原有边
ring_edges = [e for e in bm.edges
              if e.verts[0] in cand and e.verts[1] in cand]

# ③ 每条边挤出四边形，向下 SKIRT_DEPTH
```

### 5.3 UV 三个失败方案与最终解

| 方案 | 问题 |
|---|---|
| 上下顶点共用 UV | UV 高度为 0 → 纵向无限拉伸 |
| 向下梯度外推 | 出 UV 岛 → 采到图集里别的建筑 |
| 逐顶点 `floor()` 回绕 | 相邻顶点一个 0.99 一个 0.01 → UV 反向跨越整图 → 斜向三角色块 |
| **纯色块（182,182,182）** | 与墙面不连贯（但绝对不出错） |

**最终选择：纯色块**。原因：模型底部是散片几何（上千条边界边），带图案的 UV 在相邻面之间必然有接缝，无法通过算法消除。

采样区必须**实测 σ**：
```python
# 之前的"纯色区" σ=153（强渐变）→ 每个面颜色不同 → 看起来像色块
# 实测最纯的 8×8 块：σ=3.3
```

### 5.4 更简单的替代：镜像几何

侯国最终用了这招：把整个模型沿 Z 镜像一份沉到地下（镜像轴 Z=-2），
地下部分自然充当裙边，零额外 UV 工作量。**推荐优先考虑这个方案。**

## 六、图标

### 6.1 先确认是哪种语法

| 类型 | 长相 | 用途 |
|---|---|---|
| **改良设施肖像** | **深蓝球 + 浅色 3D 微缩** | `Improvements.PortraitIndex/IconAtlas` |
| 工人建造动作 | **透明底 3D 微缩，无球** | `Builds.IconIndex/IconAtlas` |

### 6.2 先转储图集，别急着画

```python
# 把图集所有非空格转出来看
for idx in range(64):
    sub = atlas[r*cell:(r+1)*cell, c*cell:(c+1)*cell]
    if sub[:,:,3].mean() > 5: print(idx, ...)
```

侯国的教训：**图集里本来就有现成的蓝球版图标**（#18 驿站 / #19 汉塞），
我费了一整轮做渲染，其实只需改 `PortraitIndex`。

### 6.3 蓝球模板（现成）

```
E:\CIV5MOD\10_modprojects\han_assets\docs\ICON_STANDARD_PIPELINE\samples\ball_glass_blue.png
  173×173，正好是 256 档的 2/3
```

合成配方：
```python
BALL_SZ = 172              # = 2/3 × 256
MODEL_RATIO = 0.72         # 主体相对球径
OUTLINE = 3px, RGB(18,22,34), 强度 1.0
# 模型提亮：gamma 0.72 → S曲线 0.16 → 高光拉伸 0.30（把 0.75 以上推到 1.0）
```

验收数值（与原版 i024 对比）：

| 分位 | 我们 | 原版 |
|---|---|---|
| P25 | 116 | 112 |
| P50 | 144 | 131 |
| P75 | 175 | 237 |
| P95 | **247** | **255** |

### 6.4 图标模型渲染要点

- 视角：**22° 仰角 + 方位角扫描**（8 个方向各渲一张，挑最好）
- 让**主要特征（门洞、正门）朝画面右下**
- 主光跟随相机旋转（否则视角一转就是背光，模型发黑）
- **相机要拉远** —— 太近会把模型裁到画面边界
- 需要 AO 层次就用 **Cycles**（EEVEE 无 AO，画面发平）

### 6.5 插入图集（未压缩 BGRA32）

```python
# 读：v[2]=Height, v[3]=Width, v[6]=MipCount，格式 pfFlags=0x41 bitcount=32
# 写：标准 128 字节头，flags=0x1|0x2|0x4|0x1000|0x20000|0x80000，caps=0x401008
# 缩放：alpha 用 BOX，RGB 用 LANCZOS，每次 clamp RGB<=alpha
```

**索引必须先审计全部占用**（不只是改良，还有建筑/单位/旗帜）：
```powershell
python E:\CIV5MOD\.tmp\audit_atlas_full.py
```

### 6.6 工人建造动作图标

原版伟人设施**都有** Build 记录和图标：

```sql
-- Builds：只有伟人设施和普通设施需要，伟人设施绑伟人单位
('BUILD_ACADEMY',  ..., 'IMPROVEMENT_ACADEMY', 500, ..., 23, 'UNIT_ACTION_ATLAS', 'ENTITY_EVENT_BUILD')
('BUILD_CUSTOMS_HOUSE', ..., 57, 'UNIT_ACTION_ATLAS', ...)

-- Unit_Builds：伟人设施绑伟人，我们的侯国绑工人
('UNIT_WORKER', 'BUILD_HAN_HOUGUO')
```

图集布局改列数时，**SQL 的 IconsPerRow 必须同步改**。

## 七、ArtDefine 接线

### 7.1 三张表

```sql
INSERT INTO ArtDefine_LandmarkTypes (Type, LandmarkType, FriendlyName)
VALUES ('ART_DEF_IMPROVEMENT_XXX', 'Improvement', 'XXX');

INSERT INTO ArtDefine_Landmarks
  (ImprovementType, Era, State, Scale, LayoutHandler, ResourceType, Model, TerrainContour)
VALUES
  ('ART_DEF_IMPROVEMENT_XXX', 'Any', 'UnderConstruction', 1, 'SNAPSHOT', 'ART_DEF_RESOURCE_ALL', 'Xxx.fxsxml',    1),
  ('ART_DEF_IMPROVEMENT_XXX', 'Any', 'Constructed',       1, 'SNAPSHOT', 'ART_DEF_RESOURCE_ALL', 'Xxx.fxsxml',    1),
  ('ART_DEF_IMPROVEMENT_XXX', 'Any', 'Pillaged',          1, 'SNAPSHOT', 'ART_DEF_RESOURCE_ALL', 'Xxx_PL.fxsxml', 1);

INSERT INTO ArtDefine_StrategicView (StrategicViewType, TileType, Asset)
VALUES ('ART_DEF_IMPROVEMENT_XXX', 'Improvement', 'SV_Xxx.dds');
```

### 7.2 LayoutHandler

`SNAPSHOT` = 固定朝向；`RANDOM` = **多个 model 之间随机选**。
**只有一个 model 时 RANDOM 等于无效**（永远选它自己）。想变朝向就旋转模型本身。

### 7.3 建造中（UnderConstruction）什么时候需要

- 工人可建造的设施（驿馆、汉塞）→ 需要
- **Lua 直接 `SetImprovementType()` 放置的**（侯国）→ 永远不会出现，做个占位指向正常模型即可

## 八、验证清单

```powershell
# ① 资产登记 + VFS（必须全 ✓，import="1"）
python E:\CIV5MOD\21_art_tools\scripts\check_asset_reg.py <工程根> <Art子目录> --deployed <部署目录>

# ② mip 链完整
python check_mips.py      # 2048→12 / 512→10 / 64→7

# ③ gr2 材质与贴图
NexusBuddy2.exe --gsd <gsd> --list-textures model.gr2

# ④ 图集索引占用
python audit_atlas_full.py

# ⑤ 构建 + 部署
cd E:\CIV5MOD\03_build\pipeline
powershell -NoProfile -File .\scripts\build-mod.ps1 -Project <proj> -SafeName <name> -Configuration Default

# ⑥ 部署一致性（MD5 对比工程与部署）
python E:\CIV5MOD\10_modprojects\han_assets\tools\verify_mod_deploy.py <proj> <部署目录>
```

## 九、工具速查

| 工具 | 路径 | 用途 |
|---|---|---|
| Blender 5.3 | `E:\CIV5MOD\00_tools\10_run\Blender\blender.exe` | 模型处理/渲染 |
| NB2CLI | `E:\CIV5MOD\21_art_tools\tools\nb2cli_patched\NexusBuddy2.exe` | FBX→gr2、材质、缩放 |
| texconv | `E:\CIV5MOD\21_art_tools\tools\texconv\texconv.exe` | PNG→DDS |
| GSD | `E:\CIV5MOD\20_vanilla_assets\gsd\improvementmodels_stringdatabase.gsd` | 材质/骨骼名 |
| 蓝球模板 | `...\docs\ICON_STANDARD_PIPELINE\samples\ball_glass_blue.png` | 图标底 |
| 原版图标切片 | `E:\CIV5MOD\20_vanilla_assets\icon_cells\<ATLAS>_<SIZE>\iNNN.png` | 参照 |

NB2CLI 自加命令（本仓库已编译）：
```
--import-fbx <in.fbx> <out.gr2>                         FBX→gr2
--fbx-multi <in.fbx> <out.gr2> <spec.txt>               按 mesh 分别绑材质
--dump-material <gr2> <name|all>                        打印材质/参数
--set-material <in> <out> <mesh前缀> <shader|@ref#mat> <材质名> <diff> [sref] [--hslot <idx> <file>]
--list-textures / --info / --resave / --scale-mesh
```

## 十、十条最重要的教训

1. **先看有没有现成的** —— 图集里可能已有图标，原版可能有可复用的 ftsxml/材质
2. **数值对齐 ≠ 视觉正确** —— 焦黑贴图数值对齐原版后仍是一片死黑
3. **采样区必须实测 σ** —— 肉眼看着"纯色"的 8×8 块可能 σ=153
4. **fxsxml 必须登记进 proj** —— 否则模型完全不显示且无报错
5. **交付前跑 `check_asset_reg`** —— 一次检查能挡掉 90% 的"看不见"
6. **带骨骼的 gr2 不能 scale-mesh** —— 会破坏 bind pose
7. **`parent_set(ARMATURE_NAME)` 不赋权重** —— 必须手动 `vertex_groups.new + add`
8. **贴花混不了就别硬做** —— 材质借用 + H 图 + alpha 曲线，成本高收益低；改用镜像几何
9. **判断问题层次再动手** —— 贴花"有缝"可能不是 alpha 问题而是材质没混合；裙边"有三角"可能不是 UV 而是门洞被堵
10. **控制变量法比连改一个参数快** —— 一次渲染 3~8 个变体并排看，比逐个试快得多

---

## 十一、改良设施的三层网格结构（2026-12-01 定稿）

原版每个地标都是由三层组成的，**缺任何一层都可能出问题**：

| 层 | 原版 mesh 名 | 材质 / shader | 作用 |
|---|---|---|---|
| ① 主体 | `Box01` / `BUI_...` / `fort1#M` | BuildingShader + DIFF/SREF | 建筑本体 |
| ② stencil | `Plane#M` / `Line01-point` / `Tree cut` | **LandmarkShader_Stencil** | 在模板缓冲里划出占地范围，让引擎剪掉这块地形（防 Z-fighting、防植被穿透） |
| ③ 地面贴花 | `Plane01-ground` / `Plane1` | **LandmarkShader** + 地面贴图 | 建筑脚下铺一层与地形同色系的地面，消除建筑与地面的硬交界 |

实测对照（全部取自本工作区）：

| 模型 | ① 主体 | ② stencil | ③ 地面贴花 | 地面贴图 |
|---|---|---|---|---|
| 驿站 `Asian_Village.gr2` | `Box01` | `Line01-point` | `Plane01-ground` | `Wonder_grnd_diff.dds` |
| 汉塞 `Dzong_B.gr2` | `Box01-Wonder` | `Line01-point` | `Plane01-ground` | `asia_plain_d.dds` |
| 禁卫军堡垒 `RomanEmpire_CityCenter.gr2` | `BUI_Era2_RomanEmpire…` | `Plane#M` | —（只有 stencil） | — |
| 岳飞宋堡 `Song_Fort1_B.gr2` | `fort1#M` | — | `Plane1` / `Plane2` | `Fort_Plane.dds` |
| **侯国（定稿）** | `Houguo` | `Plane#M` | `Plane01-ground` | `asia_plain_d.dds` |

要点：

1. **stencil 平面**贴在 Y=0（地面高度），尺寸取 footprint ×1.06，材质用
   `LandmarkShader_Stencil` + `Generic_Grey_8.dds`（照原版 `Tree cut`）。
2. **地面贴花**贴在 Y=0.04（略高于 stencil，避免两者打架），尺寸取
   footprint ×1.10，材质**必须借用**已有模型里调好的实例，例如
   `@<汉塞>\Art\Graphics\Post\Dzong_B.gr2#0`（0 号材质 = `Plane01-ground`）。
   理由同 §4 规则 1：贴花的混合状态写在材质实例的 render state 里。
3. mesh 名前缀要**互不为前缀**（`Houguo` 会匹配到 `HouguoDecal`），
   spec 里把更具体的写在前面的行。

## 十二、地面黑底：镜像裙边过深（2026-12-01 侯国实战）

### 现象

侯国改良站在平地上，脚下和周围有一大片暗黑色区域，从俯视角看像一块黑底；
同类改良（汉塞、驿站、禁卫军堡垒、岳飞宋堡）都没有。

### 根因

模型地下有一份**完整的镜像副本**（把整栋建筑沿地面翻转沉到地下做裙边）。
模型最低点 Y = -30.2，`Scale` 0.75 → **游戏内埋深 22.7 单位**。
Civ5 按这个深度处理地形贴合与阴影，地面被压出一大片暗区。

### 定位方法：对照法（比猜快得多）

量同一个指标，和 2~3 个「正常工作的同类模型」比：

| 模型 | 模型地下深度 | Scale | **游戏内埋深** | 表现 |
|---|---|---|---|---|
| 汉塞 `Dzong_B` | 0 | 1.0 | 0 | 正常 |
| 禁卫军堡垒 | 11.4 | 0.5 | 5.7 | 正常 |
| 岳飞宋堡 | 34.7 | 0.3 | 10.4 | 正常 |
| 侯国（问题版） | 30.2 | 0.75 | **22.7** | **黑底** |

**注意比的是「模型值 × Scale」之后的游戏内数值，不是模型值本身。**
岳飞模型地下 34.7 看着比侯国还深，但 Scale 0.3 折算后只有 10.4；
侯国 Scale 0.75 折算后 22.7，是唯一超过 20 的。

### 截断规则（第一次截断失败的原因）

```
❌ 只删「全部顶点都在阈值以下」的面
   → 跨过阈值的面整块保留，阈值 -16 实际深度仍到 -19，看起来只减了一点

✅ 只要「有一个顶点低于阈值」就删该面
   → 实际深度 ≈ 阈值
```

最终参数：阈值 -10 → 实际地下 6.4 → 游戏内埋深 4.8（比禁卫军 5.7 还浅）。
黑底消失，裙边仍在（斜坡不露缝）。

### 结论

- 镜像裙边可以用，但**游戏内埋深要控制在 10 左右**（对齐岳飞），
  最好不要超过 10
- 埋深 = 模型地下深度 × `ArtDefine_Landmarks.Scale`
- 排查黑底时先量这个比值，不要先去调贴图/材质

## 十三、本轮固化的工具

| 工具 | 用途 |
|---|---|
| `21_art_tools\scripts\gr2_improvement_build.py` | 改良模型构建：FBX → gr2 → BR2 → **原版壳 + 自建网格 + 多材质**（主体 / stencil / 地面贴花），一条命令出成品 |
| `21_art_tools\scripts\verify_model_ready.py` | **进游戏前离线核验**：列全部 mesh 与高度轴、算地上/地下比例、查贴图是否在 VFS、查 fxsxml 的 Mesh/贴图/BoneUsage 是否都对得上 |
| `21_art_tools\scripts\validate_sql.py` | SQL 语法校验（sqlite3 实跑），抓「near ",": syntax error」这类会让整条语句静默失效的问题 |
| `21_art_tools\scripts\check_asset_reg.py` | 校验 `.civ5proj` 登记 + VFS 导入 + modinfo `import="1"` |

NB2CLI 本轮新增/扩展的命令：

```
--export-br2 <gr2> [outDir]        导出 BR2；有多个 model 时每个写一个文件
--gr2-br2-tex <壳gr2> <网格br2> <out.gr2> --spec <spec.txt>
                                   原版壳骨架 + 自建网格 + 按 mesh 分材质
--set-material ... @<gr2>#<索引>    同名材质在加载后会被改名，
                                   按索引借用更可靠（0/1/2…）
```

spec 每行：`<mesh名前缀>|<shader 或 @ref.gr2#材质索引>|<材质名>|<diff>|<sref>`

## 补充教训（接 §10）

11. **比「模型值」，更要比「模型值 × Scale」** —— 岳飞裙边比侯国深，但折算到
    游戏内只有侯国的一半；不折算就会得出「岳飞也深所以不是裙边问题」的错误结论
12. **删面时用「任一顶点越界即删」** —— 只删「全部顶点越界」会留下跨面残留，
    阈值形同虚设
13. **进游戏前先跑 `verify_model_ready.py`** —— 能提前发现「模型不显示」
    「埋深过大」「贴图缺失」「BoneUsage 骨骼不存在」四类问题，避免白跑一趟
