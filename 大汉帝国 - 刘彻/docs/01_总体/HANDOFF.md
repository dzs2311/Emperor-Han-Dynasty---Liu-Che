# 汉 · 刘彻 Mod 交接文档（2026-11-27）

> 面向接手的下一个会话：现状、产物、关键决策、踩过的坑、下一步。
> 详细数值见 `NUMERIC_SPEC.md`，界面几何见 `UI_GEOMETRY.md`。

---

## 一、当前进度总览

| 模块 | 状态 | 位置 |
|---|---|---|
| 爵位体系设计 | ✅ 定稿 | `docs/MERIT_MIL12.html`、`docs/NUMERIC_SPEC.md` |
| 大汉编年 | ✅ 定稿 | `docs/HAN_CHRONICLE.html` |
| 事件 55 条 | ✅ 定稿（含诗句） | `docs/EVENTS_55.html`、`EVENTS_55_PLAN.md`、`EVENTS_55_POETRY.md` |
| 单位与晋升 | ✅ 290 单位 / 281 图标 | `docs/SP_UNITS.html` |
| UI 视觉稿 | ⏳ 13 个界面已出稿 | `docs/UI_MOCKUPS.html`、`docs/UI_LAYOUT.html` |
| 爵位三屏 | ✅ 高保真稿 + 交互原型 + 实现规格 | `docs/merit_ui/*.png`、`prototype.html`、`docs/MERIT_UI_SPEC.md` |
| UI Kit | ✅ Expansion2 贴图套件 | `docs/UI_KIT.html`、`docs/ui_kit/ui_kit.css` |
| 都护府面板 | ⏳ 已实现并部署，待实测 | `UI/HanDuhuPanel.lua` / `.xml` |
| 其他界面实现 | ❌ 未开始 | — |
| SQL 实现（爵位/编年） | ❌ 未开始 | 见 `ROADMAP.md` |

---

## 二、数值体系（唯一来源：`docs/NUMERIC_SPEC.md`）

### 军功爵（单位级，只算本单位击杀 + 攻城）

| 阶 | 爵位 | 配额 | 累计 |
|---|---|---|---|
| 1–4 | 公士 / 上造 / 簪袅 / 不更 | 2 / 3 / 4 / 6 | 15 |
| 5–8 | 大夫 / 官大夫 / 公乘 / 五大夫 | 8 / 11 / 14 / 18 | 66 |
| 9–11 | 右庶长 / 大上造 / 大庶长 | 22 / 28 / 34 | 150 |
| 12 | 列侯 | 侯位 + 11 级 | — |

- 击杀普通 +1、精锐 +3、攻陷城市 8 + 人口/4
- **普通单位起步无爵；精英单位起步 9 级右庶长**
- 列侯准入：**任一轨 11 级 + 空余侯位**（不再需要额外战功）

### 武功爵（买爵）

| 级 | 解锁 | 金币 |
|---|---|---|
| 1–7 | 开局 | 100 / 150 / 200 / 300 / 450 / 650 / 900 |
| 8 乐卿 | 元光（12） | 1200 |
| 9 执戎 | 元朔（21） | 1000 |
| 10 政戾庶长 | 元狩（30） | 1500 |
| 11 军卫 | 元鼎（40）+ 占 1 名额 | 2000 |

- 战功权限：**仅无爵与军功爵能攒战功**；武功爵 1–11 不能
- 千夫 → 军功爵五大夫（8 级）：**折算仅一次**（「千夫如五大夫」）
- 军卫名额：建元起每纪年 +1（1 → 11）

### 编年（门槛 = 战功 + 事功累计）

```
建元0 元光12 元朔21 元狩30 元鼎40 元封51 太初60 天汉70 太始80 征和90 后元104
```

- 战功 138（封侯4 / 下城1≤30 / 精英计划2≤20 / 升爵1≤40）
- 事功 124（奇观45×1 / 国家6 / 城邦16 / 伟人≤25 / 建城≤12 / 事件≤20）
- 侯国 7 座（编年 6 + 期门 1）
- 宝物：**事件获得**，作为 Artifact 巨作存入「汉家秘府」（`Trait_FreeBuilding` 授予，10 槽）

---

## 三、已实现代码（Han_Liuche 工程）

| 文件 | 说明 |
|---|---|
| `UI/HanDuhuPanel.xml` | 城旗标记（WorldAnchor，`Offset 112,0`）+ 单城管理面板（600×470） |
| `UI/HanDuhuPanel.lua` | 按教程 6 写法；`include("FLuaVector.lua")`、`InstanceManager`；进城市界面隐藏标记层 |
| `XML/Text/Han_Text_zh_CN.xml` / `en_US.xml` | 新增 `TXT_KEY_HAN_DUHU_*` 共 12 条 |
| `大汉帝国 - 刘彻.civ5proj` | 已注册 InGameUIAddin + 两个 Content 条目 |

### 构建命令

```powershell
cd E:\CIV5MOD\03_build\pipeline
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-mod.ps1 `
  -Project 'D:\Civ5Projects\Civilizations\Han_Liuche\大汉帝国 - 刘彻\大汉帝国 - 刘彻.civ5proj' `
  -SafeName '大汉帝国 - 刘彻' -Configuration Default
```

> **必须显式传 `-SafeName`**：脚本用 `[xml](Get-Content)` 解析 .civ5proj，中文文件会解析失败。

---

## 四、UI 研究结论（重要）

### 4.1 教程 6「World Placement」的规范（已应用）

```xml
<Instance Name="Flag">
  <WorldAnchor ID="Anchor"> ... </WorldAnchor>
</Instance>
```

```lua
local IM = InstanceManager:new("Flag", "Anchor", Controls.FlagContainer)
control:SetWorldPosition(HexToWorld(ToHexFromGrid({x=plot:GetX(), y=plot:GetY()})))
-- 位置只设一次，WorldAnchor 自动跟随镜头（不要每帧 SetUpdate）
Events.SerialEventEnterCityScreen.Add(function() Controls.FlagContainer:SetHide(true) end)
```

### 4.2 城旗几何（Expansion2 = Expansion = base，仅主条宽度不同）

| 控件 | 偏移 | 尺寸 |
|---|---|---|
| 主条 BannerButton | 0,0 | 160×40（base 111×40） |
| 底板 ButtonBase | 0,0 | 140×64 |
| 拱形 Arch | 0,−7 | 64×64 |
| 出击 EjectGarrison | 0,+40 | — |
| 轰炸 RangeStrike | 0,+64 | 64×64 |
| 驻军框 GarrisonFrame | −42,−8 | 64×64 |
| 状态行 IconsStack | 0,+30 | — |

- **城旗上方没有“飞机按钮”**：城市上方的图标是 UnitFlagManager 的单位旗，向上堆叠
- 因此标记只能放在**右侧**：中心 ≥ +112（160 宽旗 + 32 半宽按钮）

### 4.3 其他界面档位（详见 `UI_GEOMETRY.md`）

| 界面 | 主容器 | 样式 |
|---|---|---|
| 单位面板 | 240×462 + 侧栏 94×446 | `Grid9DetailFive140` / `Detail48Black` |
| 巨作弹窗 | 990×650 | `Grid9DetailThree140` |
| 城邦外交弹窗 | 内容区 523×300 | `BGBlock_ClearTopBar` |
| 科技面板 | 行按钮 360×36 / 大按钮 220×220 | `Grid9FrameBlack` |

---

## 五、美术资源状态

| 位置 | 内容 | 说明 |
|---|---|---|
| `docs/ui_art/exp2/` | **880 张 PNG** | Expansion2UITextures 全量转换（唯一可用来源） |
| `docs/ui_art/banner/` | 7 张 | Expansion2 城旗件（buttonbase/glow/strength/garrison） |
| `docs/ui_art/ref_screen.jpg` | 1 张 | 实机截图（对齐基准） |

**基础版 / Expansion1 的 UI 贴图已按要求全部删除**，风格不统一。

---

## 六、踩过的坑（务必避免重犯）

| 坑 | 现象 | 解决 |
|---|---|---|
| 文本行插在 `</Language_zh_CN>` 之后 | **整个文本文件失效**，所有 TXT_KEY 显示原文 | 必须插在语言表内部 |
| `.civ5proj` 手工插入内容错位 | 构建报 `Teaser` 标签不匹配 | 插入后必须 `ET.parse` 校验 |
| `include("FLuaVector")` 无扩展名 | `attempt to call global 'Vector2'` | 写 `include("FLuaVector.lua")` 或直接用 `{x=,y=}` 表 |
| `<Box ID="Anchor">` 当世界锚点 | 标记不可见 | 必须 `<WorldAnchor>` |
| `Events.PlayerCityChanged` | 事件不存在，加载即报错 | 用 `GameEvents.CityConstructed` / `SerialEventCityInfoDirtfy` |
| `SetInputHandler(fn, true)` | `3 values on stack` 报错 | 只传一个函数 |
| 相对路径贴图 | 在 DSH 浏览器里不显示 | 一律 base64 内嵌 |
| 九宫格切片硬套基础版参数 | Expansion2 面板四角错位 | 实测：绘制区 y 5..123、底切片 34 |

---

## 七、下一步（建议顺序）

### 1. 爵位三屏（已出稿，待实现）

稿与坐标：`docs/merit_ui/*.png` + `docs/MERIT_UI_SPEC.md`。
顺序：**SQL（23 条晋升 + 图集注册）→ Lua（单位计数 / 晋爵）→ ① 单位卡 → ④ 购爵 → ⑫ 总览**。

- 图集 DDS 已备好：`merit_icons/final/dds_two/Han_Merit_{16,32,45,64,256}.dds`（8×8，格 0–11 军功、12–22 武功），**尚未拷进模组、也未注册 `IconTextureAtlases`**。
- 定稿口径：`NUMERIC_SPEC.md` / `MERIT_MIL12.html`；旧 `MERIT_*.md` 已加「已废弃」横幅。
- 两处待拍板：列侯准入（§五 任一轨 11 vs §六 只能军功封）、9 执戎 1000 < 8 乐卿 1200 的价格倒挂。

### 2. 都护府面板实测

进游戏 → 建都护府 → 看城旗右侧是否出现「都护府」按钮 → 点击看面板。

### 3. 其余界面

编年 HUD → 侯爵册封 → 事件弹窗 2.0。

### 4. SQL 实现

`docs/ROADMAP.md` 的 M1–M4：爵位晋升、编年计数、侯国设施、事件触发。

---

## 八、常用路径速查

| 用途 | 路径 |
|---|---|
| 设计文档入口 | `docs/INDEX.html` |
| 数值总表 | `docs/NUMERIC_SPEC.md` |
| 界面几何 | `docs/UI_GEOMETRY.md` |
| UI Kit | `docs/UI_KIT.html`、`docs/ui_kit/ui_kit.css` |
| Expansion2 贴图 | `docs/ui_art/exp2/` |
| 模组工程 | `D:\Civ5Projects\Civilizations\Han_Liuche\大汉帝国 - 刘彻\` |
| 构建脚本 | `E:\CIV5MOD\03_build\pipeline\scripts\build-mod.ps1` |
| 游戏日志 | `E:\Documents\My Games\Sid Meier's Civilization 5\Logs\Lua.log` |
| UI 教程 | `D:\Civ5Assets\_shared\UI Tutorial\` |
| 原版界面 XML | `<游戏>\Assets\DLC\Expansion2\UI\InGame\` |
