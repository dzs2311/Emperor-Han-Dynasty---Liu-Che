# 大汉帝国 · 事件系统（D 组）DLL 化设计

> 状态：D-1/D-2/D-3 已实现（D-4 城级事件 UI 未做）。写于 2026-12-22，同日补实现记录（见第 10 节）。
> 目标：把汉编年事件系统（D1–D4）从 Lua 数据 + ScriptData 迁移到
> 「通用 DB 表 + C++ 运行时 + 薄 Lua 封装」，并保留现有 53 条事件的行为。
> 参考：VP（`D:\Civ5Projects\VP\Community-Patch-DLL`）的
> `Events` / `EventChoices` / `CityEvents` / `CityEventChoices` 表族、
> `CvPlayer::DoEvents`、`IsEventValid`、`DoEventChoice`、`AI_DoEventChoice`。
> 相关文件（计划新增）：
> - MPDLL：`DB/API/ModEvent.sql`、`CvGameCoreDLL_Expansion2/CvModEvents.h/.cpp`
> - 汉：`SQL/Han_Events.sql`

---

## 1. 范围与边界

迁移到 DB/C++（玩法）：

- 事件定义、选项、产出、代价、AI 偏好、触发条件
- 触发判定、随机概率/累计、加权选择、冷却、持续时间/过期
- 人类选择与 AI 自动选择
- 城级事件的判定与按城市状态
- 计数器、标志、锁定、队列
- 旧 `HANEVT=` / `HANEVTQ=` / `HANVAR=` 的状态迁移
- 效果结算与预览、`SVC_EVENT`、提前达成加分、年表日志

留在 Lua/XML（UI）：

- `UI/HanEvents.lua` 弹窗渲染、点击、关闭、接续下一条
- 文本键 `TXT_KEY_HAN_EVT_<id>_*`、图片 `Han_Evt_<id>.dds`（继续按事件 ID 约定）
- `HanEventsData` / `HanEventsEffects` / `HanEventsTrigger` 对外 API 名保留，改为薄封装

暂不实现（VP 有、当前不必要）：

- 事件链接/链式事件（`Event_EventLinks` / `EventChoice_EventLinks`）
- 通知（Notification）系统
- 全局事件（一个玩家触发后给所有玩家触发）
- 城级事件 UI（只开放 DB/C++/Lua API 和 GameEvent，界面后续按需补）

---

## 2. 数据库设计

新增 MPDLL `DB/API/ModEvent.sql`。事件 ID 继续使用现有字符串（`JY1`…`HY5`），
这样旧文本、旧图片、旧存档中的 `HANEVT=JY1:1:12` 都不用改。

### 2.1 `ModEvents`

```sql
CREATE TABLE IF NOT EXISTS ModEvents (
    Type                     text primary key,
    CivType                  text default null references Civilizations(Type),
    Scope                    text not null default 'PLAYER',  -- PLAYER / CITY
    ChronicleTier            integer not null default 0,       -- 汉编年层级，排序/提前达成
    RequireHuman             boolean not null default 0,       -- 0=人类+AI，1=仅人类

    -- 随机与调度
    RandomChance             integer not null default 0,       -- 0=必定, -1=禁用, 1-100=%
    RandomChanceDelta        integer not null default 0,       -- 失败后下次累加
    EventCooldown            integer not null default 0,
    IgnoresGlobalCooldown    boolean not null default 0,
    IsOneShot                boolean not null default 0,
    Weight                   integer not null default 100,     -- 加权选择权重

    -- 玩家级过滤（0/false = 不要求）
    MinimumCities            integer not null default 0,
    MinimumCapitalPopulation integer not null default 0,
    MinimumPolicies          integer not null default 0,
    MinimumTechs             integer not null default 0,
    MinimumGreatPeople       integer not null default 0,
    MinimumGold              integer not null default 0,
    MinimumAllies            integer not null default 0,
    MinimumWorldWonders      integer not null default 0,
    MinimumChronicleTier     integer not null default 0,
    MinimumBuildingClassCount integer not null default 0,
    MinimumKills             integer not null default 0,
    MinimumLost              integer not null default 0,
    MinimumPeaces            integer not null default 0,
    MinimumFounded           integer not null default 0,
    MinimumCaptured          integer not null default 0,
    RequiresAtWar            boolean not null default 0,
    RequiresFlagMonument     boolean not null default 0,
    RequiresFlagTemple       boolean not null default 0,
    RequiresFlagGarden       boolean not null default 0,
    RequiresFlagGranary      boolean not null default 0,
    RequiresFlagWonder       boolean not null default 0,
    RequiresFlagTradeRoute   boolean not null default 0,
    RequiresFlagMounted      boolean not null default 0,

    -- 城级过滤（Scope='CITY'）
    MinimumCityPopulation    integer not null default 0,
    MaximumCityPopulation    integer not null default 0,
    CityCapitalOnly          boolean not null default 0,
    CityCoastalOnly          boolean not null default 0,
    CityRiverOnly            boolean not null default 0,
    CityRequiresGarrison     boolean not null default 0,
    CityRequiresOccupied     boolean not null default 0,
    CityRequiresResistance   boolean not null default 0,
    CityRequiresWLTKD        boolean not null default 0,
    CityHasTradeConnection   boolean not null default 0,
    CityHasAnyReligion       boolean not null default 0,

    RequiredEra              text default null references Eras(Type),
    ObsoleteEra              text default null references Eras(Type)
);
```

### 2.2 `ModEvent_Choices`

```sql
CREATE TABLE IF NOT EXISTS ModEvent_Choices (
    EventType                text not null references ModEvents(Type),
    ChoiceIndex              integer not null,   -- 1=甲, 2=乙

    IsOneShot                boolean not null default 0,
    EventChance              integer not null default 0,   -- 0=必成功, 1-100=%
    EventDuration            integer not null default 0,   -- 0=永久
    EventDurationScaling     boolean not null default 0,
    Expires                  boolean not null default 0,
    AIWeight                 integer not null default 100,

    TreasureItemType         text default null,
    PolicyType               text default null references Policies(Type),
    BuildingType             text default null references Buildings(Type),
    UnitType                 text default null references Units(Type),
    SpecialistType           text default null references Specialists(Type),
    GreatPeopleScaleType     text not null default 'FLAT_PER_CITY',
    GreatPeopleValue         integer not null default 0,

    GoldenAgeTurns           integer not null default 0,
    CityStateInfluence       integer not null default 0,
    PopGrowthPercent         integer not null default 0,
    CombatExperience         integer not null default 0,
    WarPoints                integer not null default 0,
    FreePolicies             integer not null default 0,
    Plots                    integer not null default 0,
    Moves                    integer not null default 0,

    PRIMARY KEY (EventType, ChoiceIndex)
);
```

### 2.3 子表

```sql
-- 产出效果
CREATE TABLE IF NOT EXISTS ModEventChoice_Yields (
    EventType   text not null references ModEvents(Type),
    ChoiceIndex integer not null,
    SortOrder   integer not null default 0,
    ApplyTo     text not null default 'PLAYER',  -- PLAYER / CITY / CAPITAL / ALL_CITIES
    YieldType   text not null references Yields(Type),
    ScaleType   text not null default 'FLAT',
    Value       integer not null default 0,
    PRIMARY KEY (EventType, ChoiceIndex, SortOrder)
);

-- 选项代价（随机失败前扣除）
CREATE TABLE IF NOT EXISTS ModEventChoice_CostYields (
    EventType   text not null references ModEvents(Type),
    ChoiceIndex integer not null,
    YieldType   text not null references Yields(Type),
    Value       integer not null default 0,
    PRIMARY KEY (EventType, ChoiceIndex, YieldType)
);

-- AI 偏好
CREATE TABLE IF NOT EXISTS ModEventChoice_Flavors (
    EventType   text not null references ModEvents(Type),
    ChoiceIndex integer not null,
    FlavorType  text not null references Flavors(Type),
    Flavor      integer not null default 0,
    PRIMARY KEY (EventType, ChoiceIndex, FlavorType)
);

-- 建筑类数量条件（Temple = Shrine + Temple 合计）
CREATE TABLE IF NOT EXISTS ModEvent_BuildingClasses (
    EventType         text not null references ModEvents(Type),
    BuildingClassType text not null references BuildingClasses(Type),
    PRIMARY KEY (EventType, BuildingClassType)
);

-- 资源数量条件
CREATE TABLE IF NOT EXISTS ModEvent_RequiredResources (
    EventType    text not null references ModEvents(Type),
    ResourceType text not null references Resources(Type),
    Quantity     integer not null default 1,
    PRIMARY KEY (EventType, ResourceType)
);

-- 旧 HANEVT / HANEVTQ / HANVAR 迁移
CREATE TABLE IF NOT EXISTS ModEvent_LegacyKeys (
    CivType      text not null references Civilizations(Type),
    Kind         text not null,
    ScriptPrefix text not null,
    PRIMARY KEY (CivType, Kind)
);
```

### 2.4 全局参数（`Defines`）

| Name | 默认 | 含义 |
|---|---|---|
| `MOD_EVENT_PROBABILITY_EACH_TURN` | 100 | 每回合允许触发玩家事件的全局概率（%） |
| `MOD_EVENT_MIN_DURATION_BETWEEN` | 10 | 玩家触发任意事件后的全局最小间隔（回合） |
| `MOD_CITY_EVENT_PROBABILITY_EACH_TURN` | 100 | 每回合允许触发城级事件的全局概率（%） |
| `MOD_CITY_EVENT_MIN_DURATION_BETWEEN` | 25 | 城级事件全局最小间隔（回合） |

### 2.5 字段语义

- `Scope='PLAYER'`：按玩家判定；`Scope='CITY'`：按玩家每座城市判定。
- 同一事件可同时填多个条件列，全部满足才触发（AND）。
- `MinimumBuildingClassCount` 与 `ModEvent_BuildingClasses` 配合：
  - `PLAYER` 事件统计全帝国该建筑类总数；
  - `CITY` 事件统计该城该建筑类总数。
- `ModEvent_RequiredResources` 按玩家可用资源数量判定。
- `ApplyTo`：
  - `PLAYER`：玩家级产出（当前汉的 gold / culture / faith / science 走这里）
  - `CAPITAL`：首都（当前 `hurry` 产能走这里）
  - `ALL_CITIES`：所有城市
  - `CITY`：城级事件的发生城市
- `ModEvent_Choices` 的 `BuildingType` / `UnitType` / `PopGrowthPercent` 目标随 `Scope`：
  - `PLAYER` → 首都
  - `CITY` → 事件所在城市
- `Expires` + `EventDuration` 到期时撤销可逆效果；目前支持撤销 `PolicyType` 授予和
  `BuildingType` 授予。即时产出、宝物、单位、黄金时代、经验、战功等一次性效果不回收。
- `ModEventChoice_CostYields` 的 `Value` 是正数（扣除量）；玩家付不起时该选项不可选。

---

## 3. C++ 运行时

新增 `CvModEvents.h/.cpp`，与 `CvPlayerFief` / `CvPlayerRelic` 同级。
缓存上述表族，并在 `CvDllDatabaseUtility::PerformDatabasePostProcessing()` 中调用 `ResetCache()`。

### 3.1 状态

`CvPlayer` 新增 `m_strPlayerEventState`，`g_CurrentCvPlayerVersion` 21 → 22。
状态串按节保存（`v1` 版本头）：

- `DONE`：事件 ID、选择索引、回合、成功标记
- `QUEUE`：已触发、等待人类玩家选择的玩家事件
- `LOCKED`：条件达成已锁定的事件
- `FIRED`：一次性事件是否已触发
- `INCREMENT`：每事件累计的随机概率加成
- `COOLDOWN`：每事件剩余冷却
- `PLAYER_COOLDOWN`：玩家全局冷却
- `COUNTERS`：KILLS / LOST / PEACES / FOUNDED / CAPTURED
- `FLAGS`：MONUMENT / TEMPLE / GARDEN / GRANARY / WONDER / TRADE_ROUTE / MOUNTED
- `DURATION`：仍生效的选项及到期回合
- `CHOICE_FIRED`：一次性选项记录
- `CITY:<cityID>`：城级事件状态（按城市 ID 分区）

城级事件状态放在所属玩家的事件状态串中，不新增 `CvCity` 存档字段；
城市易主/销毁时清理旧分区。

### 3.2 触发流程

玩家级：`CvPlayer::doTurn()`（或 `doTurnPostDiplomacy()`）调用 `ModEvents::DoEvents(kPlayer)`。
城级：`CvCity::doTurn()` 调用 `ModEvents::DoCityEvents(kCity)`。

每回合：

1. 递减冷却和持续时间；到期的 `Expires` 选项执行撤销。
2. 更新玩家/城市快照、关税、计数器和粘性标志。
3. 判定未完成事件的条件；条件满足记为 `LOCKED`（保留汉现有“条件达成即锁定”语义）。
4. 检查全局概率和全局冷却。
5. 从 `LOCKED` 事件中选候选：
   - `RandomChance=0`：必定候选，按 `ChronicleTier`、`Type` 排序先到先得
   - `RandomChance>0`：掷 `RandomChance + INCREMENT` 百分比，失败累加 `RandomChanceDelta`；通过者按 `Weight` 加权
   - `RandomChance=-1`：禁用
   - 每玩家（城级为每城）每回合最多触发 1 条
   - `IsOneShot` 触发后不再出现
6. 选中后：
   - 设置 `FIRED`，进入 `QUEUE` / 等待选择
   - 设置事件冷却和全局冷却（`IgnoresGlobalCooldown` 除外）
   - 清零 `INCREMENT`
   - 人类玩家触发 `PlayerModEventQueued` 等 UI 事件
   - AI 玩家立即执行 `AIChooseChoice`，不弹窗

### 3.3 随机、冷却与持续时间

- 随机：`RandomChance`（0 必定 / -1 禁用 / 1–100%）、`RandomChanceDelta`（失败累计）、
  `Weight`（通过者加权选择）。使用按玩家/回合/事件/选项播种的确定性随机，
  保证读档和多玩家结算一致。
- 冷却：`EventCooldown` 每回合递减；`MOD_EVENT_MIN_DURATION_BETWEEN` 控制全局冷却；
  `IgnoresGlobalCooldown` 可绕过全局冷却。
- 持续时间：`EventDuration` 按游戏速度缩放（`EventDurationScaling`），
  到期调用 `CancelChoice` 撤销可逆效果。

### 3.4 AI 选择

1. 若 Lua 钩子 `PlayerModEventOverrideAIChoice` / `CityModEventOverrideAIChoice` 返回处理，
   则跳过自动选择，由 Lua 调 `ChooseModEventChoice`。
2. 否则遍历有效选项，计算：
   `score = AIWeight + Σ(玩家 GrandStrategyAI 对应 Flavor 值 × 选项 Flavor)`
3. 取最高分；同分用确定性随机选一个。
4. 没有偏好数据时，按 `AIWeight` 在有效选项里加权随机（默认相等）。
5. AI 选择结果与人类一致：扣代价、掷 `EventChance`、执行效果、写 `DONE`、
   设置持续/冷却、记录 `SVC_EVENT` 和年表日志。

### 3.5 选择结算

`ChooseModEventChoice(kPlayer, szType, iChoice)`：

1. 校验事件 `ACTIVE`、选项存在、选项有效（代价可付、一次性选项未用）。
2. 先扣 `ModEventChoice_CostYields` 的代价。
3. 掷 `EventChance`：
   - 失败：不执行效果，记录失败，结束该事件；
   - 成功：执行效果。
4. 写 `DONE`（事件 ID、选项、回合、成功标记），出队。
5. 设置 `EventDuration` / `Expires` 计时。
6. 执行效果：
   - 产出：按 `ApplyTo` + `ScaleType`，沿用现有汉公式（时代系数、政策/科技/商人/产能百分比、伟人点分摊）；
   - 对象：`PolicyType`、`BuildingType`、`UnitType`、`TreasureItemType`；
   - 标量：黄金时代、城邦影响力（随时代递增）、首都/城市人口增长、战斗经验、战功（`WAR_LEVEL`）、免费政策/地块/移动力。
7. `SVC_EVENT` 计数（完成 +1，提前达成再 +1）与年表日志由 C++ 写入 `PlayerChronicle`。

### 3.6 钩子与 Lua 绑定

- 计数/标志钩子：`UnitKilledInCombat`（KILLS/LOST）、`PlayerCityFounded`（FOUNDED）、
  战争状态变化（PEACES）、城市攻陷（CAPTURED）、`CvCity::processBuilding`
  （建筑/奇观/神庙等标志）、贸易路线/骑乘单位扫描。
- UI 事件：
  - `PlayerModEventQueued(iPlayer, sType)`
  - `PlayerModEventChanged(iPlayer, sType)`
  - `CityModEventQueued(iCityID, sType)`
  - `CityModEventChanged(iCityID, sType)`
- 扩展钩子：
  - `PlayerModEventCanTake` / `PlayerModEventCanActivate`
  - `PlayerModEventActivated` / `PlayerModEventChoiceActivated`
  - `PlayerModEventOverrideAIChoice`
- Player 绑定：
  - `GetModEventDone` / `IsModEventDone`
  - `GetModEventQueue`
  - `IsModEventChoiceValid(szType, iChoice)`
  - `ChooseModEventChoice(szType, iChoice)`
  - `PreviewModEventChoice(szType, iChoice)`
  - `CheckModEvents`
  - `GetModEventCounter(szKey)`
- City 绑定：
  - `GetModCityEventQueue`
  - `ChooseModCityEventChoice`
  - `PreviewModCityEventChoice`
  - `IsModCityEventChoiceValid`
  - `CheckModCityEvents`

---

## 4. 汉侧数据映射

新增 `SQL/Han_Events.sql`。53 条事件全部对 AI 开放。

### 4.1 事件默认值

- `CivType='CIVILIZATION_SP_HAN'`
- `Scope='PLAYER'`
- `RequireHuman=0`（人类 + AI 都参与）
- `IsOneShot=1`
- `RandomChance=0`、`RandomChanceDelta=0`
- `EventCooldown=0`、`IgnoresGlobalCooldown=1`
- `Weight=100`
- `ChronicleTier` = 原 `era`
- 选项：`EventChance=0`、`EventDuration=0`、`Expires=0`、`IsOneShot=0`

### 4.2 条件映射

- `KILL_10` → `MinimumKills=10`，`LOSE_3` → `MinimumLost=4`
- `POLICY_COUNT_2` → `MinimumPolicies=3`
- `BUILDING_TEMPLE_2` → `MinimumBuildingClassCount=2` +
  `ModEvent_BuildingClasses` 填 `BUILDINGCLASS_SHRINE`、`BUILDINGCLASS_TEMPLE`
- `RESOURCE_HORSE_3` → `ModEvent_RequiredResources` 填 `RESOURCE_HORSE`，`Quantity=3`
- 其余阈值按旧数值原样写入，不修正旧阈值（包括 `ALLY_2` 实际是 6 这类情况）

### 4.3 效果映射

- `y=culture/faith` + `pct` → `ModEventChoice_Yields`：`YIELD_CULTURE` / `YIELD_FAITH`、`POLICY_COST_PCT`
- `y=science` + `tech` → `YIELD_SCIENCE`、`TECH_COST_PCT`
- `y=gold` + `merch` → `YIELD_GOLD`、`MERCHANT_PCT`
- `y=production` + `hurry` → `YIELD_PRODUCTION`、`HURRY_PCT`、`ApplyTo='CAPITAL'`
- `y=greatPeople` → 选项的 `SpecialistType` + `GreatPeopleValue=10` + `GreatPeopleScaleType='FLAT_PER_CITY'`
- `treasure/building/unit/grantPolicy` → 选项的对象列
- `goldenAge/influence/popGrowth/experience/warPoints` → 对应标量列

### 4.4 AI 偏好自动生成

- `AIWeight` 按效果类型给默认基线：默认 100；宝物 130；政策 120；建筑/单位/黄金时代 110
- `ModEventChoice_Flavors` 按效果类型生成默认行，`Flavor` 用 1~10 的相对权重：

| 效果 | 默认 flavor |
|---|---|
| 文化产出 | `FLAVOR_CULTURE` |
| 科技产出 | `FLAVOR_SCIENCE` |
| 金币产出 | `FLAVOR_GOLD` |
| 信仰产出 | `FLAVOR_RELIGION` |
| 产能产出 | `FLAVOR_PRODUCTION` |
| 伟人点 | `FLAVOR_GREAT_PEOPLE` |
| 城邦影响力 | `FLAVOR_DIPLOMACY` |
| 人口增长 | `FLAVOR_GROWTH` |
| 黄金时代 | `FLAVOR_HAPPINESS` |
| 经验/战功 | `FLAVOR_OFFENSE` |
| 宝物 | `FLAVOR_CULTURE` |
| 建筑 | `FLAVOR_INFRASTRUCTURE` |
| 单位 | 按单位类型给 `FLAVOR_OFFENSE` / `FLAVOR_CITY_DEFENSE` / `FLAVOR_NAVAL` 等，默认 `FLAVOR_OFFENSE` |

生成后可在 SQL 里逐条覆盖，不需要改代码。

---

## 5. 旧档迁移

`ModEvent_LegacyKeys` 写入：

| CivType | Kind | ScriptPrefix |
|---|---|---|
| `CIVILIZATION_SP_HAN` | `DONE` | `HANEVT=` |
| `CIVILIZATION_SP_HAN` | `QUEUE` | `HANEVTQ=` |
| `CIVILIZATION_SP_HAN` | `VARS` | `HANVAR=` |

首次访问玩家事件状态时，从 `Player:GetScriptData()` 解析旧键（保留 `#` 终止符和旧格式兜底），
只读不写回：

- `HANEVT` → `DONE`
- `HANEVTQ` → `QUEUE`
- `HANVAR` 的 `c_*` / `f_*` / `lk_*` → 计数器 / 标志 / 锁定
- `fe_*`（标志达成纪年）是旧死代码，不迁移

AI 玩家旧档没有事件状态，从空状态开始；人类旧档按上面迁移。
`atWarWith` 写入新状态串持久化，避免读档后漏算停战。

---

## 6. Lua 与 UI

- `HanEventsData.lua`：从 `GameInfo.ModEvents` / `ModEvent_*` 生成 `LIST` / `BY_ID` /
  `BY_ERA` / `COUNT`；`GetDone` / `IsDone` / `GetQueue` / `GetVars` 改为 C++ 绑定薄封装；
  删除硬编码事件表和 ScriptData 逻辑；UI 仍用 `ev.era` 等字段。
- `HanEventsEffects.lua`：删除所有效果公式；`Preview` / `Apply` / `IsSelectable` 调 C++ 绑定。
- `HanEventsTrigger.lua`：删除监听器、`COND`、计数、标志、锁定、队列、冷却；
  只留 `CheckAll` / `ShowQueued` / `ShowFirstUnfinished` 薄封装。
- `HanEvents.lua`：渲染不动；点击选项调用 `ChooseModEventChoice`；
  监听 `PlayerModEventQueued` 弹出；人类玩家才弹窗，AI 不弹。
- `HanOverview.lua`：继续用 `HanEventsData.GetDone()` / `LIST`，接口不变。
- 城级事件 UI 暂不做，先开放 `City:*` 绑定和 `CityModEventQueued`。

---

## 7. 实施阶段

1. **D-1：核心数据 + 状态迁移 + 玩家事件**
   - `ModEvent_*` 表、`CvModEvents` 缓存/状态/旧档迁移
   - `Han_Events.sql` 53 条事件 + 条件/效果/自动生成 AI 权重和 flavors
   - 确定性触发、锁定、队列、人类与 AI 选择结算、`SVC_EVENT`/日志
   - Lua `HanEventsData` 读表，其他模块薄封装
2. **D-2：随机 / 冷却 / 持续时间 / AI 钩子**
   - 概率、累计、加权选择、事件/全局冷却、持续时间到期撤销
   - AI 选择覆盖钩子、`CanTake` / `CanActivate` 扩展钩子
3. **D-3：城级事件接口**
   - `Scope='CITY'` 判定、城市状态、`CvCity::doTurn`、`City:*` 绑定和 GameEvents
4. **D-4：城级事件 UI（可选）**

每步都可独立编译、部署、测试。

> 大汉后续补充城级事件及城市风格 UI（城旗右侧通知按钮、城市事件弹窗、配图与队列）的规划见
> [`CITY_EVENTS_PLAN.md`](<CITY_EVENTS_PLAN.md>)。

---

## 8. 验证计划

- 数据一致性：旧 Lua 53 条事件（ID/era/条件/选项/效果）与 SQL 逐条对比；
  106 个选项、53 条产出、AI 权重/flavors 行数检查
- 旧档迁移：`HANEVT` / `HANEVTQ` / `HANVAR`（`c_*`、`f_*`、`lk_*`）迁移，旧键不写回
- 确定性路径：条件锁定、每回合 1 条、队列排序、选择后 `SVC_EVENT` / 提前加分 / 年表日志
- AI：AI 汉同样触发；AIWeight + flavor 选最高；无偏好时确定性随机；
  AI 结果与人类记录一致；Lua 覆盖钩子生效
- 随机：概率、`RandomChanceDelta`、加权选择、-1 禁用、0 必定
- 冷却/持续时间：单事件冷却、全局冷却、`IgnoresGlobalCooldown`、
  `EventDuration` 到期撤销政策/建筑
- 城级事件：城市筛选、城市状态隔离、城市易主/销毁清理、`City:*` 绑定
- 现有全部回归测试、3 个存读档检查、20/90 回合

---

## 9. 已确认约定

- 汉 53 条事件全部对 AI 开放（`RequireHuman=0`）
- AI 偏好按效果类型自动生成，可在 SQL 中逐条覆盖
- AI 选择使用 `AIWeight + flavor` 评分，同分用确定性随机
- 汉 53 条默认确定性、一次性、无冷却、无事件级随机，保持旧行为
- 文本键和图片继续按事件 ID 约定，不进入玩法表
- 城级事件状态放在玩家事件状态串的 `CITY:<cityID>` 分区，不修改 `CvCity` 存档字段

---

## 10. 实现记录与偏差（2026-12-22）

D-1 / D-2 / D-3 已实现；D-4（城级事件 UI）未做。实现位置：

- MPDLL：`DB/API/ModEvent.sql`、`CvGameCoreDLL_Expansion2/CvModEvents.h/.cpp`、
  `CvPlayer`（`m_strPlayerEventState`，存档版本 22）、`CvCity`、`CvTeam`、
  `CvDllDatabaseUtility::ResetCache`、`Lua/CvLuaPlayer`、`Lua/CvLuaCity`、`CustomMods.h`
- 汉：`SQL/Han_Events.sql`、`UI/HanEventsData.lua`、`UI/HanEventsEffects.lua`、
  `UI/HanEventsTrigger.lua`、`UI/HanEvents.lua`

与设计稿的差异：

- `ModEvents` 实际增加 `ChronicleType` 列（`MinimumChronicleTier` 需要）；
  新增 `ModEvent_LegacyKeys` 旧档迁移表。
- 状态串为 `v1` 头加 `P`/`C` 前缀行，例如 `PDONE|type|choice|turn|success`、
  `PQUEUE|type`、`CITY|<cityID>` + `CDONE|...`；语义与设计稿的分节一致。
- 建筑/奇观/神庙/贸易路线/骑乘单位标志在每回合的 `UpdateFlags` 中扫描，
  未挂 `CvCity::processBuilding`；计数钩子挂在 `CvPlayer::DoUnitKilledCombat`、
  `foundCity`、`acquireCity` 和 `CvTeam::setAtWar`。
- 随机使用自实现的确定性 roll（FNV-1a + xorshift，按玩家/回合/事件/城 ID/盐值播种），
  不使用 `getJonRandNum`；AI 同分用确定性随机，无 flavor 时按 `AIWeight` 加权随机。
- GameEvents 实际提供：`PlayerModEventQueued`、`PlayerModEventChanged`、
  `PlayerModEventActivated`、`PlayerModEventChoiceActivated`、
  `CityModEventQueued`、`CityModEventChanged`、`CityModEventActivated`、
  `CityModEventChoiceActivated`、`PlayerModEventCanTake`、`PlayerModEventCanActivate`、
  `PlayerModEventOverrideAIChoice`、`CityModEventOverrideAIChoice`。
  `PlayerModEventCanTake` / `PlayerModEventCanActivate` 同时用于玩家级和城级事件。
- Player 绑定在草案之外增加 `ResetModEventState`、`GetModEventFlag`、
  `GetModEventState`、`ClearModEventState`（后两个用于调试与测试）。
- 旧档迁移中 `c_*` / `f_*` 的键统一转大写（如 `c_kills` → `KILLS`），旧键只读不写回。
- 产出公式与原 Lua 对齐：百分比类（`POLICY_COST_PCT` / `TECH_COST_PCT` / `MERCHANT_PCT` /
  `HURRY_PCT`）用浮点计算后四舍五入（`floor(x + 0.5)`），科技兜底读取
  `UNIT_SCIENTIST.BaseBeakersTurnsToCount`；`building` / `unit` 已有或生成失败时按旧逻辑
  补偿 `300 + 100 × 时代` 金币；`grantPolicy` 已拥有时跳过；黄金时代按速度缩放并四舍五入。
- 城级事件状态在 `OnCityCaptured` 中清理旧主分区并给新主计数；城市销毁时由
  `CvCity::kill` 调用 `ModEvents::OnCityDestroyed` 清理该城分区。
- 每次玩家/城市回合结束以及手动 `CheckModEvents` / `CheckModCityEvents` 后都会保存状态，
  保证冷却递减、随机累计（`INCREMENT`）、持续时间到期等未触发事件的改动不会丢失。
- City 绑定在草案之外增加 `CheckModCityEvents`，用于手动检查并弹出该城事件。
- 事件宝物选项经 `PlayerRelic::GrantItem` 结算；`PlayerRelic::Grant` 现在按
  `PlayerRelic_Items` 的 `BuildingType` / `SlotIndex` / `GreatWorkType` / `CreatorKey`
  创建并放入杰作，`PlayerRelic::Tidy` 提供 C++ 整理入口，Lua `HanRelics` 只保留薄封装。

验证结果：`han_mod_events_test`、`han_mod_events_legacy_test`、`han_mod_events_data_test`、
`han_mod_events_mechanics_test`、`han_mod_events_duration_setup/check`、
`han_mod_events_city_setup/check`、`han_mod_events_hook_canactivate_test`、
`han_mod_events_hook_cantake_test`、`han_mod_events_hook_override_setup/check`、
`han_mod_events_turn_setup/check`、`han_mod_events_city_destroy_check`、
`han_mod_events_cost_test`、`han_mod_events_delta_test`、`han_mod_events_ai_setup/check`、
`han_mod_events_tie_check`、`han_mod_events_bldg_setup/check`、
`han_mod_events_city_binding_test`、`han_mod_events_city_canactivate_test`、
`han_mod_events_city_cantake_test`、`han_mod_events_city_override_setup/check`、
5 个存读档检查（含事件）、20/90 回合回归与既有回归测试均通过。
