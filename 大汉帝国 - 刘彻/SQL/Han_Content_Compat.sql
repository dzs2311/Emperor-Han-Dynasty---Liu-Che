--==========================================================================================================================
-- 汉文明：MPDLL 通用表数据（都护府 / 封侯 / 特性），依赖 MPDLL 的 HAN_MOD_OPTIONS 定义
--   Building_CityAuras / Building_CityAuraSource / Policy_BuildingCityAuraRange
--   BuildingCityAura_ClaimRules / ClaimCaps / Yields / SourceModifiers / TargetModifiers
--   CityStateRelationTiers
--==========================================================================================================================

-- 光环定义与来源
INSERT OR REPLACE INTO Building_CityAuras (Type, BaseRange)
SELECT 'HAN_DUHU', 10;

INSERT OR REPLACE INTO Building_CityAuraSource
    (BuildingType, AuraType, ExcludePuppetSource, DisallowCapital, DisallowPuppet,
     RequireCityStateCapitalInRange, RemoveOnCapture)
SELECT 'BUILDING_DUHU', 'HAN_DUHU', 1, 1, 1, 1, 1;

INSERT OR REPLACE INTO Policy_BuildingCityAuraRange (PolicyType, AuraType, RangeChange)
SELECT 'POLICY_PATRONAGE', 'HAN_DUHU', 1;

INSERT OR REPLACE INTO Policy_BuildingCityAuraRange (PolicyType, AuraType, RangeChange)
SELECT 'POLICY_PATRONAGE_FINISHER', 'HAN_DUHU', 1;

-- 领护规则：城邦需要同盟；属国（傀儡）每座都护府最多领护 5 座
INSERT OR REPLACE INTO BuildingCityAura_ClaimRules
    (AuraType, TargetKind, RequiredRelationTier, RelationTierSet, MaxClaimsPerSource)
SELECT 'HAN_DUHU', 'CITY_STATE', 'ally', 'HAN_DUHU', 0;

INSERT OR REPLACE INTO BuildingCityAura_ClaimRules
    (AuraType, TargetKind, RequiredRelationTier, RelationTierSet, MaxClaimsPerSource)
SELECT 'HAN_DUHU', 'PUPPET', NULL, 'HAN_DUHU', 5;

-- 按目标城市人口决定最多被几家领护
INSERT OR REPLACE INTO BuildingCityAura_ClaimCaps (AuraType, TargetKind, MinPop, MaxPop, MaxClaims)
SELECT 'HAN_DUHU', 'CITY_STATE', 1, 4, 1;

INSERT OR REPLACE INTO BuildingCityAura_ClaimCaps (AuraType, TargetKind, MinPop, MaxPop, MaxClaims)
SELECT 'HAN_DUHU', 'CITY_STATE', 5, 9, 2;

INSERT OR REPLACE INTO BuildingCityAura_ClaimCaps (AuraType, TargetKind, MinPop, MaxPop, MaxClaims)
SELECT 'HAN_DUHU', 'CITY_STATE', 10, 2147483647, 3;

INSERT OR REPLACE INTO BuildingCityAura_ClaimCaps (AuraType, TargetKind, MinPop, MaxPop, MaxClaims)
SELECT 'HAN_DUHU', 'PUPPET', 1, 4, 1;

INSERT OR REPLACE INTO BuildingCityAura_ClaimCaps (AuraType, TargetKind, MinPop, MaxPop, MaxClaims)
SELECT 'HAN_DUHU', 'PUPPET', 5, 9, 2;

INSERT OR REPLACE INTO BuildingCityAura_ClaimCaps (AuraType, TargetKind, MinPop, MaxPop, MaxClaims)
SELECT 'HAN_DUHU', 'PUPPET', 10, 2147483647, 3;

-- 领护产出：城邦 = 文化/食物/产能；属国 = 科研/金币
INSERT OR REPLACE INTO BuildingCityAura_Yields
    (AuraType, TargetKind, YieldType, ApplyTo, BaseAmount, ScaleType, UseLog, EraScale)
SELECT 'HAN_DUHU', 'CITY_STATE', 'YIELD_CULTURE', 'PLAYER', 4, 'CLAIMS', 0, 1;

INSERT OR REPLACE INTO BuildingCityAura_Yields
    (AuraType, TargetKind, YieldType, ApplyTo, BaseAmount, ScaleType, UseLog, EraScale)
SELECT 'HAN_DUHU', 'CITY_STATE', 'YIELD_FOOD', 'CITY', 4, 'TARGET_POP', 1, 1;

INSERT OR REPLACE INTO BuildingCityAura_Yields
    (AuraType, TargetKind, YieldType, ApplyTo, BaseAmount, ScaleType, UseLog, EraScale)
SELECT 'HAN_DUHU', 'CITY_STATE', 'YIELD_PRODUCTION', 'CITY', 4, 'TARGET_UNITS', 1, 1;

INSERT OR REPLACE INTO BuildingCityAura_Yields
    (AuraType, TargetKind, YieldType, ApplyTo, BaseAmount, ScaleType, UseLog, EraScale)
SELECT 'HAN_DUHU', 'PUPPET', 'YIELD_SCIENCE', 'PLAYER', 3, 'CLAIMS', 0, 1;

INSERT OR REPLACE INTO BuildingCityAura_Yields
    (AuraType, TargetKind, YieldType, ApplyTo, BaseAmount, ScaleType, UseLog, EraScale)
SELECT 'HAN_DUHU', 'PUPPET', 'YIELD_GOLD', 'PLAYER', 3, 'CLAIMED_POP', 1, 1;

-- 来源城市（都护府城）维护费：每份按 领护排名 + 5 × 时代
INSERT OR REPLACE INTO BuildingCityAura_SourceModifiers
    (AuraType, Kind, TargetKind, BaseAmount, PerClaim, PerClaimRank, PerEra, PerClaimEra)
SELECT 'HAN_DUHU', 'UPKEEP', 'CITY_STATE', 0, 0, 1, 0, 5;

-- 目标城市（城邦首都 / 属国傀儡城）城防：领护家数 + 时代，驻军再加 1 + 时代
INSERT OR REPLACE INTO BuildingCityAura_TargetModifiers
    (AuraType, Kind, TargetKind, BaseAmount, PerClaim, PerEra, GarrisonBase, GarrisonPerEra, DefensePerLevel)
SELECT 'HAN_DUHU', 'DEFENSE', 'CITY_STATE', 0, 1, 1, 1, 1, 2500;

INSERT OR REPLACE INTO BuildingCityAura_TargetModifiers
    (AuraType, Kind, TargetKind, BaseAmount, PerClaim, PerEra, GarrisonBase, GarrisonPerEra, DefensePerLevel)
SELECT 'HAN_DUHU', 'DEFENSE', 'PUPPET', 0, 1, 1, 1, 1, 2500;

-- 城邦关系阈值：好感 < 0 敌对，0–29 中立，>= 30 友好；同盟由引擎优先返回 ally
INSERT OR REPLACE INTO CityStateRelationTiers (TierSet, Tier, MinInfluence, MaxInfluence, Priority)
SELECT 'HAN_DUHU', 'HOSTILE', -2147483648, -1, 10;

INSERT OR REPLACE INTO CityStateRelationTiers (TierSet, Tier, MinInfluence, MaxInfluence, Priority)
SELECT 'HAN_DUHU', 'NEUTRAL', 0, 29, 20;

INSERT OR REPLACE INTO CityStateRelationTiers (TierSet, Tier, MinInfluence, MaxInfluence, Priority)
SELECT 'HAN_DUHU', 'FRIEND', 30, 2147483647, 30;

-- 编年通用表数据见 SQL/Han_ChronicleData.sql（在 Han_ChroniclePolicies 之后执行，依赖 MPDLL 的 HAN_MOD_OPTIONS 定义）

--==========================================================================================================================
-- 封侯定义（原 SQL/Han_Fiefs.sql）
--==========================================================================================================================
INSERT OR REPLACE INTO PlayerFiefs
    (Type, CivType, MaxSlots, ValidateImprovementType, RankLadder, MaintainRank)
SELECT 'HAN_HOU', 'CIVILIZATION_SP_HAN', 7,
       'IMPROVEMENT_HAN_HOUGUO', 'HAN_MERIT_MIL', 12;

INSERT OR REPLACE INTO PlayerFief_LegacyKeys (FiefType, Kind, ScriptPrefix)
SELECT 'HAN_HOU', 'SLOTS', 'HANHOU=';

--==========================================================================================================================
-- 汉文明特性：按建筑数量提供固定伤害（上林苑，原 SQL/Han_TraitOptions.sql）
--==========================================================================================================================
INSERT OR REPLACE INTO UnitPromotions_BuildingInflictDamage
	(PromotionType, BuildingType, DamagePerBuilding, MaxDamage)
SELECT p.Type, 'BUILDING_HAN_GARDEN', 1, 10
FROM UnitPromotions p
WHERE p.Type IN (
	'PROMOTION_KNIGHT_COMBAT',
	'PROMOTION_TANK_COMBAT',
	'PROMOTION_HELI_ATTACK',
	'PROMOTION_HITANDRUN'
);
