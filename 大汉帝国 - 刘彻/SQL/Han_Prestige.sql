--==========================================================================================================================
-- 大汉帝国 · 威望（Diplomatic Prestige）适配
--
--   威望 = 同盟城邦的容量上限（CvPlayer.cpp:31546）
--     GetDiplomaticPrestige() = 当前游戏时代 + 额外威望 + ⌊城数 × CSUA每城%/100⌋
--     超出「同盟数 - 免额」即产生 Overextension：影响力衰减加快、红脸
--
--   本文件只加「额外威望」，全部用 UPDATE，可重复执行。
--
--   ⚠ 故意不给都护府挂威望：
--     C++ 按建筑数量累加（CvCity.cpp:7671），BUILDING_DUHU 每城一座，
--     爆铺 10 城 = +10 威望，会直接击穿平衡。
--     秘府三馆与编年政策都是「全局唯一」性质，不存在叠加问题。
--==========================================================================================================================

--==========================================================================================================================
-- 一、秘府三馆：各 +1（三馆集齐共 +3）
--   仅首都各有一座（MaxGlobalInstances=1），语义是「藏宝之家，声望所归」
--==========================================================================================================================
UPDATE Buildings SET DiplomaticPrestige = 1
WHERE Type IN ('BUILDING_HAN_MIFU', 'BUILDING_HAN_QILIN', 'BUILDING_HAN_SHANGFANG');

--==========================================================================================================================
-- 二、编年政策：全部 11 个各 +1（共 +11）
--   这些政策由 HanChroniclePolicies.lua 按功勋自动授予，玩家不可能早期拿全，
--   所以每级 +1 是「随编年推进逐步扩张盟友位」的自然节奏。
--     POLICY_HAN_CHRON_0   独尊儒术   常驻
--     POLICY_HAN_CHRON_1   马邑之谋   功勋  24
--     POLICY_HAN_CHRON_2   推恩令     功勋  42
--     POLICY_HAN_CHRON_3   盐铁官营   功勋  60
--     POLICY_HAN_CHRON_4   察举制     功勋  80
--     POLICY_HAN_CHRON_5   封禅       功勋 102
--     POLICY_HAN_CHRON_6   天马       功勋 120
--     POLICY_HAN_CHRON_7   苏武持节   功勋 140
--     POLICY_HAN_CHRON_8   都护府     功勋 160
--     POLICY_HAN_CHRON_9   巫蛊       功勋 180
--     POLICY_HAN_CHRON_10  轮台诏     功勋 208
--   合计：三馆 3 + 编年 11 = 额外 +14
--==========================================================================================================================
UPDATE Policies SET DiplomaticPrestige = 1
WHERE Type IN ('POLICY_HAN_CHRON_0',  'POLICY_HAN_CHRON_1',  'POLICY_HAN_CHRON_2',
               'POLICY_HAN_CHRON_3',  'POLICY_HAN_CHRON_4',  'POLICY_HAN_CHRON_5',
               'POLICY_HAN_CHRON_6',  'POLICY_HAN_CHRON_7',  'POLICY_HAN_CHRON_8',
               'POLICY_HAN_CHRON_9',  'POLICY_HAN_CHRON_10');
