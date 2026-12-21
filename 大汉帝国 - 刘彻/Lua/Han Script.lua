-- Han Script
-- Author: dzs2311
-- DateCreated: 2023/5/20 17:58:37
--------------------------------------------------------------
include("FLuaVector.lua")
-- SP Code
include("UtilityFunctions")
include("HanChronicleData")
include("HanMeritData")
include("HanCivGate")
include("HanChroniclePolicies")
include("HanRelics")
include("HanHou")
-- 单位晋升效果弹字桥（原 UI/HanEffectBridge.lua）
--==========================================================================================================================
-- 汉 MOD · 效果弹字桥（仅 UI）
--   MPDLL 完成单位晋升效果结算后触发事件，本文件只负责显示弹字，不参与任何玩法逻辑。
--==========================================================================================================================

local EFFECT_RESEARCH = 1
local EFFECT_MOVES = 2

local function ActiveHuman(iPlayer)
	local p = Players[iPlayer]
	return p ~= nil and p:IsHuman() and iPlayer == Game.GetActivePlayer()
end

local function PopupAt(iX, iY, text)
	if not text or text == "" then return end
	local hex = ToHexFromGrid(Vector2(iX, iY))
	Events.AddPopupTextEvent(HexToWorld(hex), text)
end

if GameEvents and GameEvents.UnitPromotionTurnYield then
	GameEvents.UnitPromotionTurnYield.Add(function(iPlayer, iUnit, iYieldType, iAmount, iX, iY)
		if not ActiveHuman(iPlayer) or (iAmount or 0) == 0 then return end
		local text = nil
		if iYieldType == GameInfoTypes.YIELD_GOLD then
			text = Locale.ConvertTextKey("[COLOR_YIELD_GOLD]+{1_Num}[ENDCOLOR][ICON_GOLD]", iAmount)
		elseif iYieldType == GameInfoTypes.YIELD_CULTURE then
			text = Locale.ConvertTextKey("[COLOR_MAGENTA]+{1_Num}[ENDCOLOR][ICON_CULTURE]", iAmount)
		elseif iYieldType == GameInfoTypes.YIELD_FAITH then
			text = Locale.ConvertTextKey("+{1_Num}[ICON_PEACE]", iAmount)
		end
		PopupAt(iX, iY, text)
	end)
end

if GameEvents and GameEvents.UnitPromotionBattleEffect then
	GameEvents.UnitPromotionBattleEffect.Add(function(iPlayer, iUnit, iEffectType, iAmount, iX, iY)
		if not ActiveHuman(iPlayer) or (iAmount or 0) == 0 then return end
		local text = nil
		if iEffectType == EFFECT_RESEARCH then
			text = Locale.ConvertTextKey("[COLOR_RESEARCH_STORED]+{1_Num}[ENDCOLOR][ICON_RESEARCH]", iAmount)
		elseif iEffectType == EFFECT_MOVES then
			text = Locale.ConvertTextKey("+{1_Num}[ICON_MOVES]", iAmount)
		end
		PopupAt(iX, iY, text)
	end)
end

if GameEvents and GameEvents.UnitPromotionRangeAttackEffect then
	GameEvents.UnitPromotionRangeAttackEffect.Add(function(iPlayer, iUnit, iX, iY, iAmount, iYieldType)
		if not ActiveHuman(iPlayer) or (iAmount or 0) == 0 then return end
		local text = nil
		if iYieldType == GameInfoTypes.YIELD_GOLD then
			text = Locale.ConvertTextKey("[COLOR_YIELD_GOLD]+{1_Num}[ENDCOLOR][ICON_GOLD]", iAmount)
		elseif iYieldType == GameInfoTypes.YIELD_CULTURE then
			text = Locale.ConvertTextKey("[COLOR_MAGENTA]+{1_Num}[ENDCOLOR][ICON_CULTURE]", iAmount)
		else
			text = Locale.ConvertTextKey("+{1_Num}[ICON_PEACE]", iAmount)
		end
		PopupAt(iX, iY, text)
	end)
end

print("[Han] EffectBridge loaded")
--------------------------------------------------------------
-- 汉文明判定（含 AI 汉）：都护府等机制只对汉文明生效，
-- 避免其它文明占领带 BUILDING_DUHU 的城市后继续吃汉的都护府收益/城防。
local function IsHanCivPlayer(iPlayer)
	local p = Players[iPlayer]
	if p == nil or not p:IsAlive() then return false end
	local ok, v = pcall(function()
		return p:GetCivilizationType() == GameInfoTypes.CIVILIZATION_SP_HAN
	end)
	return ok and v == true
end
--------------------------------------------------------------
--------------------------------------------------------------
-- 文明过回合
--------------------------------------------------------------
-- function HanOnPlayerDoTurn(playerID)
-- 	local player = Players[playerID]

-- 	if player == nil or player:IsBarbarian() or player:IsMinorCiv() then
--     	return
-- 	end

-- 	local pEraType = player:GetCurrentEra()
-- 	local pEraID = GameInfo.Eras[pEraType].ID
-- 	local pCapital = player:GetCapitalCity()

-- end
-- GameEvents.PlayerDoTurn.Add(HanOnPlayerDoTurn)
--------------------------------------------------------------
-- 发现城邦
--------------------------------------------------------------
function HanTeamMeetHook (eTeamMet, eTeamMoving)
	local pPlayerMoving
	for iPlayer = 0, GameDefines.MAX_CIV_PLAYERS - 1, 1 do
		local pPlayer = Players[iPlayer]
		if(pPlayer:GetTeam() == eTeamMoving) then
			pPlayerMoving = pPlayer
		end
	end
	
	local pPlayerMet
	for iPlayer = 0, GameDefines.MAX_CIV_PLAYERS - 1, 1 do
		local pPlayer = Players[iPlayer]
		if(pPlayer:GetTeam() == eTeamMet) then
			pPlayerMet = pPlayer
		end
	end

    -- 文明被城邦发现
    if(pPlayerMet ~= nil and (pPlayerMet:GetCivilizationType() == GameInfoTypes.CIVILIZATION_SP_HAN)) then
        if (Teams[eTeamMoving] ~= nil and Teams[eTeamMoving]:IsMinorCiv()) then
			-- 城邦没有见过其他主要文明
			local bFirstMajorCiv = true
			for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1, 1 do
				local pPlayer = Players[iPlayer]
				if (iPlayer ~= pPlayerMet:GetID() and pPlayer:IsAlive() and not pPlayer:IsMinorCiv() 
				and Teams[eTeamMoving]:IsHasMet(pPlayer:GetTeam())) 
				then
					bFirstMajorCiv = false
					break
				end
			end
			-- 汉文明加关系
			if (bFirstMajorCiv) then
				pPlayerMoving:ChangeMinorCivFriendshipWithMajor(pPlayerMet:GetID(), 200)		----增加200点关系
				if pPlayerMet:IsHuman() then
					local citystateCapital = pPlayerMoving:GetCapitalCity()	---获取城邦的首都
					if citystateCapital ~= nil then
						pPlayerMet:AddNotification(NotificationTypes.NOTIFICATION_MINOR_QUEST, 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_2") , 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_1"), 
						citystateCapital:GetX(), citystateCapital:GetY())
					else
						pPlayerMet:AddNotification(NotificationTypes.NOTIFICATION_MINOR_QUEST, 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_2") , 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_1"), -1,-1)
					end
				end
			end
        end
    end

    -- 文明发现城邦
    if (pPlayerMoving ~= nil and (pPlayerMoving:GetCivilizationType() == GameInfoTypes.CIVILIZATION_SP_HAN)) then
	    if (Teams[eTeamMet] ~= nil and Teams[eTeamMet]:IsMinorCiv()) then
			-- 城邦没有见过其他主要文明
			local bFirstMajorCiv = true
			for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1, 1 do
				local pPlayer = Players[iPlayer]
				if (iPlayer ~= pPlayerMoving:GetID() and pPlayer:IsAlive() and not pPlayer:IsMinorCiv() 
				and Teams[eTeamMet]:IsHasMet(pPlayer:GetTeam())) 
				then
					bFirstMajorCiv = false
					break
				end
			end
			-- 汉文明加关系
			if (bFirstMajorCiv) then
				pPlayerMet:ChangeMinorCivFriendshipWithMajor(pPlayerMoving:GetID(), 200)		----增加200点关系
				if pPlayerMoving:IsHuman() then
					local citystateCapital = pPlayerMet:GetCapitalCity()	---获取城邦的首都
					if citystateCapital ~= nil then
						pPlayerMoving:AddNotification(NotificationTypes.NOTIFICATION_MINOR_QUEST, 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_2") , 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_1"), 
						citystateCapital:GetX(), citystateCapital:GetY())
					else
						pPlayerMoving:AddNotification(NotificationTypes.NOTIFICATION_MINOR_QUEST, 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_2") , 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_1"), -1,-1)
					end
				end
			end
	    end
	end
end
GameEvents.TeamMeet.Add(HanTeamMeetHook)
--------------------------------------------------------------
-- 完成城邦任务
--------------------------------------------------------------
function HanPlayerCompletedMinorCivQuest(iMajor, iMinor, iQuestType, iStartTurn, iOldInfluence, iNewInfluence) 
	local pPlayer = Players[iMajor]
	local civPlayer = Players[iMinor]
	if pPlayer == nil or civPlayer == nil or pPlayer:IsMinorCiv() or pPlayer:IsBarbarian() then
	 	return
	end

	if pPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_SP_HAN"] then
		-- 完成城邦任务送乌孙弓骑兵
		local capCity = pPlayer:GetCapitalCity()
		if capCity ~= nil then
			local unitType = GameInfoTypes["UNIT_HAN_VASSAL_MOUNTEDXBOW"]
			local plotX = capCity:GetX()
			local plotY = capCity:GetY()
			
			local NewUnit = pPlayer:InitUnit(unitType, plotX, plotY, GameInfoTypes.UNITAI_ATTACK)
			if NewUnit then
				NewUnit:JumpToNearestValidPlot()
				local domainLandID = GameInfoTypes["DOMAIN_LAND"]
				local LANDTotal =  capCity:GetFreeExperience() + capCity:GetDomainFreeExperience(domainLandID)
				NewUnit:ChangeExperience(LANDTotal)
			end
		end
	end


end
GameEvents.PlayerCompletedQuest.Add(HanPlayerCompletedMinorCivQuest)
--------------------------------------------------------------
--==========================================================================================================================
-- 都护府：管辖范围（v1 无状态；面板与建造判定共用）
--==========================================================================================================================
g_DuhuCfg = {
	baseRange            = 10,  -- 兼容回退值（通用接口不可用时使用）
	rangePatronage       = 1,   -- 兼容回退值
	rangePatronageDone   = 1,   -- 兼容回退值
	-- rangeYumenPass   = 1,    -- TODO 玉门关（国家奇观）建成后 +1：等奇观做好再启用
	-- rangeYear        = 1,    -- TODO 公元前 60 年（汉宣帝设西域都护府）+1：等大汉编年系统做完再接
}

-- 返回该都护府城当前的管辖距离
function HanDuhuRange(iPlayer, iCity)
	local cfg = g_DuhuCfg
	local player = Players[iPlayer]
	if player ~= nil and player.GetBuildingCityAuraRange then
		local ok, range = pcall(function() return player:GetBuildingCityAuraRange("HAN_DUHU") end)
		if ok and range and range > 0 then return range end
	end
	local iRange = cfg.baseRange
	if player == nil then return iRange end
	if player:HasPolicy(GameInfoTypes.POLICY_PATRONAGE) then
		iRange = iRange + cfg.rangePatronage
	end
	if player:HasPolicy(GameInfoTypes.POLICY_PATRONAGE_FINISHER) then
		iRange = iRange + cfg.rangePatronageDone
	end
	return iRange
end

--==========================================================================================================================
-- UB：都护府
--==========================================================================================================================
--------------------------------------------------------------
-- 统计文明的城邦盟友及各城邦盟友的人口数量\关系\单位数\单元格数
--------------------------------------------------------------
function Han_AllyCityStateData(playerID)
	local g_MinorCivsAndPopWithMajor = {};

	local player = Players[playerID];

	if (not player:IsAlive()) then return end;
	if player:IsMinorCiv() or player:GetMinorAllyCount() < 1 then return false end
	local index = 1;
	if not (player:IsMinorCiv() or player:IsBarbarian()) then
		for iCS = GameDefines.MAX_MAJOR_CIVS, GameDefines.MAX_PLAYERS-2, 1 do
			if  Players[iCS]:IsAlive() and Players[iCS]:IsMinorCiv()
			and Players[iCS]:GetAlly() ~= -1 and Players[Players[iCS]:GetAlly()]:IsAlive()
			and Players[iCS]:GetAlly() == playerID
			then
				local CityPop = Players[iCS]:GetTotalPopulation()
				local iFriendShip = Players[iCS]:GetMinorCivFriendshipWithMajor(playerID)
				local numUnits = Players[iCS]:GetNumUnits()
				local numPlots = Players[iCS]:GetNumPlots()
				g_MinorCivsAndPopWithMajor[index] = {iCS, CityPop, iFriendShip, numUnits, numPlots}
				index = index + 1
			end
		end
		if index == 1 then
			return false
		end
	end

	return g_MinorCivsAndPopWithMajor;
end
--------------------------------------------------------------
-- 都护府建造城市限制
--------------------------------------------------------------
function HanUB(iPlayer, iCity, iBuilding)
	if iBuilding ~= GameInfoTypes.BUILDING_DUHU then return true end

	local pPlayer = Players[iPlayer]
	local pCity = pPlayer and pPlayer:GetCityByID(iCity)
	if pCity == nil then return true end

	-- 首都不设都护府；傀儡城也不设（傀儡无外交与基建自主权）
	if pCity:IsCapital() then return false end
	if pCity:IsPuppet() then return false end

	-- 本城管辖范围内必须有城邦首都（范围随政策/奇观/纪年变化）
	local iRange = HanDuhuRange(iPlayer, iCity)
	for iCS = GameDefines.MAX_MAJOR_CIVS, GameDefines.MAX_PLAYERS - 2, 1 do
		local pCS = Players[iCS]
		if pCS ~= nil and pCS:IsAlive() and pCS:IsMinorCiv() then
			local pCap = pCS:GetCapitalCity()
			if pCap ~= nil then
				local d = Map.PlotDistance(pCity:GetX(), pCity:GetY(), pCap:GetX(), pCap:GetY())
				if d <= iRange then
					return true
				end
			end
		end
	end
	return false
end
GameEvents.CityCanConstruct.Add(HanUB)
--------------------------------------------------------------
-- 都护府：产出结算由 MPDLL 的 BuildingCityAura 规则计算并发放；
-- 这里只保留 Lua 侧的触发入口、弹字和旧建筑清理。
--==========================================================================================================================
-- 傀儡城不该有都护府：发现就清掉（老存档可能带一个）
function HanDuhuCleanPuppetDuhu(iPlayer)
	local player = Players[iPlayer]
	if player == nil then return end
	if not IsHanCivPlayer(iPlayer) then return end
	local iDuhuB = GameInfoTypes.BUILDING_DUHU
	if iDuhuB == nil then return end
	for pCity in player:Cities() do
		if pCity:IsPuppet() and pCity:IsHasBuilding(iDuhuB) then
			pCity:SetNumRealBuilding(iDuhuB, 0)
			print("[Han] 已清除傀儡城上的都护府：" .. Locale.ConvertTextKey(pCity:GetName()))
		end
	end
end

-- 旧存档里遗留的两个效果载体建筑：效果已改由 DLL 直接修正，这里清掉旧实例。
function HanDuhuCleanLegacyBuildings(iPlayer)
	local player = Players[iPlayer]
	if player == nil then return end
	local iUpkeep = GameInfoTypes["BUILDING_HAN_DUHU_UPKEEP"]
	local iGuard = GameInfoTypes["BUILDING_HAN_DUHU_GUARD"]
	for pCity in player:Cities() do
		for _, iB in ipairs({ iUpkeep, iGuard }) do
			if iB ~= nil then
				local ok, n = pcall(function() return pCity:GetNumRealBuilding(iB) end)
				if ok and n and n > 0 then
					pCity:SetNumRealBuilding(iB, 0)
					pcall(function() pCity:UpdateStrengthValue() end)
				end
			end
		end
	end
end

function HanDuhuDoTurn(iPlayer)
	if not IsHanCivPlayer(iPlayer) then return end
	HanDuhuCleanPuppetDuhu(iPlayer)
	HanDuhuCleanLegacyBuildings(iPlayer)
	HanDuhuRefreshGuard(iPlayer)
end

-- 都护城防已由 DLL 直接计算；这里只让目标城市的战力缓存立即重算。
function HanDuhuRefreshGuard(iPlayer)
	local player = Players[iPlayer]
	if player == nil or not player.RefreshBuildingCityAuraDefense then return end
	pcall(function() player:RefreshBuildingCityAuraDefense("HAN_DUHU") end)
end

-- 产出触发（保持原有“建筑/训练/买地完成时结算一次”的节奏）
function HanCityProcessCompleted(iPlayer, iCity)
	local player = Players[iPlayer]
	if player == nil or not player:IsAlive() then return end
	if player.GrantBuildingCityAuraYields then
		player:GrantBuildingCityAuraYields("HAN_DUHU", iCity)
	end
end
GameEvents.CityTrained.Add(HanCityProcessCompleted)
GameEvents.CityConstructed.Add(HanCityProcessCompleted)
GameEvents.CityBoughtPlot.Add(HanCityProcessCompleted)

-- 弹字：DLL 结算并发放后触发
local function HanOnBuildingCityAuraYields(iPlayer, iCity, iCulture, iFood, iProd, iSci, iGold, iSlices, iPups)
	if iPlayer ~= Game.GetActivePlayer() then return end
	local player = Players[iPlayer]
	local city = player and player:GetCityByID(iCity)
	if city == nil then return end
	if (iSlices or 0) == 0 and (iPups or 0) == 0 then return end
	local parts = {}
	if (iSlices or 0) > 0 then
		parts[#parts + 1] = "[COLOR_MAGENTA]+" .. iCulture .. "[ENDCOLOR][ICON_CULTURE]"
		parts[#parts + 1] = "[COLOR_YIELD_FOOD]+" .. iFood .. "[ENDCOLOR][ICON_FOOD]"
		parts[#parts + 1] = "[COLOR_CITY_BROWN]+" .. iProd .. "[ENDCOLOR][ICON_PRODUCTION]"
	end
	if (iPups or 0) > 0 then
		parts[#parts + 1] = "[COLOR_YIELD_SCIENCE]+" .. iSci .. "[ENDCOLOR][ICON_RESEARCH]"
		parts[#parts + 1] = "[COLOR_YIELD_GOLD]+" .. iGold .. "[ENDCOLOR][ICON_GOLD]"
	end
	local hex = ToHexFromGrid(Vector2(city:GetX(), city:GetY()))
	Events.AddPopupTextEvent(HexToWorld(hex), table.concat(parts, "[NEWLINE]"))
end
if GameEvents.BuildingCityAuraYieldsGranted ~= nil then
	GameEvents.BuildingCityAuraYieldsGranted.Add(HanOnBuildingCityAuraYields)
end

-- 旧存档清理：非汉城市上的都护府、旧维护费/守备建筑
Events.LoadScreenClose.Add(function()
	local iDuhuB = GameInfoTypes.BUILDING_DUHU
	for i = 0, GameDefines.MAX_PLAYERS - 1 do
		local p = Players[i]
		if p ~= nil and p:IsAlive() then
			if p:IsMajorCiv() and not IsHanCivPlayer(i) and iDuhuB ~= nil then
				for pCity in p:Cities() do
					if pCity:IsHasBuilding(iDuhuB) then
						pCity:SetNumRealBuilding(iDuhuB, 0)
					end
				end
			end
			HanDuhuCleanLegacyBuildings(i)
		end
	end
end)

-- 城市被占领后不保留都护府
GameEvents.CityCaptureComplete.Add(function(iOldOwner, bIsCapital, iX, iY, iNewOwner)
	local iDuhuB = GameInfoTypes.BUILDING_DUHU
	if iDuhuB ~= nil and iOldOwner ~= iNewOwner then
		local plot = Map.GetPlot(iX, iY)
		local city = plot and plot:GetPlotCity()
		if city ~= nil and city:GetOwner() == iNewOwner and city:IsHasBuilding(iDuhuB) then
			city:SetNumRealBuilding(iDuhuB, 0)
		end
	end
end)

GameEvents.CityConstructed.Add(function(iPlayer)
	HanDuhuRefreshGuard(iPlayer)
end)
GameEvents.PlayerAdoptPolicy.Add(function(iPlayer)
	HanDuhuRefreshGuard(iPlayer)
end)
GameEvents.TeamMeet.Add(function()
	HanDuhuRefreshGuard(Game.GetActivePlayer())
end)
GameEvents.UnitSetXY.Add(function(iPlayer)
	if iPlayer == Game.GetActivePlayer() then
		HanDuhuRefreshGuard(iPlayer)
	end
end)
if GameEvents.CityPuppeted ~= nil then
	GameEvents.CityPuppeted.Add(function(iPlayer)
		if iPlayer == nil or type(iPlayer) ~= "number" then return end
		HanDuhuRefreshGuard(iPlayer)
		if iPlayer == Game.GetActivePlayer() then
			HanDuhuRefreshGuard(iPlayer)
		end
	end)
end
-- 攻占弹窗选傀儡的路径不一定抛 CityPuppeted，保留 UI 兜底刷新。
if Events.SerialEventGameMessagePopupProcessed ~= nil then
	Events.SerialEventGameMessagePopupProcessed.Add(function()
		HanDuhuRefreshGuard(Game.GetActivePlayer())
	end)
end
if Events.SerialEventCityScreenDirty ~= nil then
	Events.SerialEventCityScreenDirty.Add(function()
		HanDuhuRefreshGuard(Game.GetActivePlayer())
	end)
end
Events.ActivePlayerTurnStart.Add(function()
	HanDuhuRefreshGuard(Game.GetActivePlayer())
end)
GameEvents.CityCaptureComplete.Add(function(iOldOwner, bIsCapital, iX, iY, iNewOwner)
	HanDuhuRefreshGuard(iOldOwner)
	if iNewOwner ~= iOldOwner then
		HanDuhuRefreshGuard(iNewOwner)
	end
end)
Events.LoadScreenClose.Add(function()
	for i = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		HanDuhuRefreshGuard(i)
	end
end)

GameEvents.PlayerDoTurn.Add(HanDuhuDoTurn)

--==========================================================================================================================
-- 大汉编年：事件计数（签名以本机 MPDLL 源码为准）
--==========================================================================================================================
local function HanChronicleTarget(iPlayer)
	local p = Players[iPlayer]
	if not p or not p:IsAlive() or not p:IsHuman() then return false end
	if iPlayer ~= Game.GetActivePlayer() then return false end
	return p:GetCivilizationType() == GameInfoTypes.CIVILIZATION_SP_HAN
end

local function HanChronicleBump(key, n, ctx)
	-- ctx = 相关对象名（城市/奇观/伟人），写进年表供长卷显示
	if not HanChronicleData.AddCounter(key, n or 1, ctx) then
		print("[Han] Chronicle counter write failed: " .. tostring(key))
	end
end

GameEvents.CityCaptureComplete.Add(function(iOldOwner, bIsCapital, iX, iY, iNewOwner,
	iOldPopulation, bConquest, iGWPresent, iGWXferred, iCityID)
	if bConquest and iOldOwner ~= iNewOwner and HanChronicleTarget(iNewOwner) then
		local cname = ""
		pcall(function()
			local pl = Map.GetPlot(iX, iY)
			local ct = pl and pl:GetPlotCity()
			if ct then cname = ct:GetName() end
		end)
		HanChronicleBump("WAR_CITY", 1, cname)
	end
end)

GameEvents.CityConstructed.Add(function(iPlayer, iCity, iBuilding, bGold, bFaith)
	if not HanChronicleTarget(iPlayer) then return end
	local info = GameInfo.Buildings[iBuilding]
	if info and info.BuildingClass == "BUILDINGCLASS_PALACE" then return end
	local cls = info and GameInfo.BuildingClasses[info.BuildingClass]
	if not cls then return end
	local bname = ""
	pcall(function() bname = Locale.Lookup(info.Description) end)
	if (cls.MaxGlobalInstances or 0) == 1 then
		HanChronicleBump("SVC_WONDER", 1, bname)
	elseif (cls.MaxPlayerInstances or 0) == 1 then
		HanChronicleBump("SVC_NWONDER", 1, bname)
	end
end)

GameEvents.PlayerCityFounded.Add(function(iPlayer, x, y)
	if not HanChronicleTarget(iPlayer) then return end
	local plot = Map.GetPlot(x, y)
	local city = plot and plot:GetPlotCity()
	if city and city:GetOwner() == iPlayer and not city:IsOriginalCapital()
	and city:GetOriginalOwner() == iPlayer then
		local cname = ""
		pcall(function() cname = city:GetName() end)
		print(string.format("[Han] Chronicle 自建城 %s (%d,%d) 原主=%s",
			tostring(cname), x, y, tostring(city:GetOriginalOwner())))
		HanChronicleBump("SVC_CITY", 1, cname)
	else
		print(string.format("[Han] Chronicle 建城未计数 (%d,%d) city=%s owner=%s origOwner=%s isOrigCap=%s",
			x, y, tostring(city ~= nil),
			city and tostring(city:GetOwner()) or "-",
			city and tostring(city:GetOriginalOwner()) or "-",
			city and tostring(city:IsOriginalCapital()) or "-"))
	end
end)

GameEvents.SetAlly.Add(function(iMinor, iOldAlly, iNewAlly)
	if iNewAlly ~= iOldAlly and HanChronicleTarget(iNewAlly) then
		HanChronicleData.RecordAlliance(iMinor)
	end
end)

GameEvents.UnitCreated.Add(function(iPlayer, iUnit, iUnitType, x, y)
	if not HanChronicleTarget(iPlayer) then return end
	local u = Players[iPlayer]:GetUnitByID(iUnit)
	if u and not u:IsDead() and u:IsGreatPerson() then
		local uname = ""
		pcall(function() uname = u:GetName() end)
		HanChronicleBump("SVC_GP", 1, uname)
	end
end)

GameEvents.CityCreated.Add(function(iPlayer, iCity, iProject, bGold, bFaith)
	if not HanChronicleTarget(iPlayer) then return end
	local info = GameInfo.Projects[iProject]
	local t = info and info.Type
	if t == "PROJECT_HAN_ELITE_RIDER_TRAINING"
	or t == "PROJECT_HAN_ELITE_MECH_TRAINING" then
		local pname = ""
		pcall(function() pname = Locale.Lookup(info.Description) end)
		HanChronicleBump("WAR_ELITE", 1, pname)
	end
end)

GameEvents.PlayerDoTurn.Add(function(iPlayer)
	-- 不在这里扫奇观：单次 30 城 × 280 建筑 ≈ 8400 次 IsHasBuilding，
	-- 每回合都做是浪费。正常建造有 CityConstructed 事件实时计数，
	-- IGE 等外部改动在读档或手动「同步奇观」时对账即可。
	if HanChronicleTarget(iPlayer) then
		-- 每回合对账自建城：PlayerCityFounded 有静默漏计的可能
		-- （此前只在读档时对账一次，中途建的城永远补不上）。
		-- 只遍历自己的城市，开销可忽略。
		pcall(HanChronicleData.SyncCities)
		HanChronicleData.NotifyChanged()
		-- 秘府主题套装文化（汉室三宝）与侯国失地/掠夺校验：只在主回合钩子里各跑一次
		pcall(function() HanRelics.ApplySetBonuses() end)
		pcall(function() HanHou.Validate() end)
	end
end)

print("[Han] Chronicle hooks loaded")
Events.LoadScreenClose.Add(function()
	if HanChronicleTarget(Game.GetActivePlayer()) then
		pcall(HanChronicleData.MigrateLegacy)
		pcall(HanChronicleData.MigrateLegacyV2)
		pcall(HanChronicleData.SyncWonders)
		pcall(HanChronicleData.SyncCities)
		pcall(HanChroniclePolicies.Reconcile)
	end
end)
