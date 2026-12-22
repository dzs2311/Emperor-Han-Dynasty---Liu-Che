--==========================================================================================================================
-- 都护府 · 数据层（供 HanDuhuPanel 与 HanOverview 共用）
--   每个 Context 是独立 Lua state，全局变量不互通，故规则集中在这里，
--   两个界面各自 include 本文件，保证「辖区半径」「领护城邦」判定完全一致。
--
--   说明：BUILDING_DUHU 通过 Civilization_BuildingClassOverrides 覆盖
--         BUILDINGCLASS_DUHU_DUMMY 得到，是真正建在城里的建筑；判定都护府用
--         IsHasBuilding(BUILDING_DUHU)（与 HUD 计数口径一致）。
--         领护名单/关系档位/产出/维护费/城防全部以 MPDLL 的 BuildingCityAura 为准。
--==========================================================================================================================

HanDuhuData = HanDuhuData or {}

local D = HanDuhuData
local MAX_MAJOR = GameDefines.MAX_MAJOR_CIVS
local MAX_PLAYERS = GameDefines.MAX_PLAYERS
local AURA = "HAN_DUHU"

-- 辖区半径：优先 C++；旧 DLL 无接口时回退到 DB 的 Building_CityAuras / Policy_BuildingCityAuraRange
function D.GetRange(iPlayer)
	local p = Players[iPlayer]
	if p and p.GetBuildingCityAuraRange then
		local ok, range = pcall(function() return p:GetBuildingCityAuraRange(AURA) end)
		if ok and range and range > 0 then return range end
	end
	local base = 0
	pcall(function()
		for row in GameInfo.Building_CityAuras() do
			if row.Type == AURA then base = row.BaseRange or 0 break end
		end
		if p and base > 0 then
			for row in GameInfo.Policy_BuildingCityAuraRange() do
				if row.AuraType == AURA then
					local pid = GameInfoTypes[row.PolicyType]
					if pid and p:HasPolicy(pid) then
						base = base + (row.RangeChange or 0)
					end
				end
			end
		end
	end)
	return base
end

-- 该城实际领护的城邦（来自 C++ GetBuildingCityAuraClaims 的 byCity，已含上限/排名/关系过滤）
function D.GetNearbyCityStates(pCity)
	local out = {}
	if not pCity then return out end
	local iPlayer = pCity:GetOwner()
	local p = Players[iPlayer]
	if not p or not p.GetBuildingCityAuraClaims then return out end
	local ok, cl = pcall(function() return p:GetBuildingCityAuraClaims(AURA) end)
	if not ok or type(cl) ~= "table" then return out end
	local list = cl.byCity and cl.byCity[pCity:GetID()] or {}
	for _, e in ipairs(list) do
		local iMinor = e.minor or e.targetPlayer
		local pMinor = iMinor and Players[iMinor]
		if pMinor and pMinor:IsAlive() and pMinor:IsMinorCiv() then
			local pCap = nil
			pcall(function() pCap = pMinor:GetCityByID(e.city) end)
			if not pCap then
				pcall(function() pCap = pMinor:GetCapitalCity() end)
			end
			local rel = "neutral"
			pcall(function()
				rel = p:GetCityStateRelationTier(iMinor, AURA) or "neutral"
			end)
			local score = 0
			pcall(function()
				score = pMinor:GetMinorCivFriendshipWithMajor(iPlayer) or 0
			end)
			local dist = e.dist or 0
			if pCap then
				pcall(function()
					dist = Map.PlotDistance(pCity:GetX(), pCity:GetY(), pCap:GetX(), pCap:GetY())
				end)
			end
			out[#out + 1] = {
				minor = iMinor,
				name = pMinor:GetName(),
				dist = dist,
				ally = (rel == "ally"),
				score = score,
				rel = rel,
				pop = pCap and pCap:GetPopulation() or (e.pop or 0),
				units = pMinor:GetNumMilitaryUnits(),
				rank = e.rank or 0,
				cap = e.cap or 0,
				sliceCount = e.sliceCount or 1,
			}
		end
	end
	table.sort(out, function(a, b)
		if a.dist ~= b.dist then return a.dist < b.dist end
		return a.minor < b.minor
	end)
	return out
end

-- 都护府清单：已建都护府建筑（非傀儡）的城市，按领护城邦数降序
function D.GetDuhuCities(iPlayer)
	local out = {}
	local p = Players[iPlayer]
	if not p then return out end
	local bid = GameInfoTypes and GameInfoTypes.BUILDING_DUHU
	pcall(function()
		for c in p:Cities() do
			if not c:IsPuppet() and (bid == nil or c:IsHasBuilding(bid)) then
				local states = D.GetNearbyCityStates(c)
				out[#out + 1] = {
					city = c, states = states, count = #states,
				}
			end
		end
	end)
	table.sort(out, function(a, b)
		if a.count ~= b.count then return a.count > b.count end
		return a.city:GetID() < b.city:GetID()
	end)
	return out
end

-- 全玩家范围内的城邦关系统计（只算已接触的）
function D.GetRelationStats(iPlayer)
	local stats = { ally = 0, friend = 0, neutral = 0, hostile = 0, total = 0 }
	local p = Players[iPlayer]
	if not p then return stats end
	pcall(function()
		for i = MAX_MAJOR, MAX_PLAYERS - 2 do
			local minor = Players[i]
			if minor and minor:IsAlive() and minor:IsMinorCiv() then
				-- IsHasMet 是 Team 的方法（Player 上没有），用 Team 判定是否已接触
				local met = false
				pcall(function()
					met = Teams[p:GetTeam()]:IsHasMet(minor:GetTeam())
				end)
				if met then
					stats.total = stats.total + 1
					local rel = "neutral"
					pcall(function()
						rel = p:GetCityStateRelationTier(i, AURA) or "neutral"
					end)
					if rel == "ally" then
						stats.ally = stats.ally + 1
					elseif rel == "friend" then
						stats.friend = stats.friend + 1
					elseif rel == "hostile" then
						stats.hostile = stats.hostile + 1
					else
						stats.neutral = stats.neutral + 1
					end
				end
			end
		end
	end)
	return stats
end

-- 城防摘要：从 DB 的 BuildingCityAura_TargetModifiers(DEFENSE) 计算「每领护一处」的
-- 基础值与我方驻军加成，避免在面板里写死 25*(1+era)。
function D.GetGuardFormula(iPlayer)
	local p = Players[iPlayer]
	local era = 0
	if p then pcall(function() era = p:GetCurrentEra() or 0 end) end
	local base, extra = 0, 0
	pcall(function()
		for row in GameInfo.BuildingCityAura_TargetModifiers() do
			if row.AuraType == AURA and row.Kind == "DEFENSE" then
				local perLevel = row.DefensePerLevel or 0
				local baseLevel = (row.BaseAmount or 0) + (row.PerClaim or 0) + (row.PerEra or 0) * era
				local garrison = (row.GarrisonBase or 0) + (row.GarrisonPerEra or 0) * era
				base = baseLevel * perLevel / 100
				extra = garrison * perLevel / 100
				break
			end
		end
	end)
	return math.floor(base + 0.5), math.floor(extra + 0.5)
end
