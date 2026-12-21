--==========================================================================================================================
-- 汉文明：都护府通用接口数据（C1 / C2），由统一总开关 HAN_MOD_OPTIONS 控制
--   城市光环范围：CityAuraRanges + Policy_CityAuraRange
--   城邦关系层级：CityStateRelationTiers
--==========================================================================================================================

-- C1 都护府辖区半径：基础 10 格，赞助开门/完成各 +1。
INSERT OR REPLACE INTO CityAuraRanges (Type, BaseRange)
SELECT 'HAN_DUHU', 10
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO Policy_CityAuraRange (PolicyType, AuraType, RangeChange)
SELECT 'POLICY_PATRONAGE', 'HAN_DUHU', 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO Policy_CityAuraRange (PolicyType, AuraType, RangeChange)
SELECT 'POLICY_PATRONAGE_FINISHER', 'HAN_DUHU', 1
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

-- C2 城邦关系阈值：好感 < 0 敌对，0–29 中立，>= 30 友好；同盟由引擎优先返回 ally。
INSERT OR REPLACE INTO CityStateRelationTiers (TierSet, Tier, MinInfluence, MaxInfluence, Priority)
SELECT 'HAN_DUHU', 'HOSTILE', -2147483648, -1, 10
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO CityStateRelationTiers (TierSet, Tier, MinInfluence, MaxInfluence, Priority)
SELECT 'HAN_DUHU', 'NEUTRAL', 0, 29, 20
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO CityStateRelationTiers (TierSet, Tier, MinInfluence, MaxInfluence, Priority)
SELECT 'HAN_DUHU', 'FRIEND', 30, 2147483647, 30
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
