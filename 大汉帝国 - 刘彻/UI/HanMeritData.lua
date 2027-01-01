--============================================================================================================
-- HanMeritData.lua — 爵位系统数据层（唯一来源）
--
--   职责：军功爵 / 武功爵的阶数、门槛、价格、名称、效果解析
--   约束：0 行界面代码（不碰 Controls / ContextPtr / 任何 UI 调用）
--   被   ：HanMerit.lua / HanMeritCard.lua / HanMeritPlaque.lua 共同 include
--
--   改动前：ATLAS / MIL_CUM / WU_PRICE / GetD / MilName / WuName 在 3 个文件里各存一份
--   改动后：只在这里维护一次
--============================================================================================================

HanMeritData = {}

-- Lua unit wrappers contain native pointers. Resolve IDs again at each callback.
function HanMeritData.LiveUnit(playerID, unitID)
	if not playerID or playerID < 0 or playerID ~= Game.GetActivePlayer()
		or not unitID or unitID < 0 then return nil end
	local p = Players[playerID]
	if not p or not p:IsAlive() or not p:IsHuman() then return nil end
	local u = p:GetUnitByID(unitID)
	if not u or u:IsDead() or u:IsDelayedDeath() or not u:IsCombatUnit() then return nil end
	return u
end

--============================================================================================================
-- 一、常量
--============================================================================================================
HanMeritData.ATLAS      = "Han_Merit_atlas"
HanMeritData.LADDER_MIL = "HAN_MERIT_MIL"
HanMeritData.LADDER_WU  = "HAN_MERIT_WU"

-- 阶梯数据从 MPDLL 的通用表读取；表不存在时（旧 DLL / 开关关闭）保持空表，不再回退旧常量。
-- 军功爵累计门槛历史（现以 DB 的 UnitPromotions_Rank 为准）：
--   2026-12-13 下调：{2,5,9,15,23,34,48,66,88,116,150} → {2,4,7,11,16,23,31,40,46,52,66}
--   2026-12-14 微调：10→11 级台阶 9 分 → 14 分（46/52/66）
local function ReadRankRows(rankType)
	local rows = {}
	local ok = pcall(function()
		for row in GameInfo.UnitPromotions_Rank() do
			if row.RankType == rankType then
				rows[#rows + 1] = row
			end
		end
	end)
	if not ok then return nil end
	table.sort(rows, function(a, b) return a.RankOrder < b.RankOrder end)
	return rows
end

local function BuildMilData()
	local rows = ReadRankRows(HanMeritData.LADDER_MIL)
	if not rows or #rows == 0 then return nil end
	local prom, cum, maxRank, band = {}, {}, 0, {}
	for _, row in ipairs(rows) do
		local r = row.RankOrder
		if r > maxRank then maxRank = r end
		prom[r] = GameInfoTypes[row.PromotionType]
		band[r] = row.Band or 0
		local pts = row.PointsRequired or 0
		-- 0 = 不走点数晋升（如列侯），保持 MIL_CUM[12] 为 nil 的现有 UI 语义
		cum[r] = (pts > 0) and pts or nil
	end
	return prom, cum, maxRank, band
end

local function BuildWuData()
	local rows = ReadRankRows(HanMeritData.LADDER_WU)
	if not rows or #rows == 0 then return nil end
	local prom, price, gate, maxRank, band = {}, {}, {}, 0, {}
	for _, row in ipairs(rows) do
		local r = row.RankOrder
		if r > maxRank then maxRank = r end
		prom[r] = GameInfoTypes[row.PromotionType]
		price[r] = row.PurchaseCost or 0
		gate[r] = row.GatePointsRequired or 0
		band[r] = row.Band or 0
	end
	return prom, price, gate, maxRank, band
end

local milProm, milCum, milMax, milBand = BuildMilData()
if not milProm then
	print("[Han] MeritData: PromotionRank tables missing; MIL ladder unavailable")
	milProm, milCum, milMax, milBand = {}, {}, 0, {}
end
HanMeritData.PromMil = milProm
HanMeritData.MIL_CUM = milCum
HanMeritData.MIL_MAX = milMax
HanMeritData.BandMil = milBand

local wuProm, wuPrice, wuGate, wuMax, wuBand = BuildWuData()
if not wuProm then
	print("[Han] MeritData: PromotionRank tables missing; WU ladder unavailable")
	wuProm, wuPrice, wuGate, wuMax, wuBand = {}, {}, {}, 0, {}
end
HanMeritData.PromWu = wuProm
HanMeritData.WU_PRICE = wuPrice
HanMeritData.ERA_NEED = wuGate
HanMeritData.WU_MAX = wuMax
HanMeritData.BandWu = wuBand

-- 晋升带分段：按 DB 的 Band 统计每段格数；武功最后一格与军功共用「列侯」
local function BuildStageCounts(bandMap, maxRank, extraBand)
	local counts = {}
	for r = 1, maxRank do
		local b = bandMap[r]
		if not b or b <= 0 then b = 1 end
		counts[b] = (counts[b] or 0) + 1
	end
	if extraBand then
		counts[extraBand] = (counts[extraBand] or 0) + 1
	end
	return counts
end
local milBandLast = (milBand[milMax] and milBand[milMax] > 0) and milBand[milMax] or 4
if not wuBand[milMax] and milMax > 0 then
	wuBand[milMax] = milBandLast
end
HanMeritData.StageMil = BuildStageCounts(milBand, milMax, nil)
HanMeritData.StageWu = BuildStageCounts(wuBand, wuMax, milBandLast)

local function ReadWeiMax()
	local best = nil
	local ok = pcall(function()
		for row in GameInfo.PromotionRankCaps() do
			if row.LadderType == HanMeritData.LADDER_WU and row.RankOrder == HanMeritData.WU_MAX then
				local n = row.MaxCount or 0
				if n > 0 and (best == nil or n > best) then best = n end
			end
		end
	end)
	if ok then return best end
	return nil
end
HanMeritData.WEI_MAX = ReadWeiMax() or 0

--============================================================================================================
-- 三、精英单位（出生带爵，以 DB 的 PromotionRankBirths 为准）
--============================================================================================================
-- 与 C++ 的精英判定一致：同一阶梯上出生等级最高的那批单位（当前汉为 5 级；次级为 2 级）
local g_BirthRankByType = {}
local g_MaxBirthRank = {}
pcall(function()
	if GameInfo and GameInfo.PromotionRankBirths then
		for row in GameInfo.PromotionRankBirths() do
			if row.LadderType == HanMeritData.LADDER_MIL then
				local t = row.UnitType
				local r = row.RankOrder or 0
				if r > (g_BirthRankByType[t] or 0) then g_BirthRankByType[t] = r end
				if r > (g_MaxBirthRank[row.LadderType] or 0) then g_MaxBirthRank[row.LadderType] = r end
			end
		end
	end
end)
HanMeritData.Elite = {}
for unitType, r in pairs(g_BirthRankByType) do
	local id = GameInfoTypes[unitType]
	if id and g_MaxBirthRank[HanMeritData.LADDER_MIL] and r >= g_MaxBirthRank[HanMeritData.LADDER_MIL] then
		HanMeritData.Elite[id] = true
	end
end

--============================================================================================================
-- 四、单位状态读取（来自 MPDLL 的 CvUnit 状态，不再读写 ScriptData）
--============================================================================================================
function HanMeritData.Get(unit)
	local pts = unit:GetPromotionRankPoints(HanMeritData.LADDER_MIL)
	local mil = unit:GetPromotionRank(HanMeritData.LADDER_MIL)
	local wu = unit:GetPromotionRank(HanMeritData.LADDER_WU)
	-- 折算状态来自 DB 的 PromotionRankConversions（当前为 WU 7 -> MIL 8）
	local convSource, convTarget = nil, nil
	pcall(function()
		for row in GameInfo.PromotionRankConversions() do
			if row.SourceLadderType == HanMeritData.LADDER_WU
				and row.TargetLadderType == HanMeritData.LADDER_MIL then
				convSource = row.SourceRankOrder
				convTarget = row.TargetRankOrder
				break
			end
		end
	end)
	local convDone = (convSource ~= nil and wu == convSource and mil >= convTarget) and 1 or 0
	local canConv = (convSource ~= nil and wu == convSource and mil < convTarget) and 1 or 0
	return {
		MIL = mil,
		PTS = pts,
		WU = wu,
		CONV = convDone,
		CAN_CONV = canConv,
	}
end

--============================================================================================================
-- 五、名称
--============================================================================================================
function HanMeritData.MilName(lv)
	lv = lv or 0
	if lv <= 0 then return Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NO_RANK") end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. lv)
end

function HanMeritData.WuName(lv)
	lv = lv or 0
	if lv <= 0 then return Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_UNBOUGHT") end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_" .. lv)
end

--============================================================================================================
-- 七、派生查询
--============================================================================================================
function HanMeritData.IsEliteType(ut)
	return HanMeritData.Elite[ut] == true
end

-- 已占用的军卫名额：由 C++ 按存活单位中 WU 最高阶的数量统计。
function HanMeritData.GetWeiUsed()
	local p = Players[Game.GetActivePlayer()]
	if not p then return 0 end
	return p:CountPromotionRankUnits(HanMeritData.LADDER_WU, HanMeritData.WU_MAX)
end

-- 编年：当前纪年序号与点数；数据层未载入时保留安全回退。
function HanMeritData.GetChroniclePoints()
	local p = Players[Game.GetActivePlayer()]
	if p and p.GetChroniclePoints then
		local ok, pts = pcall(function() return p:GetChroniclePoints("HAN_CHRONICLE") end)
		if ok and type(pts) == "number" then return pts end
	end
	if HanChronicleData and HanChronicleData.GetPoints then
		return HanChronicleData.GetPoints()
	end
	return 0
end

function HanMeritData.GetWeiMax()
	local p = Players[Game.GetActivePlayer()]
	if p then
		if p.GetChroniclePoints then
			pcall(function() p:GetChroniclePoints("HAN_CHRONICLE") end)
		end
		local cap = p:GetPromotionRankMaxCount(HanMeritData.LADDER_WU, HanMeritData.WU_MAX)
		if cap and cap > 0 then
			return cap
		end
	end
	if HanChronicleData and HanChronicleData.GetWeiMax then
		return HanChronicleData.GetWeiMax()
	end
	return HanMeritData.WEI_MAX
end

print("[Han] MeritData loaded: MIL_MAX=" .. HanMeritData.MIL_MAX
	.. " WU_MAX=" .. HanMeritData.WU_MAX
	.. " promoTip=" .. tostring(HanMeritData.PromMil[1]))
