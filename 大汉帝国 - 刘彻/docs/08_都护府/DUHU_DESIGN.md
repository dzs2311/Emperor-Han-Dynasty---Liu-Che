# 都护府 · 城邦经营设计

> 状态：**已实装**（基础）；威望联动、UA 增强为**设计待实施**
> 相关文件：`UI/HanDuhuPanel.lua`、`UI/HanDuhuData.lua`、`SQL/`（BUILDING_DUHU）
> 延伸阅读：`04_SP适配/SPV11_威望与城邦UA增强_设计.md`

---

## 一、都护府是什么

`BUILDING_DUHU` —— **手动建造**的独特建筑（Cost 25，`TECH_ANIMAL_HUSBANDRY`），
**不是**自动赠送（早期注释里写的 `Trait_FreeBuilding` 是错的，已更正）。

语义：大汉在西域设都护，**管得着附近的城邦**。

---

## 二、管辖判定

`HanDuhuData.GetDuhuCities` 的核心：某城"附近有城邦"即视为有都护价值，
但**不检测该城是否真的建了 `BUILDING_DUHU`**。

因此数据层额外给出 `hasDuhu` 标志，供界面区分：

| 字段 | 含义 |
|---|---|
| `nearbyCityStates` | 该城 8 格内的城邦（不分敌我） |
| `hasDuhu` | 该城是否真的建有都护府 |
| `allied` | 其中已是同盟的数量 |

界面必须用 `hasDuhu` 判断是否显示"已设都护"，否则会把没建建筑的城也标成都护。

---

## 三、范围的现实问题

`baseRange = 8` 是按"标准城邦密度"定的。

SP 允许 22–63 个城邦：
- 22 城邦：范围 8 可能一个都罩不到
- 63 城邦：单位面积城邦密度大幅上升，8 格内可能出现远超预期的数量

**待实测**：两种设置下各开一局，打印「单城 8 格内同盟城邦数」，用数据定上限。

---

## 四、与 SP 威望系统的关系（设计，未实装）

SP 的威望（`DiplomaticPrestige`）本质是**同盟城邦数量上限**：

```cpp
GetDiplomaticPrestige() = 当前时代 + 额外威望 + ⌊城市数 × 城邦UA每城加成 / 100⌋
GetDiplomaticOverextensionCount() = 同盟数 - 免额数 - 威望
```

`Overextension > 0` 即触发惩罚。

### 都护府该不该给威望

**风险：正循环**

```
建都护府 → 威望+1 → 同盟上限+1 → 能多认领一个城邦
        → 都护府收益增加 → 更想建都护府
```

而 SP 的城邦 UA 本身已提供 `DiplomaticPrestigePerCity`（每城 +0.1，30 城 = +3）。

### 当前建议

| 威望来源 | 建议 |
|---|---|
| 爵位政策（大夫 +1、列侯 +1） | ✅ 先做 —— 爵位稀缺（190 战功才到列侯），天然限速 |
| 秘府三馆各 +1 | ✅ 先做 —— 语义为"藏宝之家，声望所归" |
| 都护府 | ⏸ 暂缓，实测一局后再定 |

都护府若要做，**必须设上限**（如只有首都的都护府给威望，或用假政策在"都护府 ≥ N 座"时授予）。

---

## 五、都护府增强城邦 UA（设计，未实装）

### 硬约束

```
CvLua* 37 个文件里没有任何 CityStateUA 接口
CvCityStateUAClasses.h 无对外写入口
```

城邦 UA 的 1178 行 × 134 列效果全在 C++ 私有累加，**Lua 一行都碰不到**。

**结论：必须改 MPDLL 的 C++。**

### 依赖前提

`大汉帝国 - 刘彻.civ5proj` 的 `<ModDependencies>` 已显式声明：

| 依赖 | id | 版本 |
|---|---|---|
| `(1) CIV5MPDLL` | `a2969a0a-e4da-41cc-9e0b-19b29aa971d8` | ≥ 46 |
| `(2) Super Power v11` | `f9b9c8aa-b6d1-4188-9239-c1de2207ab7c` | 10 ~ 999 |

MPDLL 源码：`D:\Civ5Projects\SP\MPDLL`（`CvGameCoreDLL.vs2022.sln`，
核心 `CvGameCoreDLL_Expansion2\`）。

### 推荐实现：管辖加成

被大汉都护府管辖的城邦，其 UA 效果对大汉 **×1.5**。

数据通道三选一：

| 方案 | 做法 | 评价 |
|---|---|---|
| A 全局 Lua 表 | Lua 写、C++ 每帧读 | 性能与时序差 |
| **B ScriptData** ✅ | 复用现有 `HAN_DUHU_TERRITORY=` 段 | 最简，无需新增绑定 |
| C 新增 Player 字段 | 加 `SetHanDuhuMask` 绑定 | 最干净但要加绑定 |

加成落点：`CvCityStateUAClasses.cpp:999` 附近的累加函数。

### 必须做的兼容性工作

1. 新增默认关闭的 `MOD_HAN_DUHU_UA_BOOST` 开关
2. 新字段带默认值
3. `MOD_SERIALIZE_READ(新编号, kStream, m_iField, 默认值)` 三参数形式（旧档读默认）
4. 在 MPDLL 自己的 git 仓库单独提交，与汉 MOD 分开
5. 汉 MOD 的 `MinVersion` 跟着提

---

## 六、实施顺序

| 阶段 | 内容 | 风险 |
|---|---|---|
| 1 | 威望：爵位 + 秘府（纯 SQL） | 零 |
| 2 | 实测一局，看同盟上限 | — |
| 3 | 决定都护府给不给威望 | 低 |
| 4 | MPDLL 加 UA 增强 | **高**（共用 DLL） |
| 5 | 倍率调优（×1.5 / ×1.2） | 低 |
