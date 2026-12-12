--==================================================================================================
-- 大汉编年 · 纪年政策
--   11 张「假政策」：不出现在政策树里，不进文化成本结算，仅作纪年奖励的载体
--   启用/撤销：p:SetHasPolicy(id, true/false, true)   ← 第三个参数 true 保证不涨阈值
--   图标：HAN_POLICY_ATLAS（256/64 两档，4×3，格序行优先）
--==================================================================================================

--==================================================================================================
-- 图标图集
--==================================================================================================
INSERT INTO IconTextureAtlases
			(Atlas, 					IconSize, 	Filename, 					IconsPerRow, 	IconsPerColumn)
VALUES		('HAN_POLICY_ATLAS', 		256, 		'HanPolicyAtlas256.dds', 	4, 				3),
			('HAN_POLICY_ATLAS', 		64, 		'HanPolicyAtlas64.dds', 	4, 				3),
			('HAN_POLICY_ATLAS', 		48, 		'HanPolicyAtlas48.dds', 	4, 				3),
			('HAN_POLICY_ATLAS', 		20, 		'HanPolicyAtlas20.dds', 	4, 				3),
			('HAN_POLICY_ATLAS', 		40, 		'HanPolicyAtlas40.dds', 	4, 				3);

--==================================================================================================
-- 政策本体
--   PolicyBranchType 留 NULL —— 不进任何政策树
--   CultureCost = 0 —— 文化买不到
--==================================================================================================
INSERT INTO Policies
			(Type, 							Description, 								Help, 									PolicyBranchType, 	CultureCost, 	IconAtlas, 				PortraitIndex)
VALUES		('POLICY_HAN_CHRON_0', 			'TXT_KEY_HAN_CHRON_POLICY_0', 				'TXT_KEY_HAN_CHRON_EFF_0', 				NULL, 				0, 				'HAN_POLICY_ATLAS', 	0),
			('POLICY_HAN_CHRON_1', 			'TXT_KEY_HAN_CHRON_POLICY_1', 				'TXT_KEY_HAN_CHRON_EFF_1', 				NULL, 				0, 				'HAN_POLICY_ATLAS', 	1),
			('POLICY_HAN_CHRON_2', 			'TXT_KEY_HAN_CHRON_POLICY_2', 				'TXT_KEY_HAN_CHRON_EFF_2', 				NULL, 				0, 				'HAN_POLICY_ATLAS', 	2),
			('POLICY_HAN_CHRON_3', 			'TXT_KEY_HAN_CHRON_POLICY_3', 				'TXT_KEY_HAN_CHRON_EFF_3', 				NULL, 				0, 				'HAN_POLICY_ATLAS', 	3),
			('POLICY_HAN_CHRON_4', 			'TXT_KEY_HAN_CHRON_POLICY_4', 				'TXT_KEY_HAN_CHRON_EFF_4', 				NULL, 				0, 				'HAN_POLICY_ATLAS', 	4),
			('POLICY_HAN_CHRON_5', 			'TXT_KEY_HAN_CHRON_POLICY_5', 				'TXT_KEY_HAN_CHRON_EFF_5', 				NULL, 				0, 				'HAN_POLICY_ATLAS', 	5),
			('POLICY_HAN_CHRON_6', 			'TXT_KEY_HAN_CHRON_POLICY_6', 				'TXT_KEY_HAN_CHRON_EFF_6', 				NULL, 				0, 				'HAN_POLICY_ATLAS', 	6),
			('POLICY_HAN_CHRON_7', 			'TXT_KEY_HAN_CHRON_POLICY_7', 				'TXT_KEY_HAN_CHRON_EFF_7', 				NULL, 				0, 				'HAN_POLICY_ATLAS', 	7),
			('POLICY_HAN_CHRON_8', 			'TXT_KEY_HAN_CHRON_POLICY_8', 				'TXT_KEY_HAN_CHRON_EFF_8', 				NULL, 				0, 				'HAN_POLICY_ATLAS', 	8),
			('POLICY_HAN_CHRON_9', 			'TXT_KEY_HAN_CHRON_POLICY_9', 				'TXT_KEY_HAN_CHRON_EFF_9', 				NULL, 				0, 				'HAN_POLICY_ATLAS', 	9),
			('POLICY_HAN_CHRON_10', 		'TXT_KEY_HAN_CHRON_POLICY_10', 				'TXT_KEY_HAN_CHRON_EFF_10', 			NULL, 				0, 				'HAN_POLICY_ATLAS', 	10);

--==================================================================================================
-- 政策效果
--   依据 docs/NUMERIC_SPEC.md 第七节
--==================================================================================================

-- 建元 · 独尊儒术：每座神庙 +1 文化；太学 +2 文化
INSERT INTO Policy_BuildingClassYieldChanges
			(PolicyType, 					BuildingClassType, 				YieldType, 			YieldChange)
VALUES		('POLICY_HAN_CHRON_0', 			'BUILDINGCLASS_LIBRARY', 		'YIELD_CULTURE', 	1),
			('POLICY_HAN_CHRON_0', 			'BUILDINGCLASS_UNIVERSITY', 	'YIELD_CULTURE', 	1),
			('POLICY_HAN_CHRON_0', 			'BUILDINGCLASS_NATIONAL_LIBRARY', 'YIELD_CULTURE', 	1);

-- 元光 · 马邑之谋：骑乘单位战斗 +15%
--   Civ5 没有 Policy_UnitCombatMods 表；正确链路是「政策授予晋升 → 晋升改战力」。
INSERT INTO UnitPromotions
			(Type, 								Description, 						Help, 						CannotBeChosen)
VALUES		('PROMOTION_HAN_CHRON_MAYI', 		'TXT_KEY_HAN_CHRON_POLICY_1', 	'TXT_KEY_HAN_CHRON_EFF_1', 	1);

INSERT INTO UnitPromotions_UnitCombatMods
			(PromotionType, 					UnitCombatType, 				Modifier)
VALUES		('PROMOTION_HAN_CHRON_MAYI', 		'UNITCOMBAT_MOUNTED', 			25);

-- 晋升合法性按单位战斗类型限定；撤销时 Lua 会同步移除这张专属晋升。
INSERT INTO UnitPromotions_UnitCombats
			(PromotionType, 					UnitCombatType)
VALUES		('PROMOTION_HAN_CHRON_MAYI', 		'UNITCOMBAT_MOUNTED');

-- 不用 Policy_FreePromotionUnitCombats：该表在本 MPDLL 没有有效消费链。
INSERT INTO Policy_FreePromotions
			(PolicyType, 					PromotionType)
VALUES		('POLICY_HAN_CHRON_1', 			'PROMOTION_HAN_CHRON_MAYI');

-- 元朔 · 推恩令：每座城市 +1 快乐
UPDATE Policies SET ExtraHappinessPerCity = 1, CulturePerCity = 1
WHERE Type = 'POLICY_HAN_CHRON_2';

-- 元狩 · 盐铁官营：+20% 金币；矿场 +1 金
--   GoldMod 不是 Policies 的列；全局百分比用 Policy_YieldModifiers。
INSERT INTO Policy_YieldModifiers
			(PolicyType, 					YieldType, 			Yield)
VALUES		('POLICY_HAN_CHRON_3', 			'YIELD_GOLD', 		20);
INSERT INTO Policy_ImprovementYieldChanges
			(PolicyType, 					ImprovementType, 				YieldType, 			Yield)
VALUES		('POLICY_HAN_CHRON_3', 			'IMPROVEMENT_MINE', 			'YIELD_GOLD', 		2);

-- MPDLL 自定义表在主缓存库中可能尚未建立；按官方 DDL 幂等创建，避免 INSERT 中断。
CREATE TABLE IF NOT EXISTS Policy_GreatPersonPoints (
	PolicyType text references Policies(Type),
	SpecialistType text references Specialists(Type),
	Points integer default 0
);

-- 元鼎 · 察举制：伟人点 +25%；每城 +1 大科学家点
UPDATE Policies SET GreatPeopleRateModifier = 25 WHERE Type = 'POLICY_HAN_CHRON_4';
INSERT INTO Policy_GreatPersonPoints
			(PolicyType, 					SpecialistType, 			Points)
VALUES		('POLICY_HAN_CHRON_4', 			'SPECIALIST_SCIENTIST', 	2);

-- 元封 · 封禅泰山：全国 +2 信仰、+1 快乐
--   信仰没有全局直接列，每回合由 HanChroniclePolicies.ApplyTurnEffects 发放。
UPDATE Policies SET ExtraHappiness = 2 WHERE Type = 'POLICY_HAN_CHRON_5';
INSERT INTO Policy_BuildingClassYieldChanges
			(PolicyType, 					BuildingClassType, 				YieldType, 			YieldChange)
VALUES		('POLICY_HAN_CHRON_5', 			'BUILDINGCLASS_TEMPLE', 		'YIELD_FAITH', 		1);

-- 太初 · 天马西来：骑乘单位新建 +15 经验
INSERT INTO Policy_UnitCombatFreeExperiences
			(PolicyType, 					UnitCombatType, 				FreeExperience)
VALUES		('POLICY_HAN_CHRON_6', 			'UNITCOMBAT_MOUNTED', 			15);

-- 天马附加：骑乘单位 +1 移动（独立晋升，撤销政策时随 Policy_FreePromotions 一并移除）
INSERT INTO UnitPromotions
			(Type, 								Description, 						Help, 						CannotBeChosen, MovesChange)
VALUES		('PROMOTION_HAN_CHRON_TIANMA', 		'TXT_KEY_HAN_CHRON_POLICY_6', 	'TXT_KEY_HAN_CHRON_EFF_6', 	1, 			   1);
INSERT INTO UnitPromotions_UnitCombats
			(PromotionType, 					UnitCombatType)
VALUES		('PROMOTION_HAN_CHRON_TIANMA', 		'UNITCOMBAT_MOUNTED');
INSERT INTO Policy_FreePromotions
			(PolicyType, 					PromotionType)
VALUES		('POLICY_HAN_CHRON_6', 			'PROMOTION_HAN_CHRON_TIANMA');

-- 天汉 · 苏武持节：所有同盟城邦影响力 +2/回合；同盟城邦提供科研
UPDATE Policies SET MinorScienceAllies = 1 WHERE Type = 'POLICY_HAN_CHRON_7';
--   不使用 ProtectedMinorPerTurnInfluence：它只作用于有商路连接的城邦，且单位为百分之一。
--   每回合由 HanChroniclePolicies.ApplyTurnEffects 遍历同盟城邦发放。

-- 太始 · 西域都护：边境扩张成本 -25%
UPDATE Policies SET PlotCultureCostModifier = -40 WHERE Type = 'POLICY_HAN_CHRON_8';

-- 征和 · 巫蛊之祸：反间谍强度 +100%
--   真实政策列 CatchSpiesModifier；Lua 没有间谍等级接口，不在本版承诺该效果。
UPDATE Policies SET CatchSpiesModifier = 100 WHERE Type = 'POLICY_HAN_CHRON_9';
INSERT INTO Policy_YieldModifiers
			(PolicyType, 					YieldType, 			Yield)
VALUES		('POLICY_HAN_CHRON_9', 			'YIELD_SCIENCE', 	10);

-- 后元 · 轮台诏：+20% 食物、+1 快乐
--   CityGrowthMod 是「增长速度」不是食物产出；食物百分比同样走 Policy_YieldModifiers。
INSERT INTO Policy_YieldModifiers
			(PolicyType, 					YieldType, 			Yield)
VALUES		('POLICY_HAN_CHRON_10', 		'YIELD_FOOD', 		20);
UPDATE Policies SET ExtraHappiness = 2 WHERE Type = 'POLICY_HAN_CHRON_10';
