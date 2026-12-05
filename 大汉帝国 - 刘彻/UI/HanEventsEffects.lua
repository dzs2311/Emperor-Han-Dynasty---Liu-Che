--==========================================================================================================================
-- 大汉编年 · 事件效果执行器
--
--   原则（与规划文档一致）：
--     1. 所有效果即时结算，不产生需要读档重算的运行时状态
--     2. 只用引擎真实接口，不造临时政策 / 隐藏建筑 / 不改全局 DB
--     3. 产出类一律「每城各得一份」，总量随城市数放大
--
--   支持的效果语法：
--     金+N/城   文化+N/城   信仰+N/城   科技+N/城
--     产能+N/城  食物+N/城   伟人点+N/城
--     政策+1    黄金时代+N回合   影响+N   地块+N   经验+N   战功+N
--     晋升:名（范围）   移动+1（范围）
--     宝物:T04  ← 未实装，返回 false 表示不可选
--==========================================================================================================================

HanEventsEffects = HanEventsEffects or {}

local F = HanEventsEffects

local function P()
	return Players[Game.GetActivePlayer()]
end

-- 城市列表
local function Cities(p)
	local out = {}
	if not p then return out end
	pcall(function()
		for c in p:Cities() do out[#out + 1] = c end
	end)
	return out
end

-- ---- 宝物（未实装，返回 false 让上层置灰）----
local TREASURES = {
	T04 = "受命于天", T05 = "苏武持节",
	T07 = "长信宫灯", T10 = "玉匣金缕",
}

function F.TreasureImplemented()
	return false
end

-- 注意：Lua 的 pattern 不支持 `|` 交替（那是正则语法），
-- 所以多选一必须用白名单表判定，不能写成 "^(金|文化|...)"。
local YIELDS = {
	["金"] = true, ["文化"] = true, ["信仰"] = true, ["科技"] = true,
	["产能"] = true, ["食物"] = true, ["伟人点"] = true,
}

-- 解析效果字符串 → { kind, amount, perCity, scope }
function F.Parse(eff)
	if not eff or eff == "" then return nil end

	-- 宝物
	local tid = string.match(eff, "^宝物:(T%d+)$")
	if tid then
		return { kind = "treasure", id = tid, name = TREASURES[tid] or tid }
	end

	-- 产出类（可带 /城）。
	-- 不能用 `[^%+]` 之类的字符类去剥中文，理由同上（按字节判定）。
	-- 反过来做：先认 `汉字+N/城` 的整体形状，再用白名单确认这个汉字是合法产出名。
	local y, n = string.match(eff, "^(.-)%+(%d+)(/城)$")
	if y and YIELDS[y] then
		return { kind = "yield", yield = y, amount = tonumber(n), perCity = true }
	end

	if eff == "政策+1" then
		return { kind = "policy", amount = 1 }
	end

	local ga = string.match(eff, "^黄金时代%+(%d+)回合$")
	if ga then
		return { kind = "goldenage", amount = tonumber(ga) }
	end

	local inf = string.match(eff, "^影响%+(%d+)$")
	if inf then
		return { kind = "influence", amount = tonumber(inf) }
	end

	local pl = string.match(eff, "^地块%+(%d+)$")
	if pl then
		return { kind = "plots", amount = tonumber(pl) }
	end

	local exp = string.match(eff, "^经验%+(%d+)$")
	if exp then
		return { kind = "experience", amount = tonumber(exp) }
	end

	local war = string.match(eff, "^战功%+(%d+)$")
	if war then
		return { kind = "warpoint", amount = tonumber(war) }
	end

	-- 括号里包范围。
	-- 注意两处 Lua 与正则的差异：
	--   1. 非贪婪是 `.-`，不是 `.+?`（Lua 没有 `+?`）
	--   2. `[^（]` 这类「排除某多字节汉字」的字符类不可用——
	--      Lua 字符类按字节判定，`（` 是 EF BC 88，`[^（]` 会排除 EF/BC/88 三个字节，
	--      而 `有`（E6 9C 89）的末字节正是 89，会被误截断。
	-- 所以一律用 `.-` 做最小匹配。
	local pname, scope = string.match(eff, "^晋升:(.-)（(.-)）$")
	if pname then
		return { kind = "promotion", name = pname, scope = scope }
	end

	local pname2 = string.match(eff, "^晋升:(.+)$")
	if pname2 then
		return { kind = "promotion", name = pname2, scope = "" }
	end

	if eff == "移动+1（该单位）" then
		return { kind = "moves", amount = 1, scope = "该单位" }
	end

	local mv = string.match(eff, "^移动%+1（(.+)）$")
	if mv then
		return { kind = "moves", amount = 1, scope = mv }
	end

	return nil
end

--==========================================================================================================================
-- 各效果执行
--==========================================================================================================================
-- 注意：中文不能作为 Lua 的裸标识符键（`金 = ...` 会编译失败），
--       必须写 `["金"] = ...`。本文件所有中文效果名一律用字符串字面量比较。
local function ApplyYield(p, kind, amount)
	local cities = Cities(p)
	local total = amount * math.max(1, #cities)

	if kind == "金" then
		p:ChangeGold(total)
		return true
	elseif kind == "文化" then
		p:ChangeJONSCulture(total)
		return true
	elseif kind == "信仰" then
		p:ChangeFaith(total)
		return true
	elseif kind == "科技" then
		p:ChangeOverflowResearch(total)
		return true
	elseif kind == "产能" then
		for _, c in ipairs(cities) do c:ChangeProduction(amount) end
		return true
	elseif kind == "食物" then
		for _, c in ipairs(cities) do c:ChangeFood(amount) end
		return true
	elseif kind == "伟人点" then
		-- 每城各加一点伟人点进度（用总进度近似）
		local ok = pcall(function()
			for _, c in ipairs(cities) do
				c:ChangeSpecialistGreatPersonProgressTimes100(
					GameInfoTypes.SPECIALIST_SCIENTIST, amount * 100)
			end
		end)
		return ok
	end
	return false
end

-- 影响：对全部已接触城邦（IsHasMet 是 Team 的方法，Player 上没有）
-- 注意：即使一个城邦都没接触过也返回 true——效果是「发影响」，
-- 无人可发只是空操作，不该让玩家因此无法选中这个选项。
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

-- 晋升：按范围找单位
local PROMO_MAP = {
	["骑术一级"] = "PROMOTION_HAN_CHRON_RIDE1",
	["攻击+10%"] = "PROMOTION_HAN_CHRON_ATK10",
}

local function ApplyPromotion(p, name, scope)
	local pid = PROMO_MAP[name]
	if not pid then
		print("[Han] Events: 未登记的晋升 " .. tostring(name))
		return true          -- 不阻塞玩家选择，只在日志里报
	end
	local pidID = GameInfoTypes[pid]
	if not pidID then
		print("[Han] Events: DB 里没有晋升 " .. tostring(pid))
		return true
	end

	pcall(function()
		for u in p:Units() do
			if not u:IsDead() then
				local match = true
				if scope and (string.find(scope, "骑乘", 1, true) or string.find(scope, "骑兵", 1, true)) then
					local ok2, mounted = pcall(function()
						local ct = u:GetUnitCombatType()
						local info = GameInfo.UnitCombatInfos[ct]
						return info and (info.Type == "UNITCOMBAT_MOUNTED" or info.Type == "UNITCOMBAT_ARMOR")
					end)
					match = ok2 and mounted
				end
				if match then u:SetHasPromotion(pidID, true) end
			end
		end
	end)
	return true
end

local function ApplyMoves(p, amount, scope)
	pcall(function()
		for u in p:Units() do
			if not u:IsDead() then
				u:ChangeMoves(amount)
			end
		end
	end)
	return true
end

--==========================================================================================================================
-- 主入口
--==========================================================================================================================
-- 返回 true 表示执行成功；false 表示不可用（如宝物未实装）
function F.Apply(eff)
	local d = F.Parse(eff)
	if not d then
		print("[Han] Events: 未识别的效果 " .. tostring(eff))
		return false
	end

	local p = P()
	if not p then return false end

	if d.kind == "treasure" then
		-- 宝物系统未实装：置灰
		return false
	end

	if d.kind == "yield" then
		return ApplyYield(p, d.yield, d.amount)
	elseif d.kind == "policy" then
		local ok = pcall(function() p:ChangeNumFreePolicies(d.amount) end)
		return ok
	elseif d.kind == "goldenage" then
		local ok = pcall(function() p:ChangeGoldenAgeTurns(d.amount) end)
		return ok
	elseif d.kind == "influence" then
		return ApplyInfluence(p, d.amount)
	elseif d.kind == "plots" then
		local ok = pcall(function() p:ChangeNumPlotsBought(d.amount) end)
		return ok
	elseif d.kind == "experience" then
		local ok = pcall(function() p:ChangeCombatExperience(d.amount) end)
		return ok
	elseif d.kind == "warpoint" then
		local ok = pcall(function() HanChronicleData.AddWarPoints(d.amount) end)
		return ok
	elseif d.kind == "promotion" then
		return ApplyPromotion(p, d.name, d.scope)
	elseif d.kind == "moves" then
		return ApplyMoves(p, d.amount, d.scope)
	end

	return false
end

-- 该效果当前是否可选（宝物未实装 → false）
function F.IsSelectable(eff)
	local d = F.Parse(eff)
	if not d then return true end
	if d.kind == "treasure" then return F.TreasureImplemented() end
	return true
end

print("[Han] EventsEffects loaded")
