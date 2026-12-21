--==========================================================================================================================
-- 大汉编年 · 详情面板
--   1400 宽贴顶两态：收起 136 / 展开 720（1080p 下自适应到 820）
--   骏马轴（EraAxis）位置恒定，展开区（DetailArea）向下生长
--   左栏是唯一一份政策清单；右栏只放「政策槽 / 进度构成」。
--   交互：先点左侧政策；满槽时再点右侧要替换的卡槽。
--==========================================================================================================================
include("FLuaVector")
include("InstanceManager")
include("HanChronicleData")
include("HanRelics")
include("HanMeritData")
include("HanHou")
include("HanCivGate")
include("HanChroniclePolicies")
include("HanDebug")

local g_Open = false
local g_Expanded = false
local g_Tab = "POLICY"          -- "POLICY" | "PROGRESS"
local g_NodeIM = nil
local g_RowIM = nil
-- InstanceManager 会复用控件；回调只注册一次，行与政策的对应关系动态读取。
local g_RowIdx = {}
local g_RowWired = {}
-- 右栏政策槽已满时，左侧被选为“待替换”的政策索引（nil = 未选）。
-- 只在 g_Tab == "POLICY" 时有意义；切页/收起/关闭时清空。
local g_PendingPolicy = nil
local g_FirstShownLogged = false
local g_ProgressIM = nil
local g_SuspendedForTierPopup = false
local Refresh
local RenderPolicyPage      -- 回调先注册，函数体在后面赋值，避免 Lua 5.1 的 local 作用域陷阱

--==========================================================================================================================
-- 尺寸常量：与 UI/HanChronicle.xml 一一对应
--==========================================================================================================================
local PANEL_W = 1400
local BAR_W   = 424
local PTS_W   = 200
local COLLAPSED_H = 136
local EXPANDED_H = 720
local TOP_OFFSET = 126

local BASE_DETAIL_H  = 584      -- DetailArea 高
local BASE_LEFT_BG   = 538      -- 左栏底色块高
local BASE_RIGHT_BG  = 538      -- 右栏底色块高
local BASE_POL_H     = 490      -- 左栏政策清单滚动区高
local BASE_PROG_H    = 336      -- 进度清单滚动区高
local BASE_BAR_Y     = 548      -- 底部分隔线 Y
local BASE_FOOT_Y    = 556      -- 底部提示文字 Y
local BASE_CLOSE_Y   = 552      -- 关闭按钮 Y
local BASE_FLOOR_Y   = 514      -- 进度页底注 Y
local BASE_MID_LEN   = 526      -- 中缝线高
local BASE_POL_BAR   = 450      -- 左栏滚动条长
local BASE_PROG_BAR  = 300      -- 进度滚动条长
local BG_X           = 944      -- 右栏内容 X
local H_MIN, H_MAX   = 720, 820
local BOTTOM_MARGIN  = 44       -- 面板底部至少留这么多（原版底部有世界追踪器等）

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

local function Fmt(n)
	return string.format("%g", n or 0)
end

local COLOR = {
	ERA_PAST    = {0.78, 0.68, 0.47},
	ERA_CURRENT = {0.97, 0.88, 0.65},
	ERA_NEXT    = {0.82, 0.78, 0.64},
	ERA_FUTURE  = {0.50, 0.48, 0.42},
	POL_PAST    = {0.84, 0.79, 0.66},
	POL_ACTIVE  = {0.96, 0.85, 0.58},
	POL_CURRENT = {0.97, 0.92, 0.82},
	POL_FUTURE  = {0.55, 0.52, 0.45},
	EFF_PAST    = {0.75, 0.70, 0.60},
	EFF_CURRENT = {0.92, 0.86, 0.76},
	EFF_FUTURE  = {0.46, 0.43, 0.37},
	BADGE       = {0.58, 0.54, 0.45},
	BADGE_FUTURE= {0.40, 0.38, 0.32},
	STATUS_REACHED = {0.55, 0.68, 0.44},
	STATUS_CURRENT = {0.95, 0.82, 0.52},
	STATUS_NEXT    = {0.76, 0.72, 0.58},
	STATUS_FUTURE  = {0.42, 0.40, 0.34},
	PENDING        = {0.98, 0.94, 0.84},
	PENDING_DIM    = 0.58,
}

local function V(c, f)
	f = f or 1
	return Vector4(c[1] * f, c[2] * f, c[3] * f, 1)
end

--==========================================================================================================================
-- 纵向自适应
--==========================================================================================================================
-- 滚动条只有 SetSizeVal / SetSize，没有 SetLength。
local function GrowBar(c, baseLen, extra)
	if not c then return end
	local w = 18
	pcall(function()
		local ok, v = pcall(function() return c:GetSize() end)
		if ok and type(v) == "number" and v > 0 then w = v end
	end)
	c:SetSizeVal(w, baseLen + extra)
end

local g_ExtraH = 0

local function ApplyExtraHeight(extra, quiet)
	if not extra or extra <= 0 then return end
	g_ExtraH = extra

	if Controls.DetailArea then Controls.DetailArea:SetSizeVal(PANEL_W, BASE_DETAIL_H + extra) end
	if Controls.PagePolicy   then Controls.PagePolicy:SetSizeVal(PANEL_W, BASE_DETAIL_H + extra) end
	if Controls.PageProgress then Controls.PageProgress:SetSizeVal(PANEL_W, BASE_DETAIL_H + extra) end

	-- 左栏：唯一一份政策清单，随窗体一起长
	if Controls.LeftBg    then Controls.LeftBg:SetSizeVal(904, BASE_LEFT_BG + extra) end
	if Controls.MidLine   then Controls.MidLine:SetSizeVal(1, BASE_MID_LEN + extra) end
	if Controls.PolicyScroll then Controls.PolicyScroll:SetSizeVal(888, BASE_POL_H + extra) end
	if Controls.PolicyStack  then Controls.PolicyStack:SetSizeVal(864, BASE_POL_H + extra) end
	GrowBar(Controls.PolicyBar, BASE_POL_BAR, extra)

	if Controls.RightBg then Controls.RightBg:SetSizeVal(456, BASE_RIGHT_BG + extra) end
	if Controls.ProgressScroll then Controls.ProgressScroll:SetSizeVal(428, BASE_PROG_H + extra) end
	if Controls.ProgressStack  then Controls.ProgressStack:SetSizeVal(404, BASE_PROG_H + extra) end
	GrowBar(Controls.ProgBar, BASE_PROG_BAR, extra)
	if Controls.FloorText      then Controls.FloorText:SetOffsetVal(BG_X, BASE_FLOOR_Y + extra) end

	if Controls.BottomLine then Controls.BottomLine:SetOffsetVal(24, BASE_BAR_Y + extra) end
	if Controls.FootText   then Controls.FootText:SetOffsetVal(32, BASE_FOOT_Y + extra) end
	if Controls.CloseBtn   then Controls.CloseBtn:SetOffsetVal(28, BASE_CLOSE_Y + extra) end

	local dbgX = { DbgWar = 900, DbgReset = 982, DbgEra = 1064, DbgSync = 1160 }
	for id, x in pairs(dbgX) do
		local c = Controls[id]
		if c then c:SetOffsetVal(x, BASE_CLOSE_Y + extra) end
	end

	EXPANDED_H = BASE_DETAIL_H + COLLAPSED_H + extra
	if quiet then return end

	local polH, pageH = "?", "?"
	pcall(function()
		if Controls.PolicyScroll then polH = tostring(Controls.PolicyScroll:GetSizeY()) end
		if Controls.PagePolicy then pageH = tostring(Controls.PagePolicy:GetSizeY()) end
	end)
	print(string.format("[Han] Chronicle 纵向自适应：+%d（面板高 %d）PolicyScroll=%s PagePolicy=%s",
		extra, EXPANDED_H, tostring(polH), tostring(pageH)))
end

local function ReapplyLayout()
	if g_ExtraH > 0 then ApplyExtraHeight(g_ExtraH, true) end
end

local function ComputeExtraHeight()
	local ok, _, screenY = pcall(function()
		return UIManager:GetScreenSizeVal()
	end)
	if not ok or type(screenY) ~= "number" or screenY <= 0 then return 0 end
	local avail  = screenY - TOP_OFFSET - BOTTOM_MARGIN
	local target = math.min(H_MAX, math.max(H_MIN, avail))
	return math.max(0, target - H_MIN)
end

--==========================================================================================================================
-- 骏马轴
--==========================================================================================================================
local NODE_GAP, NODE_LEFT = 122, 32  -- 1400 宽、11 节点：32 + 10×122 + 72 = 1324，右留 76

local function RenderAxis()
	if not g_NodeIM then
		g_NodeIM = InstanceManager:new("ChronNode", "NodeRoot", Controls.NodeLayer)
	end
	g_NodeIM:ResetInstances()

	local current = HanChronicleData.GetChronicleTierIndex()
	local points = HanChronicleData.GetPoints()

	for i, era in ipairs(TIERS) do
		local idx = i - 1
		local node = g_NodeIM:GetInstance()
		node.NodeRoot:SetOffsetVal(NODE_LEFT + (i - 1) * NODE_GAP, 0)
		node.NodeName:SetText(TierName(era))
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
				alpha = 0.78
				node.NodeName:SetColor(Vector4(0.78, 0.68, 0.47, 1), 0)
				node.NodeTh:SetColor(Vector4(0.58, 0.52, 0.40, 1), 0)
			elseif idx == current + 1 then
				alpha = 0.50
				node.NodeName:SetColor(Vector4(0.80, 0.76, 0.62, 1), 0)
				node.NodeTh:SetColor(Vector4(0.70, 0.66, 0.54, 1), 0)
			else
				alpha = 0.26
				node.NodeName:SetColor(Vector4(0.50, 0.48, 0.42, 1), 0)
				node.NodeTh:SetColor(Vector4(0.42, 0.40, 0.34, 1), 0)
			end
			node.NodeMark:SetAlpha(alpha)
		end
	end

	local fillW = current * NODE_GAP + 36
	Controls.AxisFill:SetSizeVal(math.max(0, fillW), 2)

	local cur = HanChronicleData.GetChronicleTier()
	local nxt = HanChronicleData.GetNextChronicleTier()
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
		Controls.AxisPointsFill:SetSizeVal(math.floor(PTS_W * ratio), 4)
		Controls.AxisRemain:SetText(T("TXT_KEY_HAN_CHRON_REMAIN_FMT",
			Fmt(math.max(0, nxt.threshold - points))))
	else
		Controls.AxisPoints:SetText(Fmt(points))
		Controls.AxisPointsFill:SetSizeVal(PTS_W, 4)
		Controls.AxisRemain:SetText(T("TXT_KEY_HAN_CHRON_LAST_ERA"))
	end
end

--==========================================================================================================================
-- 左侧：纪年政策清单
--==========================================================================================================================
local POLICY_OF_TIER = {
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
	local parts = {}
	parts[#parts + 1] = T("TXT_KEY_HAN_CHRON_BADGE_WEI", idx + 1)
	if idx >= 2 and idx <= 7 then
		parts[#parts + 1] = T("TXT_KEY_HAN_CHRON_BADGE_HOU")
	end
	local lv = ({ [1] = 8, [2] = 9, [3] = 10, [4] = 11 })[idx]
	if lv then parts[#parts + 1] = T("TXT_KEY_HAN_CHRON_BADGE_MIL", lv) end
	return table.concat(parts, T("TXT_KEY_HAN_CHRON_BADGE_JOIN"))
end

local function SlotState()
	local slots = { HanChroniclePolicies.GetActiveSlots() }
	local cap = HanChroniclePolicies.GetSlotCapacity()
	local used = 0
	for i = 1, 4 do
		if slots[i] and slots[i] >= 0 then used = used + 1 end
	end
	return slots, cap, used
end

local function SlotTagText(slot)
	return T(slot == 1 and "TXT_KEY_HAN_CHRON_SLOT1"
		or (slot == 2 and "TXT_KEY_HAN_CHRON_SLOT2"
		or (slot == 3 and "TXT_KEY_HAN_CHRON_SLOT3"
		or "TXT_KEY_HAN_CHRON_SLOT4")))
end

local function ValidatePending()
	if not g_PendingPolicy then return end
	local idx = g_PendingPolicy
	if idx <= 0 or idx > HanChronicleData.GetChronicleTierIndex()
		or HanChroniclePolicies.SlotIndexOf(idx) > 0 then
		g_PendingPolicy = nil
		return
	end
	local _, cap, used = SlotState()
	if used < cap then g_PendingPolicy = nil end
end

local function UpdateLeftHint()
	if not Controls.LeftHint then return end
	if g_Tab ~= "POLICY" then
		Controls.LeftHint:SetText(T("TXT_KEY_HAN_CHRON_LEFT_READONLY"))
		Controls.LeftHint:SetColor(Vector4(0.62, 0.58, 0.50, 1), 0)
	elseif g_PendingPolicy then
		Controls.LeftHint:SetText(T("TXT_KEY_HAN_CHRON_LEFT_SELECTED",
			T(POLICY_OF_TIER[g_PendingPolicy + 1])))
		Controls.LeftHint:SetColor(Vector4(0.95, 0.88, 0.70, 1), 0)
	else
		Controls.LeftHint:SetText(T("TXT_KEY_HAN_CHRON_LEFT_HINT"))
		Controls.LeftHint:SetColor(Vector4(0.62, 0.58, 0.50, 1), 0)
	end
end

local function HandleRowClick(row)
	if g_Tab ~= "POLICY" then return end
	local idx = g_RowIdx[row]
	if idx == nil or idx <= 0 then return end
	if idx > HanChronicleData.GetChronicleTierIndex() then return end

	local mine = HanChroniclePolicies.SlotIndexOf(idx)
	if mine > 0 then
		-- 点已启用政策 = 撤销
		g_PendingPolicy = nil
		HanChroniclePolicies.ClearSlot(mine)
	else
		local _, cap, used = SlotState()
		if used < cap then
			-- 有空槽：直接启用，不进入替换模式
			g_PendingPolicy = nil
			HanChroniclePolicies.Toggle(idx, nil)
		elseif g_PendingPolicy == idx then
			-- 再点一次 = 取消选择
			g_PendingPolicy = nil
		else
			g_PendingPolicy = idx
		end
	end
	RenderPolicyPage()
end

local function RenderRows()
	if not g_RowIM then
		g_RowIM = InstanceManager:new("ChronPolicyRow", "RowRoot", Controls.PolicyStack)
	end
	g_RowIM:ResetInstances()

	local current = HanChronicleData.GetChronicleTierIndex()
	local points = HanChronicleData.GetPoints()
	local pending = g_PendingPolicy
	local hasPending = (pending ~= nil)

	for i, era in ipairs(TIERS) do
		local idx = i - 1
		local row = g_RowIM:GetInstance()
		local activeSlot = HanChroniclePolicies.SlotIndexOf(idx)
		local passive = (idx == 0)
		local isPending = (pending == idx)
		local dimF = (hasPending and not isPending) and COLOR.PENDING_DIM or 1

		row.EraArt:SetTexture("HanEra" .. idx .. ".dds")
		row.EraName:SetText(TierName(era))
		row.EraPolicy:SetText(T(POLICY_OF_TIER[i] or ""))
		row.EraEffect:SetText(T(POLICY_EFFECT[i] or ""))
		row.EraBadges:SetText(BadgeText(idx))
		row.CurrentMark:SetHide(idx ~= current)
		row.RowSel:SetHide(not isPending)
		row.SelTagText:SetColor(Vector4(0.12, 0.09, 0.05, 1), 0)
		row.SelTag:SetHide(not isPending)

		if isPending then
			row.EraSlotTag:SetHide(true)
		else
			if passive then
				row.EraSlotTag:SetText(T("TXT_KEY_HAN_CHRON_PASSIVE_TAG"))
				row.EraSlotTag:SetHide(false)
				row.EraSlotTag:SetColor(V(COLOR.POL_ACTIVE, dimF), 0)
			elseif activeSlot > 0 then
				row.EraSlotTag:SetText(SlotTagText(activeSlot))
				row.EraSlotTag:SetHide(false)
				row.EraSlotTag:SetColor(V(COLOR.POL_ACTIVE, dimF), 0)
			else
				row.EraSlotTag:SetHide(true)
			end
		end

		local cEra, cPol, cEff, cBadge, cStatus
		if idx < current then
			cEra = V(COLOR.ERA_PAST, dimF)
			cPol = V(activeSlot > 0 and COLOR.POL_ACTIVE or COLOR.POL_PAST, dimF)
			cEff = V(COLOR.EFF_PAST, dimF)
			cBadge = V(COLOR.BADGE, dimF)
			cStatus = V(COLOR.STATUS_REACHED, dimF)
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_REACHED"))
		elseif idx == current then
			cEra = V(COLOR.ERA_CURRENT, dimF)
			cPol = V(activeSlot > 0 and COLOR.POL_ACTIVE or COLOR.POL_CURRENT, dimF)
			cEff = V(COLOR.EFF_CURRENT, dimF)
			cBadge = V(COLOR.BADGE, dimF)
			cStatus = V(COLOR.STATUS_CURRENT, dimF)
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_CURRENT"))
		elseif idx == current + 1 then
			cEra = V(COLOR.ERA_NEXT, dimF)
			cPol = V(activeSlot > 0 and COLOR.POL_ACTIVE or COLOR.POL_PAST, dimF)
			cEff = V(COLOR.EFF_PAST, dimF)
			cBadge = V(COLOR.BADGE, dimF)
			cStatus = V(COLOR.STATUS_NEXT, dimF)
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_SHORT_REMAIN",
				Fmt(math.max(0, era.threshold - points))))
		else
			cEra = V(COLOR.ERA_FUTURE, dimF)
			cPol = V(COLOR.POL_FUTURE, dimF)
			cEff = V(COLOR.EFF_FUTURE, dimF)
			cBadge = V(COLOR.BADGE_FUTURE, dimF)
			cStatus = V(COLOR.STATUS_FUTURE, dimF)
			row.EraStatus:SetText(tostring(era.threshold))
		end

		if isPending then
			cEra = V(COLOR.PENDING)
			cPol = V(COLOR.PENDING)
			cEff = V(COLOR.PENDING)
			cBadge = V(COLOR.BADGE)
		end

		row.EraName:SetColor(cEra, 0)
		row.EraPolicy:SetColor(cPol, 0)
		row.EraEffect:SetColor(cEff, 0)
		row.EraBadges:SetColor(cBadge, 0)
		row.EraStatus:SetColor(cStatus, 0)

		if idx == current then
			row.RowBg:SetColor(Vector4(0.36, 0.28, 0.12, 0.30))
		else
			row.RowBg:SetColor(Vector4(0, 0, 0, 0))
		end

		local artAlpha = (idx > current + 1) and 0.55 or 1
		if hasPending and not isPending then artAlpha = artAlpha * 0.55 end
		row.EraArt:SetAlpha(artAlpha)

		g_RowIdx[row] = idx
		if not g_RowWired[row] then
			g_RowWired[row] = true
			row.RowButton:RegisterCallback(Mouse.eLClick, function()
				HandleRowClick(row)
			end)
		end
		-- 常驻与未解锁行不接点击，避免出现“点了没反应”的假入口
		row.RowButton:SetHide(passive or idx > current)
	end

	UpdateLeftHint()
	Controls.PolicyStack:CalculateSize()
	Controls.PolicyStack:ReprocessAnchoring()
	Controls.PolicyScroll:CalculateInternalSize()
	ReapplyLayout()
end

--==========================================================================================================================
-- 右侧：政策槽
--==========================================================================================================================
local function AtlasOffset(idx, size)
	local s = size or 48
	return s * (idx % 4), s * math.floor(idx / 4)
end

local function RenderPolicySlots()
	local slots, cap, used = SlotState()
	local full = (used >= cap)
	local pending = g_PendingPolicy

	if Controls.ActiveTitle then
		if pending then
			Controls.ActiveTitle:SetText(T("TXT_KEY_HAN_CHRON_REPLACE_ASK",
				T(POLICY_OF_TIER[pending + 1])))
			Controls.ActiveTitle:SetColor(Vector4(0.96, 0.90, 0.78, 1), 0)
		else
			Controls.ActiveTitle:SetText(T("TXT_KEY_HAN_CHRON_ACTIVE"))
			Controls.ActiveTitle:SetColor(Vector4(0.68, 0.64, 0.55, 1), 0)
		end
	end
	if Controls.SlotSummary then
		Controls.SlotSummary:SetText(T("TXT_KEY_HAN_CHRON_SLOT_SUMMARY",
			used, cap, HanChronicleData.GetChronicleTierIndex() + 1))
	end
	if Controls.RightHint then
		if pending then
			Controls.RightHint:SetText(T("TXT_KEY_HAN_CHRON_PENDING_TIP"))
			Controls.RightHint:SetColor(Vector4(0.90, 0.83, 0.66, 1), 0)
		else
			Controls.RightHint:SetText(T(full and "TXT_KEY_HAN_CHRON_HINT_FULL"
				or "TXT_KEY_HAN_CHRON_HINT_EMPTY"))
			Controls.RightHint:SetColor(Vector4(0.62, 0.58, 0.50, 1), 0)
		end
	end
	if Controls.RightNote then
		Controls.RightNote:SetText(T("TXT_KEY_HAN_CHRON_PASSIVE_NOTE"))
	end

	for s = 1, 4 do
		local idx = slots[s] or -1
		local bg    = Controls["Slot" .. s .. "Bg"]
		local no    = Controls["Slot" .. s .. "No"]
		local logo  = Controls["Slot" .. s .. "Logo"]
		local nm    = Controls["Slot" .. s .. "Name"]
		local sub   = Controls["Slot" .. s .. "Sub"]
		local clear = Controls["Slot" .. s .. "Clear"]
		local btn   = Controls["Slot" .. s .. "Select"]
		local elig  = Controls["Slot" .. s .. "Eligible"]

		if s > cap then
			bg:SetColor(Vector4(0.07, 0.06, 0.04, 0.55))
			no:SetColor(Vector4(0.42, 0.40, 0.34, 1), 0)
			nm:SetText(T("TXT_KEY_HAN_CHRON_SLOT_LOCKED"))
			nm:SetColor(Vector4(0.44, 0.42, 0.36, 1), 0)
			sub:SetText(T("TXT_KEY_HAN_CHRON_SLOT_LOCK_NOTE"))
			sub:SetColor(Vector4(0.38, 0.36, 0.30, 1), 0)
			logo:SetHide(true)
			clear:SetHide(true)
			btn:SetHide(true)
			elig:SetHide(true)
		elseif idx >= 0 then
			bg:SetColor(Vector4(0.11, 0.09, 0.06, 0.86))
			no:SetColor(Vector4(0.80, 0.73, 0.56, 1), 0)
			nm:SetText(T(POLICY_OF_TIER[idx + 1]))
			nm:SetColor(Vector4(0.94, 0.89, 0.76, 1), 0)
			sub:SetText(TierName(TIERS[idx + 1]))
			sub:SetColor(Vector4(0.58, 0.54, 0.44, 1), 0)
			logo:SetHide(false)
			logo:SetTexture("HanPolicyAtlas40.dds")
			logo:SetTextureOffsetVal(AtlasOffset(idx, 40))
			clear:SetHide(false)
			-- 只有已经选中左侧待替换政策时，槽位卡才是可点击目标
			btn:SetHide(pending == nil)
			elig:SetHide(pending == nil)
		else
			bg:SetColor(Vector4(0.11, 0.09, 0.06, 0.86))
			no:SetColor(Vector4(0.80, 0.73, 0.56, 1), 0)
			nm:SetText(T("TXT_KEY_HAN_CHRON_SLOT_EMPTY"))
			nm:SetColor(Vector4(0.56, 0.52, 0.44, 1), 0)
			sub:SetText(T("TXT_KEY_HAN_CHRON_HINT_EMPTY"))
			sub:SetColor(Vector4(0.44, 0.42, 0.36, 1), 0)
			logo:SetHide(true)
			clear:SetHide(true)
			btn:SetHide(true)
			elig:SetHide(true)
		end
	end
end

RenderPolicyPage = function()
	ValidatePending()
	RenderRows()
	RenderPolicySlots()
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
	for _, group in ipairs(groups) do
		for _, it in ipairs(group.items or {}) do
			local row = g_ProgressIM:GetInstance()
			row.ProgName:SetText(T(group.names[it.key] or it.key))
			row.ProgCalc:SetText(SourceLine(it))
			row.ProgPoints:SetText("+" .. Fmt(it.points))
			row.ProgBg:SetColor(it.count > 0 and Vector4(0.10, 0.14, 0.09, 0.40)
				or Vector4(0, 0, 0, 0))
		end
	end
	Controls.ProgressStack:CalculateSize()
	Controls.ProgressStack:ReprocessAnchoring()
	Controls.ProgressScroll:CalculateInternalSize()
	ReapplyLayout()
end

local function RenderProgressPage()
	local war = HanChronicleData.GetWarPoints()
	local svc = HanChronicleData.GetServicePoints()

	Controls.WarValue:SetText(Fmt(war))
	Controls.ServiceValue:SetText(Fmt(svc))
	local maxWar = HanChronicleData.GetMaxWarPoints and HanChronicleData.GetMaxWarPoints() or 138
	local maxSvc = HanChronicleData.GetMaxServicePoints and HanChronicleData.GetMaxServicePoints() or 124
	if maxWar <= 0 then maxWar = 138 end
	if maxSvc <= 0 then maxSvc = 124 end
	Controls.WarFill:SetSizeVal(math.floor(BAR_W * math.min(1, war / maxWar)), 6)
	Controls.ServiceFill:SetSizeVal(math.floor(BAR_W * math.min(1, svc / maxSvc)), 6)

	RenderBreakdown()
	Controls.FloorText:SetText(T("TXT_KEY_HAN_CHRON_FLOOR_FMT", Fmt(war), Fmt(svc)))
end

--==========================================================================================================================
-- 页签与两态
--==========================================================================================================================
local function SetTab(tab)
	if g_Tab ~= tab then g_PendingPolicy = nil end
	g_Tab = tab
	local isPol = (tab == "POLICY")
	Controls.PagePolicy:SetHide(not isPol)
	Controls.PageProgress:SetHide(isPol)
	Controls.TabPolicyHL:SetHide(not isPol)
	Controls.TabProgressHL:SetHide(isPol)
	Controls.TabPolicyLabel:SetColor(
		isPol and Vector4(0.96, 0.88, 0.68, 1) or Vector4(0.60, 0.58, 0.52, 1), 0)
	Controls.TabProgressLabel:SetColor(
		isPol and Vector4(0.60, 0.58, 0.52, 1) or Vector4(0.96, 0.88, 0.68, 1), 0)

	if isPol then
		RenderPolicyPage()
	else
		RenderRows()
		RenderProgressPage()
		UpdateLeftHint()
	end
end

local function ApplyExpanded()
	-- 收起 = 根容器压到 136（只留骏马轴），展开区隐藏；展开 = 720（或自适应后的高度）
	Controls.Root:SetSizeVal(PANEL_W, g_Expanded and EXPANDED_H or COLLAPSED_H)
	Controls.PanelBg:SetSizeVal(PANEL_W, g_Expanded and EXPANDED_H or COLLAPSED_H)
	if Controls.PanelFill then
		Controls.PanelFill:SetSizeVal(PANEL_W, g_Expanded and EXPANDED_H or COLLAPSED_H)
	end
	Controls.DetailArea:SetHide(not g_Expanded)
	Controls.ToggleLabel:SetText(T(g_Expanded
		and "TXT_KEY_HAN_CHRON_COLLAPSE" or "TXT_KEY_HAN_CHRON_EXPAND"))
end

local function SetExpanded(on)
	g_Expanded = on
	if not on then g_PendingPolicy = nil end
	ApplyExpanded()
end

--==========================================================================================================================
-- 刷新
--==========================================================================================================================
Refresh = function()
	RenderAxis()
	local nxt = HanChronicleData.GetNextChronicleTier()
	if nxt then
		Controls.FootText:SetText(T("TXT_KEY_HAN_CHRON_FOOT_FMT",
			HanChronicleData.GetChronicleTierIndex() + 1, TierName(nxt),
			Fmt(math.max(0, nxt.threshold - HanChronicleData.GetPoints()))))
	else
		Controls.FootText:SetText(T("TXT_KEY_HAN_CHRON_FOOT_LAST_FMT",
			HanChronicleData.GetChronicleTierIndex() + 1))
	end
	if g_Expanded then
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
	g_PendingPolicy = nil
	ContextPtr:SetHide(true)
	pcall(function() LuaEvents.HanChronicle_PanelToggled(false) end)
end

local function Show(wantExpanded)
	if g_Open then
		if wantExpanded ~= nil then
			g_Expanded = wantExpanded and true or false
			if not g_Expanded then g_PendingPolicy = nil end
		end
		ApplyExpanded()
		Refresh()
		return
	end
	local p = Players[Game.GetActivePlayer()]
	if not p or not p:IsHuman() or not HanCiv.IsHan(p) then return end
	g_Open = true
	pcall(function() HanChronicleData.SyncWonders() end)
	pcall(function() HanChronicleData.SyncCities() end)
	pcall(function() HanChroniclePolicies.Reconcile() end)

	if wantExpanded ~= nil then
		g_Expanded = wantExpanded and true or false
		if not g_Expanded then g_PendingPolicy = nil end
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
	local willExpand = not g_Expanded
	if not willExpand then g_PendingPolicy = nil end
	SetExpanded(willExpand)
	if g_Expanded then Refresh() end
end)
Controls.CloseBtn:RegisterCallback(Mouse.eLClick, Hide)

-- 四张槽位卡：先选左侧政策（待替换），再点卡槽完成替换；× 撤销
for s = 1, 4 do
	local slot = s
	Controls["Slot" .. slot .. "Select"]:RegisterCallback(Mouse.eLClick, function()
		if g_Tab ~= "POLICY" then return end
		if not g_PendingPolicy then return end
		if slot > HanChroniclePolicies.GetSlotCapacity() then return end
		local idx = g_PendingPolicy
		g_PendingPolicy = nil
		HanChroniclePolicies.Toggle(idx, slot)
		RenderPolicyPage()
	end)
	Controls["Slot" .. slot .. "Clear"]:RegisterCallback(Mouse.eLClick, function()
		if g_Tab ~= "POLICY" then return end
		if slot > HanChroniclePolicies.GetSlotCapacity() then return end
		g_PendingPolicy = nil
		HanChroniclePolicies.ClearSlot(slot)
		RenderPolicyPage()
	end)
	Controls["Slot" .. slot .. "Select"]:RegisterCallback(Mouse.eMouseEnter, function()
		if g_Tab ~= "POLICY" or not g_PendingPolicy then return end
		if slot > HanChroniclePolicies.GetSlotCapacity() then return end
		local slots = { HanChroniclePolicies.GetActiveSlots() }
		local oldIdx = slots[slot]
		if not oldIdx or oldIdx < 0 then return end
		Controls.RightHint:SetText(SlotTagText(slot) .. " "
			.. T(POLICY_OF_TIER[oldIdx + 1]) .. " → "
			.. T(POLICY_OF_TIER[g_PendingPolicy + 1]))
		Controls.RightHint:SetColor(Vector4(0.96, 0.90, 0.78, 1), 0)
	end)
	Controls["Slot" .. slot .. "Select"]:RegisterCallback(Mouse.eMouseExit, function()
		if g_Tab == "POLICY" then RenderPolicySlots() end
	end)
end
Controls.TabPolicy:RegisterCallback(Mouse.eLClick, function() SetTab("POLICY") end)
Controls.TabProgress:RegisterCallback(Mouse.eLClick, function() SetTab("PROGRESS") end)

--==========================================================================================================================
-- 调试按钮：只在 HanDebug.ENABLE 打开时存在
--==========================================================================================================================
local g_DbgOn = HanDebug.On("CHRONICLE_BTNS")
if not g_DbgOn then
	for _, id in ipairs({ "DbgWar", "DbgReset", "DbgEra", "DbgSync" }) do
		local c = Controls[id]
		if c then c:SetHide(true) end
	end
	print("[Han] Chronicle debug buttons hidden (HanDebug.ENABLE=false)")
end

if g_DbgOn then
Controls.DbgWar:RegisterCallback(Mouse.eLClick, function()
	HanChronicleData.AddCounter("WAR_CITY", 5, "", true)
	Refresh()
end)
Controls.DbgReset:RegisterCallback(Mouse.eLClick, function()
	HanChronicleData.ResetCounters()
	HanChronicleData.ResetChronicleTierNotice()
	HanChroniclePolicies.ResetForDebug()
	Refresh()
end)
Controls.DbgEra:RegisterCallback(Mouse.eLClick, function()
	local nxt = HanChronicleData.GetNextChronicleTier()
	if not nxt then return end
	local need = math.max(1, nxt.threshold - HanChronicleData.GetPoints())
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
end

LuaEvents.HanChronicle_Open.Add(Show)

LuaEvents.HanChronicle_Toggle.Add(function()
	if g_Open then
		Hide()
	else
		Show()
	end
end)
LuaEvents.HanChronicle_TierPopupVisibility.Add(function(isOpen)
	if isOpen then
		if g_Open then
			g_SuspendedForTierPopup = true
			ContextPtr:SetHide(true)
			pcall(function() LuaEvents.HanChronicle_PanelToggled(true) end)
		end
	elseif g_SuspendedForTierPopup then
		g_SuspendedForTierPopup = false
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

Events.SerialEventEnterCityScreen.Add(function()
	if g_Open then Hide() end
end)

pcall(function() ApplyExtraHeight(ComputeExtraHeight()) end)

ContextPtr:SetHide(true)
print("[Han] Chronicle panel loaded (two-state)")
