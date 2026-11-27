# 玉门关 · 烽燧 设计稿（都护府扩展）

> 2026-11-28 起草，未实现。对应 `docs/DUHU_PLAN.md` 第 8、9 项。
> 目的：给都护府补上「范围第 4 个来源」与「边境基础设施」两块内容。

---

## 一、玉门关（国家奇观）

### 定位

汉代西出玉门，即为西域。它是**都护府的门口**——所以做成“给都护府扩展管辖范围”的国家奇观，而不是文化/科技奇观。

### 基础信息

| 项 | 值 |
|---|---|
| 类型 | 国家奇观（`BUILDINGCLASS_HEROIC_EPIC` → `BUILDING_YUMENGUAN`） |
| 替代 | **英雄史诗**（`BUILDING_HEROIC_EPIC`）：军事向、同属“训练城”位置，语义最近 |
| 科技 | `TECH_IRON_WORKING`（沿用英雄史诗；汉代冶铁与关隘同代） |
| 造价 | 125（沿用） |
| 建造条件 | 本城必须已有**都护府**（`Building_PrereqBuildingClasses` 指向 `BUILDINGCLASS_DUHU_DUMMY`） |
| 3D | 复用 `ART_DEF_BUILDING_CASTLE`（城楼/关城，避免新模型） |
| 图标 | 需一张 256（关隘/城楼剪影，金/玉双色可选），走现有 `SP_HAN_ATLAS` 空槽或新图集 |

### 效果

| 效果 | 值 | 说明 |
|---|---|---|
| **本城都护府管辖范围** | **+1** | 主效果，接 `HanDuhuRange` 第 4 个来源（已有 TODO 位） |
| 文化 | +1 | 国家奇观通用基线 |
| 城防 | +25（`Defense`） | 关隘语义 |
| 单位晋升 | ~~`PROMOTION_MORALE`~~ | **建议去掉**：玉门关不是军功设施，士气晋升留给英雄史诗的位置会与军功爵体系撞车 |

### 联动与显示

- 面板右栏「管辖范围」的明细里要出现一行：`玉门关 +1`（现在明细是纯数值，需补成多行）；
- 只影响**玉门关所在城**的范围，不是全域——鼓励把奇观建在边境都护府城；
- 与其他来源叠加后上限 12（8 基础 + 赞助开门 1 + 赞助完成 1 + 纪年 1 + 玉门关 1）。

### 平衡论证

- 造价 125 + 需要都护府，属于中期投资；
- 范围 +1 实际收益取决于地图城邦分布，通常多 1–2 份管辖（+1~2 金维护/份），收益与成本同量级；
- 不设为全域 +1，避免“一个奇观 +1 全部都护府”导致多城核爆。

---

## 二、烽燧（UI 改良）

### 定位

边境的耳目。不是产粮设施，而是**视野与预警**，并给都护府降本。

### 基础信息

| 项 | 值 |
|---|---|
| 类型 | 改良（`IMPROVEMENT_HAN_FENGSUI`） |
| 建造 | 工人，`BUILD_HAN_FENGSUI`，回合数 8（与堡垒同档） |
| 科技 | `TECH_CONSTRUCTION`（与长城体系同代） |
| 地形 | 平原 / 草原 / 沙漠 / 丘陵 / 雪原；**不可**建在森林、丛林、绿洲、资源上 |
| 视野 | 单位站上去获得 `PROMOTION_HAN_LOOKOUT`（`VisibilityChange = 1`），离开即移除 |
| 防御 | `DefenseModifier = 25`（低于堡垒 50，视野更高） |
| 产出 | **+1 金**（戍卒补给），不给粮食，避免与农田竞争 |
| 3D | 复用 `ART_DEF_IMPROVEMENT_FORT` 模型（后续可换专属烽燧塔模型） |
| 图标 | 需一张 45/64 图集格（塔+烟） |

### 与都护府的联动

| 规则 | 值 |
|---|---|
| 距都护府城 ≤ 3 格的烽燧 | 该城**维护费 −5%/座** |
| 上限 | **−25%**（5 座封顶） |
| 显示 | 面板右栏维护费行显示 `维护费：−18[ICON_GOLD]（烽燧 −25%）` |

### 限制（防刷）

1. **每城最多 3 座**（按都护府城 3 格内计）；
2. 不可与堡垒/另一座烽燧相邻（`Improvement` 相邻校验由 Lua 在建完之后检查并回退，或直接用 `Improvement_ValidAdjacentTerrains` 做不到，需 Lua）；
3. 被劫掠即毁（`DestroyedWhenPillaged = true`）。

### 平衡论证

- 视野 +1 只对站在上面的单位生效，等于“驻军哨所”，不会变成全图开图；
- 维护费减免最多 −25%，与烽燧自身的建造/维护机会成本相抵；
- 每城 3 座上限避免“铺满边境降维护到零”。

---

## 三、两者组合

玉门关 + 烽燧 = **边境都护府流**：范围更远、维护更省、视野更好，但需要工人回合数与奇观产能。

与后续内容的关系：

| 后续项 | 关系 |
|---|---|
| 征兵（计划 12） | 征召单位可指定在烽燧格出生（“烽燧点兵”），让烽燧有第二个用途 |
| 徭役（计划 11） | 与烽燧无直接关系 |
| 编年系统 | 玉门关、烽燧可作为编年事件的触发条件（如“置玉门关”） |

---

## 四、实现要点（供动手时照做）

### 玉门关

1. `SQL/Han_MainCode.sql` 的 `Civilization_BuildingClassOverrides` 增加：
   `('CIVILIZATION_SP_HAN','BUILDINGCLASS_HEROIC_EPIC','BUILDING_YUMENGUAN')`
2. 新 XML（建议 `XML/Buildings/Han_Yumenguan.xml`，**单独文件**，避免再拖垮 `Han_Buildings.xml`）：
   `BuildingClasses` + `Buildings`（Cost 125、TECH_IRON_WORKING、Culture 1、Defense 25、
   `ArtDefineTag` 复用城堡、IconAtlas/PortraitIndex）
3. `Building_PrereqBuildingClasses`：需要 `BUILDINGCLASS_DUHU_DUMMY`
4. `HanDuhuRange` 增加：
   ```lua
   if pCity:IsHasBuilding(GameInfoTypes.BUILDING_YUMENGUAN) then iRange = iRange + 1 end
   ```
   （引擎与面板两份都要加）
5. 面板「范围」明细改成多行：基础 / 赞助开门 / 赞助完成 / 玉门关 / 纪年(未启用)

### 烽燧

1. `XML/Improvements/Han_Improvements.xml`（新文件）：Improvement + Improvement_ValidTerrains + Improvement_Yields(+1 金)
2. `SQL/Han_Improvements.sql` 或同文件：`Builds` 行（`BUILD_HAN_FENGSUI`，8 回合）、
   `Improvement_ValidTerrains`、`Builds` 的 `PrereqTech = TECH_CONSTRUCTION`
3. 单位晋升 `PROMOTION_HAN_LOOKOUT`（`VisibilityChange = 1`，`ShowInUnitPanel = 0`）
4. Lua（引擎侧）：
   - 每回合扫描所有单位：站在烽燧格 → 有晋升则保留，无则加；离开 → 移除
   - 都护府城维护费：`HanDuhuUpkeep` 里按 3 格内烽燧数扣减（上限 25%）
   - 每城 3 座上限：建完检查，超出则回退为无改良
5. 面板：维护费行附注 `（烽燧 −X%）`

---

## 五、需要拍板

1. **玉门关替代英雄史诗**，确认？（备选：国家史诗）
2. 玉门关是否**保留**英雄史诗的“训练单位免费晋升”？我建议去掉。
3. 玉门关效果除了范围 +1，还要不要**城防 +25**，还是换成 `+1 文化 +1 金` 的纯经济向？
4. 烽燧产出用 **+1 金** 还是 **+1 文化**？
5. 烽燧防御加成 **+25%** 是否足够（堡垒 50%）？
6. 烽燧是否允许建在**境外**（`OutsideBorders`，像堡垒一样）？我倾向允许，但每城 3 座限制只在境内计数。
7. 烽燧视野实现用 **临时晋升**（推荐）还是“相邻敌方单位可见”（需要额外扫描，成本更高）？
