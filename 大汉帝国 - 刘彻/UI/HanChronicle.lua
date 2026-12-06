--==========================================================================================================================
-- 大汉编年 · 详情面板
--   1040 宽贴顶两态：收起 136 / 展开 620
--   骏马轴（EraAxis）位置恒定，展开区（DetailArea）向下生长
--==========================================================================================================================
include("FLuaVector")
include("InstanceManager")
include("HanChronicleData")
include("HanRelics")
include("HanMeritData")
include("HanHou")
include("HanCivGate")
include("HanChroniclePolicies")

local g_Open = false
local g_Expanded = false
local g_Tab = "POLICY"          -- "POLICY" | "PROGRESS"
local g_NodeIM = nil
local g_RowIM = nil
local g_PolIM = nil
local g_SelectedSlot = 1
local g_FirstShownLogged = false
local g_ProgressIM = nil
local g_SuspendedForEraPopup = false
local Refresh
local RenderPolicyPage      -- 回调先注册，函数体在后面赋值，避免 Lua 5.1 的 local 作用域陷阱

local COLLAPSED_H = 136
local EXPANDED_H = 620
local TOP_OFFSET = 126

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

local function Fmt(n)
	return string.format("%g", n or 0)
end

--==========================================================================================================================
-- 骏马轴
--==========================================================================================================================
local NODE_GAP, NODE_LEFT = 90, 20   -- 1040 宽、11 节点：20 + 10×90 + 66 = 986

local function RenderAxis()
	if not g_NodeIM then
		g_NodeIM = InstanceManager:new("ChronNode", "NodeRoot", Controls.NodeLayer)
	end
	g_NodeIM:ResetInstances()

	local current = HanChronicleData.GetEraIndex()
	local points = HanChronicleData.GetPoints()

	for i, era in ipairs(ERAS) do
		local idx = i - 1
		local node = g_NodeIM:GetInstance()
		node.NodeRoot:SetOffsetVal(NODE_LEFT + (i - 1) * NODE_GAP, 0)
		node.NodeName:SetText(EraName(era))
		node.NodeTh:SetText(tostring(era.threshold))

		if idx == current then
			node.NodeMark:SetHide(true)
			node.NodeMarkCur:SetHide(false)
			node.NodeMarkCur:SetAlpha(1.0)
			node.NodeName:SetColor(Vector4(0.98, 0.88, 0.64, 1), 0)
			node.NodeTh:SetColor(Vector4(0.86, 0.78, 0.60, 1), 0)
		else
			node.NodeMarkCur:SetHide(true)
			node.NodeMark:SetHide(false)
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

	-- 轴线上填充到当前节点
	local fillW = current * NODE_GAP + 33
	Controls.AxisFill:SetSizeVal(math.max(0, fillW), 1)

	-- 底部信息
	local cur = HanChronicleData.GetEra()
	local nxt = HanChronicleData.GetNextEra()
	local p = Players[Game.GetActivePlayer()]
	local houUsed = HanHou and HanHou.UsedCount and HanHou.UsedCount() or 0
	local houMax = HanChronicleData.GetTotalHouCap and HanChronicleData.GetTotalHouCap() or 7

	Controls.AxisMeta:SetText(string.format("%s · %s · %s %d/%d · %s %d",
		cur and T(cur.historyKey) or "",
		T("TXT_KEY_HAN_CHRON_REACHED_N", current + 1),
		T("TXT_KEY_HAN_CHRON_HOU_SHORT"), houUsed, houMax,
		T("TXT_KEY_HAN_CHRON_WEI_SHORT"), HanChronicleData.GetWeiMax()))

	if nxt then
		Controls.AxisPoints:SetText(Fmt(points) .. " / " .. nxt.threshold)
		local ratio = math.max(0, math.min(1,
			(points - cur.threshold) / math.max(1, nxt.threshold - cur.threshold)))
		Controls.AxisPointsFill:SetSizeVal(math.floor(240 * ratio), 4)
		Controls.AxisRemain:SetText(T("TXT_KEY_HAN_CHRON_REMAIN_FMT",
			Fmt(math.max(0, nxt.threshold - points))))
	else
		Controls.AxisPoints:SetText(Fmt(points))
		Controls.AxisPointsFill:SetSizeVal(240, 4)
		Controls.AxisRemain:SetText(T("TXT_KEY_HAN_CHRON_LAST_ERA"))
	end
end

--==========================================================================================================================
-- 纪年列表
--==========================================================================================================================
local POLICY_OF_ERA = {
	"TXT_KEY_HAN_CHRON_POLICY_0", "TXT_KEY_HAN_CHRON_POLICY_1",
	"TXT_KEY_HAN_CHRON_POLICY_2", "TXT_KEY_HAN_CHRON_POLICY_3",
	"TXT_KEY_HAN_CHRON_POLICY_4", "TXT_KEY_HAN_CHRON_POLICY_5",
	"TXT_KEY_HAN_CHRON_POLICY_6", "TXT_KEY_HAN_CHRON_POLICY_7",
	"TXT_KEY_HAN_CHRON_POLICY_8", "TXT_KEY_HAN_CHRON_POLICY_9",
	"TXT_KEY_HAN_CHRON_POLICY_10",
}

local POLICY_EFFECT = {
	"TXT_KEY_HAN_CHRON_EFF_0", "TXT_KEY_HAN_CHRON_EFF_1",
	"TXT_KEY_HAN_CHRON_EFF_2", "TXT_KEY_HAN_CHRON_EFF_3",
	"TXT_KEY_HAN_CHRON_EFF_4", "TXT_KEY_HAN_CHRON_EFF_5",
	"TXT_KEY_HAN_CHRON_EFF_6", "TXT_KEY_HAN_CHRON_EFF_7",
	"TXT_KEY_HAN_CHRON_EFF_8", "TXT_KEY_HAN_CHRON_EFF_9",
	"TXT_KEY_HAN_CHRON_EFF_10",
}

local function BadgeText(idx)
	-- 卫 N 每纪年 +1；侯 +1 仅 元朔..天汉；爵 8..11
	-- 文案走 XML 文本键，换语言不用改代码
	local parts = {}
	parts[#parts + 1] = T("TXT_KEY_HAN_CHRON_BADGE_WEI", idx + 1)
	if idx >= 2 and idx <= 7 then
		parts[#parts + 1] = T("TXT_KEY_HAN_CHRON_BADGE_HOU")
	end
	local lv = ({ [1] = 8, [2] = 9, [3] = 10, [4] = 11 })[idx]
	if lv then parts[#parts + 1] = T("TXT_KEY_HAN_CHRON_BADGE_MIL", lv) end
	return table.concat(parts, T("TXT_KEY_HAN_CHRON_BADGE_JOIN"))
end

local function RenderRows()
	if not g_RowIM then
		g_RowIM = InstanceManager:new("ChronEraRow", "EraRoot", Controls.EraStack)
	end
	g_RowIM:ResetInstances()

	local current = HanChronicleData.GetEraIndex()
	local points = HanChronicleData.GetPoints()

	for i, era in ipairs(ERAS) do
		local idx = i - 1
		local row = g_RowIM:GetInstance()

		row.EraArt:SetTexture("HanEra" .. idx .. ".dds")
		row.EraName:SetText(EraName(era))
		row.EraPolicy:SetText(T(POLICY_OF_ERA[i] or ""))
		row.EraEffect:SetText(T(POLICY_EFFECT[i] or ""))
		-- 徽标只保留有意义的：卫固定显示，侯/爵按纪年出现
		row.EraBadges:SetText(BadgeText(idx))
		row.CurrentMark:SetHide(idx ~= current)

		if idx < current then
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_REACHED"))
			row.EraStatus:SetColor(Vector4(0.50, 0.65, 0.39, 1), 0)
			row.EraName:SetColor(Vector4(0.74, 0.64, 0.43, 1), 0)
			row.RowBg:SetColor((i % 2 == 0) and Vector4(0, 0, 0, 0.30)
				or Vector4(0.06, 0.10, 0.07, 0.28))
		elseif idx == current then
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_CURRENT"))
			row.EraStatus:SetColor(Vector4(0.91, 0.77, 0.49, 1), 0)
			row.EraName:SetColor(Vector4(0.97, 0.88, 0.65, 1), 0)
			row.RowBg:SetColor(Vector4(0.34, 0.27, 0.12, 0.42))
		elseif idx == current + 1 then
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_SHORT_REMAIN",
				Fmt(math.max(0, era.threshold - points))))
			row.EraStatus:SetColor(Vector4(0.74, 0.70, 0.56, 1), 0)
			row.EraName:SetColor(Vector4(0.82, 0.78, 0.64, 1), 0)
			row.RowBg:SetColor((i % 2 == 0) and Vector4(0, 0, 0, 0.24)
				or Vector4(0, 0, 0, 0))
		else
			row.EraStatus:SetText(tostring(era.threshold))
			row.EraStatus:SetColor(Vector4(0.36, 0.34, 0.30, 1), 0)
			row.EraName:SetColor(Vector4(0.50, 0.48, 0.42, 1), 0)
			row.RowBg:SetColor((i % 2 == 0) and Vector4(0, 0, 0, 0.24)
				or Vector4(0, 0, 0, 0))
		end
	end

	Controls.EraStack:CalculateSize()
	Controls.EraStack:ReprocessAnchoring()
	Controls.EraScroll:CalculateInternalSize()
end

--==========================================================================================================================
-- 政策页
--==========================================================================================================================
local function AtlasOffset(idx, size)
	local s = size or 48
	return s * (idx % 4), s * math.floor(idx / 4)
end

local function RenderPolicySlots()
	local slots = { HanChroniclePolicies.GetActiveSlots() }
	local cap = HanChroniclePolicies.GetSlotCapacity()
	local used = 0
	for i = 1, 4 do
		if slots[i] and slots[i] >= 0 then used = used + 1 end
	end
	local full = (used >= cap)

	for s = 1, 4 do
		local idx = slots[s] or -1
		local box = Controls["Slot" .. s .. "Box"]
		local bg = Controls["Slot" .. s .. "Bg"]
		local logo = Controls["Slot" .. s .. "Logo"]
		local nm = Controls["Slot" .. s .. "Name"]
		local ef = Controls["Slot" .. s .. "Effect"]
		local clear = Controls["Slot" .. s .. "Clear"]
		local empty = Controls["Slot" .. s .. "Empty"]
		local mark = Controls["Slot" .. s .. "Mark"]
		local sel = Controls["Slot" .. s .. "Sel"]
		local btn = Controls["Slot" .. s .. "Select"]

		local unlocked = (s <= cap)
		box:SetHide(false)
		if not unlocked then
			-- 未解锁槽：暗底、无角饰、不可选
			bg:SetAlpha(0.28)
			nm:SetText(T("TXT_KEY_HAN_CHRON_SLOT_LOCKED"))
			ef:SetText("")
			logo:SetHide(true)
			clear:SetHide(true)
			empty:SetHide(true)
			mark:SetHide(true)
			sel:SetHide(true)
			btn:SetHide(true)
		else
			bg:SetAlpha(1)
			btn:SetHide(false)
			if idx >= 0 then
				nm:SetText(T(POLICY_OF_ERA[idx + 1]))
				ef:SetText(T(POLICY_EFFECT[idx + 1]))
				logo:SetHide(false)
				logo:SetTexture("HanPolicyAtlas40.dds")
				logo:SetTextureOffsetVal(AtlasOffset(idx, 40))
				clear:SetHide(false)
				empty:SetHide(true)
				mark:SetHide(false)          -- E：启用角饰
			else
				nm:SetText("")
				ef:SetText("")
				logo:SetHide(true)
				clear:SetHide(true)
				empty:SetHide(false)         -- E：空槽提示
				mark:SetHide(true)
			end
			-- 选中槽始终高亮（空槽也高亮，表示"下一个政策放这里"）
			sel:SetHide(g_SelectedSlot ~= s)
		end
	end

	Controls.SlotHint:SetText(T(full and "TXT_KEY_HAN_CHRON_HINT_FULL"
		or "TXT_KEY_HAN_CHRON_HINT_EMPTY"))
end

local function RenderPolicyPool()
	if not g_PolIM then
		g_PolIM = InstanceManager:new("ChronPolicyRow", "PolRoot", Controls.PolicyStack)
	end
	g_PolIM:ResetInstances()

	for i = 1, math.min(11, HanChronicleData.GetEraIndex() + 1) do
		local idx = i - 1
		local row = g_PolIM:GetInstance()
		row.PolLogo:SetTexture("HanPolicyAtlas20.dds")
		row.PolLogo:SetTextureOffsetVal(AtlasOffset(idx, 20))
		row.PolName:SetText(T(POLICY_OF_ERA[i]))
		row.PolEffect:SetText(T(POLICY_EFFECT[i]))

		local passive = HanChroniclePolicies.IsPassive(idx)
		local slot = HanChroniclePolicies.SlotIndexOf(idx)

		if passive then
			row.PolEra:SetText(T("TXT_KEY_HAN_CHRON_PASSIVE_TAG"))
			row.PolEra:SetColor(Vector4(0.96, 0.82, 0.48, 1), 0)
			row.PolName:SetColor(Vector4(0.96, 0.86, 0.60, 1), 0)
			row.PolBg:SetColor(Vector4(0.20, 0.16, 0.08, 0.85))
		elseif slot > 0 then
			row.PolEra:SetText(T(slot == 1 and "TXT_KEY_HAN_CHRON_SLOT1"
				or (slot == 2 and "TXT_KEY_HAN_CHRON_SLOT2"
				or (slot == 3 and "TXT_KEY_HAN_CHRON_SLOT3"
				or "TXT_KEY_HAN_CHRON_SLOT4"))))
			row.PolEra:SetColor(Vector4(0.98, 0.90, 0.62, 1), 0)
			row.PolName:SetColor(Vector4(0.98, 0.90, 0.62, 1), 0)
			row.PolBg:SetColor(Vector4(0.34, 0.27, 0.12, 0.72))
		else
			row.PolEra:SetText(EraName(ERAS[i]))
			row.PolEra:SetColor(Vector4(0.62, 0.60, 0.54, 1), 0)
			row.PolName:SetColor(Vector4(0.86, 0.82, 0.70, 1), 0)
			-- C：未选中行用斑马纹
			row.PolBg:SetColor((i % 2 == 0)
				and Vector4(0, 0, 0, 0.32) or Vector4(0, 0, 0, 0))
		end

		row.PolButton:SetHide(passive)
		row.PolButton:RegisterCallback(Mouse.eLClick, function()
			HanChroniclePolicies.Toggle(idx, g_SelectedSlot)
			RenderPolicyPage()
		end)
	end
	Controls.PolicyStack:CalculateSize()
	Controls.PolicyStack:ReprocessAnchoring()
	Controls.PolScroll:CalculateInternalSize()
end

RenderPolicyPage = function()
	RenderPolicySlots()
	RenderPolicyPool()
end

--==========================================================================================================================
-- 进度页
--==========================================================================================================================
local WAR_NAMES = {
	WAR_HOU = "TXT_KEY_HAN_CHRON_SRC_HOU",
	WAR_CITY = "TXT_KEY_HAN_CHRON_SRC_CITY",
	WAR_ELITE = "TXT_KEY_HAN_CHRON_SRC_ELITE",
	WAR_LEVEL = "TXT_KEY_HAN_CHRON_SRC_LEVEL",
}
local SVC_NAMES = {
	SVC_WONDER = "TXT_KEY_HAN_CHRON_SRC_WONDER",
	SVC_NWONDER = "TXT_KEY_HAN_CHRON_SRC_NWONDER",
	SVC_ALLY = "TXT_KEY_HAN_CHRON_SRC_ALLY",
	SVC_GP = "TXT_KEY_HAN_CHRON_SRC_GP",
	SVC_CITY = "TXT_KEY_HAN_CHRON_SRC_CITYF",
	SVC_EVENT = "TXT_KEY_HAN_CHRON_SRC_EVENT",
}

-- 次数 + 专属量词 + 贡献（不再用 N×P 的乘法式子）
local UNIT_OF = {
	WAR_HOU = "TXT_KEY_HAN_OVW_U_CI",
	WAR_CITY = "TXT_KEY_HAN_OVW_U_ZUO",
	WAR_ELITE = "TXT_KEY_HAN_OVW_U_XIANG",
	WAR_LEVEL = "TXT_KEY_HAN_OVW_U_JI",
	SVC_WONDER = "TXT_KEY_HAN_OVW_U_ZUO",
	SVC_NWONDER = "TXT_KEY_HAN_OVW_U_ZUO",
	SVC_ALLY = "TXT_KEY_HAN_OVW_U_GE",
	SVC_GP = "TXT_KEY_HAN_OVW_U_WEI",
	SVC_CITY = "TXT_KEY_HAN_OVW_U_ZUO",
	SVC_EVENT = "TXT_KEY_HAN_OVW_U_CI",
}

local function SourceLine(it)
	return T("TXT_KEY_HAN_OVW_COUNT_FMT", Fmt(it.count),
		T(UNIT_OF[it.key] or "TXT_KEY_HAN_OVW_U_CI"))
end

local function RenderBreakdown()
	if not g_ProgressIM then
		g_ProgressIM = InstanceManager:new("ChronProgressRow", "ProgRoot", Controls.ProgressStack)
	end
	g_ProgressIM:ResetInstances()
	local groups = {
		{ items = HanChronicleData.GetWarBreakdown(), names = WAR_NAMES },
		{ items = HanChronicleData.GetServiceBreakdown(), names = SVC_NAMES },
	}
	local total = 0
	for _, group in ipairs(groups) do
		for _, it in ipairs(group.items or {}) do
			local row = g_ProgressIM:GetInstance()
			row.ProgName:SetText(T(group.names[it.key] or it.key))
			row.ProgCalc:SetText(SourceLine(it))
			row.ProgPoints:SetText("+" .. Fmt(it.points))
			row.ProgBg:SetColor(it.count > 0 and Vector4(0.10, 0.14, 0.09, 0.40)
				or Vector4(0, 0, 0, 0))
			total = total + it.points
		end
	end
	Controls.ProgressStack:CalculateSize()
	Controls.ProgressStack:ReprocessAnchoring()
	Controls.ProgressScroll:CalculateInternalSize()
end

local function RenderProgressPage()
	local war = HanChronicleData.GetWarPoints()
	local svc = HanChronicleData.GetServicePoints()

	Controls.WarValue:SetText(Fmt(war))
	Controls.ServiceValue:SetText(Fmt(svc))
	Controls.WarFill:SetSizeVal(math.floor(440 * math.min(1, war / 138)), 5)
	Controls.ServiceFill:SetSizeVal(math.floor(440 * math.min(1, svc / 124)), 5)

	RenderBreakdown()

	Controls.FloorText:SetText(T("TXT_KEY_HAN_CHRON_FLOOR_FMT", Fmt(war), Fmt(svc)))
end

--==========================================================================================================================
-- 页签与两态
--==========================================================================================================================
--==========================================================================================================================
-- 年表：事件与功绩按发生顺序（回合升序）
--==========================================================================================================================
-- 功勋计数器的显示名（与进度页同源，避免两处维护）
local MERIT_NAME = {
	WAR_HOU     = "TXT_KEY_HAN_CHRON_SRC_HOU",
	WAR_CITY    = "TXT_KEY_HAN_CHRON_SRC_CITY",
	WAR_ELITE   = "TXT_KEY_HAN_CHRON_SRC_ELITE",
	WAR_LEVEL   = "TXT_KEY_HAN_CHRON_SRC_LEVEL",
	SVC_WONDER  = "TXT_KEY_HAN_CHRON_SRC_WONDER",
	SVC_NWONDER = "TXT_KEY_HAN_CHRON_SRC_NWONDER",
	SVC_ALLY    = "TXT_KEY_HAN_CHRON_SRC_ALLY",
	SVC_GP      = "TXT_KEY_HAN_CHRON_SRC_GP",
	SVC_CITY    = "TXT_KEY_HAN_CHRON_SRC_CITYF",
	SVC_EVENT   = "TXT_KEY_HAN_CHRON_SRC_EVENT",
}

-- 条目对应的缩略图文件名；没有则返回 nil
local function LogImageOf(entry)
	local kind = entry.kind or ""
	if kind == "E" then
		return "Han_Evt_" .. tostring(entry.a) .. ".dds"
	elseif kind == "W" or kind == "S" then
		return "Han_Mer_" .. tostring(entry.a) .. ".dds"
	end
	return nil
end

local function LogLine(entry)
	local kind = entry.kind or "S"

	if kind == "E" then
		-- 编年事件：诗名为主、事件名为副
		-- 前缀拆开写：静态检查会把整串字面量当键名去查
		local id = entry.a
		local pre = "TXT_KEY_" .. "HAN_EVT_"
		local kPoem = pre .. id .. "_POEMNAME"
		local kTitle = pre .. id .. "_TITLE"

		local poem = T(kPoem)
		if poem == kPoem then poem = id end

		local title = T(kTitle)
		if title and title ~= kTitle then
			return poem .. "　·　" .. title
		end
		return poem
	elseif kind == "W" or kind == "S" then
		local tk = MERIT_NAME[entry.a]
		local name = tk and T(tk) or tostring(entry.a)
		local cat = T(kind == "W" and "TXT_KEY_HAN_CHRON_LOG_CAT_WAR"
		                             or "TXT_KEY_HAN_CHRON_LOG_CAT_SVC")
		return cat .. "　" .. name
	elseif kind == "M" then
		-- 爵位晋升
		local cls = entry.a          -- MIL / WU
		local lv = tonumber(entry.b) or 0
		local name = ""
		if cls == "MIL" and HanMeritData and HanMeritData.MilName then
			local ok, v = pcall(HanMeritData.MilName, lv)
			if ok and v then name = v end
		elseif cls == "WU" and HanMeritData and HanMeritData.WuName then
			local ok, v = pcall(HanMeritData.WuName, lv)
			if ok and v then name = v end
		end
		if name == "" then name = tostring(lv) end
		local label = T(cls == "WU" and "TXT_KEY_HAN_CHRON_LOG_WU"
		                            or "TXT_KEY_HAN_CHRON_LOG_MIL")
		return label .. name
	end

	return entry.a or ""
end

local g_LogIM = nil

local function RenderChronPage()
	if not Controls.ChronStack then return end

	if not g_LogIM then
		g_LogIM = InstanceManager:new("ChronLogRow", "LogRoot", Controls.ChronStack)
	end
	g_LogIM:ResetInstances()

	local list = {}
	pcall(function() list = HanChronicleData.GetLog() end)

	-- 按回合升序；同回合保持写入顺序
	local order = {}
	for i, e in ipairs(list) do order[i] = e end
	table.sort(order, function(a, b)
		if a.turn ~= b.turn then return a.turn < b.turn end
		return false
	end)

	if #order == 0 then
		if Controls.ChronEmptyHint then Controls.ChronEmptyHint:SetHide(false) end
		return
	end
	if Controls.ChronEmptyHint then Controls.ChronEmptyHint:SetHide(true) end

	for _, e in ipairs(order) do
		local row = g_LogIM:GetInstance()

		row.LogTurn:SetText(T("TXT_KEY_HAN_CHRON_LOG_TURN", e.turn))
		row.LogEra:SetText(EraName(ERAS[(e.era or 0) + 1]))
		row.LogText:SetText(LogLine(e))

		-- 缩略图：事件用事件图，功勋用来源图；没有则隐藏
		local img = LogImageOf(e)
		if row.LogImage then
			local okImg = false
			if img then
				okImg = pcall(function()
					row.LogImage:SetTexture(img)
					row.LogImage:SetHide(false)
				end)
			end
			if not okImg then
				pcall(function() row.LogImage:SetHide(true) end)
			end
		end

	end

	Controls.ChronStack:CalculateSize()
	Controls.ChronStack:ReprocessAnchoring()
end

local function SetTab(tab)
	g_Tab = tab
	Controls.PagePolicy:SetHide(tab ~= "POLICY")
	Controls.PageProgress:SetHide(tab ~= "PROGRESS")
	if Controls.PageChron then
		Controls.PageChron:SetHide(tab ~= "CHRON")
	end

	-- 选中态：九宫格显隐（原版 CultureOverview 做法）+ 文字提亮
	local isPol = (tab == "POLICY")
	local isPrg = (tab == "PROGRESS")
	local isChr = (tab == "CHRON")

	local ON  = Vector4(0.96, 0.88, 0.68, 1)
	local OFF = Vector4(0.60, 0.58, 0.52, 1)

	Controls.TabPolicyHL:SetHide(not isPol)
	Controls.TabProgressHL:SetHide(not isPrg)
	if Controls.TabChronHL then Controls.TabChronHL:SetHide(not isChr) end

	Controls.TabPolicyLabel:SetColor(isPol and ON or OFF, 0)
	Controls.TabProgressLabel:SetColor(isPrg and ON or OFF, 0)
	if Controls.TabChronLabel then
		Controls.TabChronLabel:SetColor(isChr and ON or OFF, 0)
	end

	if isChr then pcall(RenderChronPage) end

	if isPol then
		RenderPolicyPage()
	else
		RenderProgressPage()
	end
end

local function ApplyExpanded()
	-- 收起 = 根容器压到 136，展开区隐藏；展开 = 620
	Controls.Root:SetSizeVal(1040, g_Expanded and EXPANDED_H or COLLAPSED_H)
	Controls.PanelBg:SetSizeVal(1040, g_Expanded and EXPANDED_H or COLLAPSED_H)
	Controls.DetailArea:SetHide(not g_Expanded)
	Controls.ToggleLabel:SetText(T(g_Expanded
		and "TXT_KEY_HAN_CHRON_COLLAPSE" or "TXT_KEY_HAN_CHRON_EXPAND"))
end

local function SetExpanded(on)
	g_Expanded = on
	ApplyExpanded()
end

--==========================================================================================================================
-- 刷新
--==========================================================================================================================
Refresh = function()
	RenderAxis()
	local nxt = HanChronicleData.GetNextEra()
	if nxt then
		Controls.FootText:SetText(T("TXT_KEY_HAN_CHRON_FOOT_FMT",
			HanChronicleData.GetEraIndex() + 1, EraName(nxt),
			Fmt(math.max(0, nxt.threshold - HanChronicleData.GetPoints()))))
	else
		Controls.FootText:SetText(T("TXT_KEY_HAN_CHRON_FOOT_LAST_FMT",
			HanChronicleData.GetEraIndex() + 1))
	end
	if g_Expanded then
		RenderRows()
		SetTab(g_Tab)
	end
end

--==========================================================================================================================
-- 显示 / 隐藏
--==========================================================================================================================
local function Hide()
	if not g_Open then return end
	UIManager:DequeuePopup(ContextPtr)
	if UI.decTurnTimerSemaphore then UI.decTurnTimerSemaphore() end
	g_Open = false
	ContextPtr:SetHide(true)
	pcall(function() LuaEvents.HanChronicle_PanelToggled(false) end)
end

local function Show(wantExpanded)
	if g_Open then
		if wantExpanded ~= nil then
			g_Expanded = wantExpanded and true or false
		end
		ApplyExpanded()
		Refresh()
		return
	end
	local p = Players[Game.GetActivePlayer()]
	if not p or not HanCiv.IsHan(p) then return end
	g_Open = true
	-- 打开时分别对账，任一同步失败都不能阻断政策槽恢复。
	pcall(function() HanChronicleData.SyncWonders() end)
	pcall(function() HanChronicleData.SyncCities() end)
	pcall(function() HanChroniclePolicies.Reconcile() end)

	-- 不传参数时沿用上次记忆的展开状态；首开默认收起。
	if wantExpanded ~= nil then
		g_Expanded = wantExpanded and true or false
	end
	ApplyExpanded()

	ContextPtr:SetHide(false)
	Refresh()
	if not g_FirstShownLogged then
		g_FirstShownLogged = true
		print("[Han] Chronicle panel visible")
	end
	UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost)
	if UI.incTurnTimerSemaphore then UI.incTurnTimerSemaphore() end
	pcall(function() LuaEvents.HanChronicle_PanelToggled(true) end)
end

--==========================================================================================================================
-- 事件绑定
--==========================================================================================================================
Controls.ToggleBtn:RegisterCallback(Mouse.eLClick, function()
	SetExpanded(not g_Expanded)
	if g_Expanded then Refresh() end
end)
Controls.CloseBtn:RegisterCallback(Mouse.eLClick, Hide)
-- 四个卡槽：点选替换目标，× 撤销
for s = 1, 4 do
	Controls["Slot" .. s .. "Select"]:RegisterCallback(Mouse.eLClick, function()
		g_SelectedSlot = s
		RenderPolicyPage()
	end)
	Controls["Slot" .. s .. "Clear"]:RegisterCallback(Mouse.eLClick, function()
		g_SelectedSlot = s
		HanChroniclePolicies.ClearSlot(s)
		RenderPolicyPage()
	end)
end
Controls.TabPolicy:RegisterCallback(Mouse.eLClick, function() SetTab("POLICY") end)
Controls.TabProgress:RegisterCallback(Mouse.eLClick, function() SetTab("PROGRESS") end)
if Controls.TabChron then
	Controls.TabChron:RegisterCallback(Mouse.eLClick,
		function() SetTab("CHRON") end)
end

Controls.DbgWar:RegisterCallback(Mouse.eLClick, function()
	HanChronicleData.AddCounter("WAR_CITY", 5)
	Refresh()
end)
Controls.DbgReset:RegisterCallback(Mouse.eLClick, function()
	HanChronicleData.ResetCounters()
	HanChronicleData.ResetEraNotice()
	HanChroniclePolicies.ResetForDebug()
	Refresh()
end)
Controls.DbgEra:RegisterCallback(Mouse.eLClick, function()
	local nxt = HanChronicleData.GetNextEra()
	if not nxt then return end
	local need = math.max(1, nxt.threshold - HanChronicleData.GetPoints())
	-- 调试加分按各来源剩余计分容量分配，避免被单项 cap 卡死。
	local counters = HanChronicleData.GetCounters()
	for _, key in ipairs({ "WAR_LEVEL", "WAR_CITY", "SVC_EVENT", "SVC_GP",
		"SVC_CITY", "SVC_ALLY", "SVC_NWONDER" }) do
		if need <= 0 then break end
		local def = HanChronicleData.COUNTER_DEFS[key]
		local room = math.max(0, def.cap - (counters[key] or 0))
		local pointsPer = def.points
		local count = math.min(room, math.ceil(need / pointsPer))
		if count > 0 then
			HanChronicleData.AddCounter(key, count)
			need = need - count * pointsPer
		end
	end
	Refresh()
end)
Controls.DbgSync:RegisterCallback(Mouse.eLClick, function()
	HanChronicleData.SyncWonders()
	HanChronicleData.SyncCities()
	Refresh()
end)

LuaEvents.HanChronicle_Open.Add(Show)

-- 单击顶栏 HUD：只切换"显示/隐藏"，并记住骏马条与详情页的展开状态。
--   首次打开 → 收起（只有骏马条）
--   上次展开过 → 下次打开直接恢复"骏马条 + 详情页展开"
--   展开态下点击 → 骏马条与详情一起隐藏
LuaEvents.HanChronicle_Toggle.Add(function()
	if g_Open then
		Hide()
	else
		Show()          -- 不传参 → 沿用记忆的 g_Expanded
	end
end)
LuaEvents.HanChronicle_EraPopupVisibility.Add(function(isOpen)
	if isOpen then
		if g_Open then
			g_SuspendedForEraPopup = true
			ContextPtr:SetHide(true)
			-- 改元期间不让背后的详情面板继续挡住地图或接收点击。
			pcall(function() LuaEvents.HanChronicle_PanelToggled(true) end)
		end
	elseif g_SuspendedForEraPopup then
		g_SuspendedForEraPopup = false
		ContextPtr:SetHide(false)
		Refresh()
	end
end)
LuaEvents.HanChronicle_Updated.Add(function()
	if g_Open then Refresh() end
end)
LuaEvents.HanHou_Changed.Add(function()
	if g_Open then Refresh() end
end)
LuaEvents.HanMerit_Refresh.Add(function()
	if g_Open then Refresh() end
end)

-- 进出城市界面
Events.SerialEventEnterCityScreen.Add(function()
	if g_Open then Hide() end
end)

ContextPtr:SetHide(true)
print("[Han] Chronicle panel loaded (two-state)")
