--[[ ==========================================================================
  HanHou.lua — 侯位 / 册封 UI 封装
  规则/状态：MPDLL 的 PlayerFief* 表族与 CvPlayerFief（候选、册封、修复、褫夺、AI）
  本文件只做显示文本与 C++ 绑定调用；郡县/封号数据来自 SQL/Han_FiefRules.sql。
  · 7 个侯位，第 1 位为「期门禁军」专属（长平侯 / 冠军侯 二选一）
========================================================================== ]]

include("HanChronicleData")

local HOU_MAX = 0
pcall(function()
	if GameInfo and GameInfo.PlayerFiefs and GameInfo.PlayerFiefs["HAN_HOU"] then
		local n = GameInfo.PlayerFiefs["HAN_HOU"].MaxSlots or 0
		if n > 0 then HOU_MAX = n end
	end
end)
local FIEF_TYPE = "HAN_HOU"

-- 封号等显示数据从 DB 读取；玩法规则/状态在 C++ PlayerFief。
local SLOT_TITLES = {}
local SLOT_TITLE_LIST = {}
pcall(function()
	if GameInfo and GameInfo.PlayerFief_SlotTitles then
		for row in GameInfo.PlayerFief_SlotTitles() do
			if row.FiefType == FIEF_TYPE then
				local slotKey = tostring(row.Slot)
				SLOT_TITLES[slotKey .. "|" .. tostring(row.CountyKey)] = row.TitleKey
				SLOT_TITLE_LIST[slotKey] = SLOT_TITLE_LIST[slotKey] or {}
				SLOT_TITLE_LIST[slotKey][#SLOT_TITLE_LIST[slotKey] + 1] = {
					titleIndex = row.TitleIndex or 0,
					countyKey = row.CountyKey,
					titleKey = row.TitleKey,
				}
			end
		end
	end
end)
for _, list in pairs(SLOT_TITLE_LIST) do
	table.sort(list, function(a, b) return (a.titleIndex or 0) < (b.titleIndex or 0) end)
end

HanHou = {}

function HanHou.GetMax()
	local p = Players[Game.GetActivePlayer()]
	if p and p.GetFiefMaxSlots then
		local ok, n = pcall(function() return p:GetFiefMaxSlots(FIEF_TYPE) end)
		if ok and type(n) == "number" and n > 0 then return n end
	end
	return HOU_MAX
end

function HanHou.GetUnlockedMax()
	local p = HanHou.Player()
	if p and p.GetFiefUnlockedMax then
		local ok, n = pcall(function() return p:GetFiefUnlockedMax(FIEF_TYPE) end)
		if ok and type(n) == "number" then return n end
	end
	return 0
end

function HanHou.IsSlotUnlocked(slot)
	local p = HanHou.Player()
	if p and p.IsFiefSlotUnlocked then
		local ok, v = pcall(function() return p:IsFiefSlotUnlocked(FIEF_TYPE, slot) end)
		if ok then return v == true end
	end
	return false
end

-- 该侯位是否有固定封号选项（DB 的 PlayerFief_SlotTitles；如禁军位的长平/冠军）
function HanHou.SlotTitles(slot)
	return SLOT_TITLE_LIST[tostring(slot)] or {}
end

--==================== 存档 ====================
-- 状态由 MPDLL 的 PlayerFief C++ 状态保存。
-- 不存城市名、不存城市 ID：改城名、地块在两城之间划转都不影响侯国（设计文档 §3.2）
local function GetPD(p)
	if not p or not p.GetFiefSlots then return {} end
	local ok, t = pcall(function() return p:GetFiefSlots(FIEF_TYPE) end)
	if not ok or type(t) ~= "table" then return {} end
	return t
end

function HanHou.Player() return Players[Game.GetActivePlayer()] end
function HanHou.Slots() return GetPD(HanHou.Player()) end

function HanHou.UsedCount()
	-- 失地（LOST）也占名额；必须褫夺才释放
	local p = HanHou.Player()
	if p and p.GetFiefCount then
		local ok, n = pcall(function() return p:GetFiefCount(FIEF_TYPE) end)
		if ok and type(n) == "number" then return n end
	end
	return 0
end

--==================== 侯国改良 ====================

-- 封号：禁军专属位用固定封号，其余 = 县名 + 侯
function HanHou.TitleOf(rec, slot)
	if not rec then return "" end
	local tk = rec.countyKey and SLOT_TITLES[tostring(slot) .. "|" .. tostring(rec.countyKey)] or nil
	if tk and tk ~= "" then return Locale.ConvertTextKey(tk) end
	local list = SLOT_TITLE_LIST[tostring(slot)]
	if list and list[1] then return Locale.ConvertTextKey(list[1].titleKey) end
	if not rec.countyKey then return "" end
	return Locale.ConvertTextKey("TXT_KEY_HAN_HOU_TITLE_FMT",
		Locale.ConvertTextKey(rec.countyKey))
end

function HanHou.JunNameOf(rec)
	if not rec or not rec.junKey then return "" end
	return Locale.ConvertTextKey(rec.junKey)
end

function HanHou.CountyNameOf(rec)
	if not rec or not rec.countyKey then return "" end
	return Locale.ConvertTextKey(rec.countyKey)
end

-- 侯国改良的基础产出（读 DB，不写死）；返回带图标标记的字符串
local YIELD_ICON = {
	YIELD_FOOD = "[ICON_FOOD]", YIELD_PRODUCTION = "[ICON_PRODUCTION]",
	YIELD_GOLD = "[ICON_GOLD]", YIELD_CULTURE = "[ICON_CULTURE]",
	YIELD_SCIENCE = "[ICON_RESEARCH]", YIELD_FAITH = "[ICON_PEACE]",
}
function HanHou.HouguoYieldsText()
	local out = {}
	for row in GameInfo.Improvement_Yields() do
		if row.ImprovementType == "IMPROVEMENT_HAN_HOUGUO" and row.Yield > 0 then
			local ic = YIELD_ICON[row.YieldType] or ("[" .. tostring(row.YieldType) .. "]")
			out[#out + 1] = ic .. row.Yield
		end
	end
	return table.concat(out, " ")
end

-- 地块自身产出（粮/锤/金/文/科/信）
-- 合计产出：该地块当前的真实总产出（已含侯国改良与全部加成）
function HanHou.HouguoTotalText(plot)
	if not plot then return "" end
	local out = {}
	local ok = pcall(function()
		for _, o in ipairs(YIELD_ORDER) do
			local n = plot:GetYield(YieldTypes[o[1]]) or 0
			if n > 0 then out[#out + 1] = o[2] .. n end
		end
	end)
	if not ok then return "" end
	return table.concat(out, " ")
end



-- 侯国改良在该地块带来的总增量（基础 + 临路 + 资源），返回 {YIELD_X = n}
local function HouguoContribution(plot)
	local c = {}
	if not plot then return c end
	pcall(function()
		for row in GameInfo.Improvement_Yields() do
			if row.ImprovementType == "IMPROVEMENT_HAN_HOUGUO" then
				c[row.YieldType] = (c[row.YieldType] or 0) + (row.Yield or 0)
			end
		end
		if plot:GetRouteType() ~= -1 then
			for row in GameInfo.Improvement_RouteYieldChanges() do
				if row.ImprovementType == "IMPROVEMENT_HAN_HOUGUO" then
					c[row.YieldType] = (c[row.YieldType] or 0) + (row.Yield or 0)
				end
			end
		end
		if plot:GetResourceType() ~= -1 then
			for row in GameInfo.Improvement_ResourceType_Yields() do
				if row.ImprovementType == "IMPROVEMENT_HAN_HOUGUO" then
					c[row.YieldType] = (c[row.YieldType] or 0) + (row.Yield or 0)
				end
			end
		end
	end)
	return c
end

local YIELD_ORDER = {
	{ "YIELD_FOOD", "[ICON_FOOD]" },
	{ "YIELD_PRODUCTION", "[ICON_PRODUCTION]" },
	{ "YIELD_GOLD", "[ICON_GOLD]" },
	{ "YIELD_CULTURE", "[ICON_CULTURE]" },
	{ "YIELD_SCIENCE", "[ICON_RESEARCH]" },
	{ "YIELD_FAITH", "[ICON_PEACE]" },
}

-- 地块基础产出（扣掉侯国带来的增量）—— 与「侯国」行相加等于「合计」
function HanHou.PlotYieldText(plot)
	if not plot then return "" end
	local out = {}
	local ok = pcall(function()
		local extra = HouguoContribution(plot)
		for _, o in ipairs(YIELD_ORDER) do
			local n = (plot:GetYield(YieldTypes[o[1]]) or 0) - (extra[o[1]] or 0)
			if n > 0 then out[#out + 1] = o[2] .. n end
		end
	end)
	if not ok then return "" end
	return table.concat(out, " ")
end



-- 开国单位类型名（找不到返回空）
-- 剥掉 [COLOR...] / [ENDCOLOR] / [ICON_...] 标记（单位描述里可能带）
local function StripMarkup(s)
	if not s then return "" end
	s = s:gsub("%[COLOR[^%]]*%]", ""):gsub("%[ENDCOLOR%]", "")
	s = s:gsub("%[ICON_[%w_]+%]", "")
	return s
end

function HanHou.FounderNameOf(rec)
	if not rec or (rec.founderType or -1) <= 0 then return "" end
	local ok, nm = pcall(function()
		local info = GameInfo.Units[rec.founderType]
		if info and info.Description then
			return Locale.ConvertTextKey(info.Description)
		end
		return ""
	end)
	if ok then return StripMarkup(nm) end
	return ""
end

function HanHou.PlotOf(rec)
	if not rec or (rec.plotX or -1) < 0 then return nil end
	return Map.GetPlot(rec.plotX, rec.plotY)
end

local function TerrainName(plot)
	local tid = plot:GetTerrainType()
	if tid and tid >= 0 then
		local info = GameInfo.Terrains[tid]
		if info then return Locale.ConvertTextKey(info.Description) end
	end
	return ""
end

local function YieldText(plot)
	local f = plot:GetYield(YieldTypes.YIELD_FOOD)
	local h = plot:GetYield(YieldTypes.YIELD_PRODUCTION)
	-- 带专属图标：粮 / 锤
	return string.format("[ICON_FOOD]%d [ICON_PRODUCTION]%d", f, h)
end

--==================== 候选地块 ====================
-- 返回分组：{ {junKey, junName, items={ {plot,x,y,countyKey,countyName,title,
--                                        terrain,yield,dist}, ... }}, ... }
-- 规则（设计文档 §2.2 / §2.3）：
--   属玩家领土 · 距郡治 3 环内 · 非城址 · 无其它改良 · 未被其它侯国占用
--   县名从该郡未使用者里按顺序分配，同郡禁重复
--   maxGroup / maxPerGroup 为 0 时使用 PlayerFiefs 的 EnfeoffMaxGroups / EnfeoffMaxPerGroup（0 = 不限）
function HanHou.Candidates(slot, maxGroup, maxPerGroup)
	local p = HanHou.Player()
	if not p or not p.GetFiefCandidates then return {} end
	local ok, list = pcall(function()
		return p:GetFiefCandidates(FIEF_TYPE, slot, maxGroup or 0, maxPerGroup or 0)
	end)
	if not ok or type(list) ~= "table" then return {} end
	local groups, byJun = {}, {}
	for _, c in ipairs(list) do
		local g = byJun[c.junKey]
		if not g then
			g = {
				junKey = c.junKey,
				junName = Locale.ConvertTextKey(c.junKey),
				seatKey = c.seatKey,
				seatName = Locale.ConvertTextKey(c.seatKey),
				items = {},
			}
			byJun[c.junKey] = g
			groups[#groups + 1] = g
		end
		local plot = Map.GetPlot(c.x, c.y)
		local countyName = Locale.ConvertTextKey(c.countyKey)
		local title = Locale.ConvertTextKey("TXT_KEY_HAN_HOU_TITLE_FMT", countyName)
		local titleList = SLOT_TITLE_LIST[tostring(slot)]
		if titleList and #titleList > 0 then
			local tk = SLOT_TITLES[tostring(slot) .. "|" .. tostring(c.countyKey)] or titleList[1].titleKey
			title = Locale.ConvertTextKey(tk)
		end
		g.items[#g.items + 1] = {
			plot = plot, x = c.x, y = c.y,
			junKey = c.junKey, junName = g.junName,
			seatKey = c.seatKey, seatName = g.seatName,
			countyKey = c.countyKey, countyName = countyName,
			title = title,
			terrain = TerrainName(plot), yield = YieldText(plot),
			dist = c.dist,
		}
	end
	return groups
end

--==================== 操作 ====================
function HanHou.CanEnfeoff(unit, slot)
	local p = HanHou.Player()
	if not p or not unit or not p.CanEnfeoffFief then return false, "NOUNIT" end
	local ok, res, why = pcall(function()
		return p:CanEnfeoffFief(FIEF_TYPE, unit:GetID(), slot)
	end)
	if not ok then return false, "ERROR" end
	return res == true, why or "OK"
end

function HanHou.Enfeoff(unit, slot, cand)
	local p = HanHou.Player()
	if not p or not unit or not cand then return false, "NOUNIT" end
	local countyKey = cand.titleCountyKey or cand.countyKey
	local ok, res, why = pcall(function()
		return p:EnfeoffFief(FIEF_TYPE, unit:GetID(), slot, cand.x, cand.y,
			countyKey or "", cand.junKey or "")
	end)
	if not ok then return false, "ERROR" end
	return res == true, why or "OK"
end

function HanHou.Repair(slot)
	local p = HanHou.Player()
	if not p or not p.RepairFief then return false, "NOFIEF" end
	local ok, res, why = pcall(function() return p:RepairFief(FIEF_TYPE, slot) end)
	if not ok then return false, "ERROR" end
	return res == true, why or "OK"
end

function HanHou.Strip(slot)
	local p = HanHou.Player()
	if not p or not p.StripFief then return false, "NOFIEF" end
	local ok, res, why = pcall(function() return p:StripFief(FIEF_TYPE, slot) end)
	if not ok then return false, "ERROR" end
	return res == true, why or "OK"
end

function HanHou.CanStrip(slot)
	local p = HanHou.Player()
	if not p or not p.CanStripFief then return false, 0 end
	local ok, res = pcall(function() return p:CanStripFief(FIEF_TYPE, slot) end)
	return ok and res == true, 0
end

-- 按开国单位反查侯位：返回 slot, rec
function HanHou.SlotOfUnit(uid)
	if not uid or uid < 0 then return nil end
	local p = HanHou.Player()
	if p and p.FindFiefSlotByFounder then
		local ok, slot = pcall(function() return p:FindFiefSlotByFounder(FIEF_TYPE, uid) end)
		if ok and type(slot) == "number" then
			if slot <= 0 then return nil end
			local rec = GetPD(p)[slot]
			if rec then return slot, rec end
		end
	end
	for slot, r in pairs(HanHou.Slots()) do
		if (r.founder or -1) == uid then return slot, r end
	end
	return nil
end

-- 每回合校验：地块属己方 + 侯国改良仍在 + 未被掠夺 → NORMAL（状态可自愈）
-- 失地或改良被毁 → LOST，封爵者掉回 11 级；失地记录保留到褫夺为止。
function HanHou.Validate()
	local p = HanHou.Player()
	if not p then return end
	if p.ValidateFiefs then
		pcall(function() p:ValidateFiefs(FIEF_TYPE) end)
	end
end

--============================================================================================================
-- 变更广播：HanHouFlag（地图旗帜）等监听者据此刷新
--   注意：LuaEvents 的事件对象必须在所有 Context 加载后才可靠，
--        所以这里只做「有则调用」的包装。
--============================================================================================================
function HanHou.NotifyChanged()
	if LuaEvents and LuaEvents.HanHou_Changed then
		LuaEvents.HanHou_Changed()
	end
end
