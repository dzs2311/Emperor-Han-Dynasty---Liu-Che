--[[ ==========================================================================
   HanChronicle.lua — 大汉编年详情面板

   左：11 纪年时间轴（年号 / 点数门槛 / 时代保底 / 史事 / 解锁）
   右：战功与事功、来源表、规则

   口径：编年进度 = max(时代保底, 战功 + 事功)，二者不相加。
   侯国总上限恒为 7（编年普通侯国 6 + 期门特例 1）。
   ========================================================================== ]]

include("InstanceManager")
include("FLuaVector.lua")
include("HanChronicleData")
include("HanMeritData")

print("[Han] Chronicle loading")

local g_Open = false
local g_RowIM = nil

local function T(key, ...)
	return Locale.ConvertTextKey(key, ...)
end

local function EraName(era)
	return T(era.nameKey or era.name)
end

local function EraFloorText(era)
	if not era.eraType then return T("TXT_KEY_HAN_CHRON_NO_FLOOR") end
	local ok, txt = pcall(function()
		local info = GameInfo.Eras[era.eraType]
		if info and info.Description then return T(info.Description) end
		return era.eraType
	end)
	if not ok then txt = era.eraType end
	return txt .. T("TXT_KEY_HAN_CHRON_FLOOR_SUFFIX")
end

local function UnlockText(era)
	local out = {}
	if era.hou then out[#out + 1] = T("TXT_KEY_HAN_CHRON_BADGE_HOU") end
	if era.wu then
		out[#out + 1] = T("TXT_KEY_HAN_CHRON_BADGE_WU", era.wu, HanMeritData.WuName(era.wu))
	end
	if era.policyKey then
		out[#out + 1] = T("TXT_KEY_HAN_CHRON_BADGE_POLICY") .. T(era.policyKey)
	end
	if era.wei then out[#out + 1] = T("TXT_KEY_HAN_CHRON_BADGE_WEI", era.wei) end
	return table.concat(out, " · ")
end

local function RenderSummary()
	local points = HanChronicleData.GetPoints()
	local cur = HanChronicleData.GetEra()
	local nxt = HanChronicleData.GetNextEra()
	Controls.Summary:SetText(nxt and (points .. " / " .. nxt.threshold) or tostring(points))
	Controls.SummarySub:SetText(T("TXT_KEY_HAN_CHRON_CURRENT_FMT", EraName(cur),
		nxt and EraName(nxt) or T("TXT_KEY_HAN_CHRON_NONE")))

	local war = HanChronicleData.GetWarPoints()
	local svc = HanChronicleData.GetServicePoints()
	Controls.WarValue:SetText(tostring(war))
	Controls.ServiceValue:SetText(tostring(svc))
	Controls.WarFill:SetSizeVal(math.floor(244 * math.min(1, war / 138)), 5)
	Controls.ServiceFill:SetSizeVal(math.floor(244 * math.min(1, svc / 124)), 5)

	local floor = HanChronicleData.GetEraFloor()
	Controls.FloorText:SetText(T("TXT_KEY_HAN_CHRON_FLOOR_FMT", floor, war + svc))

	Controls.WarSource:SetText(T("TXT_KEY_HAN_CHRON_WAR_SOURCE_TEXT"))
	Controls.ServiceSource:SetText(T("TXT_KEY_HAN_CHRON_SERVICE_SOURCE_TEXT"))
end

local function RenderTimeline()
	if not g_RowIM then
		g_RowIM = InstanceManager:new("ChronEraRow", "EraRoot", Controls.EraStack)
	end
	g_RowIM:ResetInstances()

	local current = HanChronicleData.GetEraIndex()
	local points = HanChronicleData.GetPoints()
	for i, era in ipairs(HanChronicleData.ERAS) do
		local idx = i - 1
		local row = g_RowIM:GetInstance()
		row.EraName:SetText(EraName(era))
		row.EraThreshold:SetText(T("TXT_KEY_HAN_CHRON_THRESHOLD_FMT", era.threshold))
		row.EraFloor:SetText(EraFloorText(era))
		row.EraHistory:SetText(T(era.historyKey))
		row.EraUnlock:SetText(UnlockText(era))
		row.CurrentMark:SetHide(idx ~= current)

		if idx < current then
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_REACHED"))
			row.RowBg:SetColor(Vector4(0.10, 0.16, 0.11, 0.35))
		elseif idx == current then
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_CURRENT"))
			row.CurrentMark:SetHide(false)
			row.RowBg:SetColor(Vector4(0.38, 0.30, 0.14, 0.42))
		elseif idx == current + 1 then
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_REMAIN_FMT", math.max(0, era.threshold - points)))
			row.RowBg:SetColor(Vector4(0, 0, 0, 0.12))
		else
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_LOCKED"))
			row.RowBg:SetColor(Vector4(0, 0, 0, 0.12))
		end
	end

	Controls.EraStack:CalculateSize()
	Controls.EraStack:ReprocessAnchoring()
	Controls.EraScroll:CalculateInternalSize()
end

local function Render()
	RenderSummary()
	RenderTimeline()
end

local function Show()
	if g_Open then Render() return end
	g_Open = true
	ContextPtr:SetHide(false)
	Render()
	UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost)
	if UI.incTurnTimerSemaphore then UI.incTurnTimerSemaphore() end
end

local function Hide()
	if not g_Open then return end
	g_Open = false
	UIManager:DequeuePopup(ContextPtr)
	if UI.decTurnTimerSemaphore then UI.decTurnTimerSemaphore() end
	ContextPtr:SetHide(true)
end

Controls.CloseBtn:RegisterCallback(Mouse.eLClick, Hide)
ContextPtr:SetInputHandler(function(uiMsg, wParam)
	if g_Open and uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_ESCAPE then
		Hide()
		return true
	end
	return false
end)

LuaEvents.HanChronicle_Open.Add(Show)
LuaEvents.HanChronicle_Updated.Add(function() if g_Open then Render() end end)
Events.LoadScreenClose.Add(Hide)

ContextPtr:SetHide(true)
print("[Han] Chronicle loaded")
