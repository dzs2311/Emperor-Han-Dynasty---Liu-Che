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

-- 逐项明细：只列已发生的来源，未发生的跳过
--   例：攻陷城市 ×3 · 4 点
local BREAKDOWN_NAMES = {
	WAR_HOU     = "TXT_KEY_HAN_CHRON_SRC_HOU",
	WAR_CITY    = "TXT_KEY_HAN_CHRON_SRC_CITY",
	WAR_ELITE   = "TXT_KEY_HAN_CHRON_SRC_ELITE",
	WAR_LEVEL   = "TXT_KEY_HAN_CHRON_SRC_LEVEL",
	SVC_WONDER  = "TXT_KEY_HAN_CHRON_SRC_WONDER",
	SVC_NWONDER = "TXT_KEY_HAN_CHRON_SRC_NWONDER",
	SVC_ALLY    = "TXT_KEY_HAN_CHRON_SRC_ALLY",
	SVC_GP      = "TXT_KEY_HAN_CHRON_SRC_GP",
	SVC_CITY    = "TXT_KEY_HAN_CHRON_SRC_CITYF",
	SVC_EVENT   = "TXT_KEY_HAN_CHRON_SRC_EVENT",
}

local function BreakdownText(list)
	if not list then return "" end
	local out = {}
	for i = 1, #list do
		local it = list[i]
		if it.count > 0 then
			local nm = T(BREAKDOWN_NAMES[it.key] or it.key)
			out[#out + 1] = T("TXT_KEY_HAN_CHRON_SRC_LINE", nm, it.count, it.points)
		end
	end
	if #out == 0 then return T("TXT_KEY_HAN_CHRON_SRC_NONE") end
	return table.concat(out, "[NEWLINE]")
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
	Controls.WarBreakdown:SetText(BreakdownText(HanChronicleData.GetWarBreakdown()))
	Controls.ServiceBreakdown:SetText(BreakdownText(HanChronicleData.GetServiceBreakdown()))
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
	-- 打开时先对账：IGE 等工具加的奇观/城市不触发事件，这里按实际状态补齐
	pcall(function()
		HanChronicleData.SyncWonders()
		HanChronicleData.SyncCities()
	end)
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

--==========================================================================================================================
-- 纪年调节器（测试用）
--   战功 +5、事功 +5：走正式计分通道（AddCounter），不是旁路改数
--   推进一纪年：把点数补到下一纪年门槛
--   清零：ResetCounters
--==========================================================================================================================
Controls.DbgWar:RegisterCallback(Mouse.eLClick, function()
	HanChronicleData.AddCounter("WAR_CITY", 5)
	Render()
end)
Controls.DbgSvc:RegisterCallback(Mouse.eLClick, function()
	HanChronicleData.AddCounter("SVC_EVENT", 5)
	Render()
end)
Controls.DbgEra:RegisterCallback(Mouse.eLClick, function()
	local nxt = HanChronicleData.GetNextEra()
	if not nxt then return end
	local need = nxt.threshold - HanChronicleData.GetPoints()
	if need <= 0 then need = 1 end
	-- 用历史事件（1 点/次）补齐，避免一次性灌入过多战功
	HanChronicleData.AddCounter("SVC_EVENT", need)
	Render()
end)
Controls.DbgReset:RegisterCallback(Mouse.eLClick, function()
	HanChronicleData.ResetCounters()
	Render()
end)
-- 立即对账：IGE 加了奇观/城市后点这个，不放回合也能看到点数变化
Controls.DbgSync:RegisterCallback(Mouse.eLClick, function()
	HanChronicleData.SyncWonders()
	HanChronicleData.SyncCities()
	Render()
end)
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
