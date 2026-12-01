--==========================================================================================================================	
-- Improvements
--==========================================================================================================================	
INSERT INTO Improvements
		(Type,							SpecificCivRequired,	CivilizationType,			NoTwoAdjacent,	NearbyFriendHeal,	InAdjacentFriendly,	AdditionalUnits,	NearbyEnemyDamage,	DefenseModifier,	PillageGold,	Description,							Help,										Civilopedia,								ArtDefineTag,						PortraitIndex,	IconAtlas)
VALUES	('IMPROVEMENT_SP_HAN_POST',	    1,						'CIVILIZATION_SP_HAN',	    1,				5,					0,					0,					0,					25,					200,			'TXT_KEY_IMPROVEMENT_SP_HAN_POST',	    'TXT_KEY_IMPROVEMENT_SP_HAN_POST_HELP',	    'TXT_KEY_IMPROVEMENT_SP_HAN_POST_HELP',	    'ART_DEF_IMPROVEMENT_SP_HAN_POST', 	18,				'SP_HAN_ATLAS'),
		('IMPROVEMENT_SP_HAN_FORT',	    0,						null,						1,				0,					1,					1,					10,					50,					50,				'TXT_KEY_IMPROVEMENT_SP_HAN_FORT',	    'TXT_KEY_IMPROVEMENT_SP_HAN_FORT_HELP',	    'TXT_KEY_IMPROVEMENT_SP_HAN_FORT_HELP',	    'ART_DEF_IMPROVEMENT_SP_HAN_FORT', 	19,				'SP_HAN_ATLAS');
--==========================================================================================================================	
-- Improvement_ValidTerrains
--==========================================================================================================================	
INSERT INTO Improvement_ValidTerrains
		(ImprovementType,				TerrainType)
VALUES	('IMPROVEMENT_SP_HAN_POST',		'TERRAIN_GRASS'),
		('IMPROVEMENT_SP_HAN_POST',		'TERRAIN_TUNDRA'),
		('IMPROVEMENT_SP_HAN_POST',		'TERRAIN_DESERT'),
		('IMPROVEMENT_SP_HAN_POST',		'TERRAIN_SNOW'),
		('IMPROVEMENT_SP_HAN_POST',		'TERRAIN_PLAINS'),

		('IMPROVEMENT_SP_HAN_FORT',		'TERRAIN_GRASS'),
		('IMPROVEMENT_SP_HAN_FORT',		'TERRAIN_TUNDRA'),
		('IMPROVEMENT_SP_HAN_FORT',		'TERRAIN_DESERT'),
		('IMPROVEMENT_SP_HAN_FORT',		'TERRAIN_SNOW'),
		('IMPROVEMENT_SP_HAN_FORT',		'TERRAIN_PLAINS');		
--==========================================================================================================================	
-- Improvement_ValidFeatures
--==========================================================================================================================	
INSERT INTO Improvement_ValidFeatures
		(ImprovementType,				FeatureType)
VALUES	('IMPROVEMENT_SP_HAN_POST',		'FEATURE_JUNGLE'),
		('IMPROVEMENT_SP_HAN_POST',		'FEATURE_OASIS');
--==========================================================================================================================	
-- Improvement_Yields
--==========================================================================================================================	
INSERT INTO Improvement_Yields
		(ImprovementType,				YieldType,			Yield)
VALUES	('IMPROVEMENT_SP_HAN_POST',		'YIELD_CULTURE',	1),
		('IMPROVEMENT_SP_HAN_POST',		'YIELD_PRODUCTION',	1);
--==========================================================================================================================	
-- Improvement_RiverSideYields
--==========================================================================================================================	
INSERT INTO Improvement_RiverSideYields
		(ImprovementType,				YieldType,			Yield)
VALUES	('IMPROVEMENT_SP_HAN_POST',		'YIELD_GOLD',		1),
		('IMPROVEMENT_SP_HAN_POST',		'YIELD_FOOD',		1);
--==========================================================================================================================	
-- Improvement_RouteYieldChanges
--==========================================================================================================================	
INSERT INTO Improvement_RouteYieldChanges
		(ImprovementType,				RouteType,			YieldType,			Yield)
VALUES	('IMPROVEMENT_SP_HAN_POST',		'ROUTE_ROAD',		'YIELD_CULTURE',	1),
		('IMPROVEMENT_SP_HAN_POST',		'ROUTE_RAILROAD',	'YIELD_CULTURE',	2),

		('IMPROVEMENT_SP_HAN_FORT',		'ROUTE_ROAD',		'YIELD_PRODUCTION',	1),
		('IMPROVEMENT_SP_HAN_FORT',		'ROUTE_RAILROAD',	'YIELD_PRODUCTION',	2);
--==========================================================================================================================	
-- Improvement_TradeRouteYieldChanges
--==========================================================================================================================	
INSERT INTO Improvement_TradeRouteYieldChanges
		(ImprovementType,				DomainType,			YieldType,			Yield)
VALUES	('IMPROVEMENT_SP_HAN_POST',		'DOMAIN_LAND',		'YIELD_CULTURE',	1),
		('IMPROVEMENT_SP_HAN_POST',		'DOMAIN_LAND',		'YIELD_GOLD',		1);
--==========================================================================================================================	
-- Improvement_TechYieldChanges
--==========================================================================================================================
INSERT INTO Improvement_TechYieldChanges
		(ImprovementType,				TechType,				YieldType,				Yield)
VALUES	('IMPROVEMENT_SP_HAN_POST',		'TECH_CIVIL_SERVICE',	'YIELD_FOOD',			1),
		('IMPROVEMENT_SP_HAN_POST',		'TECH_ARCHAEOLOGY',		'YIELD_CULTURE',		1),

		('IMPROVEMENT_SP_HAN_FORT',		'TECH_CHIVALRY',		'YIELD_PRODUCTION',		1),
		('IMPROVEMENT_SP_HAN_FORT',		'TECH_THEOLOGY',		'YIELD_FAITH',			1);

INSERT INTO Improvement_TechYieldChanges
		(ImprovementType,				TechType, 				YieldType, 				Yield)
SELECT 	 'IMPROVEMENT_SP_HAN_POST',		TechType, 				YieldType, 				Yield
FROM Improvement_TechYieldChanges WHERE ImprovementType = 'IMPROVEMENT_TRADING_POST' AND Yield > 0;
--==========================================================================================================================	
-- Policy_ImprovementYieldChanges
--==========================================================================================================================
INSERT INTO Policy_ImprovementYieldChanges
		(ImprovementType,				PolicyType,				YieldType,				Yield)
VALUES	('IMPROVEMENT_SP_HAN_POST',		'POLICY_TRADITION',		'YIELD_FOOD',			1),
		('IMPROVEMENT_SP_HAN_POST',		'POLICY_COMMERCE',		'YIELD_GOLD',			1),
		('IMPROVEMENT_SP_HAN_POST',		'POLICY_HONOR',			'YIELD_PRODUCTION',		1),

		('IMPROVEMENT_SP_HAN_FORT',		'POLICY_TRADITION',		'YIELD_CULTURE',		1),
		('IMPROVEMENT_SP_HAN_FORT',		'POLICY_HONOR',			'YIELD_PRODUCTION',		1);

INSERT INTO Policy_ImprovementYieldChanges
		(ImprovementType,				PolicyType,				YieldType,				Yield)
SELECT 	 'IMPROVEMENT_SP_HAN_POST',		PolicyType, 			YieldType, 				Yield
FROM Policy_ImprovementYieldChanges WHERE ImprovementType = 'IMPROVEMENT_TRADING_POST' AND Yield > 0;
--==========================================================================================================================	
-- Improvement_Flavors
--==========================================================================================================================	
INSERT INTO Improvement_Flavors
		(ImprovementType,				FlavorType,					Flavor)
VALUES	('IMPROVEMENT_SP_HAN_POST',		'FLAVOR_TILE_IMPROVEMENT',	40),
		('IMPROVEMENT_SP_HAN_POST',		'FLAVOR_DEFENSE',			40),
		('IMPROVEMENT_SP_HAN_POST',		'FLAVOR_GROWTH',			20),
		('IMPROVEMENT_SP_HAN_POST',		'FLAVOR_GOLD',				20),
		('IMPROVEMENT_SP_HAN_POST',		'FLAVOR_PRODUCTION',		20),

		('IMPROVEMENT_SP_HAN_FORT',		'FLAVOR_TILE_IMPROVEMENT',	40),
		('IMPROVEMENT_SP_HAN_FORT',		'FLAVOR_DEFENSE',			40),
		('IMPROVEMENT_SP_HAN_FORT',		'FLAVOR_GROWTH',			20),
		('IMPROVEMENT_SP_HAN_FORT',		'FLAVOR_GOLD',				20),
		('IMPROVEMENT_SP_HAN_FORT',		'FLAVOR_PRODUCTION',		20);
--==========================================================================================================================	
-- Builds
--==========================================================================================================================	
INSERT INTO Builds
		(Type,					PrereqTech,					ImprovementType, 			Time, Recommendation,					Description,					Help,									OrderPriority,	IconIndex,	IconAtlas,			EntityEvent)
VALUES	('BUILD_SP_HAN_POST',	'TECH_ANIMAL_HUSBANDRY',	'IMPROVEMENT_SP_HAN_POST',	500,  'TXT_KEY_BUILD_SP_HAN_POST_REC', 	'TXT_KEY_BUILD_SP_HAN_POST',	'TXT_KEY_IMPROVEMENT_SP_HAN_POST_HELP',	96,				0,			'SP_HAN_UI_ATLAS',	'ENTITY_EVENT_BUILD'),
        ('BUILD_SP_HAN_FORT',	'TECH_CONSTRUCTION',		'IMPROVEMENT_SP_HAN_FORT',	400,  'TXT_KEY_BUILD_SP_HAN_FORT_REC', 	'TXT_KEY_BUILD_SP_HAN_FORT',	'TXT_KEY_IMPROVEMENT_SP_HAN_FORT_HELP',	96,				1,			'SP_HAN_UI_ATLAS',	'ENTITY_EVENT_BUILD'),
		('BUILD_HAN_HOUGUO',		null,						'IMPROVEMENT_HAN_HOUGUO',	500,	'TXT_KEY_BUILD_HAN_HOUGUO_REC',	'TXT_KEY_BUILD_HAN_HOUGUO',	'TXT_KEY_IMPROVEMENT_HAN_HOUGUO_HELP',	96,				2,			'SP_HAN_UI_ATLAS',	'ENTITY_EVENT_BUILD');
--==========================================================================================================================	
-- BuildFeatures
-- --==========================================================================================================================	
INSERT INTO BuildFeatures
		(BuildType,					FeatureType,		PrereqTech,				Time,	Remove)
VALUES	('BUILD_SP_HAN_FORT',		'FEATURE_JUNGLE',	'TECH_BRONZE_WORKING',	200,	1),
		('BUILD_SP_HAN_FORT',		'FEATURE_FOREST',	'TECH_BRONZE_WORKING',	200,	1);
--==========================================================================================================================	
-- Unit_Builds
--==========================================================================================================================	
INSERT INTO Unit_Builds
		(UnitType,						BuildType)
VALUES	('UNIT_WORKER',					'BUILD_SP_HAN_POST'),
		('UNIT_HAN_CROSSBOWMAN',		'BUILD_SP_HAN_FORT'),
		('UNIT_XILIUYING',				'BUILD_SP_HAN_FORT'),
		('UNIT_HUOQUBING_RIDER',		'BUILD_SP_HAN_FORT'),
		('UNIT_HAN_VASSAL_MOUNTEDXBOW',	'BUILD_SP_HAN_FORT'),
		('UNIT_WORKER',					'BUILD_HAN_HOUGUO');

--==========================================================================================================================	
-- 侯国（列侯封邑）· IMPROVEMENT_HAN_HOUGUO
--   美术：Art/Graphics/Houguo/Han_Houguo.fxsxml
--   CreatedByGreatPerson=1 → 工人不可建造/覆盖；BuildableOnResources=1 → 可落在资源上
--==========================================================================================================================	
INSERT INTO Improvements
		(Type,						Description,							Help,										Civilopedia,								ArtDefineTag,						CreatedByGreatPerson,	BuildableOnResources,	PillageGold,	PortraitIndex,	IconAtlas)
VALUES	('IMPROVEMENT_HAN_HOUGUO',	'TXT_KEY_IMPROVEMENT_HAN_HOUGUO',		'TXT_KEY_IMPROVEMENT_HAN_HOUGUO_HELP',		'TXT_KEY_IMPROVEMENT_HAN_HOUGUO_PEDIA',		'ART_DEF_IMPROVEMENT_HAN_HOUGUO',	1,						1,						20,				15,				'SP_HAN_ATLAS');

INSERT INTO Improvement_ValidTerrains
		(ImprovementType,			TerrainType)
SELECT	'IMPROVEMENT_HAN_HOUGUO',	TerrainType FROM Improvement_ValidTerrains WHERE ImprovementType = 'IMPROVEMENT_TRADING_POST'
UNION
SELECT	'IMPROVEMENT_HAN_HOUGUO',	TerrainType FROM Improvement_ValidTerrains WHERE ImprovementType = 'IMPROVEMENT_FARM';

INSERT INTO Improvement_Yields
		(ImprovementType,			YieldType,			Yield)
VALUES	('IMPROVEMENT_HAN_HOUGUO',	'YIELD_GOLD',		4),
		('IMPROVEMENT_HAN_HOUGUO',	'YIELD_CULTURE',	2);

INSERT INTO Improvement_HillsYields
		(ImprovementType,			YieldType,			Yield)
VALUES	('IMPROVEMENT_HAN_HOUGUO',	'YIELD_PRODUCTION',	2);

INSERT INTO Improvement_AdjacentMountainYieldChanges
		(ImprovementType,			YieldType,			Yield)
VALUES	('IMPROVEMENT_HAN_HOUGUO',	'YIELD_SCIENCE',	2);

INSERT INTO Improvement_AdjacentCityYields
		(ImprovementType,			YieldType,			Yield)
VALUES	('IMPROVEMENT_HAN_HOUGUO',	'YIELD_FOOD',		1);

INSERT INTO Improvement_ResourceTypes
		(ImprovementType,			ResourceType)
SELECT	'IMPROVEMENT_HAN_HOUGUO',	ResourceType
FROM	Improvement_ResourceTypes WHERE ImprovementType = 'IMPROVEMENT_CUSTOMS_HOUSE';

INSERT INTO Improvement_ResourceType_Yields
		(ImprovementType,			ResourceType,	YieldType,			Yield)
SELECT	'IMPROVEMENT_HAN_HOUGUO',	ResourceType,	'YIELD_PRODUCTION',	2
FROM	Improvement_ResourceTypes WHERE ImprovementType = 'IMPROVEMENT_CUSTOMS_HOUSE';

-- 科技加成：带 EXISTS 守卫，某科技在本环境被移除也不会报无效引用
INSERT INTO Improvement_TechYieldChanges
		(ImprovementType,			TechType,			YieldType,			Yield)
SELECT 'IMPROVEMENT_HAN_HOUGUO', 'TECH_CURRENCY', 'YIELD_GOLD', 3
WHERE EXISTS (SELECT 1 FROM Technologies WHERE Type = 'TECH_CURRENCY');

INSERT INTO Improvement_TechYieldChanges
		(ImprovementType,			TechType,			YieldType,			Yield)
SELECT 'IMPROVEMENT_HAN_HOUGUO', 'TECH_BANKING', 'YIELD_GOLD', 3
WHERE EXISTS (SELECT 1 FROM Technologies WHERE Type = 'TECH_BANKING');

INSERT INTO Improvement_TechYieldChanges
		(ImprovementType,			TechType,			YieldType,			Yield)
SELECT 'IMPROVEMENT_HAN_HOUGUO', 'TECH_ECONOMICS', 'YIELD_GOLD', 3
WHERE EXISTS (SELECT 1 FROM Technologies WHERE Type = 'TECH_ECONOMICS');

INSERT INTO Improvement_TechYieldChanges
		(ImprovementType,			TechType,			YieldType,			Yield)
SELECT 'IMPROVEMENT_HAN_HOUGUO', 'TECH_PHILOSOPHY', 'YIELD_CULTURE', 3
WHERE EXISTS (SELECT 1 FROM Technologies WHERE Type = 'TECH_PHILOSOPHY');

INSERT INTO Improvement_TechYieldChanges
		(ImprovementType,			TechType,	YieldType,	Yield)
SELECT	'IMPROVEMENT_HAN_HOUGUO',	TechType,	YieldType,	Yield
FROM	Improvement_TechYieldChanges WHERE ImprovementType = 'IMPROVEMENT_TRADING_POST' AND Yield > 0;

INSERT INTO Improvement_RouteYieldChanges
		(ImprovementType,			RouteType,			YieldType,		Yield)
VALUES	('IMPROVEMENT_HAN_HOUGUO',	'ROUTE_ROAD',		'YIELD_GOLD',	1),
		('IMPROVEMENT_HAN_HOUGUO',	'ROUTE_RAILROAD',	'YIELD_GOLD',	2);

INSERT INTO Improvement_TradeRouteYieldChanges
		(ImprovementType,			DomainType,		YieldType,		Yield)
VALUES	('IMPROVEMENT_HAN_HOUGUO',	'DOMAIN_LAND',	'YIELD_GOLD',	1);

-- 相邻：侯国 → 周围 +1 金（需 SP/MPDLL 的表）
INSERT INTO Improvement_AdjacentImprovementYieldChanges
		(ImprovementType,			OtherImprovementType,	YieldType,		Yield)
SELECT	'IMPROVEMENT_HAN_HOUGUO',	Type,					'YIELD_GOLD',	1
FROM	Improvements WHERE Type NOT LIKE 'IMPROVEMENT_POLYNESIA_CITY_%' AND Type <> 'IMPROVEMENT_INCA_CITY';

-- 相邻：周围 → 侯国 +1 生产
INSERT INTO Improvement_AdjacentImprovementYieldChanges
		(ImprovementType,			OtherImprovementType,	YieldType,			Yield)
SELECT	Type,						'IMPROVEMENT_HAN_HOUGUO',	'YIELD_PRODUCTION',	1
FROM	Improvements WHERE Type NOT LIKE 'IMPROVEMENT_POLYNESIA_CITY_%' AND Type <> 'IMPROVEMENT_INCA_CITY';

UPDATE Improvements SET ImprovementResource = 'RESOURCE_MANPOWER', ImprovementResourceQuantity = 10
WHERE Type = 'IMPROVEMENT_HAN_HOUGUO';

--==========================================================================================================================	
-- 侯国 · 政策加成（暂定，后续可整体替换）
--==========================================================================================================================	
INSERT INTO Policy_ImprovementYieldChanges
		(ImprovementType,			PolicyType,						YieldType,			Yield)
VALUES	('IMPROVEMENT_HAN_HOUGUO',	'POLICY_MILITARY_CASTE',		'YIELD_GOLD',		4),
		('IMPROVEMENT_HAN_HOUGUO',	'POLICY_CULTURAL_DIPLOMACY',	'YIELD_CULTURE',	4);
