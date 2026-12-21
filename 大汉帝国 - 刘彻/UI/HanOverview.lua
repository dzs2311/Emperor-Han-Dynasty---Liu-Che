--==========================================================================================================================
-- 大汉总览
--   五个页签：爵位 / 功勋 / 宝物 / 都护 / 侯国
--   由 HUD 下方五段分别以 LuaEvents.HanOverview_Open("RANK"|"MERIT"|"TREASURE"|"DUHU"|"HOU") 打开
--   只读总览；点行下钻到原有对象级界面（HanMeritCard / HanDuhuPanel / HanHouRoster）
--==========================================================================================================================
include("FLuaVector")
include("InstanceManager")
include("HanChronicleData")
include("HanRelics")
include("HanEventsData")
include("HanMeritData")
include("HanHou")
include("HanCivGate")
include("HanChroniclePolicies")
include("HanDuhuData")

local g_Tab = "RANK"
local g_Open = false
local g_FirstShown = false
-- 名录行由 InstanceManager 复用：按钮只注册一次，当前单位 ID 存在实例表里动态读取。
local g_RankRowUid = {}
local g_RankWired = {}

local g_RankIM = nil
local g_HouRankIM = nil
local g_RankWuIM = nil
local g_MeritIM = nil
local g_SvcIM = nil
local g_RelicIM = nil
local g_RelicIM2 = nil
local g_SetIM = nil
local g_DuhuIM = nil
local g_SeatIM = nil
local g_SeatIM2 = nil
local g_HouIM = nil

local TABS = { "RANK", "MERIT", "TREASURE", "DUHU", "HOU", "SCROLL" }
-- 页签控件名后缀（TabRank / TabMerit / ...），与上面的大写键区分开
local TAB_CTRL = {
	RANK = "Rank", MERIT = "Merit", TREASURE = "Treasure",
	DUHU = "Duhu", HOU = "Hou", SCROLL = "Scroll",
}

local function T(k, ...)
	if Locale and Locale.ConvertTextKey then
		return Locale.ConvertTextKey(k, ...)
	end
	return k
end

local function Fmt(n)
	if n == math.floor(n) then return string.format("%d", n) end
	return string.format("%.1f", n)
end

-- 纪年名（总览多个页面都要用）
local function TierName(tier)
	return tier and tier.nameKey and T(tier.nameKey) or ""
end

local function Player()
	return Players[Game.GetActivePlayer()]
end

--==========================================================================================================================
-- 爵位：受爵单位名录
--==========================================================================================================================
local function UnitKind(u)
	-- pcall 只返回 (成功, 结果)，不能按三个值接收
	local ok, desc = pcall(function()
		local info = GameInfo.UnitCombatInfos[u:GetUnitCombatType()]
		return info and info.Description or nil
	end)
	if ok and desc then return T(desc) end
	return ""
end

-- 所在地：站在城里就显示城名，否则「野外」。
--   「标记」列有侯位/军卫时优先显示那两种，都没有才显示所在地。
local function UnitLoc(u)
	local ok, cityName = pcall(function()
		local plot = u:GetPlot()
		if not plot then return nil end
		local c = plot:GetPlotCity()
		if not c then return nil end
		return Locale.ConvertTextKey(c:GetName())
	end)
	if ok and cityName and cityName ~= "" then return cityName end
	return T("TXT_KEY_HAN_OVW_TAG_FIELD")
end

local function CollectRankedUnits()
	local p = Player()
	local out = {}
	if not p then return out end
	pcall(function()
		for u in p:Units() do
			if not u:IsDead() then
				local d = HanMeritData.Get(u)
				local mil = (d and d.MIL) or 0
				local wu = (d and d.WU) or 0
				if mil > 0 or wu > 0 then
					out[#out + 1] = {
						unit = u,
						uid = u:GetID(),
						mil = mil,
						wu = wu,
						kind = UnitKind(u),
						loc = UnitLoc(u),
						hou = (HanHou.SlotOfUnit and HanHou.SlotOfUnit(u:GetID()) or 0) > 0,
					}
				end
			end
		end
	end)
	-- 军功爵高→低；同爵按战功 DESC
	table.sort(out, function(a, b)
		if a.mil ~= b.mil then return a.mil > b.mil end
		return a.wu > b.wu
	end)
	return out
end

--==================== 爵位页三段布局 ====================
--   一、列侯（有侯位的单位）—— 没有就整块隐藏，下面两块自动上移
--   二、军功爵   三、武功爵
local RANK_HDR_X = { 40, 256, 358, 484, 630 }
local RANK_ROW_H = 30   -- 行模板 OvRankRow 高 28 + 行线

local function PlaceRankBlock(titleID, hdrIDs, scrollID, stackID, top, scrollH)
	local t = Controls[titleID]
	if t then t:SetOffsetVal(40, top) end
	for i, id in ipairs(hdrIDs) do
		local c = Controls[id]
		if c then c:SetOffsetVal(RANK_HDR_X[i], top + 22) end
	end
	local sc = Controls[scrollID]
	if sc then
		sc:SetOffsetVal(36, top + 42)
		sc:SetSizeVal(928, scrollH)
	end
	local st = Controls[stackID]
	if st then st:SetSizeVal(909, scrollH) end
end

local function HideRankBlock(titleID, hdrIDs, scrollID)
	local t = Controls[titleID]
	if t then t:SetHide(true) end
	for _, id in ipairs(hdrIDs) do
		local c = Controls[id]
		if c then c:SetHide(true) end
	end
	local sc = Controls[scrollID]
	if sc then sc:SetHide(true) end
end

local function ShowRankBlock(titleID, hdrIDs, scrollID)
	local t = Controls[titleID]
	if t then t:SetHide(false) end
	for _, id in ipairs(hdrIDs) do
		local c = Controls[id]
		if c then c:SetHide(false) end
	end
	local sc = Controls[scrollID]
	if sc then sc:SetHide(false) end
end

local function LayoutRankSections(houN)
	local houHdr = { "RankHouH1", "RankHouH2", "RankHouH3", "RankHouH4", "RankHouH5" }
	local milHdr = { "MilH1", "MilH2", "MilH3", "MilH4", "MilH5" }
	local wuHdr  = { "WuH1",  "WuH2",  "WuH3",  "WuH4" }
	-- 列侯区块统一用 RankHou* 前缀，避免与「侯国页」的同名控件（HouStack/HouTitle）撞车
	local milTop, milH, wuTop

	if houN > 0 then
		local vis = math.min(houN, 3)
		local houScrollH = vis * RANK_ROW_H + 4
		ShowRankBlock("RankHouTitle", houHdr, "RankHouScroll")
		PlaceRankBlock("RankHouTitle", houHdr, "RankHouScroll", "RankHouStack", 110, houScrollH)
		milTop = 110 + 42 + houScrollH + 10
		milH = 150
	else
		HideRankBlock("RankHouTitle", houHdr, "RankHouScroll")
		milTop = 110
		milH = 224
	end

	PlaceRankBlock("RankMilTitle", milHdr, "RankMilScroll", "RankMilStack", milTop, milH)
	wuTop = milTop + 42 + milH + 10
	local wuH = (houN > 0) and 150 or 218
	PlaceRankBlock("RankWuTitle", wuHdr, "RankWuScroll", "RankWuStack", wuTop, wuH)
end

local function RenderRankPage()
	local list = CollectRankedUnits()
	local milN, wuN = 0, 0
	for _, it in ipairs(list) do
		if it.mil > 0 and not it.hou then milN = milN + 1 end
		if it.wu > 0 then wuN = wuN + 1 end
	end
	local houList = {}
	for _, it in ipairs(list) do
		if it.hou then houList[#houList + 1] = it end
	end
	LayoutRankSections(#houList)
	local used = HanHou.UsedCount and HanHou.UsedCount() or 0
	local houCap = HanHou.GetUnlockedMax and HanHou.GetUnlockedMax() or 7
	Controls.RankCount:SetText(T("TXT_KEY_HAN_OVW_RANK_SUM", #list, milN, wuN))
	Controls.RankGuards:SetText(T("TXT_KEY_HAN_OVW_GUARD_SUM",
		HanMeritData.GetWeiUsed and HanMeritData.GetWeiUsed() or 0,
		HanMeritData.GetWeiMax and HanMeritData.GetWeiMax() or 0, used, houCap))

	if not g_RankIM then
		g_RankIM = InstanceManager:new("OvRankRow", "RankRoot", Controls.RankMilStack)
	end
	g_RankIM:ResetInstances()

	-- 爵位图标：字体图标 ICON_PROMOTION_HAN_MERIT_01..23
	--   军功爵 1-12 → 01-12；武功爵 1-11 → 13-23
	--   字体图标不依赖图集档位，不会像 Image + IconHookup 那样被裁成色块。
	local function RankIcon(ctl, route, lv)
		if ctl == nil then return end
		lv = tonumber(lv) or 0
		if lv <= 0 then ctl:SetText("") return end
		local n = (route == "MIL") and lv or (12 + lv)
		if n < 1 or n > 23 then ctl:SetText("") return end
		pcall(function()
			ctl:SetText("[ICON_PROMOTION_HAN_MERIT_" .. string.format("%02d", n) .. "]")
		end)
	end

	-- 列侯组（只有存在侯位时才显示）
	if not g_HouRankIM then
		g_HouRankIM = InstanceManager:new("OvRankRow", "RankRoot", Controls.RankHouStack)
	end
	g_HouRankIM:ResetInstances()
	for _, it in ipairs(houList) do
		local row = g_HouRankIM:GetInstance()
		RankIcon(row.RankIconTxt, "MIL", it.mil)
		row.RankName:SetText(it.unit:GetName())
		row.RankKind:SetText(it.kind)
		-- 图标只在行首（RankIconTxt），当前爵位列保持纯文字，避免一行两个图标
		row.RankTitle:SetText(HanMeritData.MilName(it.mil) .. " " .. it.mil)
		-- 与军功栏同样的五列：封域列放所在地，标记列放「已封」
		row.RankProg:SetText(it.loc or "")
		row.RankTag:SetText(T("TXT_KEY_HAN_OVW_TAG_SEALED"))
		local uid = it.uid
		g_RankRowUid[row] = uid
		if not g_RankWired[row] then
			g_RankWired[row] = true
			row.RankBtn:RegisterCallback(Mouse.eLClick, function()
				local id = g_RankRowUid[row]
				if id ~= nil then LuaEvents.HanMerit_Open(id) end
			end)
		end
	end
	Controls.RankHouStack:CalculateSize()
	Controls.RankHouStack:ReprocessAnchoring()
	Controls.RankHouScroll:CalculateInternalSize()

	-- 军功爵组
	for _, it in ipairs(list) do
		if it.mil > 0 and not it.hou then
			local row = g_RankIM:GetInstance()
			RankIcon(row.RankIconTxt, "MIL", it.mil)
			row.RankName:SetText(it.unit:GetName())
			row.RankKind:SetText(it.kind)
			row.RankTitle:SetText(HanMeritData.MilName(it.mil) .. " " .. it.mil)
			row.RankProg:SetText(string.format("%d / %d", it.mil, HanMeritData.MIL_MAX))
			-- 三态：有侯位 → 列侯；武功爵满级(11) → 军卫；其余 → 所在地
			--   原来只有「侯 / 军卫」两支且都含「军卫」，
			--   于是整列全显示军卫（而军卫其实只指武功爵 11 级）。
			local tag
			if it.hou then
				tag = T("TXT_KEY_HAN_OVW_TAG_HOU")
			elseif it.wu >= 11 then
				tag = T("TXT_KEY_HAN_OVW_TAG_WEI")
			else
				tag = it.loc or T("TXT_KEY_HAN_OVW_TAG_FIELD")
			end
			row.RankTag:SetText(tag)
			local uid = it.uid
			g_RankRowUid[row] = uid
			if not g_RankWired[row] then
				g_RankWired[row] = true
				row.RankBtn:RegisterCallback(Mouse.eLClick, function()
					local id = g_RankRowUid[row]
					if id ~= nil then LuaEvents.HanMerit_Open(id) end
				end)
			end
		end
	end
	Controls.RankMilStack:CalculateSize()
	Controls.RankMilStack:ReprocessAnchoring()
	Controls.RankMilScroll:CalculateInternalSize()

	-- 武功爵组（另挂到 WuStack，需要独立 InstanceManager）
	if not g_RankWuIM then
		g_RankWuIM = InstanceManager:new("OvRankRow", "RankRoot", Controls.RankWuStack)
	end
	g_RankWuIM:ResetInstances()
	for _, it in ipairs(list) do
		if it.wu > 0 then
			local row = g_RankWuIM:GetInstance()
			RankIcon(row.RankIconTxt, "WU", it.wu)
			row.RankName:SetText(it.unit:GetName())
			row.RankKind:SetText(it.kind)
			row.RankTitle:SetText(HanMeritData.WuName(it.wu) .. " " .. it.wu)
			row.RankProg:SetText(T("TXT_KEY_HAN_OVW_WU_FROZEN"))
			row.RankTag:SetText(T("TXT_KEY_HAN_OVW_TAG_WU"))
			local uid = it.uid
			g_RankRowUid[row] = uid
			if not g_RankWired[row] then
				g_RankWired[row] = true
				row.RankBtn:RegisterCallback(Mouse.eLClick, function()
					local id = g_RankRowUid[row]
					if id ~= nil then LuaEvents.HanMerit_Open(id) end
				end)
			end
		end
	end
	Controls.RankWuStack:CalculateSize()
	Controls.RankWuStack:ReprocessAnchoring()
	Controls.RankWuScroll:CalculateInternalSize()
end

--==========================================================================================================================
-- 功勋：次数 + 量词 + 贡献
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
-- 每项专属量词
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

local function FillMeritStack(stack, im, list, names)
	if not im then
		im = InstanceManager:new("OvMeritRow", "MeritRoot", stack)
	end
	im:ResetInstances()
	for _, it in ipairs(list or {}) do
		local row = im:GetInstance()
		row.MeritName:SetText(T(names[it.key] or it.key))
		row.MeritCountTxt:SetText(T("TXT_KEY_HAN_OVW_COUNT_FMT",
			Fmt(it.count), T(UNIT_OF[it.key] or "TXT_KEY_HAN_OVW_U_CI")))
		row.MeritValue:SetText("+" .. Fmt(it.points))
		local dim = (it.count <= 0)
		row.MeritName:SetColor(dim and Vector4(0.42, 0.40, 0.33, 1)
			or Vector4(0.70, 0.68, 0.58, 1), 0)
	end
	stack:CalculateSize()
	stack:ReprocessAnchoring()
	return im
end

local function RenderMeritPage()
	local war = HanChronicleData.GetWarPoints()
	local svc = HanChronicleData.GetServicePoints()
	Controls.MeritCount:SetText(T("TXT_KEY_HAN_OVW_MERIT_SUM", Fmt(war + svc)))
	local nxt = HanChronicleData.GetNextChronicleTier()
	Controls.MeritEra:SetText(nxt
		and T("TXT_KEY_HAN_OVW_ERA_FMT", HanChronicleData.GetChronicleTierIndex() + 1,
			Fmt(math.max(0, nxt.threshold - (war + svc))))
		or T("TXT_KEY_HAN_OVW_ERA_LAST"))

	g_MeritIM = FillMeritStack(Controls.WarStack, g_MeritIM,
		HanChronicleData.GetWarBreakdown(), WAR_NAMES)
	g_SvcIM = FillMeritStack(Controls.SvcStack, g_SvcIM,
		HanChronicleData.GetServiceBreakdown(), SVC_NAMES)

	Controls.WarSum:SetText(T("TXT_KEY_HAN_OVW_SUM_FMT",
		T("TXT_KEY_HAN_OVW_WAR"), Fmt(war)))
	Controls.SvcSum:SetText(T("TXT_KEY_HAN_OVW_SUM_FMT",
		T("TXT_KEY_HAN_OVW_SERVICE"), Fmt(svc)))
end

--==========================================================================================================================
-- 宝物：秘府十件 + 套装
--==========================================================================================================================
local RELIC_KEYS = {
	"TXT_KEY_HAN_OVW_RELIC_1", "TXT_KEY_HAN_OVW_RELIC_2", "TXT_KEY_HAN_OVW_RELIC_3",
	"TXT_KEY_HAN_OVW_RELIC_4", "TXT_KEY_HAN_OVW_RELIC_5", "TXT_KEY_HAN_OVW_RELIC_6",
	"TXT_KEY_HAN_OVW_RELIC_7", "TXT_KEY_HAN_OVW_RELIC_8", "TXT_KEY_HAN_OVW_RELIC_9",
	"TXT_KEY_HAN_OVW_RELIC_10",
}
-- 套装 = 三馆各自的组合主题（与 HanRelics.THEMES 一一对应）。
-- 旧版这里是「3件 / 6件 / 10件」的件数门槛，但那些加成从来没实现过，
-- 界面等于在承诺不存在的东西；现在直接读 THEMES，与实际加成一致。
local SET_ITEMS = {}
pcall(function()
	for _, th in ipairs(HanRelics.THEMES or {}) do
		SET_ITEMS[#SET_ITEMS + 1] = {
			ids = th.ids, culture = th.culture, house = th.house,
			nameKey = th.name or th.key,   -- 短名，避免长描述把标签撑爆
			fullKey = th.key,
			faith = th.faith, science = th.science, gold = th.gold,
			goldenAge = th.goldenAge, happiness = th.happiness,
			greatPersonRate = th.greatPersonRate,
		}
	end
end)

local YIELD_FIELDS = {
	{ field = "culture",         full = "TXT_KEY_HAN_OVW_YIELD_CULTURE",        short = "TXT_KEY_HAN_OVW_YIELD_SHORT_CULTURE" },
	{ field = "faith",           full = "TXT_KEY_HAN_OVW_YIELD_FAITH",          short = "TXT_KEY_HAN_OVW_YIELD_SHORT_FAITH" },
	{ field = "science",         full = "TXT_KEY_HAN_OVW_YIELD_SCIENCE",        short = "TXT_KEY_HAN_OVW_YIELD_SHORT_SCIENCE" },
	{ field = "gold",            full = "TXT_KEY_HAN_OVW_YIELD_GOLD",           short = "TXT_KEY_HAN_OVW_YIELD_SHORT_GOLD" },
	{ field = "goldenAge",       full = "TXT_KEY_HAN_OVW_YIELD_GOLDEN_AGE",     short = "TXT_KEY_HAN_OVW_YIELD_SHORT_GOLDEN_AGE" },
	{ field = "happiness",       full = "TXT_KEY_HAN_OVW_YIELD_HAPPINESS",      short = "TXT_KEY_HAN_OVW_YIELD_SHORT_HAPPINESS" },
	{ field = "greatPersonRate", full = "TXT_KEY_HAN_OVW_YIELD_GREAT_PERSON",   short = "TXT_KEY_HAN_OVW_YIELD_SHORT_GREAT_PERSON" },
}

local function ThemeRewardText(s, useShort)
	local parts = {}
	for _, y in ipairs(YIELD_FIELDS) do
		local v = s[y.field]
		if v and v ~= 0 then
			parts[#parts + 1] = T(useShort and y.short or y.full, v)
		end
	end
	return table.concat(parts, " ")
end

local HOUSE_TEXT_KEY = {
	A = "TXT_KEY_BUILDING_HAN_MIFU",
	B = "TXT_KEY_BUILDING_HAN_QILIN",
	C = "TXT_KEY_BUILDING_HAN_SHANGFANG",
}

local RefreshRelicTheme   -- 前向声明：函数体在本函数之后
local RelicClicked         -- 同上：宝物格点击

local function RenderTreasurePage()
	local got = 0
	pcall(function() got = HanChroniclePolicies.GetTreasureCount() end)
	Controls.TreasureCount:SetText(T("TXT_KEY_HAN_OVW_TREASURE_SUM", got))
	pcall(function()
		local c = HanRelics.COMPLETE or {}
		Controls.TreasureCount:SetToolTipString(T("TXT_KEY_HAN_OVW_TREASURE_COMPLETE_TIP",
			c.buildingCulture or 0, c.buildingScience or 0,
			c.happiness or 0, c.greatPersonRate or 0, c.buildingTourism or 0))
	end)

	-- 按 HanRelics 的真实拥有列表渲染，而不是「前 N 格点亮」。
	-- 宝物可以任意顺序获得（不同事件给不同件），只看数量会显示错格子。
	local owned = {}
	pcall(function()
		for _, it in ipairs(HanRelics.List()) do
			owned[it.id] = it
		end
	end)

	if not g_RelicIM then
		g_RelicIM = InstanceManager:new("OvRelicCell", "RelicRoot", Controls.RelicStackA)
	end
	if not g_RelicIM2 then
		g_RelicIM2 = InstanceManager:new("OvRelicCell", "RelicRoot", Controls.RelicStackB)
	end
	g_RelicIM:ResetInstances()
	g_RelicIM2:ResetInstances()

	-- 5 列 × 2 行：前 5 个进 A 行，后 5 个进 B 行
	for i = 1, 10 do
		local im = (i <= 5) and g_RelicIM or g_RelicIM2
		local row = im:GetInstance()

		local def = HanRelics.DEFS[i]
		local it = def and owned[def.id]
		local has = (it ~= nil and it.got == true)

		-- def.n 是宝物编号（1..10），名称/字形/来源表都按它索引。
		-- **不能**用循环变量 i：DEFS 已按「馆」重排，i 与编号不再对应
		-- （DEFS[5] 是 T06 铜虎符，而 RELIC_KEYS[5] 是苏武持节）。
		local num = def and def.n or i

		-- 有图就用图；没图才退回单字字形。
		-- 格子里只能用**小图**且只能 SetTexture（不改尺寸）。
		local artFile = nil
		if has and def then artFile = def.icon or def.art end
		if artFile then
			local okArt = pcall(function()
				-- 尺寸每次复位并重新锚定：InstanceManager 复用实例，
				-- 历史遗留尺寸会让图缩成一条。
				row.RelicIcon:SetSizeVal(170, 120)
				row.RelicIcon:SetTexture(artFile)
				row.RelicIcon:SetHide(false)
				row.RelicIcon:ReprocessAnchoring()
			end)
			if not okArt then
				row.RelicIcon:SetHide(true)
			end
		else
			row.RelicIcon:SetHide(true)
		end
		-- 未获得：图上盖一层暗罩，只露「？」与「未得」
		pcall(function()
			row.RelicIconEmpty:SetSizeVal(170, 120)
			row.RelicIconEmpty:SetHide(has)
		end)
		-- 有插画就把单字藏起来：字压在图上会糊，插画本身已经说明器物
		pcall(function()
			if artFile then
				row.RelicGlyph:SetText("")
				row.RelicGlyph:SetHide(true)
			else
				row.RelicGlyph:SetText("？")
				row.RelicGlyph:SetHide(false)
			end
		end)

		-- 已获得的格子可点击，弹原版杰作窗看大图
		-- 点击层用 RelicBg（Box）：Container 收不到鼠标事件
		local rid = def and def.id
		pcall(function()
			row.RelicBg:SetConsumeMouse(has and 1 or 0)
			row.RelicBg:ClearCallback(Mouse.eLClick)
			if has and rid then
				row.RelicBg:RegisterCallback(Mouse.eLClick, function()
					RelicClicked(rid)
				end)
			end
		end)
		row.RelicName:SetText(has and T(RELIC_KEYS[num]) or T("TXT_KEY_HAN_OVW_RELIC_NONE"))

		-- 来源：显示该宝物出自哪条事件的诗名，未得则留占位
		local srcText = "—"
		if has and def and def.src then
			local ok, evName = pcall(function()
				local ev = HanEventsData.Get(def.src)
				if ev then
					-- 前缀拆开写：静态检查会把整串字面量当成一个键名去查
					local pre = "TXT_KEY_" .. "HAN_EVT_"
					return T(pre .. ev.id .. "_POEMNAME")
				end
				return nil
			end)
			if ok and evName and evName ~= "" then srcText = evName end
		end
		row.RelicSrc:SetText(srcText)

		row.RelicGlyph:SetColor(has and Vector4(0.85, 0.74, 0.47, 1)
			or Vector4(0.25, 0.26, 0.22, 1), 0)
		row.RelicName:SetColor(has and Vector4(0.85, 0.78, 0.58, 1)
			or Vector4(0.42, 0.41, 0.34, 1), 0)
	end
	Controls.RelicStackA:CalculateSize()
	Controls.RelicStackA:ReprocessAnchoring()
	Controls.RelicStackB:CalculateSize()
	Controls.RelicStackB:ReprocessAnchoring()

	if not g_SetIM then
		g_SetIM = InstanceManager:new("OvSetItem", "SetRoot", Controls.SetStack)
	end
	g_SetIM:ResetInstances()
	for _, s in ipairs(SET_ITEMS) do
		local row = g_SetIM:GetInstance()

		-- 按组合统计：该主题需要的几件里，现在已有几件
		local need = #s.ids
		local have = 0
		for _, rid in ipairs(s.ids) do
			if HanRelics.Has and HanRelics.Has(rid) then have = have + 1 end
		end
		local done = (have >= need)

		local hk = HOUSE_TEXT_KEY[s.house]
		local houseName = hk and T(hk) or ""
		row.SetName:SetText(houseName .. " · " .. T(s.nameKey))
		row.SetDesc:SetText(done
			and T("TXT_KEY_HAN_OVW_THEME_FULL_FMT", ThemeRewardText(s, true))
			or T("TXT_KEY_HAN_OVW_THEME_NEED_FMT", have, need, need - have))
		pcall(function()
			row.SetDesc:SetToolTipString(T(s.fullKey or s.nameKey))
		end)
		row.SetName:SetColor(done and Vector4(0.62, 0.80, 0.48, 1)
			or Vector4(0.65, 0.62, 0.50, 1), 0)
		row.SetDesc:SetColor(done and Vector4(0.62, 0.80, 0.48, 1)
			or Vector4(0.55, 0.53, 0.44, 1), 0)
	end
	Controls.SetStack:CalculateSize()
	Controls.SetStack:ReprocessAnchoring()
	pcall(RefreshRelicTheme)
end

--==========================================================================================================================
-- 宝物页：主题进度 + 整理秘府
--==========================================================================================================================
function RefreshRelicTheme()
	if not Controls.RelicTheme then return end
	local ok = pcall(function()
		local act = HanRelics.ActiveThemes()
		if #act == 0 then
			Controls.RelicTheme:SetText("")
			return
		end
		local t = {}
		for _, th in ipairs(act) do
			t[#t + 1] = Locale.ConvertTextKey(th.key)
		end
		Controls.RelicTheme:SetText(table.concat(t, "　　"))
	end)
	if not ok then Controls.RelicTheme:SetText("") end
end

-- 点击某件宝物 → 弹原版杰作窗（HanRelicPopup）
function RelicClicked(relicId)
	if not relicId or not HanRelics then return end
	-- 弹窗按 (relicId, gwIdx) 渲染；按编号入口会自己查实例索引
	pcall(function() LuaEvents.HanRelics_ShowByRelicId(relicId) end)
end

local function OnRelicTidy()
	local moved, ok = 0, false
	pcall(function() moved, ok = HanRelics.Tidy() end)
	if not Controls.RelicTidyMsg then return end
	if not ok then
		Controls.RelicTidyMsg:SetText("")
		return
	end
	if moved > 0 then
		Controls.RelicTidyMsg:SetText(
			Locale.ConvertTextKey("TXT_KEY_HAN_OVW_RELIC_TIDY_OK", moved))
	else
		Controls.RelicTidyMsg:SetText(
			Locale.ConvertTextKey("TXT_KEY_HAN_OVW_RELIC_TIDY_NONE"))
	end
	pcall(RenderTreasurePage)
end

if Controls.RelicTidy then
	Controls.RelicTidy:RegisterCallback(Mouse.eLClick, OnRelicTidy)
	Controls.RelicTidyLabel:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_OVW_RELIC_TIDY"))
end

--==========================================================================================================================
-- 都护：拥有都护府的城市 + 城邦关系
--==========================================================================================================================
local function RenderDuhuPage()
	local p = Player()
	local uid = p and p:GetID() or Game.GetActivePlayer()

	-- 都护府 = 已建都护府建筑的城市（与 HUD 计数同一口径）
	local allDuhuCities = HanDuhuData.GetDuhuCities(uid)
	local cities = {}
	do
		local bid = GameInfoTypes.BUILDING_DUHU
		for _, it in ipairs(allDuhuCities) do
			local has = false
			pcall(function() has = bid ~= nil and it.city:IsHasBuilding(bid) end)
			if has then cities[#cities + 1] = it end
		end
	end
	Controls.DuhuCount:SetText(T("TXT_KEY_HAN_OVW_DUHU_SUM", #cities,
		HanDuhuData.GetRange(uid)))

	if not g_DuhuIM then
		g_DuhuIM = InstanceManager:new("OvDuhuRow", "DuhuRoot", Controls.DuhuStack)
	end
	g_DuhuIM:ResetInstances()
	for _, it in ipairs(cities) do
		local row = g_DuhuIM:GetInstance()
		local c = it.city
		row.DuhuCity:SetText(c:GetName())
		-- 辖区显示真实的城邦数与最近距离
		local nearest = it.states[1]
		row.DuhuRegion:SetText(T("TXT_KEY_HAN_OVW_DUHU_SCOPE",
			it.count, nearest and nearest.dist or 0))
		local allies = 0
		for _, s in ipairs(it.states) do
			if s.ally then allies = allies + 1 end
		end
		row.DuhuGuard:SetText(T("TXT_KEY_HAN_OVW_DUHU_ALLY", allies))
		row.DuhuLevel:SetText(c:GetPopulation() .. " " .. T("TXT_KEY_HAN_OVW_U_POP"))
	end
	Controls.DuhuStack:CalculateSize()
	Controls.DuhuStack:ReprocessAnchoring()
	-- 都护府列表放进 ScrollPanel（可达 17+ 座，一页放不下）
	Controls.DuhuClip:CalculateInternalSize()
	Controls.DuhuClip:SetScrollValue(0)

	local stats = HanDuhuData.GetRelationStats(uid)
	Controls.RelAlly:SetText(T("TXT_KEY_HAN_OVW_REL_ALLY", stats.ally))
	Controls.RelFriend:SetText(T("TXT_KEY_HAN_OVW_REL_FRIEND", stats.friend))
	Controls.RelNeutral:SetText(T("TXT_KEY_HAN_OVW_REL_NEUTRAL", stats.neutral))
	Controls.RelHostile:SetText(T("TXT_KEY_HAN_OVW_REL_HOSTILE", stats.hostile))
end

--==========================================================================================================================
-- 侯国：七侯位 + 列侯
--==========================================================================================================================
local function RenderHouPage()
	local slots = {}
	pcall(function() slots = HanHou.Slots() or {} end)
	local cap = HanHou.GetUnlockedMax and HanHou.GetUnlockedMax() or 1
	local used = HanHou.UsedCount and HanHou.UsedCount() or 0
	Controls.HouCount:SetText(T("TXT_KEY_HAN_OVW_HOU_SUM", used, cap,
		HanHou.GetMax and HanHou.GetMax() or 7))

	if not g_SeatIM then
		g_SeatIM = InstanceManager:new("OvSeatCell", "SeatRoot", Controls.SeatStackA)
	end
	if not g_SeatIM2 then
		g_SeatIM2 = InstanceManager:new("OvSeatCell", "SeatRoot", Controls.SeatStackB)
	end
	g_SeatIM:ResetInstances()
	g_SeatIM2:ResetInstances()

	-- 只排「已解锁」的侯位（每行 4 个）；未解锁的收成一行提示
	local unlockedSlots = math.max(0, math.min(7, cap))
	for n = 1, unlockedSlots do
		local im = (n <= 4) and g_SeatIM or g_SeatIM2
		local row = im:GetInstance()
		local rec = slots[n]

		row.SeatIdx:SetText(n == 1 and T("TXT_KEY_HAN_OVW_SEAT_JINJUN", n)
			or T("TXT_KEY_HAN_OVW_SEAT_IDX", n))
		if rec then
			-- 侯国名取县名（长平）；封号（长平侯）另列，避免把封号当国名
			local land = HanHou.CountyNameOf(rec)
			local jun = HanHou.JunNameOf and HanHou.JunNameOf(rec) or ""
			local title = HanHou.TitleOf(rec, n)
			row.SeatTitle:SetText((land and land ~= "") and land or title)
			row.SeatLoc:SetText(title .. (jun ~= "" and (" · " .. jun) or ""))
			row.SeatState:SetText(T("TXT_KEY_HAN_OVW_SEAT_USED"))
			row.SeatTitle:SetColor(Vector4(0.85, 0.74, 0.47, 1), 0)
			row.SeatState:SetColor(Vector4(0.85, 0.74, 0.47, 1), 0)
		else
			row.SeatTitle:SetText(T("TXT_KEY_HAN_OVW_SEAT_EMPTY"))
			row.SeatLoc:SetText("—")
			row.SeatState:SetText(T("TXT_KEY_HAN_OVW_SEAT_OPEN"))
			row.SeatTitle:SetColor(Vector4(0.72, 0.70, 0.58, 1), 0)
			row.SeatState:SetColor(Vector4(0.62, 0.60, 0.50, 1), 0)
		end
	end
	Controls.SeatStackA:CalculateSize()
	Controls.SeatStackA:ReprocessAnchoring()
	Controls.SeatStackB:CalculateSize()
	Controls.SeatStackB:ReprocessAnchoring()

	-- 未解锁提示
	local lockedN = 7 - unlockedSlots
	if lockedN > 0 then
		local nxt = HanChronicleData.GetNextChronicleTier()
		Controls.SeatLocked:SetText(T("TXT_KEY_HAN_OVW_SEAT_LOCKED_N", lockedN,
			nxt and TierName(nxt) or ""))
		Controls.SeatLocked:SetHide(false)
	else
		Controls.SeatLocked:SetHide(true)
	end

	if not g_HouIM then
		g_HouIM = InstanceManager:new("OvHouRow", "HouRoot", Controls.HouStack)
	end
	g_HouIM:ResetInstances()
	for slot = 1, 7 do
		local rec = slots[slot]
		if rec then
			local row = g_HouIM:GetInstance()
			local founder = HanHou.FounderNameOf and HanHou.FounderNameOf(rec) or ""
			row.HouUnit:SetText(founder ~= "" and founder or "—")
			row.HouTitle:SetText(HanHou.TitleOf(rec, slot))
			local land = HanHou.CountyNameOf(rec)
			local jun = HanHou.JunNameOf and HanHou.JunNameOf(rec) or ""
			row.HouLand:SetText((jun ~= "" and (jun .. " · ") or "") .. (land or ""))
			row.HouState:SetText(T("TXT_KEY_HAN_OVW_HOU_ACTIVE"))
		end
	end
	Controls.HouStack:CalculateSize()
	Controls.HouStack:ReprocessAnchoring()
end

--==========================================================================================================================

--======================================================================================================
-- 页六：纪事长卷
--   依据 .tmp/overview_work/scroll_draft.html：
--     11 段纪年 × 事件卡（440×176，一行两张）＋ 段末功勋条与来源卡
--     未发生：整卡压暗，只显示触发条件，不显示功勋值
--======================================================================================================
local SCROLL_ERA_COUNT = 11

-- 功勋计数器的显示名（与进度页同源）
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
	-- 爵位晋升（M 类型记录，e.a 传的是 MIL / WU，不是计数器 key）
	MIL         = "TXT_KEY_HAN_CHRON_SRC_LEVEL",
	WU          = "TXT_KEY_HAN_CHRON_SRC_WU",
}

-- 功勋来源插图（10 个计数器各一张，场景风）
local MERIT_ART = {
	WAR_HOU = "Han_Mer_WAR_HOU.dds", WAR_CITY = "Han_Mer_WAR_CITY.dds",
	WAR_ELITE = "Han_Mer_WAR_ELITE.dds", WAR_LEVEL = "Han_Mer_WAR_LEVEL.dds",
	SVC_WONDER = "Han_Mer_SVC_WONDER.dds", SVC_NWONDER = "Han_Mer_SVC_NWONDER.dds",
	SVC_ALLY = "Han_Mer_SVC_ALLY.dds", SVC_GP = "Han_Mer_SVC_GP.dds",
	SVC_CITY = "Han_Mer_SVC_CITY.dds", SVC_EVENT = "Han_Mer_SVC_EVENT.dds",
	-- 爵位晋升复用「单位升爵」来源图
	MIL = "Han_Mer_WAR_LEVEL.dds", WU = "Han_Mer_WAR_LEVEL.dds",
}

-- 功勋卡副行的来源前缀（词语，不是单字）
--   zh_CN 给两字词；en_US 文本留空 → 英文环境自动省略，避免用汉字做速记。
local MERIT_GLYPH_KEY = {
	WAR_HOU = "TXT_KEY_HAN_SCROLL_GLYPH_WAR_HOU",
	WAR_CITY = "TXT_KEY_HAN_SCROLL_GLYPH_WAR_CITY",
	WAR_ELITE = "TXT_KEY_HAN_SCROLL_GLYPH_WAR_ELITE",
	WAR_LEVEL = "TXT_KEY_HAN_SCROLL_GLYPH_WAR_LEVEL",
	SVC_WONDER = "TXT_KEY_HAN_SCROLL_GLYPH_SVC_WONDER",
	SVC_NWONDER = "TXT_KEY_HAN_SCROLL_GLYPH_SVC_NWONDER",
	SVC_ALLY = "TXT_KEY_HAN_SCROLL_GLYPH_SVC_ALLY",
	SVC_GP = "TXT_KEY_HAN_SCROLL_GLYPH_SVC_GP",
	SVC_CITY = "TXT_KEY_HAN_SCROLL_GLYPH_SVC_CITY",
	SVC_EVENT = "TXT_KEY_HAN_SCROLL_GLYPH_SVC_EVENT",
	MIL = "TXT_KEY_HAN_SCROLL_GLYPH_MIL",
	WU = "TXT_KEY_HAN_SCROLL_GLYPH_WU",
}

local function GlyphOf(a)
	local k = a and MERIT_GLYPH_KEY[a]
	if not k then return "" end
	local ok, v = pcall(T, k)
	if not ok or type(v) ~= "string" or v == "" or v == k then return "" end
	return v
end

-- 事件文本键前缀（分段拼出，避免离线检查器把完整前缀当成未定义的键）
local EVT_NS = "TXT_KEY" .. "_HAN_EVT_"
local function EvtKey(id, suffix) return EVT_NS .. id .. "_" .. suffix end

local g_ScrollEraIM, g_ScrollRowIM, g_ScrollMeritIM

-- 年表流水按「事件 id」「纪年」两个维度索引
local function ScrollLogIndex()
	local byId, byEra = {}, {}
	local ok, log = pcall(function() return HanChronicleData.GetLog() end)
	if not ok or type(log) ~= "table" then return byId, byEra end
	for _, e in ipairs(log) do
		if e.kind == "E" then byId[e.a] = e end
		local tier = e.tier or 0
		byEra[tier] = byEra[tier] or {}
		table.insert(byEra[tier], e)
	end
	return byId, byEra
end

local function ScrollFillCard(sfx, opt)
	local r = opt.row
	local art  = r["ScArt" .. sfx]
	local dim  = r["ScDim" .. sfx]
	local veil = r["ScVeil" .. sfx]
	local pts  = r["ScPts" .. sfx]
	local st   = r["ScSt" .. sfx]
	local name = r["ScName" .. sfx]
	local poem = r["ScPoem" .. sfx]
	local cond = r["ScCond" .. sfx]
	if not (art and name) then return end

	pcall(function() r["ScSide" .. sfx]:SetHide(not opt.visible) end)
	if not opt.visible then return end

	local hasArt = false
	if opt.texture then
		hasArt = pcall(function()
			art:SetTexture(opt.texture)
			art:SetHide(false)
		end)
	end
	if not hasArt then pcall(function() art:SetHide(true) end) end

	local done = opt.done and true or false
	pcall(function() dim:SetHide(done) end)
	pcall(function() veil:SetHide(not done) end)
	pcall(function() name:SetText(opt.title or "") end)
	pcall(function()
		-- 留档卡的诗行只有 416×30（画卷卡死 176 高，加不了高）：
		--   英文诗 3~4 行会截断，故只留第一句；中文两句在 30px 内放得下，原样显示。
		--   判断用「是否含多字节字符」而不是语言 API：英文全 ASCII，中文必有多字节。
		local s = opt.poem or ""
		--   判据用「有没有汉字」（UTF-8 三字节 E4~E9），不是「有没有多字节」：
		--   英文诗里出现长破折号等符号时仍应截断。
		if s ~= "" and not s:find("[\228-\233]") then
			s = s:gsub("%[NEWLINE%].*$", "")
		end
		poem:SetText(s)
		poem:SetHide(not done)
	end)
	pcall(function()
		cond:SetText(T("TXT_KEY_HAN_SCROLL_COND_FMT", opt.trig or ""))
		cond:SetHide(done)
	end)
	pcall(function()
		if done and (opt.pts or 0) > 0 then
			pts:SetText("+" .. tostring(opt.pts))
			pts:SetHide(false)
		else
			pts:SetHide(true)
		end
	end)
	pcall(function()
		if opt.status and opt.status ~= "" then
			st:SetText(opt.status)
		else
			st:SetText(T(done and "TXT_KEY_HAN_SCROLL_DONE" or "TXT_KEY_HAN_SCROLL_UNDONE"))
		end
	end)
end

local function RenderScrollPage()
	if not Controls.ScrollStack then return end

	if not g_ScrollEraIM then
		g_ScrollEraIM   = InstanceManager:new("ScrollEra",       "ScEraRoot",   Controls.ScrollStack)
	end
	if not g_ScrollRowIM then
		g_ScrollRowIM   = InstanceManager:new("ScrollCardRow",   "ScRowRoot",   Controls.ScrollStack)
	end
	g_ScrollEraIM:ResetInstances()
	g_ScrollRowIM:ResetInstances()

	local done = {}
	pcall(function() done = HanEventsData.GetDone() or {} end)
	local logById, logByEra = ScrollLogIndex()

	local TIERS = HanChronicleData.TIERS or {}
	local curTier = 0
	pcall(function() curTier = HanChronicleData.GetChronicleTierIndex() or 0 end)

	local totalAll, totalDone, totalPts = 0, 0, 0
	local LIST = HanEventsData.LIST or {}

	for era = 0, SCROLL_ERA_COUNT - 1 do
		-- ---------- 该纪年的事件 ----------
		local evs = {}
		for _, ev in ipairs(LIST) do
			if ev.era == era then evs[#evs + 1] = ev end
		end

		local nDone = 0
		for _, ev in ipairs(evs) do
			if done[ev.id] then nDone = nDone + 1 end
		end
		totalAll = totalAll + #evs
		totalDone = totalDone + nDone

		-- ---------- 纪年横幅 ----------
		local tierInfo = TIERS[era + 1] or {}
		local head = g_ScrollEraIM:GetInstance()
		pcall(function()
			head.ScEraName:SetText(tierInfo.nameKey and T(tierInfo.nameKey) or tostring(era))
		end)
		pcall(function()
			head.ScEraTh:SetText(T("TXT_KEY_HAN_SCROLL_TH_FMT", tierInfo.threshold or 0))
		end)
		pcall(function()
			head.ScEraCnt:SetText(T("TXT_KEY_HAN_SCROLL_CNT_FMT", nDone, #evs))
		end)
		pcall(function()
			head.ScEraBar:SetColor(era == curTier and Vector4(0.94, 0.78, 0.42, 1)
			                                        or Vector4(0.45, 0.40, 0.28, 1), 0)
		end)

		-- ---------- 已发生的记录：事件 + 功勋，按回合升序 ----------
		local recs = {}
		for _, ev in ipairs(evs) do
			if done[ev.id] then
				local logE = logById[ev.id]
				-- 真实功勋取自年表 b 字段（0 = 正常完成 / 1 = 提前达成）
				local pts = tonumber(logE and logE.b) or 0
				recs[#recs + 1] = {
					turn = (logE and logE.turn) or 0,
					seq  = #recs + 1,
					texture = "Han_Evt_" .. ev.id .. ".dds",
					title = T(EvtKey(ev.id, "POEMNAME")),
					poem  = T(EvtKey(ev.id, "POEM")),
					pts   = pts,
					done  = true,
				}
			end
		end

		for _, e in ipairs(logByEra[era] or {}) do
			if e.kind == "W" or e.kind == "S" or e.kind == "M" then
				local nm = MERIT_NAME[e.a] and T(MERIT_NAME[e.a]) or tostring(e.a)
				-- M 记录的 b 是 lv~单位名；W/S 的 b 直接是对象名
				--   来源前缀（两字词）与后面的对象名用全角空格分隔；
				--   英文环境前缀为空，直接不出现，不会留下前导空格。
				local parts = {}
				local glyph = GlyphOf(e.a)
				if glyph ~= "" then parts[#parts + 1] = glyph end
				if e.kind == "M" then
					local lv, un = string.match(e.b or "", "^(%d+)~(.*)$")
					if not lv then lv = string.match(e.b or "", "^(%d+)$") end
					lv = tonumber(lv)
					if lv and lv > 0 then
						parts[#parts + 1] = T("TXT_KEY_HAN_SCROLL_MIL_LV_FMT", lv)
					end
					if un and un ~= "" then
						parts[#parts + 1] = un
					end
				elseif e.b and e.b ~= "" then
					-- 城市 / 奇观 / 城邦 / 侯国
					parts[#parts + 1] = e.b
				end
				local sub = table.concat(parts, "　")
				recs[#recs + 1] = {
					turn = e.turn or 0,
					seq  = #recs + 1,
					texture = MERIT_ART[e.a],
					title = nm,
					poem  = sub,
					pts   = 1,
					done  = true,
				}
			end
		end

		table.sort(recs, function(x, y)
			if x.turn ~= y.turn then return x.turn < y.turn end
			return (x.seq or 0) < (y.seq or 0)
		end)
		for _, r in ipairs(recs) do
			r.status = T("TXT_KEY_HAN_SCROLL_TURN_FMT", r.turn)
		end

		-- ---------- 未发生的事件：排在后面，压暗 + 触发条件 ----------
		local cards = {}
		for _, r in ipairs(recs) do cards[#cards + 1] = r end
		for _, ev in ipairs(evs) do
			if not done[ev.id] then
				cards[#cards + 1] = {
					texture = "Han_Evt_" .. ev.id .. ".dds",
					title = T(EvtKey(ev.id, "POEMNAME")),
					trig  = T(EvtKey(ev.id, "TRIG")),
					pts   = 0,
					done  = false,
				}
			end
		end

		-- ---------- 一行两张 ----------
		local i2 = 1
		while i2 <= #cards do
			local r = g_ScrollRowIM:GetInstance()
			local a, b = cards[i2], cards[i2 + 1]
			ScrollFillCard("L", { row = r, visible = a ~= nil,
				texture = a and a.texture, title = a and a.title, poem = a and a.poem,
				trig = a and a.trig, done = a and a.done, pts = a and a.pts,
				status = a and a.status })
			ScrollFillCard("R", { row = r, visible = b ~= nil,
				texture = b and b.texture, title = b and b.title, poem = b and b.poem,
				trig = b and b.trig, done = b and b.done, pts = b and b.pts,
				status = b and b.status })
			i2 = i2 + 2
		end
	end

	-- 三行缺一不可
	pcall(function()
		Controls.ScrollStack:CalculateSize()
		Controls.ScrollStack:ReprocessAnchoring()
		Controls.ScrollClip:CalculateInternalSize()
		Controls.ScrollClip:SetScrollValue(0)
	end)

	-- 顶部功勋用 GetPoints()，与 HUD 完全同源，避免两处算法不一致
	local realPts = totalPts
	pcall(function()
		if HanChronicleData.GetPoints then realPts = HanChronicleData.GetPoints() or totalPts end
	end)
	pcall(function()
	Controls.ScrollSub:SetText(T("TXT_KEY_HAN_SCROLL_SUB_FMT", curTier + 1, totalDone, realPts))
	end)
end

print("[Han] Overview scroll page ready")

-- 页签切换
--==========================================================================================================================
local PAGES = {
	RANK = "PageRank",
	MERIT = "PageMerit",
	TREASURE = "PageTreasure",
	DUHU = "PageDuhu",
	HOU = "PageHou",
	SCROLL = "PageScroll",
}

local function ApplyTab(tab)
	g_Tab = tab
	for _, key in ipairs(TABS) do
		local on = (key == tab)
		local sfx = TAB_CTRL[key]
		Controls[PAGES[key]]:SetHide(not on)
		Controls["Tab" .. sfx .. "Line"]:SetHide(not on)
		local label = Controls["Tab" .. sfx .. "Label"]
		label:SetColor(on and Vector4(0.93, 0.86, 0.66, 1)
			or Vector4(0.55, 0.53, 0.45, 1), 0)
	end
	if tab == "RANK" then RenderRankPage()
	elseif tab == "MERIT" then RenderMeritPage()
	elseif tab == "TREASURE" then RenderTreasurePage()
	elseif tab == "DUHU" then RenderDuhuPage()
	elseif tab == "HOU" then RenderHouPage()
	elseif tab == "SCROLL" then RenderScrollPage() end
end

local function Hide()
	if not g_Open then return end
	UIManager:DequeuePopup(ContextPtr)
	if UI.decTurnTimerSemaphore then UI.decTurnTimerSemaphore() end
	g_Open = false
	ContextPtr:SetHide(true)
	pcall(function() LuaEvents.HanOverlayVisibility("overview", false) end)
end

local function Show(tab)
	local p = Player()
	if not p or not p:IsHuman() or not HanCiv.IsHan(p) then return end
	if tab and PAGES[tab] then g_Tab = tab end
	if not g_Open then
		g_Open = true
		ContextPtr:SetHide(false)
		UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost)
		if UI.incTurnTimerSemaphore then UI.incTurnTimerSemaphore() end
		pcall(function() LuaEvents.HanOverlayVisibility("overview", true) end)
		if not g_FirstShown then
			g_FirstShown = true
			print("[Han] Overview panel visible")
		end
	else
		ContextPtr:SetHide(false)
	end
	ApplyTab(g_Tab)
	print("[Han] Overview tab: " .. tostring(g_Tab))
end

--==========================================================================================================================
-- 事件
--==========================================================================================================================
for _, key in ipairs(TABS) do
	Controls["Tab" .. TAB_CTRL[key]]:RegisterCallback(Mouse.eLClick, function()
		ApplyTab(key)
	end)
end

Controls.CloseBtn:RegisterCallback(Mouse.eLClick, Hide)

Controls.OpenChronicle:RegisterCallback(Mouse.eLClick, function()
	-- 先关总览再开编年，避免两个面板叠加
	Hide()
	LuaEvents.HanChronicle_Open()
end)

function InputHandler(uiMsg, wParam, lParam)
	if uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_ESCAPE then
		Hide()
		return true
	end
end
ContextPtr:SetInputHandler(InputHandler)

LuaEvents.HanOverview_Open.Add(function(tab) Show(tab) end)
LuaEvents.HanOverview_Toggle.Add(function()
	if g_Open then Hide() else Show(nil) end
end)

-- 数据变化时若正打开，刷新当前页
LuaEvents.HanChronicle_Updated.Add(function()
	if g_Open then ApplyTab(g_Tab) end
end)
LuaEvents.HanHou_Changed.Add(function()
	if g_Open and g_Tab == "HOU" then ApplyTab(g_Tab) end
end)
LuaEvents.HanMerit_Refresh.Add(function()
	if g_Open and g_Tab == "RANK" then ApplyTab(g_Tab) end
end)

Events.SerialEventEnterCityScreen.Add(Hide)

ContextPtr:SetHide(true)
print("[Han] Overview panel loaded")
