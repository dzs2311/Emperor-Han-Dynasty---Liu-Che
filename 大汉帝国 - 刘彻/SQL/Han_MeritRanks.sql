--==========================================================================================================================
-- 汉文明：军功爵 / 武功爵 / 首功的静态数据（P1）
--   表结构由 MPDLL 的 DB/PROMOTIONS/PromotionRank.sql 创建。
--   全部行在 MPDLL 加载后写入；汉模组硬依赖 MPDLL。
--==========================================================================================================================

-- 阶梯
INSERT OR IGNORE INTO PromotionRankLadders
	(Type, CivType, ExclusiveGroup, GatePointsType, BlockPointsUntilRanked, BlockPurchaseIfOtherRank, CombatOnly)
SELECT 'HAN_MERIT_MIL', 'CIVILIZATION_SP_HAN', 'HAN_MERIT', NULL, 1, 0, 1;
UPDATE PromotionRankLadders
SET CivType = 'CIVILIZATION_SP_HAN', ExclusiveGroup = 'HAN_MERIT', GatePointsType = NULL,
	BlockPointsUntilRanked = 1, BlockPurchaseIfOtherRank = 0, CombatOnly = 1,
	ChronicleType = 'HAN_CHRONICLE', ChronicleLogKind = 'MIL'
WHERE Type = 'HAN_MERIT_MIL';

INSERT OR IGNORE INTO PromotionRankLadders
	(Type, CivType, ExclusiveGroup, GatePointsType, BlockPointsUntilRanked, BlockPurchaseIfOtherRank, CombatOnly)
SELECT 'HAN_MERIT_WU', 'CIVILIZATION_SP_HAN', 'HAN_MERIT', 'HAN_CHRONICLE', 0, 1, 1;
UPDATE PromotionRankLadders
SET CivType = 'CIVILIZATION_SP_HAN', ExclusiveGroup = 'HAN_MERIT', GatePointsType = 'HAN_CHRONICLE',
	BlockPointsUntilRanked = 0, BlockPurchaseIfOtherRank = 1, CombatOnly = 1,
	ChronicleType = 'HAN_CHRONICLE', ChronicleLogKind = 'WU'
WHERE Type = 'HAN_MERIT_WU';

-- 军功爵：累计点数门槛（MIL_12 只能册封，PointsRequired = 0）
INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_1', 'HAN_MERIT_MIL', 1, 2, 0, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_2', 'HAN_MERIT_MIL', 2, 4, 0, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_3', 'HAN_MERIT_MIL', 3, 7, 0, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_4', 'HAN_MERIT_MIL', 4, 11, 0, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_5', 'HAN_MERIT_MIL', 5, 16, 0, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_6', 'HAN_MERIT_MIL', 6, 23, 0, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_7', 'HAN_MERIT_MIL', 7, 31, 0, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_8', 'HAN_MERIT_MIL', 8, 40, 0, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_9', 'HAN_MERIT_MIL', 9, 46, 0, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_10', 'HAN_MERIT_MIL', 10, 52, 0, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_11', 'HAN_MERIT_MIL', 11, 66, 0, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_12', 'HAN_MERIT_MIL', 12, 0, 0, 0;

-- 武功爵：金币价格 + 8-11 级编年门槛
INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_1', 'HAN_MERIT_WU', 1, 0, 100, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_2', 'HAN_MERIT_WU', 2, 0, 150, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_3', 'HAN_MERIT_WU', 3, 0, 200, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_4', 'HAN_MERIT_WU', 4, 0, 300, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_5', 'HAN_MERIT_WU', 5, 0, 450, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_6', 'HAN_MERIT_WU', 6, 0, 650, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_7', 'HAN_MERIT_WU', 7, 0, 900, 0;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_8', 'HAN_MERIT_WU', 8, 0, 1000, 24;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_9', 'HAN_MERIT_WU', 9, 0, 1200, 42;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_10', 'HAN_MERIT_WU', 10, 0, 1500, 60;

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_11', 'HAN_MERIT_WU', 11, 0, 2000, 80;

-- 晋升带视觉分段（1 士 / 2 大夫 / 3 卿 / 4 侯；UI 用，不参与结算）
UPDATE UnitPromotions_Rank SET Band = 1 WHERE RankType = 'HAN_MERIT_MIL' AND RankOrder BETWEEN 1 AND 4;
UPDATE UnitPromotions_Rank SET Band = 2 WHERE RankType = 'HAN_MERIT_MIL' AND RankOrder BETWEEN 5 AND 8;
UPDATE UnitPromotions_Rank SET Band = 3 WHERE RankType = 'HAN_MERIT_MIL' AND RankOrder BETWEEN 9 AND 11;
UPDATE UnitPromotions_Rank SET Band = 4 WHERE RankType = 'HAN_MERIT_MIL' AND RankOrder = 12;
UPDATE UnitPromotions_Rank SET Band = 1 WHERE RankType = 'HAN_MERIT_WU' AND RankOrder BETWEEN 1 AND 4;
UPDATE UnitPromotions_Rank SET Band = 2 WHERE RankType = 'HAN_MERIT_WU' AND RankOrder BETWEEN 5 AND 7;
UPDATE UnitPromotions_Rank SET Band = 3 WHERE RankType = 'HAN_MERIT_WU' AND RankOrder BETWEEN 8 AND 11;

-- 折算：千夫（WU 7）→ 大夫（MIL 8）
INSERT OR REPLACE INTO PromotionRankConversions
	(SourceLadderType, SourceRankOrder, TargetLadderType, TargetRankOrder)
SELECT 'HAN_MERIT_WU', 7, 'HAN_MERIT_MIL', 8;

-- 军卫名额：WU 11 按编年点数 1..11
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 0, 1;
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 24, 2;
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 42, 3;
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 60, 4;
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 80, 5;
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 102, 6;
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 120, 7;
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 140, 8;
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 160, 9;
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 180, 10;
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 208, 11;

-- 出生等级：精英（唯一项目）MIL 5，次级 MIL 2
INSERT OR REPLACE INTO PromotionRankBirths (UnitType, LadderType, RankOrder)
SELECT DISTINCT u.Type, 'HAN_MERIT_MIL', 5
FROM Units u
JOIN Projects p ON p.Type = u.ProjectPrereq
WHERE p.MaxGlobalInstances = 1;

INSERT OR REPLACE INTO PromotionRankBirths (UnitType, LadderType, RankOrder)
SELECT 'UNIT_HAN_CROSSBOWMAN', 'HAN_MERIT_MIL', 2;

INSERT OR REPLACE INTO PromotionRankBirths (UnitType, LadderType, RankOrder)
SELECT 'UNIT_HAN_VASSAL_MOUNTEDXBOW', 'HAN_MERIT_MIL', 2;

-- 获取规则
DELETE FROM LuaFormula WHERE Type = 'FORMULA_HAN_MERIT_KILL_POINTS';

INSERT OR REPLACE INTO PromotionRankRules
	(Type, LadderType, CivType, EventType, Role, Target, CounterType, BasePoints, Divisor, InputCap, CapPerEvent, Formula, Enabled)
SELECT 'HAN_MERIT_BATTLE_DAMAGE', 'HAN_MERIT_MIL', 'CIVILIZATION_SP_HAN', 'BATTLE_DAMAGE', 'BOTH', 'UNIT', NULL, 0, 25, 200, 6, NULL, 1;

INSERT OR REPLACE INTO PromotionRankRules
	(Type, LadderType, CivType, EventType, Role, Target, CounterType, BasePoints, Divisor, InputCap, CapPerEvent, FormulaType, ElitePoints, Formula, Enabled)
SELECT 'HAN_MERIT_BATTLE_KILL', 'HAN_MERIT_MIL', 'CIVILIZATION_SP_HAN', 'BATTLE_KILL', 'KILLER', 'UNIT', NULL, 3, 0, 0, 0, 'ELITE_KILL', 8, NULL, 1;

INSERT OR REPLACE INTO PromotionRankRules
	(Type, LadderType, CivType, EventType, Role, Target, CounterType, BasePoints, Divisor, InputCap, CapPerEvent, Formula, Enabled)
SELECT 'HAN_MERIT_CITY_CAPTURE', 'HAN_MERIT_MIL', 'CIVILIZATION_SP_HAN', 'CITY_CAPTURE', 'CAPTOR', 'UNIT', NULL, 15, 4, 0, 0, NULL, 1;

INSERT OR REPLACE INTO PromotionRankRules
	(Type, LadderType, CivType, EventType, Role, Target, CounterType, BasePoints, Divisor, InputCap, CapPerEvent, Formula, Enabled)
SELECT 'HAN_MERIT_FIRST_MERIT', NULL, 'CIVILIZATION_SP_HAN', 'BATTLE_KILL', 'KILLER', 'PLAYER', 'HAN_FIRST_MERIT', 1, 0, 0, 0, NULL, 1;
