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
--     { k = "grantPolicy", id = "POLICY_X" }  授予假政策（承载全单位晋升）
--     { k = "moves", n = 1, scope = "..." }   移动力
--
--   晋升为什么用「假政策」而不是逐个 SetHasPromotion：
--     游戏里 SetHasPromotion 只影响当时已存在的单位。
--     要让「现在和以后所有该类型单位」都带晋升，正确链路是
--       Policy_FreePromotions（政策授予晋升 → 引擎对新单位自动下发）。
--     工程里 POLICY_SP_HAN_HIST_EVENT2 已经配好这层关系
--     （Policy_FreePromotions → PROMOTION_HAN_HISTORY2），
--     而 PROMOTION_HAN_HISTORY2 在 UnitPromotions_UnitCombats 里
--     已限定为 UNITCOMBAT_MOUNTED / UNITCOMBAT_ARMOR，
--     所以授予该政策 = 只给骑乘与装甲单位，且含未来单位。
--
--   数据由 gen_events_lua.py 从 EVENTS_55_PLAN.md 生成。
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

function F.TreasureImplemented()
	return true
end

function F.IsSelectable(eff)
	if type(eff) ~= "table" then return false end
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

-- 授予假政策：政策携带 Policy_FreePromotions，引擎自动给现在与未来的合规单位
local function ApplyGrantPolicy(p, eff)
	local pid = eff.id
	if not pid then
		print("[Han] Events: grantPolicy 缺 id")
		return true
	end
	local pidID = GameInfoTypes[pid]
	if not pidID then
		print("[Han] Events: DB 里没有政策 " .. tostring(pid))
		return true
	end
	if p:HasPolicy(pidID) then
		print("[Han] Events: 已有政策 " .. tostring(pid) .. "，跳过")
		return true
	end
	-- 第三个参数 true = bFree，不涨政策阈值
	pcall(function() p:SetHasPolicy(pidID, true, true) end)
	print("[Han] Events: 授予政策 " .. tostring(pid))
	return true
end

function F.Apply(eff)
	if type(eff) ~= "table" then
		print("[Han] Events: 效果不是表，跳过")
		return false
	end

	local p = P()
	if not p then return false end

	if eff.y then return ApplyYield(p, eff) end

	local k = eff.k

	if k == "treasure" then
		local ok, res = pcall(function() return HanRelics.Grant(eff.id) end)
		if not ok or not res then
			print("[Han] Events: 宝物入库失败 " .. tostring(eff.id))
		end
		return ok and res == true
	elseif k == "grantPolicy" then
		return ApplyGrantPolicy(p, eff)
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

print("[Han] EventsEffects loaded")
