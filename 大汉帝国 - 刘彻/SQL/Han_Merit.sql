--=========================================================================================================================
-- 大汉爵位 · 23 条晋升（军功爵 12 + 武功爵 11）
-- 数值依据：E:\CIV5MOD\10_modprojects\han_assets\docs\NUMERIC_SPEC.md
-- 图标：Han_Merit_atlas，格 0–11 军功、12–22 武功（8×8，五档）
-- 权限：全部 CannotBeChosen=1，由 UI/Lua 授予；ShowInUnitPanel=0，避免单位面板堆满图标；例外：MIL_12（列侯）设为 1，它是爵位顶点
--=========================================================================================================================

INSERT OR REPLACE INTO UnitPromotions
	(Type, Description, Help, Sound, CannotBeChosen, LostWithUpgrade, IconAtlas, PortraitIndex, ShowInUnitPanel, ShowInTooltip)
VALUES
	('PROMOTION_HAN_MIL_1',  'TXT_KEY_PROMOTION_HAN_MIL_1',  'TXT_KEY_PROMOTION_HAN_MIL_1_HELP',  'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 0,  0, 0),
	('PROMOTION_HAN_MIL_2',  'TXT_KEY_PROMOTION_HAN_MIL_2',  'TXT_KEY_PROMOTION_HAN_MIL_2_HELP',  'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 1,  0, 0),
	('PROMOTION_HAN_MIL_3',  'TXT_KEY_PROMOTION_HAN_MIL_3',  'TXT_KEY_PROMOTION_HAN_MIL_3_HELP',  'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 2,  0, 0),
	('PROMOTION_HAN_MIL_4',  'TXT_KEY_PROMOTION_HAN_MIL_4',  'TXT_KEY_PROMOTION_HAN_MIL_4_HELP',  'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 3,  0, 0),
	('PROMOTION_HAN_MIL_5',  'TXT_KEY_PROMOTION_HAN_MIL_5',  'TXT_KEY_PROMOTION_HAN_MIL_5_HELP',  'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 4,  0, 0),
	('PROMOTION_HAN_MIL_6',  'TXT_KEY_PROMOTION_HAN_MIL_6',  'TXT_KEY_PROMOTION_HAN_MIL_6_HELP',  'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 5,  0, 0),
	('PROMOTION_HAN_MIL_7',  'TXT_KEY_PROMOTION_HAN_MIL_7',  'TXT_KEY_PROMOTION_HAN_MIL_7_HELP',  'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 6,  0, 0),
	('PROMOTION_HAN_MIL_8',  'TXT_KEY_PROMOTION_HAN_MIL_8',  'TXT_KEY_PROMOTION_HAN_MIL_8_HELP',  'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 7,  0, 0),
	('PROMOTION_HAN_MIL_9',  'TXT_KEY_PROMOTION_HAN_MIL_9',  'TXT_KEY_PROMOTION_HAN_MIL_9_HELP',  'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 8,  0, 0),
	('PROMOTION_HAN_MIL_10', 'TXT_KEY_PROMOTION_HAN_MIL_10', 'TXT_KEY_PROMOTION_HAN_MIL_10_HELP', 'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 9,  0, 0),
	('PROMOTION_HAN_MIL_11', 'TXT_KEY_PROMOTION_HAN_MIL_11', 'TXT_KEY_PROMOTION_HAN_MIL_11_HELP', 'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 10, 0, 0),
	('PROMOTION_HAN_MIL_12', 'TXT_KEY_PROMOTION_HAN_MIL_12', 'TXT_KEY_PROMOTION_HAN_MIL_12_HELP', 'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 11, 1, 1),
	('PROMOTION_HAN_WU_1',   'TXT_KEY_PROMOTION_HAN_WU_1',   'TXT_KEY_PROMOTION_HAN_WU_1_HELP',   'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 12, 0, 0),
	('PROMOTION_HAN_WU_2',   'TXT_KEY_PROMOTION_HAN_WU_2',   'TXT_KEY_PROMOTION_HAN_WU_2_HELP',   'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 13, 0, 0),
	('PROMOTION_HAN_WU_3',   'TXT_KEY_PROMOTION_HAN_WU_3',   'TXT_KEY_PROMOTION_HAN_WU_3_HELP',   'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 14, 0, 0),
	('PROMOTION_HAN_WU_4',   'TXT_KEY_PROMOTION_HAN_WU_4',   'TXT_KEY_PROMOTION_HAN_WU_4_HELP',   'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 15, 0, 0),
	('PROMOTION_HAN_WU_5',   'TXT_KEY_PROMOTION_HAN_WU_5',   'TXT_KEY_PROMOTION_HAN_WU_5_HELP',   'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 16, 0, 0),
	('PROMOTION_HAN_WU_6',   'TXT_KEY_PROMOTION_HAN_WU_6',   'TXT_KEY_PROMOTION_HAN_WU_6_HELP',   'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 17, 0, 0),
	('PROMOTION_HAN_WU_7',   'TXT_KEY_PROMOTION_HAN_WU_7',   'TXT_KEY_PROMOTION_HAN_WU_7_HELP',   'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 18, 0, 0),
	('PROMOTION_HAN_WU_8',   'TXT_KEY_PROMOTION_HAN_WU_8',   'TXT_KEY_PROMOTION_HAN_WU_8_HELP',   'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 19, 0, 0),
	('PROMOTION_HAN_WU_9',   'TXT_KEY_PROMOTION_HAN_WU_9',   'TXT_KEY_PROMOTION_HAN_WU_9_HELP',   'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 20, 0, 0),
	('PROMOTION_HAN_WU_10',  'TXT_KEY_PROMOTION_HAN_WU_10',  'TXT_KEY_PROMOTION_HAN_WU_10_HELP',  'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 21, 0, 0),
	('PROMOTION_HAN_WU_11',  'TXT_KEY_PROMOTION_HAN_WU_11',  'TXT_KEY_PROMOTION_HAN_WU_11_HELP',  'AS2D_IF_LEVELUP', 1, 0, 'Han_Merit_atlas', 22, 0, 0);

-- 军功爵 1–12（定稿）
UPDATE UnitPromotions SET CanCrossMountains = 1, RoughAttack = 15 WHERE Type = 'PROMOTION_HAN_MIL_1';
UPDATE UnitPromotions SET RoughDefense = 15, IgnoreTerrainCost = 1 WHERE Type = 'PROMOTION_HAN_MIL_2';
UPDATE UnitPromotions SET River = 1, RoughAttack = 15 WHERE Type = 'PROMOTION_HAN_MIL_3';
UPDATE UnitPromotions SET MaxHitPointsChange = 50, RoughAttack = 15 WHERE Type = 'PROMOTION_HAN_MIL_4';
UPDATE UnitPromotions SET MeleeAttackModifier = 25 WHERE Type = 'PROMOTION_HAN_MIL_5';
UPDATE UnitPromotions SET MeleeAttackModifier = 20, AttackFullyHealedMod = 25 WHERE Type = 'PROMOTION_HAN_MIL_6';
UPDATE UnitPromotions SET AttackBelowEqual50HealthMod = 30, HPHealedIfDestroyEnemyGlobal = 20, AlwaysHeal = 1 WHERE Type = 'PROMOTION_HAN_MIL_7';
UPDATE UnitPromotions SET SplashDamagePercent = 40, SplashDamageRadius = 1, SplashDamagePlotUnitLimit = 1, MeleeAttackModifier = 15 WHERE Type = 'PROMOTION_HAN_MIL_8';
UPDATE UnitPromotions SET MovesChange = 2, SplashDamagePercent = 30, SplashDamageRadius = 1, SplashDamagePlotUnitLimit = 1, MeleeAttackModifier = 15, CanMoveAfterAttacking = 1 WHERE Type = 'PROMOTION_HAN_MIL_9';
UPDATE UnitPromotions SET MaxHitPointsChange = 80, HPHealedIfDestroyEnemyGlobal = 30, AdjacentTileHealChange = 20, HealOutsideFriendly = 1 WHERE Type = 'PROMOTION_HAN_MIL_10';
UPDATE UnitPromotions SET MovesChange = 3, IgnoreDamageChance = 15, MeleeAttackModifier = 15, SplashDamagePercent = 30, SplashDamageRadius = 1, SplashDamagePlotUnitLimit = 1, ExtraAttacks = 1 WHERE Type = 'PROMOTION_HAN_MIL_11';

-- 武功爵 1–11（定稿）
UPDATE UnitPromotions SET DefenseMod = 10 WHERE Type = 'PROMOTION_HAN_WU_1';
UPDATE UnitPromotions SET MovesChange = 1, VisibilityChange = 1 WHERE Type = 'PROMOTION_HAN_WU_2';
UPDATE UnitPromotions SET DefenseMod = 10, RangedDefenseMod = 15 WHERE Type = 'PROMOTION_HAN_WU_3';
UPDATE UnitPromotions SET MaxHitPointsChange = 30 WHERE Type = 'PROMOTION_HAN_WU_4';
UPDATE UnitPromotions SET AoEWhileFortified = 10 WHERE Type = 'PROMOTION_HAN_WU_5';
UPDATE UnitPromotions SET HPHealedIfDestroyEnemyGlobal = 10 WHERE Type = 'PROMOTION_HAN_WU_6';
UPDATE UnitPromotions SET MaxHitPointsChange = 40 WHERE Type = 'PROMOTION_HAN_WU_7';
UPDATE UnitPromotions SET IgnoreDamageChance = 10 WHERE Type = 'PROMOTION_HAN_WU_8';
UPDATE UnitPromotions SET IgnoreDamageChance = 10 WHERE Type = 'PROMOTION_HAN_WU_9';
UPDATE UnitPromotions SET SplashDamageImmune = 1, CollateralDamageImmune = 1, MaxHitPointsChange = 60 WHERE Type = 'PROMOTION_HAN_WU_10';
UPDATE UnitPromotions SET DefenseInflictDamageChange = -5, DefenseMod = 20, MeleeAttackModifier = 10 WHERE Type = 'PROMOTION_HAN_WU_11';

-- 图标图集：8×8，五档

--============================================================================================================
-- 额外维护费：只给 9~12 级（满级 +4）
--
--   ⚠ MaintenanceCost 不是「每回合金币」，而是**维护费权重**：
--     CvUnit.cpp:26943  授予晋升时累加进 player 的 m_iExtraUnitCost
--     CvTreasury.cpp    iSupport = 基础维护费 + extra×100
--                       dFinalCost = pow((1+8t) × iSupport/100, 1 + t/7)
--     即：先乘 (1..9)，再指数放大 (1..1.143)。
--   原版单位基础维护 0.5 金，所以「权重 1」≈ 两个单位的维护量；
--   后期 6 单位军队里，权重 +4 约等于每回合 +70 金。
--
--   因此只给高位爵（右庶长起）加代价，士~大夫段保持免费。
--============================================================================================================
UPDATE UnitPromotions SET MaintenanceCost = 1
WHERE Type IN (
    'PROMOTION_HAN_MIL_9',
    'PROMOTION_HAN_MIL_10',
    'PROMOTION_HAN_MIL_11',
    'PROMOTION_HAN_MIL_12',
    'PROMOTION_HAN_WU_9',
    'PROMOTION_HAN_WU_10',
    'PROMOTION_HAN_WU_11'
);


--============================================================================================================
-- 武功爵 · 杀敌赚点数（阶段二）
--
--   表由 MPDLL 的 UnifiedYields.xml 建立（选项 API_UNIFIED_YIELDS_XML = 1 已开），
--   结构：PromotionType, YieldType, Yield
--   生效链：CvUnit.cpp:27077 装配 → CvPlayer.cpp:12500 击杀结算
--           iValue += pAttackingUnit->getYieldFromKills(eYield)
--   即：带该晋升的单位每击杀一个敌军，玩家获得对应产出。
--============================================================================================================
INSERT OR REPLACE INTO UnitPromotions_YieldFromKills
	(PromotionType,					YieldType,			Yield)
VALUES
	('PROMOTION_HAN_WU_5',			'YIELD_CULTURE',	60),	-- 官首：战功传颂
	('PROMOTION_HAN_WU_6',			'YIELD_SCIENCE',	60),	-- 秉铎：缴获技术
	('PROMOTION_HAN_WU_7',			'YIELD_GOLD',		100);	-- 千夫：战利品

INSERT OR REPLACE INTO IconTextureAtlases (Atlas, IconSize, Filename, IconsPerRow, IconsPerColumn)
VALUES
	('Han_Merit_atlas', 256, 'Han_Merit_256.dds', 8, 8),
	('Han_Merit_atlas', 160, 'Han_Merit_160.dds', 8, 8),
	('Han_Merit_atlas', 128, 'Han_Merit_128.dds', 8, 8),
	('Han_Merit_atlas', 96,  'Han_Merit_96.dds',  8, 8),
	('Han_Merit_atlas', 80,  'Han_Merit_80.dds',  8, 8),
	('Han_Merit_atlas', 52,  'Han_Merit_52.dds',  8, 8),
	('Han_Merit_atlas', 64,  'Han_Merit_64.dds',  8, 8),
	('Han_Merit_atlas', 45,  'Han_Merit_45.dds',  8, 8),
	('Han_Merit_atlas', 32,  'Han_Merit_32.dds',  8, 8),
	('Han_Merit_atlas', 16,  'Han_Merit_16.dds',  8, 8);

-- 无爵（斗笠 + 布卷，主题 A）
INSERT INTO IconTextureAtlases (Atlas, IconSize, Filename, IconsPerRow, IconsPerColumn) VALUES
('HAN_MERIT_NONE', 256, 'Han_MeritNone256.dds', 1, 1),
('HAN_MERIT_NONE', 128, 'Han_MeritNone128.dds', 1, 1),
('HAN_MERIT_NONE',  52, 'Han_MeritNone52.dds',  1, 1),
('HAN_MERIT_NONE',  64, 'Han_MeritNone64.dds',  1, 1),
('HAN_MERIT_NONE',  45, 'Han_MeritNone45.dds',  1, 1),
('HAN_MERIT_NONE',  32, 'Han_MeritNone32.dds',  1, 1),
('HAN_MERIT_NONE',  16, 'Han_MeritNone16.dds',  1, 1);

--==========================================================================================================================
-- 列侯 · 单位旗帜徽章
--
-- 依赖 Super Power 模组（它在我们的 mod 之前加载）：
--   SP 的 Gameplay\SQL\GeneralTweaks.sql 执行
--     ALTER TABLE UnitPromotions ADD COLUMN ShowInFlag INTEGER DEFAULT -1;
--   SP 的 UI\InGame\UnitFlagManager 在旗帜上画 13 个 Promotion 徽章，
--   查询条件 WHERE ShowInFlag > -1，按该列升序取前 13 个。
-- 我们只写这一个值：-1 = 不显示；0 = 显示且排最前。
-- 图标：Han_Merit_atlas 的 16 档（Han_Merit_16.dds 已注册），列侯 PortraitIndex = 11。
--==========================================================================================================================
UPDATE UnitPromotions SET ShowInFlag = 0, MaxHitPointsChange = 150, AttackInflictDamageChange = 5, DefenseInflictDamageChange = -5 WHERE Type = 'PROMOTION_HAN_MIL_12';

--==============================================================================
-- 晋升 FontIcon：让单位 tooltip 里显示晋升图标（不是乱码字形）
--   字体 FontIcons_Han 的 ch 18..40 已画入这 23 个晋升的图标
--==============================================================================
INSERT OR REPLACE INTO IconFontMapping
			(IconName,					IconFontTexture,				IconMapping)
VALUES		
			('ICON_PROMOTION_HAN_MERIT_01',	'ICON_FONT_TEXTURE_HAN_PROMO',	18),
			('ICON_PROMOTION_HAN_MERIT_02',	'ICON_FONT_TEXTURE_HAN_PROMO',	19),
			('ICON_PROMOTION_HAN_MERIT_03',	'ICON_FONT_TEXTURE_HAN_PROMO',	20),
			('ICON_PROMOTION_HAN_MERIT_04',	'ICON_FONT_TEXTURE_HAN_PROMO',	21),
			('ICON_PROMOTION_HAN_MERIT_05',	'ICON_FONT_TEXTURE_HAN_PROMO',	22),
			('ICON_PROMOTION_HAN_MERIT_06',	'ICON_FONT_TEXTURE_HAN_PROMO',	23),
			('ICON_PROMOTION_HAN_MERIT_07',	'ICON_FONT_TEXTURE_HAN_PROMO',	24),
			('ICON_PROMOTION_HAN_MERIT_08',	'ICON_FONT_TEXTURE_HAN_PROMO',	25),
			('ICON_PROMOTION_HAN_MERIT_09',	'ICON_FONT_TEXTURE_HAN_PROMO',	26),
			('ICON_PROMOTION_HAN_MERIT_10',	'ICON_FONT_TEXTURE_HAN_PROMO',	27),
			('ICON_PROMOTION_HAN_MERIT_11',	'ICON_FONT_TEXTURE_HAN_PROMO',	28),
			('ICON_PROMOTION_HAN_MERIT_12',	'ICON_FONT_TEXTURE_HAN_PROMO',	29),
			('ICON_PROMOTION_HAN_MERIT_13',	'ICON_FONT_TEXTURE_HAN_PROMO',	30),
			('ICON_PROMOTION_HAN_MERIT_14',	'ICON_FONT_TEXTURE_HAN_PROMO',	31),
			('ICON_PROMOTION_HAN_MERIT_15',	'ICON_FONT_TEXTURE_HAN_PROMO',	32),
			('ICON_PROMOTION_HAN_MERIT_16',	'ICON_FONT_TEXTURE_HAN_PROMO',	33),
			('ICON_PROMOTION_HAN_MERIT_17',	'ICON_FONT_TEXTURE_HAN_PROMO',	34),
			('ICON_PROMOTION_HAN_MERIT_18',	'ICON_FONT_TEXTURE_HAN_PROMO',	35),
			('ICON_PROMOTION_HAN_MERIT_19',	'ICON_FONT_TEXTURE_HAN_PROMO',	36),
			('ICON_PROMOTION_HAN_MERIT_20',	'ICON_FONT_TEXTURE_HAN_PROMO',	37),
			('ICON_PROMOTION_HAN_MERIT_21',	'ICON_FONT_TEXTURE_HAN_PROMO',	38),
			('ICON_PROMOTION_HAN_MERIT_22',	'ICON_FONT_TEXTURE_HAN_PROMO',	39),
			('ICON_PROMOTION_HAN_MERIT_23',	'ICON_FONT_TEXTURE_HAN_PROMO',	40);

-- 把 IconStringSP 指到上面的 FontIcon（MPDLL 的 tooltip 用它）
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_01]' WHERE Type = 'PROMOTION_HAN_MIL_1';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_02]' WHERE Type = 'PROMOTION_HAN_MIL_2';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_03]' WHERE Type = 'PROMOTION_HAN_MIL_3';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_04]' WHERE Type = 'PROMOTION_HAN_MIL_4';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_05]' WHERE Type = 'PROMOTION_HAN_MIL_5';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_06]' WHERE Type = 'PROMOTION_HAN_MIL_6';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_07]' WHERE Type = 'PROMOTION_HAN_MIL_7';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_08]' WHERE Type = 'PROMOTION_HAN_MIL_8';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_09]' WHERE Type = 'PROMOTION_HAN_MIL_9';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_10]' WHERE Type = 'PROMOTION_HAN_MIL_10';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_11]' WHERE Type = 'PROMOTION_HAN_MIL_11';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_12]' WHERE Type = 'PROMOTION_HAN_MIL_12';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_13]' WHERE Type = 'PROMOTION_HAN_WU_1';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_14]' WHERE Type = 'PROMOTION_HAN_WU_2';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_15]' WHERE Type = 'PROMOTION_HAN_WU_3';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_16]' WHERE Type = 'PROMOTION_HAN_WU_4';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_17]' WHERE Type = 'PROMOTION_HAN_WU_5';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_18]' WHERE Type = 'PROMOTION_HAN_WU_6';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_19]' WHERE Type = 'PROMOTION_HAN_WU_7';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_20]' WHERE Type = 'PROMOTION_HAN_WU_8';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_21]' WHERE Type = 'PROMOTION_HAN_WU_9';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_22]' WHERE Type = 'PROMOTION_HAN_WU_10';
UPDATE UnitPromotions SET IconStringSP = '[ICON_PROMOTION_HAN_MERIT_23]' WHERE Type = 'PROMOTION_HAN_WU_11';
