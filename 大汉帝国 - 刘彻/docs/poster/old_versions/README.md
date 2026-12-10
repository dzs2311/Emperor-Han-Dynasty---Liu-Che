# 新旧对比素材来源（V8.3）

旧版基准 = **V8.3 发布版**，提交 `c8b2d74`（「V8.3 AddFile」，2026-09-20）

> 同内容的另一个提交 `e6461d4`（「V8.3」）四个素材 blob 哈希完全相同。

| 文件 | 仓库路径 | 尺寸 |
|---|---|---|
| leader_old.png | Art/Leaderscene/Han_Diplo.dds | 1600×900 |
| map_old.png    | Art/Maps/MapHan512.dds       | 360×412  |
| dom_old.png    | Art/Maps/Dom_Han.dds         | 1024×768 |
| atlas_old.png  | Art/Icons/Han_IconAtlas256.dds | 1024×1024（4×4） |
| icon_evolve.png | 单位/建筑/改良逐项演进（脚本生成，非游戏资源） | 1004×1067 |

## 图集布局差异（重要）

- V8.3：IconsPerRow=4，共 16 格，PortraitIndex 有效范围 0..15
- 当前：IconsPerRow=8，共 64 格

两版的 **PortraitIndex 完全一致**（脚本比对过），但 (row,col) 换算不同：

```
idx=4 → V8.3 (1,0) / 当前 (0,4)
```

因此取同一单位的图标时，必须按各自的 IconsPerRow 换算，不能共用裁切参数。

## idx ≥ 16 的图标在 V8.3 里并不存在

秘府三馆（20/21/22）、四学（16）、都护占位（17）、驿站（18）、堡垒（19）
都是 V8.3 之后新增的，图上标为「未推出」。

## 重新提取

```
git show c8b2d74:'大汉帝国 - 刘彻/Art/Leaderscene/Han_Diplo.dds' > leader_old.dds
```
