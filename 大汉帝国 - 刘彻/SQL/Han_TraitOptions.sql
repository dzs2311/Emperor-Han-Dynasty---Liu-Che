--==========================================================================================================================
-- 汉文明特性：按建筑数量提供固定伤害（上林苑）
--   表 UnitPromotions_BuildingInflictDamage 由 MPDLL 创建；
--   只有 HAN_MOD_OPTIONS 打开时才写入这些行。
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
)
AND EXISTS (SELECT 1 FROM CustomModOptions WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1)
AND EXISTS (SELECT 1 FROM CustomModDbUpdates WHERE Name = 'HAN_MOD_OPTIONS' AND Value = 1);
