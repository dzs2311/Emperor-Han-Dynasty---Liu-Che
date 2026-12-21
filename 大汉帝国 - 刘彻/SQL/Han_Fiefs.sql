--==========================================================================================================================
-- 汉文明：玩家封侯定义（PlayerFiefs 表族），由统一总开关 HAN_MOD_OPTIONS 控制
--==========================================================================================================================
INSERT OR REPLACE INTO PlayerFiefs (Type, CivType, MaxSlots)
SELECT 'HAN_HOU', 'CIVILIZATION_SP_HAN', 7
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);

INSERT OR REPLACE INTO PlayerFief_LegacyKeys (FiefType, Kind, ScriptPrefix)
SELECT 'HAN_HOU', 'SLOTS', 'HANHOU='
WHERE EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
  AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
