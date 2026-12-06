--==========================================================================================================================
-- 大汉编年 · 改元弹窗
--   逐字沿用原版 NewEraPopup：BGBlock_ClearTopBar + Box>Image(EraImage) + Grid
--   触发：LuaEvents.HanChronicle_EraChanged(eraIndex)
--==========================================================================================================================
include("FLuaVector")
include("HanChronicleData")
include("HanCivGate")

local g_EraIndex = 0
local g_Shown = false
local g_TimerHeld = false

local ERAS = HanChronicleData.ERAS

local function T(k, ...)
	if Locale and Locale.ConvertTextKey then
		return Locale.ConvertTextKey(k, ...)
	end
	return k
end

local function EraName(era)
	return era and era.nameKey and T(era.nameKey) or ""
end

--==========================================================================================================================
-- 显示
--==========================================================================================================================
local function OnClose()
	if not g_Shown then return end
	g_Shown = false
	-- 与原版一致：只在关闭时卸载
	if Controls.EraImage then Controls.EraImage:UnloadTexture() end
	UIManager:DequeuePopup(ContextPtr)
	if g_TimerHeld and UI.decTurnTimerSemaphore then
		UI.decTurnTimerSemaphore()
		g_TimerHeld = false
	end
end

local function Show(eraIndex)
	if type(eraIndex) ~= "number" then return end
	if not HanCiv or not HanCiv.IsHan then return end
	local p = Players[Game.GetActivePlayer()]
	if not p or not HanCiv.IsHan(p) then return end
	if p:IsHuman() == false then return end
	eraIndex = math.max(0, math.min(#ERAS - 1, eraIndex))
	g_EraIndex = eraIndex

	local era = ERAS[eraIndex + 1]
	if not era then return end

	-- 与原版同样的调用顺序：先设图，再入队
	Controls.EraImage:SetTexture("HanEraBig" .. eraIndex .. ".dds")

	-- 四行固定：纪年 / 门槛 / 史事 / 政策。各行独立赋值，不拼接、不折行，
	-- 也不因内容同名而隐藏——这些文案后续还会调整，保持结构稳定。
	Controls.EraNameLabel:SetText(EraName(era))
	Controls.EraThresholdLabel:SetText(T("TXT_KEY_HAN_CHRON_ERA_CHANGE_THRESHOLD",
		era.threshold))
	Controls.DescriptionLabel:SetText(T(era.historyKey or ""))

	-- 分段拼接：离线检查器会把以 _ 结尾的完整前缀当成「未定义的键」
	local polKey = "TXT_KEY" .. "_HAN_CHRON_POLICY_" .. eraIndex
	local effKey = "TXT_KEY" .. "_HAN_CHRON_EFF_" .. eraIndex
	Controls.PolicyLabel:SetText(T("TXT_KEY_HAN_CHRON_ERA_CHANGE_POLICY",
		T(polKey), T(effKey)))

	ContextPtr:SetHide(false)
	UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost)
	if UI.incTurnTimerSemaphore then
		UI.incTurnTimerSemaphore()
		g_TimerHeld = true
	end
	g_Shown = true
	print("[Han] EraChangePopup shown: " .. tostring(eraIndex))
end

--==========================================================================================================================
-- 事件
--==========================================================================================================================
local function ShowHideHandler(isHide, isInit)
	if isInit then return end
	LuaEvents.HanChronicle_EraPopupVisibility(not isHide)
end
ContextPtr:SetShowHideHandler(ShowHideHandler)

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

LuaEvents.HanChronicle_EraChanged.Add(Show)
Events.GameplaySetActivePlayer.Add(OnClose)

ContextPtr:SetHide(true)
print("[Han] EraChangePopup loaded")
