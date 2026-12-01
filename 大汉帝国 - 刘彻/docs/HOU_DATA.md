# 侯位系统 · 数据与文本规范

> 对应实现：`UI/HanHou.lua`、`XML/Text/Han_Hou_Data.xml`、`XML/Text/Han_Hou_Data_en_US.xml`
> 数据源：
> 1. 前 83 郡国：`docs/../han_assets/docs/MERIT_MIL12.html` 表 9（州 / 郡国 / 治所 / 可封县名）
> 2. 后 20 郡国（J83..J102）：**《汉书·地理志》**（卷二十八上/下），
>    按平帝元始二年 103 郡国补齐。治所取汉志该郡首县，属县为人工挑选的可封县

## 1. 数据分层

| 层 | 文件 | 语言 | 说明 |
|---|---|---|---|
| 数据（地名） | `XML/Text/Han_Hou_Data_zh_CN.xml` | `Language="zh_CN"` | 103 郡国 + 103 治所 + 442 县名，中文 |
| 数据（地名） | `XML/Text/Han_Hou_Data_en_US.xml` | `Language="en_US"` | 同结构；郡国名用拼音，城名/县名待译（暂中文） |
| 界面文案 | `Han_Merit_Text_zh_CN.xml` / `_en_US.xml` | 分语言 | `TXT_KEY_HAN_HOU_*`（标题、按钮、条件…） |

**约定**：所有文本一律**按语言分文件**，每行带 `<Language>`，不再使用无语言的通用行。
Lua 里**不写汉字**，只放键名（ASCII），运行时 `Locale.ConvertTextKey`。

## 2. 键命名

| 键 | 含义 |
|---|---|
| `TXT_KEY_HAN_HOU_Jxx` | 郡国名（xx = 00..102） |
| `TXT_KEY_HAN_HOU_Sxx` | 治所名 |
| `TXT_KEY_HAN_HOU_Jxx_Cyy` | 第 xx 郡的第 yy 个县名（**C00 恒为治所**） |

## 3. 册封规则

| 判定 | 结果 |
|---|---|
| 城市名 = 某郡治所 | **不可封** |
| 城市名在县名表里（且非治所） | 可封 |
| 表外城市（自定义/征服） | 可封（兜底） |
| 已被别的侯位占用 | 不可封 |

- 封号 = `城市名 + 侯`（`TXT_KEY_HAN_HOU_TITLE_FMT`）
- 侯位 7 个：第 1 位为**期门禁军**专属，固定长安，封号 **长平侯 / 冠军侯 二选一**
- 其余 6 位任意；条件是 `军功 ≥ 11` 或 `武功 ≥ 11`
- 名额上限走 `HanHou.GetMax()`，编年系统完成后在此处解锁

## 4. 地名去重记录（2026-11-29）

HTML 表 9 里 3 个名字既是某郡治所、又出现在别的郡县名表里，按史实清理：

| 名字 | 保留 | 移除 |
|---|---|---|
| 真定 | 真定国治所 | 常山郡县名表 |
| 掖县 | 东莱郡治所 | 齐郡县名表 |
| 剧县 | 淄川国治所 | 北海郡县名表 |

清理后：跨郡重名 0、郡国名重复 0、治所名重复 0。

## 5. 待办

- 县名（含治所，共 442 条）暂无英文，与项目现有城名一致（城名在 en_US 里也是中文）
  → 若要英文化需逐条译名，暂时与现状保持一致
- 郡国名英文已全部补齐（含原缺的 真定国 Zhending / 东莱郡 Donglai / 淄川国 Zichuan）

## 6. 重新生成

```powershell
# ① 从 HTML 抽表 9
python E:\CIV5MOD\.tmp\parse_jun_table.py      # 产出 .tmp\jun_table.json
# ② 生成数据 XML + Lua（含去重）
python E:\CIV5MOD\.tmp\refactor_hou_data.py
# ③ 生成郡名英文覆盖
python E:\CIV5MOD\.tmp\gen_hou_en.py
```
