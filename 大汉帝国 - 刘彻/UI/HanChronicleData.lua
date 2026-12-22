--==========================================================================================================================
-- 汉 MOD 编年数据层
--   点数、计数器、层级、盟友、封侯掩码、年表日志存入 MPDLL 的 PlayerChronicle 状态；
--   本文件从 C++ 读取表定义和当前状态，只负责展示与 Lua 事件转发。
--==========================================================================================================================

HanChronicleData = {}

local D = HanChronicleData
local CHRONICLE_TYPE = "HAN_CHRONICLE"

D.CHRONICLE_TYPE = CHRONICLE_TYPE
D.TIERS = {}
D.COUNTER_ORDER = {}
D.COUNTER_DEFS = {}

local TIERS = D.TIERS
local COUNTER_ORDER = D.COUNTER_ORDER
local COUNTER_DEFS = D.COUNTER_DEFS
local _loaded = false

local function ActivePlayer()
	if Game and Game.GetActivePlayer then
		local ok, iPlayer = pcall(function() return Game.GetActivePlayer() end)
		if ok and iPlayer ~= nil and Players[iPlayer] ~= nil then
			return Players[iPlayer]
		end
	end
	if Players and Players[0] ~= nil then return Players[0] end
	return nil
end

local function CleanNumber(value)
	if type(value) ~= "number" or value ~= value then return nil end
	if value == math.huge or value == -math.huge then return nil end
	return value
end

-- 从 MPDLL 读取编年定义和计数器定义。TIERS/COUNTER_DEFS 保持给 UI 直接使用。
function D.EnsureLoaded()
	if _loaded then return true end
	local p = ActivePlayer()
	if not p then return false end
	if not p.GetChronicleTiers or not p.GetChronicleCounterInfos then return false end

	local okT, tiers = pcall(function() return p:GetChronicleTiers(CHRONICLE_TYPE) end)
	local okC, infos = pcall(function() return p:GetChronicleCounterInfos(CHRONICLE_TYPE) end)
	if not okT or type(tiers) ~= "table" or #tiers == 0 then return false end
	if not okC or type(infos) ~= "table" then return false end

	for i = #TIERS, 1, -1 do TIERS[i] = nil end
	for i = #COUNTER_ORDER, 1, -1 do COUNTER_ORDER[i] = nil end
	for k in pairs(COUNTER_DEFS) do COUNTER_DEFS[k] = nil end

	local iPrevHouCap = 0
	for i = 1, #tiers do
		local t = tiers[i]
		local policyKey = nil
		if t.policyType and GameInfo and GameInfo.Policies then
			pcall(function()
				local pInfo = GameInfo.Policies[t.policyType]
				if pInfo then policyKey = pInfo.Description end
			end)
		end
		local iHouCap = t.houCap or 0
		local bHou = iHouCap > iPrevHouCap
		if bHou then iPrevHouCap = iHouCap end
		TIERS[#TIERS + 1] = {
			name = "Era" .. tostring(t.tierOrder),
			nameKey = t.nameKey,
			threshold = t.pointsRequired or 0,
			eraType = nil,
			historyKey = t.historyKey,
			policyKey = policyKey,
			wei = t.weiMax or 0,
			wu = nil,
			hou = bHou,
		}
	end

	for i = 1, #infos do
		local d = infos[i]
		if d.counterType then
			COUNTER_ORDER[#COUNTER_ORDER + 1] = d.counterType
			COUNTER_DEFS[d.counterType] = {
				points = (d.pointsTimes100 or 0) / 100,
				cap = d.cap or 0,
				overflowPoints = (d.overflowPointsTimes100 or 0) / 100,
			}
		end
	end

	_loaded = true
	return true
end

local function maxPointsByPrefix(prefix)
	if not D.EnsureLoaded() then return 0 end
	local t = 0
	for k, d in pairs(COUNTER_DEFS) do
		if string.sub(k, 1, #prefix) == prefix then
			t = t + (d.cap or 0) * (d.points or 0)
		end
	end
	return t
end

function D.GetMaxWarPoints() return maxPointsByPrefix("WAR_") end
function D.GetMaxServicePoints() return maxPointsByPrefix("SVC_") end

function D.GetCounters()
	if not D.EnsureLoaded() then return {} end
	local out = {}
	for i = 1, #COUNTER_ORDER do out[COUNTER_ORDER[i]] = 0 end
	local p = ActivePlayer()
	if not p then return out end
	local ok, infos = pcall(function() return p:GetChronicleCounterInfos(CHRONICLE_TYPE) end)
	if ok and type(infos) == "table" then
		for i = 1, #infos do
			local d = infos[i]
			if d.counterType then out[d.counterType] = d.value or 0 end
		end
	end
	return out
end

local MERIT_LOG_SKIP = { WAR_LEVEL = true, SVC_EVENT = true }

function D.AddCounter(key, n, ctx, silent)
	if not D.EnsureLoaded() then return nil end
	if COUNTER_DEFS[key] == nil then return nil end
	local p = ActivePlayer()
	if not p or not p.AddChronicleCounter then return nil end

	local delta = n
	if delta == nil then delta = 1 end
	delta = CleanNumber(tonumber(delta))
	if delta == nil then return nil end
	delta = math.floor(delta + 0.5)

	local v = p:AddChronicleCounter(CHRONICLE_TYPE, key, delta)
	if v == nil or v < 0 then return nil end
	if delta > 0 and not silent and not MERIT_LOG_SKIP[key] then
		pcall(function() D.NoteMerit(key, ctx) end)
	end
	D.NotifyChanged()
	return v
end

function D.ResetCounters()
	local p = ActivePlayer()
	if not p or not p.ResetChronicleCounters then return false end
	p:ResetChronicleCounters(CHRONICLE_TYPE)
	D.NotifyChanged()
	return true
end

-- 逐项贡献明细：返回数组，每项 { key, count, points }
local function GetBreakdown(prefix)
	local out = {}
	local p = ActivePlayer()
	if not p or not p.GetChronicleBreakdown then return out end
	local ok, entries = pcall(function() return p:GetChronicleBreakdown(CHRONICLE_TYPE, prefix) end)
	if ok and type(entries) == "table" then
		for i = 1, #entries do
			local e = entries[i]
			out[#out + 1] = {
				key = e.key,
				count = e.count or 0,
				points = e.points or 0,
			}
		end
	end
	return out
end

function D.GetWarBreakdown() return GetBreakdown("WAR_") end
function D.GetServiceBreakdown() return GetBreakdown("SVC_") end

local function SumBreakdown(list)
	local total = 0
	for i = 1, #list do total = total + (list[i].points or 0) end
	return total
end

function D.GetWarPoints() return SumBreakdown(D.GetWarBreakdown()) end
function D.GetServicePoints() return SumBreakdown(D.GetServiceBreakdown()) end
function D.GetMeritPoints() return D.GetWarPoints() + D.GetServicePoints() end

function D.GetPoints()
	local p = ActivePlayer()
	if p and p.GetChroniclePoints then
		local ok, v = pcall(function() return p:GetChroniclePoints(CHRONICLE_TYPE) end)
		if ok and type(v) == "number" then return v end
	end
	return D.GetMeritPoints()
end

function D.GetChronicleTierIndex()
	local p = ActivePlayer()
	if p and p.GetChronicleTier then
		local ok, v = pcall(function() return p:GetChronicleTier(CHRONICLE_TYPE) end)
		if ok and type(v) == "number" then return v end
	end
	return 0
end

function D.CheckChronicleTierChange()
	local p = ActivePlayer()
	if not p or not p.CheckChronicleTierChange then return false end
	local ok, changed, newTier = pcall(function() return p:CheckChronicleTierChange(CHRONICLE_TYPE) end)
	if not ok then return false end
	if changed then
		pcall(function()
			if LuaEvents and LuaEvents.HanChronicle_TierChanged then
				LuaEvents.HanChronicle_TierChanged(newTier or 0)
			end
		end)
		pcall(function() Events.AudioPlay2DSound("AS2D_INTERFACE_NEW_ERA") end)
		return true
	end
	return false
end

function D.ResetChronicleTierNotice()
	local p = ActivePlayer()
	if not p or not p.ResetChronicleTierNotice then return false end
	p:ResetChronicleTierNotice(CHRONICLE_TYPE)
	return true
end

function D.GetChronicleTier()
	if not D.EnsureLoaded() then return nil end
	return TIERS[D.GetChronicleTierIndex() + 1]
end

function D.GetNextChronicleTier()
	if not D.EnsureLoaded() then return nil end
	return TIERS[D.GetChronicleTierIndex() + 2]
end

function D.GetWeiMax()
	local p = ActivePlayer()
	if p and p.GetChronicleTierValue then
		local ok, v = pcall(function() return p:GetChronicleTierValue(CHRONICLE_TYPE, "WEI_MAX") end)
		if ok and v and v > 0 then return v end
	end
	local tier = D.GetChronicleTier()
	return tier and tier.wei or 1
end

function D.GetTotalHouCap()
	local p = ActivePlayer()
	if p and p.GetChronicleTierValue then
		local ok, v = pcall(function() return p:GetChronicleTierValue(CHRONICLE_TYPE, "HOU_CAP") end)
		if ok and v and v > 0 then return v end
	end
	local n = 0
	for i = 1, D.GetChronicleTierIndex() + 1 do
		if TIERS[i] and TIERS[i].hou then n = n + 1 end
	end
	return n + 1
end

function D.GetNormalHouCount()
	local total = D.GetTotalHouCap()
	if total and total > 0 then return math.max(0, total - 1) end
	return 0
end

-- 每个侯位终身只计一次封侯战功，褫夺后重封不重复计。
function D.RecordEnfeoffment(slot, houName)
	if type(slot) ~= "number" or slot < 1 or slot > 7 then return false end
	local p = ActivePlayer()
	if not p or not p.RecordChronicleEnfeoffment then return false end
	local ok, added = pcall(function() return p:RecordChronicleEnfeoffment(CHRONICLE_TYPE, slot) end)
	if not ok or not added then return false end
	D.AddCounter("WAR_HOU", 1, houName or "")
	return true
end

function D.RecordAlliance(iMinor)
	if type(iMinor) ~= "number" then return false end
	local p = ActivePlayer()
	if not p or not p.RecordChronicleAlliance then return false end
	local ok, added = pcall(function() return p:RecordChronicleAlliance(CHRONICLE_TYPE, iMinor) end)
	if not ok or not added then return false end
	local minorName = ""
	pcall(function()
		if Players[iMinor] then minorName = Players[iMinor]:GetName() end
	end)
	D.AddCounter("SVC_ALLY", 1, minorName)
	return true
end

function D.GetLog()
	local out = {}
	local p = ActivePlayer()
	if not p or not p.GetChronicleLog then return out end
	local ok, entries = pcall(function() return p:GetChronicleLog(CHRONICLE_TYPE) end)
	if ok and type(entries) == "table" then
		for i = 1, #entries do
			local e = entries[i]
			out[#out + 1] = {
				kind = e.kind or "S",
				turn = e.turn or 0,
				tier = e.tier or 0,
				a = e.a or "",
				b = e.b or "",
			}
		end
	end
	return out
end

function D.AddLog(kind, a, b)
	local p = ActivePlayer()
	if not p or not p.AddChronicleLog then return false end
	local ok, res = pcall(function()
		return p:AddChronicleLog(CHRONICLE_TYPE, tostring(kind or "S"), tostring(a or ""), tostring(b or ""))
	end)
	return ok and res == true
end

function D.AddEventLog(id, pts)
	return D.AddLog("E", id, tostring(tonumber(pts) or 0))
end

function D.AddMeritLog(kind, lv, ctx)
	local name = (type(ctx) == "string") and ctx or ""
	local b = tostring(lv)
	if name ~= "" then b = b .. "~" .. name end
	return D.AddLog("M", kind, b)
end

function D.NoteMerit(key, ctx)
	if type(key) ~= "string" then return false end
	local kind = (string.sub(key, 1, 4) == "SVC_") and "S" or "W"
	return D.AddLog(kind, key, type(ctx) == "string" and ctx or "")
end

function D.NotifyChanged()
	pcall(function() D.CheckChronicleTierChange() end)
	local p = ActivePlayer()
	if p and p.SyncChronicleLinkedCounter then
		pcall(function() p:SyncChronicleLinkedCounter(CHRONICLE_TYPE) end)
	end
	return pcall(function()
		if LuaEvents ~= nil and LuaEvents.HanChronicle_Updated ~= nil then
			LuaEvents.HanChronicle_Updated()
		end
	end)
end

--==========================================================================================================================
-- 旧档迁移与状态同步
--==========================================================================================================================
local ScanOwnedWonders

-- 封侯当前名单优先读 C++ PlayerFief；旧 DLL 没有该接口时才回退 HANHOU=。
local function GetHouRecords(p)
	if p and p.GetFiefSlots then
		local ok, t = pcall(function() return p:GetFiefSlots("HAN_HOU") end)
		if ok and type(t) == "table" then return t end
	end
	local t = {}
	local seg = (p and p:GetScriptData() or ""):match("HANHOU=([^;]*)") or ""
	for part in seg:gmatch("([^|]+)") do
		local slot = tonumber(part:match("^(%d+),"))
		if slot and slot >= 1 and slot <= 7 then
			t[slot] = true
		end
	end
	return t
end

function D.MigrateLegacy()
	local p = ActivePlayer()
	if not p then return false end
	local okFlag, done = pcall(function() return p:GetChronicleFlag(CHRONICLE_TYPE, "MIGRATED") end)
	if okFlag and done then return false end

	local counters = D.GetCounters()
	local houCount, mask = 0, 0
	for slot in pairs(GetHouRecords(p)) do
		if slot and slot >= 1 and slot <= 7 then
			houCount = houCount + 1
			mask = mask + 2 ^ slot
		end
	end
	local allies = {}
	for i = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
		local minor = Players[i]
		if minor and minor:IsMinorCiv() and minor:IsAlive()
			and minor:GetAlly() == p:GetID() then
			allies[#allies + 1] = i
		end
	end
	for u in p:Units() do
		if not u:IsDead() and HanMeritData and HanMeritData.Get then
			local d = HanMeritData.Get(u)
			if d then counters.WAR_LEVEL = (counters.WAR_LEVEL or 0) + math.min(d.MIL or 0, 11) end
		end
	end
	for c in p:Cities() do
		if not c:IsOriginalCapital() and c:GetOriginalOwner() == p:GetID() then
			counters.SVC_CITY = (counters.SVC_CITY or 0) + 1
		end
	end
	local okW, nWonder, nNWonder = ScanOwnedWonders(p)
	if not okW then return false end

	p:SetChronicleCounter(CHRONICLE_TYPE, "WAR_HOU", houCount)
	p:SetChronicleCounter(CHRONICLE_TYPE, "SVC_ALLY", #allies)
	p:SetChronicleCounter(CHRONICLE_TYPE, "WAR_LEVEL", counters.WAR_LEVEL or 0)
	p:SetChronicleCounter(CHRONICLE_TYPE, "SVC_CITY", counters.SVC_CITY or 0)
	p:SetChronicleCounter(CHRONICLE_TYPE, "SVC_WONDER", nWonder or 0)
	p:SetChronicleCounter(CHRONICLE_TYPE, "SVC_NWONDER", nNWonder or 0)
	p:SetChronicleHouMask(CHRONICLE_TYPE, mask)
	p:SetChronicleAllies(CHRONICLE_TYPE, allies)
	p:SetChronicleFlag(CHRONICLE_TYPE, "MIGRATED", true)
	D.NotifyChanged()
	return true
end

function D.MigrateLegacyV2()
	local p = ActivePlayer()
	if not p then return false end
	local okFlag, done = pcall(function() return p:GetChronicleFlag(CHRONICLE_TYPE, "MIGRATED2") end)
	if okFlag and done then return false end

	local houMask = 0
	for slot in pairs(GetHouRecords(p)) do
		if slot and slot >= 1 and slot <= 7 then houMask = houMask + 2 ^ slot end
	end
	local allies = {}
	for i = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
		local minor = Players[i]
		if minor and minor:IsMinorCiv() and minor:IsAlive()
			and minor:GetAlly() == p:GetID() then
			allies[#allies + 1] = i
		end
	end
	p:SetChronicleHouMask(CHRONICLE_TYPE, houMask)
	p:SetChronicleAllies(CHRONICLE_TYPE, allies)
	p:SetChronicleFlag(CHRONICLE_TYPE, "MIGRATED2", true)
	return true
end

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

ScanOwnedWonders = function(p)
	local nWonder, nNWonder = 0, 0
	-- Stable context tokens; MPDLL resolves them to the local language when the log is read.
	local tokensW, tokensN = {}, {}
	local ok = pcall(function()
		local ids = WonderIds()
		for c in p:Cities() do
			for _, id in ipairs(ids.gw) do
				if c:IsHasBuilding(id)
					and (not c.GetBuildingOriginalOwner or c:GetBuildingOriginalOwner(id) == p:GetID()) then
					nWonder = nWonder + 1
					local row = GameInfo.Buildings[id]
					tokensW[#tokensW + 1] = "@BUILDING~" .. ((row and row.Type) or "")
				end
			end
			for _, id in ipairs(ids.gn) do
				if c:IsHasBuilding(id)
					and (not c.GetBuildingOriginalOwner or c:GetBuildingOriginalOwner(id) == p:GetID()) then
					nNWonder = nNWonder + 1
					local row = GameInfo.Buildings[id]
					tokensN[#tokensN + 1] = "@BUILDING~" .. ((row and row.Type) or "")
				end
			end
		end
	end)
	return ok, nWonder, nNWonder, tokensW, tokensN
end

function D.SyncWonders()
	local p = ActivePlayer()
	if not p then return false end
	local ok, nWonder, nNWonder, tokensW, tokensN = ScanOwnedWonders(p)
	if not ok then return false end
	local counters = D.GetCounters()
	local dW = nWonder - (counters.SVC_WONDER or 0)
	local dN = nNWonder - (counters.SVC_NWONDER or 0)
	if dW <= 0 and dN <= 0 then return true end
	p:SetChronicleCounter(CHRONICLE_TYPE, "SVC_WONDER", nWonder)
	p:SetChronicleCounter(CHRONICLE_TYPE, "SVC_NWONDER", nNWonder)
	local nW = #tokensW
	for i = 1, dW do
		local ctx = tokensW[nW - dW + i] or ""
		pcall(function() D.NoteMerit("SVC_WONDER", ctx) end)
	end
	local nN = #tokensN
	for i = 1, dN do
		local ctx = tokensN[nN - dN + i] or ""
		pcall(function() D.NoteMerit("SVC_NWONDER", ctx) end)
	end
	D.NotifyChanged()
	return true
end

function D.SyncCities()
	local p = ActivePlayer()
	if not p then return false end
	local n = 0
	local cityTokens = {}
	local ok = pcall(function()
		for c in p:Cities() do
			if not c:IsOriginalCapital() and c:GetOriginalOwner() == p:GetID() then
				n = n + 1
				cityTokens[#cityTokens + 1] = "@CITY~" .. c:GetID()
			end
		end
	end)
	if not ok then return false end
	local counters = D.GetCounters()
	if n <= (counters.SVC_CITY or 0) then return true end
	local dC = n - (counters.SVC_CITY or 0)
	p:SetChronicleCounter(CHRONICLE_TYPE, "SVC_CITY", n)
	local nc = #cityTokens
	for i = 1, dC do
		local ctx = cityTokens[nc - dC + i] or ""
		pcall(function() D.NoteMerit("SVC_CITY", ctx) end)
	end
	D.NotifyChanged()
	return true
end

pcall(D.EnsureLoaded)

print("[Han] ChronicleData loaded: tiers=" .. tostring(#TIERS) .. " counters=" .. tostring(#COUNTER_ORDER))
