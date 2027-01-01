--==========================================================================================================================
-- 大汉编年 · 改元弹窗
--   逐字沿用原版 NewEraPopup：BGBlock_ClearTopBar + Box>Image(EraImage) + Grid
--   触发：LuaEvents.HanChronicle_TierChanged(tierIndex)
--==========================================================================================================================
include("FLuaVector")
include("HanChronicleData")
include("HanCivGate")

local g_TierIndex = 0
local g_Shown = false
local g_TimerHeld = false

local TIERS = HanChronicleData.TIERS

local function T(k, ...)
	if Locale and Locale.ConvertTextKey then
		return Locale.ConvertTextKey(k, ...)
	end
	return k
end

local function TierName(tier)
	return tier and tier.nameKey and T(tier.nameKey) or ""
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

local function Show(tierIndex)
	if type(tierIndex) ~= "number" then return end
	if not HanCiv or not HanCiv.IsHan then return end
	local p = Players[Game.GetActivePlayer()]
	if not p or not HanCiv.IsHan(p) then return end
	if p:IsHuman() == false then return end
	tierIndex = math.max(0, math.min(#TIERS - 1, tierIndex))
	g_TierIndex = tierIndex

	local tier = TIERS[tierIndex + 1]
	if not tier then return end

	-- 与原版同样的调用顺序：先设图，再入队
	Controls.EraImage:SetTexture("HanEraBig" .. tierIndex .. ".dds")

	-- 四行固定：纪年 / 门槛 / 史事 / 政策。各行独立赋值，不拼接、不折行，
	-- 也不因内容同名而隐藏——这些文案后续还会调整，保持结构稳定。
	Controls.EraNameLabel:SetText(TierName(tier))
	Controls.EraThresholdLabel:SetText(T("TXT_KEY_HAN_CHRON_ERA_CHANGE_THRESHOLD",
		tier.threshold))
	Controls.DescriptionLabel:SetText(T(tier.historyKey or ""))

	-- 政策名/效果来自 DB 的 Policies（经 PlayerChronicle_Tiers.policyType 解析）
	Controls.PolicyLabel:SetText(T("TXT_KEY_HAN_CHRON_ERA_CHANGE_POLICY",
		T(tier.policyKey or ""), T(tier.policyHelpKey or "")))

	-- Consecutive tier changes update the visible content without a second timer hold.
	if g_Shown then return end
	g_Shown = true
	ContextPtr:SetHide(false)
	UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost)
	if UI.incTurnTimerSemaphore then
		UI.incTurnTimerSemaphore()
		g_TimerHeld = true
	end
	print("[Han] EraChangePopup shown: " .. tostring(tierIndex))
end

--==========================================================================================================================
-- 事件
--==========================================================================================================================
local function ShowHideHandler(isHide, isInit)
	if isInit then return end
	LuaEvents.HanChronicle_TierPopupVisibility(not isHide)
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

LuaEvents.HanChronicle_TierChanged.Add(Show)
Events.GameplaySetActivePlayer.Add(OnClose)

ContextPtr:SetHide(true)
print("[Han] EraChangePopup loaded")
