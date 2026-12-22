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
-- 旧档迁移与状态同步（规则在 PlayerChronicle_SyncRules，由 C++ PlayerChronicle::RunSyncPhase 执行）
--==========================================================================================================================
function D.MigrateLegacy()
	local p = ActivePlayer()
	if not p or not p.RunChronicleSyncPhase then return false end
	local ok, ran = pcall(function() return p:RunChronicleSyncPhase(CHRONICLE_TYPE, "MIGRATE") end)
	if not ok or not ran then return false end
	D.NotifyChanged()
	return true
end

function D.MigrateLegacyV2()
	local p = ActivePlayer()
	if not p or not p.RunChronicleSyncPhase then return false end
	local ok, ran = pcall(function() return p:RunChronicleSyncPhase(CHRONICLE_TYPE, "MIGRATE2") end)
	return ok and ran == true
end

function D.SyncWonders()
	local p = ActivePlayer()
	if not p or not p.RunChronicleSyncPhase then return false end
	local ok, ran = pcall(function() return p:RunChronicleSyncPhase(CHRONICLE_TYPE, "SYNC_WONDERS") end)
	if not ok or not ran then return false end
	D.NotifyChanged()
	return true
end

function D.SyncCities()
	local p = ActivePlayer()
	if not p or not p.RunChronicleSyncPhase then return false end
	local ok, ran = pcall(function() return p:RunChronicleSyncPhase(CHRONICLE_TYPE, "SYNC_CITIES") end)
	if not ok or not ran then return false end
	D.NotifyChanged()
	return true
end

pcall(D.EnsureLoaded)

print("[Han] ChronicleData loaded: tiers=" .. tostring(#TIERS) .. " counters=" .. tostring(#COUNTER_ORDER))
