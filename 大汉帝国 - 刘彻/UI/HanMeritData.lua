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
	local prom, cum, maxRank = {}, {}, 0
	for _, row in ipairs(rows) do
		local r = row.RankOrder
		if r > maxRank then maxRank = r end
		prom[r] = GameInfoTypes[row.PromotionType]
		local pts = row.PointsRequired or 0
		-- 0 = 不走点数晋升（如列侯），保持 MIL_CUM[12] 为 nil 的现有 UI 语义
		cum[r] = (pts > 0) and pts or nil
	end
	return prom, cum, maxRank
end

local function BuildWuData()
	local rows = ReadRankRows(HanMeritData.LADDER_WU)
	if not rows or #rows == 0 then return nil end
	local prom, price, gate, maxRank = {}, {}, {}, 0
	for _, row in ipairs(rows) do
		local r = row.RankOrder
		if r > maxRank then maxRank = r end
		prom[r] = GameInfoTypes[row.PromotionType]
		price[r] = row.PurchaseCost or 0
		gate[r] = row.GatePointsRequired or 0
	end
	return prom, price, gate, maxRank
end

local milProm, milCum, milMax = BuildMilData()
if not milProm then
	print("[Han] MeritData: PromotionRank tables missing; MIL ladder unavailable")
	milProm, milCum, milMax = {}, {}, 0
end
HanMeritData.PromMil = milProm
HanMeritData.MIL_CUM = milCum
HanMeritData.MIL_MAX = milMax

local wuProm, wuPrice, wuGate, wuMax = BuildWuData()
if not wuProm then
	print("[Han] MeritData: PromotionRank tables missing; WU ladder unavailable")
	wuProm, wuPrice, wuGate, wuMax = {}, {}, {}, 0
end
HanMeritData.PromWu = wuProm
HanMeritData.WU_PRICE = wuPrice
HanMeritData.ERA_NEED = wuGate
HanMeritData.WU_MAX = wuMax

local function ReadWeiMax()
	local best = nil
	local ok = pcall(function()
		for row in GameInfo.PromotionRankCaps() do
			if row.LadderType == HanMeritData.LADDER_WU and row.RankOrder == 11 then
				local n = row.MaxCount or 0
				if n > 0 and (best == nil or n > best) then best = n end
			end
		end
	end)
	if ok then return best end
	return nil
end
HanMeritData.WEI_MAX = ReadWeiMax() or 11

--============================================================================================================
-- 三、精英单位（出生带爵）
--============================================================================================================
HanMeritData.Elite = {}

-- 精英判定改为数据驱动，不再硬编码名单：
--   单位的 ProjectPrereq 指向一个「全局只能完成一次」的项目（MaxGlobalInstances == 1）
--   → 该单位是唯一精英。
--   这样自动覆盖我们自己的（期门禁军/承影机甲/玄女战机）与 SP 的全部限量单位，
--   同时排除核弹（曼哈顿计划 MaxGlobal=-1）、海军探索（卡拉维尔/护卫舰）等
--   「需项目但不限量」的普通单位。
for info in GameInfo.Units() do
	local pj = info.ProjectPrereq
	if pj and pj ~= "" and pj ~= "NULL" then
		local proj = GameInfo.Projects[pj]
		if proj and proj.MaxGlobalInstances == 1 then
			HanMeritData.Elite[info.ID] = true
		end
	end
end

-- 次级：可重复获得的特供单位，出生给 2 级
HanMeritData.Junior = {}
for _, t in ipairs({ "UNIT_HAN_CROSSBOWMAN", "UNIT_HAN_VASSAL_MOUNTEDXBOW" }) do
	local id = GameInfoTypes[t]
	if id then HanMeritData.Junior[id] = true end
end

--============================================================================================================
-- 四、单位状态读取（来自 MPDLL 的 CvUnit 状态，不再读写 ScriptData）
--============================================================================================================
function HanMeritData.Get(unit)
	local pts = unit:GetPromotionRankPoints(HanMeritData.LADDER_MIL)
	local mil = unit:GetPromotionRank(HanMeritData.LADDER_MIL)
	local wu = unit:GetPromotionRank(HanMeritData.LADDER_WU)
	return {
		MIL = mil,
		PTS = pts,
		WU = wu,
		CONV = (wu == 7 and mil >= 8) and 1 or 0,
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
	if HanMeritData.Elite[ut] then return true end
	local info = GameInfo.Units[ut]
	if info and info.ProjectPrereq and info.ProjectPrereq ~= "" then return true end
	if info and info.Type and info.Type:find("ELITE", 1, true) then return true end
	return false
end

-- 已占用的军卫名额：由 C++ 按存活单位中 WU 11 的数量统计。
function HanMeritData.GetWeiUsed()
	local p = Players[Game.GetActivePlayer()]
	if not p then return 0 end
	return p:CountPromotionRankUnits(HanMeritData.LADDER_WU, 11)
end

-- 编年：当前纪年序号与点数；数据层未载入时保留安全回退。
function HanMeritData.GetEraPoints()
	if HanChronicleData and HanChronicleData.GetPoints then
		return HanChronicleData.GetPoints()
	end
	return 0
end

function HanMeritData.GetWeiMax()
	local p = Players[Game.GetActivePlayer()]
	if p then
		HanMeritData.SyncChronicleCounter(p)
		local cap = p:GetPromotionRankMaxCount(HanMeritData.LADDER_WU, 11)
		if cap and cap > 0 then
			return cap
		end
	end
	if HanChronicleData and HanChronicleData.GetWeiMax then
		return HanChronicleData.GetWeiMax()
	end
	return HanMeritData.WEI_MAX
end

-- 编年点数存放在 Lua 的 HanChronicleData 中；E3 之前把当前值同步给 C++ 计数器。
function HanMeritData.SyncChronicleCounter(p)
	p = p or Players[Game.GetActivePlayer()]
	if p and p.SetPromotionRankCounter then
		local pts = HanMeritData.GetEraPoints() or 0
		if p:GetPromotionRankCounter("HAN_CHRONICLE") ~= pts then
			p:SetPromotionRankCounter("HAN_CHRONICLE", pts)
		end
	end
end

print("[Han] MeritData loaded: MIL_MAX=" .. HanMeritData.MIL_MAX
	.. " WU_MAX=" .. HanMeritData.WU_MAX
	.. " promoTip=" .. tostring(HanMeritData.PromMil[1]))
