--==========================================================================================================================
-- 大汉编年 · HUD 事件待处理提示（一体竹简+书签 · 方案 A）
--
--   竹简与夹在竹片里的书签是 Seedream 5.5 一体绘制的同一张图：
--     默认高清字体版与备用贴图兼容版均使用「月白」主题（UI/HanEventNoticeTheme.lua）
--     青竹主题保留在 variants/ 作为可选备份
--   图集 16 帧（每帧 W x 80，W 由主题给出）；每一帧都带书签：
--     收起：帧 0，卷起的竹简在最上层，书签从卷轴右侧露出，数量显示在书签上；
--     悬停：逐帧向右展开，书签随竹简右缘一起右移；移出：倒放卷回。
--   只改 TextureOffsetVal，不拉伸。标题与数量都直接用 Label 文字（无标题/数字贴图）。
--   标题 TwCenMT24 淡墨大字居中于竹面；朱印 24x24 放在标题左侧，位置按标题实测宽度计算。
--   数量 TwCenMT16 深墨色，居中于当前帧的书签纸面。
--   不自动弹窗、不自动连弹；静止时不运行 Update。
--   数据源：HanEventsData.GetQueue()（C++ CvModEvents 队列）。
--==========================================================================================================================
include("HanCivGate")
include("HanEventsData")
include("HanEventNoticeTheme")

local THEME = HanEventNoticeTheme
local FRAME_W = THEME.frameW
local FRAME_H = THEME.frameH
local CONTENT_W = THEME.contentWidths
local DIGIT_CX = THEME.digitCxs
local DIGIT_CY = THEME.digitCy
local TITLE_CX = THEME.titleCx
local TITLE_CY = THEME.titleCy
local SEAL_PX = THEME.sealPx
local GAP = THEME.gap
local FRAME_COUNT = #CONTENT_W
local SCROLL_TOP = 4       -- Scroll 在 NoticeRoot 内的 y 偏移（与 XML 一致）
local TAB_H = 88
local HUD_RIGHT = 243      -- HanChronicleHUD 右缘相对屏幕中心的偏移（HUD 宽 486）
local HUD_TOP = 34
local TITLE_BOX_W, TITLE_BOX_H = 150, 54
local COUNT_BOX_W, COUNT_BOX_H = 60, 20
local EXPAND_SEC = 0.80
local COLLAPSE_SEC = 0.65
local TITLE_START = 0.90   -- 展开到 90% 后标题与朱印开始淡入
local SETTLE_SEC = 3.0     -- 启动/读档/回合开始后的短暂重查窗口，捕获延迟恢复的事件队列
local SETTLE_STEP = 0.2
local FLASH_SEC = 0.45     -- 玩家点击被拦下的「下一回合」时，竹简短暂闪烁提示（不是常驻呼吸）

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

-- 标题实际渲染宽度（用于把朱印放到标题左侧，避免不同字体度量下重叠）
local function MeasureTitleWidth(lbl, fallback)
	local w = nil
	pcall(function()
		lbl:CalculateSize()
		w = lbl:GetSizeX()
	end)
	if not w or w <= 0 then w = fallback end
	if w > THEME.frameW - 60 then w = THEME.frameW - 60 end
	return w
end

local function ZhCharCount(text)
	local n = 0
	for _ in text:gmatch("[^\128-\191]") do n = n + 1 end
	return n
end

local function SetTitleExtrasAlpha(a)
	for _, c in ipairs(g_TitleExtra) do
		c:SetAlpha(a)
	end
end

local function ApplyLayout()
	local idx = FrameIndex()
	local w = CONTENT_W[idx]

	Controls.NoticeRoot:SetSizeVal(w, TAB_H)
	-- C,T 锚点：x 为中心偏移；左缘始终贴住 HUD 右缘（屏幕中心 +243）
	Controls.NoticeRoot:SetOffsetVal(HUD_RIGHT + w / 2, HUD_TOP)
	Controls.NoticeButton:SetSizeVal(w, TAB_H)

	-- 关键：Image 尺寸固定 Wx80（与图集单帧 1:1），只切换图集偏移，不缩放纹理
	Controls.Scroll:SetTextureOffsetVal((idx - 1) * FRAME_W, 0)
	Controls.Scroll:SetAlpha(g_FlashAlpha)

	-- 数量：直接 Label 文字，CountBox 中心对齐到当前帧的书签纸面中心
	local dcx = DIGIT_CX[idx]
	Controls.CountBox:SetOffsetVal(dcx - COUNT_BOX_W / 2, SCROLL_TOP + DIGIT_CY - COUNT_BOX_H / 2)
	Controls.CountText:SetAlpha(g_FlashAlpha)

	-- 标题（方案 A）：文字始终居中于竹面中心；朱印放在标题左侧，间距 GAP
	local titleA = 0
	if g_TitleText ~= "" then
		titleA = math.max(0, math.min(1, (g_Progress - TITLE_START) / (1 - TITLE_START)))
	end
	g_TitleAlpha = titleA
	Controls.TitleBox:SetOffsetVal(TITLE_CX - TITLE_BOX_W / 2, SCROLL_TOP + TITLE_CY - TITLE_BOX_H / 2)
	local active = g_TitleUseEN and Controls.TitleEN or Controls.TitleA
	local other = g_TitleUseEN and Controls.TitleA or Controls.TitleEN
	if titleA > 0.01 then
		Controls.TitleBox:SetHide(false)
		other:SetHide(true)
		active:SetHide(false)
		active:SetAlpha(titleA * g_FlashAlpha)
		local fallback = g_TitleUseEN and 100 or (ZhCharCount(g_TitleText) * 21)
		local tw = MeasureTitleWidth(active, fallback)
		local sealX = TITLE_CX - tw / 2 - GAP - SEAL_PX
		if sealX < 4 then sealX = 4 end
		Controls.Seal:SetOffsetVal(sealX, SCROLL_TOP + TITLE_CY - SEAL_PX / 2)
		Controls.Seal:SetHide(false)
		Controls.Seal:SetAlpha(titleA * g_FlashAlpha)
		g_TitleActive = active
		g_TitleExtra = {Controls.Seal}
	else
		Controls.TitleBox:SetHide(true)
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
		Controls.Seal:SetHide(true)
		Controls.Scroll:SetAlpha(1)
		Controls.CountText:SetAlpha(1)
		return
	end
	if n > 99 then n = 99 end
	g_Visible = true
	g_Count = n

	-- 数量：直接文字（不再使用数字贴图）
	Controls.CountText:SetText(tostring(n))

	-- 当前待选第一条事件的标题（纯文字 Label）
	local loc = CurrentEventLocale()
	g_TitleUseEN = (loc == "en_US")
	g_TitleText = EventTitle(firstId)
	if g_TitleText ~= "" then
		Controls.TitleA:SetText(g_TitleText)
		Controls.TitleEN:SetText(g_TitleText)
	end
	Controls.NoticeRoot:SetHide(false)
	-- 透明遮罩只盖住右下角「下一回合」按钮，待选事件存在且轮到玩家操作时显示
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
		Controls.CountText:SetAlpha(g_FlashAlpha)
		if g_TitleActive and g_TitleAlpha > 0.01 then
			g_TitleActive:SetAlpha(g_TitleAlpha * g_FlashAlpha)
		end
		SetTitleExtrasAlpha(g_TitleAlpha * g_FlashAlpha)
	elseif g_FlashUntil > 0 then
		g_FlashUntil = 0
		g_FlashAlpha = 1
		Controls.Scroll:SetAlpha(1)
		Controls.CountText:SetAlpha(1)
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
	g_FlashAlpha = 1
	g_TitleAlpha = 0
	g_TitleActive = nil
	g_TitleExtra = {}
	Controls.NoticeRoot:SetHide(true)
	Controls.TurnBlock:SetHide(true)
	Controls.TitleBox:SetHide(true)
	Controls.Seal:SetHide(true)
	Controls.Scroll:SetAlpha(1)
	Controls.CountText:SetAlpha(1)
	MarkDirty()
end)
Events.SerialEventExitCityScreen.Add(MarkDirty)

ContextPtr:SetHide(false)
-- 图集单帧宽由主题给出（月白 247）：一次性把 Image 尺寸设为 1:1 原尺寸
Controls.Scroll:SetSizeVal(FRAME_W, FRAME_H)
Refresh()
-- 脚本加载时存档队列可能尚未恢复：开启启动重查窗口（3 秒后自动结束）
g_SettleUntil = os.clock() + SETTLE_SEC
g_SettleNext = 0
EnsureUpdate()
print("[Han] EventNotice loaded: theme=" .. tostring(THEME.name) .. " frame=" .. tostring(FRAME_W) .. "x" .. tostring(FRAME_H)
	.. " (title style A: ink text + 24px seal on the left; count is Label text)")
