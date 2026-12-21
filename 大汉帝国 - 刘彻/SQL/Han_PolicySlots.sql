--==========================================================================================================================
-- 汉文明：编年政策槽位（PolicySlotSets 表族），由统一总开关 HAN_MOD_OPTIONS 控制
--   基线槽位、宝物/纪年解锁、每回合政策效果和馬邑之謀晋升同步
--==========================================================================================================================
INSERT OR REPLACE INTO PolicySlotSets (Type, ChronicleType, BaseCapacity, MaxSlots)
SELECT 'HAN_CHRONICLE', 'HAN_CHRONICLE', 2, 4
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 0, 'POLICY_HAN_CHRON_0', 0, 0, 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 1, 'POLICY_HAN_CHRON_1', 1, 1, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 2, 'POLICY_HAN_CHRON_2', 2, 2, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 3, 'POLICY_HAN_CHRON_3', 3, 3, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 4, 'POLICY_HAN_CHRON_4', 4, 4, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 5, 'POLICY_HAN_CHRON_5', 5, 5, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 6, 'POLICY_HAN_CHRON_6', 6, 6, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 7, 'POLICY_HAN_CHRON_7', 7, 7, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 8, 'POLICY_HAN_CHRON_8', 8, 8, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 9, 'POLICY_HAN_CHRON_9', 9, 9, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Options (SetType, OptionIndex, PolicyType, UnlockTier, SortOrder, Passive)
SELECT 'HAN_CHRONICLE', 10, 'POLICY_HAN_CHRON_10', 10, 10, 0
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Unlocks (SetType, UnlockOrder, Kind, UnlockKey, Threshold)
SELECT 'HAN_CHRONICLE', 1, 'CHRONICLE_COUNTER', 'HAN_RELICS', 10
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Unlocks (SetType, UnlockOrder, Kind, UnlockKey, Threshold)
SELECT 'HAN_CHRONICLE', 2, 'CHRONICLE_TIER', '', 5
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Baseline (SetType, SlotNumber, OptionIndex, RequiredTier)
SELECT 'HAN_CHRONICLE', 1, 1, 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_Baseline (SetType, SlotNumber, OptionIndex, RequiredTier)
SELECT 'HAN_CHRONICLE', 2, 2, 2
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_TurnEffects (SetType, PolicyType, EffectType, YieldType, Value)
SELECT 'HAN_CHRONICLE', 'POLICY_HAN_CHRON_5', 'FAITH', '', 3
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_TurnEffects (SetType, PolicyType, EffectType, YieldType, Value)
SELECT 'HAN_CHRONICLE', 'POLICY_HAN_CHRON_7', 'MINOR_ALLY_INFLUENCE', '', 2
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_PromotionSync (SetType, PolicyType, PromotionType, UnitCombatType)
SELECT 'HAN_CHRONICLE', 'POLICY_HAN_CHRON_1', 'PROMOTION_HAN_CHRON_MAYI', 'UNITCOMBAT_MOUNTED'
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_LegacyKeys (SetType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_SLOTS', 'HANCHRON_POL='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_LegacyKeys (SetType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_BASE', 'HANCHRON_POLBASE='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PolicySlotSet_LegacyKeys (SetType, Kind, ScriptPrefix)
SELECT 'HAN_CHRONICLE', 'POLICY_INIT', 'HANCHRON_POL_INIT='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
