--==========================================================================================================================
-- 大汉编年 · HUD 事件待处理提示（纯图片）
--
--   有待选事件时在 HanChronicleHUD 正下方显示图标 + 数量徽章；不显示事件名、任何文字。
--   点击才打开当前队列第一条事件；不自动弹窗、不自动连弹。
--   数据源：HanEventsData.GetQueue()（C++ CvModEvents 队列）。
--==========================================================================================================================
include("HanCivGate")
include("HanEventsData")

local g_Dirty = true
local g_PopupOpen = false
local g_TierOpen = false

local function MarkDirty()
	g_Dirty = true
end

local function ActiveQueueCount()
	local q = HanEventsData.GetQueue()
	local n = 0
	if type(q) ~= "table" then return 0 end
	for _, id in ipairs(q) do
		if HanEventsData.Get(id) and not HanEventsData.IsDone(id) then
			n = n + 1
		end
	end
	return n
end

local function Refresh()
	local p = Players[Game.GetActivePlayer()]
	local isHan = p and p:IsHuman() and HanCiv and HanCiv.IsHan and HanCiv.IsHan(p)
	local inCity = false
	local okCity, cityUp = pcall(function() return UI.IsCityScreenUp() end)
	if okCity then inCity = cityUp and true or false end

	local n = ActiveQueueCount()
	local show = isHan and not inCity and not g_TierOpen and not g_PopupOpen and n > 0
	if not show then
		Controls.NoticeRoot:SetHide(true)
		return
	end
	if n > 99 then n = 99 end
	local ones = n % 10
	local tens = math.floor(n / 10) % 10

	Controls.CountOnes:SetTexture(string.format("HanEventNotice_Digit%d.dds", ones))
	if n >= 10 then
		Controls.CountTens:SetTexture(string.format("HanEventNotice_Digit%d.dds", tens))
		Controls.CountTens:SetOffsetVal(54, 5)
		Controls.CountOnes:SetOffsetVal(67, 5)
		Controls.CountTens:SetHide(false)
	else
		Controls.CountTens:SetHide(true)
		Controls.CountOnes:SetOffsetVal(60, 5)
	end
	Controls.NoticeRoot:SetHide(false)
end

local function OnNoticeClick()
	if not g_Dirty then
		-- 点击时再取一次当前队列，避免使用过期缓存
	end
	local q = HanEventsData.GetQueue()
	if type(q) ~= "table" then return end
	for _, id in ipairs(q) do
		if HanEventsData.Get(id) and not HanEventsData.IsDone(id) then
			pcall(function() LuaEvents.HanEvents_Show(id) end)
			return
		end
	end
end

Controls.NoticeButton:RegisterCallback(Mouse.eLClick, OnNoticeClick)

-- 事件/队列/界面状态变化时只标脏，由 SetUpdate 同帧合并刷新一次（不轮询 C++ 队列）。
LuaEvents.HanEvents_NoticeRefresh.Add(MarkDirty)
LuaEvents.HanEvents_Chosen.Add(MarkDirty)
LuaEvents.HanChronicle_Updated.Add(MarkDirty)
Events.ActivePlayerTurnStart.Add(MarkDirty)
Events.LoadScreenClose.Add(MarkDirty)
if GameEvents and GameEvents.PlayerModEventQueued then
	GameEvents.PlayerModEventQueued.Add(MarkDirty)
end

LuaEvents.HanOverlayVisibility.Add(function(source, shown)
	if source == "event" then
		g_PopupOpen = shown and true or false
		MarkDirty()
	end
end)

LuaEvents.HanChronicle_TierPopupVisibility.Add(function(isOpen)
	g_TierOpen = isOpen and true or false
	MarkDirty()
end)

Events.SerialEventEnterCityScreen.Add(function()
	Controls.NoticeRoot:SetHide(true)
	MarkDirty()
end)
Events.SerialEventExitCityScreen.Add(MarkDirty)

ContextPtr:SetUpdate(function()
	if not g_Dirty then return end
	g_Dirty = false
	Refresh()
end)

ContextPtr:SetHide(false)
Refresh()
print("[Han] EventNotice loaded")
