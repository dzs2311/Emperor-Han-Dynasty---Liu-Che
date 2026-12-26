--==========================================================================================================================
-- 大汉编年 · HUD 事件待处理提示（纯图片 · 单卷竹简展开/卷回）
--
--   收起：显示竹简帧 0（卷起的竹简，24px 可见内容）+ 数量；
--   悬停：切换预烘焙帧序列 0 -> 25，竹简向右缓缓展开，露出整卷竹简 + 箭头；
--   移出：帧序列 25 -> 0 倒放，竹简向左缓缓卷回。
--   说明：Civ5 的 Image 在 Lua 里改 Size 会缩放纹理而不是裁剪，所以这里用固定
--   137x80 的 Image + 横向帧图集（每帧一格 137x80），只改 TextureOffsetVal，
--   始终 1:1 原尺寸显示，绝不拉伸图标。
--   不显示任何文字/事件名；不自动弹窗、不自动连弹；静止时不运行 Update。
--   数据源：HanEventsData.GetQueue()（C++ CvModEvents 队列）。
--==========================================================================================================================
include("HanCivGate")
include("HanEventsData")

local FRAME_W = 137
local FRAME_H = 80
local TAB_H = 88
local HUD_RIGHT = 243    -- HanChronicleHUD 右缘相对屏幕中心的偏移（HUD 宽 486）
local HUD_TOP = 34
local EXPAND_SEC = 0.80
local COLLAPSE_SEC = 0.65
local ARROW_START = 0.86 -- 展开到 86% 后箭头开始淡入
local SETTLE_SEC = 3.0   -- 启动/读档/回合开始后的短暂重查窗口，捕获延迟恢复的事件队列
local SETTLE_STEP = 0.2
local FLASH_SEC = 0.45   -- 玩家点击被拦下的「下一回合」时，竹简短暂闪烁提示（不是常驻呼吸）

-- 每帧的“自由端”宽度（与竹片之间的暗缝对齐；帧 0 只有卷起的竹简）
local FRAME_WIDTHS = {24, 27, 32, 36, 40, 45, 49, 54, 58, 63, 68, 72, 77, 81, 86,
                      91, 95, 99, 104, 108, 113, 117, 121, 127, 131, 137}
local FRAME_COUNT = #FRAME_WIDTHS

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
local g_SettleUntil = 0
local g_SettleNext = 0
local g_LastLog = nil
local g_TurnHeld = false
local g_FlashUntil = 0

-- 待处理事件存在时，用引擎的回合信号量阻止自动结束回合；释放时严格配对。
-- 手动点击右下角「下一回合」由透明遮罩 TurnBlock 拦截（见 XML）。
local function HoldTurn(shouldHold)
	if shouldHold then
		if not g_TurnHeld and UI.incTurnTimerSemaphore then
			UI.incTurnTimerSemaphore()
			g_TurnHeld = true
		end
	else
		if g_TurnHeld and UI.decTurnTimerSemaphore then
			UI.decTurnTimerSemaphore()
		end
		g_TurnHeld = false
	end
end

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

local function FrameIndex()
	local idx = math.floor(g_Progress * (FRAME_COUNT - 1) + 0.5) + 1
	if idx < 1 then idx = 1 elseif idx > FRAME_COUNT then idx = FRAME_COUNT end
	return idx
end

local function ApplyLayout()
	local idx = FrameIndex()
	local visW = FRAME_WIDTHS[idx]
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

	-- 关键：Image 尺寸固定 137x80（与图集单帧 1:1），只切换图集偏移，不缩放纹理
	Controls.Scroll:SetTextureOffsetVal((idx - 1) * FRAME_W, 0)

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
	local turnActive = true
	if p then
		pcall(function() turnActive = p:IsTurnActive() and true or false end)
	end
	-- 待选事件未处理完：占住回合信号量（阻止自动结束回合）；无事件时释放
	HoldTurn((isHan and turnActive and n > 0) and true or false)
	local show = (isHan and not inCity and not g_TierOpen and not g_PopupOpen and n > 0) and true or false
	local key = (show and "1" or "0") .. ":" .. tostring(n)
	if key ~= g_LastLog then
		g_LastLog = key
		print(string.format("[Han] EventNotice pending=%d show=%s (han=%s city=%s tier=%s popup=%s)",
			n, tostring(show), tostring(isHan and true or false), tostring(inCity), tostring(g_TierOpen), tostring(g_PopupOpen)))
	end
	if not show then
		g_Visible = false
		g_Hover = false
		g_Progress = 0
		g_Target = 0
		g_FlashUntil = 0
		Controls.NoticeRoot:SetHide(true)
		Controls.TurnBlock:SetHide(true)
		Controls.Scroll:SetAlpha(1)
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
	-- 透明遮罩只盖住右下角「下一回合」按钮（Anchor R,B Offset 16,200 Size 320,36），
	-- 待选事件存在且轮到玩家操作时显示，点击被拦下并让竹简闪一下。
	Controls.TurnBlock:SetHide(not turnActive)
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

-- 启动/读档/回合开始后，C++ 的存档队列可能晚于 UI 脚本恢复。
-- 只在之后的 SETTLE_SEC 秒内每 SETTLE_STEP 秒重查一次（非永久轮询），
-- 之后立即停止 Update；平时仍由事件驱动刷新。
local function Settle()
	g_SettleUntil = os.clock() + SETTLE_SEC
	g_SettleNext = 0
	MarkDirty()
end

local function SetHover(on)
	if not g_Visible then
		g_Hover = false
		return
	end
	g_Hover = on and true or false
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

	if now < g_FlashUntil then
		local phase = (g_FlashUntil - now) / FLASH_SEC
		Controls.Scroll:SetAlpha(0.55 + 0.45 * math.abs(math.cos(phase * math.pi * 2)))
	elseif g_FlashUntil > 0 then
		g_FlashUntil = 0
		Controls.Scroll:SetAlpha(1)
	end

	if now < g_SettleUntil then
		if now >= g_SettleNext then
			g_SettleNext = now + SETTLE_STEP
			g_Dirty = true
		end
	else
		g_SettleNext = 0
	end

	if g_Dirty then
		g_Dirty = false
		Refresh()
	end
	if g_Progress == g_Target and not g_Dirty and now >= g_SettleUntil and now >= g_FlashUntil then
		StopUpdate()
	end
end

local function OnTurnBlockClick()
	if not g_Visible then return end
	print(string.format("[Han] EventNotice: next-turn click blocked (pending=%d)", g_Count))
	g_FlashUntil = os.clock() + FLASH_SEC
	EnsureUpdate()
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
Controls.TurnBlock:RegisterCallback(Mouse.eLClick, OnTurnBlockClick)
Controls.TurnBlock:RegisterCallback(Mouse.eMouseEnter, function() SetHover(true) end)
Controls.TurnBlock:RegisterCallback(Mouse.eMouseExit, function() SetHover(false) end)

-- 事件/队列/界面状态变化时只标脏；动画/刷新只在需要时开启 Update，静止后立即关闭。
LuaEvents.HanEvents_NoticeRefresh.Add(MarkDirty)
LuaEvents.HanEvents_Chosen.Add(MarkDirty)
LuaEvents.HanChronicle_Updated.Add(MarkDirty)
Events.ActivePlayerTurnStart.Add(Settle)
Events.LoadScreenClose.Add(Settle)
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
	g_FlashUntil = 0
	Controls.NoticeRoot:SetHide(true)
	Controls.TurnBlock:SetHide(true)
	Controls.Scroll:SetAlpha(1)
	MarkDirty()
end)
Events.SerialEventExitCityScreen.Add(MarkDirty)

ContextPtr:SetHide(false)
Refresh()
-- 脚本加载时存档队列可能尚未恢复：开启启动重查窗口（3 秒后自动结束）
g_SettleUntil = os.clock() + SETTLE_SEC
g_SettleNext = 0
EnsureUpdate()
print("[Han] EventNotice loaded")
