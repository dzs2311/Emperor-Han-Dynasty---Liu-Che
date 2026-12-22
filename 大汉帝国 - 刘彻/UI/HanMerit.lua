--[[ ==========================================================================
  大汉爵位 UI（DLL 版）
  - 入口：单位面板上方的爵位牌（选中单位时显示）
  - 单位爵位卡：军功爵 / 武功爵 / 购爵 / 折算
  - 武功爵购爵：逐级购买；8–11 级编年门槛、11 级军卫名额由 MPDLL 校验
  - 状态、点数、晋升、购买、折算、出生/升级均来自 MPDLL；本文件只负责展示与交互
========================================================================== ]]

include("InstanceManager")
include("IconSupport")
include("HanCivGate")
include("HanMeritData")
include("HanChronicleData")

print("[Han] MeritUI loading")
local g_ScreenX, g_ScreenY = UIManager:GetScreenSizeVal()
print(string.format("[Han] MeritUI screen %dx%d", g_ScreenX or -1, g_ScreenY or -1))

local GetD    = HanMeritData.Get
local WuName  = HanMeritData.WuName
local LADDER_MIL = HanMeritData.LADDER_MIL
local LADDER_WU  = HanMeritData.LADDER_WU

local g_Unit = nil
local g_PlayerID = -1
local g_ConfirmQueued = false
local g_Pending = nil

local REASON_POINTS = 0
local REASON_PURCHASE = 1
local REASON_CONVERSION = 2

-- 当前行动玩家必须是汉文明。AI 汉也要能正常获得军功爵等机制（不会弹人类 UI）；
-- 其它文明则完全跳过，避免这个全局 InGameUIAddin 给别国套用汉爵位。
local function ActiveHanCiv()
	local p = Players[Game.GetActivePlayer()]
	return p ~= nil and p:IsAlive() and HanCiv.IsHan(p)
end

local function ActiveHumanHan()
	local p = Players[Game.GetActivePlayer()]
	return p ~= nil and p:IsHuman() and HanCiv.IsHan(p)
end

--==========================================================================================================================
-- 显示 / 确认框
--==========================================================================================================================
local function ShowConfirm(title, body, fn)
	g_Pending = fn
	Controls.ConfirmTitle:SetText(title)
	Controls.ConfirmBody:SetText(body)
	Controls.Confirm:SetHide(false)
	Controls.Dim:SetHide(false)
	if not g_ConfirmQueued then
		g_ConfirmQueued = true
		ContextPtr:SetHide(false)
		UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost)
		if UI.incTurnTimerSemaphore then UI.incTurnTimerSemaphore() end
	end
end

local function CloseConfirm()
	Controls.Confirm:SetHide(true)
	Controls.Dim:SetHide(true)
	g_Pending = nil
	if g_ConfirmQueued then
		UIManager:DequeuePopup(ContextPtr)
		if UI.decTurnTimerSemaphore then UI.decTurnTimerSemaphore() end
		g_ConfirmQueued = false
		ContextPtr:SetHide(true)
	end
end

function RefreshAll()
	if not g_Unit then return end
	LuaEvents.HanMerit_Refresh()
end

local function HideAll()
	-- 旧卡 / 旧购爵窗口已移除，这里只负责收掉确认弹窗
	if g_ConfirmQueued then
		UIManager:DequeuePopup(ContextPtr)
		if UI.decTurnTimerSemaphore then UI.decTurnTimerSemaphore() end
		g_ConfirmQueued = false
		g_Pending = nil
	end
	Controls.Confirm:SetHide(true)
	Controls.Dim:SetHide(true)
	ContextPtr:SetHide(true)
end

local function PlaySound(name)
	pcall(function() Events.AudioPlay2DSound(name) end)
end

--==========================================================================================================================
-- 引擎等级变化事件：音效 / 编年记录 / 刷新
--==========================================================================================================================
local function OnRankChanged(iPlayer, iUnit, iLadderID, iOldRank, iNewRank, iPromotion, iReason)
	if iPlayer ~= Game.GetActivePlayer() then return end
	local p = Players[iPlayer]
	if not p or not p:IsHuman() or not HanCiv.IsHan(p) then return end
	local u = p:GetUnitByID(iUnit)
	if not u then return end

	local ladderType = u:GetPromotionRankLadderType(iLadderID)
	local unitContext = ""
	pcall(function()
		local unitInfo = GameInfo.Units[u:GetUnitType()]
		unitContext = "@UNIT~" .. u:GetID() .. "~" .. ((unitInfo and unitInfo.Type) or "")
	end)

	if iReason == REASON_POINTS then
		if ladderType == LADDER_MIL and iNewRank > iOldRank then
			local delta = iNewRank - iOldRank
			pcall(function() HanChronicleData.AddCounter("WAR_LEVEL", delta) end)
			PlaySound("AS2D_INTERFACE_UNIT_PROMOTION")
			LuaEvents.HanMerit_LevelUp(u:GetID(), "MIL", iNewRank)
			pcall(function() HanChronicleData.AddMeritLog("MIL", iNewRank, unitContext) end)
		end
	elseif iReason == REASON_PURCHASE then
		if ladderType == LADDER_WU then
			PlaySound("AS2D_INTERFACE_CITY_SCREEN_PURCHASE")
			if iNewRank >= 11 then
				PlaySound("AS2D_INTERFACE_WONDER_COMPLETED")
			end
			LuaEvents.HanMerit_LevelUp(u:GetID(), "WU", iNewRank)
			pcall(function() HanChronicleData.AddMeritLog("WU", iNewRank, unitContext) end)
		end
	elseif iReason == REASON_CONVERSION then
		if ladderType == LADDER_MIL and iNewRank > iOldRank then
			LuaEvents.HanMerit_LevelUp(u:GetID(), "MIL", iNewRank)
			pcall(function() HanChronicleData.AddMeritLog("MIL", iNewRank, unitContext) end)
		end
	end

	if g_Unit and g_Unit:GetID() == u:GetID() then
		RefreshAll()
	end
end

--==========================================================================================================================
-- 购爵 / 折算
--==========================================================================================================================
function BuyLevel(lv)
	if not g_Unit then return end
	local p = Players[g_PlayerID]
	local u = g_Unit
	if not p or not u then return end
	if not u:CanBuyPromotionRank(LADDER_WU, lv) then return end
	local cost = u:GetPromotionRankPurchaseCost(LADDER_WU, lv)
	if not cost or cost <= 0 then return end
	ShowConfirm(
		Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_CONFIRM_BUY"),
		string.format(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_CONFIRM_BUY_BODY"),
			cost, WuName(lv)),
		function()
			u:BuyPromotionRank(LADDER_WU, lv)
			CloseConfirm()
			RefreshAll()
		end)
end

local function Convert()
	if not g_Unit then return end
	local u = g_Unit
	if not u:CanConvertPromotionRank(LADDER_WU, LADDER_MIL) then return end
	ShowConfirm(
		Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_CONFIRM_CONV"),
		Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_CONFIRM_CONV_BODY"),
		function()
			u:ConvertPromotionRank(LADDER_WU, LADDER_MIL)
			CloseConfirm()
			RefreshAll()
		end)
end

--==========================================================================================================================
-- 交互
--==========================================================================================================================
local function OnSelectionChanged(playerID, unitID, x, y, z, isSelected)
	if playerID ~= Game.GetActivePlayer() or not isSelected then
		g_Unit = nil
		HideAll()
		return
	end
	local p = Players[playerID]
	if not p or not p:IsHuman() or not HanCiv.IsHan(p) then
		g_Unit = nil
		HideAll()
		return
	end
	local u = p and p:GetUnitByID(unitID)
	if not u or u:IsDead() or not u:IsCombatUnit() then
		g_Unit = nil
		HideAll()
		return
	end
	g_Unit = u
	g_PlayerID = playerID
	local d = GetD(u)
	LuaEvents.HanMerit_Refresh()
	print("[Han] Merit select", unitID, u:GetUnitType(),
		HanMeritData.IsEliteType(u:GetUnitType()) and "elite" or "normal", d.MIL)
end

Controls.Dim:SetHide(true)
Controls.Confirm:SetHide(true)
ContextPtr:SetHide(true)
Controls.ConfirmYes:RegisterCallback(Mouse.eLClick, function()
	if g_Pending then g_Pending() end
end)
Controls.ConfirmNo:RegisterCallback(Mouse.eLClick, CloseConfirm)

LuaEvents.HanMerit_CardAction.Add(function(unitID)
	if not ActiveHanCiv() then return end
	local p = Players[Game.GetActivePlayer()]
	local u = p and p:GetUnitByID(unitID)
	if not u or not u:IsCombatUnit() then return end
	g_Unit = u
	g_PlayerID = Game.GetActivePlayer()
	local d = GetD(u)
	LuaEvents.HanMerit_Refresh()
	if d.WU == 7 and d.CONV == 0 then
		Convert()
	elseif d.WU < 11 then
		LuaEvents.HanMerit_OpenTab(unitID, "WU")
	end
end)

LuaEvents.HanMerit_Buy.Add(function(unitID, lv)
	if not ActiveHanCiv() then return end
	local p = Players[Game.GetActivePlayer()]
	local u = p and p:GetUnitByID(unitID)
	if not u or not u:IsCombatUnit() then return end
	g_Unit = u
	g_PlayerID = Game.GetActivePlayer()
	BuyLevel(lv)
end)

LuaEvents.HanMerit_Enfeoff.Add(function(unitID)
	print("[Han] enfeoff stub", unitID)
	-- TODO: 侯位/侯国册封；先只留接口
	LuaEvents.HanMerit_Refresh()
end)

Events.UnitSelectionChanged.Add(OnSelectionChanged)
if GameEvents and GameEvents.PromotionRankChanged then
	GameEvents.PromotionRankChanged.Add(OnRankChanged)
else
	print("[Han] WARNING: GameEvents.PromotionRankChanged is not available")
end

print("[Han] MeritUI loaded")
