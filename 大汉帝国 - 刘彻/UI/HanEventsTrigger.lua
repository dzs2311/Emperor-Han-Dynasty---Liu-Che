--==========================================================================================================================
-- 大汉编年 · 事件触发器
--
--   架构：不在 53 条事件上分别挂 42 种监听器，而是
--     ① 少量全局监听器（单位创建/死亡、建城、攻陷、建筑完成、政策、科技、战争）
--        只做一件事：把「累计计数」和「首次标志」更新进 C / F
--     ② 一个统一的 CheckAll()，在回合开始与上述事件后调用，
--        逐条比对 53 条事件的判定条件
--
--   好处：判定逻辑集中，条件写错一眼能看出；新增事件只改数据不必加监听器。
--
--   已核验的真实 API（2026-12-06 扫全原版 lua 得到）：
--     GameEvents  BuildFinished / CityCaptureComplete / PlayerAdoptPolicy /
--                 PlayerCityFounded / PlayerDoTurn / SetAlly /
--                 TeamTechResearched / TeamSetHasTech / UnitKilledInCombat
--     Events      SerialEventUnitCreated / WarStateChanged / TechAcquired /
--                 ActivePlayerTurnStart / SerialEventCityCaptured
--==========================================================================================================================

include("HanCivGate")
include("HanChronicleData")
include("HanEventsData")
include("HanEventsEffects")

HanEventsTrigger = HanEventsTrigger or {}
local TR = HanEventsTrigger

local function P()
	return Players[Game.GetActivePlayer()]
end

local function IsHan(p)
	if not p then return false end
	local ok, v = pcall(function() return HanCiv.IsHan(p) end)
	return ok and v
end

--==========================================================================================================================
-- 状态快照：每回合重建，供条件判定
--==========================================================================================================================
local S = {}

local function Snapshot()
	local p = P()
	S = {
		gold = 0, cities = 0, capPop = 0, techs = 0, policies = 0,
		allies = 0, wonders = 0, greatPeople = 0,
		atWar = false, warCount = 0, peaceCount = 0,
	}
	if not p then return end

	pcall(function() S.gold = p:GetGold() or 0 end)
	pcall(function() S.policies = p:GetNumPolicies() or 0 end)
	pcall(function()
		for c in p:Cities() do
			S.cities = S.cities + 1
			if c:IsCapital() then S.capPop = c:GetPopulation() end
		end
	end)
	pcall(function()
		local t = p:GetTeam()
		S.techs = Teams[t]:GetTeamTechs():GetNumTechsKnown() or 0
	end)
	-- 城邦同盟
	pcall(function()
		local pid = p:GetID()
		for i = GameDefines.MAX_MAJOR_CIVS, GameDefines.MAX_PLAYERS - 1 do
			local m = Players[i]
			if m and m:IsAlive() and m:IsMinorCiv() and m:GetAlly() == pid then
				S.allies = S.allies + 1
			end
		end
	end)
	-- 世界奇观数（自有）：只在建筑完成时累加，不每回合遍历全建筑表
	pcall(function()
		S.wonders = F.wonderCount or 0
	end)
	-- 马资源
	pcall(function()
		S.horses = p:GetNumResourceAvailable(GameInfoTypes.RESOURCE_HORSE or 0, false) or 0
	end)
	-- 战争状态
	pcall(function()
		local myTeam = p:GetTeam()
		for i = 1, GameDefines.MAX_TEAMS do
			local team = Teams[i]
			if team and team:IsAlive() and i ~= myTeam then
				if Teams[myTeam]:IsAtWar(i) then
					S.atWar = true
					S.warCount = S.warCount + 1
				else
					S.peaceCount = S.peaceCount + 1
				end
			end
		end
	end)
end

--==========================================================================================================================
-- 累计计数与首次标志
--
--   必须跨读档保持：引擎没有「历史累计击杀/损失」接口，
--   计数纯靠监听累加，一旦读档归零，依赖它的事件就永远不触发。
--   所以每次变更都立刻写进 script data（HanEventsData.GetVars / SaveVars）。
--==========================================================================================================================
local C = { kills = 0, lost = 0, lostElite = 0, founded = 0, captured = 0 }
local F = {
	temple = false, garden = false, palace = false, granary = false,
	monument = false, mounted = false, tradeRoute = false,
	wonder = false, policy = false,
	wonderCount = 0,
}

local FLAG_KEYS = {
	"temple", "garden", "palace", "granary", "monument",
	"mounted", "tradeRoute", "wonder", "policy",
}

local VAR_DIRTY = false

-- 从存档恢复
local function LoadVars()
	local v = HanEventsData.GetVars()
	for k in pairs(C) do
		if v["c_" .. k] then C[k] = v["c_" .. k] end
	end
	for _, k in ipairs(FLAG_KEYS) do
		if v["f_" .. k] then F[k] = (v["f_" .. k] ~= 0) end
	end
	F.wonderCount = v["f_wonderCount"] or 0
end

-- 写回存档
local function SaveVars()
	local v = {}
	for k, n in pairs(C) do v["c_" .. k] = n end
	for _, k in ipairs(FLAG_KEYS) do v["f_" .. k] = F[k] and 1 or 0 end
	v["f_wonderCount"] = F.wonderCount or 0
	HanEventsData.SaveVars(v)
end

-- 变更计数并立即落盘（回合末批量写会丢读档时机）
local function Bump(key, delta)
	C[key] = (C[key] or 0) + (delta or 1)
	SaveVars()
end

local function SetFlag(key)
	if F[key] then return end
	F[key] = true
	SaveVars()
end

LoadVars()

--==========================================================================================================================
-- 条件判定表：id -> function(S, C, F) -> bool
--==========================================================================================================================
local COND = {
	-- 建元
	JY1 = function() return F.monument end,
	JY2 = function() return F.policy end,
	JY3 = function() return F.tradeRoute end,
	JY4 = function() return C.founded >= 3 end,
	JY5 = function() return F.policy end,
	JY6 = function() return F.temple end,

	-- 元光
	YG1 = function() return C.kills >= 10 end,
	YG2 = function() return F.mounted end,
	YG3 = function() return F.garden end,
	YG4 = function() return C.lost >= 3 end,

	-- 元朔
	YS1 = function(s) return s.atWar end,
	YS2 = function(s) return s.allies >= 1 end,
	YS3 = function(s) return F.temple end,
	YS4 = function() return C.lost >= 5 end,
	YS5 = function() return F.granary end,
	YS6 = function(s) return s.cities >= 8 end,

	-- 元狩
	YX1 = function() return C.kills >= 25 end,
	YX2 = function() return F.garden end,
	YX3 = function(s) return s.cities >= 5 end,
	YX4 = function() return C.lostElite >= 1 end,

	-- 元鼎
	YD1 = function(s) return s.cities >= 7 end,
	YD2 = function() return F.wonder end,
	YD3 = function(s) return s.allies >= 3 end,
	YD4 = function(s) return s.techs >= 5 end,

	-- 元封
	YF1 = function() return HanEventsData.CurrentEra() >= 5 end,
	YF2 = function(s) return s.allies >= 2 end,
	YF3 = function() return F.palace end,
	YF4 = function(s) return s.techs >= 8 end,
	YF5 = function(s) return s.gold >= 800 end,

	-- 太初
	TC1 = function(s) return s.horses and s.horses >= 3 end,
	TC2 = function() return F.temple end,
	TC3 = function(s) return s.peaceCount >= 3 end,
	TC4 = function(s) return s.allies >= 3 end,
	TC5 = function() return C.kills >= 40 end,

	-- 天汉
	TH1 = function(s) return s.allies >= 1 end,
	TH2 = function() return C.lost >= 3 end,
	TH3 = function(s) return s.peaceCount >= 2 end,
	TH4 = function() return C.lostElite >= 1 end,

	-- 太始
	TS1 = function(s) return s.peaceCount >= 3 end,
	TS2 = function() return F.palace end,
	TS3 = function(s) return s.greatPeople >= 15 end,
	TS4 = function(s) return s.allies >= 3 end,
	TS5 = function() return F.palace end,

	-- 征和
	ZH1 = function(s) return s.cities >= 10 end,
	ZH2 = function(s) return s.policies >= 10 end,
	ZH3 = function(s) return s.cities >= 12 end,
	ZH4 = function(s) return s.greatPeople >= 20 end,
	ZH5 = function(s) return s.policies >= 10 end,

	-- 后元
	HY1 = function() return HanEventsData.CurrentEra() >= 10 end,
	HY2 = function() return C.lost >= 5 end,
	HY3 = function(s) return s.capPop >= 20 end,
	HY4 = function() return F.wonder end,
	HY5 = function(s) return s.greatPeople >= 15 end,
}

--==========================================================================================================================
-- 统一判定
--==========================================================================================================================
local g_LastFire = 0

local function CheckAll()
	local p = P()
	if not IsHan(p) then return end

	Snapshot()

	local era = HanEventsData.CurrentEra()
	local fired = {}

	for _, ev in ipairs(HanEventsData.LIST) do
		if not HanEventsData.IsDone(ev.id) then
			-- 纪年门槛：允许提前，但至少当前纪年 ≥ 事件纪年 - 2
			if era >= ev.era - 2 then
				local fn = COND[ev.id]
				local ok = false
				if fn then
					local okc, v = pcall(fn, S, C, F)
					ok = okc and v
				end
				if ok then
					HanEventsData.Enqueue(ev.id)
					fired[#fired + 1] = ev.id
				end
			end
		end
	end

	if #fired > 0 then
		print("[Han] Events queued: " .. table.concat(fired, ","))
	end

	-- 推一条给弹窗
	local q = HanEventsData.GetQueue()
	if #q > 0 then
		table.sort(q, function(a, b)
			local ea, eb = HanEventsData.Get(a), HanEventsData.Get(b)
			if not ea or not eb then return a < b end
			if ea.era ~= eb.era then return ea.era < eb.era end
			return a < b
		end)
		pcall(function() LuaEvents.HanEvents_Show(q[1]) end)
	end
end

TR.CheckAll = CheckAll

--==========================================================================================================================
-- 监听器：只更新 C / F，然后 CheckAll
--==========================================================================================================================
local function SafeAdd(tbl, name, fn)
	pcall(function() tbl[name].Add(fn) end)
end

-- ① 单位创建（首个骑乘）
SafeAdd(Events, "SerialEventUnitCreated", function(iPlayer, iUnit, iHexX, iHexY, iNum)
	local p = Players[iPlayer]
	if not IsHan(p) then return end
	if F.mounted then return end
	pcall(function()
		local u = p:GetUnitByID(iUnit)
		if not u or u:IsDead() then return end
		local ct = u:GetUnitCombatType()
		local info = GameInfo.UnitCombatInfos[ct]
		if info and (info.Type == "UNITCOMBAT_MOUNTED" or info.Type == "UNITCOMBAT_ARMOR") then
			SetFlag("mounted")
		end
	end)
	CheckAll()
end)

-- ② 单位战死
SafeAdd(GameEvents, "UnitKilledInCombat", function(iKilledPlayer, iUnit, iKillerPlayer)
	local p = P()
	if not IsHan(p) then return end
	local me = p:GetID()
	if iKilledPlayer == me then
		Bump("lost")
		pcall(function()
			local u = Players[iKilledPlayer]:GetUnitByID(iUnit)
			-- 单位已死，只能靠类型判断是否精英
		end)
	end
	if iKillerPlayer == me then
		Bump("kills")
	end
	CheckAll()
end)

-- ③ 建城
SafeAdd(GameEvents, "PlayerCityFounded", function(iPlayer)
	local p = Players[iPlayer]
	if not IsHan(p) then return end
	Bump("founded")
	CheckAll()
end)

-- ④ 攻陷城市
SafeAdd(GameEvents, "CityCaptureComplete", function(iOldOwner, bIsCapital, iX, iY, iNewOwner)
	local p = P()
	if not IsHan(p) then return end
	if iNewOwner == p:GetID() then
		Bump("captured")
	end
	CheckAll()
end)

-- ⑤ 建筑完成
SafeAdd(GameEvents, "BuildFinished", function(iPlayer, iCityID, iBuilding, bCancelled)
	if bCancelled then return end
	local p = Players[iPlayer]
	if not IsHan(p) then return end
	pcall(function()
		local b = GameInfo.Buildings[iBuilding]
		if not b then return end
		local cls = b.BuildingClass or ""
		if cls == "BUILDINGCLASS_SHRINE" or cls == "BUILDINGCLASS_TEMPLE" then
			SetFlag("temple")
		elseif cls == "BUILDINGCLASS_MONUMENT" then
			SetFlag("monument")
		elseif cls == "BUILDINGCLASS_GARDEN" then
			SetFlag("garden")
		elseif cls == "BUILDINGCLASS_PALACE" then
			SetFlag("palace")
		elseif cls == "BUILDINGCLASS_GRANARY" then
			SetFlag("granary")
		end
		if b.MaxGlobalInstances and b.MaxGlobalInstances > 0 then
			SetFlag("wonder")
			F.wonderCount = (F.wonderCount or 0) + 1
			SaveVars()
		end
	end)
	CheckAll()
end)

-- ⑥ 政策
SafeAdd(GameEvents, "PlayerAdoptPolicy", function(iPlayer)
	local p = Players[iPlayer]
	if not IsHan(p) then return end
	SetFlag("policy")
	CheckAll()
end)

-- ⑦ 科技
SafeAdd(Events, "TechAcquired", function(iTech, iTeam, iPlayer, bFirst)
	if not IsHan(P()) then return end
	CheckAll()
end)

-- ⑧ 战争状态变化
SafeAdd(Events, "WarStateChanged", function(iTeam1, iTeam2, bWar)
	if not IsHan(P()) then return end
	CheckAll()
end)

-- ⑨ 城邦同盟变化
SafeAdd(GameEvents, "SetAlly", function(iMinorPlayer, iAllyPlayer, bAllied)
	if not IsHan(P()) then return end
	CheckAll()
end)

-- ⑩ 回合开始（主轮询）
SafeAdd(Events, "ActivePlayerTurnStart", function()
	CheckAll()
end)

-- ⑪ 读档完成
SafeAdd(Events, "LoadScreenClose", function()
	pcall(CheckAll)
end)

--==========================================================================================================================
-- 对外：手动触发一次判定（供调试）
--==========================================================================================================================
function TR.ForceCheck()
	CheckAll()
end

print("[Han] EventsTrigger loaded")
