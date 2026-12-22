--==========================================================================================================================
-- 汉文明：玩家编年数据（PlayerChronicles 表族），依赖 MPDLL 的 HAN_MOD_OPTIONS 定义
--==========================================================================================================================
INSERT OR REPLACE INTO PlayerChronicles (Type, CivType, LinkedPromotionRankCounter)
SELECT 'HAN_CHRONICLE', 'CIVILIZATION_SP_HAN', 'HAN_CHRONICLE';

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'WAR_HOU', 400, 7, 0, 1;

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'WAR_CITY', 100, 30, 0, 2;

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'WAR_ELITE', 200, 20, 0, 3;

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'WAR_LEVEL', 100, 40, 0, 4;

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_WONDER', 100, 45, 30, 5;

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_NWONDER', 50, 12, 0, 6;

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_ALLY', 100, 16, 0, 7;

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_GP', 100, 25, 0, 8;

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_CITY', 100, 12, 0, 9;

INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder)
SELECT 'HAN_CHRONICLE', 'SVC_EVENT', 50, 53, 0, 10;

-- 非计分状态计数器：宝物件数，用于编年政策槽位解锁（0 分）。
INSERT OR REPLACE INTO PlayerChronicle_Counters (ChronicleType, CounterType, PointsTimes100, Cap, OverflowPointsTimes100, SortOrder, Scoring)
SELECT 'HAN_CHRONICLE', 'HAN_RELICS', 0, 10, 0, 11, 0;

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 0, 0, 'TXT_KEY_HAN_CHRON_ERA_0', 'TXT_KEY_HAN_CHRON_HIST_0';

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 0, 'WEI_MAX', 1;

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 0, 'HOU_CAP', 1;

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 0, 'POLICY_HAN_CHRON_0';

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 1, 24, 'TXT_KEY_HAN_CHRON_ERA_1', 'TXT_KEY_HAN_CHRON_HIST_1';

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 1, 'WEI_MAX', 2;

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 1, 'HOU_CAP', 1;

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 1, 'POLICY_HAN_CHRON_1';

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 2, 42, 'TXT_KEY_HAN_CHRON_ERA_2', 'TXT_KEY_HAN_CHRON_HIST_2';

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 2, 'WEI_MAX', 3;

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 2, 'HOU_CAP', 2;

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 2, 'POLICY_HAN_CHRON_2';

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 3, 60, 'TXT_KEY_HAN_CHRON_ERA_3', 'TXT_KEY_HAN_CHRON_HIST_3';

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 3, 'WEI_MAX', 4;

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 3, 'HOU_CAP', 3;

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 3, 'POLICY_HAN_CHRON_3';

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 4, 80, 'TXT_KEY_HAN_CHRON_ERA_4', 'TXT_KEY_HAN_CHRON_HIST_4';

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 4, 'WEI_MAX', 5;

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 4, 'HOU_CAP', 4;

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 4, 'POLICY_HAN_CHRON_4';

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 5, 102, 'TXT_KEY_HAN_CHRON_ERA_5', 'TXT_KEY_HAN_CHRON_HIST_5';

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 5, 'WEI_MAX', 6;

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 5, 'HOU_CAP', 5;

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 5, 'POLICY_HAN_CHRON_5';

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 6, 120, 'TXT_KEY_HAN_CHRON_ERA_6', 'TXT_KEY_HAN_CHRON_HIST_6';

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 6, 'WEI_MAX', 7;

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 6, 'HOU_CAP', 6;

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 6, 'POLICY_HAN_CHRON_6';

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 7, 140, 'TXT_KEY_HAN_CHRON_ERA_7', 'TXT_KEY_HAN_CHRON_HIST_7';

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 7, 'WEI_MAX', 8;

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 7, 'HOU_CAP', 7;

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 7, 'POLICY_HAN_CHRON_7';

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 8, 160, 'TXT_KEY_HAN_CHRON_ERA_8', 'TXT_KEY_HAN_CHRON_HIST_8';

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 8, 'WEI_MAX', 9;

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 8, 'HOU_CAP', 7;

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 8, 'POLICY_HAN_CHRON_8';

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 9, 180, 'TXT_KEY_HAN_CHRON_ERA_9', 'TXT_KEY_HAN_CHRON_HIST_9';

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 9, 'WEI_MAX', 10;

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 9, 'HOU_CAP', 7;

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 9, 'POLICY_HAN_CHRON_9';

INSERT OR REPLACE INTO PlayerChronicle_Tiers (ChronicleType, TierOrder, PointsRequired, NameKey, HistoryKey)
SELECT 'HAN_CHRONICLE', 10, 208, 'TXT_KEY_HAN_CHRON_ERA_10', 'TXT_KEY_HAN_CHRON_HIST_10';

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 10, 'WEI_MAX', 11;

INSERT OR REPLACE INTO PlayerChronicle_TierValues (ChronicleType, TierOrder, Key, Value)
SELECT 'HAN_CHRONICLE', 10, 'HOU_CAP', 7;

INSERT OR REPLACE INTO PlayerChronicle_TierPolicies (ChronicleType, TierOrder, PolicyType)
SELECT 'HAN_CHRONICLE', 10, 'POLICY_HAN_CHRON_10';

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'COUNTERS', 'HANCHRON=';

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'TIER', 'HANCHRON_ERA=';

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'ALLIES', 'HANCHRON_ALLIES=';

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'HOUMASK', 'HANCHRON_HOUMASK=';

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'LOG', 'HANCHRON_LOG=';

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'MIGRATED', 'HANCHRON_MIGRATED=';

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'MIGRATED2', 'HANCHRON_MIGRATED2=';

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_SLOTS', 'HANCHRON_POL=';

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_BASE', 'HANCHRON_POLBASE=';

INSERT OR REPLACE INTO PlayerChronicle_LegacyKeys (ChronicleType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_INIT', 'HANCHRON_POL_INIT=';

-- 编年事件计数规则：由 DLL 在引擎事件触发时按表匹配并累加
INSERT OR REPLACE INTO PlayerChronicle_EventRules
    (ChronicleType, EventType, CounterType, Points, FilterType, FilterValue, ContextType,
     RequireHuman, RequireActivePlayer, LogEntry)
SELECT 'HAN_CHRONICLE', 'CITY_CAPTURED', 'WAR_CITY', 1, 'CONQUEST', '1', 'CITY_NAME', 1, 1, 1;

INSERT OR REPLACE INTO PlayerChronicle_EventRules
    (ChronicleType, EventType, CounterType, Points, FilterType, FilterValue, ContextType,
     RequireHuman, RequireActivePlayer, LogEntry)
SELECT 'HAN_CHRONICLE', 'BUILDING_CONSTRUCTED', 'SVC_WONDER', 1, 'BUILDING_CLASS_KIND', 'WORLD_WONDER', 'BUILDING_NAME', 1, 1, 1;

INSERT OR REPLACE INTO PlayerChronicle_EventRules
    (ChronicleType, EventType, CounterType, Points, FilterType, FilterValue, ContextType,
     RequireHuman, RequireActivePlayer, LogEntry)
SELECT 'HAN_CHRONICLE', 'BUILDING_CONSTRUCTED', 'SVC_NWONDER', 1, 'BUILDING_CLASS_KIND', 'NATIONAL_WONDER', 'BUILDING_NAME', 1, 1, 1;

INSERT OR REPLACE INTO PlayerChronicle_EventRules
    (ChronicleType, EventType, CounterType, Points, FilterType, FilterValue, ContextType,
     RequireHuman, RequireActivePlayer, LogEntry)
SELECT 'HAN_CHRONICLE', 'CITY_FOUNDED', 'SVC_CITY', 1, 'SELF_FOUNDED', '1', 'CITY_NAME', 1, 1, 1;

INSERT OR REPLACE INTO PlayerChronicle_EventRules
    (ChronicleType, EventType, CounterType, Points, FilterType, FilterValue, ContextType,
     RequireHuman, RequireActivePlayer, LogEntry)
SELECT 'HAN_CHRONICLE', 'ALLIANCE_CHANGED', 'SVC_ALLY', 1, 'ALLY_CHANGED', '1', 'MINOR_NAME', 1, 1, 1;

INSERT OR REPLACE INTO PlayerChronicle_EventRules
    (ChronicleType, EventType, CounterType, Points, FilterType, FilterValue, ContextType,
     RequireHuman, RequireActivePlayer, LogEntry)
SELECT 'HAN_CHRONICLE', 'UNIT_CREATED', 'SVC_GP', 1, 'UNIT_IS_GREAT_PERSON', '1', 'UNIT_NAME', 1, 1, 1;

INSERT OR REPLACE INTO PlayerChronicle_EventRules
(ChronicleType, EventType, CounterType, Points, FilterType, FilterValue, ContextType,
RequireHuman, RequireActivePlayer, LogEntry)
SELECT 'HAN_CHRONICLE', 'PROJECT_COMPLETED', 'WAR_ELITE', 1, 'PROJECT_MAX_GLOBAL', '1', 'PROJECT_NAME', 1, 1, 1;

INSERT OR REPLACE INTO PlayerChronicle_EventRules
(ChronicleType, EventType, CounterType, Points, FilterType, FilterValue, ContextType,
RequireHuman, RequireActivePlayer, LogEntry)
SELECT 'HAN_CHRONICLE', 'PROMOTION_RANK_CHANGED', 'WAR_LEVEL', 1, 'LADDER', 'HAN_MERIT_MIL', 'UNIT_NAME', 0, 0, 0;

--==========================================================================================================================
-- 编年旧档迁移 / 同步规则（C++ PlayerChronicle::RunSyncPhase 执行）
--==========================================================================================================================
INSERT OR REPLACE INTO PlayerChronicle_SyncRules
(ChronicleType, Phase, RuleType, CounterType, FiefType, RankLadder, RankCap, SetMask, SetList, AddToCounter, LogEntry, GuardFlag, SortOrder)
SELECT 'HAN_CHRONICLE', 'MIGRATE', 'FIEF_SLOTS', 'WAR_HOU', 'HAN_HOU', NULL, 0, 1, 0, 0, 0, 'MIGRATED', 10;

INSERT OR REPLACE INTO PlayerChronicle_SyncRules
(ChronicleType, Phase, RuleType, CounterType, FiefType, RankLadder, RankCap, SetMask, SetList, AddToCounter, LogEntry, GuardFlag, SortOrder)
SELECT 'HAN_CHRONICLE', 'MIGRATE', 'ALLIES', 'SVC_ALLY', NULL, NULL, 0, 0, 1, 0, 0, 'MIGRATED', 20;

INSERT OR REPLACE INTO PlayerChronicle_SyncRules
(ChronicleType, Phase, RuleType, CounterType, FiefType, RankLadder, RankCap, SetMask, SetList, AddToCounter, LogEntry, GuardFlag, SortOrder)
SELECT 'HAN_CHRONICLE', 'MIGRATE', 'UNIT_RANK', 'WAR_LEVEL', NULL, 'HAN_MERIT_MIL', 11, 0, 0, 1, 0, 'MIGRATED', 30;

INSERT OR REPLACE INTO PlayerChronicle_SyncRules
(ChronicleType, Phase, RuleType, CounterType, FiefType, RankLadder, RankCap, SetMask, SetList, AddToCounter, LogEntry, GuardFlag, SortOrder)
SELECT 'HAN_CHRONICLE', 'MIGRATE', 'SELF_FOUNDED_CITIES', 'SVC_CITY', NULL, NULL, 0, 0, 0, 1, 0, 'MIGRATED', 40;

INSERT OR REPLACE INTO PlayerChronicle_SyncRules
(ChronicleType, Phase, RuleType, CounterType, FiefType, RankLadder, RankCap, SetMask, SetList, AddToCounter, LogEntry, GuardFlag, SortOrder)
SELECT 'HAN_CHRONICLE', 'MIGRATE', 'WORLD_WONDERS', 'SVC_WONDER', NULL, NULL, 0, 0, 0, 0, 0, 'MIGRATED', 50;

INSERT OR REPLACE INTO PlayerChronicle_SyncRules
(ChronicleType, Phase, RuleType, CounterType, FiefType, RankLadder, RankCap, SetMask, SetList, AddToCounter, LogEntry, GuardFlag, SortOrder)
SELECT 'HAN_CHRONICLE', 'MIGRATE', 'NATIONAL_WONDERS', 'SVC_NWONDER', NULL, NULL, 0, 0, 0, 0, 0, 'MIGRATED', 60;

INSERT OR REPLACE INTO PlayerChronicle_SyncRules
(ChronicleType, Phase, RuleType, CounterType, FiefType, RankLadder, RankCap, SetMask, SetList, AddToCounter, LogEntry, GuardFlag, SortOrder)
SELECT 'HAN_CHRONICLE', 'MIGRATE2', 'FIEF_SLOTS', '', 'HAN_HOU', NULL, 0, 1, 0, 0, 0, 'MIGRATED2', 100;

INSERT OR REPLACE INTO PlayerChronicle_SyncRules
(ChronicleType, Phase, RuleType, CounterType, FiefType, RankLadder, RankCap, SetMask, SetList, AddToCounter, LogEntry, GuardFlag, SortOrder)
SELECT 'HAN_CHRONICLE', 'MIGRATE2', 'ALLIES', '', NULL, NULL, 0, 0, 1, 0, 0, 'MIGRATED2', 110;

INSERT OR REPLACE INTO PlayerChronicle_SyncRules
(ChronicleType, Phase, RuleType, CounterType, FiefType, RankLadder, RankCap, SetMask, SetList, AddToCounter, LogEntry, GuardFlag, SortOrder)
SELECT 'HAN_CHRONICLE', 'SYNC_WONDERS', 'WORLD_WONDERS', 'SVC_WONDER', NULL, NULL, 0, 0, 0, 0, 1, '', 200;

INSERT OR REPLACE INTO PlayerChronicle_SyncRules
(ChronicleType, Phase, RuleType, CounterType, FiefType, RankLadder, RankCap, SetMask, SetList, AddToCounter, LogEntry, GuardFlag, SortOrder)
SELECT 'HAN_CHRONICLE', 'SYNC_WONDERS', 'NATIONAL_WONDERS', 'SVC_NWONDER', NULL, NULL, 0, 0, 0, 0, 1, '', 210;

INSERT OR REPLACE INTO PlayerChronicle_SyncRules
(ChronicleType, Phase, RuleType, CounterType, FiefType, RankLadder, RankCap, SetMask, SetList, AddToCounter, LogEntry, GuardFlag, SortOrder)
SELECT 'HAN_CHRONICLE', 'SYNC_CITIES', 'SELF_FOUNDED_CITIES', 'SVC_CITY', NULL, NULL, 0, 0, 0, 0, 1, '', 300;

--==========================================================================================================================
-- 编年政策槽位（原 SQL/Han_PolicySlots.sql）
--==========================================================================================================================
INSERT OR REPLACE INTO PolicySlotSets (Type, ChronicleType, BaseCapacity, MaxSlots)
SELECT 'HAN_CHRONICLE', 'HAN_CHRONICLE', 2, 4;

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 0, 'POLICY_HAN_CHRON_0', 0, 0, 1;

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 1, 'POLICY_HAN_CHRON_1', 1, 1, 0;

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 2, 'POLICY_HAN_CHRON_2', 2, 2, 0;

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 3, 'POLICY_HAN_CHRON_3', 3, 3, 0;

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 4, 'POLICY_HAN_CHRON_4', 4, 4, 0;

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 5, 'POLICY_HAN_CHRON_5', 5, 5, 0;

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 6, 'POLICY_HAN_CHRON_6', 6, 6, 0;

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 7, 'POLICY_HAN_CHRON_7', 7, 7, 0;

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 8, 'POLICY_HAN_CHRON_8', 8, 8, 0;

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 9, 'POLICY_HAN_CHRON_9', 9, 9, 0;

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 10, 'POLICY_HAN_CHRON_10', 10, 10, 0;

INSERT OR REPLACE INTO PolicySlotSet_Unlocks (SetType, UnlockOrder, Kind, UnlockKey, Threshold)
SELECT 'HAN_CHRONICLE', 1, 'CHRONICLE_COUNTER', 'HAN_RELICS', 10;

INSERT OR REPLACE INTO PolicySlotSet_Unlocks (SetType, UnlockOrder, Kind, UnlockKey, Threshold)
SELECT 'HAN_CHRONICLE', 2, 'CHRONICLE_TIER', '', 5;

INSERT OR REPLACE INTO PolicySlotSet_Baseline (SetType, SlotNumber, OptionIndex, RequiredTier)
SELECT 'HAN_CHRONICLE', 1, 1, 1;

INSERT OR REPLACE INTO PolicySlotSet_Baseline (SetType, SlotNumber, OptionIndex, RequiredTier)
SELECT 'HAN_CHRONICLE', 2, 2, 2;

INSERT OR REPLACE INTO PolicySlotSet_TurnEffects (SetType, PolicyType, EffectType, YieldType, Value)
SELECT 'HAN_CHRONICLE', 'POLICY_HAN_CHRON_5', 'FAITH', '', 3;

INSERT OR REPLACE INTO PolicySlotSet_TurnEffects (SetType, PolicyType, EffectType, YieldType, Value)
SELECT 'HAN_CHRONICLE', 'POLICY_HAN_CHRON_7', 'MINOR_ALLY_INFLUENCE', '', 2;

INSERT OR REPLACE INTO PolicySlotSet_PromotionSync (SetType, PolicyType, PromotionType, UnitCombatType)
SELECT 'HAN_CHRONICLE', 'POLICY_HAN_CHRON_1', 'PROMOTION_HAN_CHRON_MAYI', 'UNITCOMBAT_MOUNTED';

INSERT OR REPLACE INTO PolicySlotSet_LegacyKeys (SetType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_SLOTS', 'HANCHRON_POL=';

INSERT OR REPLACE INTO PolicySlotSet_LegacyKeys (SetType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_BASE', 'HANCHRON_POLBASE=';

INSERT OR REPLACE INTO PolicySlotSet_LegacyKeys (SetType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_INIT', 'HANCHRON_POL_INIT=';
