# 军功爵 / 武功爵 / 首功 · 全面 DLL 化设计（B1–B7）

> 状态：设计稿，未实现。
> 目标：把爵位系统的**静态数据、获取规则、运行时状态、结算逻辑**全部移入 MPDLL，
> 对外只暴露**通用的 DB 表 + 通用 Lua 绑定 + 通用事件**，MPDLL 不包含任何“汉”字逻辑，
> 也不新增 Lua 文件；汉只负责插入数据行和展示 UI。
> 范围：B1–B7（军功爵、武功爵、首功）。编年系统（E3）仍在 Lua，本批只通过通用计数器桥接。

---

## 1. 总体分层

| 层 | 内容 | 归属 |
|---|---|---|
| 静态数据 | 阶梯、等级、门槛、价格、转换、上限、出生等级、获取规则 | DB 表（MPDLL 建表，模组插行） |
| 运行时状态 | 单位每阶梯累计点数、玩家命名计数器 | `CvUnit` / `CvPlayer` 成员，随存档序列化 |
| 规则执行 | 战斗/破城/出生/升级时结算点数、自动晋升、购买、折算 | MPDLL C++ |
| 展示/交互 | 爵位面板、按钮、确认框、编年日志、音效 | 汉 Lua（只读绑定 + 调用动作绑定） |

原则：

1. **MPDLL 不硬编码汉**：表里没有 `HAN_` 逻辑；引擎只认 `RankType`、`CivType`、规则行。
2. **MPDLL 不带 Lua**：不新增 `Lua/` 文件；接口是 DB 表 + `CvUnit`/`CvPlayer` 的 Lua 方法。
3. **DB 管规则，DLL 管状态**：`PTS` 等每局变化的状态不进 DB。
4. **参数行优先，Formula 仅作扩展**：精英斩首 3/8 已改为显式列 `FormulaType='ELITE_KILL'` + `ElitePoints`，不再使用 LuaFormula。
5. **旧接口不变**：不破坏现有 A1–A5 的列和 Lua 方法；B 组新增独立表和绑定。

---

## 2. DB 表（MPDLL 创建，模组填行）

文件建议：`(1) CIV5MPDLL/DB/PROMOTIONS/PromotionRank.sql`，全部 `CREATE TABLE IF NOT EXISTS`。

### 2.1 阶梯元数据 `PromotionRankLadders`

```sql
CREATE TABLE IF NOT EXISTS PromotionRankLadders (
    ID                       integer primary key autoincrement,
    Type                     text not null unique,  -- HAN_MERIT_MIL
    CivType                  text default null,     -- CIVILIZATION_SP_HAN；null = 所有文明
    ExclusiveGroup           text default null,     -- HAN_MERIT；同组阶梯互斥
    GatePointsType           text default null,     -- HAN_CHRONICLE；该阶梯的额外门槛计数器
    BlockPointsUntilRanked   integer default 0,     -- 1: 同组已有他阶梯爵位而本阶梯尚无时，冻结本阶梯点数
    BlockPurchaseIfOtherRank integer default 0,     -- 1: 同组已有他阶梯爵位时不能购买本阶梯
    CombatOnly               integer default 0,     -- 1: 仅战斗单位参与
    ChronicleType            text not null default '', -- 编年流水目标（空 = 不记录）
    ChronicleLogKind         text not null default ''  -- 编年流水 a 字段（MIL / WU）
);
```

汉数据：

| Type | CivType | ExclusiveGroup | GatePointsType | BlockPointsUntilRanked | BlockPurchaseIfOtherRank | CombatOnly | ChronicleType | ChronicleLogKind |
|---|---|---|---|---|---|---|---|---|
| `HAN_MERIT_MIL` | `CIVILIZATION_SP_HAN` | `HAN_MERIT` | null | 1 | 0 | 1 | `HAN_CHRONICLE` | `MIL` |
| `HAN_MERIT_WU` | `CIVILIZATION_SP_HAN` | `HAN_MERIT` | `HAN_CHRONICLE` | 0 | 1 | 1 | `HAN_CHRONICLE` | `WU` |

> 编年流水 M 条目（升爵记录）由 C++ `PlayerChronicle::OnPromotionRankChanged` 写入：
> 仅点数晋升/购爵/折算（reason 0/1/2）且新等级大于旧等级时记录，格式 `M:turn:tier:MIL|WU:等级~@UNIT~id~type`；
> 出生、直接授予、升级不写 M 流水。

### 2.2 等级行 `UnitPromotions_Rank`（已拍板）

```sql
CREATE TABLE IF NOT EXISTS UnitPromotions_Rank (
    PromotionType      text not null references UnitPromotions(Type),
    RankType           text not null references PromotionRankLadders(Type),
    RankOrder          integer not null,
    PointsRequired     integer default 0,  -- 累计点数门槛；0 = 不走点数晋升
    PurchaseCost       integer default 0,  -- 金币价格；0 = 不可购买
    GatePointsRequired integer default 0,  -- 该阶梯 GatePointsType 的额外门槛；0 = 无
    Band               integer not null default 0,  -- UI 晋升带分段（1 士 / 2 大夫 / 3 卿 / 4 侯）；不参与结算
    PRIMARY KEY (PromotionType, RankType),
    UNIQUE (RankType, RankOrder)
);
```

约定：

- 同 `RankType` 的 `RankOrder` 从 1 连续递增；
- `PointsRequired > 0` 的行按 `RankOrder` 严格递增；
- `PointsRequired = 0` 的行**不参与点数扫描**（如 `MIL_12` 只能册封）；
- 授予某一级时，引擎同时授予该阶梯 `RankOrder <= 目标级` 的所有晋升（累计式，符合汉的 `GrantMil/GrantWu`）。
- `Band` 仅用于爵位卡横向晋升带的分段与配色；`HanMeritData` 据此生成 `BandMil/BandWu` 与 `StageMil/StageWu`，武功第 12 格与军功共用「列侯」。

汉数据：

- `HAN_MERIT_MIL`：`MIL_1..MIL_11` 门槛 `2,4,7,11,16,23,31,40,46,52,66`；`MIL_12` 门槛 0。
- `HAN_MERIT_WU`：`WU_1..WU_11` 点数门槛 0；价格 `100,150,200,300,450,650,900,1000,1200,1500,2000`；`WU_8..WU_11` 的 `GatePointsRequired` 为 `24,42,60,80`。

### 2.3 折算 `PromotionRankConversions`

```sql
CREATE TABLE IF NOT EXISTS PromotionRankConversions (
    SourceLadderType text not null,
    SourceRankOrder  integer not null,
    TargetLadderType text not null,
    TargetRankOrder  integer not null,
    PRIMARY KEY (SourceLadderType, SourceRankOrder, TargetLadderType, TargetRankOrder)
);
```

汉行：`(HAN_MERIT_WU, 7) -> (HAN_MERIT_MIL, 8)`。

- 不需要 `CONV` 标志：折算后单位持有 `WU_7` 与 `MIL_8`，目标级已存在即视为已折算；
- 折算时把目标阶梯点数设为 `max(当前点数, 目标级 PointsRequired)`，并授予目标级及以下晋升。

### 2.4 名额上限 `PromotionRankCaps`

```sql
CREATE TABLE IF NOT EXISTS PromotionRankCaps (
    LadderType    text not null,
    RankOrder     integer not null,
    GatePointsMin integer default 0,  -- 阶梯 GatePointsType 的当前值 >= 此值
    MaxCount      integer not null,   -- 该玩家最多可拥有多少个 RankOrder >= 此级 的存活单位
    PRIMARY KEY (LadderType, RankOrder, GatePointsMin)
);
```

汉行（只给 `WU_11`）：

| GatePointsMin | 0 | 24 | 42 | 60 | 80 | 102 | 120 | 140 | 160 | 180 | 208 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| MaxCount | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 |

即原来的 `WeiMax = era.wei`，但由数据定义，不再写死在 Lua。

### 2.5 出生等级 `PromotionRankBirths`

```sql
CREATE TABLE IF NOT EXISTS PromotionRankBirths (
    UnitType   text not null references Units(Type),
    LadderType text not null,
    RankOrder  integer not null,
    PRIMARY KEY (UnitType, LadderType)
);
```

汉数据：

```sql
-- 精英：ProjectPrereq 指向 MaxGlobalInstances = 1 的项目 → MIL 5
INSERT OR REPLACE INTO PromotionRankBirths (UnitType, LadderType, RankOrder)
SELECT DISTINCT u.Type, 'HAN_MERIT_MIL', 5
FROM Units u JOIN Projects p ON p.Type = u.ProjectPrereq
WHERE p.MaxGlobalInstances = 1;

-- 次级：两个特供单位 → MIL 2
INSERT OR REPLACE INTO PromotionRankBirths (UnitType, LadderType, RankOrder) VALUES
('UNIT_HAN_CROSSBOWMAN', 'HAN_MERIT_MIL', 2),
('UNIT_HAN_VASSAL_MOUNTEDXBOW', 'HAN_MERIT_MIL', 2);
```

> **相对原计划的修正**：B4 不再用 `Unit_FreePromotions`。
> 原因：精英集合里包含 SP 各文明的限量单位，`Unit_FreePromotions` 按单位类型生效、不能按文明过滤，
> 会把汉的 `PROMOTION_HAN_MIL_*` 发给别的文明。改为 `PromotionRankBirths` + C++ 出生钩子，
> 由阶梯的 `CivType` 过滤，只给汉玩家。同时覆盖 AI 汉（旧 Lua 只处理当前人类玩家）。

### 2.6 获取规则 `PromotionRankRules`

```sql
CREATE TABLE IF NOT EXISTS PromotionRankRules (
    Type        text primary key,             -- HAN_MERIT_BATTLE_DAMAGE
    LadderType  text default null,            -- Target=UNIT 时必填
    CivType     text default null,            -- 为空时沿用阶梯的 CivType
    EventType   text not null,                -- BATTLE_DAMAGE / BATTLE_KILL / CITY_CAPTURE
    Role        text not null,                -- BOTH / ATTACKER / DEFENDER / KILLER / CAPTOR / PLAYER
    Target      text not null default 'UNIT', -- UNIT / PLAYER
    CounterType text default null,            -- Target=PLAYER 时的玩家计数器名
    BasePoints  integer default 0,
    Divisor     integer default 0,            -- 输入值除数；0 = 不除
    InputCap    integer default 0,            -- 输入值上限；0 = 不封顶
    CapPerEvent integer default 0,            -- 单次事件得分上限；0 = 不封顶
    FormulaType text not null default '',     -- 内置公式：'' / ELITE_KILL
    ElitePoints integer not null default 0,   -- ELITE_KILL：精英目标得分（普通目标用 BasePoints）
    Formula     text default null references LuaFormula(Type),
    Enabled     integer default 1
);
```

事件语义：

| EventType | 输入 | 默认公式（无 Formula 时） | 角色 |
|---|---|---|---|
| `BATTLE_DAMAGE` | `attDmg + defDmg` | `BasePoints + Input / Divisor` | `BOTH`（攻守单位都算）、`ATTACKER`、`DEFENDER` |
| `BATTLE_KILL` | 无 | `BasePoints` | `KILLER`（攻击方击毁守方） |
| `CITY_CAPTURE` | 破城后城市人口 | `BasePoints + Input / Divisor` | `CAPTOR`（入城单位） |

- 最终得分先按 `InputCap` 截断输入，再除、加 `BasePoints`，最后按 `CapPerEvent` 截断。
- `FormulaType='ELITE_KILL'` 时：目标单位是该阶梯上出生等级最高的单位（`PromotionRankBirths`
  中达到该阶梯最大出生等级）得 `ElitePoints`，否则得 `BasePoints`。
- `Formula` 非空时覆盖 `BasePoints/Divisor`，返回整数点数（0 = 不得分）；优先级低于 `FormulaType`。
- `Target=UNIT` 时把得分加到 `LadderType` 的点数上；`Target=PLAYER` 时加到玩家计数器 `CounterType`。
- 城市作为攻击方（城打单位）的路径**不结算**，与现有 Lua 一致（当前 Lua 也没有给城市攻击计功）。
- `BATTLE_KILL` 只给攻击方（击毁/俘获守方）；守方击毁攻方不给斩首分，与现有 Lua 一致。

汉数据：

| Type | LadderType | EventType | Role | Target | BasePoints | Divisor | InputCap | CapPerEvent | FormulaType | ElitePoints | Formula |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `HAN_MERIT_BATTLE_DAMAGE` | `HAN_MERIT_MIL` | `BATTLE_DAMAGE` | `BOTH` | UNIT | 0 | 25 | 200 | 6 | '' | 0 | null |
| `HAN_MERIT_BATTLE_KILL` | `HAN_MERIT_MIL` | `BATTLE_KILL` | `KILLER` | UNIT | 3 | 0 | 0 | 0 | `ELITE_KILL` | 8 | null |
| `HAN_MERIT_CITY_CAPTURE` | `HAN_MERIT_MIL` | `CITY_CAPTURE` | `CAPTOR` | UNIT | 15 | 4 | 0 | 0 | '' | 0 | null |
| `HAN_MERIT_FIRST_MERIT` | null | `BATTLE_KILL` | `KILLER` | PLAYER | 1 | 0 | 0 | 0 | '' | 0 | null |

`HAN_MERIT_FIRST_MERIT` 的 `CivType = CIVILIZATION_SP_HAN`，`CounterType = HAN_FIRST_MERIT`。

精英斩首：`FormulaType='ELITE_KILL'`，普通目标 `BasePoints=3`，精英目标 `ElitePoints=8`；
精英判定与出生等级共用 `PromotionRankBirths`（该阶梯最大出生等级）。原 `FORMULA_HAN_MERIT_KILL_POINTS`
已删除。

### 2.7 B5 常量去哪了

原计划的 7 个 `Defines` 行不再需要，全部落在规则行/上限表：

| 原常量 | 新位置 |
|---|---|
| `DMG_DIVISOR = 25` | `PromotionRankRules.Divisor` |
| `DMG_BATTLE_CAP = 6` | `PromotionRankRules.CapPerEvent` |
| `DMG_CLAMP = 200` | `PromotionRankRules.InputCap` |
| `CITY_CAPTURE_BASE = 15` | `PromotionRankRules.BasePoints` |
| `CITY_CAPTURE_POP_DIVISOR = 4` | `PromotionRankRules.Divisor` |
| `KILL_POINTS = 3 / ELITE = 8` | `PromotionRankRules.BasePoints / ElitePoints`（`FormulaType='ELITE_KILL'`） |
| `WEI_MAX = 11` | `PromotionRankCaps` 最后一行 |

---

## 3. 运行时状态（C++）

### 3.1 `CvUnit`

实际实现：`FAutoVariable<CvString, CvUnit> m_strPromotionRankState`，以
`v1;LADDER=POINTS;...` 字符串保存每阶梯累计点数，挂在 `m_syncArchive` 的**末尾**追加。
这样旧档的 archive 条目数更少，读取时新字段保持默认空串并触发迁移，**不需要修改版本号**。

- `MIL` / `WU` 等级**不单独存**：由单位身上持有的阶梯晋升推导（最高 `RankOrder`）。
- `CONV` **不单独存**：`WU_7` + `MIL_8`（及以上）即已折算；`BlockPointsUntilRanked` 自动恢复 MIL 点数。
- `reset()` 清空状态串。

### 3.2 `CvPlayer`

实际实现：`FAutoVariable<CvString, CvPlayer> m_strPromotionRankState`，格式同上
（key 为 `HAN_CHRONICLE`、`HAN_FIRST_MERIT` 等计数器名）。
`CvPlayer` 不使用 archive 存盘，因此该字段在 `CvPlayer::Write` 末尾显式写出、在 `CvPlayer::Read`
末尾按 `CvPlayer` 自身存档版本（`g_CurrentCvPlayerVersion` 16→17）读取；**不改 MPDLL/SP 模组版本**。

- 编年点数（`HAN_CHRONICLE`）：在 E3 把编年搬进 C++ 之前，由汉 Lua 在点数变化时调用
  `player:SetPromotionRankCounter("HAN_CHRONICLE", points)` 同步；购买前再同步一次保证门槛判断最新。
- 首功（`HAN_FIRST_MERIT`）：由 `PromotionRankRules` 在 C++ 内累加，不再需要 Lua 统计。

### 3.3 旧存档兼容

旧存档兼容已移除（2026-12-22）：`PromotionRankLadders.LegacyPointsKey` / `LegacyRankKey` 列与旧
`ScriptData`（`PTS` / `MIL` / `WU`）惰性迁移代码已删除。

- 新单位在 `CvUnit::initWithNameOffset` 末尾由 `OnUnitCreated` 初始化为 `v1` 并直接发等级/点数。
- 没有状态串的单位仍按 `PromotionRankBirths` 补一次出生等级。
- 升级：`OnUnitUpgraded` 在 `convert` 前合并点数并清理互斥冲突，`convert` 后调用
  `RefreshRankPromotions` 按点数重新补回被 `convert` 清掉的出生晋升。

---

## 4. C++ 模块与钩子

新增：`CvGameCoreDLL_Expansion2/CvPromotionRank.h/.cpp`（namespace/class `PromotionRank`），
负责 DB 缓存、点数结算、购买/折算/授予、事件派发、序列化辅助。

### 4.1 DB 缓存

- `PerformDatabasePostProcessing()` 里只调用 `PromotionRank::ResetCache()` 清缓存；首次实际访问时
  一次性 `SELECT *` 读入 `std::vector` / `map`，运行期零 SQL（此时信息表已缓存，可解析晋升/单位/公式 ID）。
- 异常行跳过；阶梯按 `ID` 索引，规则按 `Type` 索引；`RankType` 字符串是状态 key。

### 4.2 钩子位置

| 时机 | 位置 | 动作 |
|---|---|---|
| 单位创建 | `CvUnit::initWithNameOffset` 应用免费晋升之后 | `OnUnitCreated`：按 `PromotionRankBirths` 给该玩家文明发等级/点数；标记已迁移 |
| 单位升级 | `CvUnit::DoUpgradeTo` 中 `pNewUnit->convert(this, true)` 前 | 复制旧单位点数；`convert` 后确保晋升（合并规则沿用旧 `MergeMerit`：旧单位为权威，双轨互斥保持） |
| 战斗结算 | `ResolveMeleeCombat` / `ResolveRangedUnitVsCombat` / `ResolveAirUnitVsCombat` / `ResolveAirSweep` 末尾（以单位为攻方的路径） | `OnBattleResolved`：`BATTLE_DAMAGE`、`BATTLE_KILL` 规则 |
| 破城 | `CvUnit::setXY` 的 `acquireCity(pNewCity, true, false)` 返回后 | `OnCityCaptured`：`CITY_CAPTURE` 规则（用新城市人口） |
| 读档/首回合 | `doTurn` 一次 | 按需初始化缺少状态串的单位 |

- 每个结算入口只调用一次（旧 Lua 的 `BattleCustomDamage` 每场触发两次，C++ 直接走结算函数，天然只算一次）。
- 攻方阵亡不给攻方点数；守方阵亡/被俘不给守方点数；`BATTLE_KILL` 仅在守方单位被击毁/俘获时给攻方。
- 伤害取 `iAttackerDamageInflicted + iDefenderDamageInflicted`（近战含反击伤害；远程守方伤害为 0）。

### 4.3 点数与晋升

`AddPoints(unit, ladder, pts, reason)`：

1. 校验阶梯 `CivType`、`CombatOnly`；
2. 若 `BlockPointsUntilRanked` 且同组其他阶梯有爵、本阶梯无爵 → 不加点（冻结）；
3. 加点；
4. 扫描本阶梯 `PointsRequired > 0` 的行，取 `PointsRequired <= 点数` 的最大 `RankOrder` 为目标级；
5. 目标级高于当前级时，补发 `RankOrder <= 目标级` 的晋升，发一次 `PromotionRankChanged`（old/new）；
6. `PointsRequired = 0` 的行不会被点数扫描选中。

### 4.4 购买 / 折算 / 授予

`PurchaseRank(unit, ladder, rankOrder)`：

- 等级存在且 `PurchaseCost > 0`；`rankOrder == 当前级 + 1`；
- 若 `BlockPurchaseIfOtherRank` 且同组其他阶梯有爵 → 拒绝；
- `GatePointsRequired > 0`：玩家计数器 `GatePointsType` >= 门槛；
- 上限：`GetMaxCount(player, ladder, rankOrder)` 与 `CountUnitsAtRank(player, ladder, rankOrder)` 比较；
- 金币足够则扣款、补发晋升、发事件（reason = PURCHASE）；
- 引擎不替 UI 弹确认框，确认由 Lua 负责。

`ConvertRank(unit, sourceLadder, targetLadder)`：

- 匹配 `PromotionRankConversions` 且 `当前源阶梯等级 == SourceRankOrder`、目标级尚未持有；
- 目标点数 = `max(当前, 目标级 PointsRequired)`；补发目标级及以下晋升；发事件（CONVERSION）。

`GrantRank(unit, ladder, rankOrder, reason)`：

- 特殊授予（册封/事件/调试），不检查价格/门槛/上限；
- 目标级 `PointsRequired > 0` 时把点数抬到至少该值；补发晋升；发事件（GRANT）。

### 4.5 通用事件

在 `CustomMods.h` 按现有 `GAMEEVENT_*` 机制新增：

```text
GameEvents.PromotionRankChanged(iPlayer, iUnit, iLadderID, iOldRank, iNewRank, iPromotion, iReason)
```

- `iLadderID` = `PromotionRankLadders.ID`，Lua 可用 `GameInfo.PromotionRankLadders[iLadderID].Type` 取回 `RankType`；
- `iReason`：`0 = POINTS, 1 = PURCHASE, 2 = CONVERSION, 3 = GRANT, 4 = BIRTH, 5 = MIGRATION`；
- 只在等级变化时触发；迁移（MIGRATION）和出生（BIRTH）也触发，Lua 可按 reason 忽略记功/音效。

---

## 5. 通用 Lua 接口（MPDLL 绑定，不带 Lua 文件）

### 5.1 `CvUnit`（`CvLuaUnit.cpp` 注册）

| 方法 | 返回 | 用途 |
|---|---|---|
| `GetPromotionRankPoints(sLadder)` | int | 当前阶梯累计点数 |
| `GetPromotionRank(sLadder)` | int | 当前实际等级（最高已持有 RankOrder；无爵 = 0） |
| `GetPromotionRankNextPoints(sLadder)` | int | 下一可点数到达级的门槛；无 = 0 |
| `GetPromotionRankPurchaseCost(sLadder, iRank)` | int | 该级价格（0 = 不可买） |
| `GetPromotionRankGateRequired(sLadder, iRank)` | int | 该级额外门槛 |
| `CanBuyPromotionRank(sLadder, iRank)` | bool | 全部校验（含金币/门槛/上限/互斥） |
| `BuyPromotionRank(sLadder, iRank)` | bool | 实际扣款并发晋升 |
| `CanConvertPromotionRank(sSourceLadder, sTargetLadder)` | bool | 是否可折算 |
| `ConvertPromotionRank(sSourceLadder, sTargetLadder)` | bool | 实际折算 |
| `GrantPromotionRank(sLadder, iRank)` | bool | 特殊授予（册封/调试） |
| `RevokePromotionRank(sLadder, iRank)` | bool | 撤销该阶及以上晋升（列侯褫夺/调试） |
| `GetPromotionRankLadderType(iLadderID)` | string | 事件里 ID → RankType（可选，便于 Lua 不依赖 GameInfo 索引） |

### 5.2 `CvPlayer`（`CvLuaPlayer.cpp` 注册）

| 方法 | 返回 | 用途 |
|---|---|---|
| `GetPromotionRankCounter(sCounter)` | int | 读命名计数器（`HAN_CHRONICLE` / `HAN_FIRST_MERIT`） |
| `SetPromotionRankCounter(sCounter, iValue)` | void | 写计数器（编年同步桥） |
| `ChangePromotionRankCounter(sCounter, iDelta)` | void | 增减计数器 |
| `GetPromotionRankGatePoints(sLadder)` | int | 读该阶梯的门槛点数 |
| `GetPromotionRankMaxCount(sLadder, iRank)` | int | 解析上限（0 = 不限） |
| `CountPromotionRankUnits(sLadder, iRank)` | int | 存活单位中等级 >= iRank 的数量（军卫已用） |

### 5.3 只读 DB 访问

阶梯、等级、规则、上限等静态数据，Lua 直接用引擎标准接口读取，不需要 MPDLL 额外封装：

```lua
for row in GameInfo.UnitPromotions_Rank() do ... end
local ladder = GameInfo.PromotionRankLadders["HAN_MERIT_MIL"]
```

---

## 6. 汉侧改造

### 6.1 数据文件

新增 `SQL/Han_MeritRanks.sql`（或拆成 `Han_MeritRanks.sql` + `Han_MeritRules.sql`），
插 `PromotionRankLadders`、`UnitPromotions_Rank`、`PromotionRankConversions`、
`PromotionRankCaps`、`PromotionRankBirths`、`PromotionRankRules`、`LuaFormula`。
- 必须排在 `Han_Merit.sql` 之后（晋升行先存在）；
- 全部数据行用 `HAN_MOD_OPTIONS` 保险丝（`EXISTS (SELECT 1 FROM CustomModOptions WHERE Name='HAN_MOD_OPTIONS' AND Value=1)`），
  与 A2–A5 一致；`HAN_MERIT` 子开关等后续拆分再加；
- 登记进 `.civ5proj` 和 `.modinfo`（UpdateDatabase 顺序同 `.civ5proj`）。

### 6.2 `UI/HanMeritData.lua`

- 删除硬编码 `MIL_CUM / WU_PRICE / ERA_NEED / MIL_MAX / WU_MAX / WEI_MAX / PromMil / PromWu`；
  启动时从 `GameInfo.UnitPromotions_Rank` 按 `RankType` 生成只读数组（`PointsRequired > 0` 才进 `MIL_CUM`，
  保持 `MIL_CUM[12]` 为 nil 的现有 UI 行为）。
- `Get(unit)` 改为读 C++ 绑定：
  `MIL = unit:GetPromotionRank("HAN_MERIT_MIL")`、
  `WU = unit:GetPromotionRank("HAN_MERIT_WU")`、
  `PTS = unit:GetPromotionRankPoints("HAN_MERIT_MIL")`、
  `CONV = (MIL >= 8 and WU == 7) and 1 or 0`。
- `Set` 删除；`GetWeiUsed` → `player:CountPromotionRankUnits("HAN_MERIT_WU", 11)`；
  `GetWeiMax` → `player:GetPromotionRankMaxCount("HAN_MERIT_WU", 11)`（或继续用 `HanChronicleData.GetWeiMax`，两处需保持一致）。
- `GetChroniclePoints` → `player:GetChroniclePoints("HAN_CHRONICLE")`；
  编年点数变化时由 C++ `CvPlayerChronicle` 自动同步 `HAN_CHRONICLE` 爵位计数器，Lua 不再写回。
- `IsEliteType` 保留给 UI 显示/公式使用；`BirthRank` 删除（出生由 C++ 按表处理）。

### 6.3 `UI/HanMerit.lua`

删除：
- `GrantMil` / `GrantWu` / `AddPoints` / `BirthRank` / `EnsureElite`；
- `BuyLevel` 里的价格/门槛/上限/扣款逻辑（改为确认后调 `u:BuyPromotionRank(...)`）；
- `Convert` 里的状态改写（改为 `u:ConvertPromotionRank("HAN_MERIT_WU", "HAN_MERIT_MIL")`）；
- `OnUnitCreated` / `OnUnitUpgraded` / `MergeMerit` / `OnBattleStarted` / `OnBattleJoined` / `OnBattleFinished` / `OnBattleDamage`；
- `ScriptData` 读写。

保留/新增：
- 单位选择、面板刷新、确认框；
- 监听 `GameEvents.PromotionRankChanged`：仅当前人类汉玩家时，
  按 `iReason` 播放音效、`HanChronicleData.AddCounter("WAR_LEVEL", delta)`、`AddMeritLog(...)`、
  `LuaEvents.HanMerit_LevelUp(...)`、刷新 UI；
- 购买前同步编年计数器（保证门槛最新）。

### 6.4 `HanMeritCard.lua` / `HanMeritPlaque.lua` / `HanMeritData` 调试栏

- 继续用 `HanMeritData` 的只读数组/`Get`，界面显示不变；
- 调试栏（`HanDebug` 默认关闭）不再直接写 ScriptData/晋升，改用 `GrantPromotionRank` / `SetPromotionRankPoints` 类绑定或直接删除调试写入路径。

---

## 7. 验收清单

1. **出生**：新造精英汉单位得到 `MIL_1..5`、PTS = 16；次级得到 `MIL_1..2`、PTS = 4；AI 汉同样生效；非汉精英不得汉晋升。
2. **战斗**：攻守双方伤害分 `floor((att+def)/25)`、单场上限 6；攻方击毁/俘获守方得 3/8 斩首分；守方击毁攻方不给斩首分；城市攻击单位不计分。
3. **攻城**：攻城伤害分正常；破城得 `15 + 破城后人口/4`；只给入城单位。
4. **购买**：只能逐级买；MIL > 0 不能买；8–11 级编年门槛 24/42/60/80；11 级按编年点数 1..11 个名额；金币扣款正确。
5. **折算**：WU 7 → MIL 8，PTS 至少 46；折算后 MIL 点数恢复增长；不能再买 WU。
6. **封顶**：点数自动晋升止于 MIL 11；MIL 12 只能 `GrantPromotionRank` 授予。
7. **迁移**：旧档单位读档后等级/点数不丢、不重复发点；旧档精英无爵者按出生表补发；多次读档不重复。
8. **开关**：`HAN_MOD_OPTIONS=0` 时汉数据行不写入，引擎无阶梯可算；打开后正常。
9. **通用性**：另一个模组只插表行 + 调通用绑定即可运行一条新阶梯，不改 MPDLL 代码。
10. **事件**：每次等级变化触发一次 `PromotionRankChanged`；音效/编年日志只对当前人类汉触发一次。
11. **首功**：汉单位击毁/俘获敌方单位时 `HAN_FIRST_MERIT` +1；可被 Lua 读取。
12. **性能**：战斗钩子只遍历规则行；购买时才遍历玩家单位数上限；无每回合全图扫描。

---

## 8. 分批实施

| 阶段 | 内容 | 说明 |
|---|---|---|
| P1 | MPDLL 建表 + 汉插入 `UnitPromotions_Rank` 等静态数据；`HanMeritData` 改为读 DB（数组/价格/门槛）；Lua 旧逻辑暂时保留 | 先验证 DB 数据与现数值一致，UI 不变 |
| P2 | MPDLL `CvPromotionRank` 模块 + `CvUnit`/`CvPlayer` 状态 + 战斗/破城/出生/升级钩子 + 绑定 + 事件；迁移逻辑 | 核心 DLL 化 |
| P3 | 汉 UI 切到新绑定；删除 Lua 计分/购买/折算/出生/升级逻辑；接事件与编年同步；首功规则行 | 行为切换 |
| P4 | 旧 ScriptData 清理、文档更新（DB_FEATURES_PLAN 的 B 段改为本设计）、回归测试 | 收尾 |

> P1 可以先单独提交，方便先确认 DB 数值；P2/P3 需要一起进游戏验证。

---

## 9. 风险与注意

1. **战斗钩子**：必须只在“以单位为攻方”的结算入口调用，避免与城市攻击路径重复/漏算；攻守死亡状态用结算函数的局部变量（`bDefenderDead` 等）而不是事后查单位。
2. **序列化**：新增 map 字段必须随 DLL 版本号递增；旧档读取走 `uiDllSaveVersion` 判断；多人同步下所有玩家一致。
3. **公式**：精英斩首已改为 C++ 内联判定（`PromotionRankBirths`），不依赖 `LuaFormula`；其余自定义 `Formula` 仍按原机制求值。
4. **`GameInfo` 索引**：`PromotionRankLadders` 有 `ID` 主键，事件传 `iLadderID`；若自定义表按 ID 索引不可用，则改用 `GetPromotionRankLadderType(iLadderID)` 绑定兜底。
5. **SQL 加载顺序**：MPDLL 建表必须先于汉插行；汉的等级行必须先于 `Han_Merit.sql` 中的晋升行之后。
6. **AI 汉**：C++ 钩子覆盖所有玩家；旧 Lua 只处理当前人类玩家，AI 汉会首次获得出生爵位和战斗计功，属于有意修正，需进游戏确认平衡。
7. **旧档兼容**：`EnsureElite` 的“选中时补爵”迁移到读档/首回合扫描；迁移期间不发 UI 音效/编年日志。
