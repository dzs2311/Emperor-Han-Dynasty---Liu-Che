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
-- 城邦首次见面的关系由 DLL 的 TraitEffects 处理；这里只负责汉玩家通知。
if GameEvents and GameEvents.TraitMinorFirstMeet then
	GameEvents.TraitMinorFirstMeet.Add(function(iMajor, iMinor)
		local pMajor = Players[iMajor]
		local pMinor = Players[iMinor]
		if pMajor == nil or pMinor == nil or not pMajor:IsHuman() then return end
		local citystateCapital = pMinor:GetCapitalCity()
		if citystateCapital ~= nil then
			pMajor:AddNotification(NotificationTypes.NOTIFICATION_MINOR_QUEST,
				Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_2"),
				Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_1"),
				citystateCapital:GetX(), citystateCapital:GetY())
		else
			pMajor:AddNotification(NotificationTypes.NOTIFICATION_MINOR_QUEST,
				Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_2"),
				Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_1"), -1, -1)
		end
	end)
end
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
-- 大汉编年：事件计数由 DLL 的 PlayerChronicle_EventRules 处理；
-- 这里只负责 UI 刷新。
--==========================================================================================================================
local function HanChronicleTarget(iPlayer)
	local p = Players[iPlayer]
	if not p or not p:IsAlive() or not p:IsHuman() then return false end
	if iPlayer ~= Game.GetActivePlayer() then return false end
	return p:GetCivilizationType() == GameInfoTypes.CIVILIZATION_SP_HAN
end

if GameEvents and GameEvents.PlayerChronicleChanged then
	GameEvents.PlayerChronicleChanged.Add(function(iPlayer, sType)
		if iPlayer == Game.GetActivePlayer() and sType == "HAN_CHRONICLE" then
			HanChronicleData.NotifyChanged()
		end
	end)
end

if GameEvents and GameEvents.PlayerRelicChanged then
	GameEvents.PlayerRelicChanged.Add(function(iPlayer, sType)
		if iPlayer == Game.GetActivePlayer() and sType == "HAN_RELICS" then
			if LuaEvents and LuaEvents.HanRelics_Changed then LuaEvents.HanRelics_Changed() end
		end
	end)
end

if GameEvents and GameEvents.PlayerFiefChanged then
	GameEvents.PlayerFiefChanged.Add(function(iPlayer, sType)
		if iPlayer == Game.GetActivePlayer() and sType == "HAN_HOU" then
			if HanHou and HanHou.NotifyChanged then HanHou.NotifyChanged() end
		end
	end)
end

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
