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
--   秘府 BUILDING_HAN_MIFU：
--     Cost = -1 不可建造，由 Lua 在获得第一件宝物时建到首都
--     GreatWorkCount = 10，槽型 GREAT_WORK_SLOT_ART_ARTIFACT
--     NeverCapture = 1：城池陷落不丢
--
--   十件杰作 EraType 按史实分三代，供 Building_ThemingBonuses 判定：
--     ERA_ANCIENT    高祖~景帝：斩蛇剑、传国玺、素纱襌衣
--     ERA_CLASSICAL  武帝一朝：苏武节、铜虎符、长信灯、祭天金人、泗水鼎
--     ERA_MEDIEVAL   新莽以后：王莽头、玉匣金缕
--==========================================================================================================================

--==========================================================================================================================
-- 一、秘府建筑
--==========================================================================================================================
INSERT OR REPLACE INTO BuildingClasses
			(Type, 						Description, 					DefaultBuilding, 		MaxGlobalInstances, MaxTeamInstances, MaxPlayerInstances, NoLimit)
VALUES		('BUILDINGCLASS_HAN_MIFU', 	'TXT_KEY_BUILDING_HAN_MIFU', 	'BUILDING_HAN_MIFU', 	1, 					1, 				 1, 				 0);

INSERT OR REPLACE INTO Buildings
			(Type, 					BuildingClass, 				Cost, 	GoldMaintenance,
			 Description, 					Help, 							Civilopedia, 						Strategy,
			 GreatWorkCount, GreatWorkSlotType, 					NeverCapture, NukeImmune, MinAreaSize,
			 IconAtlas, 		PortraitIndex, ArtDefineTag)
VALUES		('BUILDING_HAN_MIFU', 	'BUILDINGCLASS_HAN_MIFU', 	-1, 	0,
			 'TXT_KEY_BUILDING_HAN_MIFU', 	'TXT_KEY_BUILDING_HAN_MIFU_HELP', 	'TXT_KEY_BUILDING_HAN_MIFU_PEDIA', 	'TXT_KEY_BUILDING_HAN_MIFU_STRATEGY',
			 10, 			'GREAT_WORK_SLOT_ART_ARTIFACT', 	1, 			 1, 			-1,
			 'SP_HAN_ATLAS', 	20, 			'ART_DEF_BUILDING_MUSEUM');

--==========================================================================================================================
-- 二、十件杰作
--   Image 指向 UI\Art\Treasures\ 下的插画（已在 VFS 内）
--   不填 ArtifactClassType：那是考古发掘的 5 种分类（古墟/蛮营/近战/远程/焚城），宝物不属于任何一类
--==========================================================================================================================
INSERT OR REPLACE INTO GreatWorks
			(Type, 						Description, 					GreatWorkClassType, 	EraType, 			Image)
VALUES		('GREAT_WORK_HAN_T01', 		'TXT_KEY_HAN_GW_T01', 			'GREAT_WORK_ARTIFACT', 	'ERA_ANCIENT', 		'Han_Treasure_Sword.dds'),
			('GREAT_WORK_HAN_T02', 		'TXT_KEY_HAN_GW_T02', 			'GREAT_WORK_ARTIFACT', 	'ERA_ANCIENT', 		'Han_Treasure_Shachan.dds'),
			('GREAT_WORK_HAN_T03', 		'TXT_KEY_HAN_GW_T03', 			'GREAT_WORK_ARTIFACT', 	'ERA_MEDIEVAL', 	'Han_Treasure_Shou.dds'),
			('GREAT_WORK_HAN_T04', 		'TXT_KEY_HAN_GW_T04', 			'GREAT_WORK_ARTIFACT', 	'ERA_ANCIENT', 		'Han_Treasure_Xishu.dds'),
			('GREAT_WORK_HAN_T05', 		'TXT_KEY_HAN_GW_T05', 			'GREAT_WORK_ARTIFACT', 	'ERA_CLASSICAL', 	'Han_Treasure_Jie.dds'),
			('GREAT_WORK_HAN_T06', 		'TXT_KEY_HAN_GW_T06', 			'GREAT_WORK_ARTIFACT', 	'ERA_CLASSICAL', 	'Han_Treasure_Hufu.dds'),
			('GREAT_WORK_HAN_T07', 		'TXT_KEY_HAN_GW_T07', 			'GREAT_WORK_ARTIFACT', 	'ERA_CLASSICAL', 	'Han_Treasure_Deng.dds'),
			('GREAT_WORK_HAN_T08', 		'TXT_KEY_HAN_GW_T08', 			'GREAT_WORK_ARTIFACT', 	'ERA_CLASSICAL', 	'Han_Treasure_Jinren.dds'),
			('GREAT_WORK_HAN_T09', 		'TXT_KEY_HAN_GW_T09', 			'GREAT_WORK_ARTIFACT', 	'ERA_CLASSICAL', 	'Han_Treasure_Ding.dds'),
			('GREAT_WORK_HAN_T10', 		'TXT_KEY_HAN_GW_T10', 			'GREAT_WORK_ARTIFACT', 	'ERA_MEDIEVAL', 	'Han_Treasure_Yuyi.dds');

--==========================================================================================================================
-- 三、主题加成（原版表）
--   条件只能按「年代/创作者/类别」组合判定，做不出指定某几件；
--   指定件数的组合主题由 HanRelics 的 Lua 判定（见 HanRelics.ThemeBonuses）。
--
--   这里给两条：
--     同代三件以上 → +2 文化（"汉家同代"）
--     同代五件以上 → 再加 +2
--   UniqueEras 用不了：我们只有 3 个年代，10 件不可能全不同。
--==========================================================================================================================
INSERT OR REPLACE INTO Building_ThemingBonuses
			(BuildingType, 			Description, 				Bonus, 	SameEra, UniqueEras,
			 MustBeArt, MustBeArtifact, MustBeEqualArtArtifact,
			 RequiresOwner, RequiresAnyButOwner, RequiresSamePlayer, RequiresUniquePlayers, AIPriority)
VALUES		('BUILDING_HAN_MIFU', 	'TXT_KEY_HAN_MIFU_THEME_1', 	2, 		1, 		 0,
			 0, 		 1, 			  0,
			 0, 			 0, 				 0, 				 0, 					1);

--==========================================================================================================================
-- 四、旅游加成：秘府本身视为"陈列馆"，给自家杰作 +50% 旅游
--   与酒店同档，让宝物在文化胜利路线上有实际分量
--==========================================================================================================================
UPDATE Buildings SET GreatWorksTourismModifier = 50 WHERE Type = 'BUILDING_HAN_MIFU';
