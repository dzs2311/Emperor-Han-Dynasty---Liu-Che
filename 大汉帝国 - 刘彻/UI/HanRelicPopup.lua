--==========================================================================================================================
-- 大汉秘府 · 宝物获取弹窗
--
--   本体是原版 GreatWorkPopup 的复制：布局、动画、字号全部沿用原版，
--   只把触发源从 SerialEventGameMessagePopup 换成我们自己的 LuaEvent。
--
--   为什么能直接复用：
--     原版弹窗读的就是杰作自己的字段——
--       大图   GameInfo.GreatWorks[type].Image        → 我们的 Han_Treasure_XXX.dds
--       标题   Game.GetGreatWorkArtist(index)         → CreateGreatWork 时传的「汉家」
--       名号   greatWork.Description                  → TXT_KEY_HAN_GW_T01
--       引言   greatWork.Quote                        → 未填则隐藏
--     所以宝物一进秘府，原版弹窗自然能显示，不需要重画任何界面。
--
--   两处用途共用本弹窗：
--     ① 事件里选到「宝物」选项 → HanRelics.Grant 发出 Show 事件
--     ② 总览宝物格点击        → 发出同一个 Show 事件
--==========================================================================================================================

include("IconSupport")
include("InfoTooltipInclude")
include("CommonBehaviors")

local iconTextureOffsets = {
	GREAT_WORK_ART = { u = 128, v = 0 },
	GREAT_WORK_MUSIC = { u = 0, v = 128 },
	GREAT_WORK_LITERATURE = { u = 128, v = 128 },
}

local g_Data = nil            -- { index = 杰作实例索引 }
local g_AnimUpdate = nil
local m_fOriginalSizeX, m_fOriginalSizeY = 0, 0

local gwsWidth, gwsHeight = Controls.GreatWorkSplash:GetSizeVal()
local windowWidth, windowHeight = Controls.Window:GetSizeVal()
local deltaWidth = windowWidth - gwsWidth
local deltaHeight = windowHeight - gwsHeight

--==========================================================================================================================
-- 显示入口
--==========================================================================================================================
local function ShowFor(index)
	if not index or index < 0 then return end
	g_Data = { index = index }
	UIManager:QueuePopup(ContextPtr, PopupPriority.GreatWorkPopup)
end
LuaEvents.HanRelics_ShowGreatWork.Add(ShowFor)

-- 对外：按宝物 id 显示（T01..T10）
local function ShowForRelicId(id)
	if not HanRelics then return end
	local idx = HanRelics.GreatWorkIndexOf and HanRelics.GreatWorkIndexOf(id)
	if idx and idx >= 0 then ShowFor(idx) end
end
LuaEvents.HanRelics_ShowByRelicId.Add(ShowForRelicId)

--==========================================================================================================================
-- 关闭
--==========================================================================================================================
local function OnClose()
	UIManager:DequeuePopup(ContextPtr)
end
Controls.CloseButton:RegisterCallback(Mouse.eLClick, OnClose)

function InputHandler(uiMsg, wParam, lParam)
	if uiMsg == KeyEvents.KeyDown then
		if wParam == Keys.VK_ESCAPE or wParam == Keys.VK_RETURN then
			OnClose()
			return true
		end
	end
end
ContextPtr:SetInputHandler(InputHandler)

--==========================================================================================================================
-- 渲染（沿用原版逻辑，去掉 Firaxis 遗留的调试输出）
--==========================================================================================================================
function ShowHideHandler(bIsHide, bInitState)
	if bInitState then return end

	if bIsHide then
		UI.decTurnTimerSemaphore()
		ContextPtr:ClearUpdate()
		pcall(function() Controls.GreatWorkSplash:UnloadTexture() end)
		g_Data = nil
		return
	end

	UI.incTurnTimerSemaphore()

	if not g_Data then return end
	local iGWIndex = g_Data.index

	local eGWType
	local okT = pcall(function() eGWType = Game.GetGreatWorkType(iGWIndex) end)
	if not okT or not eGWType then
		OnClose()
		return
	end

	local greatWork
	local okW = pcall(function() greatWork = GameInfo.GreatWorks[eGWType] end)
	if not okW or not greatWork then
		OnClose()
		return
	end

	-- 大图
	local image = greatWork.Image
	if image == nil then image = "GW_Starry_Night.dds" end

	local off = iconTextureOffsets[greatWork.GreatWorkClassType]
	if off ~= nil then
		pcall(function() Controls.TopIcon:SetTextureOffsetVal(off.u, off.v) end)
	end

	pcall(function() Controls.GreatWorkSplash:SetTextureAndResize(image) end)
	m_fOriginalSizeX, m_fOriginalSizeY = Controls.GreatWorkSplash:GetSizeVal()

	Controls.Window:SetSizeVal(m_fOriginalSizeX + deltaWidth,
	                           m_fOriginalSizeY + deltaHeight)
	Controls.GreatWorkSplashClip:SetSizeVal(m_fOriginalSizeX, m_fOriginalSizeY)

	g_AnimUpdate = ZoomOutEffect{
		SplashControl = Controls.GreatWorkSplash,
		ScaleFactor = 0.5,
		AnimSeconds = 5,
	}
	ContextPtr:SetUpdate(function(dTime)
		if g_AnimUpdate == nil or g_AnimUpdate(dTime) == true then
			ContextPtr:ClearUpdate()
		end
	end)

	-- 标题：原版用创作者名；我们的杰作创作者是「汉家」，
	-- 与其显示「汉家」不如直接显示宝物名（Description），更有辨识度。
	pcall(function()
		Controls.Title:LocalizeAndSetText(greatWork.Description)
	end)

	-- 下方题名：原版放 Description；这里放创作者/类别说明
	local lcMaxWidth = m_fOriginalSizeX + deltaWidth - 34
	Controls.LowerCaption:SetWrapWidth(lcMaxWidth)
	pcall(function()
		local artistLine = ""
		local okA, art = pcall(function() return Game.GetGreatWorkArtist(iGWIndex) end)
		if okA and art and art ~= "" then
			artistLine = Locale.Lookup(art)
		end
		Controls.LowerCaption:SetText(artistLine)
	end)

	local lcWidth = Controls.LowerCaption:GetSizeVal()
	local lcNewWidth = math.min(lcWidth + 100, lcMaxWidth)
	Controls.LowerCaptionFrame:SetSizeVal(lcNewWidth, 46)
	Controls.LowerCaptionFrame:SetDisabled(true)
	Controls.LowerCaptionFrame:ReprocessAnchoring()
	Controls.GreatWorkSplashClip:ReprocessAnchoring()
	Controls.GreatWorkSplashContainer:SetSizeVal(m_fOriginalSizeX, m_fOriginalSizeY)
	Controls.GreatWorkSplashContainer:ReprocessAnchoring()

	if greatWork.Quote ~= nil then
		Controls.Quote:LocalizeAndSetText(greatWork.Quote)
		Controls.Quote:SetHide(false)
	else
		Controls.Quote:SetHide(true)
	end
end
ContextPtr:SetShowHideHandler(ShowHideHandler)

Events.GameplaySetActivePlayer.Add(OnClose)

print("[Han] RelicPopup loaded")
