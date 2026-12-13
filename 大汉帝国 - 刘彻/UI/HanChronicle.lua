--==========================================================================================================================
-- 大汉编年 · 详情面板
--   1100 宽贴顶两态：收起 136 / 展开 620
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
include("HanDebug")

local g_Open = false
local g_Expanded = false
local g_Tab = "DETAIL"          -- "DETAIL" | "POLICY" | "PROGRESS"
local g_NodeIM = nil
local g_RowIM = nil
local g_PolIM = nil
local g_SelectedSlot = 1
-- 详情页显示哪个纪年：点左栏导航切换；-1 表示跟随"当前纪年"
local g_SelEra = -1
local g_FirstShownLogged = false
local g_ProgressIM = nil
local g_SuspendedForEraPopup = false
local Refresh
-- 下面这些都「先声明、后赋值」：RenderRows 的回调里要用到它们，
-- 而 Lua 5.1 的 local 只有在声明之后才可见，直接在后面用会取到全局 nil。
local RenderPolicyPage
local RenderDetailPage
local SetTab

-- 面板宽度与右栏进度条宽度：与 UI/HanChronicle.xml 的 Root / WarFill 保持一致。
-- 1100 是按「实测文案最长 363px」倒推出来的，改小会让效果文案压到相邻列。
local PANEL_W = 1100
local BAR_W   = 688     -- 右栏进度条：与 XML 的 Offset="404,72" Size="688,5" 一致
-- 顶部点数条：与 HanChronicle.xml 的 Offset="660,128" Size="340,4" 一致
local PTS_W   = 340
-- 左栏纪年导航行高 56 + Stack Padding 2 = 58 步进（与 XML 的 ChronEraRow 一致）
local NAV_ROW_H, NAV_PAD = 56, 2
local COLLAPSED_H = 136
local EXPANDED_H = 620
local TOP_OFFSET = 126

--==========================================================================================================================
-- 纵向自适应
--
--   XML 里的坐标是按 620 高写死的。但 620 在 1080p / 1440p 上会白白空出一截，
--   而内容本身又嫌挤（政策清单只看得见 4 行）。所以初始化时按屏幕实际高度
--   把余量分给三块滚动区：
--
--     可用高度 = 屏幕高 - TOP_OFFSET - 底部留白
--     目标高度 = clamp(620, 可用, 700)
--     extra    = 目标 - 基准
--
--   给 extra 加上限 700：面板是 C,T 锚定的浮层，超宽屏上拉满会失去「浮层」感；
--   也不低于 620：任何屏幕都不会比改动前更差（矮屏直接退化为现在的样子）。
--==========================================================================================================================
local BASE_DETAIL_H  = 484      -- DetailArea 高
local BASE_LEFT_BG   = 468      -- 左栏底色块高
local BASE_RIGHT_BG  = 468      -- 右栏底色块高
local BASE_ERA_H     = 436      -- 左栏纪年导航滚动区高
local BASE_POL_H     = 196      -- 政策清单滚动区高
local BASE_PROG_H    = 266      -- 进度清单滚动区高
local BASE_BAR_Y     = 436      -- 底部分隔线 Y
local BASE_FOOT_Y    = 444      -- 底部提示文字 Y
local BASE_CLOSE_Y   = 440      -- 关闭按钮 Y
local BASE_FLOOR_Y   = 428      -- 进度页底注 Y
local BASE_MID_LEN   = 460      -- 中缝线高
local BASE_ERA_BAR   = 400      -- 左栏滚动条长
local BASE_POL_BAR   = 160      -- 政策滚动条长
local BASE_PROG_BAR  = 230      -- 进度滚动条长
local BG_X           = 400      -- 右栏左缘（页签与滚动区的 X）
local H_MIN, H_MAX   = 620, 700
local BOTTOM_MARGIN  = 44       -- 面板底部至少留这么多（原版底部有世界追踪器等）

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
-- 纵向自适应：把 extra 应用到各控件
--   extra = 0 时什么都不做（等价于 XML 原样）
--==========================================================================================================================
-- 滚动条只有 SetSizeVal / SetSize，没有 SetLength。
-- 宽度取它当前值（VertSlider 实测 18），只改高度。
local function GrowBar(c, baseLen, extra)
	if not c then return end
	local w = 18
	pcall(function()
		local ok, v = pcall(function() return c:GetSize() end)
		if ok and type(v) == "number" and v > 0 then w = v end
	end)
	c:SetSizeVal(w, baseLen + extra)
end

-- 记录算出来的 extra，渲染之后再套一遍用（见 ReapplyLayout）
local g_ExtraH = 0

local function ApplyExtraHeight(extra, quiet)
	if not extra or extra <= 0 then return end
	g_ExtraH = extra

	if Controls.DetailArea then Controls.DetailArea:SetSizeVal(PANEL_W, BASE_DETAIL_H + extra) end

	-- 三个"页"容器都是右栏滚动区的父级，也是真正的裁剪边界。
	-- 不跟着长的话，子控件长出去的部分会被裁掉。
	for _, id in ipairs({ "PageDetail", "PagePolicy", "PageProgress" }) do
		local c = Controls[id]
		if c then c:SetSizeVal(PANEL_W, BASE_DETAIL_H + extra) end
	end

	-- 左栏
	if Controls.LeftBg    then Controls.LeftBg:SetSizeVal(372, BASE_LEFT_BG + extra) end
	if Controls.MidLine   then Controls.MidLine:SetSizeVal(1, BASE_MID_LEN + extra) end
	if Controls.EraScroll then Controls.EraScroll:SetSizeVal(356, BASE_ERA_H + extra) end
	if Controls.EraStack  then Controls.EraStack:SetSizeVal(337, BASE_ERA_H + extra) end
	GrowBar(Controls.EraBar, BASE_ERA_BAR, extra)

	-- 右栏：底色块、政策清单、进度页滚动区一起长
	if Controls.RightBg then Controls.RightBg:SetSizeVal(692, BASE_RIGHT_BG + extra) end
	if Controls.PolScroll     then Controls.PolScroll:SetSizeVal(688, BASE_POL_H + extra) end
	if Controls.PolicyStack   then Controls.PolicyStack:SetSizeVal(669, BASE_POL_H + extra) end
	GrowBar(Controls.PolBar, BASE_POL_BAR, extra)
	if Controls.ProgressScroll then Controls.ProgressScroll:SetSizeVal(688, BASE_PROG_H + extra) end
	if Controls.ProgressStack  then Controls.ProgressStack:SetSizeVal(669, BASE_PROG_H + extra) end
	GrowBar(Controls.ProgBar, BASE_PROG_BAR, extra)
	if Controls.FloorText      then Controls.FloorText:SetOffsetVal(BG_X, BASE_FLOOR_Y + extra) end

	-- 细金框：上下两条 Y 跟随面板高，左右两条跟着拉长
	local H = 620 + extra
	if Controls.FrameBottom      then Controls.FrameBottom:SetOffsetVal(0, H - 2) end
	if Controls.FrameLeft        then Controls.FrameLeft:SetSizeVal(2, H) end
	if Controls.FrameRight       then Controls.FrameRight:SetSizeVal(2, H) end
	if Controls.FrameInnerBottom then Controls.FrameInnerBottom:SetOffsetVal(2, H - 3) end
	if Controls.FrameInnerLeft   then Controls.FrameInnerLeft:SetSizeVal(1, H - 4) end
	if Controls.FrameInnerRight  then Controls.FrameInnerRight:SetSizeVal(1, H - 4) end
	if Controls.FrameC3a         then Controls.FrameC3a:SetOffsetVal(0, H - 3) end
	if Controls.FrameC3b         then Controls.FrameC3b:SetOffsetVal(0, H - 24) end
	if Controls.FrameC4a         then Controls.FrameC4a:SetOffsetVal(1076, H - 3) end
	if Controls.FrameC4b         then Controls.FrameC4b:SetOffsetVal(1097, H - 24) end

	-- 底部操作条整体下移
	if Controls.BottomLine then Controls.BottomLine:SetOffsetVal(16, BASE_BAR_Y + extra) end
	if Controls.FootText   then Controls.FootText:SetOffsetVal(20, BASE_FOOT_Y + extra) end
	if Controls.CloseBtn   then Controls.CloseBtn:SetOffsetVal(16, BASE_CLOSE_Y + extra) end

	-- 调试按钮（默认隐藏，但位置也要跟，打开调试时才不会错位）
	local dbgX = { DbgWar = 610, DbgReset = 692, DbgEra = 774, DbgSync = 870 }
	for id, x in pairs(dbgX) do
		local c = Controls[id]
		if c then c:SetOffsetVal(x, BASE_CLOSE_Y + extra) end
	end

	EXPANDED_H = BASE_DETAIL_H + 136 + extra
	if quiet then return end

	-- 首次套用时打一条，附实测尺寸，便于确认到底吃没吃进去
	local polH, pageH = "?", "?"
	pcall(function()
		if Controls.PolScroll then polH = tostring(Controls.PolScroll:GetSizeY()) end
		if Controls.PagePolicy then pageH = tostring(Controls.PagePolicy:GetSizeY()) end
	end)
	print(string.format("[Han] Chronicle 纵向自适应：+%d（面板高 %d）PolScroll=%s PagePolicy=%s",
		extra, EXPANDED_H, tostring(polH), tostring(pageH)))
end

-- 渲染之后再套一遍：RenderPolicyPool / RenderEraList 末尾都会调
-- CalculateSize / CalculateInternalSize，可能把尺寸算回基准值。
-- ApplyExtraHeight 是幂等的（写的是绝对值），重复调用安全。
local function ReapplyLayout()
	if g_ExtraH > 0 then ApplyExtraHeight(g_ExtraH, true) end
end

-- 按屏幕高度算一次 extra；拿不到屏幕尺寸就返回 0（保持 XML 基准）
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
local NODE_GAP, NODE_LEFT = 97, 20   -- 1100 宽、11 节点：20 + 10×97 + 66 = 1056，右留 44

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
	local sel = (g_SelEra >= 0) and g_SelEra or current

	-- 导航行只保留三个字段：纪年 / 政策名 / 状态。
	-- 原来一行塞了 7 项（纪年+政策+军卫+侯国+爵位+状态+效果文案），
	-- 是"数据表"的密度，不是 Civ5 列表的密度。其余信息都给详情页。
	for i, era in ipairs(ERAS) do
		local idx = i - 1
		local row = g_RowIM:GetInstance()

		row.EraName:SetText(EraName(era))
		row.EraPolicy:SetText(T(POLICY_OF_ERA[i] or ""))
		row.CurrentMark:SetHide(idx ~= current)

		-- 状态文字：已达 / 当前 / 差 N / 门槛值
		if idx < current then
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_REACHED"))
			row.EraStatus:SetColor(Vector4(0.50, 0.65, 0.39, 1), 0)
		elseif idx == current then
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_CURRENT"))
			row.EraStatus:SetColor(Vector4(0.91, 0.77, 0.49, 1), 0)
		elseif idx == current + 1 then
			row.EraStatus:SetText(T("TXT_KEY_HAN_CHRON_SHORT_REMAIN",
				Fmt(math.max(0, era.threshold - points))))
			row.EraStatus:SetColor(Vector4(0.74, 0.70, 0.56, 1), 0)
		else
			row.EraStatus:SetText(tostring(era.threshold))
			row.EraStatus:SetColor(Vector4(0.42, 0.40, 0.35, 1), 0)
		end

		-- 文字明暗按"已达成 / 未达成"两档，不再用四档灰度（层次太多反而乱）
		local reached = (idx <= current)
		if idx == sel then
			row.EraName:SetColor(Vector4(0.98, 0.89, 0.64, 1), 0)
			row.EraPolicy:SetColor(Vector4(0.90, 0.86, 0.72, 1), 0)
			row.RowBg:SetColor(Vector4(0.36, 0.28, 0.13, 0.55))
		elseif reached then
			row.EraName:SetColor(Vector4(0.78, 0.68, 0.46, 1), 0)
			row.EraPolicy:SetColor(Vector4(0.66, 0.63, 0.52, 1), 0)
			row.RowBg:SetColor(Vector4(0, 0, 0, 0))
		else
			row.EraName:SetColor(Vector4(0.46, 0.44, 0.38, 1), 0)
			row.EraPolicy:SetColor(Vector4(0.40, 0.38, 0.33, 1), 0)
			row.RowBg:SetColor(Vector4(0, 0, 0, 0))
		end

		-- 点击：切到详情页并显示这一纪年
		if row.EraHit and row.EraHit.RegisterCallback then
			row.EraHit:RegisterCallback(Mouse.eLClick, function()
				g_SelEra = idx
				if g_Tab ~= "DETAIL" then
					SetTab("DETAIL")
				else
					RenderDetailPage()
					RenderRows()
				end
			end)
		end
	end

	Controls.EraStack:CalculateSize()
	Controls.EraStack:ReprocessAnchoring()
	Controls.EraScroll:CalculateInternalSize()
	ReapplyLayout()
end

--======================================================================================================
-- 详情页：大图 + 效果 + 条件
--
--   大图用 HanEraBig{n}.dds（924×394），缩到 400×170 是缩小，不会糊。
--   效果文案在文本表里是「A · B · C」一行，这里把 " · " 换成换行，
--   一行一条，比挤在 14px 一行里好读得多。
--======================================================================================================
RenderDetailPage = function()
	local current = HanChronicleData.GetEraIndex()
	local idx = (g_SelEra >= 0) and g_SelEra or current
	if idx < 0 then idx = 0 end

	local era = ERAS[idx + 1]
	local slots = { HanChroniclePolicies.GetActiveSlots() }

	Controls.DetailArt:SetTexture("HanEraBig" .. idx .. ".dds")
	Controls.DetailEra:SetText(EraName(era))
	Controls.DetailPolicy:SetText(T(POLICY_OF_ERA[idx + 1] or ""))

	-- 军卫 / 侯国 / 爵位：沿用原来的 BadgeText，但拆成两行
	local wei = T("TXT_KEY_HAN_CHRON_BADGE_WEI", idx + 1)
	local hou = (idx >= 2 and idx <= 7) and T("TXT_KEY_HAN_CHRON_BADGE_HOU") or ""
	local milLv = ({ [1] = 8, [2] = 9, [3] = 10, [4] = 11 })[idx]
	local mil = milLv and T("TXT_KEY_HAN_CHRON_BADGE_MIL", milLv) or ""
	local meta = wei
	if hou ~= "" then meta = meta .. "[NEWLINE]" .. hou end
	if mil ~= "" then meta = meta .. "[NEWLINE]" .. mil end
	Controls.DetailMeta:SetText(meta)

	-- 效果：一行一条
	-- 文本表里效果是「A · B · C」一行，这里把 " · " 换成换行，一行一条
	local eff = T(POLICY_EFFECT[idx + 1] or "")
	Controls.DetailEffect:SetText((eff:gsub(" %· ", "[NEWLINE]")))

	-- 条件 + 是否已装备
	local req = {}
	req[#req + 1] = T("TXT_KEY_HAN_CHRON_DETAIL_REQ_FMT", Fmt(era.threshold))
	if idx <= current then
		req[#req + 1] = T("TXT_KEY_HAN_CHRON_DETAIL_REACHED")
	else
		req[#req + 1] = T("TXT_KEY_HAN_CHRON_SHORT_REMAIN",
			Fmt(math.max(0, era.threshold - HanChronicleData.GetPoints())))
	end
	local slotTxt = T("TXT_KEY_HAN_CHRON_DETAIL_UNSLOTTED")
	for s = 1, 4 do
		if slots[s] == idx then
			slotTxt = T("TXT_KEY_HAN_CHRON_DETAIL_SLOTTED", s)
			break
		end
	end
	req[#req + 1] = slotTxt
	Controls.DetailReq:SetText(table.concat(req, "[NEWLINE]"))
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
				-- 槽卡 Logo 控件是 20×20（XML），必须配 20px 一格的图集；
				-- 用 HanPolicyAtlas40 会只截到 40px 格子的左上四分之一。
				logo:SetTexture("HanPolicyAtlas20.dds")
				logo:SetTextureOffsetVal(AtlasOffset(idx, 20))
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
	ReapplyLayout()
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
	ReapplyLayout()
end

local function RenderProgressPage()
	local war = HanChronicleData.GetWarPoints()
	local svc = HanChronicleData.GetServicePoints()

	Controls.WarValue:SetText(Fmt(war))
	Controls.ServiceValue:SetText(Fmt(svc))
	-- 分母取自 COUNTER_DEFS 的 cap×points 合计，不再硬编码 138 / 124
	local maxWar = HanChronicleData.GetMaxWarPoints and HanChronicleData.GetMaxWarPoints() or 138
	local maxSvc = HanChronicleData.GetMaxServicePoints and HanChronicleData.GetMaxServicePoints() or 124
	if maxWar <= 0 then maxWar = 138 end
	if maxSvc <= 0 then maxSvc = 124 end
	Controls.WarFill:SetSizeVal(math.floor(BAR_W * math.min(1, war / maxWar)), 5)
	Controls.ServiceFill:SetSizeVal(math.floor(BAR_W * math.min(1, svc / maxSvc)), 5)

	RenderBreakdown()

	Controls.FloorText:SetText(T("TXT_KEY_HAN_CHRON_FLOOR_FMT", Fmt(war), Fmt(svc)))
end

--==========================================================================================================================
-- 页签与两态
--==========================================================================================================================
SetTab = function(tab)
	g_Tab = tab
	Controls.PageDetail:SetHide(tab ~= "DETAIL")
	Controls.PagePolicy:SetHide(tab ~= "POLICY")
	Controls.PageProgress:SetHide(tab ~= "PROGRESS")

	-- 选中态：九宫格显隐（原版 CultureOverview 做法）+ 文字提亮
	local BRIGHT = Vector4(0.96, 0.88, 0.68, 1)
	local DIMC   = Vector4(0.60, 0.58, 0.52, 1)
	for _, t in ipairs({ { "DETAIL", "TabDetail" },
	                     { "POLICY", "TabPolicy" },
	                     { "PROGRESS", "TabProgress" } }) do
		local on = (tab == t[1])
		local hl = Controls[t[2] .. "HL"]
		local lb = Controls[t[2] .. "Label"]
		if hl then hl:SetHide(not on) end
		if lb then lb:SetColor(on and BRIGHT or DIMC, 0) end
	end

	if tab == "DETAIL" then
		RenderDetailPage()
	elseif tab == "POLICY" then
		RenderPolicyPage()
	else
		RenderProgressPage()
	end
end

local function ApplyExpanded()
	-- 收起 = 根容器压到 136，展开区隐藏；展开 = 620
	Controls.Root:SetSizeVal(PANEL_W, g_Expanded and EXPANDED_H or COLLAPSED_H)
	Controls.PanelBg:SetSizeVal(PANEL_W, g_Expanded and EXPANDED_H or COLLAPSED_H)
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
Controls.TabDetail:RegisterCallback(Mouse.eLClick, function() SetTab("DETAIL") end)
Controls.TabPolicy:RegisterCallback(Mouse.eLClick, function() SetTab("POLICY") end)
Controls.TabProgress:RegisterCallback(Mouse.eLClick, function() SetTab("PROGRESS") end)

--====================================================================================================
-- 调试按钮：只在 HanDebug.ENABLE 打开时存在
--   关闭时整组隐藏，并把底部操作条上的位置让给「关闭」按钮（右对齐不突兀）。
--   RegisterCallback 也一并不注册，避免误触时还有残留入口。
--====================================================================================================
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
	HanChronicleData.AddCounter("WAR_CITY", 5, "", true)   -- silent：调试不写正史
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
end   -- if g_DbgOn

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

-- 纵向自适应：只做一次，改的是静态布局，与展开/收起状态无关。
pcall(function() ApplyExtraHeight(ComputeExtraHeight()) end)

ContextPtr:SetHide(true)
print("[Han] Chronicle panel loaded (two-state)")
