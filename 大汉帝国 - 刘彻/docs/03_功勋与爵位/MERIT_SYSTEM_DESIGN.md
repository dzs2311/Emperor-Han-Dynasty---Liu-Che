# 功勋 · 爵位系统设计

> 状态：**已实装**（2026-12-07 定稿）
> 相关文件：`UI/HanChronicleData.lua`、`UI/HanMerit.lua`、`UI/HanMeritData.lua`、
> `UI/HanMeritCard.lua`、`UI/HanChronicleHUD.lua`
> 爵位数值与 UI 规格另见 `03_功勋与爵位/` 下各文档

---

## 一、功勋计分

**总功勋 = 战功 + 勤功**

```lua
GetMeritPoints() = GetWarPoints() + GetServicePoints()
```

### 战功（上限 138）

| 计数器 | 来源 | 每次 | 上限 | 满值 |
|---|---|---|---|---|
| `WAR_HOU` | 封侯 | **4** | 7 | 28 |
| `WAR_CITY` | 攻陷城市 | 1 | 30 | 30 |
| `WAR_ELITE` | 精英计划完成 | **2** | 20 | 40 |
| `WAR_LEVEL` | 单位升爵 | 1 | 40 | 40 |

### 勤功（上限 124）

| 计数器 | 来源 | 每次 | 上限 | 满值 |
|---|---|---|---|---|
| `SVC_WONDER` | 世界奇观 | 1（超 45 后 0.3） | 45 | 45+ |
| `SVC_NWONDER` | 国家奇观 | 0.5 | 12 | 6 |
| `SVC_ALLY` | 首次结盟 | 1 | 16 | 16 |
| `SVC_GP` | 伟人诞生 | 1 | 25 | 25 |
| `SVC_CITY` | 自建城 | 1 | 12 | 12 |
| `SVC_EVENT` | 历史事件 | 1（提前达成再 +1） | 20 | 20 |

**公式**：`Σ min(次数, cap) × points`，唯一例外是世界奇观超出 45 后按 0.3/次继续计。

---

## 二、时代阈值

纪年由功勋决定，`GetChronicleTierIndex()` 读阈值表：

```
建元 0 → 元光 24 → 元朔 42 → 元狩 60 → 元鼎 80 → 元封 102
→ 太初 120 → 天汉 140 → 太始 160 → 征和 180 → 后元 208
```

满功勋 262，末代阈值 208 占 79%——要拿满大半才进后元。

**⚠️ 阈值表必须单调递增**：`GetChronicleTierIndex` 是「遇到功勋 < 阈值就 break」，
非单调会让纪年永远算错。

---

## 三、年表记录规则

```lua
MERIT_LOG_SKIP = { WAR_LEVEL = true, SVC_EVENT = true }
```

这两个计数器**不写**功勋年表，因为它们另有更具体的记录：

| 计数器 | 实际记录者 |
|---|---|
| `WAR_LEVEL` | `AddMeritLog("MIL", 等级, 单位名)` → 长卷 M 行 |
| `SVC_EVENT` | `AddEventLog(id, pts)` → 长卷 E 行 |

```lua
AddCounter(key, n, ctx, silent)
```

`silkent = true` 时涨点数但不写年表——**调试按钮用**（调试不该写正史）。

---

## 四、升爵的两条路径

### 自然升爵

```
战斗 → AddPoints(u, pts) → d.PTS 累加
     → 越过阈值 → d.MIL + 1
     → AddCounter("WAR_LEVEL", 差值) → 记战功
     → AddMeritLog("MIL", 等级, 单位名) → 记年表
```

### 内置修改器

`HanMeritCard.lua` 的 `DbgPanel`（军功爵 +/−、武功爵 +/−）。
修改器直接改 `d.MIL`，**绕过** `AddPoints`，所以必须自己补记账：

```lua
local delta = (d.MIL or 0) - oldMil
if delta > 0 and HanChronicleData then
    HanChronicleData.AddCounter("WAR_LEVEL", delta, un)
    HanChronicleData.AddMeritLog("MIL", d.MIL, un)
end
```

（2026-12-07 按用户要求补上：修改器升爵也算战功。）

### 战斗事件与修改器的区别

- **战斗自然升爵** → 走 `AddPoints`，自动记账
- **修改器 / IGE 加的晋升** → 不经过 `AddPoints`；修改器已补账，IGE 则完全不计（另属外部工具改数据）

---

## 五、界面入口

HUD 六段（406×88）：

```
纪年名 │ 下一纪年 │ 进度条+11 个点 │ 功勋 0/12 │ 编 爵 宝 护 侯 卷
```

`爵位` `宝物` `都护` `侯国` `长卷` 都指向 **大汉总览** 的对应页签，
不再是"必须先选中单位"的对象级界面。`编` 打开编年详情。

总览 = 只读全局视图；点具体行再下钻到对象级界面（`HanMeritCard` / `HanDuhuPanel` / `HanHouRoster`）。

---

## 六、调试工具的边界

| 工具 | 计入功勋 | 写入年表 |
|---|---|---|
| 战斗、建造、事件等正常玩法 | ✅ | ✅ |
| 编年面板「战功+5」调试按钮 | ✅ | ❌ |
| 爵位修改器（`DbgPanel`） | ✅ | ✅ |
| IGE 直接改建筑/晋升 | ❌ | ❌ |

IGE 不算数是**原版设计**：`WAR_CITY` / `SVC_WONDER` 靠 `GameEvents.CityConstructed` 触发，
IGE 直接改建筑数量不经过建造流程。补偿手段是读档时自动对账 + 编年面板的「同步奇观」按钮。

自建城（`SVC_CITY`）额外做了**每回合对账**（`SyncCities`），因为它便宜——只遍历自己的城市。
世界奇观不做每回合对账，单次 30 城 × 280 建筑 ≈ 8400 次 `IsHasBuilding`，太浪费。
