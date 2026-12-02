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
UPDATE UnitPromotions SET IgnoreTerrainDamage = 1, VisibilityChange = 1 WHERE Type = 'PROMOTION_HAN_MIL_1';
UPDATE UnitPromotions SET IgnoreFeatureDamage = 1, MovesChange = 1 WHERE Type = 'PROMOTION_HAN_MIL_2';
UPDATE UnitPromotions SET CanCrossMountains = 1, MeleeDefenseMod = 12 WHERE Type = 'PROMOTION_HAN_MIL_3';
UPDATE UnitPromotions SET MeleeDefenseMod = 18, MaxHitPointsChange = 20 WHERE Type = 'PROMOTION_HAN_MIL_4';
UPDATE UnitPromotions SET MeleeAttackModifier = 15 WHERE Type = 'PROMOTION_HAN_MIL_5';
UPDATE UnitPromotions SET MeleeAttackModifier = 10, AttackFullyHealedMod = 15 WHERE Type = 'PROMOTION_HAN_MIL_6';
UPDATE UnitPromotions SET AttackBelowEqual50HealthMod = 20, HPHealedIfDestroyEnemyGlobal = 10 WHERE Type = 'PROMOTION_HAN_MIL_7';
UPDATE UnitPromotions SET AOEDamageOnKill = 25, MeleeAttackModifier = 5 WHERE Type = 'PROMOTION_HAN_MIL_8';
UPDATE UnitPromotions SET MovesChange = 2, AOEDamageOnKill = 30, MeleeAttackModifier = 8 WHERE Type = 'PROMOTION_HAN_MIL_9';
UPDATE UnitPromotions SET MaxHitPointsChange = 80, MaintenanceCost = -2, HPHealedIfDestroyEnemyGlobal = 30 WHERE Type = 'PROMOTION_HAN_MIL_10';
UPDATE UnitPromotions SET MovesChange = 3, IgnoreDamageChance = 15, MeleeAttackModifier = 12, AOEDamageOnKill = 45 WHERE Type = 'PROMOTION_HAN_MIL_11';

-- 武功爵 1–11（定稿）
UPDATE UnitPromotions SET MaintenanceCost = -1 WHERE Type = 'PROMOTION_HAN_WU_1';
UPDATE UnitPromotions SET MovesChange = 1 WHERE Type = 'PROMOTION_HAN_WU_2';
UPDATE UnitPromotions SET VisibilityChange = 1, MeleeDefenseMod = 5 WHERE Type = 'PROMOTION_HAN_WU_3';
UPDATE UnitPromotions SET MaxHitPointsChange = 20 WHERE Type = 'PROMOTION_HAN_WU_4';
UPDATE UnitPromotions SET MeleeDefenseMod = 10, AoEWhileFortified = 10 WHERE Type = 'PROMOTION_HAN_WU_5';
UPDATE UnitPromotions SET HPHealedIfDestroyEnemyGlobal = 10 WHERE Type = 'PROMOTION_HAN_WU_6';
UPDATE UnitPromotions SET MaxHitPointsChange = 40, IgnoreDamageChance = 10 WHERE Type = 'PROMOTION_HAN_WU_7';
UPDATE UnitPromotions SET MaintenanceCost = -2, MovesChange = 1 WHERE Type = 'PROMOTION_HAN_WU_8';
UPDATE UnitPromotions SET MeleeDefenseMod = 15, HPHealedIfDestroyEnemyGlobal = 20 WHERE Type = 'PROMOTION_HAN_WU_9';
UPDATE UnitPromotions SET IgnoreDamageChance = 15, MaxHitPointsChange = 60 WHERE Type = 'PROMOTION_HAN_WU_10';
UPDATE UnitPromotions SET MeleeDefenseMod = 25, IgnoreDamageChance = 20, MeleeAttackModifier = 10 WHERE Type = 'PROMOTION_HAN_WU_11';

-- 图标图集：8×8，五档
INSERT OR REPLACE INTO IconTextureAtlases (Atlas, IconSize, Filename, IconsPerRow, IconsPerColumn)
VALUES
	('Han_Merit_fill_atlas', 160, 'Han_Merit_fill_160.dds', 8, 8),
	('Han_Merit_fill_atlas', 96,  'Han_Merit_fill_96.dds',  8, 8),
	('Han_Merit_fill_atlas', 80,  'Han_Merit_fill_80.dds',  8, 8),
	('Han_Merit_fill_atlas', 64,  'Han_Merit_fill_64.dds',  8, 8),
	('Han_Merit_fill_atlas', 32,  'Han_Merit_fill_32.dds',  8, 8);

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
UPDATE UnitPromotions SET ShowInFlag = 0 WHERE Type = 'PROMOTION_HAN_MIL_12';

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
