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

-- 必须自己 include：每个 InGameUIAddin 是独立 Lua State，
-- 别处（HanOverview/HanEvents）里的 HanRelics 在本 Context 里不可见。
-- 少了这一行，Render 里 HanRelics.DEFS 为 nil，取不到图 → 弹窗空白。
include("HanRelics")

local iconTextureOffsets = {
	GREAT_WORK_ART = { u = 128, v = 0 },
	GREAT_WORK_MUSIC = { u = 0, v = 128 },
	GREAT_WORK_LITERATURE = { u = 128, v = 128 },
}

local g_Data = nil            -- { index = 杰作实例索引, id = 宝物 id, house = 馆 }
local g_AnimUpdate = nil

-- 大图尺寸兜底上限（**不是**主要手段）
--   Civ5 不会自动缩放插图：Image:SetTextureAndResize() 会把控件设成纹理原生像素。
--   所以尺寸首先由图片本身决定 —— 宝物图已按 320×411 出（见 pack 脚本），
--   弹窗随之变成 353×498。这里只防止将来换成大图时再次撑爆屏幕。
local MAX_SPLASH_W, MAX_SPLASH_H = 480, 560
local g_TimerHeld = false        -- 回合计时器是否已由本 Context 持有

-- 同一次显示只渲染一次。
-- 之前 ShowFor 既 SetHide(false) 又直接调 Render，QueuePopup 还会再触发一次
-- ShowHideHandler，导致同一帧里 SetTextureAndResize 跑了 3 次 ——
-- DX11 纹理停在未完成状态，画面就变成一整块红色。原版只由 handler 渲染一次。
local g_RenderedFor = nil

-- SetHide(false) 与 QueuePopup 都可能触发 ShowHideHandler，
-- 用布尔标记保证加减配对，避免回合结束被卡住。
local function AcquireTimer()
	if not g_TimerHeld and UI and UI.incTurnTimerSemaphore then
		UI.incTurnTimerSemaphore()
		g_TimerHeld = true
	end
end

local function ReleaseTimer()
	if g_TimerHeld and UI and UI.decTurnTimerSemaphore then
		UI.decTurnTimerSemaphore()
		g_TimerHeld = false
	end
end
local m_fOriginalSizeX, m_fOriginalSizeY = 0, 0

local gwsWidth, gwsHeight = Controls.GreatWorkSplash:GetSizeVal()
local windowWidth, windowHeight = Controls.Window:GetSizeVal()
local deltaWidth = windowWidth - gwsWidth
local deltaHeight = windowHeight - gwsHeight

--==========================================================================================================================
-- 显示入口
--==========================================================================================================================
-- 前向声明：ShowFor 要用 Render，而 Render 定义在下面
local Render

local function ShowFor(idOrIndex, maybeIndex)
	-- 新签名 ShowFor(relicId, gwIdx)；旧签名 ShowFor(gwIdx) 仍兼容
	local relicId, index
	if type(idOrIndex) == "string" then
		relicId = idOrIndex
		index = maybeIndex
	else
		index = idOrIndex
	end
	if not index or index < 0 then index = -1 end
	print(string.format("[Han] RelicPopup show: id=%s index=%s",
		tostring(relicId), tostring(index)))
	g_Data = { index = index, id = relicId }
	g_RenderedFor = nil              -- 新内容，允许重新渲染

	-- 已经在显示（例如刚弹过馆插画）：直接换内容。
	-- 此时 SetHide(false) 是空操作，不会触发 ShowHideHandler，
	-- 若不显式调 Render，画面会停在上一张图上。
	if not ContextPtr:IsHidden() then
		Render()
		return
	end

	ContextPtr:SetHide(false)        -- 触发 ShowHideHandler → Render
	UIManager:QueuePopup(ContextPtr, PopupPriority.GreatWorkPopup)
end
LuaEvents.HanRelics_ShowGreatWork.Add(ShowFor)

-- 对外：按宝物 id 显示（T01..T10）
local function ShowForRelicId(id)
	if not HanRelics then return end
	local idx = HanRelics.GreatWorkIndexOf and HanRelics.GreatWorkIndexOf(id)
	ShowFor(id, idx or -1)
end
LuaEvents.HanRelics_ShowByRelicId.Add(ShowForRelicId)

-- 馆落成插画：宝物弹窗优先，正在显示时直接跳过（三馆同时建只显示第一个）
local function ShowHouse(house)
	if not house then return end
	if not ContextPtr:IsHidden() then
		print("[Han] RelicPopup showHouse 跳过（已在显示）: " .. tostring(house))
		return
	end
	print("[Han] RelicPopup showHouse: " .. tostring(house))
	g_Data = { kind = "house", house = house }
	g_RenderedFor = nil
	ContextPtr:SetHide(false)
	UIManager:QueuePopup(ContextPtr, PopupPriority.GreatWorkPopup)
end
LuaEvents.HanRelics_ShowHouse.Add(ShowHouse)

--==========================================================================================================================
-- 关闭
--==========================================================================================================================
local function OnClose()
	-- 兜底：即使 DequeuePopup 没生效（例如没走过正常入队路径），
	-- 也直接把窗口藏起来并释放计时器，避免出现「关不掉的弹窗」。
	UIManager:DequeuePopup(ContextPtr)
	ContextPtr:SetHide(true)
	ReleaseTimer()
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
-- 渲染主体。既由 ShowFor 直接调用，也由 ShowHideHandler 兜底调用。
Render = function()
	if not g_Data then
		print("[Han] RelicPopup render: g_Data 为空，跳过")
		return false
	end
	if g_RenderedFor == g_Data then
		-- 同一次显示重复调用：直接返回，避免重复加载纹理
		return true
	end
	g_RenderedFor = g_Data
	local iGWIndex = g_Data.index
	local relicId = g_Data.id
	local houseKey = g_Data.house

	-- 馆插画模式：直接用 HOUSES 里的 splash 与 nameKey
	if houseKey and HanRelics and HanRelics.HOUSES then
		local H = HanRelics.HOUSES[houseKey]
		if H and H.splash then
			local image = H.splash
			pcall(function() Controls.GreatWorkSplash:SetTextureAndResize(image) end)
			print("[Han] RelicPopup house texture=" .. tostring(image))
			do
				local w, h = Controls.GreatWorkSplash:GetSizeVal()
				if w and h and w > 0 and h > 0 then
					local scale = math.min(1, MAX_SPLASH_W / w, MAX_SPLASH_H / h)
					if scale < 1 then
						w = math.floor(w * scale); h = math.floor(h * scale)
						Controls.GreatWorkSplash:SetSizeVal(w, h)
					end
				end
			end
			m_fOriginalSizeX, m_fOriginalSizeY = Controls.GreatWorkSplash:GetSizeVal()
			Controls.Window:SetSizeVal(m_fOriginalSizeX + deltaWidth,
			                           m_fOriginalSizeY + deltaHeight)
			Controls.GreatWorkSplashClip:SetSizeVal(m_fOriginalSizeX, m_fOriginalSizeY)
			Controls.GreatWorkSplashContainer:SetSizeVal(m_fOriginalSizeX, m_fOriginalSizeY)
			Controls.GreatWorkSplashClip:ReprocessAnchoring()
			Controls.GreatWorkSplashContainer:ReprocessAnchoring()
			if H.nameKey then
				pcall(function() Controls.Title:LocalizeAndSetText(H.nameKey) end)
			end
			pcall(function() Controls.LowerCaption:SetText("") end)
			pcall(function() Controls.LowerCaptionFrame:SetSizeVal(10, 46) end)
			pcall(function() Controls.Quote:SetHide(true) end)
			pcall(function() Controls.TopIcon:SetHide(true) end)
			return true
		end
	end
	pcall(function() Controls.TopIcon:SetHide(false) end)

	-- 宝物 id 是我们自己的主线数据，优先用它取类型/图/标题；
	-- 只有「创作者」需要实例索引，取不到就留空。
	-- 不再依赖 Game.GetGreatWorkType（日志实测它对实例 0 返回 0，
	-- 而 GameInfo.GreatWorks[0] 查不到，导致整段渲染中断）。
	local eGWType, imageFile, titleKey
	if relicId and HanRelics and HanRelics.DEFS then
		local num = tonumber(string.match(tostring(relicId), "T(%d+)"))
		if num then
			pcall(function()
				eGWType = GameInfoTypes[string.format("GREAT_WORK_HAN_T%02d", num)]
			end)
			titleKey = string.format("TXT_KEY_HAN_GW_T%02d", num)
		end
		for _, d in ipairs(HanRelics.DEFS) do
			if d.id == relicId then
				imageFile = d.art
				break
			end
		end
	end

	if not imageFile then
		print("[Han] RelicPopup render: 拿不到宝物图 id=" .. tostring(relicId))
		OnClose()
		return false
	end

	-- 引文：我们的杰作没有 Quote，保持隐藏即可
	local greatWork = nil
	if eGWType then
		pcall(function() greatWork = GameInfo.GreatWorks[eGWType] end)
	end

	-- 大图（直接用宝物自己的插画，不查数据库）
	local image = imageFile

	-- 左上角类别图标：我们的宝物统一按「艺术品」显示
	local off = iconTextureOffsets["GREAT_WORK_ART"]
	if off ~= nil then
		pcall(function() Controls.TopIcon:SetTextureOffsetVal(off.u, off.v) end)
	end

	-- 纹理加载诊断：失败时 Lua.log 能直接看出是找不到图还是解码失败
	local okTex, errTex = pcall(function()
		Controls.GreatWorkSplash:SetTextureAndResize(image)
	end)
	print(string.format("[Han] RelicPopup texture=%s ok=%s %s",
		tostring(image), tostring(okTex), tostring(errTex or "")))
	-- 等比缩到上限内
	do
		local w, h = Controls.GreatWorkSplash:GetSizeVal()
		if w and h and w > 0 and h > 0 then
			local scale = math.min(1, MAX_SPLASH_W / w, MAX_SPLASH_H / h)
			if scale < 1 then
				w = math.floor(w * scale)
				h = math.floor(h * scale)
				Controls.GreatWorkSplash:SetSizeVal(w, h)
			end
		end
	end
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

	-- 标题：直接用宝物自己的文本键（不依赖数据库记录）
	if titleKey then
		pcall(function() Controls.Title:LocalizeAndSetText(titleKey) end)
	end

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

	if greatWork ~= nil and greatWork.Quote ~= nil then
		Controls.Quote:LocalizeAndSetText(greatWork.Quote)
		Controls.Quote:SetHide(false)
	else
		Controls.Quote:SetHide(true)
	end
	return true
end

-- 引擎触发的显示路径（入队后被真正 Show 出来）也要能渲染
function ShowHideHandler(bIsHide, bInitState)
	if bInitState then return end

	if bIsHide then
		ReleaseTimer()
		ContextPtr:ClearUpdate()
		pcall(function() Controls.GreatWorkSplash:UnloadTexture() end)
		g_AnimUpdate = nil
		-- 关键：**不清空 g_Data**。
		--   原版 GreatWorkPopup 的 g_PopupInfo 只在 OnPopup 里设置一次，
		--   隐藏分支（L168-176）里从不清空。因为本弹窗被更高优先级的窗口
		--   （如历史事件弹窗）盖住时会经历一次 hide→show，
		--   若这时把数据清了，重新显示出来就是一块空白。
		--   实测日志：texture ok=true 之后 "g_Data 为空，跳过"，正是此因。
		g_RenderedFor = nil          -- 但要允许下次显示重新渲染（纹理已卸载）
		return
	end

	AcquireTimer()
	Render()
end
ContextPtr:SetShowHideHandler(ShowHideHandler)

-- 本文件被注册为 InGameUIAddin，Context 一加载就会渲染；
-- 必须显式隐藏，否则开局就看到一个空的「Wonders Name」窗口。
ContextPtr:SetHide(true)

Events.GameplaySetActivePlayer.Add(OnClose)

print("[Han] RelicPopup loaded")
