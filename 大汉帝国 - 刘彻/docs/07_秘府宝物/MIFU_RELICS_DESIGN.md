# 秘府 · 宝物系统设计

> 状态：**已实装**（2026-12-07 定稿）
> 相关文件：`SQL/Han_Relics.sql`、`UI/HanRelics.lua`、`UI/HanRelicPopup.lua`、`UI/HanOverview.lua`

---

## 一、总体思路

十件汉代国宝**不是** Lua 里加文化的假宝物，而是**真杰作（Great Works）**。

理由：Civ5 只有真正的 `Great_Works` 才参与文化/旅游的乘算链路——
每件杰作的基础文化、政策加成、建筑的 `GreatWorksTourismModifier`、主题组合加成，
全部在 C++ 里结算，Lua 直接 `ChangeJONSCulture` 永远吃不到。

### 走「美术作品」而不是「文物」

`GreatWorks.GreatWorkClassType = GREAT_WORK_ART`。

| 类别 | 后果 |
|---|---|
| `GREAT_WORK_ARTIFACT` | SP 的 `CityView.lua:403` 只给**非文物**注册点击回调 → 文化总览里双击无反应 |
| `GREAT_WORK_ART` ✅ | 文化总览可双击查看；语义上宝物是艺术珍品，也不是考古发掘物 |

---

## 二、三馆结构

### 为什么拆三馆

原方案是**一座秘府 10 槽**，但 SP 的 `CityView.lua` 用 `building.GreatWorkCount` 做循环上界，
而它的 XML 只定义了 `BuildingFilledGreatWorkSlot1..4`。
原版建筑 `GreatWorkCount` 最大 4，所以从未暴露；秘府设 10 → `i=4` 时 Slot5 为 nil → **城市界面崩溃**。

拆成三座馆，每座 ≤ 4 槽，正好对应原本的三个主题组合。

### 三馆

| 馆 | 槽数 | 藏品 | 图标 |
|---|---|---|---|
| **洛阳武库** `BUILDING_HAN_MIFU` | 3 | 斩蛇剑 T01、王莽头 T03、受命于天玺 T04 | atlas 20 |
| **麒麟阁** `BUILDING_HAN_QILIN` | 4 | 苏武持节 T05、铜虎符 T06、祭天金人 T08、泗水捞鼎 T09 | atlas 21 |
| **尚方** `BUILDING_HAN_SHANGFANG` | 3 | 素纱襌衣 T02、长信宫灯 T07、玉匣金缕 T10 | atlas 22 |

命名依据：
- **洛阳武库** — 汉家藏兵纳宝之所，斩蛇剑（赤帝子）、传国玺（受命于天）、王莽头同列，象征汉室受命
- **麒麟阁** — 汉宣帝甘露三年图画霍光、苏武等十一功臣于未央宫麒麟阁，对应「武帝开边」
- **尚方** — 少府属官，掌御用刀剑器物造作，对应「器用之美」

### 建筑属性（三馆一致）

```sql
Cost = -1                     -- 不可建造，由 Lua 在获得宝物时建到首都
MaxGlobalInstances  = 1
MaxTeamInstances    = 1
MaxPlayerInstances  = 1
NeverCapture        = 1       -- 城池陷落不丢
GreatWorkSlotType   = 'GREAT_WORK_SLOT_ART_ARTIFACT'
ArtDefineTag        = 'MUSEUM'          -- 原版裸名，不用 ART_DEF_BUILDING_*
GreatWorksTourismModifier = 50          -- 自家杰作旅游 +50%
PortraitIndex       = 20 / 21 / 22
WonderSplashImage   = Han_MifuSplash.dds / Han_QilinSplash.dds / Han_ShangfangSplash.dds
```

---

## 三、十件宝物

| id | 名称 | 入馆 | 槽 | 年代 `EraType` |
|---|---|---|---|---|
| T01 | 赤帝子斩蛇剑 | 洛阳武库 | 0 | ANCIENT |
| T03 | 王莽头 | 洛阳武库 | 1 | MEDIEVAL |
| T04 | 受命于天（传国玉玺） | 洛阳武库 | 2 | ANCIENT |
| T05 | 苏武持节 | 麒麟阁 | 0 | CLASSICAL |
| T06 | 铜虎符 | 麒麟阁 | 1 | CLASSICAL |
| T08 | 祭天金人 | 麒麟阁 | 2 | CLASSICAL |
| T09 | 泗水捞鼎 | 麒麟阁 | 3 | CLASSICAL |
| T02 | 素纱襌衣 | 尚方 | 0 | ANCIENT |
| T07 | 长信宫灯 | 尚方 | 1 | CLASSICAL |
| T10 | 玉匣金缕 | 尚方 | 2 | MEDIEVAL |

**注意**：`DEFS` 是按馆分组的，顺序为 `T01 T03 T04 T05 T06 T08 T09 T02 T07 T10`，
**不等于** T01..T10。任何按索引查表的代码必须用 `def.n`（宝物编号），不能用循环下标。

---

## 四、主题加成

| 馆 | 主题 | 判定 | 加成 | 结算者 |
|---|---|---|---|---|
| 洛阳武库 | 汉室三宝 | 集齐 T01+T03+T04 | 文化 +4 | **Lua**（原版表做不出「指定三件」） |
| 麒麟阁 | 武帝开边 | 4 件同代（`SameEra`） | 文化 +3 | 引擎 `Building_ThemingBonuses` |
| 尚方 | 器用之美 | 3 件三代全不同（`UniqueEras`） | 文化 +3 | 引擎 |

```sql
-- 注意类别已改为美术作品，故 MustBeArt=1（不是 MustBeArtifact）
INSERT Building_ThemingBonuses ... MustBeArt=1, MustBeArtifact=0
```

`HanRelics.ThemeCulture()` **只累加 `engine=false` 的主题**（洛阳武库），
避免与引擎结算双重加成。

界面上的「套装加成」三行直接读 `HanRelics.THEMES`，用 `name` 短名显示，
不再用旧的「3 件 / 6 件 / 10 件」件数门槛——那些加成从未实现。

---

## 五、两套图

| 用途 | 目录 | 尺寸 | 机制 |
|---|---|---|---|
| 杰作弹窗 | `UI/Art/Treasures/Han_Treasure_*.dds` | **448×575** | `SetTextureAndResize`（按原生像素设控件，Civ5 不缩放） |
| 秘府界面格 | `UI/Art/TreasureIcons/Han_TreasureIcon_*.dds` | **340×240** | `SetTexture`（不改控件尺寸） |

**为什么必须两套**：
`SetTextureAndResize` 会把控件设成纹理原生像素。界面格子只有 170×120，
用大图会把控件撑到 448×575，图冲出格子叠到面板外。

**小图不裁切**：大图是竖构图 + 深色博物馆背景，裁成横向只能取到一小块，深底在浅面板上会糊。
所以小图是**以大图为参考重新生成的横构图亮底图**，等比缩放后用同色亮底 `(238,230,214)` 补齐。

**格式要求**：BGRA32 + **完整 mip 链**（`texconv -m 0`）。
`-m 1` 只有单级 mip，会导致 UI 加载失败或崩溃。

---

## 六、弹窗

复用原版 `GreatWorkPopup` 的结构（`DLC/Expansion2/UI/InGame/Popups/`），
只把触发源换成自己的 `LuaEvents`。

### 三个必须注意的点

1. **必须自己 `include("HanRelics")`**
   每个 `InGameUIAddin` 是独立 Lua State，别处的全局在这里不可见。
   少这一行 → `HanRelics.DEFS` 为 nil → 取不到图 → 弹窗空白且无报错。

2. **不能同一帧重复加载纹理**
   `SetHide(false)` 会触发 `ShowHideHandler`，若再直接调 `Render()` 并再 `QueuePopup`，
   `SetTextureAndResize` 会跑 3 次，DX11 纹理停在未完成状态 → **画面变成一整块红色**。
   正确做法：只由 handler 渲染，并加 `g_RenderedFor` 去重。

3. **`Game` 的方法必须点号调用**
   ```lua
   Game.CreateGreatWork(...)   -- 对：Method 的 C++ 从参数 1 开始读
   Game:CreateGreatWork(...)   -- 错：冒号多传 self，全部参数错位
   ```
   冒号调用会创建出类型 0 的杰作 → `GameInfo.GreatWorks[0]` 为 nil
   → 我们的弹窗**和** SP 的 `CityView.lua:403` 同时崩溃。

### 三馆落成插画

首次获得宝物时会同时（或先后）竖起三馆。`EnsureMifu` 建馆成功即发
`LuaEvents.HanRelics_ShowHouse(house)`，弹窗用同一套窗口显示馆插画 + 馆名。

规则简单，不做队列：
- 宝物弹窗优先；正在显示宝物时馆插画直接跳过
- 三馆同时落成只显示第一个

---

## 七、存档

宝物拥有状态存在位掩码里（`HANVAR` 段落），
`HanRelics.List()` 按 `DEFS` 顺序返回 `{ id, n, src, got }`。

杰作实例本身由引擎存档，入槽位置由 `TargetOf(id) → house, cls, slot` 决定。

---

## 八、已废弃

`Han_Treasure_Ji.dds` / `Han_TreasureIcon_Ji.dds`（玉具剑饰）是早期 11 件方案的遗留，
没有对应宝物，2026-12-07 已删除（释放 1.7 MB）。
