# 大汉战报 · 武帝纪 · 第109回合（公元975年）

打开 **`大汉战报_第109回合.html`** 即可阅读。所有图片（封面、四幕势力图、统计图）都已以 base64 内嵌进单个 HTML，**可以只复制这一个文件到别处打开**，不依赖旁边的图片目录，也无需联网。

## 来源

- 存档：`E:\Documents\My Games\Sid Meier's Civilization 5\ModdedSaves\single\刘彻_0109 AD-0975.Civ5Save`
- 同一回合自动存档：`...\ModdedSaves\single\auto\AutoSave_0109 AD-0975.Civ5Save`
- 存档头：回合 109，游戏版本 1.0.3.279，皇帝难度，史诗速度，巨大地图，大陆脚本，远古起步
- 模组：CIV5MPDLL v69、Super Power – Pillars of Sovereignty v11、Super Power – Unit Expansion v7、大汉帝国 – 刘彻 v10
- 存档解析：`D:\Civ5Projects\SP\MPDLL\sp64\server\tools\civ5save.py`（解包出 header / pregame / body）

## 正文事实来源

1. **原版回放事件**：1813 条（通知 449、建城 130、拓地 1166、易主 48、宗教 8、万神殿 12）。正文中的回合、纪年、城市名、受降名单、宣战/和谈/条约原句均取自此。解析见 `data/events_t109.json`。
2. **原版回放数据集**：12 个主要文明 + 24 个城邦，共 36 名玩家，每人 27 项指标、最多 110 个回合点。解析见 `data/report_data.json`。
3. **大汉模组自有事件系统（本次补齐）**：从存档正文中玩家对象 `Players[0]:GetScriptData()` 解出（纯 ASCII 段落）：
   - `HANEVT`：完成/触发的汉家事件，格式 `id:opt:turn`（opt 1=甲、2=乙）。本档 **53 条中已触发 45 条**。
   - `HANCHRON`：战功/事功计数；按模组公式（含上限）折算 **168.5 点**，纪年索引 **8 = 太始**（阈值 160，下一纪年“征和”阈值 180，还差 11.5 点）；与存档 `HANCHRON_ERA=8` 一致。
   - `HANCHRON_POL=3,2,7,-1`：当前生效的纪年政策为 **盐铁官营、推恩令、苏武持节**（另有常驻被动“独尊儒术”）。
   - `HANHOU`：2 个侯国——**武安（赵国）**、**榆次（太原郡）**。
   - `HANBOX=509`：10 件汉家宝物中的 **8 件**（缺“素纱襌衣”“玉匣金缕”）。
   - `HANVAR`：`取城 18 / 建城 11 / 击杀 289 / 损失 13 / 和谈 4`，以及首座纪念碑、首支骑乘单位、首座寺庙、首条商路、首座园林、首座粮仓、首座奇观等首开标记。
   - `HANCHRON_LOG`：年表共 **200 条**，已触达模组上限（LOG_MAX=200），所以只剩第 104–109 回合的记录：爵位晋升 M 180 条（MIL 173 + WU 7）、战功 W 11 条、事功 S 7 条、编年事件 E 2 条。更早的年表条目已被模组滚动丢弃；事件本身另存于 HANEVT，不受此限。
   - 事件的诗题、诗句、出处、触发缘由、甲乙文案均取自模组文本表 `XML/Text/Han_Events_Text_zh_CN.xml` 等；字段格式依 `UI/HanEventsData.lua`、`UI/HanChronicleData.lua`、`UI/HanChroniclePolicies.lua`、`UI/HanHou.lua`、`UI/HanRelics.lua`。
   - 原始脚本数据与解码结果见 `data/han_scriptdata_t109.txt`、`data/han_chronicle.json`。

## 地图修正

- 初版地图 y 轴没有翻转，南北颠倒；现已按《文明5》网格坐标约定（原点在左下，y 向北增大）翻转，**图中北在上**，并加了指北针。
- 同时修正了正文/图注里原来基于旧图的方位词（原“东征/南洋/西进”改为不含方位的“伦敦/素可泰/维也纳”）。
- 四幅势力图（第40 / 70 / 91 / 109 回合）由回放中的拓地（TilesClaimed）与易主（CityTransferred）事件程序重绘。色块是各势力已声明的格子（其中包含部分水域），**没有地形数据**：无主之地和海洋未作区分，不是游戏截图，边界仅为势力范围示意。`map_evolution.png` 是四幕合览。
- 城市标签已做简单的避让排布。

## 配图

- 封面：大汉模组领袖原画 `Art/Leaderscene/Han_Diplo.dds` 排版。
- 第1–4章、汉家编年、终章共 **6 幅场景插画**：ComfyUI 本地工作流 `Qwen-Image 2.1 文生图 增强` 生成，AI 艺术再现，不是游戏截图；原始 1024×1024 方图裁成 16:9 的 JPEG 后入库（`images/illus_*.jpg`），未裁原图不入库。提示词见 `data/illustration_prompts.json`。
- 四幅势力图、统计图与封面排版由程序绘制；全部图片（15 张）都已 base64 内嵌进 HTML。

## 数字口径

- “第109回合数据点”取存档内嵌数据集的原始值：大汉 27 城、积分 2577、人口 419、科技 49、政策 49、军力 146,377、每回合科技 1753、每回合文化 6118、实际控制土地 679 格。
- 回放事件记录到第 109 回合末：海牙易帜后，回放推演大汉为 28 城（第 109 回合数据点的 27 城尚未包含该回合末的攻取）。
- 开普敦：第 108 回合先归大汉、同一回合内复归开普敦城邦，故不计入大汉最终据有城市。
- 暹罗：第 95 回合后回放数据集无新记录，积分归零；“列国终局一览”中暹罗一行为第 94 回合末次记录。
- 军力（Might）为回放数据集口径，不代表实际单位数量。
- 汉家编年功勋为按模组上限公式计算的值，不是简单相加；以正文表格的“计入功勋”为准（战功 68 + 事功 100.5 = 168.5）。

## 目录

```
大汉战报_第109回合.html        成品（单文件，图片已内嵌，浏览器打开）
README.md
assets/cover.png              封面
images/map_t040.png           第一幕 势力图（第40回合）
images/map_t070.png           第二幕 势力图（第70回合）
images/map_t091.png           第三幕 势力图（第91回合）
images/map_t109.png           终幕 势力图（第109回合）
images/map_evolution.png      四幕合览
images/chart_rank_score.svg   列国积分榜
images/chart_rank_might.svg   列国军力榜
images/chart_score_trend.svg  列国积分走势
images/chart_han_panels.svg   大汉六项国力
images/illus_ch1.jpg          插画 · 营建长安
images/illus_ch2.jpg          插画 · 兵临不列颠
images/illus_ch3.jpg          插画 · 楼船入江
images/illus_ch4.jpg          插画 · 维也纳的黄昏
images/illus_chronicle.jpg    插画 · 太史秉笔
images/illus_finale.jpg       插画 · 武帝临朝
data/events_t109.json         1813 条原版回放事件
data/report_data.json         原版回放数据集 + 列国终局表 + 汉家完成记录
data/han_chronicle.json       汉家编年解码结果（纪年、功勋、政策、侯国、宝物、45 事件、年表）
data/han_scriptdata_t109.txt  玩家 ScriptData 原文
data/illustration_prompts.json 六幅 AI 插画的提示词与来源
```

生成/提取脚本在 `tools/`：`extract_han_moddata.py`、`make_maps.py`、`make_charts.py`、`make_cover.py`、`make_report.py`，用法见 `tools/README.md`。插画裁切脚本依赖 ComfyUI 原始出图，未随仓库保留（提示词已存档）。

> 战报为存档数据的可视化整理；篇末“史官曰”为基于数据的评论性文字，不是游戏内原句。
