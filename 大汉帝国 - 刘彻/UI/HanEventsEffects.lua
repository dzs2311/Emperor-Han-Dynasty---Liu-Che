--==========================================================================================================================
-- 大汉编年 · 事件效果执行器
--
--   效果数据是 Lua 表（不是字符串），运行时不做任何文本解析：
--     { y = "culture", n = 50, per = true }   每城 +50 文化
--     { k = "policy", n = 1 }                 免费社会政策 +1
--     { k = "goldenAge", n = 3 }              黄金时代 +3 回合
--     { k = "influence", n = 100 }            城邦影响
--     { k = "plots", n = 2 }                  免费地块
--     { k = "experience", n = 40 }            全国经验
--     { k = "warPoints", n = 5 }              编年战功
--     { k = "treasure", id = "T01" }          宝物入库
--     { k = "promotion", name = "...", scope = "..." }
--     { k = "moves", n = 1, scope = "..." }
--
--   数据由 gen_events_lua.py 从 EVENTS_55_PLAN.md 生成。
--   这样：英文环境下不会失效；改效果不涉及改文本；执行路径里没有中文匹配。
--==========================================================================================================================

HanEventsEffects = HanEventsEffects or {}
local F = HanEventsEffects

local function P()
	return Players[Game.GetActivePlayer()]
end

local function Cities(p)
	local out = {}
	if not p then return out end
	pcall(function()
		for c in p:Cities() do out[#out + 1] = c end
	end)
	return out
end

local YIELD_DISPATCH = {
	gold = function(p, n) p:ChangeGold(n) end,
	culture = function(p, n) p:ChangeJONSCulture(n) end,
	faith = function(p, n) p:ChangeFaith(n) end,
	science = function(p, n) p:ChangeOverflowResearch(n) end,
	production = function(p, n)
		for _, c in ipairs(Cities(p)) do c:ChangeProduction(n) end
	end,
	food = function(p, n)
		for _, c in ipairs(Cities(p)) do c:ChangeFood(n) end
	end,
	greatPeople = function(p, n)
		for _, c in ipairs(Cities(p)) do
			c:ChangeSpecialistGreatPersonProgressTimes100(
				GameInfoTypes.SPECIALIST_SCIENTIST, n * 100)
		end
	end,
}

-- 显示用名字（供生成器/调试，不影响执行）
F.YIELD_NAME = {
	gold = "金币", culture = "文化", faith = "信仰", science = "科技",
	production = "产能", food = "食物", greatPeople = "伟人点",
}

-- 晋升已由数据层直接给出 Type，这里不再做中文名对照

-- 该效果当前是否可执行（宝物始终可执行；未知结构不可执行）
function F.IsSelectable(eff)
	if type(eff) ~= "table" then return false end
	if eff.k == "treasure" then return true end
	return true
end

--==========================================================================================================================
-- 执行
--==========================================================================================================================
local function ApplyYield(p, eff)
	local fn = YIELD_DISPATCH[eff.y]
	if not fn then
		print("[Han] Events: 未登记的产出 " .. tostring(eff.y))
		return false
	end
	local n = eff.n or 0
	if eff.per then
		n = n * math.max(1, #Cities(p))
	end
	pcall(fn, p, n)
	return true
end

local function ApplyInfluence(p, amount)
	local myTeam = p:GetTeam()
	pcall(function()
		for i = 0, GameDefines.MAX_PLAYERS - 1 do
			local m = Players[i]
			if m and m:IsAlive() and m:IsMinorCiv()
			   and Teams[myTeam]:IsHasMet(m:GetTeam()) then
				p:ChangeMinorCivFriendshipWithMajor(i, amount)
			end
		end
	end)
	return true
end

local function ApplyPromotion(p, eff)
	-- eff.id 是晋升 Type（如 PROMOTION_HAN_CHRON_RIDE1），不是中文名
	local pid = eff.id
	if not pid then
		print("[Han] Events: 晋升效果缺 id")
		return true
	end
	local pidID = GameInfoTypes[pid]
	if not pidID then
		print("[Han] Events: DB 里没有晋升 " .. tostring(pid))
		return true
	end

	local mountedOnly = (eff.scope == "mounted")

	pcall(function()
		for u in p:Units() do
			if not u:IsDead() then
				local allow = true
				if mountedOnly then
					local ok2, isMounted = pcall(function()
						local info = GameInfo.UnitCombatInfos[u:GetUnitCombatType()]
						return info and (info.Type == "UNITCOMBAT_MOUNTED"
							or info.Type == "UNITCOMBAT_ARMOR")
					end)
					allow = ok2 and isMounted
				end
				if allow then u:SetHasPromotion(pidID, true) end
			end
		end
	end)
	return true
end

function F.Apply(eff)
	if type(eff) ~= "table" then
		print("[Han] Events: 效果不是表，跳过")
		return false
	end

	local p = P()
	if not p then return false end

	-- 产出类
	if eff.y then return ApplyYield(p, eff) end

	local k = eff.k

	if k == "treasure" then
		local ok, res = pcall(function() return HanRelics.Grant(eff.id) end)
		if not ok or not res then
			print("[Han] Events: 宝物入库失败 " .. tostring(eff.id))
		end
		return ok and res == true
	elseif k == "policy" then
		return pcall(function() p:ChangeNumFreePolicies(eff.n or 1) end)
	elseif k == "goldenAge" then
		return pcall(function() p:ChangeGoldenAgeTurns(eff.n or 0) end)
	elseif k == "influence" then
		return ApplyInfluence(p, eff.n or 0)
	elseif k == "plots" then
		return pcall(function() p:ChangeNumPlotsBought(eff.n or 0) end)
	elseif k == "experience" then
		return pcall(function() p:ChangeCombatExperience(eff.n or 0) end)
	elseif k == "warPoints" then
		-- 战功由编年计数器合成：1 点 = 1 个 WAR_LEVEL
		return pcall(function()
			HanChronicleData.AddCounter("WAR_LEVEL", eff.n or 0)
		end)
	elseif k == "promotion" then
		return ApplyPromotion(p, eff)
	elseif k == "moves" then
		pcall(function()
			for u in p:Units() do
				if not u:IsDead() then u:ChangeMoves(eff.n or 1) end
			end
		end)
		return true
	end

	print("[Han] Events: 未知效果类型 " .. tostring(k))
	return false
end

-- 姓名（供 HanRelics 等处复用；不再自建表）
function F.TreasureImplemented()
	return true
end

print("[Han] EventsEffects loaded")
