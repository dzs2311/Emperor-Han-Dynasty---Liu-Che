--==========================================================================================================================
-- 汉文明：单位晋升触发与战斗/回合效果（UnitPromotions 列 + 两张子表）
-- 依赖 MPDLL 的 HAN_MOD_OPTIONS 定义
--==========================================================================================================================

-- 单位创建：霍去病骑创建时强化乌孙弓骑兵
UPDATE UnitPromotions
SET UnitCreatedTargetPromotion = 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW',
    UnitCreatedRequireUnitClass = 'UNITCLASS_HAN_VASSAL_MOUNTEDXBOW',
    UnitCreatedCombatStrengthChange = 1,
    UnitCreatedRangedCombatStrengthChange = 1
WHERE Type = 'PROMOTION_HUOQUBING_RIDER';

-- 城邦见面：乌孙弓骑兵获得战斗力
UPDATE UnitPromotions
SET TeamMeetRequireUnitClass = 'UNITCLASS_HAN_VASSAL_MOUNTEDXBOW',
    TeamMeetCombatStrengthChange = 1,
    TeamMeetRangedCombatStrengthChange = 1
WHERE Type = 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW';

-- 乌孙弓骑兵可射击非交战方：伤害、经验、信仰
UPDATE UnitPromotions
SET RangeAttackNonEnemyTargets = 1,
    RangeAttackNonLethal = 1,
    RangeAttackExperiencePerHit = 3,
    RangeAttackYieldType = 'YIELD_FAITH',
    RangeAttackYieldFormula = 'FORMULA_HAN_SAKA_DAMAGE_SCALE'
WHERE Type = 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW';

-- 九天玄女：可转场到任意己方城市，转场后回满移动力
UPDATE UnitPromotions
SET CanRebaseAnyOwnedCity = 1,
    RestoreMovesOnRebase = 1
WHERE Type = 'PROMOTION_HAN_XUANNV';

-- 期门禁军特殊命名
UPDATE UnitPromotions
SET UnitNameKey = 'TXT_KEY_UNIT_HAN_ELITE_RIDER1_NAME',
    UnitNameExcludeUnitType = 'UNIT_HAN_ELITE_RIDER',
    UnitNamePriority = 3
WHERE Type = 'PROMOTION_HAN_ELITE_RIDER1';

UPDATE UnitPromotions
SET UnitNameKey = 'TXT_KEY_UNIT_HAN_ELITE_RIDER2_NAME',
    UnitNameExcludeUnitType = 'UNIT_HAN_ELITE_RIDER',
    UnitNamePriority = 2
WHERE Type = 'PROMOTION_HAN_ELITE_RIDER2';

UPDATE UnitPromotions
SET UnitNameKey = 'TXT_KEY_UNIT_HAN_ELITE_RIDER',
    UnitNameExcludeUnitType = 'UNIT_HAN_ELITE_RIDER',
    UnitNamePriority = 1
WHERE Type = 'PROMOTION_HAN_ELITE_RIDER';

-- 乌孙弓骑兵信仰/科研换算公式
INSERT OR REPLACE INTO LuaFormula (Type, Formula)
SELECT 'FORMULA_HAN_SAKA_DAMAGE_SCALE',
    'local iDamage, iEra = ...; return math.ceil(math.log(2 * iDamage + 1)) * (1 + iEra)';

DELETE FROM UnitPromotions_ImprovementTurnEffects
WHERE PromotionType IN ('PROMOTION_HAN_CROSSBOWMAN', 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW');

-- 佽飞射士：丝路驿站产金；汉塞回血并产文化
INSERT INTO UnitPromotions_ImprovementTurnEffects
    (PromotionType, ImprovementType, EffectType, YieldType, BaseStat, Divisor, Value, Formula)
SELECT 'PROMOTION_HAN_CROSSBOWMAN', 'IMPROVEMENT_SP_HAN_POST', 'YIELD', 'YIELD_GOLD', 'MAX_RANGED', 4, 0, NULL;

INSERT INTO UnitPromotions_ImprovementTurnEffects
    (PromotionType, ImprovementType, EffectType, YieldType, BaseStat, Divisor, Value, Formula)
SELECT 'PROMOTION_HAN_CROSSBOWMAN', 'IMPROVEMENT_SP_HAN_FORT', 'HEAL', NULL, 'FIXED', 1, 5, NULL;

INSERT INTO UnitPromotions_ImprovementTurnEffects
    (PromotionType, ImprovementType, EffectType, YieldType, BaseStat, Divisor, Value, Formula)
SELECT 'PROMOTION_HAN_CROSSBOWMAN', 'IMPROVEMENT_SP_HAN_FORT', 'YIELD', 'YIELD_CULTURE', 'BASE_RANGED', 10, 0, NULL;

-- 乌孙弓骑兵：丝路驿站每回合额外移动力
INSERT INTO UnitPromotions_ImprovementTurnEffects
    (PromotionType, ImprovementType, EffectType, YieldType, BaseStat, Divisor, Value, Formula)
SELECT 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW', 'IMPROVEMENT_SP_HAN_POST', 'MOVES', NULL, 'FIXED', 1, 2, NULL;

DELETE FROM UnitPromotions_BattleEffects
WHERE PromotionType IN ('PROMOTION_HAN_CROSSBOWMAN', 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW', 'PROMOTION_HAN_HISTORY1');

-- 佽飞射士：战斗后定住对方单位
INSERT INTO UnitPromotions_BattleEffects
    (PromotionType, Trigger, BattleType, RequireNotCity, EffectType, Value, Formula)
SELECT 'PROMOTION_HAN_CROSSBOWMAN', 'ATTACKER', NULL, 1, 'SET_OPPONENT_MOVES', 0, NULL;

-- 乌孙弓骑兵：按伤害转科研、近战回血、远程加移动力
INSERT INTO UnitPromotions_BattleEffects
    (PromotionType, Trigger, BattleType, RequireNotCity, EffectType, Value, Formula)
SELECT 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW', 'ATTACKER', NULL, 1, 'OVERFLOW_RESEARCH', 0, 'FORMULA_HAN_SAKA_DAMAGE_SCALE';

INSERT INTO UnitPromotions_BattleEffects
    (PromotionType, Trigger, BattleType, RequireNotCity, EffectType, Value, Formula)
SELECT 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW', 'ATTACKER', 'BATTLETYPE_MELEE', 0, 'HEAL_SELF', 10, NULL;

INSERT INTO UnitPromotions_BattleEffects
    (PromotionType, Trigger, BattleType, RequireNotCity, EffectType, Value, Formula)
SELECT 'PROMOTION_HAN_VASSAL_MOUNTEDXBOW', 'ATTACKER', 'BATTLETYPE_RANGED', 0, 'ADD_MOVES', 2, NULL;

-- 六郡良家子：近战防御后定住攻击方
INSERT INTO UnitPromotions_BattleEffects
    (PromotionType, Trigger, BattleType, RequireNotCity, EffectType, Value, Formula)
SELECT 'PROMOTION_HAN_HISTORY1', 'DEFENDER', 'BATTLETYPE_MELEE', 1, 'SET_OPPONENT_MOVES', 0, NULL;
