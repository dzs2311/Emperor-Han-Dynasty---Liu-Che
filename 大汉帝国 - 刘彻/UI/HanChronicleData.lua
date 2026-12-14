--[[
汉 MOD 编年数据层草案（Lua 5.1，UTF-8 无 BOM）

加载与共享：
- 可由多个 InGameUIAddin 分别 include。每个 Addin 的 Lua 状态各自持有本表，
  实际计数通过 Players[Game.GetActivePlayer()] 的 ScriptData 共享。
- 不在加载阶段访问 GameInfoTypes、Players、GameInfo 或玩家对象。

文本：
- name 仅为 ASCII 拼音调试名；界面显示必须使用 nameKey/historyKey/policyKey，
  再交给 ConvertTextKey 转换，不在本数据层硬编码中文年号、纪事或政策文本。
- wei 为可继续调整的军卫名额草案值。

计数与计分：
- ScriptData 使用 HANCHRON=WAR_HOU=1,WAR_CITY=2,...; 键段。
- 重写该键段时保留 HANHOU 等其它字段；引擎读写均以 pcall 保护。
- COUNTER_DEFS 的 cap 是“计入点数的次数上限”，不是存储截断上限。
  原始次数始终保留，因此 SVC_WONDER 前 45 次每次 1 点，超出后每次 0.3 点。

编年点数：
- GetMeritPoints() = 战功 + 事功。
- GetPoints() = GetMeritPoints()；纪年与科技时代完全脱钩，不再有时代保底。
- GetEraFloor() 仅为旧调用兼容保留，恒返回 0，不再参与进度计算。

侯国：
- 正常编年侯国最多 6 个，另加期门 1 个；最终上限 7 = 编年 6 + 期门 1。
]]

HanChronicleData = {}

local ERAS = {
	{
		name = "Jianyuan",
		nameKey = "TXT_KEY_HAN_CHRON_ERA_0",
		threshold = 0,
		eraType = "ERA_ANCIENT",
		historyKey = "TXT_KEY_HAN_CHRON_HIST_0",
		policyKey = "TXT_KEY_HAN_CHRON_POLICY_0",
		wei = 1,
		wu = nil,
		hou = false,
	},
	{
		name = "Yuanguang",
		nameKey = "TXT_KEY_HAN_CHRON_ERA_1",
		threshold = 24,
		eraType = "ERA_CLASSICAL",
		historyKey = "TXT_KEY_HAN_CHRON_HIST_1",
		policyKey = "TXT_KEY_HAN_CHRON_POLICY_1",
		wei = 2,
		wu = 8,
		hou = false,
	},
	{
		name = "Yuanshuo",
		nameKey = "TXT_KEY_HAN_CHRON_ERA_2",
		threshold = 42,
		eraType = "ERA_MEDIEVAL",
		historyKey = "TXT_KEY_HAN_CHRON_HIST_2",
		policyKey = "TXT_KEY_HAN_CHRON_POLICY_2",
		wei = 3,
		wu = 9,
		hou = true,
	},
	{
		name = "Yuanshou",
		nameKey = "TXT_KEY_HAN_CHRON_ERA_3",
		threshold = 60,
		eraType = "ERA_RENAISSANCE",
		historyKey = "TXT_KEY_HAN_CHRON_HIST_3",
		policyKey = "TXT_KEY_HAN_CHRON_POLICY_3",
		wei = 4,
		wu = 10,
		hou = true,
	},
	{
		name = "Yuanding",
		nameKey = "TXT_KEY_HAN_CHRON_ERA_4",
		threshold = 80,
		eraType = "ERA_INDUSTRIAL",
		historyKey = "TXT_KEY_HAN_CHRON_HIST_4",
		policyKey = "TXT_KEY_HAN_CHRON_POLICY_4",
		wei = 5,
		wu = 11,
		hou = true,
	},
	{
		name = "Yuanfeng",
		nameKey = "TXT_KEY_HAN_CHRON_ERA_5",
		threshold = 102,
		eraType = "ERA_MODERN",
		historyKey = "TXT_KEY_HAN_CHRON_HIST_5",
		policyKey = "TXT_KEY_HAN_CHRON_POLICY_5",
		wei = 6,
		wu = nil,
		hou = true,
	},
	{
		name = "Taichu",
		nameKey = "TXT_KEY_HAN_CHRON_ERA_6",
		threshold = 120,
		eraType = "ERA_WORLDWAR",
		historyKey = "TXT_KEY_HAN_CHRON_HIST_6",
		policyKey = "TXT_KEY_HAN_CHRON_POLICY_6",
		wei = 7,
		wu = nil,
		hou = true,
	},
	{
		name = "Tianhan",
		nameKey = "TXT_KEY_HAN_CHRON_ERA_7",
		threshold = 140,
		eraType = "ERA_POSTMODERN",
		historyKey = "TXT_KEY_HAN_CHRON_HIST_7",
		policyKey = "TXT_KEY_HAN_CHRON_POLICY_7",
		wei = 8,
		wu = nil,
		hou = true,
	},
	{
		name = "Taishi",
		nameKey = "TXT_KEY_HAN_CHRON_ERA_8",
		threshold = 160,
		eraType = "ERA_INFORMATION",
		historyKey = "TXT_KEY_HAN_CHRON_HIST_8",
		policyKey = "TXT_KEY_HAN_CHRON_POLICY_8",
		wei = 9,
		wu = nil,
		hou = false,
	},
	{
		name = "Zhenghe",
		nameKey = "TXT_KEY_HAN_CHRON_ERA_9",
		threshold = 180,
		eraType = nil,
		historyKey = "TXT_KEY_HAN_CHRON_HIST_9",
		policyKey = "TXT_KEY_HAN_CHRON_POLICY_9",
		wei = 10,
		wu = nil,
		hou = false,
	},
	{
		name = "Houyuan",
		nameKey = "TXT_KEY_HAN_CHRON_ERA_10",
		threshold = 208,
		eraType = "ERA_FUTURE",
		historyKey = "TXT_KEY_HAN_CHRON_HIST_10",
		policyKey = "TXT_KEY_HAN_CHRON_POLICY_10",
		wei = 11,
		wu = nil,
		hou = false,
	},
}

HanChronicleData.ERAS = ERAS

local COUNTER_ORDER = {
	"WAR_HOU",
	"WAR_CITY",
	"WAR_ELITE",
	"WAR_LEVEL",
	"SVC_WONDER",
	"SVC_NWONDER",
	"SVC_ALLY",
	"SVC_GP",
	"SVC_CITY",
	"SVC_EVENT",
}

local COUNTER_DEFS = {
	WAR_HOU = { points = 4, cap = 7 },
	WAR_CITY = { points = 1, cap = 30 },
	WAR_ELITE = { points = 2, cap = 20 },
	WAR_LEVEL = { points = 1, cap = 40 },
	SVC_WONDER = { points = 1, cap = 45, overflowPoints = 0.3 },
	SVC_NWONDER = { points = 0.5, cap = 12 },
	SVC_ALLY = { points = 1, cap = 16 },
	SVC_GP = { points = 1, cap = 25 },
	SVC_CITY = { points = 1, cap = 12 },
	-- 事件共 53 条；cap 是次数上限，必须 ≥ 53 否则后面的条目完全不计。
	-- points 由 1 降到 0.5，使事功满值仍约 26.5，总功勋 262 → 268.5，
	-- 末代阈值 208 的占比 79.4% → 77.5%，阈值无需调整。
	SVC_EVENT = { points = 0.5, cap = 53 },
}

HanChronicleData.COUNTER_ORDER = COUNTER_ORDER
HanChronicleData.COUNTER_DEFS = COUNTER_DEFS

-- 战功 / 事功的**理论满值**（cap × points），供 UI 画进度条分母。
-- UI 不写死数字：以后调整 COUNTER_DEFS 不用再改界面。
-- 注意 SVC_WONDER 的 overflowPoints 属于溢出奖励，不计入本满值。
local function maxPointsByPrefix(prefix)
	local t = 0
	for k, d in pairs(COUNTER_DEFS) do
		if string.sub(k, 1, #prefix) == prefix then
			t = t + d.cap * d.points
		end
	end
	return t
end

function HanChronicleData.GetMaxWarPoints() return maxPointsByPrefix("WAR_") end
function HanChronicleData.GetMaxServicePoints() return maxPointsByPrefix("SVC_") end
function HanChronicleData.GetMaxMeritPoints()
	return HanChronicleData.GetMaxWarPoints() + HanChronicleData.GetMaxServicePoints()
end

local SCRIPT_PREFIX = "HANCHRON="
local ALLY_PREFIX = "HANCHRON_ALLIES="
local HOU_MASK_PREFIX = "HANCHRON_HOUMASK="
local MIGRATION2_PREFIX = "HANCHRON_MIGRATED2="
local MIGRATION_PREFIX = "HANCHRON_MIGRATED="
local ERA_PREFIX = "HANCHRON_ERA="
local MAX_WU_LEVEL = 11

local function NewZeroCounters()
	local counters = {}
	for i = 1, #COUNTER_ORDER do
		counters[COUNTER_ORDER[i]] = 0
	end
	return counters
end

local function CleanNumber(value)
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	if value == math.huge or value == -math.huge then
		return 0
	end
	if value < 0 then
		return 0
	end
	return value
end

-- 通用键段定位：只认段首或分号后的键名。
local function FindSegment(data, prefix)
	local searchFrom = 1
	while true do
		local segmentStart = string.find(data, prefix, searchFrom, true)
		if segmentStart == nil then return nil end
		if segmentStart == 1 or string.sub(data, segmentStart - 1, segmentStart - 1) == ";" then
			local valueStart = segmentStart + #prefix
			local semicolon = string.find(data, ";", valueStart, true)
			return segmentStart, semicolon or #data, valueStart, (semicolon and semicolon - 1 or #data)
		end
		searchFrom = segmentStart + 1
	end
end

local function FindChronicleSegment(data)
	return FindSegment(data, SCRIPT_PREFIX)
end

local function ParseCounters(data)
	local counters = NewZeroCounters()
	if type(data) ~= "string" then
		return counters
	end

	local segmentStart, _, valueStart, valueEnd = FindChronicleSegment(data)
	if segmentStart == nil then
		return counters
	end

	local payload = string.sub(data, valueStart, valueEnd)
	for entry in string.gmatch(payload .. ",", "(.-),") do
		local equals = string.find(entry, "=", 1, true)
		if equals ~= nil then
			local key = string.sub(entry, 1, equals - 1)
			local value = tonumber(string.sub(entry, equals + 1))
			if COUNTER_DEFS[key] ~= nil and value ~= nil then
				counters[key] = CleanNumber(value)
			end
		end
	end
	return counters
end

local function SerializeCounters(counters)
	local fields = {}
	for i = 1, #COUNTER_ORDER do
		local key = COUNTER_ORDER[i]
		local value = CleanNumber(counters[key])
		fields[i] = key .. "=" .. tostring(value)
	end
	return SCRIPT_PREFIX .. table.concat(fields, ",") .. ";"
end

local function ReplaceSegment(data, prefix, segment)
	local segmentStart, segmentEnd = FindSegment(data, prefix)
	if segmentStart ~= nil then
		return string.sub(data, 1, segmentStart - 1) .. segment .. string.sub(data, segmentEnd + 1)
	end
	if data ~= "" and string.sub(data, -1) ~= ";" then data = data .. ";" end
	return data .. segment
end

local function ReplaceChronicleSegment(data, segment)
	return ReplaceSegment(data, SCRIPT_PREFIX, segment)
end

local function SafeReadScriptData()
	local ok, data = pcall(function()
		local player = Players[Game.GetActivePlayer()]
		if player == nil then
			return nil
		end
		local value = player:GetScriptData()
		if value == nil then
			return ""
		end
		return value
	end)
	if not ok or type(data) ~= "string" then
		return false, ""
	end
	return true, data
end

local function SafeWriteScriptData(data)
	local ok, written = pcall(function()
		local player = Players[Game.GetActivePlayer()]
		if player == nil then
			return false
		end
		player:SetScriptData(data)
		return true
	end)
	return ok and written == true
end

local function ReadCounterState()
	local counters = NewZeroCounters()
	local ok, data = SafeReadScriptData()
	if ok then
		counters = ParseCounters(data)
	end
	return counters, data, ok
end

local function SaveCounterState(counters, originalData)
	local newData = ReplaceChronicleSegment(originalData, SerializeCounters(counters))
	return SafeWriteScriptData(newData)
end

function HanChronicleData.GetCounters()
	local counters = ReadCounterState()
	return counters
end

-- 这些键已有专属记录（爵位晋升 M、编年事件 E），不再重复记功勋
local MERIT_LOG_SKIP = { WAR_LEVEL = true, SVC_EVENT = true }

-- silent = true 时不写年表（调试按钮用：调试不该写正史）
function HanChronicleData.AddCounter(key, n, ctx, silent)
	if COUNTER_DEFS[key] == nil then
		return nil
	end

	local delta = n
	if delta == nil then
		delta = 1
	end
	delta = tonumber(delta)
	if delta == nil or delta ~= delta or delta == math.huge or delta == -math.huge then
		return nil
	end

	local counters, data, ok = ReadCounterState()
	if not ok then
		return nil
	end
	counters[key] = CleanNumber(counters[key] + delta)
	if not SaveCounterState(counters, data) then
		return nil
	end

	-- 功勋增加时记入年表（爵位/事件已有专属记录，跳过）
	if delta > 0 and not silent and not MERIT_LOG_SKIP[key] then
		pcall(function() HanChronicleData.NoteMerit(key, ctx) end)
	end

	HanChronicleData.NotifyChanged()
	return counters[key]
end

function HanChronicleData.ResetCounters()
	local counters, data, ok = ReadCounterState()
	if not ok then
		return false
	end
	counters = NewZeroCounters()
	if not SaveCounterState(counters, data) then
		return false
	end
	HanChronicleData.NotifyChanged()
	return true
end

-- 奇观计数口径统一为「由当前玩家原始建成」。
--   国家奇观按 MaxPlayerInstances 分类会误含皇宫，显式排除。
local function OwnedBuildingType(city, row, ownerID)
	if not city:IsHasBuilding(row.ID) then return nil end
	if row.BuildingClass == "BUILDINGCLASS_PALACE" then return nil end
	local cls = GameInfo.BuildingClasses[row.BuildingClass]
	if not cls then return nil end
	local global = (cls.MaxGlobalInstances or 0) == 1
	local national = (cls.MaxPlayerInstances or 0) == 1
	if not global and not national then return nil end
	if city.GetBuildingOriginalOwner and city:GetBuildingOriginalOwner(row.ID) ~= ownerID then
		return nil
	end
	return global and "WORLD" or "NATIONAL"
end

local function ScanOwnedWonders(p)
	local nWonder, nNWonder = 0, 0
	local namesW, namesN = {}, {}
	local ok = pcall(function()
		local ids = WonderIds()
		for c in p:Cities() do
			for _, id in ipairs(ids.gw) do
				if c:IsHasBuilding(id)
					and (not c.GetBuildingOriginalOwner or c:GetBuildingOriginalOwner(id) == p:GetID()) then
					nWonder = nWonder + 1
					namesW[#namesW + 1] = Locale.Lookup(GameInfo.Buildings[id].Description)
				end
			end
			for _, id in ipairs(ids.gn) do
				if c:IsHasBuilding(id)
					and (not c.GetBuildingOriginalOwner or c:GetBuildingOriginalOwner(id) == p:GetID()) then
					nNWonder = nNWonder + 1
					namesN[#namesN + 1] = Locale.Lookup(GameInfo.Buildings[id].Description)
				end
			end
		end
	end)
	return ok, nWonder, nNWonder, namesW, namesN
end

-- 同一城邦首次与当前玩家结盟才计 1 点；失去后重新结盟不重复计。
-- 旧档迁移：只从可可靠扫描的状态建立基准，不臆造历史事件。
function HanChronicleData.MigrateLegacy()
	local counters, data, ok = ReadCounterState()
	if not ok then return false end
	if FindSegment(data, MIGRATION_PREFIX) then return false end
	local p = Players[Game.GetActivePlayer()]
	if not p then return false end
	local houCount, mask = 0, 0
	local seg = (p:GetScriptData() or ""):match("HANHOU=([^;]*)") or ""
	for part in seg:gmatch("([^|]+)") do
		local slot = tonumber(part:match("^(%d+),"))
		if slot and slot >= 1 and slot <= 7 then
			houCount = houCount + 1
			mask = mask + 2 ^ slot
		end
	end
	counters.WAR_HOU = houCount
	local allyCount = 0
	local allies = {}
	for i = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
		local minor = Players[i]
		if minor and minor:IsMinorCiv() and minor:IsAlive()
			and minor:GetAlly() == p:GetID() then
			allyCount = allyCount + 1
			allies[#allies + 1] = tostring(i)
		end
	end
	counters.SVC_ALLY = allyCount
	for u in p:Units() do
		if not u:IsDead() then
			local d = HanMeritData and HanMeritData.Get and HanMeritData.Get(u)
			if d then counters.WAR_LEVEL = counters.WAR_LEVEL + math.min(d.MIL or 0, 11) end
		end
	end
	for c in p:Cities() do
		if not c:IsOriginalCapital() and c:GetOriginalOwner() == p:GetID() then
			counters.SVC_CITY = counters.SVC_CITY + 1
		end
	end
	local _, nWonder, nNWonder = ScanOwnedWonders(p)
	counters.SVC_WONDER = nWonder
	counters.SVC_NWONDER = nNWonder
	data = ReplaceChronicleSegment(data, SerializeCounters(counters))
	data = ReplaceSegment(data, HOU_MASK_PREFIX, HOU_MASK_PREFIX .. tostring(mask) .. ";")
	data = ReplaceSegment(data, ALLY_PREFIX, ALLY_PREFIX .. table.concat(allies, ",") .. ";")
	data = ReplaceSegment(data, MIGRATION_PREFIX, MIGRATION_PREFIX .. "1;")
	local written = SafeWriteScriptData(data)
	if written then HanChronicleData.NotifyChanged() end
	return written
end

function HanChronicleData.ResetEraNotice()
	local p = Players[Game.GetActivePlayer()]
	if not p then return false end
	local data = p:GetScriptData() or ""
	data = ReplaceSegment(data, ERA_PREFIX, ERA_PREFIX .. "-1;")
	p:SetScriptData(data)
	return true
end

-- 旧档去重段补全：早期版本只要已有计数段就标迁移完成，却没有建立掩码/盟友表。
-- 这里只补缺，不重建战功，避免把迁移误当作额外得分。
function HanChronicleData.MigrateLegacyV2()
	local p = Players[Game.GetActivePlayer()]
	if not p then return false end
	local data = p:GetScriptData() or ""
	if FindSegment(data, MIGRATION2_PREFIX) then return false end

	local houMask = 0
	local seg = data:match("HANHOU=([^;]*)") or ""
	for part in seg:gmatch("([^|]+)") do
		local slot = tonumber(part:match("^(%d+),"))
		if slot and slot >= 1 and slot <= 7 then houMask = houMask + 2 ^ slot end
	end
	local allies = {}
	for i = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
		local minor = Players[i]
		if minor and minor:IsMinorCiv() and minor:IsAlive()
			and minor:GetAlly() == p:GetID() then
			allies[#allies + 1] = tostring(i)
		end
	end

	data = ReplaceSegment(data, HOU_MASK_PREFIX, HOU_MASK_PREFIX .. tostring(houMask) .. ";")
	data = ReplaceSegment(data, ALLY_PREFIX, ALLY_PREFIX .. table.concat(allies, ",") .. ";")
	data = ReplaceSegment(data, MIGRATION2_PREFIX, MIGRATION2_PREFIX .. "1;")
	return SafeWriteScriptData(data)
end

-- 奇观建筑 ID 白名单（首次使用时构建一次）
--   全量遍历建筑是 城市数 × 280 次 IsHasBuilding（30 城 ≈ 8400 次），
--   只取奇观类可降到 1/4 以下。白名单是静态数据，缓存即可。
local g_WonderIds = nil
local function WonderIds()
	if g_WonderIds then return g_WonderIds end
	local gw, gn = {}, {}
	for row in GameInfo.Buildings() do
		local cls = GameInfo.BuildingClasses[row.BuildingClass]
		if cls and row.BuildingClass ~= "BUILDINGCLASS_PALACE" then
			if (cls.MaxGlobalInstances or 0) == 1 then
				gw[#gw + 1] = row.ID
			elseif (cls.MaxPlayerInstances or 0) == 1 then
				gn[#gn + 1] = row.ID
			end
		end
	end
	g_WonderIds = { gw = gw, gn = gn }
	return g_WonderIds
end

-- 把奇观/国家奇观计数与「城市实际拥有」对齐（只增不减）
--   必要性：IGE 等工具直接用 SetNumRealBuilding 加建筑，不触发 CityConstructed，
--           纯事件计数会漏。这里按状态扫描补齐，任何来源加的奇观都能算上。
--   只增不减：奇观被拆或城市易主时不回退，避免玩家点数因意外丢失。
--   调用时机：仅读档与手动「同步奇观」，不放进每回合，例行开销为零。
function HanChronicleData.SyncWonders()
	local p = Players[Game.GetActivePlayer()]
	if not p then return false end

	local ids = WonderIds()   -- 保持缓存初始化，分类仍按原始建成者过滤
	local ok, nWonder, nNWonder, namesW, namesN = ScanOwnedWonders(p)
	if not ok then return false end

	local counters, data, rok = ReadCounterState()
	if not rok then return false end

	local dW = nWonder - (counters.SVC_WONDER or 0)
	local dN = nNWonder - (counters.SVC_NWONDER or 0)
	if dW <= 0 and dN <= 0 then return true end

	counters.SVC_WONDER = nWonder
	counters.SVC_NWONDER = nNWonder
	if not SaveCounterState(counters, data) then return false end

	-- 落盘成功后再记年表，避免存档与记录不一致
	-- 新增的奇观取名字列表末尾 dW / dN 个（遍历顺序稳定，新增项在尾部）
	local nW = #namesW
	for i = 1, dW do
		local nm = namesW[nW - dW + i] or ""
		pcall(function() HanChronicleData.NoteMerit("SVC_WONDER", nm) end)
	end
	local nN = #namesN
	for i = 1, dN do
		local nm = namesN[nN - dN + i] or ""
		pcall(function() HanChronicleData.NoteMerit("SVC_NWONDER", nm) end)
	end

	HanChronicleData.NotifyChanged()
	return true
end

-- 自建城计数同理对齐（IGE 建城不触发 PlayerCityFounded）
function HanChronicleData.SyncCities()
	local p = Players[Game.GetActivePlayer()]
	if not p then return false end
	local n = 0
	local cityNames = {}
	local ok = pcall(function()
		for c in p:Cities() do
			if not c:IsOriginalCapital() and c:GetOriginalOwner() == p:GetID() then
				n = n + 1
				cityNames[#cityNames + 1] = c:GetName()
			end
		end
	end)
	if not ok then return false end

	local counters, data, rok = ReadCounterState()
	if not rok then return false end
	if n <= counters.SVC_CITY then return true end
	local dC = n - (counters.SVC_CITY or 0)
	counters.SVC_CITY = n
	if not SaveCounterState(counters, data) then return false end
	local nc = #cityNames
	for i = 1, dC do
		local nm = cityNames[nc - dC + i] or ""
		pcall(function() HanChronicleData.NoteMerit("SVC_CITY", nm) end)
	end
	HanChronicleData.NotifyChanged()
	return true
end

-- 逐项贡献明细：返回两个数组，每项 { key, count, points }
--   给详情面板显示「这些点到底从哪来」，count 是原始次数（可能超上限）
local WAR_ORDER = { "WAR_HOU", "WAR_CITY", "WAR_ELITE", "WAR_LEVEL" }
local SVC_ORDER = { "SVC_WONDER", "SVC_NWONDER", "SVC_ALLY",
                    "SVC_GP", "SVC_CITY", "SVC_EVENT" }

local function Contribution(counters, order)
	local out = {}
	for i = 1, #order do
		local key = order[i]
		local def = COUNTER_DEFS[key]
		local cnt = counters[key] or 0
		local pts = 0
		if key == "SVC_WONDER" then
			pts = math.min(cnt, def.cap) * def.points
				+ math.max(cnt - def.cap, 0) * def.overflowPoints
		else
			pts = math.min(cnt, def.cap) * def.points
		end
		out[#out + 1] = { key = key, count = cnt, points = pts }
	end
	return out
end

function HanChronicleData.GetWarBreakdown()
	return Contribution(HanChronicleData.GetCounters(), WAR_ORDER)
end

function HanChronicleData.GetServiceBreakdown()
	return Contribution(HanChronicleData.GetCounters(), SVC_ORDER)
end

-- 每个侯位终身只计一次封侯战功，褫夺后重封不重复计。
function HanChronicleData.RecordEnfeoffment(slot, houName)
	if type(slot) ~= "number" or slot < 1 or slot > 7 then return false end
	local counters, data, ok = ReadCounterState()
	if not ok then return false end
	local _, _, vs, ve = FindSegment(data, HOU_MASK_PREFIX)
	local mask = vs and tonumber(string.sub(data, vs, ve)) or 0
	local bit = 2 ^ slot
	if math.floor(mask / bit) % 2 == 1 then return false end
	mask = mask + bit
	counters.WAR_HOU = counters.WAR_HOU + 1
	data = ReplaceChronicleSegment(data, SerializeCounters(counters))
	data = ReplaceSegment(data, HOU_MASK_PREFIX, HOU_MASK_PREFIX .. tostring(mask) .. ";")
	if not SafeWriteScriptData(data) then return false end
	pcall(function() HanChronicleData.NoteMerit("WAR_HOU", houName or "") end)
	HanChronicleData.NotifyChanged()
	return true
end

function HanChronicleData.RecordAlliance(iMinor)
	if type(iMinor) ~= "number" then return false end
	local counters, data, ok = ReadCounterState()
	if not ok then return false end
	local _, _, vs, ve = FindSegment(data, ALLY_PREFIX)
	local payload = vs and string.sub(data, vs, ve) or ""
	local token = "," .. tostring(iMinor) .. ","
	if string.find("," .. payload .. ",", token, 1, true) then return false end
	counters.SVC_ALLY = counters.SVC_ALLY + 1
	data = ReplaceChronicleSegment(data, SerializeCounters(counters))
	local ids = (payload == "" and "" or payload .. ",") .. tostring(iMinor)
	data = ReplaceSegment(data, ALLY_PREFIX, ALLY_PREFIX .. ids .. ";")
	if not SafeWriteScriptData(data) then return false end
	local minorName = ""
	pcall(function() minorName = Players[iMinor]:GetName() end)
	pcall(function() HanChronicleData.NoteMerit("SVC_ALLY", minorName) end)
	HanChronicleData.NotifyChanged()
	return true
end

function HanChronicleData.GetWarPoints()
	local counters = HanChronicleData.GetCounters()
	return math.min(counters.WAR_HOU, COUNTER_DEFS.WAR_HOU.cap) * COUNTER_DEFS.WAR_HOU.points
		+ math.min(counters.WAR_CITY, COUNTER_DEFS.WAR_CITY.cap) * COUNTER_DEFS.WAR_CITY.points
		+ math.min(counters.WAR_ELITE, COUNTER_DEFS.WAR_ELITE.cap) * COUNTER_DEFS.WAR_ELITE.points
		+ math.min(counters.WAR_LEVEL, COUNTER_DEFS.WAR_LEVEL.cap) * COUNTER_DEFS.WAR_LEVEL.points
end

function HanChronicleData.GetServicePoints()
	local counters = HanChronicleData.GetCounters()
	local wonders = math.min(counters.SVC_WONDER, COUNTER_DEFS.SVC_WONDER.cap)
		* COUNTER_DEFS.SVC_WONDER.points
	wonders = wonders + math.max(counters.SVC_WONDER - COUNTER_DEFS.SVC_WONDER.cap, 0)
		* COUNTER_DEFS.SVC_WONDER.overflowPoints

	return wonders
		+ math.min(counters.SVC_NWONDER, COUNTER_DEFS.SVC_NWONDER.cap) * COUNTER_DEFS.SVC_NWONDER.points
		+ math.min(counters.SVC_ALLY, COUNTER_DEFS.SVC_ALLY.cap) * COUNTER_DEFS.SVC_ALLY.points
		+ math.min(counters.SVC_GP, COUNTER_DEFS.SVC_GP.cap) * COUNTER_DEFS.SVC_GP.points
		+ math.min(counters.SVC_CITY, COUNTER_DEFS.SVC_CITY.cap) * COUNTER_DEFS.SVC_CITY.points
		+ math.min(counters.SVC_EVENT, COUNTER_DEFS.SVC_EVENT.cap) * COUNTER_DEFS.SVC_EVENT.points
end

-- 仅为旧调用兼容保留；纪年与科技时代已脱钩，不再提供保底。
function HanChronicleData.GetEraFloor()
	return 0
end

function HanChronicleData.GetMeritPoints()
	return HanChronicleData.GetWarPoints() + HanChronicleData.GetServicePoints()
end

function HanChronicleData.GetPoints()
	return HanChronicleData.GetMeritPoints()
end

function HanChronicleData.GetEraIndex()
	local points = HanChronicleData.GetPoints()
	local index = 0
	for i = 1, #ERAS do
		if points >= ERAS[i].threshold then
			index = i - 1
		else
			break
		end
	end
	return index
end

--==========================================================================================================================
-- 改元检测
--   每次计分或刷新时比对「上次记录的纪年」与「当前纪年」，
--   变大则触发 LuaEvents.HanChronicle_EraChanged(新纪年索引)。
--   记录存在 ScriptData 的 HANCHRON_ERA 段里，读档后仍能正确比较。
--==========================================================================================================================

local function ReadLastEra()
	local p = Players[Game.GetActivePlayer()]
	if not p then return -1 end
	local data = p:GetScriptData() or ""
	-- FindSegment 返回 4 个值：segmentStart, segmentEnd, valueStart, valueEnd
	local _, _, vs, ve = FindSegment(data, ERA_PREFIX)
	if not vs then return -1 end
	local v = tonumber(string.sub(data, vs, ve))
	return v or -1
end

local function WriteLastEra(idx)
	local p = Players[Game.GetActivePlayer()]
	if not p then return end
	local data = p:GetScriptData() or ""
	data = ReplaceSegment(data, ERA_PREFIX, ERA_PREFIX .. tostring(idx) .. ";")
	p:SetScriptData(data)
end

-- 检查并触发改元；返回是否发生了改元
function HanChronicleData.CheckEraChange()
	local cur = HanChronicleData.GetEraIndex()
	local last = ReadLastEra()

	-- 首次运行：只记录，不弹窗（避免读档时误弹）
	if last < 0 then
		WriteLastEra(cur)
		return false
	end

	if cur > last then
		WriteLastEra(cur)
		LuaEvents.HanChronicle_EraChanged(cur)
		-- 改元是编年里最重的一次反馈，给一个明确的声音
		pcall(function() Events.AudioPlay2DSound("AS2D_INTERFACE_NEW_ERA") end)
		return true
	end

	-- 这里保存的是“最高已通知纪年”，不是当前纪年。
	-- 回退时不要写低，否则再次达到原纪年会重复弹窗。
	return false
end

function HanChronicleData.GetEra()
	return ERAS[HanChronicleData.GetEraIndex() + 1]
end

function HanChronicleData.GetNextEra()
	return ERAS[HanChronicleData.GetEraIndex() + 2]
end

function HanChronicleData.GetProgress()
	local points = HanChronicleData.GetPoints()
	local era = HanChronicleData.GetEra()
	local nextEra = HanChronicleData.GetNextEra()
	local currentThreshold = era.threshold
	if nextEra == nil then
		return points, currentThreshold, nil, 1
	end

	local nextThreshold = nextEra.threshold
	local progress = (points - currentThreshold) / (nextThreshold - currentThreshold)
	progress = math.max(0, math.min(1, progress))
	return points, currentThreshold, nextThreshold, progress
end

function HanChronicleData.GetWeiMax()
	return HanChronicleData.GetEra().wei
end

function HanChronicleData.GetNormalHouCount()
	local count = 0
	local lastReached = HanChronicleData.GetEraIndex() + 1
	for i = 1, lastReached do
		if ERAS[i].hou == true then
			count = count + 1
		end
	end
	return count
end

function HanChronicleData.GetTotalHouCap()
	return HanChronicleData.GetNormalHouCount() + 1
end

local function FindWuEra(level)
	for i = 1, #ERAS do
		if ERAS[i].wu == level then
			return ERAS[i]
		end
	end
	return nil
end

function HanChronicleData.CanBuyWu(level)
	if type(level) ~= "number" or level ~= level then
		return false
	end
	if level < 8 then
		return true
	end
	if level > MAX_WU_LEVEL or level ~= math.floor(level) then
		return false
	end

	local era = FindWuEra(level)
	if era == nil then
		return false
	end
	return HanChronicleData.GetPoints() >= era.threshold
end

-- 返回门槛点数与可本地化的纪年 nameKey；无门槛或非法等级时名称为 nil。
function HanChronicleData.GetWuRequirement(level)
	if type(level) ~= "number" or level ~= level then
		return nil, nil
	end
	if level < 8 then
		return 0, nil
	end
	if level > MAX_WU_LEVEL or level ~= math.floor(level) then
		return nil, nil
	end

	local era = FindWuEra(level)
	if era == nil then
		return nil, nil
	end
	return era.threshold, era.nameKey
end

function HanChronicleData.NotifyChanged()
	-- 先检查改元：若纪年推进，会触发 HanChronicle_EraChanged → 弹窗
	pcall(function() HanChronicleData.CheckEraChange() end)

	local ok = pcall(function()
		if LuaEvents ~= nil and LuaEvents.HanChronicle_Updated ~= nil then
			LuaEvents.HanChronicle_Updated()
		end
	end)
	return ok
end

--==========================================================================================================================
-- 大汉编年 · 年表（事件与功绩按发生顺序）
--
--   存储：HANCHRON_LOG=  条目以 ; 分隔，每条 kind:turn:era:参数
--     E:turn:era:id        编年事件（id 对应 TXT_KEY_HAN_EVT_<id>_POEMNAME/_TITLE）
--     M:turn:era:kind:lv   爵位晋升（kind = MIL / WU，lv = 阶数）
--     S:turn:era:key       其它纪事（key 为文本键后缀）
--
--   为什么存参数而不存显示文本：
--     显示文本一律从 XML 取，换语言不用迁移存档。
--
--   排序：按 turn 升序；同回合按写入顺序（table 是数组，天然稳定）。
--==========================================================================================================================

local LOG_PREFIX = "HANCHRON_LOG="
local LOG_MAX = 200          -- 上限，避免存档无限膨胀

local function ActivePlayer()
	return Players[Game.GetActivePlayer()]
end

local function FindValue(data, prefix)
	local from = 1
	while true do
		local a, b = string.find(data, prefix, from, true)
		if not a then return nil end
		if a == 1 or string.sub(data, a - 1, a - 1) == ";" then
			local vs = b + 1
			local e = string.find(data, ";", vs, true) or (#data + 1)
			return string.sub(data, vs, e - 1)
		end
		from = b + 1
	end
end

local function ReplaceValue(data, prefix, value)
	local from = 1
	while true do
		local a, b = string.find(data, prefix, from, true)
		if not a then break end
		if a == 1 or string.sub(data, a - 1, a - 1) == ";" then
			local vs = b + 1
			local e = string.find(data, ";", vs, true) or (#data + 1)
			return string.sub(data, 1, a - 1) .. prefix .. value
				.. ";" .. string.sub(data, e + 1)
		end
		from = b + 1
	end
	if data ~= "" and string.sub(data, -1) ~= ";" then data = data .. ";" end
	return data .. prefix .. value .. ";"
end

-- 当前纪年索引（失败时 0）
local function CurEra()
	local ok, v = pcall(function() return HanChronicleData.GetEraIndex() end)
	if ok and type(v) == "number" then return v end
	return 0
end

------------------------------------------------------------------------------------------------------------------------
-- 读
------------------------------------------------------------------------------------------------------------------------
-- 返回 { {kind=, turn=, era=, a=, b=} ... }，按回合升序
function HanChronicleData.GetLog()
	local out = {}
	local p = ActivePlayer()
	if not p then return out end

	local body = FindValue(p:GetScriptData() or "", LOG_PREFIX)
	if not body or body == "" then return out end

	-- 条目用 | 分隔（存档整体用 ; 分段，值内不能再出现 ;）
	for rec in string.gmatch(body, "[^|]+") do
		local kind, turn, era, a, b =
			string.match(rec, "^(%a):(%d+):(%d+):([^:]*):?(.*)$")
		if kind then
			out[#out + 1] = {
				kind = kind,
				turn = tonumber(turn) or 0,
				era = tonumber(era) or 0,
				a = a or "",
				b = b or "",
			}
		end
	end
	return out
end

local function SaveLog(list)
	local p = ActivePlayer()
	if not p then return false end
	local parts = {}
	for _, e in ipairs(list) do
		parts[#parts + 1] = string.format("%s:%d:%d:%s:%s",
			e.kind, e.turn or 0, e.era or 0, e.a or "", e.b or "")
	end
	local ok = pcall(function()
		p:SetScriptData(ReplaceValue(p:GetScriptData() or "",
			LOG_PREFIX, table.concat(parts, "|")))
	end)
	return ok
end

------------------------------------------------------------------------------------------------------------------------
-- 写
------------------------------------------------------------------------------------------------------------------------
-- 通用追加：kind / a / b
function HanChronicleData.AddLog(kind, a, b)
	local p = ActivePlayer()
	if not p then return false end

	local list = HanChronicleData.GetLog()

	-- 去重：事件同 id 只记一次
	if kind == "E" then
		for _, e in ipairs(list) do
			if e.kind == "E" and e.a == a then return true end
		end
	end

	list[#list + 1] = {
		kind = kind or "S",
		turn = Game.GetGameTurn(),
		era = CurEra(),
		-- 存档段以 ; 分隔、条目以 | 分隔、字段以 : 分隔、事件块以 # 终止；
		-- 名称（城市/单位/伟人/奇观）可能来自玩家自定义，必须一并清掉。
		a = tostring(a or ""):gsub("[|:;#=]", " "),
		b = tostring(b or ""):gsub("[|:;#=]", " "),
	}

	-- 超限时丢最早的
	while #list > LOG_MAX do
		table.remove(list, 1)
	end

	return SaveLog(list)
end

-- 事件完成
function HanChronicleData.AddEventLog(id, pts)
	-- b 存本次事件实际产生的功勋（0 = 无，1 = 提前达成奖励），
	-- 长卷直接显示这个值，不再自己推算。
	return HanChronicleData.AddLog("E", id, tostring(tonumber(pts) or 0))
end

-- 爵位晋升
function HanChronicleData.AddMeritLog(kind, lv, ctx)
	-- b 字段同时承载「等级」和「对象名」：lv~ctx（无 ctx 时只写 lv）
	local name = (type(ctx) == "string") and string.gsub(ctx, "[|:]", " ") or ""
	if name ~= "" then
		return HanChronicleData.AddLog("M", kind, tostring(lv) .. "~" .. name)
	end
	return HanChronicleData.AddLog("M", kind, tostring(lv))
end

-- 功勋来源（战功 / 勤务的 10 个计数器）记一笔
--   与爵位晋升（M）、编年事件（E）区分：功勋用 W（战功）/ S（勤务）
function HanChronicleData.NoteMerit(key, ctx)
	if type(key) ~= "string" then return false end
	local kind = (string.sub(key, 1, 4) == "SVC_") and "S" or "W"
	-- ctx = 相关对象名（城市 / 奇观 / 城邦 / 侯国），存进 b 字段供长卷显示
	local name = (type(ctx) == "string") and ctx or ""
	name = string.gsub(name, "[|:]", " ")      -- 存档分隔符不能出现
	return HanChronicleData.AddLog(kind, key, name)
end

-- 清空（调试用）
function HanChronicleData.ResetLog()
	local p = ActivePlayer()
	if not p then return false end
	return pcall(function()
		p:SetScriptData(ReplaceValue(p:GetScriptData() or "", LOG_PREFIX, ""))
	end)
end
