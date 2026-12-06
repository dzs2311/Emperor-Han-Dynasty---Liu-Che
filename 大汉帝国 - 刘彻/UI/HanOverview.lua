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

local g_RankIM = nil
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

local TABS = { "RANK", "MERIT", "TREASURE", "DUHU", "HOU" }
-- 页签控件名后缀（TabRank / TabMerit / ...），与上面的大写键区分开
local TAB_CTRL = {
	RANK = "Rank", MERIT = "Merit", TREASURE = "Treasure",
	DUHU = "Duhu", HOU = "Hou",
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
local function EraName(era)
	return era and era.nameKey and T(era.nameKey) or ""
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

local function RenderRankPage()
	local list = CollectRankedUnits()
	local milN, wuN = 0, 0
	for _, it in ipairs(list) do
		if it.mil > 0 then milN = milN + 1 end
		if it.wu > 0 then wuN = wuN + 1 end
	end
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

	-- 军功爵组
	for _, it in ipairs(list) do
		if it.mil > 0 then
			local row = g_RankIM:GetInstance()
			row.RankName:SetText(it.unit:GetName())
			row.RankKind:SetText(it.kind)
			row.RankTitle:SetText(HanMeritData.MilName(it.mil) .. " " .. it.mil)
			row.RankProg:SetText(string.format("%d / %d", it.mil, HanMeritData.MIL_MAX))
			row.RankTag:SetText(it.hou and T("TXT_KEY_HAN_OVW_TAG_HOU")
				or T("TXT_KEY_HAN_OVW_TAG_WEI"))
			local uid = it.uid
			row.RankBtn:RegisterCallback(Mouse.eLClick, function()
				LuaEvents.HanMerit_Open(uid)
			end)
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
			row.RankName:SetText(it.unit:GetName())
			row.RankKind:SetText(it.kind)
			row.RankTitle:SetText(HanMeritData.WuName(it.wu) .. " " .. it.wu)
			row.RankProg:SetText(T("TXT_KEY_HAN_OVW_WU_FROZEN"))
			row.RankTag:SetText(T("TXT_KEY_HAN_OVW_TAG_WU"))
			local uid = it.uid
			row.RankBtn:RegisterCallback(Mouse.eLClick, function()
				LuaEvents.HanMerit_Open(uid)
			end)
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
	local nxt = HanChronicleData.GetNextEra()
	Controls.MeritEra:SetText(nxt
		and T("TXT_KEY_HAN_OVW_ERA_FMT", HanChronicleData.GetEraIndex() + 1,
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
local RELIC_GLYPH = { "剑", "衣", "首", "玺", "节", "符", "灯", "人", "鼎", "匣" }

local SET_ITEMS = {
	{ need = 3, key = "TXT_KEY_HAN_OVW_SET_3", desc = "TXT_KEY_HAN_OVW_SET_3_D" },
	{ need = 6, key = "TXT_KEY_HAN_OVW_SET_6", desc = "TXT_KEY_HAN_OVW_SET_6_D" },
	{ need = 10, key = "TXT_KEY_HAN_OVW_SET_10", desc = "TXT_KEY_HAN_OVW_SET_10_D" },
}

local RefreshRelicTheme   -- 前向声明：函数体在本函数之后
local RelicClicked         -- 同上：宝物格点击

local function RenderTreasurePage()
	local got = 0
	pcall(function() got = HanChroniclePolicies.GetTreasureCount() end)
	Controls.TreasureCount:SetText(T("TXT_KEY_HAN_OVW_TREASURE_SUM", got))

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

		-- 有图就用图（原版杰作同款做法），没图才退回单字字形
		local artFile = nil
		if has and def and def.art then artFile = def.art end
		if artFile then
			local okArt = pcall(function()
				row.RelicIcon:SetTextureAndResize(artFile)
				row.RelicIcon:SetHide(false)
			end)
			if not okArt then
				row.RelicIcon:SetHide(true)
			end
		else
			row.RelicIcon:SetHide(true)
		end
		row.RelicGlyph:SetText(has and RELIC_GLYPH[i] or "？")

		-- 已获得的格子可点击，弹原版杰作窗看大图
		if row.RelicRoot and has then
			local rid = def.id
			pcall(function()
				row.RelicRoot:SetConsumeMouse(1)
				row.RelicRoot:RegisterCallback(Mouse.eLClick, function()
					RelicClicked(rid)
				end)
			end)
		end
		row.RelicName:SetText(has and T(RELIC_KEYS[i]) or T("TXT_KEY_HAN_OVW_RELIC_NONE"))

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
		local done = got >= s.need
		row.SetName:SetText(done
			and T("TXT_KEY_HAN_OVW_SET_DONE", s.need)
			or T("TXT_KEY_HAN_OVW_SET_NEED", s.need, s.need - got))
		row.SetDesc:SetText(T(s.desc))
		row.SetName:SetColor(done and Vector4(0.62, 0.80, 0.48, 1)
			or Vector4(0.65, 0.62, 0.50, 1), 0)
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
	local idx = HanRelics.GreatWorkIndexOf(relicId)
	if idx and idx >= 0 then
		pcall(function() LuaEvents.HanRelics_ShowGreatWork(idx) end)
	end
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

	-- 都护府 = 辖区半径内有城邦的城市（不是「拥有 BUILDING_DUHU」）
	local cities = HanDuhuData.GetDuhuCities(uid)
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
			row.SeatTitle:SetText(HanHou.TitleOf(rec, n))
			local land = HanHou.CountyNameOf(rec)
			local jun = HanHou.JunNameOf and HanHou.JunNameOf(rec) or ""
			row.SeatLoc:SetText((jun ~= "" and (jun .. " · ") or "") .. (land or ""))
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
		local nxt = HanChronicleData.GetNextEra()
		Controls.SeatLocked:SetText(T("TXT_KEY_HAN_OVW_SEAT_LOCKED_N", lockedN,
			nxt and EraName(nxt) or ""))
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
-- 页签切换
--==========================================================================================================================
local PAGES = {
	RANK = "PageRank",
	MERIT = "PageMerit",
	TREASURE = "PageTreasure",
	DUHU = "PageDuhu",
	HOU = "PageHou",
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
	elseif tab == "HOU" then RenderHouPage() end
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
	if not p or not HanCiv.IsHan(p) then return end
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
