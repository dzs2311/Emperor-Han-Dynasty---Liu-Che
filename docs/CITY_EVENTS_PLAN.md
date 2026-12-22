# 大汉帝国 · 城级事件与城市风格 UI 规划（D-4 扩展）

> 状态：规划稿，未实现。写于 2026-12-22。
> 前置：D-1/D-2/D-3 已实现；大汉现有 53 条编年事件全部是 `Scope='PLAYER'`，
> 目前没有城级事件。本文规划的是**以后补充城级事件时的内容方向与城市风格 UI**，
> 不是现有功能的实现记录。
> 相关文档：[EVENTS_DLL_DESIGN.md](EVENTS_DLL_DESIGN.md)、[DB_FEATURES_PLAN.md](DB_FEATURES_PLAN.md)。

---

## 1. 目标与边界

**目标**

- 大汉后续可以增加 `Scope='CITY'` 的城级事件（某座城市专属的事件）。
- 城级事件使用**独立的城市风格 UI**，不复用现有玩家事件弹窗（诗名/诗句/纪年风格）。
- 城旗右侧提供通知按钮；点击后打开该城市的城级事件弹窗，展示城市信息、事件配图和选项。
- 人类玩家通过 UI 选择；AI 玩家仍由 C++ 自动选择，不弹窗。

**边界**

- 玩法规则、条件、效果、AI、队列、存读档继续留在 DB/C++；
  Lua 只负责显示、通知按钮和把点击转发给 C++ 绑定。
- 现有玩家级事件（`HanEvents.lua`、`HanEventsData.lua` 的 `LIST/BY_ERA`）不改。
- 城级事件的内容（条数、题材、数值）不在本文定稿；本文只列规划与候选方向。

---

## 2. 现有能力与可复用部分

### 2.1 MPDLL 已提供的城级事件底层

DB（`DB/API/ModEvent.sql`）：

- `ModEvents.Scope='CITY'`；
- 城市筛选列：`MinimumCityPopulation`、`MaximumCityPopulation`、`CityCapitalOnly`、
  `CityCoastalOnly`、`CityRiverOnly`、`CityRequiresGarrison`、`CityRequiresOccupied`、
  `CityRequiresResistance`、`CityRequiresWLTKD`、`CityHasTradeConnection`、`CityHasAnyReligion`、
  `MinimumBuildingClassCount` + `ModEvent_BuildingClasses`；
- 事件级/选项级条件、产出、代价、AI 权重、Flavor 与玩家级共用；
- 城市状态存放在玩家事件状态串的 `CITY:<cityID>` 分区；城市易主/销毁时由 C++ 清理。

C++（`CvModEvents`）：

- 每座城市每回合判定、队列、冷却、随机、持续时间、AI 自动选择；
- 城市事件入口：`CvCity::doTurn()` → `ModEvents::OnCityTurn`。

Lua API：

- `City:GetModCityEventQueue()`
- `City:IsModCityEventChoiceValid(eventType, choiceIndex)`
- `City:ChooseModCityEventChoice(eventType, choiceIndex)`
- `City:PreviewModCityEventChoice(eventType, choiceIndex)`
- `City:CheckModCityEvents()`

GameEvents：

- `CityModEventQueued(iCityID, sType)`
- `CityModEventChanged(iCityID, sType)`
- `CityModEventActivated(iCityID, sType)`
- `CityModEventChoiceActivated(iCityID, sType, iChoice)`

### 2.2 城旗扩展接口（SP CityBanner）

`UI/HanDuhuPanel.lua` 已使用 SP v11.1dev 起的城旗扩展接口，可作为城级事件通知按钮的参考：

- `LuaEvents.SP_CityBanner_AddMarkProvider(providerID, fn)`
  - `fn(cityID, playerID)` 返回徽章表或 `nil`；
  - 徽章字段：`texture`、`offsetX`、`offsetY`、`tooltip`、`onClick`、`onEnter`、`onExit`。
- `LuaEvents.SP_CityBanner_AddIconProvider(providerID, fn)`：底部图标行（22×88 四态竖条）。
- `LuaEvents.SP_CityBanner_RefreshMarks()`：请求城旗刷新。

注意：

- 城级事件必须使用**独立 providerID**（例如 `HAN_CITY_EVENT`），不要复用都护府的 `HAN_DUHU`，
  以免与都护府徽章互相覆盖或抢占位置。
- 旧 SP 没有该接口时，可保留降级路径（世界锚点徽章或底部图标行），但目标环境是 SP v11.1dev+。
- 城旗刷新回调只做哈希查找，避免每次刷新重算队列。

### 2.3 现有弹窗视觉语言

`UI/HanEvents.xml` 已有一套可用的 Civ5 弹窗视觉元素：

- `Grid9DetailFive140` 面板、`BGBlock_ClearTopBar`、左右侧饰；
- `Top512IconTrim` + `CivIconBGSizes` 徽记座；
- `MenuTitleCaption` 顶部标题条；
- `GridButton` + `BaseButton` 按钮。

城级事件弹窗可以复用这些**控件样式**，但整体布局、配色与内容层级按城市主题重新设计，不沿用玩家事件的
「诗名 / 诗句 / 出处 / 甲乙方框」结构。

---

## 3. 城级事件内容规划

### 3.1 数据文件与默认值

- 建议新增独立文件：`SQL/Han_CityEvents.sql`（或与 `Han_Events.sql` 同文件，但独立分节更清晰）。
- 默认值建议：
  - `CivType='CIVILIZATION_SP_HAN'`；
  - `Scope='CITY'`；
  - `RequireHuman=0`（人类 + AI 都参与）；
  - 一次性/冷却/概率/权重按事件单独配置，不强制沿用玩家事件的默认值；
  - `ChronicleType='HAN_CHRONICLE'`（如需接入编年）。
- 条件优先使用现有城市筛选列；不要为了条件新增 `LuaFormula`。
- 效果优先使用现有 `ModEventChoice_Yields` / `ModEventChoice_CostYields` / `ModEventChoice_Flavors`
  和选项列；确实需要新的城市专属效果时，按「显式列 + 默认值」追加，不在 Lua 写公式。

### 3.2 候选题材（待定稿，不是最终数据）

| 方向 | 可用的城市条件 | 可能的事件示例 |
|---|---|---|
| 祥瑞 / 灾异 | `MinimumCityPopulation`、`CityHasAnyReligion`、`CityRequiresWLTKD` | 城中祥瑞、久旱逢雨、蝗灾、瘟疫 |
| 边城军情 | `CityCoastalOnly`、`CityRequiresGarrison`、`CityRequiresOccupied`、`CityRequiresResistance` | 边城烽火、守军劳军、新附之城不稳 |
| 农桑 / 市井 | `CityRiverOnly`、`CityHasTradeConnection`、`MinimumBuildingClassCount` | 河渠丰收、市集繁荣、商旅云集 |
| 学宫 / 礼乐 | `MinimumBuildingClassCount` + 建筑类、`CityCapitalOnly`、`CityHasAnyReligion` | 学宫讲经、礼乐教化、名士入城 |
| 都城 / 首邑 | `CityCapitalOnly`、`MinimumCityPopulation` | 都城庆典、朝议、宫室修缮 |

具体条数、触发概率、冷却、效果数值和文本在后续内容阶段再定。

### 3.3 文本与图片约定

建议与玩家事件分开命名，避免混淆：

- 文本键：`TXT_KEY_HAN_CITY_EVT_<id>_TITLE`、`_BODY`、`_OPTION_A`、`_OPTION_B`、`_OPTION_A_TIP`、`_OPTION_B_TIP` 等；
- 图片：`UI/Art/CityEvents/Han_CityEvt_<id>.dds`；
- 文本文件：`XML/Text/Han_CityEvents_Text_zh_CN.xml`、`Han_CityEvents_Text_en_US.xml`；
- 事件 ID 与玩家事件 ID 不重复（或即使重复也由 `Scope` 区分，但建议使用独立前缀）。

### 3.4 示例（占位，不是最终数据）

```sql
-- 示例：某城事件的条件写法（数值与效果仅为示意）
INSERT OR REPLACE INTO ModEvents
(Type, CivType, ChronicleType, Scope, ChronicleTier, RequireHuman, IsOneShot,
 IgnoresGlobalCooldown, RandomChance, Weight, MinimumCityPopulation, CityRequiresGarrison)
VALUES
('CITY_EXAMPLE_1', 'CIVILIZATION_SP_HAN', 'HAN_CHRONICLE', 'CITY', 2, 0, 1,
 1, 100, 100, 6, 1);
```

---

## 4. UI 设计

### 4.1 城旗右侧通知按钮

**位置**：城旗右侧，与都护府徽章同一类扩展点，但使用独立 provider。

**显示条件**：

- 当前活动玩家是汉文明人类玩家；
- 该城市 `City:GetModCityEventQueue()` 非空；
- 城市仍存在且属于当前玩家。

**按钮内容**：

- 贴图：`Han_CityEvtMark.dds`（城市事件图标，可与都护府徽章同尺寸体系）；
- 多条排队时显示数量角标，或在 tooltip 里显示「城市事件 ×N」；
- tooltip：第一条事件的标题，或事件列表摘要；
- 点击：打开该城市的城级事件弹窗；
- 悬停/离开：可选的城旗高亮或提示。

**刷新生命周期**：

- `CityModEventQueued` / `CityModEventChanged` / `CityModEventActivated` / `CityModEventChoiceActivated`
  触发对应城市的按钮刷新；
- `CityCaptureComplete`、城市销毁、`LoadScreenClose`、活动玩家切换时刷新；
- 选择完成后若该城队列仍非空，按钮继续显示；队列清空则隐藏；
- 通过 `SP_CityBanner_RefreshMarks` 请求城旗重绘。

**降级**：

- SP v11.1dev+ 使用 `SP_CityBanner_AddMarkProvider`；
- 若旧 SP 无此接口，使用 `SP_CityBanner_AddIconProvider` 底部图标行，或保留世界锚点按钮；
- 降级路径不改变数据/选择逻辑。

**线框示意**

```
        ┌───────────── 城旗 ─────────────┐   ┌── 城级事件按钮 ──┐
        │  长安  ★ 人口 12  宗教…        │   │  [事件图标] ×1   │
        └────────────────────────────────┘   └──────────────────┘
                                                  ↑ 点击打开
```

### 4.2 城市事件弹窗（独立 UI）

建议新增：

- `UI/HanCityEvents.lua`
- `UI/HanCityEvents.xml`

不要复用 `HanEvents.lua/.xml` 的玩家事件弹窗；可以复用其控件样式和计时器处理方式。

**视觉方向**

- 以「城市」为主体，而不是「诗卷」：
  - 顶部：城市名 + 所属玩家 + 人口（可带城旗/城市类型小图标）；
  - 中部：事件配图（建议 440×176 或 16:9，独立于玩家事件的 `UI/Art/Events`）；
  - 标题：事件名称；
  - 正文：事件描述，按城市口吻（「城中…」「本城…」）；
  - 下部：两个选项卡片（标题 + 效果预览 + 不可选置灰），或竖排按钮；
  - 底部：若有队列，显示「该城还有 N 条事件」；提供「暂不处理」/关闭按钮。
- 面板风格沿用 `Grid9DetailFive140`、`MenuTitleCaption`、`Top512IconTrim` 等已有控件样式，
  但布局按城市信息重新排布，避免看起来像玩家事件弹窗。

**交互**

- 打开时暂停回合计时器（与 `HanEvents.lua` 的 `UI.incTurnTimerSemaphore` / `UI.decTurnTimerSemaphore` 一致）；
- 选项可点条件：`City:IsModCityEventChoiceValid(eventType, choiceIndex)`；
- 预览数值：`City:PreviewModCityEventChoice(eventType, choiceIndex)`，替换文本占位符；
- 确认：`City:ChooseModCityEventChoice(eventType, choiceIndex)`；
  - 成功：关闭弹窗；若该城队列仍有下一条，按顺序弹出或刷新城旗按钮；
  - 失败：保持弹窗，不消耗队列；
- Esc / 关闭：只关闭弹窗，队列保留，城旗按钮仍在；
- 城市被摧毁/易主：弹窗自动关闭并刷新；
- 同一时间只显示一个城级事件弹窗；多城有事件时按触发回合/城市 ID 排序处理。

**AI**

- AI 城市事件由 C++ 自动选择，UI 不弹出、不等待。

### 4.3 其他入口（可选，后做）

- 城市界面（CityView）内增加事件入口或提示；
- `HanOverview` / `HanChronicleHUD` 增加「待处理城市事件」列表；
- 原版通知中心的可选通知（非主入口，避免与城旗按钮重复打扰）。

---

## 5. 数据流与代码落点

| 层 | 文件/位置 | 职责 |
|---|---|---|
| DB | `SQL/Han_CityEvents.sql`（新） | 城级事件定义、条件、选项、AI 权重 |
| DB | `DB/API/ModEvent.sql` | 已有表；如需新条件/效果列再追加 |
| C++ | `CvModEvents` | 判定、队列、AI、选择、城市状态清理（已完成） |
| Lua 数据 | `UI/HanEventsData.lua` | 玩家事件列表保持 `PLAYER`；增加城市事件查询/队列薄封装 |
| Lua UI | `UI/HanCityEvents.lua/.xml`（新） | 城旗按钮、城市事件弹窗、队列展示 |
| Lua 其他 | `UI/HanDuhuPanel.lua` | 仅作为 CityBanner ExtMark 的参考实现 |
| Lua 玩家事件 | `UI/HanEvents.lua` | 保持现有玩家事件逻辑不变 |

状态与存档：

- 城市事件状态已经在 `CvPlayer` 事件状态串的 `CITY:<cityID>` 分区；
- 城旗按钮/弹窗不需要新增存档字段；
- 城市易主/销毁时由 C++ 清理分区，UI 只做刷新和失效 ID 容错。

---

## 6. 实施阶段（后续）

1. **D-4a：城级事件数据接入**
   - `HanEventsData` 增加城市事件读取与队列封装；
   - 用临时 `TEST_CITY` 事件做无头测试（触发、队列、选择、存档）。
2. **D-4b：城旗通知按钮**
   - 注册 `HAN_CITY_EVENT` provider；
   - 接入刷新事件与 SP 接口，验证与都护府徽章不冲突。
3. **D-4c：城市事件弹窗**
   - 新建 `HanCityEvents.lua/.xml`；
   - 实现选择、预览、队列接续、Esc 暂缓、计时器暂停。
4. **D-4d：首批城级事件内容**
   - 选定题材与数值，写 `Han_CityEvents.sql`、文本、图片；
   - 人类与 AI 路径测试。
5. **D-4e：可选入口与打磨**
   - 城市界面/总览入口、通知、英文文本、美术统一。

---

## 7. 验收清单

- 人类玩家有城级事件时，城旗右侧出现通知按钮；无事件时不显示。
- 点击按钮打开对应城市的城级事件弹窗，城市名/人口/配图/选项正确。
- 选择后 C++ 结算生效，按钮和队列同步更新；多条事件能依次处理。
- Esc 关闭不丢队列；选择失败不消耗队列；AI 不弹窗。
- 城市被摧毁/易主后按钮消失、弹窗关闭，不出现悬空城市 ID。
- 与都护府徽章同时存在时布局正常，不互相覆盖。
- 存读档后队列和按钮状态保留。
- 中英文文本与图片资源齐全；不使用 `LuaFormula` 写玩法公式。

---

## 8. 风险与注意

- SP CityBanner ExtMark 接口依赖 SP 版本；需要保留降级或明确最低版本。
- 多个 provider 同时挂城旗时，需确认右侧徽章的排列与点击区域不冲突。
- 城旗 provider 每帧/每次刷新都会调用，必须只做哈希查找，不能在 provider 内重算城市条件。
- 城级事件图片与玩家事件图片分开，避免 `Han_Evt_` 与 `Han_CityEvt_` 混用。
- 弹窗打开期间暂停计时器，关闭/异常路径都要正确释放，避免回合卡住。
- 城级事件与玩家级事件不要共用同一弹窗/队列展示，避免风格和状态混淆。

---

## 9. 开放问题

- 首批城级事件的数量、题材与数值；
- 城级事件是否全部一次性，还是部分可重复（冷却/概率）；
- 是否需要把城级事件也写入 `HanOverview` 的事件总览或年表日志；
- 城旗按钮与底部图标行二选一，还是两者都支持；
- 事件图片的美术风格（城市插画、水墨、器物等）与尺寸统一。
