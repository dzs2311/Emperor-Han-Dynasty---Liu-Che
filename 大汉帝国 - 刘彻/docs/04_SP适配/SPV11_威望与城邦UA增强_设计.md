# SPV11 深度适配：威望系统 与 都护府·城邦 UA 增强

> 状态：**设计决策已定，尚未实施**
> 记录时间：2026-12-07
> 前置结论：**汉 MOD 明确依赖 CIV5MPDLL + Super Power DLL**（详见第 0 节）

---

## 第 0 节 · 依赖关系（修正既有认知）

### 0.1 依赖早已声明，不需要新增

`大汉帝国 - 刘彻.civ5proj` 里已有 `<ModDependencies>`：

```xml
<ModDependencies>
  <Association>
    <Type>Mod</Type>
    <Name>(1) CIV5MPDLL</Name>
    <Id>a2969a0a-e4da-41cc-9e0b-19b29aa971d8</Id>
    <MinVersion>46</MinVersion>
  </Association>
  <Association>
    <Id>f9b9c8aa-b6d1-4188-9239-c1de2207ab7c</Id>
    <MinVersion>10</MinVersion>
    <MaxVersion>999</MaxVersion>
  </Association>
</ModDependencies>
```

| 依赖 | id | 版本要求 |
|---|---|---|
| `(1) CIV5MPDLL` | `a2969a0a-e4da-41cc-9e0b-19b29aa971d8` | ≥ 46 |
| `(2) Super Power - Pillars of Sovereignty` | `f9b9c8aa-b6d1-4188-9239-c1de2207ab7c` | 10 ~ 999 |

**⚠️ 更正**：`SPV11_城邦与间谍适配评估.md` 第 5.1 节曾写「汉 MOD 没有声明任何 Mod 依赖，部分功能静默失效」，**那是错的** —— 我当时只搜了 `<Mod id=` 形式，而实际用的是 `<Association><Id>` 形式。该节已更正。

### 0.2 MPDLL 源码位置（更正路径）

| 项 | 实际路径 |
|---|---|
| MPDLL 仓库 | `D:\Civ5Projects\SP\MPDLL` |
| 解决方案 | `MPDLL\CvGameCoreDLL.vs2022.sln` |
| 核心代码 | `MPDLL\CvGameCoreDLL_Expansion2\` |
| Lua 绑定 | `MPDLL\CvGameCoreDLL_Expansion2\Lua\CvLua*.cpp`（37 个） |
| 构建脚本 | `E:\CIV5MOD\03_build\pipeline\scripts\build-dll.ps1` |

> `AGENTS.md` 里写的 `MPDLL\Project\CIV5MPDLL` 已过时，实际是 `MPDLL\CvGameCoreDLL_Expansion2`。

### 0.3 依赖带来的能力与约束

**能力**：可以修改 MPDLL 的 C++ 来给汉 MOD 定制机制，不受"Lua 只能读不能写"的限制。

**约束**：

1. MPDLL 是共享基础设施 —— 改动会同时影响所有加载 SP 的存档与模组
2. 任何改动都必须**向后兼容**：新增字段要带默认值，不能改变已有行为
3. 汉 MOD 的存档从此与 MPDLL 版本绑定（`MinVersion` 要跟着提）
4. 改动要单独提交到 MPDLL 自己的 git 仓库，与汉 MOD 的提交分开

---

## 第 1 节 · 威望系统（Diplomatic Prestige）

### 1.1 机制（C++ 实证）

`CvPlayer.cpp:31546`：

```cpp
int CvPlayer::GetDiplomaticPrestige() const
{
    int iResult = GetCurrentEra() + GetExtraDiplomaticPrestige();

    #if defined(MOD_SP_UNIQUE_CITYSTATE)
    CvPlayerCityStateUA* pUA = GetPlayerCityStateUA();
    if (pUA) {
        int iPerCity = pUA->GetDiplomaticPrestigePerCity();
        if (iPerCity > 0)
            iResult += (getNumCities() * iPerCity) / 100;
    }
    #endif

    return iResult;
}

int CvPlayer::GetDiplomaticOverextensionCount() const
{
    int iOver = (GetNumCityStateAllies() - GetPrestigeExemptAllyCount())
                - GetDiplomaticPrestige();
    return iOver > 0 ? iOver : 0;
}
```

**威望 = 当前时代 + 额外威望 + ⌊城市数 × 城邦UA每城加成 / 100⌋**

**威望的本质是「同盟城邦数量上限」**，超出后 `Overextension` 产生惩罚。

### 1.2 数值来源（全部可用 SQL 写）

| 来源 | 列 | DLL 读取位置 |
|---|---|---|
| 建筑 | `Buildings.DiplomaticPrestige` | `CvBuildingClasses.cpp:863` |
| 政策 | `Policies.DiplomaticPrestige` | `CvPolicyClasses.cpp:376` |
| 特性 | `Traits.DiplomaticPrestige` | `CvTraitClasses.cpp:1816` |
| 城邦 UA | `CityStateUAEffects.DiplomaticPrestigePerCity` | `CvCityStateUAClasses.cpp:174` |
| 世界议会 | `Resolutions.DiplomaticPrestige` | — |
| 宗教信条 | `ReligionTweak.xml` 里也有 | — |

**Lua 只有读接口**：`GetDiplomaticPrestige()` / `GetExtraDiplomaticPrestige()`，**没有写接口**。

### 1.3 大汉的三个接入点

#### ① 爵位政策（推荐，天然限速）

沿用现有的假政策机制（`POLICY_SP_HAN_HIST_EVENT2/3` 那套），给高阶爵位挂威望：

| 爵位 | 威望 |
|---|---|
| 大夫（军功爵 5 级） | +1 |
| 列侯（爵位 9/10/11 级） | +1 |

```sql
-- 示例：给现有假政策加威望列
UPDATE Policies SET DiplomaticPrestige = 1
WHERE Type = 'POLICY_SP_HAN_HIST_EVENT3';   -- 具体映射待定稿
```

**优点**：爵位是稀缺资源（要 190 战功才到列侯），不会让同盟上限失控。

#### ② 秘府三馆

```sql
UPDATE Buildings SET DiplomaticPrestige = 1
WHERE Type IN ('BUILDING_HAN_MIFU', 'BUILDING_HAN_QILIN', 'BUILDING_HAN_SHANGFANG');
```

**语义**：「藏宝之家，声望所归」。三馆全建 = +3。

#### ③ 都护府（需谨慎）

```sql
UPDATE Buildings SET DiplomaticPrestige = 1 WHERE Type = 'BUILDING_DUHU';
```

**风险**：形成正循环。

```
建都护府 → 威望+1 → 同盟上限+1 → 能多认领一个城邦
        → 都护府收益增加 → 更想建都护府
```

而且 SPV11 的城邦 UA 本身就能提供 `DiplomaticPrestigePerCity`（每城 +0.1）。

**建议**：如果给都护府威望，必须**设上限**。实现方式：
- 用建筑层级（如只有首都的都护府给威望）
- 或改用 Lua 判定的假政策（都护府 ≥ N 座时授予一个 +1 威望的假政策）

### 1.4 待定的数值问题

1. 当前 `GetCurrentEra()` 在游戏里是 0..7（远古~信息时代），所以基础威望 0~7
2. SPV11 的城邦 UA 每城 +0.1，30 城 = +3
3. 如果大汉再给 +5，同盟上限会到 15 左右 —— 需要对照 SPV11 的城邦数量设置（22~63 可选）评估

**结论**：威望来源先做 ① 爵位 + ② 秘府（合计最多 +5），都护府暂不给，观察一局再接。

---

## 第 2 节 · 都护府对城邦 UA 的增强

### 2.1 硬约束：Lua 完全碰不到城邦 UA

```
CvLua* 文件 37 个，含 CityState 的: 无
CvCityStateUAClasses.h 没有对外写入口（只有内部累加）
```

城邦 UA 的效果累加全在 C++：

```cpp
// CvCityStateUAClasses.cpp:999
m_iDiplomaticPrestigePerCity += pEffect->GetDiplomaticPrestigePerCity() * iChange;
```

1178 行 × 134 列的效果，全部走这套私有累加。

**因此「增强 UA」必须改 MPDLL 的 C++。** 既然依赖已确认，这条路可以走。

### 2.2 推荐实现：管辖加成

#### 设计目标

> 被大汉都护府管辖的城邦，其 UA 效果对大汉**增强 X%**。

#### 需要的数据通道

C++ 侧需要知道「哪些城邦被该玩家的都护府管辖」。两种方案：

**方案 A：全局 Lua 表（推荐）**

Lua 每回合把结果写入一个 C++ 可读的全局表：

```lua
-- HanDuhu 每回合计算后
LuaEvents / CustomMod 全局变量
```

C++ 侧通过 `gDLL->GetScriptSystem()` 读 —— 但这条路有性能与时机问题（每帧同步开销）。

**方案 B：写进玩家的 ScriptData（最简单）**

Lua 已经把都护府认领结果算出来了，写进玩家的 `HAN_DUHU_TERRITORY=` 段（一个位掩码或城邦 id 列表）。

C++ 在 `CvPlayerCityStateUA` 累加时读该玩家的 ScriptData，判断某城邦是否在列表里。

优点：无需新增 DLL↔Lua 的调用通道，复用现有存档段。
缺点：每回合读字符串解析，有一定开销（可用缓存缓解）。

**方案 C：MPDLL 新增一个 Player 字段**

```cpp
int m_iHanDuhuCityStateMask;   // 位掩码，Lua 通过新暴露的 Set 接口写入
```

需要新增 Lua 绑定（`SetHanDuhuCityStateMask`），但这是最干净的。

#### 加成落点

在 `CvPlayerCityStateUA` 的累加函数里（`CvCityStateUAClasses.cpp:999` 附近）：

```cpp
int iBoost = 100;   // 默认 100%
if (MOD_HAN_DUHU_UA_BOOST && IsDuhuGoverned(playerID, iCityState))
    iBoost = 150;   // 管辖城邦 UA 效果 ×1.5

m_iDiplomaticPrestigePerCity += pEffect->GetDiplomaticPrestigePerCity() * iChange * iBoost / 100;
```

**注意**：这是 132 列效果中的**一列**。真正要全覆盖，得在累加循环里统一处理 —— 即找到 `ApplyCityStateUA` 之类的中枢函数，在那里一次性乘系数。

### 2.3 必须做的兼容性工作

1. **新增 `MOD_HAN_DUHU_UA_BOOST` 开关**（默认关闭），不启用时行为与现在完全一致
2. **新增字段带默认值**（`m_iBoosts` 之类的缓存初始化为 100）
3. **存档兼容**：`MOD_SERIALIZE_READ(新编号, kStream, m_iField, 默认值)` 的三参数形式
4. **在 MPDLL 的 git 仓库单独提交**，与汉 MOD 的提交分开
5. 汉 MOD 的 `MinVersion` 跟着提

### 2.4 备选：不做 DLL，改做等价补偿

如果暂时不想动 DLL，可以退而求其次：

> 都护府管辖的城邦，大汉额外获得其**原版五类特性**对应的产出

`GetMinorCivTrait` 可读（海洋/商业/文化/军事/宗教），按类给产出。

**缺点**：和 CSUA 的 132 列效果完全无法对应，玩家看不出与 UA 的关系。**不推荐**。

---

## 第 3 节 · 建议的实施顺序

| 阶段 | 内容 | 依赖 |
|---|---|---|
| **1** | 威望：爵位 + 秘府三馆（纯 SQL） | 无 |
| **2** | 实测一局，看同盟上限是否合理 | 阶段 1 |
| **3** | 威望：决定是否给都护府 | 阶段 2 的数据 |
| **4** | 都护府 UA 增强：MPDLL 加开关 + 城邦遮蔽判定 | 阶段 1~3 稳定后 |
| **5** | UA 增强的数值调优（×1.5 还是 ×1.2） | 阶段 4 |

**理由**：阶段 1 零风险、纯 SQL、立刻能测；阶段 4 要改共用 DLL，必须等其他部分稳定后再动。

---

## 附：本次核对用到的取证

| 结论 | 取证 |
|---|---|
| 依赖已声明 | 解析 `.civ5proj` 的 `<ModDependencies>` |
| 威望公式 | 读 `CvPlayer.cpp:31546-31588` |
| 威望来源三列 | `CvBuildingClasses.cpp:863` / `CvPolicyClasses.cpp:376` / `CvTraitClasses.cpp:1816` |
| Lua 无威望写接口 | 扫 `CvLua*.cpp` 只有 `GetDiplomaticPrestige` / `GetExtraDiplomaticPrestige` |
| Lua 无城邦 UA 接口 | 37 个 `CvLua*.cpp` 里无一含 `CityStateUA` |
| 城邦 UA 无写入口 | 扫 `CvCityStateUAClasses.h` 的 public 方法，只有 Get |
| MPDLL 源码位置 | 列 `D:\Civ5Projects\SP\MPDLL`，找到 `.vs2022.sln` |
