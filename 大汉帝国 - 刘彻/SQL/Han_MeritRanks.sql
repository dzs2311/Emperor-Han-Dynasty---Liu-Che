--==========================================================================================================================
-- 汉文明：军功爵 / 武功爵 / 首功的静态数据（P1）
--   表结构由 MPDLL 的 DB/PROMOTIONS/PromotionRank.sql 创建。
--   全部行只在 HAN_MOD_OPTIONS 打开且配套 DB 更新已生效时写入。
--==========================================================================================================================

-- 阶梯
INSERT OR IGNORE INTO PromotionRankLadders
	(Type, CivType, ExclusiveGroup, GatePointsType, LegacyPointsKey, LegacyRankKey, BlockPointsUntilRanked, BlockPurchaseIfOtherRank, CombatOnly)
SELECT 'HAN_MERIT_MIL', 'CIVILIZATION_SP_HAN', 'HAN_MERIT', NULL, 'PTS', 'MIL', 1, 0, 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
UPDATE PromotionRankLadders
SET CivType = 'CIVILIZATION_SP_HAN', ExclusiveGroup = 'HAN_MERIT', GatePointsType = NULL,
	LegacyPointsKey = 'PTS', LegacyRankKey = 'MIL',
	BlockPointsUntilRanked = 1, BlockPurchaseIfOtherRank = 0, CombatOnly = 1
WHERE Type = 'HAN_MERIT_MIL'
  AND EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR IGNORE INTO PromotionRankLadders
	(Type, CivType, ExclusiveGroup, GatePointsType, LegacyPointsKey, LegacyRankKey, BlockPointsUntilRanked, BlockPurchaseIfOtherRank, CombatOnly)
SELECT 'HAN_MERIT_WU', 'CIVILIZATION_SP_HAN', 'HAN_MERIT', 'HAN_CHRONICLE', NULL, 'WU', 0, 1, 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
UPDATE PromotionRankLadders
SET CivType = 'CIVILIZATION_SP_HAN', ExclusiveGroup = 'HAN_MERIT', GatePointsType = 'HAN_CHRONICLE',
	LegacyPointsKey = NULL, LegacyRankKey = 'WU',
	BlockPointsUntilRanked = 0, BlockPurchaseIfOtherRank = 1, CombatOnly = 1
WHERE Type = 'HAN_MERIT_WU'
  AND EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

-- 军功爵：累计点数门槛（MIL_12 只能册封，PointsRequired = 0）
INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_1', 'HAN_MERIT_MIL', 1, 2, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_2', 'HAN_MERIT_MIL', 2, 4, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_3', 'HAN_MERIT_MIL', 3, 7, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_4', 'HAN_MERIT_MIL', 4, 11, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_5', 'HAN_MERIT_MIL', 5, 16, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_6', 'HAN_MERIT_MIL', 6, 23, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_7', 'HAN_MERIT_MIL', 7, 31, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_8', 'HAN_MERIT_MIL', 8, 40, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_9', 'HAN_MERIT_MIL', 9, 46, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_10', 'HAN_MERIT_MIL', 10, 52, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_11', 'HAN_MERIT_MIL', 11, 66, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_MIL_12', 'HAN_MERIT_MIL', 12, 0, 0, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

-- 武功爵：金币价格 + 8-11 级编年门槛
INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_1', 'HAN_MERIT_WU', 1, 0, 100, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_2', 'HAN_MERIT_WU', 2, 0, 150, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_3', 'HAN_MERIT_WU', 3, 0, 200, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_4', 'HAN_MERIT_WU', 4, 0, 300, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_5', 'HAN_MERIT_WU', 5, 0, 450, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_6', 'HAN_MERIT_WU', 6, 0, 650, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_7', 'HAN_MERIT_WU', 7, 0, 900, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_8', 'HAN_MERIT_WU', 8, 0, 1000, 24
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_9', 'HAN_MERIT_WU', 9, 0, 1200, 42
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_10', 'HAN_MERIT_WU', 10, 0, 1500, 60
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO UnitPromotions_Rank
	(PromotionType, RankType, RankOrder, PointsRequired, PurchaseCost, GatePointsRequired)
SELECT 'PROMOTION_HAN_WU_11', 'HAN_MERIT_WU', 11, 0, 2000, 80
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

-- 折算：千夫（WU 7）→ 大夫（MIL 8）
INSERT OR REPLACE INTO PromotionRankConversions
	(SourceLadderType, SourceRankOrder, TargetLadderType, TargetRankOrder)
SELECT 'HAN_MERIT_WU', 7, 'HAN_MERIT_MIL', 8
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

-- 军卫名额：WU 11 按编年点数 1..11
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 0, 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 24, 2
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 42, 3
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 60, 4
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 80, 5
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 102, 6
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 120, 7
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 140, 8
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 160, 9
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 180, 10
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
INSERT OR REPLACE INTO PromotionRankCaps (LadderType, RankOrder, GatePointsMin, MaxCount)
SELECT 'HAN_MERIT_WU', 11, 208, 11
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

-- 出生等级：精英（唯一项目）MIL 5，次级 MIL 2
INSERT OR REPLACE INTO PromotionRankBirths (UnitType, LadderType, RankOrder)
SELECT DISTINCT u.Type, 'HAN_MERIT_MIL', 5
FROM Units u
JOIN Projects p ON p.Type = u.ProjectPrereq
WHERE p.MaxGlobalInstances = 1
  AND EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PromotionRankBirths (UnitType, LadderType, RankOrder)
SELECT 'UNIT_HAN_CROSSBOWMAN', 'HAN_MERIT_MIL', 2
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PromotionRankBirths (UnitType, LadderType, RankOrder)
SELECT 'UNIT_HAN_VASSAL_MOUNTEDXBOW', 'HAN_MERIT_MIL', 2
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

-- 精英斩首分：普通 3 / 精英 8（与旧 HanMeritData.IsEliteType 判定一致）
INSERT OR REPLACE INTO LuaFormula (Type, Formula)
SELECT 'FORMULA_HAN_MERIT_KILL_POINTS',
	'local iAttPlayer, iAttUnit, iDefPlayer, iDefUnit, iDefUnitType = ...; local info = GameInfo.Units[iDefUnitType]; if info then if info.ProjectPrereq and info.ProjectPrereq ~= "" then return 8 end; if info.Type and info.Type:find("ELITE", 1, true) then return 8 end end; return 3'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

-- 获取规则
INSERT OR REPLACE INTO PromotionRankRules
	(Type, LadderType, CivType, EventType, Role, Target, CounterType, BasePoints, Divisor, InputCap, CapPerEvent, Formula, Enabled)
SELECT 'HAN_MERIT_BATTLE_DAMAGE', 'HAN_MERIT_MIL', 'CIVILIZATION_SP_HAN', 'BATTLE_DAMAGE', 'BOTH', 'UNIT', NULL, 0, 25, 200, 6, NULL, 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PromotionRankRules
	(Type, LadderType, CivType, EventType, Role, Target, CounterType, BasePoints, Divisor, InputCap, CapPerEvent, Formula, Enabled)
SELECT 'HAN_MERIT_BATTLE_KILL', 'HAN_MERIT_MIL', 'CIVILIZATION_SP_HAN', 'BATTLE_KILL', 'KILLER', 'UNIT', NULL, 0, 0, 0, 0, 'FORMULA_HAN_MERIT_KILL_POINTS', 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PromotionRankRules
	(Type, LadderType, CivType, EventType, Role, Target, CounterType, BasePoints, Divisor, InputCap, CapPerEvent, Formula, Enabled)
SELECT 'HAN_MERIT_CITY_CAPTURE', 'HAN_MERIT_MIL', 'CIVILIZATION_SP_HAN', 'CITY_CAPTURE', 'CAPTOR', 'UNIT', NULL, 15, 4, 0, 0, NULL, 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PromotionRankRules
	(Type, LadderType, CivType, EventType, Role, Target, CounterType, BasePoints, Divisor, InputCap, CapPerEvent, Formula, Enabled)
SELECT 'HAN_MERIT_FIRST_MERIT', NULL, 'CIVILIZATION_SP_HAN', 'BATTLE_KILL', 'KILLER', 'PLAYER', 'HAN_FIRST_MERIT', 1, 0, 0, 0, NULL, 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
