--==========================================================================================================================
-- 大汉编年 · HUD 事件待处理提示（纯图片 · 单卷竹简展开/卷回）
--
--   收起：显示同一张半展开竹简图最左端 24px（卷起的竹简）+ 数量；
--   悬停：Image 可见宽度 24 -> 137px 逐渐展开，露出整卷竹简 + 箭头；
--   移出：宽度 137 -> 24px 缩回，竹简向左卷回。
--   不显示任何文字/事件名；不自动弹窗、不自动连弹；静止时不运行 Update。
--   数据源：HanEventsData.GetQueue()（C++ CvModEvents 队列）。
--==========================================================================================================================
include("HanCivGate")
include("HanEventsData")

local ROLL_W = 24        -- 收起时可见的卷轴宽度（同一张 BambooScroll.dds 的最左 24px）
local FULL_W = 137       -- 完全展开的竹简图宽度
local TAB_H = 88
local HUD_RIGHT = 243    -- HanChronicleHUD 右缘相对屏幕中心的偏移（HUD 宽 486）
local HUD_TOP = 34
local EXPAND_SEC = 0.65
local COLLAPSE_SEC = 0.55
local ARROW_START = 0.86 -- 展开到 86% 后箭头开始淡入

local g_Dirty = true
local g_Visible = false
local g_PopupOpen = false
local g_TierOpen = false
local g_Hover = false
local g_Progress = 0
local g_Target = 0
local g_Count = 0
local g_UpdateActive = false
local g_LastClock = 0

local function Ease(t)
	if t < 0 then t = 0 elseif t > 1 then t = 1 end
	return t * t * (3 - 2 * t)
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

local function ApplyLayout()
	local e = Ease(g_Progress)
	local visW = math.floor(ROLL_W + (FULL_W - ROLL_W) * e + 0.5)
	local arrowA = math.max(0, math.min(1, (g_Progress - ARROW_START) / (1 - ARROW_START)))
	local digitsW = 26
	local arrowArea = math.floor(20 * arrowA + 0.5)
	local w = 3 + visW + 4 + digitsW + 6 + arrowArea
	local dx = 3 + visW + 4

	Controls.NoticeRoot:SetSizeVal(w, TAB_H)
	-- C,T 锚点：x 为中心偏移；左缘始终贴住 HUD 右缘（屏幕中心 +243）
	Controls.NoticeRoot:SetOffsetVal(HUD_RIGHT + w / 2, HUD_TOP)
	Controls.Frame:SetSizeVal(w, TAB_H)
	Controls.NoticeButton:SetSizeVal(w, TAB_H)
	Controls.Scroll:SetSizeVal(visW, 80)
	Controls.Scroll:SetOffsetVal(3, 4)

	if g_Count >= 10 then
		Controls.CountTens:SetOffsetVal(dx, 34)
		Controls.CountOnes:SetOffsetVal(dx + 13, 34)
	else
		Controls.CountOnes:SetOffsetVal(dx + 6, 34)
	end
	Controls.Arrow:SetOffsetVal(dx + digitsW + 4, 32)
	if arrowA > 0.01 then
		Controls.Arrow:SetHide(false)
		Controls.Arrow:SetAlpha(arrowA)
	else
		Controls.Arrow:SetHide(true)
	end
end

local OnUpdate
local function EnsureUpdate()
	if g_UpdateActive then return end
	g_UpdateActive = true
	g_LastClock = os.clock()
	ContextPtr:SetUpdate(OnUpdate)
end

local function StopUpdate()
	if not g_UpdateActive then return end
	g_UpdateActive = false
	ContextPtr:SetUpdate(nil)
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
		g_Visible = false
		g_Hover = false
		g_Progress = 0
		g_Target = 0
		Controls.NoticeRoot:SetHide(true)
		return
	end
	if n > 99 then n = 99 end
	g_Visible = true
	g_Count = n

	Controls.CountOnes:SetTexture(string.format("HanEventNotice_Digit%d.dds", n % 10))
	if n >= 10 then
		Controls.CountTens:SetTexture(string.format("HanEventNotice_Digit%d.dds", math.floor(n / 10) % 10))
		Controls.CountTens:SetHide(false)
	else
		Controls.CountTens:SetHide(true)
	end
	Controls.NoticeRoot:SetHide(false)
	g_Target = g_Hover and 1 or 0
	ApplyLayout()
	if g_Progress ~= g_Target then
		EnsureUpdate()
	end
end

local function MarkDirty()
	g_Dirty = true
	EnsureUpdate()
end

local function SetHover(on)
	g_Hover = on and true or false
	if not g_Visible then return end
	g_Target = g_Hover and 1 or 0
	if g_Progress ~= g_Target then
		EnsureUpdate()
	end
end

OnUpdate = function()
	local now = os.clock()
	local dt = now - g_LastClock
	g_LastClock = now
	if dt < 0 then dt = 0 elseif dt > 0.1 then dt = 0.1 end

	if g_Progress ~= g_Target then
		local speed = (g_Target > g_Progress) and (1 / EXPAND_SEC) or (1 / COLLAPSE_SEC)
		if g_Target > g_Progress then
			g_Progress = math.min(g_Target, g_Progress + dt * speed)
		else
			g_Progress = math.max(g_Target, g_Progress - dt * speed)
		end
		ApplyLayout()
	end
	if g_Dirty then
		g_Dirty = false
		Refresh()
	end
	if g_Progress == g_Target and not g_Dirty then
		StopUpdate()
	end
end

local function OnNoticeClick()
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
Controls.NoticeButton:RegisterCallback(Mouse.eMouseEnter, function() SetHover(true) end)
Controls.NoticeButton:RegisterCallback(Mouse.eMouseExit, function() SetHover(false) end)

-- 事件/队列/界面状态变化时只标脏；动画/刷新只在需要时开启 Update，静止后立即关闭。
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
	g_Hover = false
	g_Visible = false
	g_Progress = 0
	g_Target = 0
	Controls.NoticeRoot:SetHide(true)
	MarkDirty()
end)
Events.SerialEventExitCityScreen.Add(MarkDirty)

ContextPtr:SetHide(false)
Refresh()
print("[Han] EventNotice loaded")
