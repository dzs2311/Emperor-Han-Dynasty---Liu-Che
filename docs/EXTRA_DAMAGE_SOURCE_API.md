# 额外伤害来源显示接口（设计稿）

> 状态：设计稿，**未实现**。先记录方案，等后续批次再做。
> 关联：MPDLL `CvUnit` / `CvLuaUnit` / `CvPromotionClasses`，SP `EnemyUnitPanel.lua`，汉 `SQL/Han_Units.sql`、`SQL/Han_Content_Compat.sql`。

---

## 1. 现状

战斗预览的“额外造成的伤害 / Extra Fix Damage”只有**一行汇总**：

```lua
-- SP EnemyUnitPanel.lua
controlTable.Text:LocalizeAndSetText("TXT_KEY_EUPANEL_FIXVALUE_SP");
controlTable.Value:SetText(": [COLOR_CYAN]" .. UnitFixDamageValue .. "[ENDCOLOR]");
```

数值来自 Lua 接口 `GetDamageFixValueToUnit` / `GetDamageFixValueToCity`，它们在 C++ 里把很多来源混在一起：

- `AttackInflictDamageChange` / `DefenseInflictDamageChange`（含 `MaxHPPercent`）
- `SiegeInflictDamageChange`
- `OutsideFriendlyLandsInflictDamageChange` + 现在的 A3 百分比加成
- `FortifyTurnsInflictDamageChange`（A5）
- `UnitPromotions_BuildingInflictDamage`（A4）
- `OriginalCapitalDamageFix*`、`PerKillInflictDamageChange`、`FixDamagePerPromotionMod`
- Captured Holy City 等玩家特性
- SP 自己的城邦 UA（Hanoi 缩放、Budapest 受伤目标加成等）

目前**没有任何来源区分**；A2/A3/A4/A5 迁入 C++ 后，预览和结算一致了，但玩家只看到总数。例如境外 +5、骠骑 +50%、上林苑 +3、佽飞固守 +2 全合在一起显示成“额外造成的伤害 10+”。

---

## 2. 目标

1. 战斗预览的额外伤害行可以**按来源分拆**。
2. 来源由**数据（DB）声明**，不是 SP 里写死的 if。
3. 只给“声明了来源”的晋升/效果分拆显示；没声明的部分保持原样，合并成一行“其他”，保证：
   ```text
   已列来源之和 + 其他 = 总额外伤害
   ```
4. 没有新字段/没有 provider 时，行为与现在完全相同（向后兼容）。
5. 这次只处理“额外伤害”行；`ChangeDamageValue`（减伤）不在范围内。

---

## 3. 方案：DB 定义来源 + 晋升声明

### 3.1 MPDLL 新增表

```sql
CREATE TABLE IF NOT EXISTS ExtraDamageSource (
    Type        text primary key,
    Description text not null,          -- TXT_KEY，例如 TXT_KEY_EXTRA_DMG_WEITIAN
    SortOrder   integer default 100
);
```

- 单纯放在 MPDLL 的 SQL 里，和 `UnitPromotions_BuildingInflictDamage` 同级。
- `Description` 用 `TXT_KEY`，文本由声明来源的模组自己放进 `Language_*`（汉可用 `Han_MainCode.sql` / 文本 XML）。
- `SortOrder` 决定 UI 行顺序（小的在前，相同按 `Type`）。

### 3.2 晋升声明来源

两种挂法，按“来源归属该晋升本身还是该挂靠行”区分：

```sql
-- 多数晋升（A2 / A3 / A5）：直接声明在晋升上
alter table UnitPromotions add ExtraDamageSourceType text default null;
-- 例：
-- PROMOTION_SP_HAN_TRAIT_LAND -> 'HAN_EXTRA_DMG_WEITIAN'
-- PROMOTION_HUOQUBING_RIDER  -> 'HAN_EXTRA_DMG_FENGLANG'
-- PROMOTION_HAN_ELITE_RIDER  -> 'HAN_EXTRA_DMG_HUBEN'
-- PROMOTION_HAN_CROSSBOWMAN  -> 'HAN_EXTRA_DMG_CIFEI'

-- A4：四个基础晋升是原版/SP 共用的，不能给它们改全局归属；
-- 来源声明放在挂靠表行上
alter table UnitPromotions_BuildingInflictDamage add ExtraDamageSourceType text default null;
```

> 也可以先只在 `UnitPromotions.__` 加列、A4 暂时留在“其他”里；但 A4 是汉自己的效果，建议一步到位把列加在挂靠表。

### 3.3 C++ 侧

`CvPromotionClasses`：

- `CvPromotionEntry` 读取 `ExtraDamageSourceType`（字符串，to Lua 时直接返回）。
- 挂靠表 `UnitPromotions_BuildingInflictDamage` 的每一行读取 `ExtraDamageSourceType`。

`CvUnit`：

- 新增 `GetDamageFixValueBreakdown(OtherUnitOrCity, bIsAttack)`（或 CvLua 层组装，不进 CvUnit 也行），遍历有贡献的来源并按来源累加：
  - 每个晋升自己的固定伤害按自己的 `ExtraDamageSourceType` 归账；
  - A3 的百分比加成按**加成晋升**（骠骑/期门）归账，不再并入“维天有汉”，这样界面上能看到 5 和 2；
  - A4 按挂靠行上的来源归账；
  - 没有来源字段的贡献一律进“其他”。
- 计算时保持和现在**同样的逐项缩放**（Hanoi `iScale`、整数截断），先算每条贡献的缩放后值再归账；这样来源和“其他”加到总数上严格相等，不因取整出现 1 点误差或负数。
- 每个来源的值 ≤ 0 时是否显示：按 `!=0` 显示（负值可显示，但普通追加伤害应为正）。

### 3.4 Lua 接口

在 `CvLuaUnit.cpp` 新增：

```lua
local t = pUnit:GetDamageFixValueBreakdown(pOther, bIsAttack)
-- t = {
--   Total   = 7,  -- 与 GetDamageFixValueToUnit / ToCity 完全一致
--   Sources = { { Type = "HAN_EXTRA_DMG_WEITIAN", Value = 5 },
--               { Type = "HAN_EXTRA_DMG_FENGLANG", Value = 2 } },
-- }
```

- `pOther` 可以是单位或城市，和现有 `GetDamageFixValueToUnit` / `GetDamageFixValueToCity` 一致。
- `Total` 必须严格等于对应现有接口的返回值（由同一份计算汇总得出，不要另算一套）。
- 旧接口保留，不改签名。

### 3.5 SP UI

`EnemyUnitPanel.lua` 三处显示（单位打城 `570`、单位对单位 `2156`、对方对我方 `2231`）：

```lua
local tBreakdown = pUnit.GetDamageFixValueBreakdown
                   and pUnit:GetDamageFixValueBreakdown(pOther, bIsAttack)
if tBreakdown and tBreakdown.Sources and #tBreakdown.Sources > 0 then
    -- 每个来源一行
    local iShown = 0
    for _, src in ipairs(tBreakdown.Sources) do
        local info = GameInfo.ExtraDamageSource[src.Type]
        local sLabel = info and Locale.ConvertTextKey(info.Description) or src.Type
        -- 添加一行：sLabel : src.Value
        iShown = iShown + src.Value
    end
    -- 剩余
    local iRest = tBreakdown.Total - iShown
    if iRest ~= 0 then
        -- 添加一行：TXT_KEY_EUPANEL_FIXVALUE_OTHER_SP : iRest
    end
else
    -- 原逻辑：TXT_KEY_EUPANEL_FIXVALUE_SP : Total
end
```

- 新文本键：`TXT_KEY_EUPANEL_FIXVALUE_OTHER_SP`（“其他额外伤害 / Other Extra Damage”）。
- 只有 `Total ~= 0` 时显示区域；`Sources` 为空时完全退回旧行为。
- 预览伤害总数（战力计算那段 `iMyDamageInflicted = ... + GetCSUAScaledFixedDamage(...)`）仍用 `Total`，不受显示方式影响。

### 3.6 可用 `HANDOFF` / 汉侧配置示例

```sql
INSERT OR REPLACE INTO ExtraDamageSource (Type, Description, SortOrder) VALUES
 ('HAN_EXTRA_DMG_WEITIAN', 'TXT_KEY_EXTRA_DMG_WEITIAN', 10),
 ('HAN_EXTRA_DMG_FENGLANG', 'TXT_KEY_EXTRA_DMG_FENGLANG', 20),
 ('HAN_EXTRA_DMG_HUBEN', 'TXT_KEY_EXTRA_DMG_HUBEN', 30),
 ('HAN_EXTRA_DMG_CIFEI', 'TXT_KEY_EXTRA_DMG_CIFEI', 40),
 ('HAN_EXTRA_DMG_SHANGLIN', 'TXT_KEY_EXTRA_DMG_SHANGLIN', 50);

UPDATE UnitPromotions SET ExtraDamageSourceType='HAN_EXTRA_DMG_WEITIAN' WHERE Type='PROMOTION_SP_HAN_TRAIT_LAND';
UPDATE UnitPromotions SET ExtraDamageSourceType='HAN_EXTRA_DMG_FENGLANG' WHERE Type='PROMOTION_HUOQUBING_RIDER';
UPDATE UnitPromotions SET ExtraDamageSourceType='HAN_EXTRA_DMG_HUBEN'  WHERE Type='PROMOTION_HAN_ELITE_RIDER';
UPDATE UnitPromotions SET ExtraDamageSourceType='HAN_EXTRA_DMG_CIFEI'  WHERE Type='PROMOTION_HAN_CROSSBOWMAN';
UPDATE UnitPromotions_BuildingInflictDamage SET ExtraDamageSourceType='HAN_EXTRA_DMG_SHANGLIN' WHERE BuildingType='BUILDING_HAN_GARDEN';
```

以上都放在 `HAN_MOD_OPTIONS` 控制下（或作为行插入条件）。

---

## 4. 验收

1. 汉单位境外攻击、带骠骑/期门：出现“维天有汉 5”和“封狼居胥/虎贲拥仗 2”，没有“其他”；合计 7。
2. 汉单位境外攻击、无骠骑：只出现“维天有汉 5”。
3. 普通单位只带原版晋升：`Sources` 为空，恢复到原单行显示，数值等于 `GetDamageFixValueToUnit`。
4. 混合场景（原版加成 + 汉来源）：来源和 + 其他 = `Total`，无取整差。
5. 城/单位两侧（攻方/守方）都满足上述等式。
6. 关闭 `HAN_MOD_OPTIONS` 后汉来源不出现（行归“其他”或消失，取决于 SQL 是否条件写入）；打开后正常。
7. 旧 SP 无 `GetDamageFixValueBreakdown` 时 UI 不报错，自动走旧行。
8. 战斗预览数值与结算一致。

## 5. 非目标

- 不减伤来源（`ChangeDamageValue` 等）不做。
- 不改 `GetDamageFixValueToUnit` / `GetDamageFixValueToCity` 的返回值和签名。
- 不在这一版做“SP 自带来源”（如 Budapest、Hanoi）的逐项展示，它们留在“其他”里，除非以后也给它们填 `ExtraDamageSourceType`。

## 6. 工作拆分

| 阶段 | 内容 |
|---|---|
| S1 | MPDLL：`ExtraDamageSource` 表、`ExtraDamageSourceType` 列、C++ 按来源归账、Lua `GetDamageFixValueBreakdown` |
| S2 | 汉：来源行 SQL + 四个晋升/A4 挂靠行的 `ExtraDamageSourceType` + 文本键 |
| S3 | SP：`EnemyUnitPanel.lua` 三处接入分拆显示 + 新文本键，保留 fallback |
| S4 | 进游戏验收（上面 8 条） |
