--==========================================================================================================================
-- 大汉编年 · HUD 事件待处理提示（竹简展开/卷回 + 事件标题）
--
--   收起：显示竹简帧 0（卷起的竹简，24px 可见内容）+ 数量；
--   悬停：切换预烘焙帧序列 0 -> 25，竹简向右缓缓展开，露出整卷竹简 + 当前待选事件标题 + 箭头；
--   移出：帧序列 25 -> 0 倒放，竹简向左缓缓卷回。
--   说明：Civ5 的 Image 在 Lua 里改 Size 会缩放纹理而不是裁剪，所以这里用固定
--   137x80 的 Image + 横向帧图集（每帧一格 137x80），只改 TextureOffsetVal，
--   始终 1:1 原尺寸显示，绝不拉伸图标。
--   标题直接用 Label 显示文字（不生成标题贴图）；不自动弹窗、不自动连弹；静止时不运行 Update。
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
local TITLE_START = 0.90 -- 展开到 90% 后标题开始淡入
local SETTLE_SEC = 3.0   -- 启动/读档/回合开始后的短暂重查窗口，捕获延迟恢复的事件队列
local SETTLE_STEP = 0.2
local FLASH_SEC = 0.45   -- 玩家点击被拦下的「下一回合」时，竹简短暂闪烁提示（不是常驻呼吸）

-- 每帧的“自由端”宽度（从卷起的 24px 到完整 137px，26 帧；与 Seedream 竹简图集一致）
local FRAME_WIDTHS = {24, 29, 33, 38, 42, 47, 52, 56, 61, 66, 70, 75, 80, 84, 89,
                      94, 99, 103, 108, 113, 117, 122, 127, 132, 136, 137}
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
local g_FlashAlpha = 1
local g_TitleText = ""
local g_TitleUseEN = false
local g_TitleAlpha = 0
local g_TitleActive = nil
local g_TitleExtra = {}
local STYLE_ORDER = {"A", "B", "C"}
local g_Style = "A"   -- 本地测试：右键竹简循环 A/B/C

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

local function ActiveQueue()
	local q = HanEventsData.GetQueue()
	local n = 0
	local first = nil
	if type(q) ~= "table" then return 0, nil end
	for _, id in ipairs(q) do
		if HanEventsData.Get(id) and not HanEventsData.IsDone(id) then
			n = n + 1
			if not first then first = id end
		end
	end
	return n, first
end

local function CurrentEventLocale()
	local loc = "en_US"
	local ok, text = pcall(function()
		return Locale.ConvertTextKey("TXT_KEY_HAN_EVT_JY2_TITLE")
	end)
	if ok and type(text) == "string" then
		if text:find("東方朔", 1, true) then
			loc = "zh_Hant_HK"
		elseif text:find("东方朔", 1, true) then
			loc = "zh_CN"
		end
	end
	return loc
end

local function EventTitle(id)
	if not id then return "" end
	local ok, text = pcall(function()
		return Locale.ConvertTextKey("TXT_KEY_HAN_EVT_" .. tostring(id) .. "_TITLE")
	end)
	if ok and type(text) == "string" then
		text = text:gsub("%[ICON_[%w_]+%]", "")
		return text
	end
	return ""
end

local function FrameIndex()
	local idx = math.floor(g_Progress * (FRAME_COUNT - 1) + 0.5) + 1
	if idx < 1 then idx = 1 elseif idx > FRAME_COUNT then idx = FRAME_COUNT end
	return idx
end

local function SelectTitle()
	local active, useBand, useSeal = Controls.TitleA, false, false
	if g_TitleUseEN then
		active = (g_Style == "C") and Controls.TitleENC or Controls.TitleENA
	else
		if g_Style == "B" then
			active, useBand = Controls.TitleB, true
		elseif g_Style == "C" then
			active = Controls.TitleC
		else
			active, useSeal = Controls.TitleA, true
		end
	end
	return active, useBand, useSeal
end

local function SetTitleExtrasAlpha(a)
	for _, c in ipairs(g_TitleExtra) do
		c:SetAlpha(a)
	end
end

local function ApplyLayout()
	local idx = FrameIndex()
	local visW = FRAME_WIDTHS[idx]
	-- 从竹简右缘“长出来”的 AI 做旧纸条（74x26，左端卷起并以红绳系在竹简边缘上）；不再有箭头
	local w = visW + 70
	local slipLeft = 3 + visW - 10
	local center = slipLeft + 44

	Controls.NoticeRoot:SetSizeVal(w, TAB_H)
	-- C,T 锚点：x 为中心偏移；左缘始终贴住 HUD 右缘（屏幕中心 +243）
	Controls.NoticeRoot:SetOffsetVal(HUD_RIGHT + w / 2, HUD_TOP)
	Controls.NoticeButton:SetSizeVal(w, TAB_H)

	-- 关键：Image 尺寸固定 137x80（与图集单帧 1:1），只切换图集偏移，不缩放纹理
	Controls.Scroll:SetTextureOffsetVal((idx - 1) * FRAME_W, 0)
	Controls.Scroll:SetAlpha(g_FlashAlpha)

	-- 纸条插画固定 74x26，深墨数字写在纸条中央（不透明纸面，不再有半透明暗底）
	Controls.PaperSlip:SetOffsetVal(slipLeft, 31)
	if g_Count >= 10 then
		Controls.CountTens:SetOffsetVal(center - 14, 34)
		Controls.CountOnes:SetOffsetVal(center, 34)
	else
		Controls.CountOnes:SetOffsetVal(center - 7, 34)
	end

	-- 展开到约 90% 后在平铺竹简上淡入当前待处理事件标题（直接显示文字，不做贴图）
	local titleA = 0
	if g_TitleText ~= "" then
		titleA = math.max(0, math.min(1, (g_Progress - TITLE_START) / (1 - TITLE_START)))
	end
	g_TitleAlpha = titleA
	local active, useBand, useSeal = SelectTitle()
	local allTitles = {Controls.TitleA, Controls.TitleB, Controls.TitleC, Controls.TitleENA, Controls.TitleENC}
	if titleA > 0.01 then
		Controls.TitleBox:SetHide(false)
		for _, lbl in ipairs(allTitles) do
			lbl:SetHide(lbl ~= active)
		end
		active:SetHide(false)
		active:SetAlpha(titleA * g_FlashAlpha)
		Controls.TitleBand:SetHide(not useBand)
		Controls.Seal:SetHide(not useSeal)
		g_TitleExtra = {}
		if useBand then
			Controls.TitleBand:SetAlpha(titleA * g_FlashAlpha)
			g_TitleExtra[#g_TitleExtra + 1] = Controls.TitleBand
		end
		if useSeal then
			Controls.Seal:SetAlpha(titleA * g_FlashAlpha)
			g_TitleExtra[#g_TitleExtra + 1] = Controls.Seal
		end
		g_TitleActive = active
	else
		Controls.TitleBox:SetHide(true)
		Controls.TitleBand:SetHide(true)
		Controls.Seal:SetHide(true)
		g_TitleActive = nil
		g_TitleExtra = {}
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

	local n, firstId = ActiveQueue()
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
		g_FlashAlpha = 1
		g_TitleAlpha = 0
		g_TitleActive = nil
		g_TitleExtra = {}
		Controls.NoticeRoot:SetHide(true)
		Controls.TurnBlock:SetHide(true)
		Controls.TitleBox:SetHide(true)
		Controls.TitleBand:SetHide(true)
		Controls.Seal:SetHide(true)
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

	-- 当前待选第一条事件的标题（纯文字 Label；无标题时只显示竹简与数量）
	local loc = CurrentEventLocale()
	g_TitleUseEN = (loc == "en_US")
	g_TitleText = EventTitle(firstId)
	if g_TitleText ~= "" then
		Controls.TitleA:SetText(g_TitleText)
		Controls.TitleB:SetText(g_TitleText)
		Controls.TitleC:SetText(g_TitleText)
		Controls.TitleENA:SetText(g_TitleText)
		Controls.TitleENC:SetText(g_TitleText)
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
		g_FlashAlpha = 0.55 + 0.45 * math.abs(math.cos(phase * math.pi * 2))
		Controls.Scroll:SetAlpha(g_FlashAlpha)
		if g_TitleActive and g_TitleAlpha > 0.01 then
			g_TitleActive:SetAlpha(g_TitleAlpha * g_FlashAlpha)
		end
		SetTitleExtrasAlpha(g_TitleAlpha * g_FlashAlpha)
	elseif g_FlashUntil > 0 then
		g_FlashUntil = 0
		g_FlashAlpha = 1
		Controls.Scroll:SetAlpha(1)
		if g_TitleActive and g_TitleAlpha > 0.01 then
			g_TitleActive:SetAlpha(g_TitleAlpha)
		end
		SetTitleExtrasAlpha(g_TitleAlpha)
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

-- 本地测试：右键竹简循环标题方案 A -> B -> C；最终版本选定后可移除
local function CycleStyle()
	local idx = 1
	for i, s in ipairs(STYLE_ORDER) do
		if s == g_Style then idx = i end
	end
	g_Style = STYLE_ORDER[(idx % #STYLE_ORDER) + 1]
	print("[Han] EventNotice title style -> " .. g_Style .. " (right-click bamboo to cycle A/B/C)")
	if g_Visible then
		ApplyLayout()
	end
end

Controls.NoticeButton:RegisterCallback(Mouse.eLClick, OnNoticeClick)
Controls.NoticeButton:RegisterCallback(Mouse.eMouseEnter, function() SetHover(true) end)
Controls.NoticeButton:RegisterCallback(Mouse.eMouseExit, function() SetHover(false) end)
Controls.NoticeButton:RegisterCallback(Mouse.eRClick, CycleStyle)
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
	g_FlashAlpha = 1
	g_TitleAlpha = 0
	g_TitleActive = nil
	g_TitleExtra = {}
	Controls.NoticeRoot:SetHide(true)
	Controls.TurnBlock:SetHide(true)
	Controls.TitleBox:SetHide(true)
	Controls.TitleBand:SetHide(true)
	Controls.Seal:SetHide(true)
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
print("[Han] EventNotice loaded (title style " .. g_Style .. "; right-click bamboo to cycle A/B/C)")
