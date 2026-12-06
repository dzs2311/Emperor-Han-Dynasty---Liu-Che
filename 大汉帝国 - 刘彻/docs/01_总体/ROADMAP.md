# 大汉爵位体系 · 后续实现计划

> 设计文档：`docs/MERIT_MIL12.html`（爵位 / 编年 / 侯国 / 武功爵）
> 编年专题：`docs/HAN_CHRONICLE.html`
> 数据：`data/han_commanderies.json`、`data/han_marquis_names.json`

## 一、已完成（设计层）

| 项 | 状态 |
|---|---|
| 军功爵 12 阶（配额 / 效果 / SP 列） | ✅ |
| 武功爵 11 级（购买 / 事件 / 军卫名额） | ✅ |
| 大汉编年 11 纪年（门槛 / 史实锚点） | ✅ |
| 军功 / 事功 / 扣分 / 城邦点数表 | ✅ |
| 侯名来源（83 郡国 / 271 县名） | ✅ |
| 侯国（改良设施）与 7 座侯位 | ✅ |
| 城市列表 83 座（源目录） | ✅ |
| 图标：12 军功爵 + 11 武功爵（五档 + DDS） | ✅ |

## 二、待实现（按优先级）

### M1 数据层（SQL/XML）

1. **晋升定义**
   - `UnitPromotions` 23 条（12 军功爵 + 11 武功爵），写入 `docs/MERIT_MIL12.html` 所列列
   - `IconTextureAtlases` 5 档尺寸 + 23 个 `PortraitIndex`
2. **城市与封地**
   - `Civilization_CityNames` 83 条（已写入源目录）
   - 改良设施 `IMPROVEMENT_HAN_MARQUISATE`（产出、防御、可建条件）
   - 建筑 `BUILDING_HAN_TAIXUE`（太学，信仰↔文化对等）
3. **政策**
   - 11 条纪年政策（建元被动 + 10 张可切换卡）
4. **侯国亲卫**
   - `UNIT_HAN_MARQUIS_GUARD` 及其升级链（接 `Unit_ClassUpgrades`）

### M2 逻辑层（Lua）

| 模块 | 职责 | 依赖 |
|---|---|---|
| `HanChronicle.lua` | 军功/事功点数累计、纪年推进、事件门禁 | `UnitKilledInCombat`、`CityCaptureComplete`、`GreatPersonBorn` |
| `HanMerit.lua` | 单位爵位晋升（配额判定 + `SetHasPromotion`） | 单位 `ScriptData` 计数 |
| `HanMarquis.lua` | 封侯（侯位校验、县名分配、建侯国） | `han_marquis_names.json` → Lua 表 |
| `HanWugong.lua` | 买爵（金币）、事件升级、军卫名额 | `Player:GetGold()`、`ChangeGold()` |
| `HanEvents.lua` | 100 条事件触发与二选一奖励 | 现有 `EVENTS_100_FULL.md` |

> 约定：计数存 `ScriptData`，存档用 `SaveUtils`（复用越飞工程同名模块）。

### M3 界面

| 界面 | 内容 |
|---|---|
| 编年进度条 | 当前纪年 + 下一年门槛 + 点数 |
| 单位爵位角标 | 在单位面板显示爵位名与图标 |
| 侯国管理面板 | 已封侯国、剩余侯位、县名池 |
| 武功爵商店 | 购爵按钮、价格、军卫名额 |

### M4 验证

1. 数据校验脚本：晋升列拼写、图标索引、政策键、城市键
2. 单局试跑：编年 0→后元、侯国 7 座、军卫 11 名额
3. 平衡回归：按 `docs/HAN_CHRONICLE.html` 的点数表估算节奏

## 三、里程碑

| 阶段 | 交付 | 预估 |
|---|---|---|
| M1 | 全部 SQL/XML 可加载，无报错 | 1 轮 |
| M2 | 编年 + 爵位晋升跑通 | 2 轮 |
| M3 | 封侯 + 侯国 + 武功爵 | 2 轮 |
| M4 | UI 与平衡 | 1 轮 |

## 四、风险

| 风险 | 应对 |
|---|---|
| 光环类效果被禁用（`AuraPromotionType`） | 已改为自身数值 + 纯列 |
| Lua 尽量避免 | 编年/爵位必须有最小面 Lua，其余走列 |
| 侯国改良设施占格 | 限城 2 格内、每城 1 个 |
| 事件 100 条文本量大 | 先接 20 条核心（M 组），其余后续 |

## 五、下一步（立即）

1. 生成 23 条晋升的 SQL 草稿（含 5 档图标索引）
2. 生成 11 条政策的 SQL 草稿
3. 写 `HanChronicle.lua` 骨架（点数表 + 纪年表 + 通知）
