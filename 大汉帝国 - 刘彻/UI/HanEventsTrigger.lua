--==========================================================================================================================
-- 大汉编年 · 事件触发器
--
--   架构：不在 53 条上各挂监听器，而是
--     ① 少量全局监听器只更新「计数 / 标志」
--     ② 一个统一的 CheckAll() 在回合开始与上述事件后逐条比对 53 条判定
--
--   已核验的真实 API（2026-12-06 逐个对照原版 lua 与 CvLua*.cpp）：
--     GameEvents.UnitKilledInCombat(iKillingPlayer, iKilledPlayer, eUnitType)
--                       ↑ 第一个是击杀方，不是被击杀方
--     GameEvents.PlayerAdoptPolicy(playerID, iPolicy)
--     GameEvents.PlayerCityFounded(playerID, x, y)
--     GameEvents.CityCaptureComplete(...)
--     GameEvents.SetAlly(iMinor, iOldAlly, iNewAlly)
--     GameEvents.BuildFinished(iPlayer, x, y, eImprovement)  ← 是【地块设施】，不是建筑！
--     Events.SerialEventUnitCreated(playerID, unitID, hexVec, unitType, ...)
--     Events.WarStateChanged(iTeam1, iTeam2, bWar)          ← 战争与停战都从这里来
--     Events.TechAcquired()                                  ← 无参，只当变更信号
--     Events.ActivePlayerTurnStart()
--     Player:CountNumBuildings(buildingID)   按建筑类型计数（跨城）
--     Player:GetGreatPeopleCreated()         伟人累计
--     Player:GetNumResourceAvailable(res, bIncludeImports)
--     Team:IsHasMet(otherTeam)               接触判定在 Team 上，Player 没有
--
--   建筑「首建」无法用事件捕获（没有建筑完成事件），改为每回合用
--   CountNumBuildings 比对基线增量。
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
	local ok, v = pcall(function()
		-- 事件弹窗只服务当前人类汉玩家；AI 汉文明不应替人类触发事件
		return p:IsHuman() and HanCiv.IsHan(p)
	end)
	return ok and v
end

--==========================================================================================================================
-- 累计计数与首次标志（必须跨读档：引擎没有 lifetime stats 接口）
--==========================================================================================================================
local C = { kills = 0, lost = 0, peaces = 0, founded = 0, captured = 0 }
local F = {
	temple = false, garden = false, monument = false,
	granary = false, mounted = false, tradeRoute = false, wonder = false,
}

local FLAG_KEYS = { "temple", "garden", "monument", "granary",
                    "mounted", "tradeRoute", "wonder" }

-- E[key] = 该标志「最近一次达成」时的纪年。
-- 粘性标志永久为真，但事件的纪元门控要求"在此纪年才达成"，
-- 因此判定时必须同时看达成纪年，否则早期达成会在后期白送一次。
local E = {}

local function LoadVars()
	-- 先归零再套用存档值：存档是唯一真相，
	-- 否则读档后内存里的旧计数会盖掉存档（离线测试也依赖这个语义）。
	for k in pairs(C) do C[k] = 0 end
	for _, k in ipairs(FLAG_KEYS) do F[k] = false end

	local v = HanEventsData.GetVars()
	for k in pairs(C) do
		if v["c_" .. k] then C[k] = v["c_" .. k] end
	end
	for _, k in ipairs(FLAG_KEYS) do
		if v["f_" .. k] then F[k] = (v["f_" .. k] ~= 0) end
		E[k] = v["fe_" .. k]          -- nil = 从未达成
	end
end

local function SaveVars()
	local v = {}
	for k, n in pairs(C) do v["c_" .. k] = n end
	for _, k in ipairs(FLAG_KEYS) do
		v["f_" .. k] = F[k] and 1 or 0
		if E[k] then v["fe_" .. k] = E[k] end
	end
	HanEventsData.SaveVars(v)
end

local function Bump(key, delta)
	C[key] = (C[key] or 0) + (delta or 1)
	SaveVars()
end

-- 达成一次：置真并记录纪年。
-- 注意这里**不**在已为真时提前返回 —— 计数类标志每次增量都要刷新纪年，
-- 否则「元鼎年间建的神庙」会被记成「建元年间建的」。
local function SetFlag(key)
	F[key] = true
	local ok, era = pcall(function() return HanEventsData.CurrentEra() end)
	if ok and type(era) == "number" then E[key] = era end
	SaveVars()
end

-- 事件是否可凭该标志触发：必须「在该事件开始判定之后」达成过
-- ⚠ 已废弃：不再参与触发判定。
-- 原逻辑要求「粘性标志的达成纪年 >= 事件门槛」，
-- 与「条件达成即触发」的设计冲突，已从 CheckAll 移除。
-- 保留函数体仅为兼容可能的调试调用。
local function FreshFlag(key, ev)
	local gate = (ev.era or 0) - 2
	local era = E[key]
	if era == nil then return false end
	return era >= gate
end

--==========================================================================================================================
-- 建筑首建探测：没有建筑完成事件，只能每回合比对增量
--==========================================================================================================================
-- 注意：世界奇观与商路不能放进这张表。
--   · 奇观：每个奇观各有独立的 BuildingClass，无法穷举 → 用 GetNumWorldWonders
--   · 商路：不是建筑 → 用 GetTradeRoutes
--   2026-12-06：这三项里的 wonder / tradeRoute 曾经没有任何设置点，
--   导致 BUILDING_FIRST_WONDER、TRADE_ROUTE_FIRST 永不触发。
local BUILD_CLASSES = {
	temple   = { "BUILDINGCLASS_SHRINE", "BUILDINGCLASS_TEMPLE" },
	monument = { "BUILDINGCLASS_MONUMENT" },
	garden   = { "BUILDINGCLASS_GARDEN" },
	granary  = { "BUILDINGCLASS_GRANARY" },
}

local PROBE = {}          -- key -> { buildingID, ... }
local BASE = {}           -- key -> 上次计数

local function BuildProbe()
	for key, classes in pairs(BUILD_CLASSES) do
		local ids = {}
		pcall(function()
			for b in GameInfo.Buildings() do
				for _, c in ipairs(classes) do
					if b.BuildingClass == c then ids[#ids + 1] = b.ID end
				end
			end
		end)
		PROBE[key] = ids
	end
end

local function PollBuildings(p)
	for key, ids in pairs(PROBE) do
		local total = 0
		for _, id in ipairs(ids) do
			local ok, n = pcall(function() return p:CountNumBuildings(id) end)
			if ok and type(n) == "number" then total = total + n end
		end
		if BASE[key] == nil then
			BASE[key] = total          -- 首次只记基线，不触发
		elseif total > BASE[key] then
			BASE[key] = total
			SetFlag(key)
		else
			BASE[key] = total
		end
	end
end

-- 世界奇观与商路：走专用接口，不走建筑计数
--   奇观：GetNumWorldWonders() 只数玩家自己的世界奇观
--   商路：GetTradeRoutes() 返回表，非空即视为已建
local g_WonderSeen = nil      -- 上次数到的奇观数（用于识别「新增」）

local function PollSpecials(p)
	local ok, n = pcall(function() return p:GetNumWorldWonders() end)
	if ok and type(n) == "number" then
		if g_WonderSeen == nil then
			g_WonderSeen = n          -- 首次只记基线
			if n > 0 then SetFlag("wonder") end
		elseif n > g_WonderSeen then
			g_WonderSeen = n
			SetFlag("wonder")         -- 新增奇观：刷新达成纪年
		else
			g_WonderSeen = n
		end
	end

	if not F.tradeRoute then
		local ok2, t = pcall(function() return p:GetTradeRoutes() end)
		if ok2 and type(t) == "table" and #t > 0 then SetFlag("tradeRoute") end
	end
end

--==========================================================================================================================
-- 状态快照
--==========================================================================================================================
local S = {}

local function Snapshot()
	local p = P()
	S = { gold = 0, cities = 0, capPop = 0, techs = 0, policies = 0,
	      allies = 0, greatPeople = 0, horses = 0, atWar = false }
	if not p then return end

	pcall(function() S.gold = p:GetGold() or 0 end)
	pcall(function() S.policies = p:GetNumPolicies() or 0 end)
	pcall(function() S.greatPeople = p:GetGreatPeopleCreated() or 0 end)
	pcall(function() S.cities = p:GetNumCities() or 0 end)
	pcall(function()
		local cap = p:GetCapitalCity()
		if cap then S.capPop = cap:GetPopulation() or 0 end
	end)
	pcall(function()
		S.techs = Teams[p:GetTeam()]:GetTeamTechs():GetNumTechsKnown() or 0
	end)
	pcall(function()
		S.horses = p:GetNumResourceAvailable(GameInfoTypes.RESOURCE_HORSE or 0, false) or 0
	end)
	pcall(function()
		local pid, myTeam = p:GetID(), p:GetTeam()
		for i = GameDefines.MAX_MAJOR_CIVS, GameDefines.MAX_PLAYERS - 1 do
			local m = Players[i]
			if m and m:IsAlive() and m:IsMinorCiv()
			   and Teams[myTeam]:IsHasMet(m:GetTeam())
			   and m:GetAlly() == pid then
				S.allies = S.allies + 1
			end
		end
	end)
	pcall(function()
		local myTeam = p:GetTeam()
		for i = 1, GameDefines.MAX_TEAMS do
			local team = Teams[i]
			-- 必须排除蛮族：每个玩家从第 0 回合起就永久与蛮族交战，
			-- 若算进来，「宣战」类事件（如 YS1 唐蒙通夜郎）会在开局立刻触发。
			if team and team:IsAlive() and i ~= myTeam
			   and not team:IsBarbarian()
			   and Teams[myTeam]:IsAtWar(i) then
				S.atWar = true
			end
		end
	end)
end

--==========================================================================================================================
-- 判定表
--==========================================================================================================================
local COND = {
	ALLY_1                     = function(s) return s.allies >= 1 end,
	ALLY_2                     = function(s) return s.allies >= 6 end,
	ALLY_3                     = function(s) return s.allies >= 5 end,
	ALLY_3_2                   = function(s) return s.allies >= 8 end,
	ALLY_3_3                   = function(s) return s.allies >= 10 end,
	ALLY_ATTACKED              = function(s) return s.allies >= 9 end,
	BUILDING_FIRST_GARDEN      = function() return F.garden end,
	BUILDING_FIRST_GRANARY     = function() return F.granary end,
	BUILDING_FIRST_MONUMENT    = function() return F.monument end,
	BUILDING_FIRST_TEMPLE      = function() return F.temple end,
	-- 以下四个「累计第 N 座」条件，用于把共用同一触发点的事件错开，
	-- 避免一次达成（如首个政策）连着弹两条。
	-- 直接查当前数量，不走 PollBuildings 的粘性标志。
	-- 世界奇观计数：不依赖「达成时机」，只看当前有几座。
	-- 用于高纪元事件——「首座奇观」的粘性标志在低纪元就达成，
	-- 配合 FreshFlag 的纪年检查会让高纪元事件永不触发。
	BUILDING_WONDER_2 = function()
		local p = P()
		local n = 0
		pcall(function() n = p:GetNumWorldWonders() or 0 end)
		return n >= 2
	end,
	BUILDING_WONDER_4 = function()
		local p = P()
		local n = 0
		pcall(function() n = p:GetNumWorldWonders() or 0 end)
		return n >= 4
	end,
	BUILDING_TEMPLE_2 = function()
		local p = P()
		local n = 0
		pcall(function()
			for _, id in ipairs(PROBE.temple or {}) do
				local ok, c = pcall(function() return p:CountNumBuildings(id) end)
				if ok and type(c) == "number" then n = n + c end
			end
		end)
		return n >= 2
	end,
	BUILDING_TEMPLE_3 = function()
		local p = P()
		local n = 0
		pcall(function()
			for _, id in ipairs(PROBE.temple or {}) do
				local ok, c = pcall(function() return p:CountNumBuildings(id) end)
				if ok and type(c) == "number" then n = n + c end
			end
		end)
		return n >= 3
	end,
	BUILDING_GARDEN_2 = function()
		local p = P()
		local n = 0
		pcall(function()
			for _, id in ipairs(PROBE.garden or {}) do
				local ok, c = pcall(function() return p:CountNumBuildings(id) end)
				if ok and type(c) == "number" then n = n + c end
			end
		end)
		return n >= 2
	end,
	POLICY_COUNT_2 = function(s) return s.policies >= 3 end,
	POLICY_COUNT_12 = function(s) return s.policies >= 16 end,
	BUILDING_FIRST_WONDER      = function() return F.wonder end,
	CAPITAL_POP_20             = function(s) return s.capPop >= 20 end,
	CITY_COUNT_10              = function(s) return s.cities >= 9 end,
	CITY_COUNT_12              = function(s) return s.cities >= 12 end,
	CITY_COUNT_3               = function(s) return s.cities >= 3 end,
	CITY_COUNT_5               = function(s) return s.cities >= 5 end,
	CITY_COUNT_7               = function(s) return s.cities >= 7 end,
	CITY_COUNT_8               = function(s) return s.cities >= 4 end,
	DECLARE_WAR_ANY            = function(s) return s.atWar end,
	ERA_REACHED_10             = function() return HanEventsData.CurrentEra() >= 10 end,
	ERA_REACHED_5              = function() return HanEventsData.CurrentEra() >= 5 end,
	GOLD_800                   = function(s) return s.gold >= 800 end,
	GREAT_PEOPLE_12            = function(s) return s.greatPeople >= 12 end,
	GREAT_PEOPLE_15            = function(s) return s.greatPeople >= 6 end,
	GREAT_PEOPLE_15_2          = function(s) return s.greatPeople >= 24 end,
	GREAT_PEOPLE_20            = function(s) return s.greatPeople >= 20 end,
	KILL_10                    = function() return C.kills >= 10 end,
	KILL_25                    = function() return C.kills >= 25 end,
	KILL_40                    = function() return C.kills >= 40 end,
	LOSE_3                     = function() return C.lost >= 4 end,
	LOSE_3_2                   = function() return C.lost >= 16 end,
	LOSE_5                     = function() return C.lost >= 8 end,
	LOSE_5_2                   = function() return C.lost >= 30 end,
	LOSE_ELITE                 = function() return C.lost >= 12 end,
	LOSE_ELITE_2               = function() return C.lost >= 25 end,
	PEACE_2                    = function() return C.peaces >= 2 end,
	PEACE_3                    = function() return C.peaces >= 1 end,
	PEACE_3_2                  = function() return C.peaces >= 3 end,
	POLICY_10                  = function(s) return s.policies >= 12 end,
	POLICY_10_2                = function(s) return s.policies >= 10 end,
	POLICY_COUNT_8             = function(s) return s.policies >= 8 end,
	POLICY_FIRST               = function(s) return s.policies >= 1 end,
	POP_CAPITAL_15             = function(s) return s.capPop >= 15 end,
	RESOURCE_HORSE_3           = function(s) return s.horses >= 3 end,
	TECH_5                     = function(s) return s.techs >= 5 end,
	TECH_8                     = function(s) return s.techs >= 8 end,
	TRADE_ROUTE_FIRST          = function() return F.tradeRoute end,
	UNIT_MOUNTED_FIRST         = function() return F.mounted end,
}

--==========================================================================================================================
-- 统一判定
--==========================================================================================================================
local function EraGate(ev)
	-- 设计：**条件达成即触发，不受编年限制**。
	-- ev.era 只是标签 —— 用于入队排序、卡片副标题、「提前达成」奖励判定，
	-- 不作为触发门槛。原先的 `CurrentEra >= ev.era - 2` 会让
	-- 「编年高、条件早期达成」的事件永不触发（如后元的首座奇观类条件）。
	-- 调试 OPEN_ALL 已无实际作用，保留以兼容老存档的调试开关。
	return true
end

-- 哪些触发器依赖「粘性标志」（需要额外检查达成纪年）
local STICKY_FLAG = {
	BUILDING_FIRST_WONDER  = "wonder",
	BUILDING_FIRST_TEMPLE  = "temple",
	BUILDING_FIRST_GARDEN  = "garden",
	BUILDING_FIRST_MONUMENT = "monument",
	BUILDING_FIRST_GRANARY = "granary",
	TRADE_ROUTE_FIRST      = "tradeRoute",
	UNIT_MOUNTED_FIRST     = "mounted",
}

local g_InCheck = false

-- 每回合限流：条件同时达成时最多入队这么多条，其余留到下回合。
-- 直接原因是「城数 3/5」「同盟 1/2/3」「损兵 3/5/6」这类阈值间距只有 1~2，
-- 玩家一次进度跳跃会同时越过多个门槛。
local MAX_PER_TURN = 1
local g_FiredTurn = -1      -- 本回合计数归属的回合号
local g_FiredCount = 0      -- 本回合已入队条数

-- 「达成即锁定」：条件第一次成立就永久记住，之后不再重新判定。
--
--   为什么需要：上面 MAX_PER_TURN 限制每回合只入队 1 条；而不少条件读的是**当前值**
--   （当前盟友数 / 当前金币 / 当前城数 / 首都人口 / 当前政策数）。
--   一次越过多个门槛时，没排上的事件要等下回合；一旦条件变假
--   （城邦解盟、金币花掉、丢城、饥荒掉人口），就永久错过了。
--   锁定后由入队轮次慢慢消费，不再依赖条件持续为真。
--   这个表要跨读档保存（见 LoadLocks / SaveLock）：
--   否则读档后条件若已变假，该事件仍然会永久错过。
local g_EverTrue = nil      -- ev.id -> true（懒加载，见 Locks()）

-- 从存档读回已锁定的事件（HANVAR= 里 lk_<id>=1）
local function LoadLocks()
	local out = {}
	local ok, vars = pcall(function()
		return HanEventsData and HanEventsData.GetVars and HanEventsData.GetVars()
	end)
	if not ok or type(vars) ~= "table" then return out end
	for k, v in pairs(vars) do
		local id = string.match(k, "^lk_(%w+)$")
		if id and v == 1 then out[id] = true end
	end
	return out
end

local function Locks()
	if g_EverTrue == nil then
		g_EverTrue = LoadLocks()
	end
	return g_EverTrue
end

-- 把一个事件记成「已锁定」并写回存档。锁定最多 53 次（事件总数），开销可忽略。
local function SaveLock(id)
	pcall(function()
		if not (HanEventsData and HanEventsData.GetVars and HanEventsData.SaveVars) then return end
		local vars = HanEventsData.GetVars()
		vars["lk_" .. id] = 1
		HanEventsData.SaveVars(vars)
	end)
end

-- 读档抑制：LoadScreenClose 之后引擎会立刻再发一次 ActivePlayerTurnStart，
-- 此时队列里若还留着存档前的「待选事件」（玩家在弹窗开着时存档就会这样），
-- 弹窗会直接盖在读档画面上，看着像是读档把事件又弹了一遍。
-- 记下读档时的回合号，同一回合内只入队、不弹窗；下一回合起恢复正常。
local g_LoadTurn = nil

local function FireBudgetLeft()
	local turn = 0
	pcall(function() turn = Game.GetGameTurn() or 0 end)
	if turn ~= g_FiredTurn then
		g_FiredTurn = turn
		g_FiredCount = 0
	end
	return MAX_PER_TURN - g_FiredCount
end
local g_LastQueued = ""

-- 读档后是否允许在本回合自动弹窗
local function CanAutoShow()
	if g_LoadTurn == nil then return true end
	local ok, t = pcall(function() return Game.GetGameTurn() end)
	if not ok then return true end
	if t == g_LoadTurn then return false end   -- 仍是读档那一回合：只入队
	g_LoadTurn = nil                            -- 已经换回合：恢复正常
	return true
end

-- 队列清洗：丢掉「已完成」与「不在事件表里」的残留 ID。
-- 老存档里可能留着已完成的事件（例如旧版队列没清干净），
-- 若不清掉，CheckAll 会拿它去 Show，弹出一个已经做过的事件。
local function SanitizeQueue()
	local q = HanEventsData.GetQueue()
	local keep = {}
	local dropped = 0
	for _, id in ipairs(q) do
		if HanEventsData.Get(id) and not HanEventsData.IsDone(id) then
			keep[#keep + 1] = id
		else
			dropped = dropped + 1
		end
	end
	if dropped > 0 then
		HanEventsData.SaveQueue(keep)
		print(string.format("[Han] Events: 读档清洗队列，丢弃 %d 条残留（队列余 %d）",
			dropped, #keep))
	end
end

local function CheckAllInner()
	local p = P()
	if not IsHan(p) then
		return
	end

	PollBuildings(p)
	PollSpecials(p)
	Snapshot()

	local fired = {}
	for _, ev in ipairs(HanEventsData.LIST) do
		if not HanEventsData.IsDone(ev.id) and EraGate(ev) then
			-- 已经锁定过的直接视为成立，不再看当前值（锁定状态跨读档保存）
			local lk = Locks()
			local yes = lk[ev.id] and true or false
			if not yes then
				local fn = COND[ev.trig]
				if fn then
					local okc, v = pcall(fn, S, C, F)
					yes = (okc and v) and true or false
				end
				if yes then
					lk[ev.id] = true
					SaveLock(ev.id)
					print("[Han] Events: 条件达成并锁定 " .. tostring(ev.id))
				end
			end
			-- 粘性标志不再检查「达成时机」：条件达成即触发。
			-- （原 FreshFlag 要求 E[key] >= ev.era - 2，
			--   会让早期达成的高纪元事件永不触发。）
			if yes and FireBudgetLeft() > 0 then
				HanEventsData.Enqueue(ev.id)
				g_FiredCount = g_FiredCount + 1
				fired[#fired + 1] = ev.id
			end
		end
	end

	-- 只在队列内容真的变化时打日志：这个函数每回合会调很多次
	local q = HanEventsData.GetQueue()
	table.sort(q, function(a, b)
		local ea, eb = HanEventsData.Get(a), HanEventsData.Get(b)
		if not ea or not eb then return a < b end
		if ea.era ~= eb.era then return ea.era < eb.era end
		return a < b
	end)
	local sig = table.concat(q, ",")
	if sig ~= g_LastQueued then
		g_LastQueued = sig
		if #q > 0 then
			print("[Han] Events queued: " .. sig)
		end
	end

	if #q > 0 then
		if CanAutoShow() then
			pcall(function() LuaEvents.HanEvents_Show(q[1]) end)
		else
			print("[Han] Events: 读档同回合只入队，不弹窗（" .. tostring(q[1]) .. "）")
		end
	end
end

local function CheckAll()
	-- 重入保护：SetScriptData / QueuePopup 等操作可能间接触发我们自己的监听器，
	-- 不加锁会在同一帧里反复进 CheckAll。
	-- 整段包 pcall：中途抛错若不复位 g_InCheck，事件检查会永久静默停摆。
	if g_InCheck then return end
	g_InCheck = true
	local ok, err = pcall(CheckAllInner)
	g_InCheck = false
	if not ok then
		print("[Han] EventsTrigger CheckAll 异常: " .. tostring(err))
	end
end

TR.CheckAll = CheckAll

--==========================================================================================================================
-- 监听器
--==========================================================================================================================
local function SafeAdd(tbl, name, fn)
	pcall(function() tbl[name].Add(fn) end)
end

-- 单位创建：首个骑乘单位
SafeAdd(Events, "SerialEventUnitCreated", function(iPlayer, iUnit)
	local p = Players[iPlayer]
	if not IsHan(p) or F.mounted then
		if IsHan(p) then CheckAll() end
		return
	end
	pcall(function()
		local u = p:GetUnitByID(iUnit)
		if not u or u:IsDead() then return end
		local ct = u:GetUnitCombatType()
		local info = GameInfo.UnitCombatInfos[ct]
		if info and (info.Type == "UNITCOMBAT_MOUNTED"
		             or info.Type == "UNITCOMBAT_ARMOR") then
			SetFlag("mounted")
		end
	end)
	CheckAll()
end)

-- 战死：① 击杀方（第一个参数）② 被击杀方
SafeAdd(GameEvents, "UnitKilledInCombat", function(iKillingPlayer, iKilledPlayer)
	local p = P()
	if not IsHan(p) then return end
	local me = p:GetID()
	if iKilledPlayer == me then Bump("lost") end
	if iKillingPlayer == me then Bump("kills") end
	CheckAll()
end)

-- 建城
SafeAdd(GameEvents, "PlayerCityFounded", function(iPlayer)
	local p = Players[iPlayer]
	if not IsHan(p) then return end
	Bump("founded")
	CheckAll()
end)

-- 攻陷
SafeAdd(GameEvents, "CityCaptureComplete", function(iOldOwner, bIsCapital, iX, iY, iNewOwner)
	local p = P()
	if not IsHan(p) then return end
	if iNewOwner == p:GetID() then Bump("captured") end
	CheckAll()
end)

-- 政策
SafeAdd(GameEvents, "PlayerAdoptPolicy", function(iPlayer)
	local p = Players[iPlayer]
	if not IsHan(p) then return end
	CheckAll()
end)

-- 科技（无参，只当变更信号）
SafeAdd(Events, "TechAcquired", function()
	if IsHan(P()) then CheckAll() end
end)

-- 战争 / 停战：只有「曾与之交战、之后转为和平」才算一次停战
local atWarWith = {}
SafeAdd(Events, "WarStateChanged", function(iTeam1, iTeam2, bWar)
	local p = P()
	if not IsHan(p) then return end
	local me = p:GetTeam()
	local other
	if iTeam1 == me then other = iTeam2
	elseif iTeam2 == me then other = iTeam1
	else return end

	if bWar then
		atWarWith[other] = true
	elseif atWarWith[other] then
		atWarWith[other] = nil
		Bump("peaces")
	end
	CheckAll()
end)

-- 城邦同盟变化
SafeAdd(GameEvents, "SetAlly", function(iMinor, iOldAlly, iNewAlly)
	if not IsHan(P()) then return end
	CheckAll()
end)

-- 回合开始（主轮询）
SafeAdd(Events, "ActivePlayerTurnStart", function()
	CheckAll()
end)

-- 读档：只恢复计数与标志，不在这里判定。
-- 读档瞬间就 CheckAll 会立刻弹窗打断加载，而且玩家还没看到地图。
-- 交给下一个 ActivePlayerTurnStart 统一处理，条件满足时自然会弹。
SafeAdd(Events, "LoadScreenClose", function()
	LoadVars()
	-- 记下读档回合，供 CanAutoShow 抑制同回合自动弹窗
	pcall(function() g_LoadTurn = Game.GetGameTurn() end)
	-- 非汉玩家不碰其脚本存档（SanitizeQueue 丢弃残留时会写档）
	if IsHan(P()) then SanitizeQueue() end
	print("[Han] EventsTrigger ready, era=" .. tostring(HanEventsData.CurrentEra()))
end)

--==========================================================================================================================
-- 启动
--==========================================================================================================================
BuildProbe()
LoadVars()

-- 供调试/外部调用
function TR.ForceCheck() CheckAll() end
function TR.ReloadVars() LoadVars() end
-- 弹窗关闭后调用：队列里还有内容就按 CheckAll 的同一规则弹下一条。
-- 排序与 CheckAll 保持一致（era 升序，同 era 按 id），否则接续顺序会乱。
function TR.ShowQueued()
	local q = HanEventsData.GetQueue()
	if not q or #q == 0 then return nil end
	table.sort(q, function(a, b)
		local ea, eb = HanEventsData.Get(a), HanEventsData.Get(b)
		if not ea or not eb then return a < b end
		if ea.era ~= eb.era then return ea.era < eb.era end
		return a < b
	end)
	local id = q[1]
	print("[Han] Event: 接力弹下一条 " .. tostring(id) .. "（队列余 " .. #q .. "）")
	pcall(function() LuaEvents.HanEvents_Show(id) end)
	return id
end

function TR.ShowFirstUnfinished()
	for _, ev in ipairs(HanEventsData.LIST) do
		if not HanEventsData.IsDone(ev.id) then
			pcall(function() LuaEvents.HanEvents_Show(ev.id) end)
			return ev.id
		end
	end
	return nil
end

print("[Han] EventsTrigger loaded")
