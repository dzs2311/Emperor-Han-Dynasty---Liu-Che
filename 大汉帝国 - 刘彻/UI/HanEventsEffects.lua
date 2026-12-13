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

-- 事件产出用的「时代标尺」。
--
--   不要直接用 p:GetCurrentEra()：那是**科技时代**
--   （CvPlayer::GetCurrentEra → CvTeam::GetCurrentEra → m_eCurrentEra，
--   只在完成科技升时代时才更新）。
--
--   本项目自己的设计是「纪年与科技时代完全脱钩」——玩家靠战功/事功推编年，
--   编年跑到元鼎、元封时，科技时代完全可能还停在中世纪。
--   实测后果：金币长期卡在 (300 + 100×2) × 50% = 250 不动。
--
--   所以取两者较大值：两条进度轴里更快的那条决定产出。
-- 游戏速度带来的「伟人消耗收益」修正百分比。
--   CvUnit::getTradeGold()          → × UnitTradePercent
--   CvUnit::getMaxHurryProduction() → × UnitHurryPercent
--   标准 100 / 快速 67 / 史诗 150 / 马拉松 200，所以要读表不能写死。
local function SpeedPct(field)
	local v = 100
	pcall(function()
		local gs = GameInfo.GameSpeeds[Game.GetGameSpeedType()]
		if gs and gs[field] and gs[field] > 0 then v = gs[field] end
	end)
	return v
end

-- 事件产出用的时代 = 科技时代（CvPlayer::GetCurrentEra → CvTeam::GetCurrentEra）。
local function EraFor(p)
	local era = 0
	pcall(function() era = p:GetCurrentEra() or 0 end)
	return era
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
	greatPeople = function(p, n, eff)
		-- n 是「全帝国总量」，这里按城分摊。
		--
		-- 原来是每座城都加 n，而 ResolveYieldAmount 里 n 已经乘过城数，
		-- 于是实际总量 = n × 城数 = 基数 × 时代 × 城数² ——
		-- era=4、12 城时一次给 4320 点，能直接出 2~3 个伟人。
		-- 现在按城分摊，总量就是 n。
		--
		-- 类型由事件自己的题材决定（数据里的 gp 字段）：
		--   YX2 上林苑校猎 → ENGINEER     TC3 孔雀东南飞 → WRITER
		--   TS5 赵飞燕入宫 → ARTIST       ZH4 迢迢牵牛星 → WRITER
		--   HY4 知音何处寻 → MUSICIAN
		-- 没标的默认大科学家。
		local tCities = Cities(p)
		local iN = #tCities
		if iN == 0 then return end

		local gp = (type(eff) == "table" and eff.gp) or "SCIENTIST"
		local spec = GameInfoTypes["SPECIALIST_" .. gp] or GameInfoTypes.SPECIALIST_SCIENTIST
		if spec == nil then return end

		-- 至少每城 1 点，避免大城市多、总量小时被摊成 0
		local perCity = math.max(1, math.floor(n / iN + 0.5))
		for _, c in ipairs(tCities) do
			c:ChangeSpecialistGreatPersonProgressTimes100(spec, perCity * 100)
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
-- 一次事件的产出统一按「半个伟人」标定。
--
-- 伟人消耗收益（从 Units 表实测，不是原版默认值 —— SP 改过这些数）：
--   大商人   (BaseGold 1000 + NumGoldPerEra 500 × era) × UnitTradePercent%
--   大工程师 (BaseHurry 3000 + HurryMultiplier 100 × 城人口) × UnitHurryPercent%
--   大科学家 最近 2 回合科技总和（BaseBeakersTurnsToCount = 2，原版是 8）
--   大作家   最近 4 回合文化总和（BaseCultureTurnsToCount = 4，原版是 8）
--
--   这四处原来都按原版默认值写（300/100、300/30、8、8），
--   结果金币少给 3~5 倍、产能少给 10 倍、科学家兜底多给 4 倍。
--
-- ⚠ GetScienceYieldFromPreviousTurns / GetCultureYieldFromPreviousTurns
--   没有 Lua 绑定，拿不到「8 回合产出」，故科技/文化改用成本百分比近似。
--
-- 参数（互斥，优先级从上到下）：
--   merch = 50  大商人百分比： (300 + 100×era) × 50%   → 半个大商人
--   tech  = 40  当前科技成本百分比： GetResearchCost × 40%  ≈ 4 回合科技
--   pct   = 33  下一政策成本百分比： GetNextPolicyCost × 33% ≈ 4 回合文化
--   旧写法 n / per 仍可用（自动按时代缩放），保留兼容
local function ResolveYieldAmount(p, eff, era)
	local fn_era = 1 + era * 0.5

	if eff.merch then
		-- 大商人收益 = (BaseGold + NumGoldPerEra × era) × UnitTradePercent%
		--   数值取自 Units 表（UNIT_MERCHANT）：BaseGold=1000、NumGoldPerEra=500。
		--   原来这里写的是 300 / 100，比实际少了 3~5 倍 ——
		--   这就是「大商人一烧 3000、事件只给 250」的根因。
		local full = (1000 + 500 * era) * SpeedPct("UnitTradePercent") / 100
		return full * eff.merch / 100
	end

	if eff.tech then
		-- 当前研究中的科技：成本 × pct% ≈ 4 回合科技
		local cost = 0
		pcall(function()
			local tech = p:GetCurrentResearch()
			if tech and tech >= 0 then
				cost = p:GetResearchCost(tech) or 0
			end
		end)
		if cost <= 0 then
			-- 玩家没选科技时 GetCurrentResearch() 返回 -1，成本取不到，
			-- 原先会直接给出 0（选项显示「科技 +0」）。
			-- 退而用「当前科研产出 × 大科学家的回合数」。
			-- 注意：Units 表里 UNIT_SCIENTIST 的 BaseBeakersTurnsToCount 是 2，
			-- 不是原版的 8（SP 改过）。原来这里按 8 算，兜底值会放大 4 倍。
			local turns = 2
			pcall(function()
				local info = GameInfo.Units["UNIT_SCIENTIST"]
				if info and info.BaseBeakersTurnsToCount and info.BaseBeakersTurnsToCount > 0 then
					turns = info.BaseBeakersTurnsToCount
				end
			end)
			pcall(function()
				local rate = p:GetScience() or 0
				if rate > 0 then cost = rate * turns end
			end)
		end
		if cost <= 0 then
			-- 科研也是 0（开局第一回合）：给一个随时代增长的下限，
			-- 保证选项永远能兑付出正数，不出现 0。
			cost = 300 + 150 * era
		end
		return cost * eff.tech / 100
	end

	if eff.pct then
		-- 下一政策成本 × pct% ≈ 4 回合文化（一个政策约 12 回合）
		local cost = 0
		pcall(function() cost = p:GetNextPolicyCost() or 0 end)
		return cost * eff.pct / 100
	end

	-- 固定值 × 时代系数（× 城数）
	local n = (eff.n or 0) * fn_era
	if eff.per then
		n = n * math.max(1, #Cities(p))
	end

	-- 伟人点：再和「4 回合全帝国伟人点产出」取较大值。
	-- Civ5 的伟人阈值是 200 + 100 × 已产生伟人数，涨得比固定公式快得多，
	-- 固定值到中后期几乎推不动进度。用当前速率就自动跟随玩家的专家配置。
	if eff.y == "greatPeople" then
		local rate = 0
		pcall(function()
			for _, c in ipairs(Cities(p)) do
				if c.GetGreatPeopleRate then
					rate = rate + (c:GetGreatPeopleRate() or 0)
				end
			end
		end)
		if rate > 0 then
			local dynamic = rate * 4
			if dynamic > n then n = dynamic end
		end
	end

	return n
end

local function ApplyYield(p, eff)
	-- 产能只给首都：对标大工程师（单城加速，不是全国）。
	--   大工程师：BaseHurry(300) + HurryMultiplier(30) × 城市人口
	--   hurry = 50 → 半个大工程师
	-- 单独处理而非走 YIELD_DISPATCH，因为那张表是「所有城市各加」。
	if eff.hurry then
		local cap = p:GetCapitalCity()
		if not cap then return false end
		local pop = 1
		pcall(function() pop = cap:GetPopulation() or 1 end)
		-- 大工程师推进量 = (BaseHurry + HurryMultiplier × 城人口) × UnitHurryPercent%
		--   取自 Units 表（UNIT_ENGINEER）：BaseHurry=3000、HurryMultiplier=100。
		--   原来写的是 300 / 30，比实际少了约 10 倍。
		local full = (3000 + 100 * pop) * SpeedPct("UnitHurryPercent") / 100
		local n = math.floor(full * eff.hurry / 100 + 0.5)
		pcall(function()
			print(string.format("[Han] Event yield production(capital) = %d (pop=%d hurry=%s)",
				n, pop, tostring(eff.hurry)))
		end)
		pcall(function() cap:ChangeProduction(n) end)
		return true
	end

	local fn = YIELD_DISPATCH[eff.y]
	if not fn then
		print("[Han] Events: 未登记的产出 " .. tostring(eff.y))
		return false
	end

	local era = EraFor(p)

	local n = ResolveYieldAmount(p, eff, era)
	n = math.floor(n + 0.5)

	-- 百分比类产出至少给 1：科技/政策成本很低时（开局或刚换科技）
	-- cost × pct% 会向下取整成 0，卡片写着「科技 +50」却什么都没给。
	if n < 1 and (eff.merch or eff.tech or eff.pct) then n = 1 end

	-- 记录实际给量，便于日志核对（调试用，不影响逻辑）
	if eff.merch or eff.tech or eff.pct then
		pcall(function()
			print(string.format("[Han] Event yield %s = %d (era=%d%s)",
				tostring(eff.y), n, era,
				eff.merch and (" merch=" .. eff.merch) or
				eff.tech and (" tech=" .. eff.tech) or
				(" pct=" .. eff.pct)))
		end)
	end

	-- 第三个参数给需要区分子类型的产出用（目前只有 greatPeople 读 eff.gp）
	pcall(fn, p, n, eff)
	return true
end

-- 预估该选项此刻会给多少（供卡片显示具体数值）
-- 动态量：政策成本 / 科技成本 / 首都人口 / 时代 —— 只能运行时算
function F.Preview(eff)
	if type(eff) ~= "table" then return 0 end
	local p = P()
	if not p then return 0 end

	local era = EraFor(p)

	-- 首都产能（大工程师）
	if eff.hurry then
		local pop = 1
		pcall(function()
			local cap = p:GetCapitalCity()
			if cap then pop = cap:GetPopulation() or 1 end
		end)
		local full = (3000 + 100 * pop) * SpeedPct("UnitHurryPercent") / 100
		return math.floor(full * eff.hurry / 100 + 0.5)
	end

	-- 首都人口
	if eff.k == "popGrowth" then
		local pop = 1
		pcall(function()
			local cap = p:GetCapitalCity()
			if cap then pop = cap:GetPopulation() or 1 end
		end)
		local pct = eff.n or 12
		return math.max(1, math.floor(pop * pct / 100 + 0.5))
	end

	-- 影响力：45 起，随时代 +5（作用于所有已见城邦）
	if eff.k == "influence" then
		return (eff.n or 45) + 5 * era
	end

	-- 政策成本 / 科技成本 / 大商人
	if eff.pct or eff.tech or eff.merch then
		local n = math.floor(ResolveYieldAmount(p, eff, era) + 0.5)
		-- 与 ApplyYield 保持一致：百分比类产出至少 1，不为 0
		return (n < 1) and 1 or n
	end

	if eff.y then
		-- 统一走 ResolveYieldAmount，保证「卡片上显示的数」和「实际发放的数」一致。
		-- 原来这里自己按 (eff.n or 0)*(1+era*0.5) 又算一遍，
		-- 一旦 ResolveYieldAmount 里加了动态口径（金币 / 伟人点），两边就会对不上。
		local n = math.floor(ResolveYieldAmount(p, eff, era) + 0.5)
		return (n < 1) and 1 or n
	end

	return 0
end

-- 影响力：作用于**所有已见城邦**各加 amount（不是单个城邦）
-- 随游戏时代递增：45 + 5 × era（era 0 = 45，era 10 = 95）
-- 参照：大商人 Trade Mission 给单个城邦固定 30（原版不随时代）
local function ApplyInfluence(p, base)
	local era = EraFor(p)
	local amount = (base or 45) + 5 * era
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
		-- 黄金时代时长必须随游戏速度缩放（原版 CvGame::goldenAgeLength 如此）：
		--   快速 80% / 标准 100% / 史诗 125% / 马拉松 200%
		-- 不缩放的话，马拉松下 3 回合黄金时代的相对价值只有标准的 1/2。
		local base = eff.n or 0
		local pct = 100
		pcall(function()
			local eSpeed = Game.GetGameSpeedType()
			local info = eSpeed and GameInfo.GameSpeeds[eSpeed]
			if info and info.GoldenAgePercent and info.GoldenAgePercent > 0 then
				pct = info.GoldenAgePercent
			end
		end)
		local turns = math.max(1, math.floor(base * pct / 100 + 0.5))
		return pcall(function() p:ChangeGoldenAgeTurns(turns) end)
	elseif k == "influence" then
		return ApplyInfluence(p, eff.n or 0)
	elseif k == "building" then
		-- 赠送原版建筑给首都。已拥有该建筑时改给金币，避免白选。
		local bt = GameInfoTypes[eff.id]
		if not bt then
			print("[Han] Events: 未知建筑 " .. tostring(eff.id))
			return false
		end
		local okB = false
		pcall(function()
			local cap = p:GetCapitalCity()
			if not cap then return end
			local have = cap:GetNumRealBuilding(bt) or 0
			if have == 0 then
				cap:SetNumRealBuilding(bt, 1)
				okB = true
			end
		end)
		if not okB then
			-- 兜底补偿也用同一把时代标尺（科技时代 vs 编年取大），
			-- 否则编年跑得快时补偿会明显偏低。
			local era = EraFor(p)
			local gold = 300 + 100 * era
			print(string.format("[Han] Events: 建筑 %s 已有或不可用，改给 %d 金币",
				tostring(eff.id), gold))
			pcall(function() p:ChangeGold(gold) end)
		else
			print("[Han] Events: 赠送建筑 " .. tostring(eff.id))
		end
		return true
	elseif k == "unit" then
		-- 赠送模组特有单位到首都。InitUnit(type, x, y) 返回 unit 或 nil。
		-- 首都坐标被占时引擎会就近找空位；若仍失败则保底给金币，
		-- 避免玩家选了却什么都没拿到。
		local ut = GameInfoTypes[eff.id]
		if not ut then
			print("[Han] Events: 未知单位 " .. tostring(eff.id))
			return false
		end
		local okU = false
		pcall(function()
			local cap = p:GetCapitalCity()
			if not cap then return end
			local u = p:InitUnit(ut, cap:GetX(), cap:GetY())
			okU = (u ~= nil)
		end)
		if not okU then
			local era = EraFor(p)
			local gold = 300 + 100 * era
			print(string.format("[Han] Events: 单位 %s 生成失败，改给 %d 金币",
				tostring(eff.id), gold))
			pcall(function() p:ChangeGold(gold) end)
		else
			print("[Han] Events: 赠送单位 " .. tostring(eff.id))
		end
		return true
	elseif k == "popGrowth" then
		-- 首都人口按「当前人口的百分比」增加，最少 +1。
		-- 食物没有对应伟人（无「大农夫」），故直接给人口，避免食物箱溢出。
		-- 用百分比而非固定值：玩家后期首都可达 100 人口，
		-- 固定 +4 只占 4%，等于没有；按 12% 则后期给 +12，全程约占 10~15%。
		-- eff.n 若显式给出，视为「百分比」（默认 12）。
		return pcall(function()
			local cap = p:GetCapitalCity()
			if not cap then return end
			local pct = eff.n or 12
			local pop = cap:GetPopulation() or 1
			local add = math.max(1, math.floor(pop * pct / 100 + 0.5))
			cap:ChangePopulation(add, true)
		end)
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
