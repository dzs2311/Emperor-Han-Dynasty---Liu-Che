--==========================================================================================================================
-- 汉文明：玩家编年数据（PlayerChronicles 表族），由统一总开关 HAN_MOD_OPTIONS 控制
--==========================================================================================================================
INSERT OR REPLACE INTO PlayerChronicles (Type, CivType, LinkedPromotionRankCounter)
SELECT 'HAN_CHRONICLE', 'CIVILIZATION_SP_HAN', 'HAN_CHRONICLE'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'WAR_HOU', 400, 7, 0, 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'WAR_CITY', 100, 30, 0, 2
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'WAR_ELITE', 200, 20, 0, 3
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'WAR_LEVEL', 100, 40, 0, 4
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_WONDER', 100, 45, 30, 5
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_NWONDER', 50, 12, 0, 6
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_ALLY', 100, 16, 0, 7
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_GP', 100, 25, 0, 8
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_CITY', 100, 12, 0, 9
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_EVENT', 50, 53, 0, 10
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

-- 非计分状态计数器：宝物件数，用于编年政策槽位解锁（0 分）。
INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder, Scoring)
SELECT 'HAN_CHRONICLE', 'HAN_RELICS', 0, 10, 0, 11, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 0, 0, 'TXT_KEY_HAN_CHRON_ERA_0', 'TXT_KEY_HAN_CHRON_HIST_0'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 0, 'WEI_MAX', 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 0, 'HOU_CAP', 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 0, 'POLICY_HAN_CHRON_0'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 1, 24, 'TXT_KEY_HAN_CHRON_ERA_1', 'TXT_KEY_HAN_CHRON_HIST_1'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 1, 'WEI_MAX', 2
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 1, 'HOU_CAP', 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 1, 'POLICY_HAN_CHRON_1'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 2, 42, 'TXT_KEY_HAN_CHRON_ERA_2', 'TXT_KEY_HAN_CHRON_HIST_2'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 2, 'WEI_MAX', 3
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 2, 'HOU_CAP', 2
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 2, 'POLICY_HAN_CHRON_2'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 3, 60, 'TXT_KEY_HAN_CHRON_ERA_3', 'TXT_KEY_HAN_CHRON_HIST_3'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 3, 'WEI_MAX', 4
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 3, 'HOU_CAP', 3
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 3, 'POLICY_HAN_CHRON_3'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 4, 80, 'TXT_KEY_HAN_CHRON_ERA_4', 'TXT_KEY_HAN_CHRON_HIST_4'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 4, 'WEI_MAX', 5
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 4, 'HOU_CAP', 4
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 4, 'POLICY_HAN_CHRON_4'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 5, 102, 'TXT_KEY_HAN_CHRON_ERA_5', 'TXT_KEY_HAN_CHRON_HIST_5'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 5, 'WEI_MAX', 6
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 5, 'HOU_CAP', 5
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 5, 'POLICY_HAN_CHRON_5'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 6, 120, 'TXT_KEY_HAN_CHRON_ERA_6', 'TXT_KEY_HAN_CHRON_HIST_6'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 6, 'WEI_MAX', 7
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 6, 'HOU_CAP', 6
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 6, 'POLICY_HAN_CHRON_6'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 7, 140, 'TXT_KEY_HAN_CHRON_ERA_7', 'TXT_KEY_HAN_CHRON_HIST_7'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 7, 'WEI_MAX', 8
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 7, 'HOU_CAP', 7
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 7, 'POLICY_HAN_CHRON_7'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 8, 160, 'TXT_KEY_HAN_CHRON_ERA_8', 'TXT_KEY_HAN_CHRON_HIST_8'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 8, 'WEI_MAX', 9
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 8, 'HOU_CAP', 7
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 8, 'POLICY_HAN_CHRON_8'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 9, 180, 'TXT_KEY_HAN_CHRON_ERA_9', 'TXT_KEY_HAN_CHRON_HIST_9'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 9, 'WEI_MAX', 10
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 9, 'HOU_CAP', 7
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 9, 'POLICY_HAN_CHRON_9'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 10, 208, 'TXT_KEY_HAN_CHRON_ERA_10', 'TXT_KEY_HAN_CHRON_HIST_10'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 10, 'WEI_MAX', 11
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 10, 'HOU_CAP', 7
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 10, 'POLICY_HAN_CHRON_10'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'COUNTERS', 'HANCHRON='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'TIER', 'HANCHRON_ERA='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'ALLIES', 'HANCHRON_ALLIES='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'HOUMASK', 'HANCHRON_HOUMASK='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'LOG', 'HANCHRON_LOG='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'MIGRATED', 'HANCHRON_MIGRATED='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'MIGRATED2', 'HANCHRON_MIGRATED2='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_SLOTS', 'HANCHRON_POL='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_BASE', 'HANCHRON_POLBASE='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_INIT', 'HANCHRON_POL_INIT='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
