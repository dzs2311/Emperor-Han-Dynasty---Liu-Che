# 单位晋升效果表说明

本文说明 MPDLL 新增的 `UnitPromotions` 扩展列和两张子表，以及汉模组当前的配置。

相关文件：

- MPDLL 表结构：[`UnitPromotionEffects.sql`](<D:/Civ5Projects/SP/MPDLL/(1) CIV5MPDLL/DB/PROMOTIONS/UnitPromotionEffects.sql>)
- MPDLL 执行代码：[`CvUnitPromotionEffects.h`](<D:/Civ5Projects/SP/MPDLL/CvGameCoreDLL_Expansion2/CvUnitPromotionEffects.h>) / [`CvUnitPromotionEffects.cpp`](<D:/Civ5Projects/SP/MPDLL/CvGameCoreDLL_Expansion2/CvUnitPromotionEffects.cpp>)
- 汉模组数据：[`Han_UnitPromotionEffects.sql`](<D:/Civ5Projects/Civilizations/Han_Liuche/大汉帝国 - 刘彻/SQL/Han_UnitPromotionEffects.sql>)

---

## 1. 设计原则

只做两类扩展：

1. **一个晋升只有一组参数** → 直接加在 `UnitPromotions` 表上，作为单值列。
2. **一个晋升需要多条规则** → 新建 `UnitPromotions_*` 子表，一行一条规则。

所以：

- `UnitCreated*`、`TeamMeet*`、`RangeAttack*`、`CanRebase*`、`UnitName*` 是 `UnitPromotions` 的列。
- 改良每回合效果用 `UnitPromotions_ImprovementTurnEffects`。
- 战斗后效果用 `UnitPromotions_BattleEffects`。

所有 `UnitPromotions` 列都只影响**持有该晋升的单位**或**由该晋升触发的规则**，不会影响其它晋升。

---

## 2. `UnitPromotions` 新增列速查

| 列名 | 类型 | 默认 | 作用 |
|---|---|---|---|
| `UnitCreatedTargetPromotion` | text → `UnitPromotions.Type` | NULL | 新单位创建时，要强化的目标晋升 |
| `UnitCreatedRequireUnitClass` | text → `UnitClasses.Type` | NULL | 触发强化前，玩家必须拥有至少一个该单位类 |
| `UnitCreatedCombatStrengthChange` | integer | 0 | 目标单位近战战斗力增量 |
| `UnitCreatedRangedCombatStrengthChange` | integer | 0 | 目标单位远程战斗力增量 |
| `TeamMeetRequireUnitClass` | text → `UnitClasses.Type` | NULL | 城邦见面强化前，玩家必须拥有至少一个该单位类 |
| `TeamMeetCombatStrengthChange` | integer | 0 | 城邦见面时，持有该晋升单位的近战战斗力增量 |
| `TeamMeetRangedCombatStrengthChange` | integer | 0 | 城邦见面时，持有该晋升单位的远程战斗力增量 |
| `RangeAttackNonEnemyTargets` | boolean | 0 | 允许该晋升单位射击非交战方单位 |
| `RangeAttackNonLethal` | boolean | 0 | 非交战方射击至少留 1 点血 |
| `RangeAttackExperiencePerHit` | integer | 0 | 每次命中非交战方单位获得的经验 |
| `RangeAttackYieldType` | text → `Yields.Type` | NULL | 非交战方射击产出的产出类型 |
| `RangeAttackYieldFormula` | text → `LuaFormula.Type` | NULL | 非交战方射击产出的计算公式 |
| `RangeAttackYieldScale` | text | `''` | 内置产出缩放：`LOG_DAMAGE_ERA` = `ceil(log(2×伤害+1)) × (1+时代)` |
| `CanRebaseAnyOwnedCity` | boolean | 0 | 声明该晋升允许转场至己方城市 |
| `RestoreMovesOnRebase` | boolean | 0 | 转场后回满移动力 |
| `UnitNameKey` | text | `''` | 单位创建时使用的特殊名称文本键 |
| `UnitNameExcludeUnitType` | text → `Units.Type` | NULL | 该单位类型不套用此名称 |
| `UnitNamePriority` | integer | 0 | 多个命名规则同时命中时，取最大值 |

---

## 3. 单位创建强化：`UnitCreated*`

### 3.1 它解决什么问题

有些晋升是“**新单位出现时，给已有的一类单位加永久战斗力**”。

例如：

- 新造出「霍去病骑」时，如果玩家已有「乌孙弓骑兵」，所有乌孙弓骑兵近战和远程战斗力各 +1。

### 3.2 读取方式

当 `CvUnit::create` 完成新单位创建时，C++ 会检查**新单位身上的所有晋升**。对每个带 `UnitCreatedTargetPromotion` 的晋升：

1. 如果 `UnitCreatedRequireUnitClass` 不为空，检查玩家是否拥有至少一个该单位类的单位。
2. 如果条件通过，遍历玩家所有单位。
3. 对每个拥有 `UnitCreatedTargetPromotion` 的单位，分别增加：
   - `UnitCreatedCombatStrengthChange` 点近战战斗力
   - `UnitCreatedRangedCombatStrengthChange` 点远程战斗力

### 3.3 例子

汉模组的配置：

```sql
UPDATE UnitPromotions
SET UnitCreatedTargetPromotion = 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW',
    UnitCreatedRequireUnitClass = 'UNITCLASS_HAN_VASSAL_MOUNTEDXBOW',
    UnitCreatedCombatStrengthChange = 1,
    UnitCreatedRangedCombatStrengthChange = 1
WHERE Type = 'PROMOTION_HUOQUBING_RIDER';
```

读法：

- 触发晋升：`PROMOTION_HUOQUBING_RIDER`（新单位身上的晋升）
- 目标晋升：`PROMOTION_HAN_VASSAL_MOUNTEDXBOW`（要强化的单位）
- 前提：玩家至少有一个 `UNITCLASS_HAN_VASSAL_MOUNTEDXBOW` 单位
- 效果：所有带 `PROMOTION_HAN_VASSAL_MOUNTEDXBOW` 的单位，近战 +1、远程 +1

### 3.4 注意

- `UnitCreatedTargetPromotion` 是“**目标**”，不是“新单位自己获得这个晋升”。
- `UnitCreatedRequireUnitClass` 检查的是**玩家拥有的单位类数量**，不是新单位的单位类。
- 战斗力增量走的是 `ChangeCombatStrengthChangeFromKilledUnits` / `ChangeRangedCombatStrengthChangeFromKilledUnits`。这两个字段名字虽然来自“击杀单位加成”，但在本系统里就是**持久的固定战斗力加成计数器**，会随单位存档保存。
- 每次创建符合条件的单位都会再触发一次，所以它是累积效果。

---

## 4. 城邦见面强化：`TeamMeet*`

### 4.1 它解决什么问题

汉文明第一次与城邦见面时，所有乌孙弓骑兵获得永久战斗力加成。

### 4.2 读取方式

`CvTeam::meet` 中，如果新建立联系的两个团队中**有一方是城邦**，且另一方不是城邦，则对非城邦一方：

1. 遍历该团队所有玩家。
2. 对每个带 `TeamMeetCombatStrengthChange` 或 `TeamMeetRangedCombatStrengthChange` 的晋升：
   - 如果 `TeamMeetRequireUnitClass` 不为空，检查该玩家是否拥有至少一个该单位类。
   - 条件通过后，遍历玩家所有单位。
   - 对拥有该晋升的单位，分别增加近战/远程战斗力。

### 4.3 例子

```sql
UPDATE UnitPromotions
SET TeamMeetRequireUnitClass = 'UNITCLASS_HAN_VASSAL_MOUNTEDXBOW',
    TeamMeetCombatStrengthChange = 1,
    TeamMeetRangedCombatStrengthChange = 1
WHERE Type = 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW';
```

读法：

- 触发条件：与城邦建立联系
- 前提：玩家至少有一个 `UNITCLASS_HAN_VASSAL_MOUNTEDXBOW`
- 效果：所有带 `PROMOTION_HAN_VASSAL_MOUNTEDXBOW` 的单位，近战 +1、远程 +1

### 4.4 注意

- 与 `UnitCreated*` 不同，这里**不是**由新单位触发，而是由“与城邦见面”这个事件触发。
- 它不检查“是否第一个见面的主要文明”，只要与城邦见面就会执行。
- 与城邦见面的**关系加成和通知**目前仍在 `Han Script.lua` 的 `HanTeamMeetHook` 里，不在本组列里。

---

## 5. 可射击非交战方：`RangeAttack*`

### 5.1 它解决什么问题

原版远程单位只能射击敌人。汉模组的乌孙弓骑兵可以射击**非交战方**单位（包括己方、友方、中立），造成伤害、拿经验、产信仰，但不会把目标打死。

### 5.2 读取方式

`CvUnit::canRangeStrikeAt` 中：

- 如果目标格不是城市，且目标格上有至少一个 `BaseCombatStrength > 0` 的单位，且该单位与射击者**不处于战争状态**，则拥有 `RangeAttackNonEnemyTargets` 晋升的单位可以选中该格。

`CvUnitCombat::AttackRanged` 中：

- 如果正常流程找不到敌方防御者（`airStrikeTarget` 返回空），且攻击者拥有 `RangeAttackNonEnemyTargets`，则调用 `UnitPromotionEffects::OnRangeAttackAt` 处理。

`OnRangeAttackAt` 的结算：

1. 对目标格上所有 `BaseCombatStrength > 0` 的单位逐个计算 `GetRangeCombatDamage`。
2. 如果 `RangeAttackNonLethal = 1`，伤害限制为目标当前血量 - 1，至少留 1 点血。
3. 对每个实际受伤的目标：
   - 造成伤害；
   - 攻击者获得 `RangeAttackExperiencePerHit` 点经验；
   - 如果 `RangeAttackYieldScale` 非空，按内置缩放计算产出并累加；否则如果 `RangeAttackYieldFormula` 不为空，按公式计算产出并累加。
4. 所有目标结算完后，按 `RangeAttackYieldType` 发放产出。
5. 如果是人类玩家，触发 `UnitPromotionRangeAttackEffect` 事件给 UI 弹字。

### 5.3 各列

| 列 | 说明 |
|---|---|
| `RangeAttackNonEnemyTargets` | 总开关。为 1 才允许走非交战方射击流程 |
| `RangeAttackNonLethal` | 为 1 时，每个目标最多打到 1 点血；为 0 时按正常伤害 |
| `RangeAttackExperiencePerHit` | 每个实际受伤的目标给攻击者多少经验；0 表示不给 |
| `RangeAttackYieldType` | 产出类型，目前支持 `YIELD_FAITH`、`YIELD_GOLD`、`YIELD_CULTURE` |
| `RangeAttackYieldFormula` | 产出公式，参数为 `(伤害, 当前时代索引)`；结果按目标累加 |
| `RangeAttackYieldScale` | 内置缩放；`LOG_DAMAGE_ERA` 等价于 `ceil(log(2×伤害+1)) × (1+时代)`，优先于 Formula |

### 5.4 汉模组配置

```sql
UPDATE UnitPromotions
SET RangeAttackNonEnemyTargets = 1,
    RangeAttackNonLethal = 1,
    RangeAttackExperiencePerHit = 3,
    RangeAttackYieldType = 'YIELD_FAITH',
    RangeAttackYieldFormula = NULL,
    RangeAttackYieldScale = 'LOG_DAMAGE_ERA'
WHERE Type = 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW';
```

`LOG_DAMAGE_ERA` 的计算与旧公式一致：`math.ceil(math.log(2 * iDamage + 1)) * (1 + iEra)`。

### 5.5 注意

- 目标格上有多个单位时，每个单位都会单独结算伤害和经验。
- 该流程不会对城市生效。
- 射击非交战方不会触发普通战斗结算，所以 `UnitPromotions_BattleEffects` 里的 `OverflowResearchFormula` 等规则**不会**在非交战方射击里重复触发；非交战方射击的科研/信仰由 `RangeAttackYield*` 自己处理。
- 没有 `RangeAttackYieldScale` 和 `RangeAttackYieldFormula` 时不会产出任何东西，即使填了 `RangeAttackYieldType`。

---

## 6. 转场：`CanRebase*`

### 6.1 `CanRebaseAnyOwnedCity`

声明该晋升允许单位转场到己方城市。

在 `CvUnit::canRebaseAt` 里，如果目标格是城市且城市属于本单位所有者，并且单位拥有该晋升，则允许进入转场判定。

> 说明：当前引擎对“己方城市”本身就会允许空军转场，所以这个列在当前版本里主要是**声明式标记**，为后续单位规则或界面判断保留。真正产生可观察效果的是 `RestoreMovesOnRebase`。

### 6.2 `RestoreMovesOnRebase`

为 1 时，`CvUnit::rebase` 完成后把单位移动力设为最大值：

```cpp
kUnit.setMoves(kUnit.maxMoves());
```

汉模组用于九天玄女：

```sql
UPDATE UnitPromotions
SET CanRebaseAnyOwnedCity = 1,
    RestoreMovesOnRebase = 1
WHERE Type = 'PROMOTION_HAN_XUANNV';
```

---

## 7. 特殊命名：`UnitName*`

### 7.1 它解决什么问题

同一个单位类型根据持有的晋升显示不同名字，例如期门禁军的「期门待诏」「期门执戟」等。

### 7.2 读取方式

`CvUnit::create` 末尾，如果新单位还没有自定义名字（`getNameNoDesc()` 为空）：

1. 遍历该单位身上所有带 `UnitNameKey` 的晋升。
2. 如果 `UnitNameExcludeUnitType` 等于该单位的类型，跳过。
3. 取 `UnitNamePriority` 最大的那个。
4. 调用 `setName(UnitNameKey)`。

### 7.3 各列

| 列 | 说明 |
|---|---|
| `UnitNameKey` | 文本键，例如 `TXT_KEY_UNIT_HAN_ELITE_RIDER1_NAME` |
| `UnitNameExcludeUnitType` | 该单位类型不套用这个命名规则；例如 `UNIT_HAN_ELITE_RIDER` 本体不改名 |
| `UnitNamePriority` | 多个命名规则同时命中时，数值大的赢；必须大于 0 才会生效 |

### 7.4 汉模组配置

```sql
UPDATE UnitPromotions SET UnitNameKey = 'TXT_KEY_UNIT_HAN_ELITE_RIDER1_NAME',
    UnitNameExcludeUnitType = 'UNIT_HAN_ELITE_RIDER', UnitNamePriority = 3
WHERE Type = 'PROMOTION_HAN_ELITE_RIDER1';

UPDATE UnitPromotions SET UnitNameKey = 'TXT_KEY_UNIT_HAN_ELITE_RIDER2_NAME',
    UnitNameExcludeUnitType = 'UNIT_HAN_ELITE_RIDER', UnitNamePriority = 2
WHERE Type = 'PROMOTION_HAN_ELITE_RIDER2';

UPDATE UnitPromotions SET UnitNameKey = 'TXT_KEY_UNIT_HAN_ELITE_RIDER',
    UnitNameExcludeUnitType = 'UNIT_HAN_ELITE_RIDER', UnitNamePriority = 1
WHERE Type = 'PROMOTION_HAN_ELITE_RIDER';
```

优先级 3 > 2 > 1，所以同时持有多个时取 `RIDER1` 的名字。

### 7.5 注意

- 只在单位**创建时**判定；如果单位创建后才获得晋升，不会自动改名。
- `UnitNamePriority = 0` 不会生效。
- 名字必须是文本键，不能直接写中文。

---

## 8. 子表：`UnitPromotions_ImprovementTurnEffects`

### 8.1 用途

单位站在指定改良上时，每回合产生效果。

### 8.2 列

| 列 | 说明 |
|---|---|
| `PromotionType` | 单位必须拥有的晋升 |
| `ImprovementType` | 单位所在格必须有的改良 |
| `EffectType` | `YIELD` / `HEAL` / `MOVES` |
| `YieldType` | `YIELD` 时使用的产出类型 |
| `BaseStat` | `YIELD` 时的数值来源：`FIXED` / `MAX_RANGED` / `BASE_RANGED` |
| `Divisor` | `YIELD` 时的除数，默认 1 |
| `Value` | `HEAL` / `MOVES` 的数值；`YIELD` 且 `BaseStat='FIXED'` 时也可作为固定值 |
| `Formula` | 可选 `LuaFormula`；不为空时用它计算产出，参数为 `(原始值, 除数)` |

### 8.3 执行时机

`CvUnit::doTurn` 中，每回合对每个未死亡单位检查一次。

### 8.4 例子

佽飞射士在丝路驿站：

```sql
INSERT INTO UnitPromotions_ImprovementTurnEffects
(PromotionType, ImprovementType, EffectType, YieldType, BaseStat, Divisor, Value, Formula)
VALUES ('PROMOTION_HAN_CROSSBOWMAN', 'IMPROVEMENT_SP_HAN_POST',
        'YIELD', 'YIELD_GOLD', 'MAX_RANGED', 4, 0, NULL);
```

读法：有 `PROMOTION_HAN_CROSSBOWMAN` 的单位，站在 `IMPROVEMENT_SP_HAN_POST` 上时，每回合获得“最大远程战斗力 / 4”的金币。

佽飞射士在汉塞：

```sql
-- 每回合回 5 点血
('PROMOTION_HAN_CROSSBOWMAN', 'IMPROVEMENT_SP_HAN_FORT', 'HEAL', NULL, 'FIXED', 1, 5, NULL)

-- 每回合获得“基础远程战斗力 / 10”的文化
('PROMOTION_HAN_CROSSBOWMAN', 'IMPROVEMENT_SP_HAN_FORT',
 'YIELD', 'YIELD_CULTURE', 'BASE_RANGED', 10, 0, NULL)
```

乌孙弓骑兵在丝路驿站：

```sql
('PROMOTION_HAN_VASSAL_MOUNTEDXBOW', 'IMPROVEMENT_SP_HAN_POST',
 'MOVES', NULL, 'FIXED', 1, 2, NULL)
```

读法：每回合额外 +2 移动力（内部乘 `MOVE_DENOMINATOR`）。

### 8.5 注意

- 同一个晋升、同一个改良可以有多行，全部都会执行。
- `YIELD` 目前支持 `YIELD_GOLD`、`YIELD_CULTURE`、`YIELD_FAITH`。
- `Formula` 返回 0 时，这一行不产出。
- 单位必须站在对应改良上；改良被移除或单位离开后立即不再生效。

---

## 9. 子表：`UnitPromotions_BattleEffects`

### 9.1 用途

战斗结算后，对攻击者/防御者或对方单位施加效果。

### 9.2 列

| 列 | 说明 |
|---|---|
| `PromotionType` | 触发条件：由 `Trigger` 指定的那一方必须拥有的晋升 |
| `Trigger` | `ATTACKER`（攻击者触发）或 `DEFENDER`（防御者触发） |
| `BattleType` | 可选，限制战斗类型：`BATTLETYPE_MELEE` / `BATTLETYPE_RANGED` / `BATTLETYPE_AIR` / `BATTLETYPE_SWEEP`；NULL 表示不限 |
| `RequireNotCity` | 为 1 时，城市攻防战不触发 |
| `SetOpponentMoves` | 把对方单位的移动力设为该值；`0` 表示定身；`-1` 表示不启用 |
| `HealSelf` | 自己恢复该值点生命；`-1` 表示不启用 |
| `AddMoves` | 自己增加该值 × `MOVE_DENOMINATOR` 点移动力；`-1` 表示不启用 |
| `OverflowResearchFormula` | 攻击者所在玩家获得科研溢出，公式参数为 `(造成的伤害, 当前时代索引)`；NULL 表示不启用 |
| `OverflowResearchScale` | 内置科研溢出缩放；`LOG_DAMAGE_ERA` 同上，优先于 Formula |

### 9.3 效果列

| 列 | 作用 |
|---|---|
| `SetOpponentMoves` | 把对方单位的移动力设为该值；通常 `0` 用来定身 |
| `HealSelf` | 自己恢复该值点生命 |
| `AddMoves` | 自己增加该值 × `MOVE_DENOMINATOR` 点移动力 |
| `OverflowResearchFormula` | 攻击者所在玩家获得科研溢出；公式参数为 `(造成的伤害, 当前时代索引)` |
| `OverflowResearchScale` | 攻击者所在玩家获得科研溢出；`LOG_DAMAGE_ERA` 按内置公式计算，优先于 Formula |

### 9.4 例子

佽飞射士：

```sql
-- 攻击者持有 PROMOTION_HAN_CROSSBOWMAN，非城市战斗后把对方移动力设为 0
('PROMOTION_HAN_CROSSBOWMAN', 'ATTACKER', NULL, 1, SetOpponentMoves = 0)
```

乌孙弓骑兵：

```sql
-- 任意非城市战斗后，按伤害给攻击者玩家科研溢出
('PROMOTION_HAN_VASSAL_MOUNTEDXBOW', 'ATTACKER', NULL, 1,
 OverflowResearchScale = 'LOG_DAMAGE_ERA')

-- 近战战斗后自己回 10 点血
('PROMOTION_HAN_VASSAL_MOUNTEDXBOW', 'ATTACKER', 'BATTLETYPE_MELEE',
 0, HealSelf = 10)

-- 远程战斗后自己加 2 移动力
('PROMOTION_HAN_VASSAL_MOUNTEDXBOW', 'ATTACKER', 'BATTLETYPE_RANGED',
 0, AddMoves = 2)
```

六郡良家子：

```sql
-- 防御者持有 PROMOTION_HAN_HISTORY1，近战且非城市战斗后，把攻击者移动力设为 0
('PROMOTION_HAN_HISTORY1', 'DEFENDER', 'BATTLETYPE_MELEE',
 1, SetOpponentMoves = 0)
```

### 9.5 注意

- `Trigger` 决定**检查谁的晋升**，也决定 `HealSelf` / `AddMoves` 作用在谁身上。
- `SetOpponentMoves` 的“对方”是相对 `Trigger` 那一方而言的。
- `OverflowResearchFormula` 目前按攻击者玩家的科研溢出处理，只对 `Trigger='ATTACKER'` 生效。
- 这些规则在近战、远程单位对单位、城市近战、空袭、空中扫射结算后执行；核弹等特殊战斗不走这里。
- 同一晋升可以有多行，全部都会执行。

---

## 10. 公式参数约定

| 公式列 | 参数 1 | 参数 2 |
|---|---|---|
| `UnitPromotions.RangeAttackYieldFormula` | 对单个目标造成的伤害 | 玩家当前时代索引 |
| `UnitPromotions_ImprovementTurnEffects.Formula` | 原始数值（由 `BaseStat` 决定） | `Divisor` |
| `UnitPromotions_BattleEffects.Formula` | 战斗造成的伤害 | 玩家当前时代索引 |

公式是 `LuaFormula` 表中的函数体，例如：

```lua
local iDamage, iEra = ...
return math.ceil(math.log(2 * iDamage + 1)) * (1 + iEra)
```

---

## 11. 汉模组当前配置总览

| 晋升 | 配置 |
|---|---|
| `PROMOTION_HUOQUBING_RIDER` | 创建时强化乌孙弓骑兵，+1 近战 / +1 远程 |
| `PROMOTION_HAN_VASSAL_MOUNTEDXBOW` | 城邦见面 +1/+1；可射击非交战方；留 1 血；每命中 +3 经验；信仰公式；驿站 +2 移动力；近战回 10 血；远程 +2 移动力；按伤害转科研 |
| `PROMOTION_HAN_CROSSBOWMAN` | 驿站产金（最大远程 / 4）；汉塞回 5 血并产文化（基础远程 / 10）；战斗后定住对方 |
| `PROMOTION_HAN_HISTORY1` | 近战防御后定住攻击者 |
| `PROMOTION_HAN_XUANNV` | 可转场己方城市；转场后回满移动力 |
| `PROMOTION_HAN_ELITE_RIDER1` | 特殊命名，优先级 3 |
| `PROMOTION_HAN_ELITE_RIDER2` | 特殊命名，优先级 2 |
| `PROMOTION_HAN_ELITE_RIDER` | 特殊命名，优先级 1；三者都排除 `UNIT_HAN_ELITE_RIDER` 本体 |

---

## 12. 常见误区

1. **`UnitCreatedTargetPromotion` 不是给新单位发晋升**  
   它表示“新单位出现时，要强化的另一类单位”。

2. **`TeamMeetRequireUnitClass` 不是检查当前单位的单位类**  
   它检查玩家是否拥有至少一个该类单位，然后再遍历所有拥有目标晋升的单位。

3. **`RangeAttackYieldType` 单独填没用**  
   必须同时有 `RangeAttackYieldFormula` 才会产生产出。

4. **`UnitNamePriority` 必须大于 0**  
   默认 0 表示不参与命名竞争。

5. **`CanRebaseAnyOwnedCity` 目前不是主要开关**  
   引擎本身对己方城市转场已放行；真正可观察的效果是 `RestoreMovesOnRebase`。

6. **战斗效果和射击效果是两条路径**  
   射击非交战方走 `RangeAttack*`；正常敌我战斗走 `BattleEffects`。

---

## 13. 调试建议

- 先查表：确认 `UnitPromotions` 上对应列的值不是 NULL/0。
- 再查子表：确认 `PromotionType`、`ImprovementType`、`BattleType` 拼写正确。
- 最后看 C++ 触发点：
  - 单位回合：`CvUnit::doTurn`
  - 单位创建：`CvUnit::create`
  - 城邦见面：`CvTeam::meet`
  - 射击：`CvUnit::canRangeStrikeAt` / `CvUnitCombat::AttackRanged`
  - 战斗结算：`CvUnitCombat::Resolve*`
  - 转场：`CvUnit::canRebaseAt` / `CvUnit::rebase`
- 修改 SQL 后需要重新生成数据库或重新加载模组；修改 C++ 后需要重新编译 DLL 并部署。
