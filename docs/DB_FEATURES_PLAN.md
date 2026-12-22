# 汉模组 · DB / DLL 迁移功能清单

> 写于 2026-12-15。配合 `HANDOVER.md` 阅读。
> 定位：把现在"Lua 字面量 + ScriptData 字符串"的功能，逐项落到「DB 内容 + DLL 状态 + 开关」。
> 状态：方案稿 + 实现记录。A1–A5、B1–B7、C1–C5、D（D-1/D-2/D-3；D-4 城级事件 UI 未做）、E1/E3a/E3b、F1、F2、单位晋升效果首批、城邦首次见面/任务、都护府剩余规则、编年事件规则已落地；G 组「遗物杰作/整理」「单位动作（天子剑轨道空投）」「封侯/侯国操作」已迁入 DB/DLL，其余 Lua 玩法收尾见 P6。
> 统一开关：`HAN_MOD_OPTIONS`（不设子开关）。
>
> **v2 修订**：上一版把功能都塞进一套平行的 `Mod*` 表，是过度设计。本版改成——
> **优先在现有表上加减列，其次加挂靠表（`父表_子概念`），只有找不到宿主的才建独立表。**

---

## 0. 三条铁律

1. **DB 只装内容，不装状态。** 阶梯、阈值、系数是内容，进表/列；某单位现在几点军功、某事件触发过没有，是状态，进 C++ 成员。
2. **统一总开关。** 目前只用 `HAN_MOD_OPTIONS`，不按 A/B/C 玩法领域拆 `HAN_TRAITS` / `HAN_MERIT` 等子开关。
3. **先问"现有表能不能挂"，别急着建新表。** 见第 2 节。

---

## 1. 当前开关与已落地内容

- `HAN_MOD_OPTIONS`：MPDLL Class 2 API 总开关，`Value=1, DbUpdates=1`。
- 汉侧数据行在 MPDLL 之后直接写入；汉模组硬依赖 MPDLL，`HAN_MOD_OPTIONS` 由 MPDLL
  `CustomModOptions.xml` 定义为 1，`CustomModDbUpdates` 由 `Han_MainCode.sql` 写入。
  数据 SQL 不再每行重复 `EXISTS` 守卫。
- **不设子开关**：早期方案中的 `HAN_CORE / HAN_TRAITS / HAN_MERIT / HAN_DUHU / HAN_EVENTS / HAN_CHRONICLE / HAN_HOU / HAN_RELICS` 均未落地；`HAN_DUHU` 曾短暂加入，已撤销。
- 已落地内容：
  - A1–A5：通用伤害/晋升列与 `UnitPromotions_BuildingInflictDamage`
  - B1–B7：`PromotionRank*` 表族 + `UnitPromotions_Rank` + `CvPromotionRank`
  - C1–C5：通用 `Building_CityAuras` 表族 + `CityStateRelationTiers` + `CvBuildingCityAura`；维护费与守备城防直接进 C++，不再使用效果载体建筑
  - E1/E3a：`PlayerChronicles` 表族 + `CvPlayerChronicle`；编年点数/层级/盟友/封侯掩码/年表日志进入 C++ 状态，`HAN_CHRONICLE` 与爵位计数器联动
  - E3b：`PolicySlotSets` 表族 + `CvPolicySlots`；编年政策槽位、基线、解锁、马邑之谋晋升同步和每回合政策效果进入 C++
  - F1：`PlayerFiefs` 表族 + `CvPlayerFief`；封侯名单进入 C++ 状态，列侯晋升改走 `PromotionRank`
  - F2：`PlayerRelics` 表族 + `CvPlayerRelic`；遗物状态进入 `CvPlayer`，宝物↔建筑绑定由 C++ 强制校验，建筑按宝物解锁
  - D：`ModEvents` 表族 + `CvModEvents`；53 条汉事件的条件、选项、效果、AI 选择、随机/冷却/持续时间进入 DB/C++，Lua 事件模块改为薄封装
  - 单位晋升效果首批：`UnitPromotions` 触发列 + `UnitPromotions_ImprovementTurnEffects` / `UnitPromotions_BattleEffects` + `CvUnitPromotionEffects`；`Han Script.lua` 中佽飞射士、乌孙弓骑兵、霍去病骑、九天玄女、期门禁军相关玩法逻辑迁入 C++
  - 城邦/都护府/编年事件：`Traits` 首次见面与任务奖励列 + `CvTraitEffects`；`Building_CityAuraSource` 建造/清理规则列 + `CvBuildingCityAura`；`PlayerChronicle_EventRules` + `CvPlayerChronicle` 事件处理
- MPDLL/SP 的模组版本保持 v70 / SP v11；`CvPlayer` 自身存档版本因玩家计数器、编年、政策槽位、封侯、遗物与事件状态字段由 16 升到 22（仅存档格式，不是模组版本）。

---

## 2. 载体选择：五级优先

按这个顺序往下找，能用上面的就别用下面的：

| 级 | 载体 | 样子 | 什么时候用 |
|---|---|---|---|
| ① | **引擎/MPDLL 已有列** | `UnitPromotions.OutsideFriendlyLandsInflictDamageChange` | 语义正好对上 |
| ② | **现有表加列** | `alter table UnitPromotions add FortifyTurnsInflictDamageChange integer default 0` | 该值天然属于某一张实体（晋升、建筑、政策） |
| ③ | **挂靠表**（`父表_子概念`） | `UnitPromotions_BuildingInflictDamage(PromotionType, BuildingType, ...)` | 一对多：某晋升对多种建筑/资源/晋升有不同数值 |
| ④ | **现有表的行** | `Defines` 加一行、`Unit_FreePromotions` 加行 | 全局常量、引擎本来就有的挂接点 |
| ⑤ | **独立表** | `ModEvent_Def` 等 | 该概念在引擎里**没有宿主**（如事件） |

理由：

- ①②③ 跟 MPDLL 一贯做法一致（`UnitPromotions` 上已有约 200 个自定义列，`Building_YieldFrom*` 是挂靠表的标准写法）；`GameInfo` 自动可用，别的模组也能直接引用
- ④ 里 `Defines` 是引擎的全局常量表，加行不用改 schema，C++ 端 `GC.getDefineINT` 直接读
- ⑤ 只有事件系统真的没有宿主，所以它才值得一整套表

**命名**（沿用引擎习惯，不需要新前缀）：

- 列：camelCase、不加前缀，与 `OutsideFriendlyLandsInflictDamageChange`、`PerKillDefenseDamageChange` 同风格
- 挂靠表：`父表_子概念`，如 `UnitPromotions_BuildingInflictDamage`、`Building_YieldFromPillage`
- 外键：`text references UnitPromotions(Type)`，与引擎自己的写法一致

---

## 3. 功能清单

| 编号 | 功能 | 开关 | 载体 | 现状出处 | 批次 |
|---|---|---|---|---|---|
| A1 | 维天有汉 · 受到的最终伤害 −5 | `HAN_MOD_OPTIONS` | ① 现有列 `UnitPromotions.ChangeDamageValue` | `XML/Units/Han_UnitPromotions.xml` | 已实现 |
| A2 | 维天有汉 · 境外造成固定伤害 +5 | `HAN_MOD_OPTIONS` | ① 现有列 `UnitPromotions.OutsideFriendlyLandsInflictDamageChange` | `Lua/Han Script.lua:96` | 已实现 |
| A3 | 冠军骠骑「封狼居胥」/ 期门禁军「虎贲拥仗」：维天有汉的境外固伤 +50% | `HAN_MOD_OPTIONS` | ② 新增 2 列：`OutsideFriendlyLandsInflictDamageBonusFromPromotion` + `...Percent` | `Lua/Han Script.lua:98-102`（硬编码 +2.5） | 已实现 |
| A4 | 上林苑 · 每座建筑 +1 固定伤害（上限 10，仅骑/坦克/直升机/骑射） | `HAN_MOD_OPTIONS` | ③ 挂靠表 `UnitPromotions_BuildingInflictDamage` | `Lua/Han Script.lua:83-89` | 已实现 |
| A5 | 佽飞射士 · 固守回合 +1 固定伤害（上限 5） | `HAN_MOD_OPTIONS` | ② 新增 2 列：`FortifyTurnsInflictDamageChange` + `...Max` | `Lua/Han Script.lua:105-108` | 已实现 |
| B1 | 军功爵 12 级 · 累计军功点门槛 | `HAN_MOD_OPTIONS` | ③ 挂靠表 `UnitPromotions_Rank` | `UI/HanMeritData.lua` `MIL_CUM` | 已实现 |
| B2 | 武功爵 11 级 · 购买价格 | `HAN_MOD_OPTIONS` | ③ 挂靠表 `UnitPromotions_Rank` | 同上 `WU_PRICE` | 已实现 |
| B3 | 武功爵 8–11 级需编年点数 | `HAN_MOD_OPTIONS` | ③ 挂靠表 `UnitPromotions_Rank.GatePointsRequired` | 同上 `ERA_NEED` | 已实现 |
| B4 | 出生授爵：精英 5 级 / 次级 2 级 / 普通 0 | `HAN_MOD_OPTIONS` | ⑤ 独立表 `PromotionRankBirths` | `UI/HanMerit.lua` `BirthRank()` | 已实现 |
| B5 | 军卫名额上限、计分常量（伤害除数 25、单场上限 6） | `HAN_MOD_OPTIONS` | ⑤ 独立表 `PromotionRankRules` + `PromotionRankCaps` | `HanMerit.lua:166-167`、`WEI_MAX` | 已实现 |
| B6 | 单位状态：军功点 / 折算标记 | `HAN_MOD_OPTIONS` | C++ `CvUnit` 成员（爵位由最高晋升推导；`CONV` 由 `WU7+MIL8` 推导） | `HanMeritData.Get/Set`（`PTS` / `CONV`） | 已实现 |
| B7 | 首功（玩家累计） | `HAN_MOD_OPTIONS` | C++ `CvPlayer` 命名计数器 + `PromotionRankRules`（`HAN_FIRST_MERIT`） | 现有 Lua 统计 | 已实现 |
| C1 | 都护府辖区半径（基础 10，赞助政策各 +1） | `HAN_MOD_OPTIONS` | 通用表 `Building_CityAuras` + `Policy_BuildingCityAuraRange`，C++ `CvBuildingCityAura` | `UI/HanDuhuData.lua` `GetRange` | 已实现 |
| C2 | 城邦关系阈值（≥30 友好 / <0 敌对） | `HAN_MOD_OPTIONS` | 通用表 `CityStateRelationTiers`，C++ `CvBuildingCityAura` | 同上 | 已实现 |
| C3 | 领护一处藩属：文化 `4×(1+时代)`、食物 `4×ceil(ln(人口+1))×(1+时代)`、产能同理 | `HAN_MOD_OPTIONS` | 通用表 `BuildingCityAura_ClaimRules` / `ClaimCaps` / `Yields`；C++ 计算并发放 | `Lua/Han Script.lua` 旧公式 | 已实现 |
| C4 | 傀儡城都护府产出、维护费、领护上限 | `HAN_MOD_OPTIONS` | 通用表 `BuildingCityAura_*`；维护费直接进 `CvTreasury::GetBuildingGoldMaintenance` | `HanDuhuPuppetYields/Upkeep/Claims` | 已实现 |
| C5 | 守备城生成与刷新 | `HAN_MOD_OPTIONS` | 通用表 `BuildingCityAura_TargetModifiers`；城防直接进 `CvCityBuildings::GetBuildingDefense` | `HanDuhuGuardCities/RefreshGuard` | 已实现 |
| C6 | 都护府赠佽飞射士 | `HAN_MOD_OPTIONS` | ① 现有 `Building_FreeUnits` | `XML/Buildings/Han_Buildings.xml:391` | 已实现 |
| D1 | 事件定义（类别/标题/正文/权重/回合窗/冷却） | `HAN_EVENTS` | ⑤ 独立表 `ModEvent_Def` | `UI/HanEventsData.lua` | P4 |
| D2 | 事件选项与效果 | `HAN_EVENTS` | ⑤ `ModEvent_Option` + `ModEvent_Effect` | `UI/HanEventsEffects.lua` | P4 |
| D3 | 事件条件 | `HAN_EVENTS` | ⑤ `ModEvent_Cond` | `UI/HanEventsTrigger.lua` | P4 |
| D4 | 事件状态：已触发 / 队列 / 变量 | `HAN_EVENTS` | 独立成员 `CvPlayer` | `HANEVT=` / `HANEVTQ=` / `HANVAR=` | P4 |
| E1 | 编年 11 级门槛（0/24/42/60/80/102/120/140/160/180/208）与每级军卫/封侯上限 | `HAN_CHRONICLE` | `PlayerChronicle_Tiers` / `TierValues` / `TierPolicies` | `UI/HanChronicleData.lua` `TIERS` | 已实现 |
| E2 | 编年政策自动授予 + 威望 | `HAN_CHRONICLE` | ① 现有 SQL（`DiplomaticPrestige`） | `SQL/Han_Prestige.sql` | 已实现 |
| E3a | 编年点数 / 层级 / 盟友 / 封侯掩码 / 年表日志 | `HAN_CHRONICLE` | `PlayerChronicles` 表族 + `CvPlayerChronicle`（`CvPlayer` 状态串） | `HanChronicleData` | 已实现 |
| E3b | 编年政策槽位 / 基线 / 马邑之谋同步 / 每回合政策效果 | `HAN_CHRONICLE` | `PolicySlotSets` 表族 + `CvPolicySlots` | `HanChroniclePolicies` | 已实现 |
| F1 | 封侯名单 | `HAN_HOU` | `PlayerFiefs` 表族 + `CvPlayerFief`（`CvPlayer` 状态串） | `HanHou` | 已实现 |
| F2 | 遗物 / 宝箱 | `HAN_RELICS` | `PlayerRelics` 表族 + `CvPlayerRelic`（`CvPlayer` 状态串） | `HANBOX=` | 已实现 |
| F3 | 全部面板 / HUD / 弹窗 | — | 留在 Lua（22 个 `.lua` + 20 个 `.xml`） | — | 不动 |

**当前实际：** 已落地挂靠表/子表 3 张（`UnitPromotions_BuildingInflictDamage`、`UnitPromotions_Rank`、`Policy_BuildingCityAuraRange`）、
通用独立表 36 张：B 组 `PromotionRank*` 5 张；C 组 `Building_CityAuras`、`Building_CityAuraSource`、
`BuildingCityAura_ClaimRules`、`BuildingCityAura_ClaimCaps`、`BuildingCityAura_Yields`、
`BuildingCityAura_SourceModifiers`、`BuildingCityAura_TargetModifiers`、
`CityStateRelationTiers` 共 8 张；
E 组 `PlayerChronicles`、`PlayerChronicle_Counters`、`PlayerChronicle_Tiers`、`PlayerChronicle_TierValues`、
`PlayerChronicle_TierPolicies`、`PlayerChronicle_EventRules`、
`PlayerChronicle_SyncRules` 共 7 张；E3b 的 `PolicySlotSets`、`PolicySlotSet_Options`、
`PolicySlotSet_Unlocks`、`PolicySlotSet_Baseline`、`PolicySlotSet_TurnEffects`、`PolicySlotSet_PromotionSync`
共 6 张；F1 的 `PlayerFiefs`、`PlayerFief_Slots`、
`PlayerFief_Counties`、`PlayerFief_SlotTitles` 共 4 张；
F2 的 `PlayerRelics`、`PlayerRelic_Items`、`PlayerRelic_Themes`、`PlayerRelic_Yields`、`PlayerRelic_Effects` 共 5 张；
G 组 `UnitActions` 1 张。
另事件 D 组 `ModEvents`、`ModEvent_Choices`、`ModEventChoice_Yields`、`ModEventChoice_CostYields`、
`ModEventChoice_Flavors`、`ModEvent_BuildingClasses`、`ModEvent_RequiredResources`
共 7 张已落地。

### 3.1 军功点的来源（已改由 `PromotionRankRules` 执行）

军功爵升的是**累计军功点**，不是斩首数。点数来源现在由 C++ 按 `PromotionRankRules` 行结算：

| 来源（规则 Type） | 计分 | 备注 |
|---|---|---|
| `HAN_MERIT_BATTLE_DAMAGE` | `floor(attDmg + defDmg) / 25`，单场上限 6，输入 clamp 200 | `Role=BOTH`，攻击方、防守方都记 |
| `HAN_MERIT_BATTLE_KILL` | 普通 +3，精英 +8 | `Role=KILLER`，守方击毁攻方不给 |
| `HAN_MERIT_CITY_CAPTURE` | `15 + floor(城人口 / 4)` | `Role=CAPTOR`，只给入城单位 |
| `HAN_MERIT_FIRST_MERIT` | 普通击毁/俘获 +1 | `Target=PLAYER`，写入 `HAN_FIRST_MERIT` 玩家计数器 |
| 武功爵产出 | `UnitPromotions_YieldFromKills`（文化/科研/金币） | 走 SQL，已在 `Han_Merit.sql` |

参数都在 `PromotionRankRules` 行里（`BasePoints/Divisor/InputCap/CapPerEvent/Formula`），不再用 `Defines`。

精英 / 次级的判定：

- **精英不是固定名单**，而是扫 `Units` 里 `ProjectPrereq` 指向 `MaxGlobalInstances == 1` 项目的单位（`HanMeritData.lua:62-71`），会把 SP 的全部限量单位都算进来
- 次级写死两个：`UNIT_HAN_CROSSBOWMAN`、`UNIT_HAN_VASSAL_MOUNTEDXBOW`
- 出生授爵有两条路径（`OnUnitCreated`、选中时的 `EnsureElite`），2026-12-14 已统一到 `BirthRank()`；搬到 C++ 时必须**只保留一处入口**（历史上出现过 9 级 vs 5 级）

### 3.2 等级 = 晋升（阶梯数据改走通用挂靠表）

军功爵 12 级、武功爵 11 级本来就是 23 个晋升（`PROMOTION_HAN_MIL_1..12` / `PROMOTION_HAN_WU_1..11`，见 `SQL/Han_Merit.sql`）。

最终实现新增通用挂靠表 `UnitPromotions_Rank(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)`，
因为一条阶梯上的晋升有序号、门槛、价格和门槛点数；`PromotionRankLadders` 提供阶梯元数据，`PromotionRankCaps` 提供名额上限。

**推论**：单位的“当前爵位”不单独存——查身上最高 `RankOrder` 的晋升即可；单位只存每阶梯累计点数
（`CvUnit::m_strPromotionRankState`），`CONV` 由 `WU7 + MIL8` 推导。

---

## 4. Schema 变更清单

### 4.1 实际新增列（伤害/晋升相关）

| 表 | 列 | 类型 | 默认 | 语义 | 使用方 |
|---|---|---|---|---|---|
| `UnitPromotions` | `OutsideFriendlyLandsInflictDamageBonusFromPromotion` | text references `UnitPromotions(Type)` | null | 被加成的境外固定伤害来源晋升 | A3 / C++ |
| `UnitPromotions` | `OutsideFriendlyLandsInflictDamageBonusPercent` | integer | 0 | 上述固伤增加百分比（50 = +50%） | A3 / C++ |
| `UnitPromotions` | `FortifyTurnsInflictDamageChange` | integer | 0 | 每固守回合增加的固定伤害 | A5 / C++ |
| `UnitPromotions` | `FortifyTurnsInflictDamageChangeMax` | integer | 0 | 上述上限（0 = 不封顶） | A5 / C++ |

原方案中的 `UnitPromotions.MeritPointsRequired / MeritPurchaseCost / MeritEraPointsRequired` **未采用**，改用通用 `UnitPromotions_Rank` 表。
原方案的 `Policies.ChroniclePointsRequired`、`Buildings.Subject*Formula` 未采用：编年门槛已由 `PlayerChronicle_Tiers` 承载，都护府产出已由 `BuildingCityAura_Yields` 承载，不再列为待办。

### 4.2 新增挂靠表（已落地）

```sql
-- 某晋升的持有者，每拥有 1 座指定建筑就获得 N 点固定伤害（上林苑）
CREATE TABLE UnitPromotions_BuildingInflictDamage (
    PromotionType    text not null references UnitPromotions(Type),
    BuildingType     text not null references Buildings(Type),
    DamagePerBuilding integer default 1,
    MaxDamage         integer default 0,   -- 0 = 不封顶
    PRIMARY KEY (PromotionType, BuildingType)
);
```

另外已落地：

- `UnitPromotions_Rank(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)`
- `Policy_BuildingCityAuraRange(PolicyType, AuraType, RangeChange)`

命名、外键写法与 `Building_YieldFromPillage`、`UnitPromotions_UnitCombats`、`Policy_CityNumberCityYieldModifier` 一致。

### 4.3 现有表 / 独立表的行

| 表 | 行 | 内容 |
|---|---|---|
| `UnitPromotions`（UPDATE） | `PROMOTION_SP_HAN_TRAIT_LAND` 的 `OutsideFriendlyLandsInflictDamageChange = 5` | A2 |
| `UnitPromotions`（UPDATE） | 骠骑/期门两个晋升的 `OutsideFriendlyLandsInflictDamageBonusFromPromotion` / `...Percent` | A3 |
| `UnitPromotions_BuildingInflictDamage` | 四个骑/装甲晋升 × `BUILDING_HAN_GARDEN`，每座 1，上限 10 | A4（`SQL/Han_Content_Compat.sql`） |
| `UnitPromotions`（UPDATE） | `PROMOTION_HAN_CROSSBOWMAN` 的 `FortifyTurnsInflictDamageChange=1`、`...Max=5` | A5 |
| `PromotionRankLadders` | `HAN_MERIT_MIL` / `HAN_MERIT_WU`，均 `ExclusiveGroup=HAN_MERIT`；WU 的门槛计数器为 `HAN_CHRONICLE` | B 组（`SQL/Han_MeritRanks.sql`） |
| `PromotionRankConversions` | `HAN_MERIT_WU` 7 级 → `HAN_MERIT_MIL` 8 级 | B 组 |
| `PromotionRankCaps` | `HAN_MERIT_WU` 11 级按编年点数 0/24/42/60/80/102/120/140/160/180/208 配额 1..11 | B 组 |
| `PromotionRankBirths` | `ProjectPrereq` 指向唯一项目的单位 → MIL 5；`UNIT_HAN_CROSSBOWMAN` / `UNIT_HAN_VASSAL_MOUNTEDXBOW` → MIL 2 | B4 |
| `PromotionRankRules` | 战斗伤害、斩首、破城、首功 4 条规则 | B1/B5/B7 |
| `LuaFormula` | `FORMULA_HAN_MERIT_KILL_POINTS`（普通 3 / 精英 8） | B 组唯一公式 |
| `Building_CityAuras` | `HAN_DUHU` 基础 10 | C1 |
| `Building_CityAuraSource` | `BUILDING_DUHU` → `HAN_DUHU`，傀儡城不作为来源 | C1 |
| `Policy_BuildingCityAuraRange` | `POLICY_PATRONAGE` / `POLICY_PATRONAGE_FINISHER` 各 +1 | C1 |
| `BuildingCityAura_ClaimRules` | `CITY_STATE`: 需 `ally`；`PUPPET`: 每源最多 5 座 | C3/C4 |
| `BuildingCityAura_ClaimCaps` | 城邦/傀儡通用：人口 1–4→1、5–9→2、10+→3 家 | C3/C4 |
| `BuildingCityAura_Yields` | 城邦文化/食物/产能；傀儡科研/金币（ScaleType 见下） | C3/C4 |
| `BuildingCityAura_SourceModifiers` | 都护府城维护费：每份 `领护排名 + 5×时代` | C4 |
| `BuildingCityAura_TargetModifiers` | 城邦首都/傀儡城城防：领护家数 + 时代 + 驻军（1 + 时代）；`DefensePerLevel=2500`（引擎内部单位，显示 +25/层） | C5 |
| `CityStateRelationTiers` | `HAN_DUHU` 档：`HOSTILE` / `NEUTRAL` / `FRIEND` | C2 |

出生授爵未使用 `Unit_FreePromotions`：精英集合包含 SP 各文明的限量单位，按单位类型生效会发给非汉文明；
改由 `PromotionRankBirths` 在 C++ `OnUnitCreated` 按阶梯 `CivType` 过滤。

C 组的维护费与城防不再挂 `BUILDING_HAN_DUHU_UPKEEP` / `BUILDING_HAN_DUHU_GUARD`：
维护费直接加进 `CvTreasury::GetBuildingGoldMaintenance` 的基数，城防直接加进
`CvCityBuildings::GetBuildingDefense`；两条旧建筑定义与清理规则已删除（不再兼容旧存档）。

### 4.4 独立表：已落地通用表

已落地的通用独立表（由 MPDLL 建表、模组填行）：

- B 组：`PromotionRankLadders`、`PromotionRankConversions`、`PromotionRankCaps`、`PromotionRankBirths`、`PromotionRankRules`
- C1–C5：`Building_CityAuras`、`Building_CityAuraSource`、`BuildingCityAura_ClaimRules`、
  `BuildingCityAura_ClaimCaps`、`BuildingCityAura_Yields`、`BuildingCityAura_SourceModifiers`、
  `BuildingCityAura_TargetModifiers`、`CityStateRelationTiers`
- E1/E3a：`PlayerChronicles`、`PlayerChronicle_Counters`、`PlayerChronicle_Tiers`、
  `PlayerChronicle_TierValues`、`PlayerChronicle_TierPolicies`、
  `PlayerChronicle_EventRules`、`PlayerChronicle_SyncRules`
- E3b：`PolicySlotSets`、`PolicySlotSet_Options`、`PolicySlotSet_Unlocks`、`PolicySlotSet_Baseline`、
  `PolicySlotSet_TurnEffects`、`PolicySlotSet_PromotionSync`
- F1：`PlayerFiefs`、`PlayerFief_Slots`、`PlayerFief_Counties`、`PlayerFief_SlotTitles`
- 单位晋升效果首批：`UnitPromotions_ImprovementTurnEffects`、`UnitPromotions_BattleEffects`
- D：`ModEvents`、`ModEvent_Choices`、`ModEventChoice_Yields`、`ModEventChoice_CostYields`、
  `ModEventChoice_Flavors`、`ModEvent_BuildingClasses`、`ModEvent_RequiredResources`
- G：`UnitActions`

> **2026-12-22 更新**：D 组事件系统已按
> [`EVENTS_DLL_DESIGN.md`](<EVENTS_DLL_DESIGN.md>) 落地（D-1/D-2/D-3），表族为
> `ModEvents` / `ModEvent_Choices` / `ModEventChoice_*` 等；下面旧草案仅保留作历史记录。

以下 `ModEvent_*` 是事件系统（D 组）的旧草案（未采用），保留作历史记录；实际落地表族见本节上方与 `EVENTS_DLL_DESIGN.md`：

```sql
CREATE TABLE ModEvent_Def (
    ModId      text not null,            -- 允许别的文明模组共用同一批表
    Id         integer not null,         -- 1..100
    Category   text default '',          -- 'MILITARY' / 'RELIC' / 'DUHU' / ...
    TitleKey   text default '',
    BodyKey    text default '',
    Weight     integer default 100,
    MinTurn    integer default 0,
    MaxTurn    integer default -1,       -- -1 = 不限
    Cooldown   integer default 0,
    CondFormula text default null references LuaFormula(Type),
    PRIMARY KEY (ModId, Id)
);
CREATE TABLE ModEvent_Option (
    ModId    text not null,
    EventId  integer not null,
    OptIndex integer not null,
    TextKey  text default '',
    PRIMARY KEY (ModId, EventId, OptIndex)
);
CREATE TABLE ModEvent_Cond (
    ModId    text not null,
    EventId  integer not null,
    CondType text not null,              -- 'TURN' / 'YIELD' / 'TECH' / 'POLICY'
    Key      text default '',
    Value    integer default 0,
    PRIMARY KEY (ModId, EventId, CondType, Key)
);
CREATE TABLE ModEvent_Effect (
    ModId      text not null,
    EventId    integer not null,
    OptIndex   integer not null,
    EffectType text not null,
    Key        text default '',
    Value      integer default 0,
    PRIMARY KEY (ModId, EventId, OptIndex, EffectType, Key)
);
```

`ModId` 只在事件表上出现（要给别的文明模组共用，所以 ID 必须按模组分区）；其余表都挂在引擎实体上，靠 `Type` 天然隔离，不需要它。

### 4.5 读表代码（已落地）

- B 组：`CvGameCoreDLL_Expansion2/CvPromotionRank.h/.cpp`，首次访问时一次性 `SELECT *` 读入
  `std::vector` / `map`，`CvDllDatabaseUtility::PerformDatabasePostProcessing()` 负责清缓存。
- C1–C5：`CvGameCoreDLL_Expansion2/CvBuildingCityAura.h/.cpp`，同样的惰性缓存方式，提供范围、关系档位、
  领护、产出、维护费、守备城防和发放接口；`CvBuildingCityAura.cpp` 维护城防刷新目标缓存。
- E1/E3a：`CvGameCoreDLL_Expansion2/CvPlayerChronicle.h/.cpp`，读 `PlayerChronicle*` 表族，
  状态存入 `CvPlayer` 的 `m_strPlayerChronicleState`；Lua 绑定挂到 `Player:GetChronicle*` /
  `Add/Set/ResetChronicle*` 等方法。
- E3b：`CvGameCoreDLL_Expansion2/CvPolicySlots.h/.cpp`，读 `PolicySlotSet*` 表族，
  状态存入 `CvPlayer` 的 `m_strPolicySlotState`；`CvPlayer::doTurn` 调用回合效果，
  `CvUnit::create` 调用新单位晋升同步，Lua 绑定挂到 `Player:*PolicySlot*` 方法。
- F1：`CvGameCoreDLL_Expansion2/CvPlayerFief.h/.cpp`，读 `PlayerFief*` 表族，
  状态存入 `CvPlayer` 的 `m_strPlayerFiefState`；Lua 绑定挂到 `Player:*Fief*` 方法，
  旧档兼容已移除；当前封侯状态只保存在 C++ 状态串中。
- 伤害/晋升列（4.1）跟随 `CvPromotionEntry::CacheResults` 加载，与现有 `OutsideFriendlyLandsInflictDamageChange` 同构。
- 未来事件表可用独立 `ModContent` 缓存模块；目前没有创建 `ModContent` 目录。

---

## 5. 开关清单

当前只有统一总开关 `HAN_MOD_OPTIONS`：

| 开关 | Class | 默认 | 已加 | 管什么 |
|---|---|---|---|---|
| `HAN_MOD_OPTIONS` | 2 API | 1 | ✅ | 汉全部数据行与 DLL 扩展 |

- 位置：MPDLL `CustomModOptions.xml` 一行；`MOD_OPT_DECL` / `MOD_OPT_CACHE` 各一处。
- 汉的数据行在 MPDLL 加载后直接写入；`HAN_MOD_OPTIONS` 由 MPDLL 定义，`CustomModDbUpdates`
  由 `Han_MainCode.sql` 写入，数据文件不再重复写两段 `EXISTS` 守卫。
- **不按 A/B/C 子领域拆子开关**。早期计划里的 `HAN_CORE / HAN_TRAITS / HAN_MERIT / HAN_DUHU` 等均未落地；`HAN_DUHU` 曾短暂加入后撤销。
- `SQL/Han_Content_Compat.sql` 承载 C 组通用表数据行（建筑城市光环、来源、领护规则/上限、产出、维护费/城防修正、关系档位）。

---

## 6. 分批与验收

### P1 · 特性数值收尾（已实现，`HAN_MOD_OPTIONS`）

- A2：`UPDATE UnitPromotions SET OutsideFriendlyLandsInflictDamageChange = 5 WHERE Type='PROMOTION_SP_HAN_TRAIT_LAND'`
- A3：新增 2 列 + 骑/期门两行
- A4：挂靠表 1 张 + 汉的数据行 + C++ 读取
- A5：新增 2 列 + `PROMOTION_HAN_CROSSBOWMAN` 行
- 删掉 `Lua/Han Script.lua` 里对应的 4 段

验收：境外打兵 +7（5 + 5×50%）、境外攻城、防守反击、上林苑 3 座 = +3、佽飞固守 3 回合 = +3；开关置 0 后全部归零。

### P2 · B 组：军功爵 / 武功爵 / 首功（已实现）

- MPDLL：`DB/PROMOTIONS/PromotionRank.sql` 建 6 张表（`PromotionRankLadders`、`UnitPromotions_Rank`、`PromotionRankConversions`、`PromotionRankCaps`、`PromotionRankBirths`、`PromotionRankRules`）
- MPDLL：`CvPromotionRank.h/.cpp` 实现点数结算、出生、升级、购买、折算、破城、事件与 Lua 绑定
- 状态：`CvUnit::m_strPromotionRankState`（追加到 sync archive）、`CvPlayer::m_strPromotionRankState`（B 组时存档版本 16→17；E 组新增编年状态后当前为 18）
- 汉：`SQL/Han_MeritRanks.sql` 填入数据；`HanMeritData` / `HanMerit` / `HanMeritCard` / `HanChronicleData` 改读 C++ 绑定
- 设计文档见 `docs/MERIT_DLL_DESIGN.md`

验收（无头通过）：

- 武功爵 1→7 购买、金币扣除、24 编年点门槛、军卫名额 1..11
- WU7→MIL8 折算、折算后点数继续增长至 MIL9
- MIL 5/11/12 特殊授予；精英出生 MIL5（16 点）、次级 MIL2（4 点）
- 玩家计数器、`PromotionRankChanged` 事件、存读档状态保留
- 出生 200 回合 AI 对局：汉军 50 个单位，MIL 分布 `0:43, 1:1, 2:1, 4:1, 5:1, 6:3`；其他文明全 0
- 修复：MPDLL 的独立 `LuaFormula` 求值器注入 `GameInfo.Units`（`Type` / `ProjectPrereq`），
  精英斩首公式不再因 `GameInfo` 缺失而 `pcall` 失败；全流程 200 回合对局 0 Lua 错误。

### P3 · 都护府（C1–C5 已实现，已提交）

- 通用表族：`Building_CityAuras`、`Building_CityAuraSource`、`Policy_BuildingCityAuraRange`、
  `BuildingCityAura_ClaimRules`、`BuildingCityAura_ClaimCaps`、`BuildingCityAura_Yields`、
  `BuildingCityAura_SourceModifiers`、`BuildingCityAura_TargetModifiers`、`CityStateRelationTiers`。
- C++：`CvBuildingCityAura.h/.cpp` 负责范围、关系档位、领护（城邦/傀儡）、领护上限、
  五类产出、维护费、守备城防；C1/C2 旧名 `CvCityAura` 已重命名。
- 直接修正：维护费进入 `CvTreasury::GetBuildingGoldMaintenance`，城防进入
  `CvCityBuildings::GetBuildingDefense`，不再挂两个效果载体建筑。
- Lua 绑定：`Player:GetBuildingCityAuraRange / Claims / PuppetClaims / Yields / Upkeep / Guard /
  RefreshBuildingCityAuraDefense / GrantBuildingCityAuraYields`；`GetCityStateRelationTier` 保留。
- 汉：`SQL/Han_Content_Compat.sql` 填入全部 C 组数据；`Han Script.lua` 只保留事件触发与弹字；
  `HanDuhuData.lua` / `HanDuhuPanel.lua` 改读 C++ 查询，不再各自计算领护/产出/维护费/城防。
- 无头已验证（Tiny 测试局与 128×80 极大图测试局）：
  - 基础范围 10、赞助开门 11、赞助完成 12、移除政策回 10；
  - 傀儡城 1 个领护：产出 科研 3、金币 6（人口 6、时代 0），维护费 0；
  - 守备城防显示 50（基础 25 + 驻军 25），引擎内部 5000，移除来源后回落到 0，城市战力同步下降；
  - 发放产出触发 `BuildingCityAuraYieldsGranted`，旧维护费/守备建筑实例为 0；
  - 旧存档兼容已移除，旧载体建筑定义与清理规则已删除。
- 极大图（12 主要文明、实际生成 22 个城邦）城邦路径：
  - 城邦首都同盟关系 `ally`，Han 都护府领护 1 份；
  - 产出 文化 4 / 食物 4 / 产能 0（首都人口 5、城邦单位 0、时代 0）；
  - 来源城维护费 1；
  - 城邦首都守备城防显示 50（内部 5000），移除来源后战力 `8342 → 2592`；
  - 发放产出使玩家文化 `3 → 7` 并触发事件。
  - 无头服务器需要 `GAMEOPTION_SP_CS_ENABLED=1` 并至少填入一个合法
    `GAMEOPTION_SP_CS_<slot>`，否则前端未参与的服务器不会给城邦槽位分配类型。
- 极大图完整 AI 对局（128×80、12 主要文明、22 城邦）跑到第 91 回合触发胜利，
  0 Lua 错误、无崩溃；单回合耗时约 0.47 秒。

### P4 · 事件（D 组，已实现）

设计稿与实现记录见 [`EVENTS_DLL_DESIGN.md`](<EVENTS_DLL_DESIGN.md>)。D-1/D-2/D-3 已落地：
玩家事件、随机/冷却/持续时间/AI 选择接口、城级事件接口；53 条汉事件全部对 AI 开放。
- MPDLL：`DB/API/ModEvent.sql` 建 7 张表；`CvModEvents.h/.cpp` 提供缓存、状态、
  条件判定、随机/冷却/持续时间、人类与 AI 选择结算、城级事件和 Lua 绑定；`CvPlayer` 新增
  `m_strPlayerEventState`（存档版本 22）。
- 汉：`SQL/Han_Events.sql` 写入 53 条事件、106 个选项、53 条产出、106 条 flavor、5 条建筑类、
  1 条资源条件；`HanEventsData` / `HanEventsEffects` / `HanEventsTrigger` /
  `HanEvents.lua` 改为读表与 C++ 绑定的薄封装，UI 渲染不变。
- 无头验证：事件数据与包装器、确定性触发/队列/`SVC_EVENT`、存读档、
  冷却/持续时间/禁用/随机、城级事件和既有回归测试。
- 未做：D-4 城级事件 UI（大汉后续城级事件与城市风格 UI 规划见 [`CITY_EVENTS_PLAN.md`](<CITY_EVENTS_PLAN.md>)）。
### P5 · 编年 / 侯 / 遗物

- E1/E3a/E3b 已实现并提交：
  - MPDLL：`DB/API/PlayerChronicle.sql` 建 `PlayerChronicles` 表族；`CvPlayerChronicle.h/.cpp` 提供点数、层级、
    计数器、盟友、封侯掩码、年表日志；`DB/API/PolicySlots.sql` 建 `PolicySlotSets` 表族，
    `CvPolicySlots.h/.cpp` 提供槽位、解锁、基线、晋升同步和回合效果。`CvPlayer` 新增
    `m_strPlayerChronicleState` 与 `m_strPolicySlotState`。
  - Lua：`HanChronicleData.lua` 从 C++ 读取全部数据，`ERAS`/`COUNTER_DEFS` 由表生成；点数、层级、日志、
    盟友、封侯掩码和 `HAN_CHRONICLE` 同步不再写 `ScriptData`。
    `HanChroniclePolicies.lua` 改为薄封装；`HanRelics.Count` 用非计分状态计数器 `HAN_RELICS` 向 C++ 同步宝物件数。
  - 汉：`SQL/Han_ChronicleData.sql` 写入 11 级门槛、每级 `WEI_MAX`/`HOU_CAP`、10 个计分计数器、
    1 个非计分状态计数器、11 个政策关联，以及政策选项、解锁条件、基线、每回合效果、
    马邑之谋晋升同步。
     `PlayerChronicle_Counters.Scoring=0` 的 `HAN_RELICS` 只用于政策槽位解锁，不计入编年点数与进度列表。
  - 无头验证：点数/层级/溢出/封侯上限/军卫上限、`HAN_CHRONICLE` 联动、槽位替换/清空/基线、新旧的马邑之谋晋升、信仰回合效果、存读档保留。
  - 事件状态：D 组已落地（见 P4）。

- F1 已实现并提交：
  - MPDLL：`DB/API/PlayerFief.sql` 建 `PlayerFiefs`；
    `CvPlayerFief.h/.cpp` 提供封侯记录增删改查；`CvPlayer` 新增
    `m_strPlayerFiefState`（当前存档版本 21）。`CvPromotionRank` 新增 `RevokeRank` 及 Lua 绑定
    `RevokePromotionRank`，用于撤销列侯阶位。
  - 汉：`SQL/Han_Content_Compat.sql` 写入 `HAN_HOU` 定义；`HanHou.lua` 改为薄封装，读写
    `Player:GetFief* / SetFiefSlot / ClearFiefSlot`，列侯授予/撤销改走 `PromotionRank`，
    不再读写旧 ScriptData。
  - 行为修正：褫夺后重封不再因为 `RecordEnfeoffment` 返回“已计过”而失败；重封不会重复增加
    `WAR_HOU`。
  - 无头验证：封侯 CRUD、存读档、册封/失地/修复/褫夺/重封、列侯 `MIL_12`
    授予与撤销、不写 ScriptData、编年 `WAR_HOU`/`houMask` 联动、20/90 回合回归。

- 单位晋升效果首批已实现（已提交）：
  列与子表的详细说明见 [`UNIT_PROMOTION_EFFECTS.md`](UNIT_PROMOTION_EFFECTS.md)。
  - MPDLL：`DB/PROMOTIONS/UnitPromotionEffects.sql` 给 `UnitPromotions` 增加单位创建、城邦见面、
    射击、转场、命名等单值列，并新增 `UnitPromotions_ImprovementTurnEffects`、
    `UnitPromotions_BattleEffects` 两张子表；`CvUnitPromotionEffects.h/.cpp` 在
    `CvUnit::doTurn`、`CvUnit::create`、`CvTeam::meet`、`CvUnitCombat::AttackRanged`、
    战斗结算、`CvUnit::canRebaseAt`、`CvUnit::rebase` 中执行规则。
    命名按 `UnitNamePriority` 取最高优先级；射击产出按 `RangeAttackYieldType` 支持信仰/金币/文化，
    公式统一走 `LuaFormula`。
  - 汉：`SQL/Han_UnitPromotionEffects.sql` 写入佽飞射士、乌孙弓骑兵、霍去病骑、六郡良家子、
    九天玄女、期门禁军的规则；`Han Script.lua` 删除对应的单位回合、单位创建、城邦见面、
    射击、战斗、转场、命名处理，并内联原 `UI/HanEffectBridge.lua` 的弹字桥。
  - 无头验证：单位创建强化、城邦见面强化、佽飞射士驿站产金、乌孙弓骑兵可射击己方单位并产生信仰、
    原有编年/政策槽位/封侯回归、20 回合与 90 回合回归。

- F2 遗物 / 宝箱已实现（已提交）：
  - MPDLL：`DB/API/PlayerRelic.sql` 建 `PlayerRelics`、`PlayerRelic_Items`、`PlayerRelic_Themes`、`PlayerRelic_Yields`、`PlayerRelic_Effects`；
    `CvPlayerRelic.h/.cpp` 提供 `GetMask`/`SetMask`/`Grant`/`Has`/`Clear`/`GetCount`/
    `GetThemeCulture`/`EnsureBuilding`/`EnsureBuildings`/`CanStore`；状态存入
    `CvPlayer::m_strPlayerRelicState`（当前存档版本 21）。
    `CvCityBuildings::SetBuildingGreatWork` 强制校验宝物↔建筑双向绑定；
    `CvGameCulture::MoveGreatWorks`、`SwapGreatWorks` 与 `CvPlayerCulture::MoveWorkIntoSlot`
    在交换前预检；`CvCity::CreateBuilding` 的免费杰作路径同样预检。
    `PlayerRelic::EnsureBuilding` 只授予该宝物对应的建筑，不再一次开三馆；
    `EnsureBuildings`/`OnPlayerTurn` 会清理没有对应宝物且没有杰作的空馆；
    `CvPlayer::doTurn` 调用 `PlayerRelic::OnPlayerTurn` 结算主题文化、多产出和计数器。
    多产出不走假政策：`PlayerRelic_Yields` 按 `Scope`（主题或 `COMPLETE`）/`ApplyTo`（`PLAYER` 或 `BUILDING`）/
    `YieldType`（引用 `Yields`）配置产出，`PlayerRelic_Effects` 按 `Scope` 用显式列
    `ExtraHappiness` / `GreatPeopleRateModifier` / `BuildingClassTourismModifier` 配置非产出修正。
    文化/信仰/科研/金币/黄金时代进度每回合直发，快乐/伟人点/旅游/建筑类产出由
    `CvPlayer::DoUpdateTotalHappiness`、`CvPlayer::recomputeGreatPeopleModifiers`、
    `CvCityCulture::CalculateBaseTourism`、`CvCity::GetBaseYieldRateFromRelic` 动态读取。
    城市产出面板新增「来自遗物」一行（`TXT_KEY_CITYVIEW_BASE_YIELD_TT_FROM_RELIC`）；
    `Trait_BuildingClassYieldChanges` 的产出也从「来自建筑」拆到「来自领袖特质」显示。
  - 汉：`SQL/Han_Relics.sql` 写入 `HAN_RELICS` 定义、10 件宝物、3 个主题和多产出效果行；
    `HanRelics.lua` 改为薄封装，`DEFS`/`THEMES` 从 DB 读取，删除 `HANBOX=` 读写、
    `EnsureMifu` 与每回合 `ApplySetBonuses`；`Han Script.lua` 删除遗物/封侯的 `PlayerDoTurn`
    钩子，改为监听 `PlayerRelicChanged` / `PlayerFiefChanged`。
  - 无头验证：首件宝物只开对应馆、T01/T05/T02 分别开洛阳武库/麒麟阁/尚方、
    T01 进麒麟阁被拒、普通杰作进洛阳武库被拒、T01 进普通建筑被拒、
    `Tidy` 修复、主题文化计算、多产出（快乐/伟人点/旅游/建筑类产出）验证。
  - 2026-12-22 收尾：`PlayerRelic::Grant` / `GrantItem` 现在直接从 `PlayerRelic_Items`
    读取 `BuildingType` / `SlotIndex` / `GreatWorkType` / `CreatorKey`，创建并放入真杰作；
    `PlayerRelic::Tidy` 迁入 C++，Lua `HanRelics.Grant` / `Tidy` 改为薄封装；
    修复事件宝物选项只写状态不建杰作的问题。

- F1 校验收尾已实现（已提交）：
  - MPDLL：`PlayerFiefs` 直接增加 `ValidateImprovementType`、`RankLadder`、`MaintainRank`；
    `CvPlayerFief::ValidateAll`/`Validate` 在 `CvPlayer::doTurn` 中校验地块归属、改良和掠夺状态，
    维护 `HAN_MERIT_MIL` 12 级；状态变化触发 `PlayerFiefChanged`。
  - 汉：`HanHou.lua` 删除 `EnsureLiehou`/`DemoteLiehou`/状态判定，`HanHou.Validate` 改为
    `p:ValidateFiefs("HAN_HOU")` 薄封装；`Han Script.lua` 删除 `PlayerDoTurn` 中的校验调用。
  - 无头验证：`han_hou_test` 全流程、每回合自动校验 LOST 并撤销列侯 12 级。
  - 2026-12-22 收尾：`PlayerFiefs` 追加 `ChronicleType`、`SecondaryRankLadder`、`EnfeoffRing` /
    `EnfeoffMaxGroups` / `EnfeoffMaxPerGroup` / `EnfeoffNoAdjacent`、`RepairCost` / `RepairState` /
    `StripState`、`AIEnfeoff` / `AIRepair` / `AIStrip`；新增 `PlayerFief_Slots`、
    `PlayerFief_Counties`、`PlayerFief_SlotTitles`。`HanHou.lua` 的 103 郡/442 县名表由
    `SQL/Han_FiefRules.sql` 迁入 DB；候选生成、册封、修复、褫夺与 AI 册封/修复/褫夺迁入
    `CvPlayerFief`，Lua 只保留 UI 显示与 C++ 绑定调用。

- 城邦首次见面 / 任务、都护府剩余规则、编年事件规则已实现（已提交）：
  - 第 1 块：`DB/TRAITS/DDL_Traits.sql` 给 `Traits` 增加 `MinorFirstMeetInfluence`、
    `MinorFirstMeetInfluencePerEra`（默认 0）、`MinorFirstMeetRequireUnmetMajor`、
    `MinorQuestRewardUnit`、`MinorQuestRewardUnitCount`、`MinorQuestRewardUnitAI`、
    `MinorQuestRewardCapitalExperience`、`MinorQuestRewardJumpToNearest`、
    `GoldenAgeMinorPerTurnInfluencePerEra`（默认 0）；新增 `CvTraitEffects.h/.cpp`，
    在 `CvTeam::meet` 与 `CvMinorCivAI::DoCompletedQuestsForPlayer` 中执行；
    `Han_MainCode.sql` 给 `TRAIT_SP_HAN` 填值；`Han Script.lua` 删除旧见面/任务逻辑，
    只保留 `TraitMinorFirstMeet` 通知显示。
  - 第 2 块：`DB/API/BuildingCityAura.sql` 给 `Building_CityAuraSource` 增加
    `DisallowCapital`、`DisallowPuppet`、`RequireCityStateCapitalInRange`、`RemoveOnCapture`；
    `CvBuildingCityAura` 增加 `CanConstruct`、`OnCityAcquired`、`OnCityPuppetChanged`、
    `OnCityCompletion`，分别接入 `CvCity::canConstruct`、`CvPlayer::acquireCity`、
    `CvCity::SetPuppet` 与城市训练/建造/买地事件；`Han_Content_Compat.sql` 给
    `BUILDING_DUHU` 设置四个规则列；`Han Script.lua` 删除 `HanUB`、`HanCityProcessCompleted`、
    占领移除与傀儡运行时清理。
  - 第 3 块：`DB/API/PlayerChronicle.sql` 新增 `PlayerChronicle_EventRules`；
    `CvPlayerChronicle` 增加事件规则缓存与 `OnCityCaptured`、`OnBuildingConstructed`、
    `OnCityFounded`、`OnAllianceChanged`、`OnUnitCreated`、`OnProjectCompleted`；
    `Han_ChronicleData.sql` 写入 7 条规则（精英项目按 `MaxGlobalInstances=1` 判定）；`Han Script.lua` 删除对应 Lua 事件计数钩子，
    只保留 `PlayerChronicleChanged` 的 UI 刷新监听。
  - 新增 GameEvent：`TraitMinorFirstMeet`、`PlayerChronicleChanged`（仅 UI）。
  - 无头验证：首次见面 +200 / 已见其他主要文明不加 / 双向触发、城邦任务送 1 个乌孙弓骑兵、
    都护府首都/傀儡/范围限制与傀儡/占领清理、训练/建造/买地产出触发、
    自建城/伟人/盟友/世界奇观/国家奇观/精英项目编年计数、城市征服计 `WAR_CITY` 且赠予不计、
    原有编年/政策槽位/封侯/单位晋升回归、20 回合与 90 回合回归。

### P6 · 剩余 Lua 玩法收尾（进行中）

- 已完成：
  - 遗物杰作创建/整理迁入 C++ `PlayerRelic::Grant` / `Tidy`；`PlayerRelic_Items.CreatorKey` 提供杰作创作者文本键。
  - 单位动作 DB/DLL：`DB/API/UnitAction.sql` 建 `UnitActions`，`CvUnitActions` 提供
    `IsAvailable` / `CanDo` / `IsTargetValid` / `GetTargets` / `Do` / AI 回合入口；
    `Lua/Han Unit Buttons.lua` 改为从 `GameInfo.UnitActions` 生成按钮并调用 C++；
    汉数据 `SQL/Han_UnitActions.sql` 配置 `HAN_ORBITAL_DROP`（承影机甲轨道空投）。
    诸葛元戎弩转化不再需要，未配置。
  - 封侯/侯国：`PlayerFiefs` 扩展 + `PlayerFief_Slots` / `PlayerFief_Counties` /
    `PlayerFief_SlotTitles`；`HanHou.lua` 的郡县表迁入 `SQL/Han_FiefRules.sql`；
    `CvPlayerFief` 提供候选、册封、修复、褫夺与 AI 操作；`HanHou.lua` 改为薄封装。
  - 编年 `WAR_LEVEL`：新增 `PlayerChronicle_EventRules` 规则
    `PROMOTION_RANK_CHANGED / LADDER=HAN_MERIT_MIL -> WAR_LEVEL`，`CvPromotionRank` 触发，
    AI 与人类都生效；`HanMerit.lua` 删除直接加 `WAR_LEVEL` 的 Lua 逻辑（保留 UI 日志）。
  - 编年同步：新增 `PlayerChronicle_SyncRules`；`CvPlayerChronicle::RunSyncPhase` /
    `RunAutoSync` 在 C++ 执行 `SYNC_WONDERS` / `SYNC_CITIES`；人类与 AI 主要文明都自动同步。
  - 编年 AI 完整计数：`PlayerChronicle_EventRules` 的 7 条人类限定规则改为 AI 可计；
    `PolicySlots::ReconcileAll` 在回合内为 AI 自动补齐编年基线/可选政策槽位。
  - 都护府：`Building_CityAuraSource` 新增 `CivType`（非汉城市清理都护府），
    新增 `BuildingCityAura_LegacyBuildings`（旧维护费/守备载体清理；后续已随旧档兼容移除而删除）；
    `CvBuildingCityAura::OnPlayerTurn` / `RefreshAllDefense` 接管傀儡/非汉/旧建筑清理与城防刷新，
    并在政策、见面、单位移动、城市完成/易主/变傀儡等钩子刷新；`Han Script.lua` 删除对应 Lua 逻辑。
  - 死 Lua 清理：删除 `HanDuhuRange` / `g_DuhuCfg` / `Han_AllyCityStateData` /
    `HanDuhuClean*` / `HanDuhuRefreshGuard` / `HanDuhuDoTurn`、`HanChronicleData.RecordEnfeoffment` /
    `RecordAlliance`、`HanDuhuData.GetRange` 的政策回退、`HanRelics.SetMask/ResetAll`、
    `HanMerit_Enfeoff` 存根。
  - 旧存档兼容移除：删除全部 `*_LegacyKeys` 表、`PlayerRelics.LegacyMaskPrefix`、
    `PromotionRankLadders.LegacyPointsKey/LegacyRankKey`、`BuildingCityAura_LegacyBuildings`、
    `MIGRATE`/`MIGRATE2` 同步规则与 C++ 惰性迁移代码；旧都护府载体建筑定义、文本与清理规则删除。
  - 文档：`DUHU_PLAN.md`、`HANDOVER.md` 更新；英文文本已确认完成英化（0 个中文字符）。
  - 数据对齐（2026-12-22）：
    - 封侯候选上限 `EnfeoffMaxGroups` / `EnfeoffMaxPerGroup` 改为 0 = 不限，UI 不再传 `12, 99` 覆盖 DB。
    - 都护府面板城名→郡名改从 `PlayerFief_Counties` 治所行生成；城防摘要从
      `BuildingCityAura_TargetModifiers(DEFENSE)` 计算；`HanDuhuData` 的领护城邦/都护府列表
      改读 C++ `GetBuildingCityAuraClaims`；`GetRange` 回退到 DB 表。
    - 爵位折算状态改读 `PromotionRankConversions`；精英判定改读 `PromotionRankBirths`；
      爵位上限使用 `MIL_MAX` / `WU_MAX`；编年政策名/效果从 `PolicySlotSet_Options` + `Policies` 生成，
      事件/长卷时代数从 `PlayerChronicle_Tiers` 生成。
    - 两处 `LuaFormula` 改为显式列：`PromotionRankRules.FormulaType='ELITE_KILL'` + `ElitePoints`；
      `UnitPromotions.RangeAttackYieldScale` / `UnitPromotions_BattleEffects.OverflowResearchScale`
      = `LOG_DAMAGE_ERA`。
    - 城旗徽章统一走 SP CityBanner ExtMark，删除 `HanDuhuPanel.lua` 旧 WorldAnchor 降级路径；
      `PlayerChronicle_Tiers` 绑定新增 `values` 表，纪年徽章爵位里程碑改读 `BADGE_RANK`；
      `HanEventsTrigger` 队列保持 C++ 入队顺序，不再在 UI 侧重排。
    - 爵位卡晋升带分段改由 `UnitPromotions_Rank.Band` 推导，删除 `BAND_OF` / `STAGE_MIL` / `STAGE_WU` 硬编码。
- 编年计数器显示名/量词改由 `PlayerChronicle_Counters.NameKey` / `UnitKey` 提供；
`HanChronicle` / `HanOverview` 删除 `WAR_NAMES` / `SVC_NAMES` / `UNIT_OF` 硬编码映射。
- 编年计数器插图/来源前缀改由 `PlayerChronicle_Counters.ArtKey` / `GlyphKey` 提供；
`HanOverview` 删除 `MERIT_ART` / `MERIT_GLYPH_KEY`（爵位晋升记录 MIL/WU 非计数器，保留两条 UI 映射）。
- 发布版删除调试入口：删除 `HanDebug.lua` / `HanEventsDebug.lua` / `HanEvtBtn.lua` / `HanEvtBtn.xml`，
移除爵位卡与编年面板的调试按钮及 `HanEvents` 的调试入口，并清理对应文本键。
- 编年流水 M 条目（升爵记录）改由 C++ `OnPromotionRankChanged` 写入，
`PromotionRankLadders.ChronicleType` / `ChronicleLogKind` 配置目标与种类；Lua 不再写 M 流水。
- 爵位/封侯/编年的硬编码等级数字改为从 DB 派生：`MIL_MAX` / `WU_MAX`、`GreatWorkCount`、
`PlayerFief_SlotTitles`（长平/冠军封号）、`ModEvent_Choices.TreasureItemType`（宝物来源事件）；
删除已无调用方的调试/兼容包装（`ResetForDebug`、`SyncMayiPromotions`、`ApplyTurnEffects`、
`OnUnitCreated`、`P.TYPES`、`SaveDone`、`ResetAll`、`TreasureImplemented`、`ForceCheck`、
`ReloadVars`、`ShowFirstUnfinished`、`AddMeritLog`、`AddEventLog`、`R.Tier`）。
- 待做：
- D-4 城级事件 UI（规划见 [`CITY_EVENTS_PLAN.md`](<CITY_EVENTS_PLAN.md>)）。

---

## 7. 存档与状态

旧存档兼容已移除（2026-12-22）：不再读取旧 `ScriptData` 键；`*_LegacyKeys` 表、
`PlayerRelics.LegacyMaskPrefix`、`PromotionRankLadders.LegacyPointsKey/LegacyRankKey`、
`BuildingCityAura_LegacyBuildings` 与旧都护府载体建筑定义均已删除。新游戏与当前版本存档只使用 C++ 状态串：

| 状态 | 存放位置 |
|---|---|
| 单位军功点 / 折算计分 | `CvUnit::m_strPromotionRankState`；爵位由最高晋升推导 |
| 玩家编年 | `CvPlayer::m_strPlayerChronicleState`（计数器、层级、盟友、封侯掩码、日志） |
| 玩家政策槽位 | `CvPlayer::m_strPolicySlotState` |
| 玩家封侯 | `CvPlayer::m_strPlayerFiefState` |
| 玩家遗物 | `CvPlayer::m_strPlayerRelicState` |
| 玩家事件 | `CvPlayer::m_strPlayerEventState` |
| 玩家首功 / 编年同步计数器 | `CvPlayer::m_strPromotionRankState` |

`CvPlayer` 状态串在 `Read/Write` 末尾显式读写；`g_CurrentCvPlayerVersion` 已升到 22（仅存档格式版本，不是模组版本）。

---

## 8. 兼容与发布纪律

1. **列只增不改**：加列必须带默认值；改名/改语义/改类型禁止，只能新列 + 新版本号
2. 本批不升 `MOD_DLL_VERSION_NUMBER` / 模组 `ModVersion`（保持 DLL 170、MPDLL v70、SP v11）；
   仅因 `CvPlayer` 新增持久化计数器/编年/政策槽位/封侯/遗物/事件状态字段，把引擎自带存档版本 `g_CurrentCvPlayerVersion` 16→22
3. `MOD_DLL_GUID` 永远不动
4. 汉模组对 MPDLL 的依赖保持 `minversion="69"`，不改
5. 发布物不带 `.pdb`

---

## 9. 还没定的事

1. 事件效果采用 `ModEvent_*` 显式列 + 有限 `ScaleType`，不走 `LuaFormula`（已定）
2. ~~旧的两个效果载体建筑定义何时从数据库彻底删除~~（已删除，不再兼容旧存档）
3. 通用表独立命名是否统一改成复数形式（见第 10 节）

---

## 10. 新表命名对照（2026-12-21）

仓库既有习惯：

- 挂靠表：`父表_子概念`，如 `Building_YieldFromPillage`、`UnitPromotions_Terrains`、`Policy_CityNumberCityYieldModifier`
- 独立表：PascalCase 概念名；多数为复数（`CityScales`、`CorruptionLevels`、`NuclearWinterLevels`、`CityStateUAs`、`AidPointActions`、`PromotionCollections`），`LuaFormula` 是单数例外
- 自定义行用 `Type` 区分归属，如 `HAN_DUHU`、`HAN_MERIT_MIL`；MPDLL 通用表本身不带 `HAN_` 前缀

本次新表：

| 表名 | 类型 | 评价 |
|---|---|---|
| `UnitPromotions_Rank` | 挂靠表 | 符合 `父表_子概念`；单数写法，`UnitPromotions_Terrains` 为复数，属轻微不一致；已由你拍板命名 |
| `Building_CityAuraSource` | 挂靠表 | `父表_子概念`，明确是建筑提供的城市光环 |
| `Policy_BuildingCityAuraRange` | 挂靠表 | `Policy_*` 写法，政策给建筑城市光环加范围 |
| `PromotionRankLadders` / `PromotionRankConversions` / `PromotionRankCaps` / `PromotionRankBirths` / `PromotionRankRules` | 独立表 | PascalCase 与 `PromotionRank*` 家族一致，已统一为复数 |
| `Building_CityAuras` | 独立表 | 建筑城市光环定义，PascalCase |
| `BuildingCityAura_ClaimRules` / `ClaimCaps` / `Yields` / `SourceModifiers` / `TargetModifiers` | 子表 | 挂在建筑城市光环上的规则族，命名与 `CityStateUAEffect_*` 同风格 |
| `CityStateRelationTiers` | 独立表 | 城邦关系档位，通用且不绑定光环，复数 |
| `PlayerChronicles` | 主表 | 通用玩家编年/进度系统定义，PascalCase，复数 |
| `PlayerChronicle_Counters` / `Tiers` / `TierValues` / `TierPolicies` | 子表 | 挂在 `PlayerChronicles` 上的计分、层级等规则 |
| `PlayerChronicle_EventRules` | 子表 | 挂在 `PlayerChronicles` 上的引擎事件计数规则 |
| `PolicySlotSets` | 主表 | 通用政策槽位集合定义，明确属于政策槽位系统 |
| `PolicySlotSet_Options` / `Unlocks` / `Baseline` / `TurnEffects` / `PromotionSync` | 子表 | 挂在 `PolicySlotSets` 上的选项、解锁、基线、回合效果、晋升同步规则 |
| `PlayerFiefs` | 主表 | 通用玩家封地/封侯定义，明确属于封侯系统 |
| `PlayerRelics` | 主表 | 通用玩家遗物收集定义，明确属于遗物系统 |
| `PlayerRelic_Items` | 子表 | 挂在 `PlayerRelics` 上的宝物、建筑、槽位和杰作映射 |
| `PlayerRelic_Themes` | 子表 | 挂在 `PlayerRelics` 上的主题文化规则 |
| `PlayerRelic_Yields` | 子表 | 挂在 `PlayerRelics` 上的产出规则，`YieldType` 引用 `Yields`，`ApplyTo` 为 `PLAYER` 或 `BUILDING` |
| `PlayerRelic_Effects` | 子表 | 挂在 `PlayerRelics` 上的非产出效果规则，按 `Scope` 显式列：`ExtraHappiness` / `GreatPeopleRateModifier` / `BuildingClassTourismModifier` |
| `UnitPromotions_ImprovementTurnEffects` | 挂靠子表 | 挂在 `UnitPromotions` 上的改良回合效果规则 |
| `UnitPromotions_BattleEffects` | 挂靠子表 | 挂在 `UnitPromotions` 上的战斗触发效果规则 |

结论：**硬规范（挂靠表父表_子概念、独立表 PascalCase、列 camelCase、外键写法、通用表不带 HAN_ 前缀）都符合**。
本次已把独立表统一为复数：

- `UnitPromotions_Rank` 保持（你已指定）；
- `PromotionRank*` 5 张独立表改为复数；
- `Building_CityAuras` / `CityStateRelationTiers` 改为复数；
- 同步更新了 SQL、C++ `SelectAll` 表名、`GameInfo` 读取、文档、部署与测试库。
- 三馆主题/十件齐藏加成新增显示用假政策（`POLICY_SP_HAN_RELIC_SANBAO/KAIBIAN/QYONG/COMPLETE`），
  镜像到 `Policy_BuildingClassYieldChanges` / `Policy_BuildingClassHappiness` / `Policy_BuildingClassTourismModifiers`，
  供 SP 建筑 tooltip 提示（不实际授予）；玩家级快乐/伟人点等无法用建筑类政策表达，仍留在说明与总览提示中。
- `TXT_KEY_BUILDING_DUHU_HELP` 补维护费公式（领护名次 + 5 × 当前时代）；总览「都护」页新增维护费合计行。
- MPDLL 新增通用接口 `CvPlayer:GetBuildingExtraHelp(buildingType, cityID)`（数据表 `BuildingCityAura_TooltipLines`），
  SP 的 `GetHelpTextForBuilding` 末尾追加其返回行；同时修正 SP `policyFilter` 在玩家采用意识形态后会隐藏无分支政策的问题。
- 秘府落成弹窗（原版 `WonderPopup`）：三馆 `Help` 文本精简（避免 120px 底部面板溢出），宝物名清单移入
  `Buildings.Quote`；三馆插画换 1024×512 并设 `WonderSplashAnchor='C,T'`，避免动画缩回 768×384 后显得偏小。
