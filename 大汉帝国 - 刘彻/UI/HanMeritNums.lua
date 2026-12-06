--==========================================================================================================================
-- 大汉爵位 · 晋升数值（自动生成，请勿手改）
--
--   数据源：SQL/Han_Merit.sql 的 UPDATE UnitPromotions 语句
--   生成器：.tmp/overview_work/gen_merit_nums.py
--   用途：HanMeritData.MilSum() 显示「累计效果」时直接查本表，
--         不再解析中文说明文——英文环境同样可用。
--
--   改数值请改 SQL，然后重跑生成器（sync_balance.py 会带上）。
--==========================================================================================================================

HanMeritNums = {
	["MIL_1"] = { IgnoreTerrainDamage = 1, VisibilityChange = 1 },
	["MIL_2"] = { IgnoreFeatureDamage = 1, MovesChange = 1 },
	["MIL_3"] = { CanCrossMountains = 1, MeleeDefenseMod = 12 },
	["MIL_4"] = { MaxHitPointsChange = 20, MeleeDefenseMod = 18 },
	["MIL_5"] = { MeleeAttackModifier = 15 },
	["MIL_6"] = { AttackFullyHealedMod = 15, MeleeAttackModifier = 10 },
	["MIL_7"] = { AttackBelowEqual50HealthMod = 20, HPHealedIfDestroyEnemyGlobal = 10 },
	["MIL_8"] = { AOEDamageOnKill = 25, MeleeAttackModifier = 5 },
	["MIL_9"] = { AOEDamageOnKill = 30, MeleeAttackModifier = 8, MovesChange = 2 },
	["MIL_10"] = { HPHealedIfDestroyEnemyGlobal = 30, MaintenanceCost = -2, MaxHitPointsChange = 80 },
	["MIL_11"] = { AOEDamageOnKill = 45, IgnoreDamageChance = 15, MeleeAttackModifier = 12, MovesChange = 3 },
	["MIL_12"] = {},
	["WU_1"] = { MaintenanceCost = -1 },
	["WU_2"] = { MovesChange = 1 },
	["WU_3"] = { MeleeDefenseMod = 5, VisibilityChange = 1 },
	["WU_4"] = { MaxHitPointsChange = 20 },
	["WU_5"] = { AoEWhileFortified = 10, MeleeDefenseMod = 10 },
	["WU_6"] = { HPHealedIfDestroyEnemyGlobal = 10 },
	["WU_7"] = { IgnoreDamageChance = 10, MaxHitPointsChange = 40 },
	["WU_8"] = { MaintenanceCost = -2, MovesChange = 1 },
	["WU_9"] = { HPHealedIfDestroyEnemyGlobal = 20, MeleeDefenseMod = 15 },
	["WU_10"] = { IgnoreDamageChance = 15, MaxHitPointsChange = 60 },
	["WU_11"] = { IgnoreDamageChance = 20, MeleeAttackModifier = 10, MeleeDefenseMod = 25 },
}
