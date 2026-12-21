# 战报生成脚本

依赖 Python 3 + Pillow。脚本按本目录布局读写：

```
../data/events_t109.json         原版回放事件（已入库）
../data/report_data.json         原版回放数据集（已入库）
../data/han_scriptdata_t109.txt  玩家 ScriptData 原文（已入库）
../data/han_chronicle.json       汉家编年解码结果（已入库）
../assets/cover.png              封面（由模组 Han_Diplo.dds 生成）
../images/*                      地图、统计图、插画（已入库）
../大汉战报_第109回合.html        成品（单文件，图片 base64 内嵌）
```

按顺序运行：

```powershell
cd docs/战报_第109回合/tools
python -X utf8 extract_han_moddata.py   # 从 data/han_scriptdata_t109.txt + 模组文本表 解码汉家编年
python -X utf8 make_maps.py             # 重绘四幕势力图与合览
python -X utf8 make_charts.py           # 重绘 SVG 统计图
python -X utf8 make_cover.py            # 用模组 Art/Leaderscene/Han_Diplo.dds 重排封面
python -X utf8 make_report.py           # 生成单文件 HTML
```

说明：

- `extract_han_moddata.py` 里写死了本机模组路径 `D:\Civ5Projects\Civilizations\Han_Liuche\大汉帝国 - 刘彻`，换机器时改一下 `MOD` 即可；`make_cover.py` 的模组路径由脚本所在位置推出。
- 六幅场景插画由 ComfyUI 的 `Qwen-Image 2.1 文生图 增强` 生成，提示词在 `../data/illustration_prompts.json`。裁切脚本依赖原始出图（`dsh-image-gen/`，不入库），故未包含；重新生成后按 16:9 居中裁切、JPEG 质量 86 保存为 `../images/illus_<key>.jpg` 即可。
- 原始 `.Civ5Save` 解包工具（`civ5save.py`）在 `D:\Civ5Projects\SP\MPDLL\sp64\server\tools\civ5save.py`；本仓库只保留解包后的文本与 JSON 数据。
