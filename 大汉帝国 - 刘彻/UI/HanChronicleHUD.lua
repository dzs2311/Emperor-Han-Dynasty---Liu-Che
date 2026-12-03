--[[ ==========================================================================
   HanChronicleHUD.lua — 顶栏编年 HUD

   折叠条：当前纪年 / 下一门槛 / 下一纪年 / 11 个纪年点。
   信息条：爵位 · 功勋 · 宝物 · 都护 · 封侯，五段各自独立点击。
   点击折叠条展开 11 纪年列表，「编年详情」打开完整面板。
   ========================================================================== ]]

include("InstanceManager")
include("FLuaVector.lua")
include("HanChronicleData")
include("HanMeritData")
include("HanHou")
include("HanCivGate")

print("[Han] ChronicleHUD loading")

local g_Expanded = false
local g_RowIM = nil

local function T(key, ...)
	return Locale.ConvertTextKey(key, ...)
end

local function EraName(era)
	return T(era.nameKey or era.name)
end

local function CountRanks(p)
	local n = 0
	if not p then return 0 end
	for u in p:Units() do
		local ok, yes = pcall(function()
			local d = HanMeritData.Get(u)
			return d and ((d.MIL or 0) > 0 or (d.WU or 0) > 0)
		end)
		if ok and yes then n = n + 1 end
	end
	return n
end

local function CountDuhu(p)
	local n = 0
	if not p then return 0 end
	local id = GameInfoTypes.BUILDING_DUHU
	if id == nil then return 0 end
	for c in p:Cities() do
		if (not c:IsPuppet()) and c:IsHasBuilding(id) then n = n + 1 end
	end
	return n
end

local function SelectedCombatUnit()
	local u = UI.GetHeadSelectedUnit()
	if u and u:IsCombatUnit() then return u end
	return nil
end

local function RenderList(current, points)
	if not g_RowIM then
		g_RowIM = InstanceManager:new("ChronHudRow", "HudRowRoot", Controls.HudEraStack)
	end
	g_RowIM:ResetInstances()
	for i, era in ipairs(HanChronicleData.ERAS) do
		local idx = i - 1
		local row = g_RowIM:GetInstance()
		row.HudRowName:SetText(EraName(era))
		row.HudRowThreshold:SetText(T("TXT_KEY_HAN_CHRON_THRESHOLD_FMT", era.threshold))
		if idx < current then
			row.HudRowStatus:SetText(T("TXT_KEY_HAN_CHRON_REACHED"))
			row.HudRowName:SetColor(Vector4(0.62, 0.56, 0.40, 1), 0)
			row.HudRowStatus:SetColor(Vector4(0.50, 0.62, 0.42, 1), 0)
		elseif idx == current then
			row.HudRowStatus:SetText(T("TXT_KEY_HAN_CHRON_CURRENT"))
			row.HudRowName:SetColor(Vector4(0.90, 0.74, 0.42, 1), 0)
			row.HudRowStatus:SetColor(Vector4(0.90, 0.74, 0.42, 1), 0)
		elseif idx == current + 1 then
			row.HudRowStatus:SetText(T("TXT_KEY_HAN_CHRON_REMAIN_FMT", math.max(0, era.threshold - points)))
			row.HudRowName:SetColor(Vector4(0.80, 0.76, 0.62, 1), 0)
			row.HudRowStatus:SetColor(Vector4(0.74, 0.70, 0.56, 1), 0)
		else
			row.HudRowStatus:SetText(T("TXT_KEY_HAN_CHRON_LOCKED"))
			row.HudRowName:SetColor(Vector4(0.50, 0.48, 0.42, 1), 0)
			row.HudRowStatus:SetColor(Vector4(0.44, 0.42, 0.36, 1), 0)
		end
	end
	Controls.HudEraStack:CalculateSize()
	Controls.HudEraStack:ReprocessAnchoring()
end

local function Refresh()
	local p = Players[Game.GetActivePlayer()]
	Controls.HUDRoot:SetHide(not HanCiv.IsHan(p))
	if not p or not HanCiv.IsHan(p) then return end
	local cur = HanChronicleData.GetEra()
	local nxt = HanChronicleData.GetNextEra()
	local points = HanChronicleData.GetPoints()
	local current = HanChronicleData.GetEraIndex()

	Controls.EraName:SetText(EraName(cur))
	Controls.NextEra:SetText(nxt and ("→ " .. EraName(nxt)) or "")
	Controls.Points:SetText(nxt and (points .. " / " .. nxt.threshold) or tostring(points))

	-- 层级着色：纪年金、进度亮、下一纪年暗
	Controls.EraName:SetColor(Vector4(0.88, 0.72, 0.40, 1), 0)
	Controls.NextEra:SetColor(Vector4(0.62, 0.58, 0.47, 1), 0)
	Controls.Points:SetColor(Vector4(0.93, 0.88, 0.74, 1), 0)
	local ratio = 1
	if nxt then
		local base = cur.threshold
		ratio = math.max(0, math.min(1, (points - base) / math.max(1, nxt.threshold - base)))
	end
	Controls.ProgressFill:SetSizeVal(math.floor(324 * ratio), 3)
	for i = 0, 10 do
		local dot = Controls["Dot" .. i]
		if i < current then dot:SetColor(Vector4(0.55, 0.44, 0.25, 1))
		elseif i == current then dot:SetColor(Vector4(0.88, 0.77, 0.54, 1))
		else dot:SetColor(Vector4(0.35, 0.31, 0.24, 0.75)) end
	end

	Controls.InfoRankText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_RANK", CountRanks(p)))
	Controls.InfoMeritText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_MERIT", points))
	-- 宝物系统保留；计数接口待秘府面板接入，先显示 0 / 10
	Controls.InfoTreasureText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_TREASURE", 0))
	Controls.InfoDuhuText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_DUHU", CountDuhu(p)))
	Controls.InfoHouText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_HOU", HanHou.UsedCount()))

	-- 五段统一米金，避免与纪年主色抢视线
	local C_INFO = Vector4(0.82, 0.78, 0.64, 1)
	Controls.InfoRankText:SetColor(C_INFO, 0)
	Controls.InfoMeritText:SetColor(C_INFO, 0)
	Controls.InfoTreasureText:SetColor(C_INFO, 0)
	Controls.InfoDuhuText:SetColor(C_INFO, 0)
	Controls.InfoHouText:SetColor(C_INFO, 0)

	Controls.InfoRank:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_RANK_TIP",
		HanChronicleData.GetWeiMax()))
	Controls.InfoMerit:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_MERIT_TIP",
		HanChronicleData.GetWarPoints(), HanChronicleData.GetServicePoints()))
	Controls.InfoTreasure:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_TREASURE_TIP"))
	Controls.InfoDuhu:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_DUHU_TIP"))
	Controls.InfoHou:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_HOU_TIP"))

	if g_Expanded then RenderList(current, points) end
end

local function SetExpanded(open)
	g_Expanded = open
	Controls.HUDListRoot:SetHide(not open)
end

Controls.HUDToggle:RegisterCallback(Mouse.eLClick, function()
	SetExpanded(not g_Expanded)
	Refresh()
end)
Controls.DetailBtn:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanChronicle_Open()
end)

Controls.InfoMerit:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanChronicle_Open()
end)
Controls.InfoRank:RegisterCallback(Mouse.eLClick, function()
	local u = SelectedCombatUnit()
	if u then LuaEvents.HanMerit_Open(u:GetID()) end
end)
Controls.InfoHou:RegisterCallback(Mouse.eLClick, function()
	local u = SelectedCombatUnit()
	if u then LuaEvents.HanHou_OpenRoster(u:GetID()) end
end)
Controls.InfoDuhu:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanDuhuPanel_Show()
end)
-- 秘府尚未做独立界面，先保留显示与提示，不跳到其它面板。

LuaEvents.HanChronicle_Updated.Add(Refresh)
LuaEvents.HanHou_Changed.Add(Refresh)
LuaEvents.HanMerit_Refresh.Add(Refresh)
Events.ActivePlayerTurnStart.Add(Refresh)
Events.SerialEventResearchDirty.Add(Refresh)
Events.SerialEventCityInfoDirty.Add(Refresh)
Events.LoadScreenClose.Add(Refresh)

ContextPtr:SetHide(false)
SetExpanded(false)
Refresh()
print("[Han] ChronicleHUD loaded")
