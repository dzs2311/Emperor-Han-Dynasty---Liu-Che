--==========================================================================================================================
-- 都护府 · 数据层（供 HanDuhuPanel 与 HanOverview 共用）
--   每个 Context 是独立 Lua state，全局变量不互通，故规则集中在这里，
--   两个界面各自 include 本文件，保证「辖区半径」「辖区城邦」判定完全一致。
--
--   注意：BUILDING_DUHU 由 Trait_FreeBuilding 按 BUILDINGCLASS_DUHU_DUMMY 发给每座城，
--         不能用 IsHasBuilding 判断都护府；真正的判定是「辖区半径内有城邦」。
--==========================================================================================================================

HanDuhuData = HanDuhuData or {}

local D = HanDuhuData
local MAX_MAJOR = GameDefines.MAX_MAJOR_CIVS
local MAX_PLAYERS = GameDefines.MAX_PLAYERS

-- 辖区半径：基础 8 格，赞助政策各 +1
function D.GetRange(iPlayer)
	local range = 10
	local p = Players[iPlayer]
	if p then
		pcall(function()
			if p:HasPolicy(GameInfoTypes.POLICY_PATRONAGE) then range = range + 1 end
			if p:HasPolicy(GameInfoTypes.POLICY_PATRONAGE_FINISHER) then range = range + 1 end
		end)
	end
	return range
end

-- 该城辖区内的城邦（半径内、存活的城邦首都）
function D.GetNearbyCityStates(pCity)
	local out = {}
	if not pCity then return out end
	local iPlayer = pCity:GetOwner()
	local range = D.GetRange(iPlayer)
	pcall(function()
		for i = MAX_MAJOR, MAX_PLAYERS - 2 do
			local minor = Players[i]
			if minor and minor:IsAlive() and minor:IsMinorCiv() then
				local cap = minor:GetCapitalCity()
				if cap then
					local dist = Map.PlotDistance(pCity:GetX(), pCity:GetY(),
						cap:GetX(), cap:GetY())
					if dist <= range then
						local ally = (minor:GetAlly() == iPlayer)
						local score = 0
						pcall(function()
							score = minor:GetMinorCivFriendshipWithMajor(iPlayer) or 0
						end)
						local rel = "neutral"
						if ally then
							rel = "ally"
						elseif score >= 30 then
							rel = "friend"
						elseif score < 0 then
							rel = "hostile"
						end
						out[#out + 1] = {
							minor = i,
							name = minor:GetName(),
							dist = dist,
							ally = ally,
							score = score,
							rel = rel,
							pop = cap:GetPopulation(),
							units = minor:GetNumMilitaryUnits(),
						}
					end
				end
			end
		end
	end)
	table.sort(out, function(a, b) return a.dist < b.dist end)
	return out
end

-- 都护府清单：辖区内有城邦的城市，按辖区城邦数降序
function D.GetDuhuCities(iPlayer)
	local out = {}
	local p = Players[iPlayer]
	if not p then return out end
	pcall(function()
		for c in p:Cities() do
			if not c:IsPuppet() then
				local states = D.GetNearbyCityStates(c)
				if #states > 0 then
					-- hasDuhu：与 HUD 计数统一口径
					local has = false
					pcall(function() has = c:IsHasBuilding(GameInfoTypes.BUILDING_DUHU) end)
					out[#out + 1] = {
						city = c, states = states, count = #states, hasDuhu = has,
					}
				end
			end
		end
	end)
	table.sort(out, function(a, b) return a.count > b.count end)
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
					if minor:GetAlly() == iPlayer then
						stats.ally = stats.ally + 1
					else
						local score = 0
						pcall(function()
							score = minor:GetMinorCivFriendshipWithMajor(iPlayer) or 0
						end)
						if score >= 30 then
							stats.friend = stats.friend + 1
						elseif score < 0 then
							stats.hostile = stats.hostile + 1
						else
							stats.neutral = stats.neutral + 1
						end
					end
				end
			end
		end
	end)
	return stats
end
