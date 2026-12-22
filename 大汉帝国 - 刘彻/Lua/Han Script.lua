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
