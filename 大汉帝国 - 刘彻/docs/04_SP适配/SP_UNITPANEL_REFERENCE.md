# SP 单位面板（UnitPanel）研读

- 版本：`(2) Super Power - Rise of Hegemony (v 10 FG)`，游戏中实际加载版本
- 文件：
  - `UI/InGame/WorldView/UnitPanel.xml`（202 行）
  - `UI/InGame/WorldView/UnitPanel.lua`（2096 行）
- 分辨率基准：2554×1400（`UIManager:GetScreenSizeVal()`，UI 坐标即实际像素）
- 说明：SP 源工程在 `D:\Civ5Projects\SP\SuperPower\...\UI\InGame`，但线上跑的是 MODS 里的 v10；本文以 **MODS 里实际加载的 v10** 为准。

---

## 一、坐标规则：R / B 是镜像的（最容易错）

官方 Tutorial 1 p16 与 `E:\CIV5MOD\XML布局规则.md` 都写明：

| 锚点 | 偏移方向 | 换算 |
|---|---|---|
| `L,*` | 正 X 向右 | x = 父左 + dx |
| `R,*` | 正 X **从右往左** | x = 父右 − dx − 宽 |
| `*,T` | 正 Y 向下 | y = 父顶 + dy |
| `*,B` | 正 Y **从下往上** | y = 父底 − dy − 高 |
| `C` | 从中心 | x/y = 父中心 + d − 宽/高/2 |

**负 B 是向下（出屏），负 R 是向右（出面板）。**

### 面板顶到底在哪

```xml
<Grid Anchor="L,B" Offset="-37,-39" Size="546,238" Style="Grid9DetailFive140">
```

- 底边 = 1400 − (−39) = **1439**（在屏幕下方 39px）
- 顶边 = 1439 − 238 = **1201**
- 左边 = −37，右边 = −37 + 546 = **509**

所以 SP 单位面板的**顶边是 1201，不是 1123**。
`1123` 是把 `-39` 误当成“从底往上 39”算出来的——差了 **78px**，这正是之前爵位牌“偏高”的根因。

9-slice 贴图四周还有 3~7px 透明内缩，实机金边约 **1204~1208**。

---

## 二、控件树与几何（2554×1400）

| 控件 | Anchor / Offset / Size | 绝对矩形 |
|---|---|---|
| `Base` | 全屏 | 0,0 2554×1400 |
| 主背景 Grid（无 ID） | `L,B -37,-39`，`546,238` | **-37,1201 546×238**（右 509，底 1439） |
| `UnitPanel.dds` 底图 | `L,B 0,0`，`550,256` | 0,1144 550×256 |
| `UnitPortrait` | `L,B -28,-23`，`256,256` | **-28,1167 256×256**（右 228，底 1423） |
| `UnitPortraitButton` | 同上 | -28,1167 256×256 |
| `UnitTypeFrame` | `L,B 0,0`，`54,54` | 0,1346 54×54 |
| `BackgroundCivFrame` | `L,B 234,18`，`64,64` | 234,1318 64×64 |
| `BottomLeft128x224` | `L,B 500,0`，`128,224` | 500,1176 128×224 |
| 信息区 Box（无 ID） | 主背景内 `R,T 17,45`，`400,128` | **92,1246 400×128**（右 492） |
| 名条 Box（无 ID） | 信息区内 `R,T 0,-28`，`280,22` | **212,1218 280×22** |
| `UnitNameButton` | 名条内 `C,C`，`280,22` | 212,1218 280×22 |
| `EarnedPromotionStack` | 信息区内 `R,T 3,-8` | 右 489，顶 1238 |
| `EarnedPromotionStack2` | 信息区内 `R,T 3,17` | 右 489，顶 1263 |
| `XPFrame` | `R,C 0,0`，`275,12` | 右 492，约 1305 |
| `UnitMovementBox` | `R,C 0,0`，`260,27` | 右 492，约 1334 |
| `UnitStrengthBox` | 同上 | 右 492，约 1361 |
| `UnitRangedAttackBox` | 同上 | 右 492，约 1388 |
| `PrimaryStretchy` | `L,B -154,-39`，`240,462` | -154,977 240×462（部分出屏） |
| `SecondaryStretchy` | `L,B 70,-39`，`94,446` | 70,993 94×446 |
| `WorkerActionPanel` | `L,B 200,180`，`290,180` | **200,1040 290×180**（底 1220） |
| `PromotionButton` | `L,B 220,180`，`266,32` | **220,1188 266×32** |
| `PromotionStack` | PromotionButton 内 `L,T 0,-58` | 顶 1130，向左长 |
| `SecondaryButton` | `L,B 11,224`，`48,32` | 11,1144 48×32 |
| `PrimaryStack` | `L,B 9,260` | 9,1140，向上长 |
| `SecondaryStack` | `L,B 92,238` | 92,1162，向上长 |
| `SecondaryAStack` | `L,B 92,238` | 92,1162，向上长 |
| `BuildStack` | `L,B 225,166` | 225,1234，向左长 |
| `HealthBar` | `L,B 493,1`，`17,127` | 493,1272 17×127 |

要点：

- 立绘 256 的**顶边 1167**，比面板顶 1201 还高 34px；牌子如果放在 `y=1201` 且从 `x=92` 起，会压住立绘右上角。**牌子应从立绘右缘 228 起**（或右移），才不盖立绘。
- 面板可见金边在 1204~1208；牌子底边贴 1201~1204 即可。
- `WorkerActionPanel` 顶 1040、`PromotionButton` 顶 1188；这两个就是“晋升/建造通道”，牌子不能停在 1137~1201 这一带。

---

## 三、生命周期

### 更新入口

- **唯一主动刷新**：`Events.SerialEventUnitInfoDirty` → `OnInfoPaneDirty()`
- `OnInfoPaneDirty` 用 `UI.GetHeadSelectedUnit()`：
  - **单位 ID 变化时**才发 `Events.UnitSelectionChanged(playerID, unitID, x, y, z, isSelected, false)`；
  - 同一单位重复点击不会重发；
  - 无单位时尝试 `UI.GetHeadSelectedCity()`，城市也走同一上下文；
  - 无单位无城市 → `ContextPtr:SetHide(true)`。
- 随后按序调用：
  1. `UpdateUnitActions(unit)`
  2. `UpdateUnitPortrait(unit)`
  3. `UpdateUnitPromotions(unit)`
  4. `UpdateUnitStats(unit)`
  5. `UpdateUnitHealthBar(unit)`
  6. `ContextPtr:SetHide(false)`

### 动作区

- 循环 `GameInfoActions`，`action.Visible` + `Game.CanHandleAction(iAction, 0, 1)`；
- 按 `OrderPriority` 分 `PrimaryStack`（>100）与 `SecondaryStack`（≤100）；
- 晋升动作进 `WorkerActionPanel`；建造动作进 `WorkerActionPanel`，且在 `hasPromotion == true` 时**不显示建造**；
- `PrimaryStretchy` 高度 = `PrimaryStack` 高 + 建造按钮 + 348，随动作数变化；
- 无主动作时 `PrimaryStack` 与 `PrimaryStretchy` 一起隐藏。

### 晋升 / 副动作 / 工人面板

- `PromotionButton` 点击 → `g_PromotionsOpen` 取反，`PromotionStack:SetHide(...)`；
- `SecondaryButton` 点击 → `g_SecondaryOpen` 取反，`SecondaryStack/SecondaryAStack/SecondaryStretchy` 显示/隐藏；
- `WorkerActionPanel` 在 `numBuildActions > 0 or hasPromotion` 时显示；否则隐藏；
- `UpdateUnitActions` 结尾会强制 `PromotionStack:SetHide(true)`，所以晋升行默认收起。

---

## 四、扩展点

### 1. UnitPanelAddin（我们用的）

```lua
for addin in Modding.GetActivatedModEntryPoints("UnitPanelAddin") do
    local file = addin.File
    local path = string.sub(file, 1, #file - #Path.GetExtension(file))
    ptr = ContextPtr:LoadNewContext(path)
end
```

- 在 UnitPanel **Lua 初始化时**加载，子 Context 挂在 UnitPanel 下；
- 子 Context 的 XML **必须 `ImportIntoVFS=True`**，否则只加载 Lua、`Controls.X` 全是 nil；
- 渲染在 UnitPanel 之上，随父 Context 一起隐藏；
- 子 Context 是**独立 Lua 状态**，不能直接拿 UnitPanel 的 `Controls`，只能：
  - `UI.GetHeadSelectedUnit()`；
  - `Events.SerialEventUnitInfoDirty` / `Events.UnitSelectionChanged`；
  - `ContextPtr:LookUpControl(...)` 查父控件；
  - `LuaEvents` 与其它 Addin 通信。

### 2. UnitPanelActionAddin

```lua
LuaEvents.UnitPanelActionAddin({
    Name = "HanMerit",
    Title = "爵位", ToolTip = "...",
    PortraitIndex = 0, IconAtlas = "Han_Merit_atlas",
    OrderPriority = 200,          -- >100 进 PrimaryStack，否则 SecondaryAStack
    Condition = function(a, unit) ... end,
    Disabled = function(a, unit) ... end,
    Action = function(a, unit, mouse) ... end,
})
```

- 由 `UpdateUnitActions` 的 `addinActions` 循环渲染，50×50（小 UI 40×40）；
- `Title/ToolTip/Condition/Disabled/Action` 可以是函数；`PortraitIndex` 是**静态值**；
- 点击由 `action.Action(action, unit, mouse)` 回调；
- 适合做“爵位按钮”，不需要自己算坐标。

### 3. UnitPanelBuildAddin

- 追加到 `WorkerActionPanel` 的建造列表，字段同 action；
- `Condition`/`Disabled`/`Action`。

---

## 五、LookUpControl 的路径

Civ5 的 `LookUpControl` 支持**相对路径**，这是拿父面板控件的关键：

- `MiniMapPanel.lua`：`ContextPtr:LookUpControl("../ActionInfoPanel/EndTurnButton")`
- `UnitFlagManager.lua`：`ContextPtr:LookUpControl("../SelectedUnitContainer")`
- `IGE_Window.lua`：`LookUpControl("InGame/WorldView/InfoCorner/TechPanel")`
- 官方：`ContextPtr:LookUpControl("/InGame/WorldView/UnitPanel/Base")`

我们实测：

```lua
ContextPtr:LookUpControl("/InGame/WorldView/UnitPanel/Base/WorkerActionPanel")  -- nil
```

改成相对路径：

```lua
ContextPtr:LookUpControl("../Base/WorkerActionPanel")
ContextPtr:LookUpControl("../UnitPanel/Base/WorkerActionPanel")
```

单元面板的控件都在 `Base` 下（`WorkerActionPanel`、`SecondaryStack`、`PrimaryStack` 都是 `Base` 直接子级），所以：
- 子 Context 的父是 UnitPanel → `../Base/<ID>`；
- 如果父是 WorldView → `../UnitPanel/Base/<ID>`；
- `/InGame/...` 绝对路径从子 Context 里不可靠（实测 nil）。

---

## 六、Z 序 / VFS / 状态

- UnitPanelAddin 子 Context 在 UnitPanel **之上**，随 UnitPanel 的 `SetHide` 一起隐藏；
- InGameUIAddin 是**兄弟 Context**，不保证在 UnitPanel 之上，也不随 UnitPanel 隐藏——所以“浮在面板上的牌子”会被面板盖住；
- 子 Context 的 XML 要 `ImportIntoVFS=True`；Lua 要 `ImportIntoVFS=True`；
- 子 Context 的 `ContextPtr:SetUpdate(fn)` 每帧执行，可用于检测面板开关（本模组用）；
- 文档加载/写入用 `ContextPtr:SetHide(false)` 显示子 Context。

---

## 七、对汉爵位牌 / 卡片的直接影响

### 1. 面板顶是 1201，不是 1123

我们之前把牌子放在 `屏高−277 = 1123`，比面板顶高 **78px**，所以看起来“浮在头顶”。
正确：

```
面板顶 = 屏高 − 199      （1400 下 = 1201）
可见金边 ≈ 屏高 − 196    （1204）
```

### 2. 牌子的位置

- 面板顶 1201；
- 立绘右缘 228、顶 1167；
- 名条左 212、顶 1218；
- 牌子 400×64，建议 **x=228、底=1201**（右移避开立绘，底贴面板顶）；
- 若保持 x=92，会压住立绘右上角约 34px，不推荐。

### 3. 卡片

- 卡片 520×620；
- 若要“与牌子叠成一列”：牌子顶 = 1201−64 = 1137，卡片底 = 1137、顶 = 517、x = 228；
- 若要“卡片盖住牌子”：卡片底 = 1201、顶 = 581、x = 228；
- 两种都不会压单位面板（面板顶 1201）。

### 4. 避让

- `WorkerActionPanel`：顶 1040、底 1220；
- `PromotionButton`：顶 1188、底 1220；
- `PrimaryStack/SecondaryStack`：底 1140/1162，向上长；
- 牌子在 1137~1201 时会被 `WorkerActionPanel` 覆盖 1137~1201 这段；
- 正确避让：牌子底边 ≤ `WorkerActionPanel` 顶 − 8 = **1032**，即升到 968~1032；
- 拿到控件后按 `c:GetOffsetY()` 与 `c:GetSize()` 算，不要写死。

### 5. 我们当前代码的具体错误

| 位置 | 当前值 | 应为 |
|---|---|---|
| 牌子底边 | `屏高−277` = 1123 | `屏高−199` = 1201 |
| 牌子 x | 92（压立绘） | 228（立绘右缘） |
| 卡片底边 | 1123 | 1137（叠牌上）或 1201（盖牌） |
| 卡片 x | 640 | 228（与牌对齐） |
| 避让查找 | `/InGame/.../Base/...` | `../Base/...` 相对路径 |
| 牌子右缘兜底 | x=509 | 可保留，作为查不到控件时的退路 |

---

## 八、检查清单（改 UnitPanel 相关 UI 前）

1. 面板顶 = 屏高 − 199；可见金边 ≈ 屏高 − 196；
2. 立绘右缘 228、顶 1167，牌子别压它；
3. 名条 212..492、1218..1240；
4. 晋升/建造通道：`WorkerActionPanel` 顶 1040，`PromotionButton` 顶 1188；
5. R/B 锚点：正值向内（左/上），负值向外；
6. 子 Context 的 XML 必须 `ImportIntoVFS=True`；
7. `LookUpControl` 优先相对路径 `../Base/<ID>`；
8. 改完对照本文表格，再进游戏。
