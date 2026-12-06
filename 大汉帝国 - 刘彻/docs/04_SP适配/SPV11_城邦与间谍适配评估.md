# SPV11 城邦与间谍系统 · 汉 MOD 适配评估

> 状态：**只评估，未改任何代码**
>
> 📌 2026-12-07 补充：**威望系统**与**都护府对城邦 UA 的增强**两项已单独评估，
> 见 `SPV11_威望与城邦UA增强_设计.md`。同文亦更正了本文 5.1 节关于依赖声明的错误结论。
> 评估对象：`Super Power - Pillars of Sovereignty (v 11)`（已部署在 MODS）
> 评估时间：2026-12-06
> 结论摘要：汉 MOD 在这三大系统上**几乎没有交互**，因此不存在"改崩"的风险，但存在**四个既有的系数会随城邦数量放大**的失衡点，其中两个必须处理。

---

## 一、SPV11 的三个核心系统（实测）

### 1.1 城邦独特能力（CSUA）

不是原版那种"海洋/商业/文化…"五种粗分类，而是**每个城邦一套专属能力，分同盟/友好两档**。

| 项 | 实测值 |
|---|---|
| 数据表 | `CityStateUAEffects`（`Gameplay\XML\CSUA\CSUA.xml`，6378 行） |
| 条目数 | **1178 条** |
| 自定义效果列 | **132 个** |
| 命名规则 | `EFFECT_CSUA_<城邦名>_ALLY` / `_FRIEND` |

效果列举例（说明粒度之细）：

```
LuxuryHappinessModifier              奢侈品快乐百分比
FoodKeptModifierPerLuxury            每份奢侈品的存粮加成
TradeRouteGoldModifierPerDistance    商路金币按距离
UnhappinessReductionPerCrossContinentRoute  跨洲商路减不满
FaithPurchaseGreatPeopleCostRiseModifier    信仰购买伟人成本
CashPercent / CashCapBase            金币上限与百分比
EmigrationRatePerImmigrant           移民流出
CoupChanceModifier / CoupFailSpySurvives    政变成功率/失败存活
EnemyCombatModifierInBordersPerBeenDoW      境内对敌战力（按被宣战次数）
DenounceImmunity                     免疫谴责
DiplomaticPrestigePerCity            每城外交声望
```

**新增 DLL 接口**（`CvLuaPlayer.cpp`）：

```
GetMinorCivTrait            GetMinorCivType
GetMinorCivUniqueUnit       SetMinorCivUniqueUnit
IsMinorCivHasUniqueUnit
IsMinorCivContestLeader     GetMinorCivContestValueForPlayer / ForLeader
```

即"城邦独特单位"也是新概念——城邦可以有自己的特色单位。

### 1.2 城邦任务（Quests）

原版是 8 条左右，SPV11 重写为 **20 条**（`Gameplay\SQL\Quests\SP_Quests.sql`）。

新增的类型：

| 分类 | 任务 |
|---|---|
| 内部（Internal=1，默认不启用） | `RESEARCH_TECH`、`CONSTRUCT_NATIONAL_WONDER`、`SPREAD_BUILDING`、`FIND_CITY_STATE`、`DISCONNECT_TRADE_ROUTE`、`BECOME_ALLY`、`RIG_ELECTION`、`DECLARE_WAR`、`CAPTURE_ORIGINAL_CAPITAL`、`DONATE_GOLD`、`RESEARCH_AGREEMENT`、`TRADE_ROUTE_TO_CITY` |
| 世界议会 | `LEAGUE_PROTECT_CITY_STATE`、`LEAGUE_SANCTION`、`LEAGUE_REPEAL_EMBARGO` |
| **竞逐类（Contest）** | `CONTEST_WORLD_WONDERS`、`CONTEST_CONVERTS`、`CONTEST_GREAT_PEOPLE`、`CONTEST_CITIES_FOUNDED`、`CONTEST_CITIES_CAPTURED` |
| 稀有度门槛 | `RequiredTrait` 字段可按城邦特性限定 |

**竞逐类任务的关键特征**：

```
Global=1     全局任务，所有玩家看到同一个
MinPlayers=3 至少 3 名玩家参与才生成
Contest=1    比大小，只有第一名完成
Duration=30  每 30 回合重新生成
```

也就是说：**这类任务会周期性、全局地反复完成**。这一点直接决定了下文的 R2 风险。

### 1.3 间谍系统

原版间谍只有"驻城+等级"，SPV11 改成**点数制 + 模式制**。

新增 DLL 接口（部分）：

```
点数系统    GetSpyPoints / GetSpyPointsPerTurn / GetSpyPointsThreshold
间谍模式    IsSpyDiplomat（外交官） / IsSpySchmoozing（拉拢）
监控        HasSpyEstablishedSurveillance
政变        CanSpyStageCoup
对城邦增益  GetInfluenceCityStateSpyRankBonus
对大国增益  GetInfluenceMajorCivSpyRankBonus
生成/晋升   EspionageCreateSpy / EspionagePromoteSpy
城市侧      CalculateCorruptionScoreModifierFromSpy / GetCounterSpy / HasSpy
```

**对城邦方向的影响**：间谍等级会给城邦影响力加成（`GetInfluenceCityStateSpyRankBonus`），
加上 CSUA 里的 `CoupChanceModifier`/`CoupFailSpySurvives`，
城邦同盟关系的**稳定性被重新定义**——政变更容易/更难，取决于城邦自身特性。

### 1.4 附带：城邦数量可选（22–63）

`SP_CityStateSelection.sql` 注册了 `GAMEOPTION_SP_CS_ENABLED` 与 `GAMEOPTION_SP_CS_22` … `_63`（42 个选项），
前端可自选城邦数量与名单。

同文件所在的 `CityStatesAndBarbarianOverrides.sql` 还给城邦做了建筑裁剪：

```
城邦首都不用普通宫殿，改用 BUILDING_CITYSTATE_RESOURCE
城邦不能建奇观（MaxPlayerInstances/GlobalInstances = 1 的一律禁）
城邦不能建产文化的建筑（纪念柱除外）
城邦不能建消耗/提供资源的建筑
```

**这条会改变城邦的人口与兵力曲线**，而汉的都护收益正是拿这两个数当输入（见 R6）。

---

## 二、汉 MOD 目前的交互点（实测）

### 2.1 与城邦有关的所有代码

| 文件 | 城邦相关量 | 做什么 |
|---|---|---|
| `Lua\Han Script.lua` | 194 处 | **都护府系统**主体（范围/认领/收益/维护）+ 城邦任务奖励 + 城邦数据统计 |
| `UI\HanDuhuPanel.lua` | 181 处 | 都护面板（单城管理、城邦标记） |
| `UI\HanDuhuData.lua` | 23 处 | 都护数据层 |
| `UI\HanEventsTrigger.lua` | 少量 | 事件触发用同盟数、`SVC_ALLY` 计数 |
| `UI\HanChroniclePolicies.lua` | 少量 | 编年政策「苏武持节」给同盟城邦加影响 |
| `SQL\Han_MainCode.sql` | 少量 | 领袖 AI 对城邦倾向、间谍名 |
| `UI\HanChronicleData.lua` | 少量 | 同盟数计入勤务 |

### 2.2 都护府的四个系数（关键）

```lua
-- 范围（Han Script.lua L743）
g_DuhuCfg = {
    baseRange          = 8,   -- 格
    rangePatronage     = 1,   -- 赞助开门 +1
    rangePatronageDone = 1,   -- 赞助完成 +1
}

-- 单个城邦可贡献的「片数」（L1425）
HanDuhuCap(iMinor) = 1 + floor((城邦首都人口 - 1) / 5)，上限 3

-- 每片收益（L857）
文化 = 3 × (1 + 时代)
食物 = 3 × ceil(log(城邦人口 + 1)) × (1 + 时代)
产能 = 3 × ceil(log(城邦兵力 + 1)) × (1 + 时代)

-- 每片维护（L876）
金币 = rank + 5 × 时代
```

**认领逻辑（L1494-1530）**：

```lua
for iMinor = MAX_MAJOR_CIVS .. MAX_PLAYERS-2 do
    if 城邦存活 and 是我的同盟 then
        cap = HanDuhuCap(该城邦)              -- ≤3
        在范围内按距离排序，取最近 cap 座城
        每座城各得一片 → byCity[城市] += {城邦, rank}
    end
end
```

**注意：没有任何"单座都护城最多认领几个城邦"的上限。**
只限制了「每个城邦最多派 3 片」，没限制「一座城能吃几个城邦」。

### 2.3 汉 MOD 已有的城邦任务回调

```lua
-- Han Script.lua L289
function HanPlayerCompletedMinorCivQuest(iMajor, iMinor, iQuestType, ...)
    if iMajor 是 CIVILIZATION_SP_HAN then
        -- 在首都刷一个 UNIT_HAN_VASSAL_MOUNTEDXBOW（乌孙弓骑兵）
        -- 继承首都的陆军经验
    end
end
GameEvents.PlayerCompletedQuest.Add(HanPlayerCompletedMinorCivQuest)
```

**每完成一个城邦任务送一个乌孙弓骑兵**，无次数限制、无冷却、不分任务类型。

### 2.4 汉 MOD 在三大系统上的覆盖度

| 系统 | 汉 MOD 覆盖 |
|---|---|
| CSUA 城邦独特能力 | **0 处**（完全没读也没写） |
| 新任务 API（Contest/Metric/Trait 门槛） | **0 处**（只用了原版 `PlayerCompletedQuest`） |
| 新间谍 API（点数/模式/政变/城邦影响加成） | **0 处**（只有间谍名和 AI 倾向） |
| 城邦独特单位 | **0 处** |

结论：**不存在"和新系统打架"的冲突，只有"旧系数被新环境放大"的失衡。**

---

## 三、风险评估

### R1【高】都护收益随城邦数量线性膨胀

- 现状：一座都护城可认领范围内**所有**同盟城邦，每城邦 ≤3 片
- 触发条件：SPV11 允许 22–63 个城邦
- 量化：若一座城周围有 15 个同盟城邦、每城 3 片 = **45 片**
  - 文化 = 45 × 3 × (1+时代)，中期（时代 4）= **675 文化/回合**
  - 产能/食物同样按 45 片叠加
  - 维护只有 45 × (rank + 5×时代) ≈ 1000 金/回合，**远低于收益**
- 结论：**必须加单城认领上限**，否则都护府变成收益黑洞

### R2【高】每完成一个城邦任务送一个乌孙弓骑兵

- 现状：`PlayerCompletedQuest` 无过滤、无冷却
- 触发条件：任务从 8 条扩到 20 条，且新增 **5 条竞逐类任务**
  - 竞逐类 `Global=1, MinPlayers=3, Duration=30` → 最多每 30 回合 5 条全局竞逐
  - 加上原有任务，一局下来完成次数比原版**多数倍**
- 后果：弓骑兵白送，破坏单位经济；且这些单位继承首都陆军经验，越后期越强
- 结论：**必须加过滤或冷却**

### R3【中】「苏武持节」影响随同盟数放大

- 现状：编年政策，每回合给**所有**同盟城邦 +2 影响
- 城邦数 22→63 时，同盟数量上限提高，收益线性增长
- 但注意：该政策本身是"消耗一个纪年政策槽"换来的，属可接受设计
- 结论：建议加**总收益封顶**，而非逐城削

### R4【中】CSUA 与汉的加成叠加、互不感知

- 汉给：都护收益、苏武持节影响、事件奖励
- SPV11 给：每城邦 Ally/Friend 档的 132 种效果
- 两者完全独立累加，**在"同盟城邦"这一类上会有双重甚至三重收益**
- 这不是 bug，但会让"堆同盟"成为压倒性最优解
- 结论：**优先观察、暂不改**，等实测数据；如失衡再按 CSUA 字段做白名单互扣

### R5【中】新间谍系统动摇都护的认领稳定性

- 都护认领的前提是 `GetAlly() == iPlayer`
- SPV11 给间谍加了 `GetInfluenceCityStateSpyRankBonus`，又给城邦加了
  `CoupChanceModifier` / `CoupFailSpySurvives`
- 也就是说：**同盟会被政变推翻，且推翻难度取决于城邦自身特性**
- 后果：都护认领名单可能频繁变动，玩家体感"莫名其妙丢了城邦"
- 结论：**面板需要提示"认领来源是同盟"**，并考虑政变后是否立即重算

### R6【低】城邦建筑裁剪改变了都护收益的输入

- SPV11 禁掉城邦的产文化建筑、资源建筑，并用 `BUILDING_CITYSTATE_RESOURCE` 替换宫殿
- 都护的食物按 `城邦人口`、产能按 `城邦兵力` 计算 → 输入变了，输出跟着变
- 影响方向不明（人口可能更低、兵力可能更高），幅度不大
- 结论：**实测确认即可**

### R7【低】`GetAlly` 未必覆盖 SP 的新同盟概念

- 汉全部用 `pMinor:GetAlly() == iPlayer` 判同盟
- SPV11 引入 `IsPermanentAlly`、`IsMinorPermanentWar`、`IsProxyWarActiveForMajor`
- 若"永久同盟"不经 `GetAlly` 返回，都护会漏认
- **未验证**（需读 DLL 的 `GetAlly` 实现或进游戏试）
- 结论：待验证

---

## 四、适配建议（按优先级，均未实施）

### P0 · 必做

**A1｜都护单城认领上限**

```lua
-- 建议新增配置
g_DuhuCfg = {
    ...
    maxMinorsPerCity = 3,    -- 单城最多认领几个城邦
    -- 或按时代递增：3 + floor(era / 3)，封顶 6
}
```

在 `HanDuhuClaims` 里，按 `HanDuhuCap` 分配后，对每座城的 `out.byCity[cid]` 再做一次裁剪：
按城邦首都到城的距离排序，只保留最近 N 个城邦的片。

配套：都护面板显示"已认领 N/M"，让玩家看到上限。

**A2｜城邦任务奖励加过滤+冷却**

```lua
-- 建议：只对「非竞逐类」任务给兵，且设冷却
local g_LastQuestUnitTurn = -999
function HanPlayerCompletedMinorCivQuest(...)
    if 任务类型含 CONTEST_ then return end          -- 竞逐类不给
    if Game.GetGameTurn() - g_LastQuestUnitTurn < 10 then return end
    ...
end
```

或改为"每 3 个任务给 1 个"，并在都护面板显示任务计数。

### P1 · 建议做

**A3｜苏武持节封顶**

```lua
-- 现在：每个同盟城邦 +2
-- 建议：总加成 = min(同盟数 × 2, 上限)，上限随时代
```

**A5｜政变后的都护重算**

`GameEvents.SetAlly` 已有监听（`SVC_ALLY` 计数用），可在同一处触发都护面板刷新，
避免玩家看到过期的认领列表。

### P2 · 观察后再定

**A4｜CSUA 与汉加成的互扣**
等实测一局后看"堆同盟"是否破坏平衡。若需要，做法是：
读 `CityStateUAEffects` 里对同一产出（如 `LuxuryHappinessModifier`）的字段，
在汉的对应加成上做减免——**但这是大工程（132 列），不建议先做**。

**A6｜用新接口丰富都护面板**
`GetMinorCivTrait` / `IsMinorCivHasUniqueUnit` / `GetMinorCivContestValueForPlayer`
可以让都护面板显示「该城邦的特性」「是否正被你竞逐」「独特单位」，
纯展示，无平衡风险，性价比高。

### 明确不做

- **不接管 CSUA**：1178 条 × 132 列，接管等于重写一个系统，且 SP 已做好
- **不接管间谍系统**：汉没有间谍玩法，硬插只会制造 bug
- **不改城邦任务表**：SP 的 20 条任务设计完整，汉只需在自己的奖励侧过滤
- ~~不声明对 SP 的 DLL 依赖~~ → **已确认依赖**（2026-12-07）：
  `civ5proj` 的 `<ModDependencies>` 早已声明 CIV5MPDLL 与 SP，见 5.1 节。
  因此允许改 MPDLL 的 C++ 来实现 Lua 做不到的机制。

---

## 五、需要先确认的三件事

### 5.1 汉 MOD 对 MPDLL 的依赖 —— 已显式声明

> **2026-12-07 更正**：本节原先写「没有声明任何 Mod 依赖」，那是错误的。
> 当时只搜了 `<Mod id=` 这种形式，而 Civ5 的依赖实际写在
> `<ModDependencies><Association><Id>` 里。

`大汉帝国 - 刘彻.civ5proj` 实际内容：

```xml
<ModDependencies>
  <Association>
    <Type>Mod</Type>
    <Name>(1) CIV5MPDLL</Name>
    <Id>a2969a0a-e4da-41cc-9e0b-19b29aa971d8</Id>
    <MinVersion>46</MinVersion>
  </Association>
  <Association>
    <Id>f9b9c8aa-b6d1-4188-9239-c1de2207ab7c</Id>
    <MinVersion>10</MinVersion>
    <MaxVersion>999</MaxVersion>
  </Association>
</ModDependencies>
```

| 依赖 | id | 版本 |
|---|---|---|
| `(1) CIV5MPDLL` | `a2969a0a-e4da-41cc-9e0b-19b29aa971d8` | ≥ 46 |
| `(2) Super Power - Pillars of Sovereignty` | `f9b9c8aa-b6d1-4188-9239-c1de2207ab7c` | 10 ~ 999 |

**结论**：依赖是显式的，游戏会阻止单独载入汉 MOD。汉的 SQL 使用 MPDLL
自定义列（`ChangeDamageValue`、`CustomModOptions` 等）属于正常用法。

**已确认的设计决策（2026-12-07）**：汉 MOD **愿意依赖 SP 的 DLL**，
因此可以通过修改 MPDLL 的 C++ 来实现 Lua 做不到的机制 ——
详见 `SPV11_威望与城邦UA增强_设计.md`。

MPDLL 源码位置（更正过时路径）：`D:\Civ5Projects\SP\MPDLL`，
解决方案 `CvGameCoreDLL.vs2022.sln`，核心代码 `CvGameCoreDLL_Expansion2\`。
（`AGENTS.md` 里写的 `MPDLL\Project\CIV5MPDLL` 已过时。）

### 5.2 `GetAlly` 是否覆盖 SP 的新同盟概念

需验证两点：

- 永久同盟（`IsPermanentAlly`）是否也满足 `GetAlly() == iPlayer`
- 被代理战争（`IsProxyWarActiveForMajor`）影响时同盟状态如何表现

验证方式：进游戏用调试打印遍历所有城邦，同时输出 `GetAlly()` 与 `IsPermanentAlly()`。

### 5.3 22–63 城邦对都护范围的实际影响

`baseRange = 8` 是按"标准城邦密度"定的。若选 63 城邦，地图单位面积内城邦密度大幅上升，
范围 8 格内可能出现远超预期的城邦数。

需要在两种设置下各开一局，打印「单城 8 格内同盟城邦数」，用数据决定 A1 的上限值。

---

## 六、建议的执行顺序

1. **先实测**（不改代码）：开一局 63 城邦，记录
   - 单座都护城 8 格内的同盟城邦数
   - 一局下来 `PlayerCompletedQuest` 触发次数
   - 苏武持节生效时的同盟数
2. **再做 A1 + A2**（两个高风险项，改动小、收益明确）
3. 看实测结果决定 A3 / A5
4. A4 只在确认失衡后考虑
5. A6 可随时做（纯展示）

---

## 附录：本次评估的取证方式

| 结论 | 取证方式 |
|---|---|
| CSUA 1178 条 / 132 列 | 解析 `Gameplay\XML\CSUA\CSUA.xml` 的 `<Row>` 与字段名 |
| 20 条新任务 | 读取 `Gameplay\SQL\Quests\SP_Quests.sql` 全部 20 条 INSERT |
| 25 个新间谍 API | 扫 `CvLua*.cpp` 的 `Method(...)` 注册 |
| 22–63 城邦选项 | 读取 `SP_CityStateSelection.sql` 的 42 个 GameOption |
| 城邦建筑裁剪 | 读 `CityStatesAndBarbarianOverrides.sql` 的 TRIGGER 体 |
| 都护四个系数 | 读 `Lua\Han Script.lua` L743 / L1425 / L857 / L876 / L1494 |
| 任务送兵 | 读 `Lua\Han Script.lua` L289-314 |
| 汉对三系统覆盖 = 0 | 全工程正则扫描 CSUA / Quest / Spy 关键字 |
| 汉未声明 Mod 依赖 | 解析 `.civ5proj`：`<Mod id=` 0 处、`.dll` 0 处 |

**未取证、标注为"待验证"的**：
- `GetAlly` 与 `IsPermanentAlly` 的关系
- 22–63 城邦下的实际密度
- 一局内 Quest 的实际触发次数
