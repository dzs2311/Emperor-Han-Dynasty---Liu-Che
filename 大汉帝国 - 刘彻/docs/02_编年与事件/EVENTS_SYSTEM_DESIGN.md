# 编年事件系统设计

> 状态：**已实装**（53 条事件）
> 相关文件：`UI/HanEventsData.lua`、`UI/HanEvents.lua`、`UI/HanEventsTrigger.lua`、
> `UI/HanEventsEffects.lua`、`UI/HanEventsDebug.lua`、`XML/Text/Han_Events_Text_zh_CN.xml`
> 事件全表见 `EVENTS_55_PLAN.md`、`EVENTS_55_POETRY.md`

---

## 一、结构

每条事件：

```lua
{ id = "HY4", era = 10, trig = "BUILDING_FIRST_WONDER",
  a = { y = "culture", n = 50, per = true },
  b = { y = "greatPeople", n = 30, per = true } }
```

| 字段 | 含义 |
|---|---|
| `id` | 唯一标识（纪年首字母 + 序号，如 `JY1` = 建元 1） |
| `era` | 所属纪年索引 0..10 |
| `trig` | 触发条件（见第三节） |
| `a` / `b` | 甲 / 乙 两个选项的效果 |

---

## 二、三个门控

### 1. 纪元门控

```lua
EraGate(ev) = CurrentEra() >= ev.era - 2
```

允许**提前 2 个纪年**判定。提前达成时效果照发，额外 +1 事功。

### 2. 粘性标志的「达成纪年」

```lua
FreshFlag(key, ev) = E[key] >= ev.era - 2
```

`F.wonder` 这类标志一旦为真**永久为真**。若只看标志，
建元年间建的第一座奇观会让后元事件凭空触发。

所以每个标志额外记录「最近一次达成时的纪年」`E[key]`，判定时要求
**在该事件开始判定之后才达成**。

受影响的 4 条：

| 事件 | 纪年 | 门槛 | 条件 |
|---|---|---|---|
| HY4 西北有高楼 | 10 | 8 | 建成世界奇观 |
| YD2 太液芙蓉开 | 4 | 2 | 建成世界奇观 |
| TC2 宝鼎出兮时 | 6 | 4 | 建成首座神庙 |
| YX2 长杨羽猎时 | 3 | 1 | 建成首座园林 |

### 3. 已完成

`HanEventsData.IsDone(id)` —— 记录在 `HANDONE` 段落。

---

## 三、触发条件（53 条全表）

| trig | 含义 |
|---|---|
| `POLICY_FIRST` | 采纳首项政策 |
| `TRADE_ROUTE_FIRST` | 建立首条商路 |
| `UNIT_MOUNTED_FIRST` | 拥有首个骑乘单位 |
| `DECLARE_WAR_ANY` | 与任意文明宣战 |
| `ALLY_ATTACKED` | 盟友城邦遭到攻击 |
| `LOSE_ELITE` | 损失一名精锐单位 |
| `BUILDING_FIRST_MONUMENT` | 建成首座纪念碑 |
| `BUILDING_FIRST_GRANARY` | 建成首座粮仓 |
| `BUILDING_FIRST_TEMPLE` | 建成首座神庙 |
| `BUILDING_FIRST_GARDEN` | 建成首座园林 |
| `BUILDING_FIRST_WONDER` | 建成世界奇观 |
| `KILL_N` | 击杀 N 个敌方单位 |
| `LOSE_N` | 损失 N 个单位 |
| `PEACE_N` | 停战 N 次 |
| `CITY_COUNT_N` | 自建 N 座城市 |
| `POLICY_COUNT_N` | 采纳 N 项政策 |
| `ALLY_N` | 与 N 个城邦结盟 |
| `GREAT_PEOPLE_N` | 诞生 N 位伟人 |
| `TECH_N` | 掌握 N 项科技 |
| `GOLD_N` | 国库达到 N 金 |
| `CAPITAL_POP_N` | 首都人口达到 N |
| `ERA_REACHED_N` | 进入第 N 纪年 |
| `RESOURCE_HORSE_N` | 拥有 N 匹战马 |

### 条件文本由 trig 生成，不抄文档

界面上的「条件：…」由 `TXT_KEY_HAN_EVT_<ID>_COND` 提供，
这些文本**从 trig 语义生成**（见 `HanEventsTrigger` 的条件族）。

原因：文档与代码可能不一致。实例——`JY1` 文档写「建成首座粮仓」，
但代码 trig 是 `BUILDING_FIRST_MONUMENT`，粮仓是 `YS5`。照抄文档界面就会撒谎。

---

## 四、事件卡片

```
┌──────────────────────────────┐
│        诗名（顶部绿条）        │
│        配图 440×176           │
│   事件标题 · 纪名             │
│   诗句（两行）                │
│   —— 出处 ——                 │
│   条件：建成世界奇观（元光起判定）│  ← CondLabel
│   ────────────               │
│   [甲：效果]                  │
│   [乙：效果]                  │
│   提前达成 +1 事功（提示）      │
└──────────────────────────────┘
```

「（某纪年起判定）」直接来自 `ev.era - 2`，
让玩家知道为什么"条件满足了却没弹"。

---

## 五、效果

`HanEventsEffects` 支持的效果键（`y` = 产出，`n` = 数值，`per` = 是否按城计）：

```lua
gold / culture / faith / science / production / food
greatPeople / goldenAge / influence / plots / experience
warPoints / moves
```

`warPoints` 借 `WAR_LEVEL` 计数器发战功——**不进年表**（`WAR_LEVEL` 在 `MERIT_LOG_SKIP` 里），
只涨进度条。

---

## 六、调试

`HanEventsDebug`：

| 开关 | 作用 |
|---|---|
| `ENABLE` | 显示调试按钮 |
| `CHAIN` | 选择后立刻弹下一条 |
| `SHOW_ALL` | 显示全部（含已完成） |
| `FORCE_ID` | 强制指定事件 |
| `OPEN_ALL` | 忽略纪元门控 |

调试按钮「下一条」走 `LuaEvents.HanEvents_DebugNext`。

---

## 七、改进推演

改 `era` 只是改数字；改 `trig` 需要同步检查：

1. 该 trig 有没有在 `COND` 表里实现
2. 若是粘性标志，`STICKY_FLAG` 映射表要不要加
3. `TXT_KEY_HAN_EVT_<ID>_COND` 是否需要重新生成
4. 跑 `test_trigger.lua`（含 6 项粘性标志断言）
