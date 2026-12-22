--==========================================================================================================================
-- 大汉秘府 · 十件宝物作为真杰作（Great Works）
--
--   为什么走真杰作：
--     Civ5 里只有真正的 Great_Works 才参与文化/旅游的乘算链路（CvBuildingClasses.cpp:5968）：
--       每件文化 = BASE_CULTURE_PER_GREAT_WORK(2) + 政策 GetGreatWorkYieldChange
--       城市文化 = 上式 × 该建筑杰作数 + 主题加成
--       旅游     = 建筑的 GreatWorksTourismModifier（酒店+50% / 机场+50% / 游客中心+100%）
--     Lua 直接 ChangeJONSCulture 只是加点，永远不吃这些加成。
--
--   2026-12-07 改为「美术作品」而非「文物」：
--     · 语义上宝物是艺术珍品，不是考古发掘物
--     · SP 的 CityView.lua:403 只给**非文物**注册点击回调：
--           if(greatWork.GreatWorkClassType ~= "GREAT_WORK_ARTIFACT") then
--       用 GREAT_WORK_ARTIFACT 会导致文化总览里双击杰作没有反应。
--     两条主题判定也相应从 MustBeArtifact 改为 MustBeArt。
--
--   2026-12-06 改造：一馆 → 三馆
--     原因：SP 的 CityView.lua 只用 building.GreatWorkCount 做循环上界，
--           而它的 XML 只定义了 BuildingFilledGreatWorkSlot1..4。
--           原版建筑 GreatWorkCount 最大 4，所以从未暴露；
--           秘府原来设 10 → i=4 时 Slot5 为 nil → 城市界面直接崩溃。
--     方案：拆成三座馆，每座 ≤ 4 槽，正好对应原本的三个主题：
--       洛阳武库  3 槽  汉室三宝：斩蛇剑 T01、王莽头 T03、传国玺 T04
--       麒麟阁    4 槽  武帝开边：苏武节 T05、铜虎符 T06、祭天金人 T08、泗水鼎 T09
--       尚方      3 槽  器用之美：素纱襌衣 T02、长信灯 T07、玉匣金缕 T10
--
--   十件杰作 EraType 按史实分三代，供主题判定：
--     ERA_ANCIENT    高祖~景帝：斩蛇剑、素纱襌衣、传国玺
--     ERA_CLASSICAL  武帝一朝：苏武节、铜虎符、长信灯、祭天金人、泗水鼎
--     ERA_MEDIEVAL   新莽以后：王莽头、玉匣金缕
--==========================================================================================================================

--==========================================================================================================================
-- 一、三座馆的建筑类与建筑
--   Cost = -1 不可建造，由 Lua 在获得宝物时建到首都
--   NeverCapture = 1：城池陷落不丢
--   槽型统一 GREAT_WORK_SLOT_ART_ARTIFACT（艺术与文物共用槽）
--   PortraitIndex：20 = 洛阳武库、21 = 麒麟阁、22 = 尚方
--==========================================================================================================================
INSERT OR REPLACE INTO BuildingClasses
			(Type, 						Description, 							DefaultBuilding, 			MaxGlobalInstances, MaxTeamInstances, MaxPlayerInstances, NoLimit)
VALUES		('BUILDINGCLASS_HAN_MIFU', 		'TXT_KEY_BUILDING_HAN_MIFU', 			'BUILDING_HAN_MIFU', 		1, 					1, 				 1, 				 0),
			('BUILDINGCLASS_HAN_QILIN', 	'TXT_KEY_BUILDING_HAN_QILIN', 			'BUILDING_HAN_QILIN', 		1, 					1, 				 1, 				 0),
			('BUILDINGCLASS_HAN_SHANGFANG', 'TXT_KEY_BUILDING_HAN_SHANGFANG', 		'BUILDING_HAN_SHANGFANG', 	1, 					1, 				 1, 				 0);

INSERT OR REPLACE INTO Buildings
			(Type, 					BuildingClass, 					Cost, 	GoldMaintenance,
			 Description, 						Help, 								Civilopedia, 							Strategy, 							Quote,
			 GreatWorkCount, GreatWorkSlotType, 					NeverCapture, NukeImmune, MinAreaSize,
			 IconAtlas, 		PortraitIndex, ArtDefineTag, WonderSplashImage, WonderSplashAnchor)
VALUES		('BUILDING_HAN_MIFU', 		'BUILDINGCLASS_HAN_MIFU', 		-1, 	0,
			 'TXT_KEY_BUILDING_HAN_MIFU', 		'TXT_KEY_BUILDING_HAN_MIFU_HELP', 		'TXT_KEY_BUILDING_HAN_MIFU_PEDIA', 		'TXT_KEY_BUILDING_HAN_MIFU_STRATEGY',		'TXT_KEY_BUILDING_HAN_MIFU_QUOTE',
			 3, 			'GREAT_WORK_SLOT_ART_ARTIFACT', 	1, 			 1, 			-1,
			 'SP_HAN_ATLAS', 	20, 			'MUSEUM', 	'Han_MifuSplash.dds', 'C,T'),
			('BUILDING_HAN_QILIN', 		'BUILDINGCLASS_HAN_QILIN', 		-1, 	0,
			 'TXT_KEY_BUILDING_HAN_QILIN', 		'TXT_KEY_BUILDING_HAN_QILIN_HELP', 		'TXT_KEY_BUILDING_HAN_QILIN_PEDIA', 	'TXT_KEY_BUILDING_HAN_QILIN_STRATEGY',		'TXT_KEY_BUILDING_HAN_QILIN_QUOTE',
			 4, 			'GREAT_WORK_SLOT_ART_ARTIFACT', 	1, 			 1, 			-1,
			 'SP_HAN_ATLAS', 	21, 			'MUSEUM', 	'Han_QilinSplash.dds', 'C,T'),
			('BUILDING_HAN_SHANGFANG', 	'BUILDINGCLASS_HAN_SHANGFANG', 	-1, 	0,
			 'TXT_KEY_BUILDING_HAN_SHANGFANG', 	'TXT_KEY_BUILDING_HAN_SHANGFANG_HELP', 	'TXT_KEY_BUILDING_HAN_SHANGFANG_PEDIA', 'TXT_KEY_BUILDING_HAN_SHANGFANG_STRATEGY',		'TXT_KEY_BUILDING_HAN_SHANGFANG_QUOTE',
			 3, 			'GREAT_WORK_SLOT_ART_ARTIFACT', 	1, 			 1, 			-1,
			 'SP_HAN_ATLAS', 	22, 			'MUSEUM', 	'Han_ShangfangSplash.dds', 'C,T');

--==========================================================================================================================
-- 二、十件杰作
--   Image 指向 UI\Art\Treasures\ 下的插画（已在 VFS 内）
--   类别用 GREAT_WORK_ART（美术作品）：SP 的文化总览只给非文物注册点击
--==========================================================================================================================
INSERT OR REPLACE INTO GreatWorks
			(Type, 						Description, 					GreatWorkClassType, 	EraType, 			Image)
VALUES		('GREAT_WORK_HAN_T01', 		'TXT_KEY_HAN_GW_T01', 			'GREAT_WORK_ART', 		'ERA_ANCIENT', 		'Han_Treasure_Sword.dds'),
			('GREAT_WORK_HAN_T02', 		'TXT_KEY_HAN_GW_T02', 			'GREAT_WORK_ART', 		'ERA_ANCIENT', 		'Han_Treasure_Shachan.dds'),
			('GREAT_WORK_HAN_T03', 		'TXT_KEY_HAN_GW_T03', 			'GREAT_WORK_ART', 		'ERA_MEDIEVAL', 	'Han_Treasure_Shou.dds'),
			('GREAT_WORK_HAN_T04', 		'TXT_KEY_HAN_GW_T04', 			'GREAT_WORK_ART', 		'ERA_ANCIENT', 		'Han_Treasure_Xishu.dds'),
			('GREAT_WORK_HAN_T05', 		'TXT_KEY_HAN_GW_T05', 			'GREAT_WORK_ART', 		'ERA_CLASSICAL', 	'Han_Treasure_Jie.dds'),
			('GREAT_WORK_HAN_T06', 		'TXT_KEY_HAN_GW_T06', 			'GREAT_WORK_ART', 		'ERA_CLASSICAL', 	'Han_Treasure_Hufu.dds'),
			('GREAT_WORK_HAN_T07', 		'TXT_KEY_HAN_GW_T07', 			'GREAT_WORK_ART', 		'ERA_CLASSICAL', 	'Han_Treasure_Deng.dds'),
			('GREAT_WORK_HAN_T08', 		'TXT_KEY_HAN_GW_T08', 			'GREAT_WORK_ART', 		'ERA_CLASSICAL', 	'Han_Treasure_Jinren.dds'),
			('GREAT_WORK_HAN_T09', 		'TXT_KEY_HAN_GW_T09', 			'GREAT_WORK_ART', 		'ERA_CLASSICAL', 	'Han_Treasure_Ding.dds'),
			('GREAT_WORK_HAN_T10', 		'TXT_KEY_HAN_GW_T10', 			'GREAT_WORK_ART', 		'ERA_MEDIEVAL', 	'Han_Treasure_Yuyi.dds');

--==========================================================================================================================
-- 三、主题加成
--   麒麟阁：4 件同代 → SameEra
--   尚方：3 件三代全不同 → UniqueEras
--   洛阳武库：2 ancient + 1 medieval，原版表做不出「集齐指定三件」，
--             仍由 HanRelics 的 Lua 判定（见 HanRelics.THEMES）
--   注意：类别已改为美术作品，故用 MustBeArt=1 而不是 MustBeArtifact=1
--==========================================================================================================================
INSERT OR REPLACE INTO Building_ThemingBonuses
			(BuildingType, 			Description, 					Bonus, 	SameEra, UniqueEras,
			 MustBeArt, MustBeArtifact, MustBeEqualArtArtifact,
			 RequiresOwner, RequiresAnyButOwner, RequiresSamePlayer, RequiresUniquePlayers, AIPriority)
VALUES		('BUILDING_HAN_QILIN', 		'TXT_KEY_HAN_QILIN_THEME_1', 	3, 		1, 		 0,
			 1, 		 0, 			  0,
			 0, 			 0, 				 0, 				 0, 					1),
			('BUILDING_HAN_SHANGFANG', 	'TXT_KEY_HAN_SHANGFANG_THEME_1', 3, 		0, 		 1,
			 1, 		 0, 			  0,
			 0, 			 0, 				 0, 				 0, 					1);

--==========================================================================================================================
-- 四、旅游加成：三馆都视为"陈列馆"，给自家杰作 +50% 旅游
--==========================================================================================================================
UPDATE Buildings SET GreatWorksTourismModifier = 50
WHERE Type IN ('BUILDING_HAN_MIFU', 'BUILDING_HAN_QILIN', 'BUILDING_HAN_SHANGFANG');

--==========================================================================================================================
-- 五、宝物收集规则：宝物 ↔ 建筑绑定、主题文化
--==========================================================================================================================
INSERT OR REPLACE INTO PlayerRelics
    (Type, CivType, ChronicleType, CounterType)
SELECT 'HAN_RELICS', 'CIVILIZATION_SP_HAN', 'HAN_CHRONICLE', 'HAN_RELICS';

INSERT OR REPLACE INTO PlayerRelic_Items
    (RelicType, ItemType, SortOrder, ThemeType, BuildingType, SlotIndex, GreatWorkType)
VALUES
    ('HAN_RELICS', 'T01', 0, 'SANBAO',  'BUILDING_HAN_MIFU',      0, 'GREAT_WORK_HAN_T01'),
    ('HAN_RELICS', 'T03', 1, 'SANBAO',  'BUILDING_HAN_MIFU',      1, 'GREAT_WORK_HAN_T03'),
    ('HAN_RELICS', 'T04', 2, 'SANBAO',  'BUILDING_HAN_MIFU',      2, 'GREAT_WORK_HAN_T04'),
    ('HAN_RELICS', 'T05', 3, 'KAIBIAN', 'BUILDING_HAN_QILIN',     0, 'GREAT_WORK_HAN_T05'),
    ('HAN_RELICS', 'T06', 4, 'KAIBIAN', 'BUILDING_HAN_QILIN',     1, 'GREAT_WORK_HAN_T06'),
    ('HAN_RELICS', 'T08', 5, 'KAIBIAN', 'BUILDING_HAN_QILIN',     2, 'GREAT_WORK_HAN_T08'),
    ('HAN_RELICS', 'T09', 6, 'KAIBIAN', 'BUILDING_HAN_QILIN',     3, 'GREAT_WORK_HAN_T09'),
    ('HAN_RELICS', 'T02', 7, 'QYONG',   'BUILDING_HAN_SHANGFANG', 0, 'GREAT_WORK_HAN_T02'),
('HAN_RELICS', 'T07', 8, 'QYONG',   'BUILDING_HAN_SHANGFANG', 1, 'GREAT_WORK_HAN_T07'),
('HAN_RELICS', 'T10', 9, 'QYONG',   'BUILDING_HAN_SHANGFANG', 2, 'GREAT_WORK_HAN_T10');

UPDATE PlayerRelic_Items SET CreatorKey = 'TXT_KEY_HAN_GW_CREATOR'
WHERE RelicType = 'HAN_RELICS';

INSERT OR REPLACE INTO PlayerRelic_Themes
    (RelicType, ThemeType, SortOrder, NameKey, DescriptionKey, Culture, EngineTheming)
VALUES
    ('HAN_RELICS', 'SANBAO',  0, 'TXT_KEY_HAN_THEME_SANBAO_NAME',  'TXT_KEY_HAN_THEME_SANBAO',  4, 0),
    ('HAN_RELICS', 'KAIBIAN', 1, 'TXT_KEY_HAN_THEME_KAIBIAN_NAME', 'TXT_KEY_HAN_THEME_KAIBIAN', 3, 1),
    ('HAN_RELICS', 'QYONG',   2, 'TXT_KEY_HAN_THEME_QYONG_NAME',   'TXT_KEY_HAN_THEME_QYONG',   3, 1);

INSERT OR REPLACE INTO PlayerRelic_Yields
    (RelicType, Scope, ApplyTo, YieldType, Value)
VALUES
    ('HAN_RELICS', 'SANBAO',   'PLAYER',   'YIELD_FAITH',              2),
    ('HAN_RELICS', 'KAIBIAN',  'PLAYER',   'YIELD_SCIENCE',            2),
    ('HAN_RELICS', 'KAIBIAN',  'PLAYER',   'YIELD_GOLDEN_AGE_POINTS',  2),
    ('HAN_RELICS', 'QYONG',    'PLAYER',   'YIELD_SCIENCE',            2),
    ('HAN_RELICS', 'QYONG',    'PLAYER',   'YIELD_GOLD',               3),
    ('HAN_RELICS', 'COMPLETE', 'BUILDING', 'YIELD_CULTURE',            1),
    ('HAN_RELICS', 'COMPLETE', 'BUILDING', 'YIELD_SCIENCE',            1);

INSERT OR REPLACE INTO PlayerRelic_Effects
    (RelicType, Scope, ExtraHappiness, GreatPeopleRateModifier, BuildingClassTourismModifier)
VALUES
    ('HAN_RELICS', 'SANBAO',   1, 10, 0),
    ('HAN_RELICS', 'COMPLETE', 2, 15, 50);

--==========================================================================================================================
-- 六、显示用假政策：三馆主题 / 十件齐藏（只用于建筑 tooltip 提示，不实际授予）
--==========================================================================================================================
INSERT OR REPLACE INTO Policies (Type, Description, Dummy)
VALUES
    ('POLICY_SP_HAN_RELIC_SANBAO', 'TXT_KEY_HAN_THEME_SANBAO_NAME', 0),
    ('POLICY_SP_HAN_RELIC_KAIBIAN', 'TXT_KEY_HAN_THEME_KAIBIAN_NAME', 0),
    ('POLICY_SP_HAN_RELIC_QYONG', 'TXT_KEY_HAN_THEME_QYONG_NAME', 0),
    ('POLICY_SP_HAN_RELIC_COMPLETE', 'TXT_KEY_POLICY_SP_HAN_RELIC_COMPLETE', 0);

INSERT OR REPLACE INTO Policy_BuildingClassYieldChanges
    (PolicyType, BuildingClassType, YieldType, YieldChange)
VALUES
    ('POLICY_SP_HAN_RELIC_SANBAO', 'BUILDINGCLASS_HAN_MIFU', 'YIELD_CULTURE', 4),
    ('POLICY_SP_HAN_RELIC_SANBAO', 'BUILDINGCLASS_HAN_MIFU', 'YIELD_FAITH', 2),
    ('POLICY_SP_HAN_RELIC_KAIBIAN', 'BUILDINGCLASS_HAN_QILIN', 'YIELD_CULTURE', 3),
    ('POLICY_SP_HAN_RELIC_KAIBIAN', 'BUILDINGCLASS_HAN_QILIN', 'YIELD_SCIENCE', 2),
    ('POLICY_SP_HAN_RELIC_KAIBIAN', 'BUILDINGCLASS_HAN_QILIN', 'YIELD_GOLDEN_AGE_POINTS', 2),
    ('POLICY_SP_HAN_RELIC_QYONG', 'BUILDINGCLASS_HAN_SHANGFANG', 'YIELD_CULTURE', 3),
    ('POLICY_SP_HAN_RELIC_QYONG', 'BUILDINGCLASS_HAN_SHANGFANG', 'YIELD_SCIENCE', 2),
    ('POLICY_SP_HAN_RELIC_QYONG', 'BUILDINGCLASS_HAN_SHANGFANG', 'YIELD_GOLD', 3),
    ('POLICY_SP_HAN_RELIC_COMPLETE', 'BUILDINGCLASS_HAN_MIFU', 'YIELD_CULTURE', 1),
    ('POLICY_SP_HAN_RELIC_COMPLETE', 'BUILDINGCLASS_HAN_MIFU', 'YIELD_SCIENCE', 1),
    ('POLICY_SP_HAN_RELIC_COMPLETE', 'BUILDINGCLASS_HAN_QILIN', 'YIELD_CULTURE', 1),
    ('POLICY_SP_HAN_RELIC_COMPLETE', 'BUILDINGCLASS_HAN_QILIN', 'YIELD_SCIENCE', 1),
    ('POLICY_SP_HAN_RELIC_COMPLETE', 'BUILDINGCLASS_HAN_SHANGFANG', 'YIELD_CULTURE', 1),
    ('POLICY_SP_HAN_RELIC_COMPLETE', 'BUILDINGCLASS_HAN_SHANGFANG', 'YIELD_SCIENCE', 1);

INSERT OR REPLACE INTO Policy_BuildingClassHappiness (PolicyType, BuildingClassType, Happiness)
VALUES ('POLICY_SP_HAN_RELIC_SANBAO', 'BUILDINGCLASS_HAN_MIFU', 1);

INSERT OR REPLACE INTO Policy_BuildingClassTourismModifiers (PolicyType, BuildingClassType, TourismModifier)
VALUES
    ('POLICY_SP_HAN_RELIC_COMPLETE', 'BUILDINGCLASS_HAN_MIFU', 50),
    ('POLICY_SP_HAN_RELIC_COMPLETE', 'BUILDINGCLASS_HAN_QILIN', 50),
    ('POLICY_SP_HAN_RELIC_COMPLETE', 'BUILDINGCLASS_HAN_SHANGFANG', 50);
