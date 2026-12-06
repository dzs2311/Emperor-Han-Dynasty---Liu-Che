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

-- 爵位晋升数值表（HanMeritNums.lua 由 SQL/Han_Merit.sql 生成）
include("HanMeritNums")

HanMeritData = {}

--============================================================================================================
-- 一、常量
--============================================================================================================
HanMeritData.ATLAS   = "Han_Merit_atlas"
HanMeritData.MIL_MAX = 12      -- 军功爵 1..12（最高列侯）
HanMeritData.WU_MAX  = 11      -- 武功爵 1..11
HanMeritData.WEI_MAX = 11      -- 军卫名额上限

-- 军功爵：升到第 N+1 级所需的累计战功
HanMeritData.MIL_CUM = { 2, 5, 9, 15, 23, 34, 48, 66, 88, 116, 150 }

-- 武功爵：购买第 N 级的价格
HanMeritData.WU_PRICE = { 100, 150, 200, 300, 450, 650, 900, 1000, 1200, 1500, 2000 }

-- 8-11 级所需纪年（占位：等编年系统接入后改为读玩家 ScriptData 的 HAN_ERA）
-- 武功爵 8/9/10/11 级所需编年点数：元光 12 / 元朔 21 / 元狩 30 / 元鼎 40
HanMeritData.ERA_NEED = { 0, 0, 0, 0, 0, 0, 0, 12, 21, 30, 40 }

--============================================================================================================
-- 二、晋升 ID 缓存（GameInfoTypes 查询有开销）
--============================================================================================================
HanMeritData.PromMil = {}
HanMeritData.PromWu  = {}
for i = 1, HanMeritData.MIL_MAX do
	HanMeritData.PromMil[i] = GameInfoTypes["PROMOTION_HAN_MIL_" .. i]
end
for i = 1, HanMeritData.WU_MAX do
	HanMeritData.PromWu[i] = GameInfoTypes["PROMOTION_HAN_WU_" .. i]
end

--============================================================================================================
-- 三、精英单位（出生带爵）
--============================================================================================================
HanMeritData.Elite = {}

local function AddElite(t)
	local id = GameInfoTypes[t]
	if id then HanMeritData.Elite[id] = true end
end

AddElite("UNIT_HAN_ELITE_RIDER")
AddElite("UNIT_HAN_ELITE_MECH")
AddElite("UNIT_HAN_XUANNV")
AddElite("UNIT_HAN_CROSSBOWMAN")
for info in GameInfo.Units() do
	if info.Type:sub(1, 11) == "UNIT_ELITE_" then
		AddElite(info.Type)
	end
end

--============================================================================================================
-- 四、单位 ScriptData 读写
--     格式：k=v;k=v;  保留其它 mod 写入的数值键
--============================================================================================================
function HanMeritData.Get(unit)
	local d = {}
	local s = unit:GetScriptData() or ""
	for k, v in s:gmatch("([%w_]+)=(%-?%d+)") do d[k] = tonumber(v) end
	d.MIL  = d.MIL  or 0
	d.PTS  = d.PTS  or 0
	d.WU   = d.WU   or 0
	d.CONV = d.CONV or 0
	return d
end

function HanMeritData.Set(unit, d)
	local keys = {}
	for k in pairs(d) do keys[#keys + 1] = k end
	table.sort(keys)
	local out = {}
	for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. tostring(d[k]) end
	unit:SetScriptData(table.concat(out, ";") .. ";")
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
-- 六、效果汇总
--     数值来源：HanMeritNums（由 SQL/Han_Merit.sql 自动生成），只查表不做文本解析。
--     下面 MilEff / MilEffCum 只负责**原样显示**晋升说明文字，不参与数值计算。
--============================================================================================================

-- 单阶效果原文
function HanMeritData.MilEff(lv)
	if lv <= 0 then return "—" end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. lv .. "_HELP")
end

-- 累计效果原文
function HanMeritData.MilEffCum(lv)
	if lv <= 0 then return "—" end
	local t = {}
	for i = 1, math.min(lv, HanMeritData.MIL_MAX) do
		t[#t + 1] = Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. i .. "_HELP")
	end
	return table.concat(t, "；")
end

--==========================================================================================================================
-- 大汉爵位 · 累计效果汇总（查询式，不解析任何文本）
--
--   数据来源：HanMeritNums（由 SQL/Han_Merit.sql 自动生成）
--   之前这里用正则从中文 HELP 说明里抠数字，英文环境下会全部失配。
--   现在只查表，语言无关。
--==========================================================================================================================

-- 把一条晋升的数值映射成显示片段
local NUM_ROWS = {
	{ col = "MeleeAttackModifier",          key = "攻击",  pct = true  },
	{ col = "MeleeDefenseMod",              key = "防御",  pct = true  },
	{ col = "MovesChange",                  key = "移动",  pct = false },
	{ col = "VisibilityChange",             key = "视野",  pct = false },
	{ col = "MaxHitPointsChange",           key = "生命",  pct = false },
	{ col = "AOEDamageOnKill",              key = "溅射",  pct = false },
	{ col = "HPHealedIfDestroyEnemyGlobal", key = "回血",  pct = false },
	{ col = "IgnoreDamageChance",           key = "免伤",  pct = true  },
	{ col = "AttackFullyHealedMod",         key = "满血",  pct = true  },
	{ col = "AttackBelowEqual50HealthMod",  key = "半血",  pct = true  },
	{ col = "AoEWhileFortified",            key = "驻守",  pct = true  },
}

local FLAG_ROWS = {
	{ col = "IgnoreTerrainDamage", key = "无视地形" },
	{ col = "IgnoreFeatureDamage", key = "无视森林" },
	{ col = "CanCrossMountains",   key = "可穿山"   },
}

-- 汇总某个前缀（MIL_ / WU_）到 lv 级的累计值
local function Accumulate(prefix, lv, maxLv)
	local sum, flags = {}, {}
	for i = 1, math.min(lv, maxLv) do
		local row = HanMeritNums and HanMeritNums[prefix .. i]
		if row then
			for _, r in ipairs(NUM_ROWS) do
				local v = row[r.col]
				if type(v) == "number" and v ~= 0 then
					sum[r.col] = (sum[r.col] or 0) + v
				end
			end
			for _, f in ipairs(FLAG_ROWS) do
				if row[f.col] and row[f.col] ~= 0 then flags[f.col] = true end
			end
		end
	end
	return sum, flags
end

-- 维护费单独处理（SQL 里是负数）
local function MaintenanceSum(prefix, lv, maxLv)
	local n = 0
	for i = 1, math.min(lv, maxLv) do
		local row = HanMeritNums and HanMeritNums[prefix .. i]
		if row and type(row.MaintenanceCost) == "number" then
			n = n + row.MaintenanceCost
		end
	end
	return n
end

local function BuildText(sum, flags, maint)
	local p = {}
	if maint and maint < 0 then p[#p + 1] = "维护费 −" .. (-maint) end
	for _, r in ipairs(NUM_ROWS) do
		local v = sum[r.col]
		if v and v ~= 0 then
			p[#p + 1] = r.key .. "+" .. v .. (r.pct and "%" or "")
		end
	end
	for _, f in ipairs(FLAG_ROWS) do
		if flags[f.col] then p[#p + 1] = f.key end
	end
	return table.concat(p, "  ")
end

-- 累计数值 → 一行文本（爵位面板顶部用）
function HanMeritData.MilSum(lv)
	if lv <= 0 then return "—" end
	local sum, flags = Accumulate("MIL_", lv, HanMeritData.MIL_MAX)
	local maint = MaintenanceSum("MIL_", lv, HanMeritData.MIL_MAX)
	local s = BuildText(sum, flags, maint)
	return s ~= "" and s or "—"
end

-- 累计效果 → 数组（爵位卡网格用）
function HanMeritData.MilEffects(lv)
	if lv <= 0 then return {} end
	local sum, flags = Accumulate("MIL_", lv, HanMeritData.MIL_MAX)
	local maint = MaintenanceSum("MIL_", lv, HanMeritData.MIL_MAX)
	local out = {}
	if maint and maint < 0 then
		out[#out + 1] = { kind = "gold", text = "维护费 −" .. (-maint) }
	end
	for _, r in ipairs(NUM_ROWS) do
		local v = sum[r.col]
		if v and v ~= 0 then
			out[#out + 1] = { kind = r.key, text = r.key .. "+" .. v .. (r.pct and "%" or "") }
		end
	end
	for _, f in ipairs(FLAG_ROWS) do
		if flags[f.col] then
			out[#out + 1] = { kind = "flag", text = f.key }
		end
	end
	return out
end

-- 武功爵：返回条目数组
function HanMeritData.WUItems(lv)
	if lv <= 0 then return {} end
	local sum, flags = Accumulate("WU_", lv, HanMeritData.WU_MAX)
	local maint = MaintenanceSum("WU_", lv, HanMeritData.WU_MAX)
	local out = {}
	if maint and maint < 0 then
		out[#out + 1] = { kind = "gold", text = "维护费 −" .. (-maint) }
	end
	for _, r in ipairs(NUM_ROWS) do
		local v = sum[r.col]
		if v and v ~= 0 then
			out[#out + 1] = { kind = r.key, text = r.key .. "+" .. v .. (r.pct and "%" or "") }
		end
	end
	for _, f in ipairs(FLAG_ROWS) do
		if flags[f.col] then
			out[#out + 1] = { kind = "flag", text = f.key }
		end
	end
	return out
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

-- 已占用的军卫名额：以存活单位的实际 WU 为准。
-- 不依赖 HAN_WEI_USED：该键没有写入者，且单位阵亡后名额必须自然释放。
function HanMeritData.GetWeiUsed()
	local p = Players[Game.GetActivePlayer()]
	if not p then return 0 end
	local n = 0
	for u in p:Units() do
		if not u:IsDead() then
			local d = HanMeritData.Get(u)
			if d and (d.WU or 0) >= 11 then n = n + 1 end
		end
	end
	return n
end

-- 编年：当前纪年序号与点数；数据层未载入时保留安全回退。
function HanMeritData.GetEraIndex()
	if HanChronicleData and HanChronicleData.GetEraIndex then
		return HanChronicleData.GetEraIndex()
	end
	return 0
end

function HanMeritData.GetEraPoints()
	if HanChronicleData and HanChronicleData.GetPoints then
		return HanChronicleData.GetPoints()
	end
	return 0
end

function HanMeritData.GetWeiMax()
	if HanChronicleData and HanChronicleData.GetWeiMax then
		return HanChronicleData.GetWeiMax()
	end
	return HanMeritData.WEI_MAX
end

--============================================================================================================
-- 八、晋升槽位表
--============================================================================================================
HanMeritData.SLOT_PROMOS = {
	"PROMOTION_MOBILITY", "PROMOTION_SHOCK_1", "PROMOTION_DRILL_1", "PROMOTION_MARCH",
	"PROMOTION_BARRAGE_1", "PROMOTION_MEDIC", "PROMOTION_SENTRY", "PROMOTION_MARCH",
	"PROMOTION_MARCH", "PROMOTION_COVER_1", "PROMOTION_WOODSMAN",
	"PROMOTION_ALTITUDE_TRAINING",
}

HanMeritData.WU_PROMOS = {
	move = "PROMOTION_MOBILITY", attack = "PROMOTION_SHOCK_1",
	defense = "PROMOTION_DRILL_1", hp = "PROMOTION_MARCH",
	heal = "PROMOTION_MEDIC", sight = "PROMOTION_SENTRY",
	dr = "PROMOTION_COVER_1", immune = "PROMOTION_COVER_1",
	hold = "PROMOTION_DRILL_1", other = "PROMOTION_MOBILITY",
}

print("[Han] MeritData loaded: MIL_MAX=" .. HanMeritData.MIL_MAX
	.. " WU_MAX=" .. HanMeritData.WU_MAX
	.. " promoTip=" .. tostring(HanMeritData.PromMil[1]))
