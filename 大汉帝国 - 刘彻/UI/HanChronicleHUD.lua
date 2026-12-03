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
local g_NodeIM = nil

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

-- 横向时间轴：11 个节点等距排布
--   节点容器宽 66（当前纪年大图 66×50 刚好），间距 78，左界 26
--   → 末节点右缘 26 + 10×78 + 66 = 872，面板 870，微调左界 24
local NODE_GAP, NODE_LEFT = 76, 24

local function RenderTimeline(current, points)
	if not g_NodeIM then
		g_NodeIM = InstanceManager:new("ChronNode", "NodeRoot", Controls.NodeLayer)
	end
	g_NodeIM:ResetInstances()

	for i, era in ipairs(HanChronicleData.ERAS) do
		local idx = i - 1
		local node = g_NodeIM:GetInstance()
		node.NodeRoot:SetOffsetVal(NODE_LEFT + (i - 1) * NODE_GAP, 0)

		node.NodeName:SetText(EraName(era))
		node.NodeTh:SetText(tostring(era.threshold))

		-- 11 个节点统一用金色奔马；当前纪年换成大一号 + 名称下划线
		--   注意：贴图尺寸必须等于控件尺寸，此处不做缩放
		if idx == current then
			node.NodeMark:SetHide(true)
			node.NodeMarkCur:SetHide(false)
			node.NodeMarkCur:SetAlpha(1.0)
			node.NodeUnderline:SetHide(false)
			node.NodeName:SetColor(Vector4(0.98, 0.88, 0.64, 1), 0)
			node.NodeTh:SetColor(Vector4(0.86, 0.78, 0.60, 1), 0)
		else
			node.NodeMarkCur:SetHide(true)
			node.NodeMark:SetHide(false)
			node.NodeUnderline:SetHide(true)
			local alpha
			if idx < current then
				alpha = 0.72
				node.NodeName:SetColor(Vector4(0.72, 0.60, 0.40, 1), 0)
				node.NodeTh:SetColor(Vector4(0.54, 0.48, 0.37, 1), 0)
			elseif idx == current + 1 then
				alpha = 0.50
				node.NodeName:SetColor(Vector4(0.80, 0.76, 0.62, 1), 0)
				node.NodeTh:SetColor(Vector4(0.70, 0.66, 0.54, 1), 0)
			else
				alpha = 0.22
				node.NodeName:SetColor(Vector4(0.46, 0.44, 0.39, 1), 0)
				node.NodeTh:SetColor(Vector4(0.38, 0.36, 0.31, 1), 0)
			end
			node.NodeMark:SetAlpha(alpha)
		end
	end

	-- 底部脚注：已达数 / 距下一纪年 / 本轮解锁
	local nxt = HanChronicleData.GetNextEra()
	local hint
	if nxt then
		hint = T("TXT_KEY_HAN_CHRON_FOOT_FMT", current + 1, EraName(nxt),
			math.max(0, nxt.threshold - points))
	else
		hint = T("TXT_KEY_HAN_CHRON_FOOT_LAST_FMT", current + 1)
	end
	Controls.FootHint:SetText(hint)
end

local function Refresh()
	local p = Players[Game.GetActivePlayer()]
	-- 城市界面 / 非汉文明时不显示：本 Context 是独立 Addin，
	-- 原版进入城市界面不会自动隐藏它，会和城市面板叠在一起。
	local inCity = false
	local okCity, cityUp = pcall(function() return UI.IsCityScreenUp() end)
	if okCity then inCity = cityUp and true or false end
	local show = (p ~= nil) and HanCiv.IsHan(p) and not inCity
	Controls.HUDRoot:SetHide(not show)
	if not show then
		Controls.HUDListRoot:SetHide(true)
		return
	end
	if not p then return end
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
	Controls.ProgressFill:SetSizeVal(math.floor(328 * ratio), 3)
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

	-- 五段主题色：各段独立，便于扫视定位；都够亮但不抢纪年主色
	local C_RANK     = Vector4(0.55, 0.72, 0.92, 1)   -- 爵位：亮蓝（武功爵/军卫）
	local C_MERIT    = Vector4(0.88, 0.72, 0.40, 1)   -- 功勋：金（与纪年同色系）
	local C_TREASURE = Vector4(0.78, 0.62, 0.88, 1)   -- 宝物：紫（秘府巨作）
	local C_DUHU     = Vector4(0.50, 0.80, 0.72, 1)   -- 都护：青（都护府）
	local C_HOU      = Vector4(0.92, 0.66, 0.40, 1)   -- 封侯：橙金（侯国）

	Controls.InfoRankText:SetColor(C_RANK, 0)
	Controls.InfoMeritText:SetColor(C_MERIT, 0)
	Controls.InfoTreasureText:SetColor(C_TREASURE, 0)
	Controls.InfoDuhuText:SetColor(C_DUHU, 0)
	Controls.InfoHouText:SetColor(C_HOU, 0)

	Controls.InfoRank:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_RANK_TIP",
		HanChronicleData.GetWeiMax()))
	Controls.InfoMerit:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_MERIT_TIP",
		HanChronicleData.GetWarPoints(), HanChronicleData.GetServicePoints()))
	Controls.InfoTreasure:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_TREASURE_TIP"))
	Controls.InfoDuhu:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_DUHU_TIP"))
	Controls.InfoHou:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_HOU_TIP"))

	if g_Expanded then RenderTimeline(current, points) end
end

local function SetExpanded(open)
	g_Expanded = open
	Controls.HUDListRoot:SetHide(not open)
end

-- 进出城市界面：隐藏 / 恢复
Events.SerialEventEnterCityScreen.Add(function()
	Controls.HUDRoot:SetHide(true)
	Controls.HUDListRoot:SetHide(true)
end)
Events.SerialEventExitCityScreen.Add(function()
	Refresh()
	if g_Expanded then Controls.HUDListRoot:SetHide(false) end
end)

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
