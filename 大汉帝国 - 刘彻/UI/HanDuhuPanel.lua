--[[ ==========================================================================
  都护府：地图城市标记 + 单城管理面板
  - 标记：己方拥有口BUILDING_DUHU 的城市，在其格子上方显示「都护」按钮（世界坐标锚定）
  - 面板：该城覆盖的城邦（距离 ≤10）、同盟状态、人口/兵力与单城邦文化加成
  - 公式与 Han Script.lua 的 HanCityDoInstantYieldFromCityState 一致
========================================================================== ]]

include("InstanceManager")
include("FLuaVector.lua")
include("IconSupport")
include("HanCivGate")

print("[Han] DuhuPanel loading")

local g_DuhuID = GameInfoTypes["BUILDING_DUHU"]
local g_iMaxMajor = GameDefines.MAX_MAJOR_CIVS
local g_iMaxPlayers = GameDefines.MAX_PLAYERS
local g_bOpen = false
local g_iCityID = -1
local g_Marks = {}          -- { {anchor=control, x=gridX, y=gridY}, ... }

local function ActiveHumanHan()
	local p = Players[Game.GetActivePlayer()]
	return p ~= nil and p:IsHuman() and HanCiv.IsHan(p)
end

-- 徽记：45 档（格 45 / 内容 30 = 2/3），可见宽约 30
local g_MarkSize = 30
local g_MarkGap = 12

-- 城旗锚点比地面格点高 35 世界单位：
-- CityBannerManager.lua 里 WorldPositionOffset = { x = 0, y = 0, z = 35 }
local g_WorldOffset = { x = 0, y = 0, z = 35 }

-- 城市库 TXT_KEY → 郡国 TXT_KEY（数据来源 MERIT_MIL12.html 第六表；郡国名在 Text XML 里）
local g_JunByCity = {
	["TXT_KEY_HAN_HOU_S00"] = "TXT_KEY_HAN_HOU_J00",  ["TXT_KEY_HAN_HOU_S05"] = "TXT_KEY_HAN_HOU_J05",
	["TXT_KEY_HAN_HOU_S11"] = "TXT_KEY_HAN_HOU_J11",  ["TXT_KEY_HAN_HOU_S56"] = "TXT_KEY_HAN_HOU_J56",
	["TXT_KEY_HAN_HOU_S39"] = "TXT_KEY_HAN_HOU_J39",  ["TXT_KEY_HAN_HOU_S33"] = "TXT_KEY_HAN_HOU_J33",
	["TXT_KEY_HAN_HOU_S46"] = "TXT_KEY_HAN_HOU_J46",  ["TXT_KEY_HAN_HOU_S48"] = "TXT_KEY_HAN_HOU_J48",
	["TXT_KEY_HAN_HOU_S70"] = "TXT_KEY_HAN_HOU_J70",  ["TXT_KEY_HAN_HOU_S52"] = "TXT_KEY_HAN_HOU_J52",
	["TXT_KEY_HAN_HOU_S20"] = "TXT_KEY_HAN_HOU_J20",  ["TXT_KEY_HAN_HOU_S40"] = "TXT_KEY_HAN_HOU_J40",
	["TXT_KEY_HAN_HOU_S01"] = "TXT_KEY_HAN_HOU_J07",  ["TXT_KEY_HAN_HOU_S02"] = "TXT_KEY_HAN_HOU_J62",
	["TXT_KEY_HAN_HOU_S03"] = "TXT_KEY_HAN_HOU_J63",  ["TXT_KEY_HAN_HOU_S06"] = "TXT_KEY_HAN_HOU_J68",
	["TXT_KEY_HAN_HOU_S04"] = "TXT_KEY_HAN_HOU_J69",  ["TXT_KEY_HAN_HOU_S68"] = "TXT_KEY_HAN_HOU_J71",
	["TXT_KEY_HAN_HOU_S69"] = "TXT_KEY_HAN_HOU_J65",  ["TXT_KEY_HAN_HOU_S71"] = "TXT_KEY_HAN_HOU_J64",
	["TXT_KEY_HAN_HOU_S53"] = "TXT_KEY_HAN_HOU_J57",  ["TXT_KEY_HAN_HOU_S07"] = "TXT_KEY_HAN_HOU_J51",
	["TXT_KEY_HAN_HOU_S08"] = "TXT_KEY_HAN_HOU_J55",  ["TXT_KEY_HAN_HOU_S09"] = "TXT_KEY_HAN_HOU_J50",
	["TXT_KEY_HAN_HOU_S10"] = "TXT_KEY_HAN_HOU_J49",  ["TXT_KEY_HAN_HOU_S12"] = "TXT_KEY_HAN_HOU_J43",
	["TXT_KEY_HAN_HOU_S13"] = "TXT_KEY_HAN_HOU_J42",  ["TXT_KEY_HAN_HOU_S94"] = "TXT_KEY_HAN_HOU_J75",
	["TXT_KEY_HAN_HOU_S95"] = "TXT_KEY_HAN_HOU_J76",  ["TXT_KEY_HAN_HOU_S96"] = "TXT_KEY_HAN_HOU_J19",
	["TXT_KEY_HAN_HOU_S62"] = "TXT_KEY_HAN_HOU_J15",  ["TXT_KEY_HAN_HOU_S63"] = "TXT_KEY_HAN_HOU_J16",
	["TXT_KEY_HAN_HOU_S64"] = "TXT_KEY_HAN_HOU_J22",  ["TXT_KEY_HAN_HOU_S65"] = "TXT_KEY_HAN_HOU_J23",
	["TXT_KEY_HAN_HOU_S66"] = "TXT_KEY_HAN_HOU_J80",  ["TXT_KEY_HAN_HOU_S99"] = "TXT_KEY_HAN_HOU_J81",
	["TXT_KEY_HAN_HOU_S61"] = "TXT_KEY_HAN_HOU_J27",  ["TXT_KEY_HAN_HOU_S67"] = "TXT_KEY_HAN_HOU_J30",
	["TXT_KEY_HAN_HOU_S100"] = "TXT_KEY_HAN_HOU_J25",  ["TXT_KEY_HAN_HOU_S54"] = "TXT_KEY_HAN_HOU_J01",
	["TXT_KEY_HAN_HOU_S51"] = "TXT_KEY_HAN_HOU_J02",  ["TXT_KEY_HAN_HOU_S86"] = "TXT_KEY_HAN_HOU_J03",
	["TXT_KEY_HAN_HOU_S101"] = "TXT_KEY_HAN_HOU_J04",  ["TXT_KEY_HAN_HOU_S55"] = "TXT_KEY_HAN_HOU_J06",
	["TXT_KEY_HAN_HOU_S84"] = "TXT_KEY_HAN_HOU_J08",  ["TXT_KEY_HAN_HOU_S85"] = "TXT_KEY_HAN_HOU_J09",
	["TXT_KEY_HAN_HOU_S57"] = "TXT_KEY_HAN_HOU_J10",  ["TXT_KEY_HAN_HOU_S58"] = "TXT_KEY_HAN_HOU_J12",
	["TXT_KEY_HAN_HOU_S59"] = "TXT_KEY_HAN_HOU_J09",  ["TXT_KEY_HAN_HOU_S60"] = "TXT_KEY_HAN_HOU_J14",
	["TXT_KEY_HAN_HOU_S98"] = "TXT_KEY_HAN_HOU_J17",  ["TXT_KEY_HAN_HOU_S41"] = "TXT_KEY_HAN_HOU_J18",
	["TXT_KEY_HAN_HOU_S43"] = "TXT_KEY_HAN_HOU_J21",  ["TXT_KEY_HAN_HOU_S44"] = "TXT_KEY_HAN_HOU_J24",
	["TXT_KEY_HAN_HOU_S45"] = "TXT_KEY_HAN_HOU_J26",  ["TXT_KEY_HAN_HOU_S42"] = "TXT_KEY_HAN_HOU_J28",
	["TXT_KEY_HAN_HOU_S47"] = "TXT_KEY_HAN_HOU_J29",  ["TXT_KEY_HAN_HOU_S49"] = "TXT_KEY_HAN_HOU_J31",
	["TXT_KEY_HAN_HOU_S50"] = "TXT_KEY_HAN_HOU_J32",  ["TXT_KEY_HAN_HOU_S102"] = "TXT_KEY_HAN_HOU_J34",
	["TXT_KEY_HAN_HOU_S35"] = "TXT_KEY_HAN_HOU_J35",  ["TXT_KEY_HAN_HOU_S87"] = "TXT_KEY_HAN_HOU_J36",
	["TXT_KEY_HAN_HOU_S36"] = "TXT_KEY_HAN_HOU_J37",  ["TXT_KEY_HAN_HOU_S37"] = "TXT_KEY_HAN_HOU_J38",
	["TXT_KEY_HAN_HOU_S88"] = "TXT_KEY_HAN_HOU_J41",  ["TXT_KEY_HAN_HOU_S38"] = "TXT_KEY_HAN_HOU_J44",
	["TXT_KEY_HAN_HOU_S34"] = "TXT_KEY_HAN_HOU_J45",  ["TXT_KEY_HAN_HOU_S89"] = "TXT_KEY_HAN_HOU_J47",
	["TXT_KEY_HAN_HOU_S25"] = "TXT_KEY_HAN_HOU_J53",  ["TXT_KEY_HAN_HOU_S82"] = "TXT_KEY_HAN_HOU_J54",
	["TXT_KEY_HAN_HOU_S26"] = "TXT_KEY_HAN_HOU_J58",  ["TXT_KEY_HAN_HOU_S27"] = "TXT_KEY_HAN_HOU_J56",
	["TXT_KEY_HAN_HOU_S28"] = "TXT_KEY_HAN_HOU_J58",  ["TXT_KEY_HAN_HOU_S29"] = "TXT_KEY_HAN_HOU_J61",
	["TXT_KEY_HAN_HOU_S30"] = "TXT_KEY_HAN_HOU_J66",  ["TXT_KEY_HAN_HOU_S31"] = "TXT_KEY_HAN_HOU_J67",
	["TXT_KEY_HAN_HOU_S32"] = "TXT_KEY_HAN_HOU_J72",  ["TXT_KEY_HAN_HOU_S21"] = "TXT_KEY_HAN_HOU_J73",
	["TXT_KEY_HAN_HOU_S81"] = "TXT_KEY_HAN_HOU_J74",  ["TXT_KEY_HAN_HOU_S24"] = "TXT_KEY_HAN_HOU_J77",
	["TXT_KEY_HAN_HOU_S79"] = "TXT_KEY_HAN_HOU_J78",  ["TXT_KEY_HAN_HOU_S80"] = "TXT_KEY_HAN_HOU_J79",
	["TXT_KEY_HAN_HOU_S23"] = "TXT_KEY_HAN_HOU_J82",
}
-- 有些版本 GetName() 直接返回显示名而不是 TXT_KEY：两种键都建索引
local tJunAdd = {}
for k, v in pairs(g_JunByCity) do
	local disp = Locale.ConvertTextKey(k)
	if disp and disp ~= k and tJunAdd[disp] == nil then tJunAdd[disp] = v end
end
for k, v in pairs(tJunAdd) do g_JunByCity[k] = v end



local g_MarkIM = InstanceManager:new("DuhuMark", "Anchor", Controls.DuhuMarkers)
local g_SubjMarkIM = InstanceManager:new("DuhuSubjMark", "Anchor", Controls.DuhuSubjMarks)
-- 列表内三个实例管理器在每次 rebuild 重建（见 rebuild），不能在建时固定：
-- rebuild 会 DestroyAllChildren，旧管理器会继续复用已被销毁的控件。
local g_RowIM = nil
local g_SectionIM = nil
local g_SubjIM = nil

--==========================================================================================================================
-- 说明：Civ5 的每个 InGameUIAddin 各自一个 Lua 状态，
--       本面板看不到 Lua/Han Script.lua 里的全局函数，所以这里自带一份（与引擎同算法）。
--==========================================================================================================================
local function LocalDuhuRange(iPlayer, iCity)
	local player = Players[iPlayer]
	if player and player.GetCityAuraRange then
		local ok, range = pcall(function() return player:GetCityAuraRange("HAN_DUHU") end)
		if ok and range and range > 0 then return range end
	end
	local iRange = 10
	if player == nil then return iRange end
	if player:HasPolicy(GameInfoTypes.POLICY_PATRONAGE) then iRange = iRange + 1 end
	if player:HasPolicy(GameInfoTypes.POLICY_PATRONAGE_FINISHER) then iRange = iRange + 1 end
	-- TODO 玉门关 +1、公元前 60 年 +1：等奇观与编年系统
	return iRange
end

local function LocalDuhuCap(iMinorPlayer)
	local pMinor = Players[iMinorPlayer]
	if pMinor == nil then return 1 end
	local pCapCity = pMinor:GetCapitalCity()
	local iPop = 1
	if pCapCity ~= nil then iPop = pCapCity:GetPopulation() end
	local iCap = 1 + math.floor((iPop - 1) / 5)
	if iCap > 3 then iCap = 3 end
	if iCap < 1 then iCap = 1 end
	return iCap
end

local function LocalDuhuSliceNames(tPick, n)
	-- 只有一家管辖时不加“道”前缀
	if n <= 1 then return {} end
	local xs, ys = {}, {}
	local maxDx, maxDy = 0, 0
	for k = 1, n do
		xs[k] = tPick[k].city.x
		ys[k] = tPick[k].city.y
	end
	for k = 2, n do
		for j = 1, k - 1 do
			local dx = math.abs(xs[k] - xs[j])
			local dy = math.abs(ys[k] - ys[j])
			if dx > maxDx then maxDx = dx end
			if dy > maxDy then maxDy = dy end
		end
	end
	local order = {}
	for k = 1, n do order[k] = k end
	local names
	if maxDy >= 1 and maxDy >= maxDx then
		names = (n == 2)
			and { "TXT_KEY_HAN_DUHU_SLICE_N", "TXT_KEY_HAN_DUHU_SLICE_S" }
			or  { "TXT_KEY_HAN_DUHU_SLICE_N", "TXT_KEY_HAN_DUHU_SLICE_M", "TXT_KEY_HAN_DUHU_SLICE_S" }
		table.sort(order, function(a, b) return ys[a] > ys[b] end)
	elseif maxDx >= 1 then
		names = (n == 2)
			and { "TXT_KEY_HAN_DUHU_SLICE_W", "TXT_KEY_HAN_DUHU_SLICE_E" }
			or  { "TXT_KEY_HAN_DUHU_SLICE_W", "TXT_KEY_HAN_DUHU_SLICE_M", "TXT_KEY_HAN_DUHU_SLICE_E" }
		table.sort(order, function(a, b) return xs[a] < xs[b] end)
	else
		names = (n == 2)
			and { "TXT_KEY_HAN_DUHU_SLICE_NEAR", "TXT_KEY_HAN_DUHU_SLICE_FAR" }
			or  { "TXT_KEY_HAN_DUHU_SLICE_NEAR", "TXT_KEY_HAN_DUHU_SLICE_M", "TXT_KEY_HAN_DUHU_SLICE_FAR" }
		table.sort(order, function(a, b) return tPick[a].dist < tPick[b].dist end)
	end
	local out = {}
	for rank = 1, n do out[order[rank]] = names[rank] end
	return out
end

local function LocalDuhuClaims(iPlayer)
	local out = { byCity = {}, byMinor = {} }
	local player = Players[iPlayer]
	if player == nil then return out end

	local tMine = {}
	for pCity in player:Cities() do
		if pCity:IsHasBuilding(GameInfoTypes.BUILDING_DUHU) and not pCity:IsPuppet() then
			tMine[#tMine + 1] = {
				id = pCity:GetID(), x = pCity:GetX(), y = pCity:GetY(),
				range = LocalDuhuRange(iPlayer, pCity:GetID()),
			}
		end
	end
	if #tMine == 0 then return out end

	for iMinor = GameDefines.MAX_MAJOR_CIVS, GameDefines.MAX_PLAYERS - 2 do
		local pMinor = Players[iMinor]
		if pMinor ~= nil and pMinor:IsAlive() and pMinor:IsMinorCiv() and pMinor:GetAlly() == iPlayer then
			local pCapCity = pMinor:GetCapitalCity()
			if pCapCity ~= nil then
				local iCap = LocalDuhuCap(iMinor)
				local tCand = {}
				for k = 1, #tMine do
					local c = tMine[k]
					local d = Map.PlotDistance(c.x, c.y, pCapCity:GetX(), pCapCity:GetY())
					if d <= c.range then
						tCand[#tCand + 1] = { city = c, dist = d }
					end
				end
				table.sort(tCand, function(a, b)
					if a.dist ~= b.dist then return a.dist < b.dist end
					return a.city.id < b.city.id
				end)
				local n = #tCand
				if n > iCap then n = iCap end
				if n > 0 then
					local tPick = {}
					for k = 1, n do tPick[k] = tCand[k] end
					local tNames = LocalDuhuSliceNames(tPick, n)
					for k = 1, n do
						local cid = tPick[k].city.id
						out.byCity[cid] = out.byCity[cid] or {}
						table.insert(out.byCity[cid], {
							minor = iMinor, dist = tPick[k].dist, rank = k,
							slice = tNames[k], sliceCount = n, cap = iCap,
						})
					end
					local tCityIDs = {}
					for k = 1, n do tCityIDs[k] = tPick[k].city.id end
					out.byMinor[iMinor] = { n = n, cap = iCap, cities = tCityIDs }
				end
			end
		end
	end
	return out
end



-- ---------------- 城旗宽度 ----------------
-- 各 InGameUIAddin 是独立 Lua 状态，拿不到 CityBannerManager 的实例，
-- 因此本地按它的公式复算：NameStack = 城名(TwCenMT18) + [宗教图标 32] + Padding 4，再加 60。
--==========================================================================================================================
-- 属国（内属傀儡）：面板侧归属与收益（与引擎同一套规则）
--==========================================================================================================================
-- 傀儡城可被几家都护府领护：1-4 人口 1 家，5-9 人口 2 家，10+ 人口 3 家（与城邦同规则）
local function LocalPuppetCap(iPop)
	local iCap = 1 + math.floor((iPop - 1) / 5)
	if iCap > 3 then iCap = 3 end
	if iCap < 1 then iCap = 1 end
	return iCap
end

function LocalDuhuPuppetClaims(iPlayer)
	local out = {}
	local player = Players[iPlayer]
	if player == nil then return out end

	local tDuhu = {}
	for pCity in player:Cities() do
		if pCity:IsHasBuilding(GameInfoTypes.BUILDING_DUHU) and not pCity:IsPuppet() then
			tDuhu[#tDuhu + 1] = { id = pCity:GetID(), x = pCity:GetX(), y = pCity:GetY(),
			                       range = LocalDuhuRange(iPlayer, pCity:GetID()) }
		end
	end
	if #tDuhu == 0 then return out end

	local tUsed = {}
	for pCity in player:Cities() do
		if pCity:IsPuppet() and not pCity:IsCapital() then
			local iPop = pCity:GetPopulation()
			local tCand = {}
			for k = 1, #tDuhu do
				local d = Map.PlotDistance(tDuhu[k].x, tDuhu[k].y, pCity:GetX(), pCity:GetY())
				if d <= tDuhu[k].range then
					tCand[#tCand + 1] = { city = tDuhu[k], dist = d }
				end
			end
			table.sort(tCand, function(a, b)
				if a.dist ~= b.dist then return a.dist < b.dist end
				return a.city.id < b.city.id
			end)
			-- 每家都护府算一道（与城邦同一套规则）；只有一家时不加前缀
			local iCap = LocalPuppetCap(iPop)
			local n = #tCand
			if n > iCap then n = iCap end
			local tPick = {}
			for k = 1, n do tPick[k] = tCand[k] end
			local tNames = LocalDuhuSliceNames(tPick, n)
			for k = 1, n do
				local iId = tPick[k].city.id
				tUsed[iId] = tUsed[iId] or 0
				if tUsed[iId] < 5 then
					tUsed[iId] = tUsed[iId] + 1
					out[iId] = out[iId] or {}
					local t = out[iId]
					t[#t + 1] = { city = pCity:GetID(), pop = iPop, dist = tPick[k].dist,
					              slice = tNames[k], sliceCount = n }
				end
			end
		end
	end
	return out
end

-- 城防开关：与 Han Script.lua 保持一致（建筑暂停时置 false，面板不显示城防）
local g_bDuhuGuardEnabled = true

-- 都护护城：每家 +25 基础；时代与驻军按“一座城”算一次
--   －－ 城防 = 25×(领护家数 + 时代) + 驻军 25×(1 + 时代)
-- 返回：总城防, 都护府部分, 驻军部分
local function LocalGuardClaimCount(iPlayer, iMinor, iCityID)
	local n = 0
	if iMinor ~= nil then
		local ok, cl = pcall(LocalDuhuClaims, iPlayer)
		if ok and cl and cl.byMinor and cl.byMinor[iMinor] then
			n = cl.byMinor[iMinor].n or 1
		end
	elseif iCityID ~= nil then
		local ok, tp = pcall(LocalDuhuPuppetClaims, iPlayer)
		if ok and tp then
			for _d, t in pairs(tp) do
				for k = 1, #t do
					if t[k].city == iCityID then n = n + 1 end
				end
			end
		end
	end
	if n < 1 then n = 1 end
	return n
end

local function LocalDuhuGuardParts(iPlayer, iX, iY, iMinor, iCityID)
	local player = Players[iPlayer]
	if player == nil then return 25, 25, 0 end
	local iEra = 0
	local okE, e = pcall(function() return player:GetCurrentEra() end)
	if okE and e then iEra = e end
	local iN = LocalGuardClaimCount(iPlayer, iMinor, iCityID)
	local iBase = 25 * (iN + iEra)
	local iExtra = 0
	if iX ~= nil and iY ~= nil then
		for pUnit in player:Units() do
			if Map.PlotDistance(iX, iY, pUnit:GetX(), pUnit:GetY()) <= 1 then
				iExtra = 25 * (1 + iEra)
				break
			end
		end
	end
	return iBase + iExtra, iBase, iExtra
end

local function LocalDuhuGuardValue(iPlayer, iX, iY, iMinor, iCityID)
	local iTotal = LocalDuhuGuardParts(iPlayer, iX, iY, iMinor, iCityID)
	return iTotal
end


function LocalDuhuPuppetYields(iPlayer, iCityID)
	local iEra = Players[iPlayer]:GetCurrentEra()
	local t = LocalDuhuPuppetClaims(iPlayer)[iCityID] or {}
	local iN, iPop = #t, 0
	for k = 1, iN do iPop = iPop + (t[k].pop or 0) end
	if iN == 0 then return 0, 0, 0, 0 end
	return 3 * iN * (1 + iEra), 3 * math.ceil(math.log(iPop + 1)) * (1 + iEra), iN, iPop
end

-- 城市横幅的宗教图标是否显示
--   引擎（SP CityBannerManager.lua）用的是 >= 0：
--       local bHasReligion = (city:GetReligiousMajority() >= 0)
--   因为 Religions 表里 RELIGION_PANTHEON 的索引就是 0，
--   只信神系、未信正式宗教的城市 eReligion = 0。
--   早先这里写成 > 0，把「只有神系」的城市判成无宗教，
--   少算 32px，导致都护府徽章压在旗面上（用户实测）。
local function hasReligiousIcon(pCity)
	local ok, e = pcall(function() return pCity:GetReligiousMajority() end)
	return ok and type(e) == "number" and e >= 0
end

-- 旗面上真正显示的名字：与 SP CityBannerManager.lua 的 CityName:SetText 完全同源
--   （city:GetNameKey() → ConvertTextKey → ToUpper）
-- 为什么要同源：TNL「真实世界」图会把城邦首都改名成「拉萨(布鲁塞尔)」
--   （TNL_NameList.lua 末尾 SetName(GetName().."("..城邦名..")")），
--   而 Player:GetName() 只有「布鲁塞尔」——按玩家名量宽度会少算 60+px，
--   徽章就压到旗右端的圆片上（2026-12 实测）。
local function bannerTextForCity(pCity)
	local ok, s = pcall(function()
		return Locale.ToUpper(Locale.ConvertTextKey(pCity:GetNameKey()))
	end)
	if ok and type(s) == "string" and s ~= "" then return s end
	return Locale.ConvertTextKey(pCity:GetName())
end

-- NameStack 结构（SP CityBannerManager.xml）：
--   Stack NameStack（Padding=2） = 城名 Label + ReligiousIconContainer(32×32)
-- DoResizeBanner（己方城市）：iWidth = NameStack:GetSizeX() + 60
local function bannerWidthForCity(pCity)
	local iName = 108
	local sName = bannerTextForCity(pCity)
	if Controls.DuhuMeasure and Controls.DuhuMeasureText then
		local ok, m = pcall(function()
			Controls.DuhuMeasureText:SetText(sName)
			Controls.DuhuMeasure:CalculateSize()
			return Controls.DuhuMeasure:GetSizeX()
		end)
		if ok and m and m > 0 then iName = m end
	end

	local iStack = iName
	if hasReligiousIcon(pCity) then
		iStack = iStack + 2 + 32        -- Padding 2 + ReligiousIconContainer 32
	end

	-- iWidth = NameStack + 60（DoResizeBanner，己方城市）
	-- 左右各有一个 32 宽的外侧帽，所以**可视总宽** = iWidth + 64
	local iW = iStack + 60 + 64
	if iW < 150 then iW = 150 end       -- 极短名的下限（空名时 iWidth 仍保底）
	return iW
end

local function markOffsetX(pCity)
	local iBannerW = bannerWidthForCity(pCity)
	if iBannerW < 100 or iBannerW > 1000 then iBannerW = 168 end
	return math.floor(iBannerW / 2 + g_MarkGap + g_MarkSize / 2)
end

-- ---------------- 数据 ----------------
local function getNearbyCityStates(pCity, bNoGuard)
	local iPlayer = pCity:GetOwner()
	local t = {}
	for i = g_iMaxMajor, g_iMaxPlayers - 2 do
		local pMinor = Players[i]
		if pMinor and pMinor:IsAlive() and pMinor:IsMinorCiv() then
			local pCap = pMinor:GetCapitalCity()
			if pCap then
				local d = Map.PlotDistance(pCity:GetX(), pCity:GetY(), pCap:GetX(), pCap:GetY())
				if d <= LocalDuhuRange(iPlayer, -1) then
					local rel = "neutral"
					pcall(function()
						rel = Players[iPlayer]:GetCityStateRelationTier(i, "HAN_DUHU") or "neutral"
					end)
					local ally = (rel == "ally")
					table.insert(t, {
						name = Locale.ConvertTextKey(pMinor:GetName()),
						dist = d,
						ally = ally,
						rel = rel,
						pop = pCap:GetPopulation(),
						units = pMinor:GetNumMilitaryUnits(),
						-- 护城数值（仅同盟且受护时显示）
						guard = (not bNoGuard) and g_bDuhuGuardEnabled
							and LocalDuhuGuardValue(iPlayer, pCap:GetX(), pCap:GetY(), i) or nil,
						-- 城邦图标：用 CivInfo 的 AlphaIconAtlas（与 CityBannerManager 一致）
						minor = i,
						civ = GameInfo.Civilizations[pMinor:GetCivilizationType()],
						player = pMinor,
					})
				end
			end
		end
	end
	table.sort(t, function(a, b) return a.dist < b.dist end)
	return t
end

-- ---------------- 面板 ----------------
-- 行：名称 / 距离·兵力 / 人口 / 同盟状态 + 城邦图标 + 左侧状态条

-- Civ5 惯例配色：盟友蓝 / 朋友绿 / 中立灰 / 敌对红
local tRelColor = {
	ally    = Vector4(0.36, 0.66, 0.96, 1),
	friend  = Vector4(0.56, 0.83, 0.29, 1),
	neutral = Vector4(0.78, 0.78, 0.78, 1),
	hostile = Vector4(0.86, 0.36, 0.30, 1),
}
local tRelText = {
	ally    = "TXT_KEY_HAN_DUHU_CS_ALLY",
	friend  = "TXT_KEY_HAN_DUHU_CS_FRIEND",
	neutral = "TXT_KEY_HAN_DUHU_CS_NONE",
	hostile = "TXT_KEY_HAN_DUHU_CS_HOSTILE",
}


-- 与引擎同一套公式：按本城的管辖份结算 / 维护费
local function LocalDuhuCityYields(iPlayer, iCity, tByCity)
	local player = Players[iPlayer]
	if player == nil then return 0, 0, 0 end
	local iEra = player:GetCurrentEra()
	local iCulture, iFood, iProd = 0, 0, 0
	local tMine = (tByCity and tByCity[iCity]) or {}
	for k = 1, #tMine do
		local iMinor = tMine[k].minor
		-- 城邦可能已在「占领记录」之后灭亡：Players[iMinor] 会变成 nil，
		-- 内联索引 nil 会抛 "attempt to index field '?'"，整段结算被打断。
		local pMinor = Players[iMinor]
		local pCapCity = pMinor and pMinor:GetCapitalCity() or nil
		local iPop = pCapCity and pCapCity:GetPopulation() or 1
		local iUnits = (pMinor and pMinor:GetNumUnits()) or 0
		-- 与 Han Script.lua / HanDuhuCityYields 保持一致：每份系数为 4
		iCulture = iCulture + 4 * (1 + iEra)
		iFood = iFood + 4 * math.ceil(math.log(iPop + 1)) * (1 + iEra)
		iProd = iProd + 4 * math.ceil(math.log(iUnits + 1)) * (1 + iEra)
	end
	return iCulture, iFood, iProd
end

local function LocalDuhuUpkeep(iPlayer, tByCity)
	local iEra = Players[iPlayer]:GetCurrentEra()
	local iSum = 0
	for _, tMine in pairs(tByCity or {}) do
		for k = 1, #tMine do
			local iRank = tMine[k].rank or 1
			if iRank > 3 then iRank = 3 end
			iSum = iSum + iRank + 5 * iEra
		end
	end
	return iSum
end


--==========================================================================================================================
-- 城邦地块高亮（引擎原生：Events.SerialEventHexHighlight）
--==========================================================================================================================
local g_HlHexes = {}          -- 已点亮的 hex
local g_HlColor = Vector4(0.95, 0.34, 0.28, 0.95)   -- 地块边缘染色（引擎默认样式）
local g_RingIM = InstanceManager:new("DuhuHlRing", "Anchor", Controls.DuhuRings)
local g_RingList = {}
local g_RingPhase = 0
-- 当前高亮对应的城市 ID。用来去重：徽章常驻后鼠标会一直悬停，
-- eMouseEnter 反复触发，若不判重就会反复 ResetInstances + 重建金环，
-- 表现为内存暴涨（Memory Allocation Error 刷屏）。
local g_HlCityID = nil

local function ClearClaimHighlight()
	for i = 1, #g_HlHexes do
		Events.SerialEventHexHighlight(g_HlHexes[i], false, g_HlColor)
	end
	g_HlHexes = {}
	if g_RingIM then g_RingIM:ResetInstances() end
	g_RingList = {}
	g_HlCityID = nil
end

local g_CsExtra = 52        -- 城邦徽章：旗半宽之外再偏这么多（含右圆片/间隙/徽章半宽）
local g_HlEdge = false       -- 是否给地块边缘染色（现在只留呼吸金环）
local g_HlMode = "border"    -- 若开启："border" = 领地边界一圈；"capital" = 只亮首都格

local function UpdateClaimHighlight(iCityID)
	-- 同一座城已经画好高亮：什么都不做。
	-- 金环是呼吸动画（UpdateRingPulse 每帧改 alpha），不需要重建。
	-- 这一条是必需的：徽章改成实例池后鼠标会一直停在同一枚徽章上，
	-- eMouseEnter 会反复触发；每次都 ResetInstances + 重建的话，
	-- WorldAnchor 控件会被无限销毁新建，直接把内存吃光。
	if iCityID ~= nil and iCityID >= 0 and g_HlCityID == iCityID and #g_RingList > 0 then
		return
	end

	ClearClaimHighlight()
	if iCityID == nil or iCityID < 0 then return end
	g_HlCityID = iCityID
	local iPlayer = Game.GetActivePlayer()
	local player = Players[iPlayer]
	if player == nil then return end
	local iTeam = player:GetTeam()

	if type(LocalDuhuClaims) ~= "function" then return end
	local ok, claims = pcall(LocalDuhuClaims, iPlayer)
	if not ok or not claims or not claims.byCity then return end
	local tMine = claims.byCity[iCityID] or {}
	-- puppet ring：属国城也套金环（分治时同城只画一圈）
	if type(LocalDuhuPuppetClaims) == "function" then
		local okP, tPupAll = pcall(LocalDuhuPuppetClaims, iPlayer)
		if okP and tPupAll then
			-- 只取当前这座都护府的领护名单。
			--   原来直接 pairs(tPupAll) 遍历了**所有**都护府，
			--   于是悬停任意一座都护府都会把所有傀儡点亮（看起来「不分辖区」）。
			--   LocalDuhuPuppetClaims 的返回是 out[都护城ID] = { 领护的傀儡... }。
			local tOnly = tPupAll[iCityID]
			local tSeen = {}
			for _cid, tPups in pairs(tOnly and { [iCityID] = tOnly } or {}) do
				for k = 1, #tPups do
					local iCid = tPups[k].city
					if not tSeen[iCid] then
						tSeen[iCid] = true
						local pPup = player:GetCityByID(iCid)
						if pPup ~= nil then
							local pPupPlot = Map.GetPlot(pPup:GetX(), pPup:GetY())
							if pPupPlot ~= nil and pPupPlot:IsVisible(iTeam) and g_RingIM then
								local m = g_RingIM:GetInstance()
								m.Anchor:SetWorldPosition(VecAdd(
									HexToWorld(ToHexFromGrid(Vector2(pPup:GetX(), pPup:GetY()))),
									{ x = 0, y = 0, z = 1 }))
								if m.Ring then g_RingList[#g_RingList + 1] = m.Ring end
							end
						end
					end
				end
			end
		end
	end


	local tHex = {}          -- 去重
	local function AddPlot(pPlot)
		if pPlot == nil then return end
		if not pPlot:IsVisible(iTeam) then return end
		local key = pPlot:GetX() .. "," .. pPlot:GetY()
		if tHex[key] ~= nil then return end
		tHex[key] = true
		if g_HlEdge then
			local hex = ToHexFromGrid(Vector2(pPlot:GetX(), pPlot:GetY()))
			Events.SerialEventHexHighlight(hex, true, g_HlColor)
			g_HlHexes[#g_HlHexes + 1] = hex
		end
	end

	for k = 1, #tMine do
		local iMinor = tMine[k].minor
		local pMinor = Players[iMinor]
		if pMinor ~= nil and pMinor:IsAlive() then
			-- 高亮环套在城邦首都
			local pCapCity = pMinor:GetCapitalCity()
			if pCapCity ~= nil and g_RingIM then
				local pCapPlot = Map.GetPlot(pCapCity:GetX(), pCapCity:GetY())
				if pCapPlot ~= nil and pCapPlot:IsVisible(iTeam) then
					local m = g_RingIM:GetInstance()
					m.Anchor:SetWorldPosition(
						VecAdd(HexToWorld(ToHexFromGrid(Vector2(pCapCity:GetX(), pCapCity:GetY()))),
							{ x = 0, y = 0, z = 1 }))
					if m.Ring then g_RingList[#g_RingList + 1] = m.Ring end
				end
			end
			-- g_HlEdge 为 false 时整段边界遍历都是白跑：AddPlot 只往 tHex 塞 key，
			-- 而 tHex 在 g_HlEdge=false 时没有任何消费者。直接跳过，省掉
			-- 每个城邦「地块数 × 6 方向」的 PlotDirection 调用。
			if not g_HlEdge then
				-- 什么都不做
			elseif g_HlMode == "capital" then
				local pCap = pMinor:GetCapitalCity()
				if pCap ~= nil then
					AddPlot(Map.GetPlot(pCap:GetX(), pCap:GetY()))
				end
			else
				-- 领地边界一圈：只挑“有邻居不属于该城邦”的地块
				for pCity in pMinor:Cities() do
					local iNum = pCity:GetNumCityPlots()
					for i = 0, iNum - 1 do
						local pPlot = pCity:GetCityIndexPlot(i)
						if pPlot ~= nil and pPlot:GetOwner() == iMinor then
							local bEdge = false
							for d = 0, 5 do
								local pNb = Map.PlotDirection(pPlot:GetX(), pPlot:GetY(), d)
								if pNb == nil or pNb:GetOwner() ~= iMinor then
									bEdge = true
									break
								end
							end
							if bEdge then AddPlot(pPlot) end
						end
					end
				end
			end
		end
	end
end

local function addRow(cs, bPlain, cl, sAdmin)
	if not cs or not g_RowIM then return end
	local t = g_RowIM:GetInstance()

	if cl and cl.slice then
		-- 多家管辖：加「南道·」前缀
		t.Name:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SLICE_FMT",
			Locale.ConvertTextKey(cl.slice), cs.name or ""))
	else
		t.Name:SetText(cs.name or "")
	end

	if bPlain then
		-- 范围内但不归本城管：数值照给，状态注明原因，整体压暗
		if t.Dist then
			t.Dist:SetText(cs.dist and Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_ROW_DIST", cs.dist) or "")
		end
		if t.Guard then
			if cs.rel == "ally" and cs.guard then
				t.Guard:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_ROW_GUARD_FULL",
					cs.guard, cs.units or 0))
			else
				t.Guard:SetText("")
			end
		end
		if t.Pop then
			t.Pop:SetText(cs.pop and Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_ROW_POP", cs.pop) or "")
		end
		local vRel = tRelColor[cs.rel or "neutral"] or tRelColor.neutral
		if t.State then
			if cs.rel ~= "ally" then
				t.State:SetText(Locale.ConvertTextKey(tRelText[cs.rel or "neutral"]))
			elseif sAdmin then
				t.State:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_ROW_ADMIN_BY", sAdmin))
			else
				t.State:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_ROW_ADMIN"))
			end
			t.State:SetColor(vRel, 0)
		end
		local vDim = Vector4(0.58, 0.58, 0.58, 1)
		if t.Name then t.Name:SetColor(vDim, 0) end
		if t.Dist then t.Dist:SetColor(vDim, 0) end
		if t.Pop then t.Pop:SetColor(vDim, 0) end
		if t.Accent then t.Accent:SetColor(vRel) end
	else
		if t.Dist then
			t.Dist:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_ROW_DIST", cs.dist or 0))
		end
		if t.Guard then
			if cs.rel == "ally" and cs.guard then
				t.Guard:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_ROW_GUARD_FULL",
					cs.guard, cs.units or 0))
			else
				t.Guard:SetText("")
			end
		end
		if t.Pop then
			t.Pop:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_ROW_POP", cs.pop or 0))
		end
		local vRel = tRelColor[cs.rel or "neutral"] or tRelColor.neutral
		if t.State then
			t.State:SetText(Locale.ConvertTextKey(tRelText[cs.rel or "neutral"]))
			t.State:SetColor(vRel, 0)
		end
		if t.Accent then t.Accent:SetColor(vRel) end
	end

	if t.Icon and cs.civ then
		IconHookup(cs.civ.PortraitIndex, 32, cs.civ.AlphaIconAtlas, t.Icon)
		if cs.player then
			local c1, c2 = cs.player:GetPlayerColors()
			if cs.player:IsMinorCiv() then c1, c2 = c2, c1 end
			local vCol = Vector4(c1.x, c1.y, c1.z, 1)
			pcall(function() t.Icon:SetColor(vCol) end)
			if t.Name and not bPlain then
				-- 名字用关系色，图标保留城邦本国色
				local vRel = tRelColor[cs.rel or "neutral"] or tRelColor.neutral
				pcall(function() t.Name:SetColor(vRel, 0) end)
			end
		end
	end
end

local function rebuild()
	local iPlayer = Game.GetActivePlayer()
	local player = Players[iPlayer]
	if player == nil then
		Controls.DuhuList:DestroyAllChildren()
		return
	end
	local pCity = player:GetCityByID(g_iCityID)
	Controls.DuhuList:DestroyAllChildren()
	-- 旧实例已被销毁，必须重建管理器，否则下一次打开会复用已销毁的控件
	g_RowIM = InstanceManager:new("DuhuRow", "Anchor", Controls.DuhuList)
	g_SectionIM = InstanceManager:new("DuhuSection", "Anchor", Controls.DuhuList)
	g_SubjIM = InstanceManager:new("DuhuSubjectRow", "Anchor", Controls.DuhuList)
	if not pCity then return end

	local tCS = getNearbyCityStates(pCity)

	-- v1 无状态：每次按距离现算归属（谁近谁管）
	local tClaims, iSlices = {}, 0
	if type(LocalDuhuClaims) == "function" then
		local ok, cl = pcall(LocalDuhuClaims, iPlayer)
		if ok and cl and cl.byCity and cl.byCity[g_iCityID] then
			tClaims = cl.byCity[g_iCityID]
		end
	end
	local tClaimByMinor = {}
	for _, cl in ipairs(tClaims) do
		tClaimByMinor[cl.minor] = cl
		if (cl.sliceCount or 1) > 1 then iSlices = iSlices + 1 end
	end

	-- 每个城邦由哪座城管辖（给灰行用）
	local tAdminByMinor = {}
	local tAllClaims = nil
	if type(LocalDuhuClaims) == "function" then
		local ok2, all = pcall(LocalDuhuClaims, iPlayer)
		if ok2 then tAllClaims = all end
	end
	if tAllClaims and tAllClaims.byMinor then
		for iMinor, info in pairs(tAllClaims.byMinor) do
			if info.cities and info.cities[1] then
				local pOwner = Players[iPlayer]:GetCityByID(info.cities[1])
				if pOwner then
					tAdminByMinor[iMinor] = Locale.ConvertTextKey(pOwner:GetName())
				end
			end
		end
	end

	-- 库内城市显示所属郡国；自定义名/征服城市仍显示城名
	local sRawName = pCity:GetName()
	local sCityName = Locale.ConvertTextKey(sRawName)
	-- 库内城市（TXT_KEY_HAN_HOU_Sxx）→ 显示所属郡；自定义/征服城市 → 显示城名
	local sJunKey = g_JunByCity[sRawName]
	local sHead = sJunKey and Locale.ConvertTextKey(sJunKey) or sCityName
	Controls.DuhuTitle:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_CITY_TITLE", sHead))

	-- 分区标题：藩属（有城邦时才显示）
	if #tCS > 0 and g_SectionIM then
		local hdr = g_SectionIM:GetInstance()
		hdr.Label:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SEC_CS"))
	end

	if #tCS == 0 then
		addRow({ name = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_NO_CS_NEAR") }, true)
	else
		-- 先列本城管辖的份，再列范围内其余城邦（灰）
		for _, cs in ipairs(tCS) do
			local cl = tClaimByMinor[cs.minor]
			if cl then addRow(cs, false, cl) end
		end
		for _, cs in ipairs(tCS) do
			if not tClaimByMinor[cs.minor] then addRow(cs, true, nil, tAdminByMinor[cs.minor]) end
		end
	end

	-- 分区标题：属国（本城领护的傀儡城）
	local tPup = LocalDuhuPuppetClaims(iPlayer)[g_iCityID] or {}
	if #tPup > 0 and g_SectionIM and g_SubjIM then
		local hdr = g_SectionIM:GetInstance()
		hdr.Label:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SEC_SUBJ"))
		for k = 1, #tPup do
			local pSubj = Players[iPlayer]:GetCityByID(tPup[k].city)
			if pSubj ~= nil then
				local r = g_SubjIM:GetInstance()
				if r.Icon and r.Icon.SetTexture then r.Icon:SetTexture("Han_DuhuSubjIcon.dds") end
				local sSubjName = Locale.ConvertTextKey(pSubj:GetName())
				if tPup[k].slice and (tPup[k].sliceCount or 1) > 1 then
					sSubjName = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SLICE_FMT",
						Locale.ConvertTextKey(tPup[k].slice), sSubjName)
				end
				r.Name:SetText(sSubjName)
				r.Dist:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_ROW_DIST_GUARD_ONLY",
					tPup[k].dist, LocalDuhuGuardValue(iPlayer, pSubj:GetX(), pSubj:GetY(), nil, pSubj:GetID())))
				r.Pop:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_ROW_POP", tPup[k].pop))
				r.State:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SUBJ_STATE"))
			end
		end
	end

	local iCulture, iFood, iProd = LocalDuhuCityYields(iPlayer, g_iCityID, tAllClaims and tAllClaims.byCity)
	local iPupN = #tPup
	Controls.DuhuSummary:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SUMMARY4",
		sCityName, pCity:GetPopulation(), #tClaims, iSlices, iPupN))

	-- 右栏收益
	-- 右栏收益：数值 + 图标（与 TXT_KEY_HAN_DUHU_REWARD 同一套 ICON 写法）
	if Controls.CulV then
		Controls.CulV:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_LINE_CULTURE", iCulture))
	end
	if Controls.FoodV then
		Controls.FoodV:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_LINE_FOOD", iFood))
	end
	if Controls.ProdV then
		Controls.ProdV:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_LINE_PRODUCTION", iProd))
	end
	if Controls.DuhuSubjV then
		local iSci, iGold, iPups = LocalDuhuPuppetYields(iPlayer, g_iCityID)
		if iPups > 0 then
			Controls.DuhuSubjV:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SUBJ_LINE", iPups, iSci, iGold))
		else
			Controls.DuhuSubjV:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SUBJ_NONE"))
		end
	end

	if Controls.DuhuUpkeep then
		-- 只统计「本城」的份。
		-- tAllClaims.byCity 是"所有都护府"的表，直接传进去会把全帝国的
		-- 维护费加起来 —— 面板原本显示的就是这个总和，不是本城的。
		local iUpkeep = 0
		if tAllClaims and tAllClaims.byCity then
			local tMine = tAllClaims.byCity[g_iCityID]
			if tMine and #tMine > 0 then
				iUpkeep = LocalDuhuUpkeep(iPlayer, { [g_iCityID] = tMine })
			end
		end
		Controls.DuhuUpkeep:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_UPKEEP", iUpkeep))
	end

	if Controls.DuhuRange then
		local iRange = 10
		if type(LocalDuhuRange) == "function" then
			local ok, r = pcall(LocalDuhuRange, iPlayer, g_iCityID)
			if ok and r then iRange = r end
		end
		Controls.DuhuRange:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_RANGE", iRange))
	end

	-- 城防：每领护一处 +25；层数 = 领护家数 + 时代，我方驻军再按 (1 + 时代) 叠加
	if Controls.DuhuGuard then
		if not g_bDuhuGuardEnabled then
			Controls.DuhuGuard:SetText("")
		else
			local iEra = 0
			local pOwner = Players[iPlayer]
			if pOwner ~= nil then
				local okE, e = pcall(function() return pOwner:GetCurrentEra() end)
				if okE and e then iEra = e end
			end
			local iBase = 25 * (1 + iEra)
			Controls.DuhuGuard:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_GUARD", iBase, iBase * 2))
		end
	end

	if Controls.DuhuListScroll and Controls.DuhuListScroll.CalculateInternalSize then
		Controls.DuhuListScroll:CalculateInternalSize()
	end

	if Controls.DuhuHint then
		if #tClaims > 0 then
			Controls.DuhuHint:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_HINT2"))
		else
			Controls.DuhuHint:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_NO_ALLY"))
		end
	end
end

local function show(iCityID)
	if not ActiveHumanHan() then return end
	g_iCityID = iCityID
	g_bOpen = true
	-- rebuild 出错时也要把面板显示出来。
	-- 否则 g_bOpen 残留 true，之后每次点徽章都会走 hide()，
	-- 表现为「主徽章点不进面板」。
	local okR, errR = pcall(rebuild)
	if not okR then
		print("[Han] DuhuPanel rebuild 异常: " .. tostring(errR))
	end
	Controls.DuhuFrame:SetHide(false)
	UpdateClaimHighlight(iCityID)
	pcall(function() LuaEvents.HanOverlayVisibility("duhu", true) end)
end

function hide()
	g_bOpen = false
	Controls.DuhuFrame:SetHide(true)
	ClearClaimHighlight()
	pcall(function() LuaEvents.HanOverlayVisibility("duhu", false) end)
end

-- ---------------- 地图标记 ----------------
local function onMarkClick()
	if not ActiveHumanHan() then return end
	local iCityID = UI.GetHeadSelectedCity() and UI.GetHeadSelectedCity():GetID() or -1
	if iCityID >= 0 and not g_bOpen then show(iCityID) end
end

-- 徽章 tooltip：城名/郡国 + 覆盖城邦 + 同盟 + 收益 + 操作提示
local function markTooltip(pCity, tAllPre)
	local iPlayer = pCity:GetOwner()
	local sRaw = pCity:GetName()
	local sCity = Locale.ConvertTextKey(sRaw)
	local sJunKey = g_JunByCity[sRaw] or g_JunByCity[sCity]
	local sJun = sJunKey and Locale.ConvertTextKey(sJunKey) or sCity

	-- 与面板/结算同源：按本城的管辖份算
	local tAll = tAllPre
	if tAll == nil and type(LocalDuhuClaims) == "function" then
		local ok0, cl = pcall(LocalDuhuClaims, iPlayer)
		if ok0 then tAll = cl end
	end
	local tMine = (tAll and tAll.byCity and tAll.byCity[pCity:GetID()]) or {}
	local iCulture, iFood, iProd = 0, 0, 0
	if type(LocalDuhuCityYields) == "function" then
		local ok1, c, f, p = pcall(LocalDuhuCityYields, iPlayer, pCity:GetID(), tAll and tAll.byCity)
		if ok1 then iCulture, iFood, iProd = c, f, p end
	end
	local iAlly = 0
	for _, cs in ipairs(getNearbyCityStates(pCity, true)) do
		if cs.ally then iAlly = iAlly + 1 end
	end

	local t = {}
	t[#t + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_TT_HEAD", sJun, sCity)
	t[#t + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_TT_CS", #tMine, iAlly)
	t[#t + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_TT_REWARD", iCulture, iFood, iProd)
	t[#t + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_TT_HINT")
	return table.concat(t, "[NEWLINE]")
end


--==========================================================================================================================
-- 城邦管辖徽章（每个被管辖城邦一枚，挂在城邦旗上方）
--==========================================================================================================================
local g_CsIM = InstanceManager:new("DuhuCsMark", "Anchor", Controls.DuhuCsMarks)

--======================================================================================================
-- 徽章实例池：按实体 ID 复用，不再销毁重建
--
--   以前三个 Refresh*Marks 一进来就 ResetInstances()，然后重新 GetInstance()。
--   而 Events.SerialEventCityInfoDirty 在过回合时会连着触发几十次
--   （每个城市的城防/人口/产出变化都发一次），于是所有 WorldAnchor
--   被反复销毁再创建 —— 玩家看到的就是徽章在过回合时闪烁。
--
--   改成按 ID 取用固定实例：位置、提示、回调都在原控件上更新，控件本身不重建。
--   不再需要的实例用 SetHide(true) 藏起来，下次用到再显示。
--   这样即使一帧里刷十次，画面上也不会有任何一帧缺徽章。
--======================================================================================================
local g_MarkPool = {}       -- 都护府城市徽章：cityID -> instance
local g_CsPool   = {}       -- 城邦管辖徽章：minorPlayerID -> instance
local g_SubjPool = {}       -- 属国徽章：cityID -> instance

-- 取（或首次创建）实例，并确保可见
local function PoolGet(pool, im, key)
	local m = pool[key]
	if m == nil then
		m = im:GetInstance()
		pool[key] = m
	end
	if m.Anchor and m.Anchor.SetHide then m.Anchor:SetHide(false) end
	return m
end

-- 把本轮没用到的实例藏起来（不销毁）
local function PoolHideUnused(pool, used)
	for key, m in pairs(pool) do
		if not used[key] and m.Anchor and m.Anchor.SetHide then
			m.Anchor:SetHide(true)
		end
	end
end

-- 把整个池都藏起来（例如进了城市界面）
local function PoolHideAll(pool)
	for _, m in pairs(pool) do
		if m.Anchor and m.Anchor.SetHide then m.Anchor:SetHide(true) end
	end
end

function RefreshCsMarks()
	if not g_CsIM then return end
	if UI.IsCityScreenUp() then PoolHideAll(g_CsPool); return end
	local iPlayer = Game.GetActivePlayer()
	local player = Players[iPlayer]
	if player == nil or not player:IsHuman() or not HanCiv.IsHan(player) then
		PoolHideAll(g_CsPool)
		return
	end
	local iTeam = player:GetTeam()
	if type(LocalDuhuClaims) ~= "function" then return end
	local ok, claims = pcall(LocalDuhuClaims, iPlayer)
	if not ok or not claims or not claims.byCity then
		PoolHideAll(g_CsPool)
		return
	end

	local used = {}

	-- 城邦 -> { {city=, slice=}, ... }
	local tByMinor = {}
	local tOrder = {}
	for iCityID, tMine in pairs(claims.byCity) do
		for k = 1, #tMine do
			local iMinor = tMine[k].minor
			if tByMinor[iMinor] == nil then
				tByMinor[iMinor] = {}
				tOrder[#tOrder + 1] = iMinor
			end
			tByMinor[iMinor][#tByMinor[iMinor] + 1] = {
				city = iCityID, slice = tMine[k].slice,
				sliceCount = tMine[k].sliceCount,
			}
		end
	end

	for k = 1, #tOrder do
		local iMinor = tOrder[k]
		local pMinor = Players[iMinor]
		if pMinor ~= nil and pMinor:IsAlive() then
			local pCapCity = pMinor:GetCapitalCity()
			if pCapCity ~= nil then
				local pPlot = Map.GetPlot(pCapCity:GetX(), pCapCity:GetY())
				if pPlot ~= nil and pPlot:IsVisible(iTeam) then
					local m = PoolGet(g_CsPool, g_CsIM, iMinor)
					used[iMinor] = true
					local hex = ToHexFromGrid(Vector2(pPlot:GetX(), pPlot:GetY()))
					m.Anchor:SetWorldPosition(VecAdd(HexToWorld(hex), g_WorldOffset))

					-- 按 SP 城邦旗结构算：NameStack = MinorIndicator(32) + Padding(2) + 城名 [+ 宗教图标(32)]
					-- 旗宽 iWidth = NameStack + 10（非本方城旗），按钮居中于格心
					-- 徽章贴按钮右缘：iWidth/2 + 间隙(8) + 徽章半宽(22.5)
					local iNameW = 86        -- 兜底：32 + 2 + 约 52 的名字宽
					if Controls.DuhuMeasure and Controls.DuhuMeasureText then
						local okM, mw = pcall(function()
							-- 量旗面显示的名字（城市名），不是城邦玩家名：
							-- 真实世界图里城名 =「拉萨(布鲁塞尔)」，两者宽度差 60+px
							Controls.DuhuMeasureText:SetText(bannerTextForCity(pCapCity))
							Controls.DuhuMeasure:CalculateSize()
							return Controls.DuhuMeasure:GetSizeX()
						end)
						if okM and mw and mw > 0 then iNameW = mw + 34 end   -- + MinorIndicator 与 Padding
					end
					-- 宗教图标判据同 bannerWidthForCity：>= 0（含神系索引 0）
					if hasReligiousIcon(pCapCity) then iNameW = iNameW + 32 end
					-- 右圆片（城邦类型/关系）与间隙合计用一个常量，方便一行调准
					local iOffX = math.floor((iNameW + 10) / 2 + g_CsExtra)
					if m.CsButton and m.CsButton.SetOffsetVal then
						m.CsButton:SetOffsetVal(iOffX, 0)
					end

					-- tooltip：列出管辖方
					local tLines = { Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_CS_MARK_TIP") }
					local tFirst = tByMinor[iMinor]
					for j = 1, #tFirst do
						local pOwner = player:GetCityByID(tFirst[j].city)
						if pOwner ~= nil then
							local sCity = Locale.ConvertTextKey(pOwner:GetName())
							if tFirst[j].slice and (tFirst[j].sliceCount or 1) > 1 then
								tLines[#tLines + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_CS_PROTECTED_SLICE",
									Locale.ConvertTextKey(tFirst[j].slice), sCity)
							else
								tLines[#tLines + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_CS_PROTECTED_BY", sCity)
							end
						end
					end
					if m.CsButton and m.CsButton.SetToolTipString then
						if g_bDuhuGuardEnabled then
							local iGTotal, iGBase, iGExtra = LocalDuhuGuardParts(iPlayer, pCapCity:GetX(), pCapCity:GetY(), iMinor)
							tLines[#tLines + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_MARK_GUARD_SPLIT",
								iGTotal, iGBase, iGExtra)
						end
						m.CsButton:SetToolTipString(table.concat(tLines, "[NEWLINE]"))
					end
					-- 点击打开「第一个管辖它的都护府」。管辖方会变（换城、分治），
					-- 所以把当前目标存在实例上、回调里现读，避免闭包捕获过期值。
					m.__openCity = tFirst[1] and tFirst[1].city or -1
					if m.CsButton and not m.__wired then
						m.__wired = true
						m.CsButton:RegisterCallback(Mouse.eLClick, function()
							local iOpen = m.__openCity
							if iOpen and iOpen >= 0 then show(iOpen) end
						end)
					end
				end
			end
		end
	end

	PoolHideUnused(g_CsPool, used)
end

-- 属国徽章：本方被领护的傀儡城，挂铜印黄绶
function RefreshSubjMarks()
	if not g_SubjMarkIM then return end
	if UI.IsCityScreenUp() then PoolHideAll(g_SubjPool); return end

	local iPlayer = Game.GetActivePlayer()
	local player = Players[iPlayer]
	if player == nil or not player:IsHuman() or not HanCiv.IsHan(player) then
		PoolHideAll(g_SubjPool)
		return
	end
	local iTeam = player:GetTeam()
	local tAll = LocalDuhuPuppetClaims(iPlayer)
	local used = {}

	-- 反向表：城 -> 领护它的各都护府（分治时有多条），避免同城出多个徽章
	local tByCity = {}
	for iDuhuCity, t in pairs(tAll) do
		for k = 1, #t do
			local cid = t[k].city
			tByCity[cid] = tByCity[cid] or {}
			tByCity[cid][#tByCity[cid] + 1] = { duhu = iDuhuCity, slice = t[k].slice }
		end
	end

	for cid, tLeads in pairs(tByCity) do
		local pSubj = player:GetCityByID(cid)
		local pPlot = pSubj and Map.GetPlot(pSubj:GetX(), pSubj:GetY()) or nil
		if pSubj ~= nil and pPlot ~= nil and pPlot:IsVisible(iTeam) then
			local m = PoolGet(g_SubjPool, g_SubjMarkIM, cid)
			used[cid] = true
			m.Anchor:SetWorldPosition(VecAdd(
				HexToWorld(ToHexFromGrid(Vector2(pSubj:GetX(), pSubj:GetY()))), g_WorldOffset))
			if m.SubjButton and m.SubjButton.SetOffsetVal then
				m.SubjButton:SetOffsetVal(markOffsetX(pSubj), 0)
			end
			-- tooltip：领护都护府（可分多家）+ 城防值
			if m.SubjButton and m.SubjButton.SetToolTipString then
				local tST = { Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SUBJ_TIP2") }
				for j = 1, #tLeads do
					local pLead = player:GetCityByID(tLeads[j].duhu)
					if pLead ~= nil then
						local sLead = Locale.ConvertTextKey(pLead:GetName())
						if tLeads[j].slice and #tLeads > 1 then
							tST[#tST + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SUBJ_PROTECTED_SLICE",
								Locale.ConvertTextKey(tLeads[j].slice), sLead)
						else
							tST[#tST + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SUBJ_PROTECTED_BY", sLead)
						end
					end
				end
				tST[#tST + 1] = g_bDuhuGuardEnabled and Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_MARK_GUARD_SPLIT",
					LocalDuhuGuardParts(iPlayer, pSubj:GetX(), pSubj:GetY(), nil, pSubj:GetID())) or ""
				m.SubjButton:SetToolTipString(table.concat(tST, "[NEWLINE]"))
			end
			-- 点击属国徽章：打开第一个领护它的都护府面板
			-- 领护方会变（分治重分配），所以目标存在实例上、回调里现读。
			m.__openCity = tLeads[1] and tLeads[1].duhu or -1
			if m.SubjButton and m.SubjButton.RegisterCallback and not m.__wired then
				m.__wired = true
				m.SubjButton:RegisterCallback(Mouse.eLClick, function()
					local iOpenCity = m.__openCity
					if iOpenCity ~= nil and iOpenCity >= 0 then
						if g_bOpen and g_iCityID == iOpenCity then hide() else show(iOpenCity) end
					end
				end)
			end
		end
	end

	PoolHideUnused(g_SubjPool, used)
end

-- 刷新函数每回合/每帧都会被调用，一次异常会刷满整个日志。
-- 这里整体 pcall：任何一处（城被摧毁、城邦灭亡、读档瞬态）出错时只丢徽章，
-- 不打断调用方，也不重复抛错。
local function RefreshMarksInner()
	g_Marks = {}
	local used = {}

	local iPlayer = Game.GetActivePlayer()
	-- 与 RefreshCsMarks 保持一致的取法：先把 player / team 取出来判空。
	-- 原先在循环里内联 Players[iPlayer]:GetTeam()，一旦 active player 无效
	-- （观战、读档瞬态、被消灭）就会在 Players[iPlayer] 上索引 nil 抛错，
	-- 日志表现为「HanDuhuPanel.lua:1084: attempt to index field '?'」。
	local player = Players[iPlayer]
	if player == nil or not player:IsHuman() or not HanCiv.IsHan(player) then
		PoolHideAll(g_MarkPool)
		PoolHideAll(g_CsPool)
		PoolHideAll(g_SubjPool)
		if g_bOpen and hide then hide() end
		return
	end
	local iTeam = player:GetTeam()
	if iTeam == nil then PoolHideAll(g_MarkPool); return end
	-- 同一玩家的 claim 结果对所有城相同，整轮只算一次
	local tAllClaims = nil
	if type(LocalDuhuClaims) == "function" then
		local ok0, t = pcall(LocalDuhuClaims, iPlayer)
		if ok0 then tAllClaims = t end
	end

	for pCity in player:Cities() do
		if pCity:IsHasBuilding(g_DuhuID) and not pCity:IsPuppet() then
			local pPlotMk = Map.GetPlot(pCity:GetX(), pCity:GetY())
			if pPlotMk ~= nil and pPlotMk:IsVisible(iTeam) then
			local iCid = pCity:GetID()
			local m = PoolGet(g_MarkPool, g_MarkIM, iCid)
			used[iCid] = true
			local sName = Locale.ConvertTextKey(pCity:GetName())
			-- 按该城旗的真实宽度贴到右侧（宽旗不会压旗）
			if m.MarkButton and m.MarkButton.SetOffsetVal then
				m.MarkButton:SetOffsetVal(markOffsetX(pCity), 0)
			end
			if m.MarkButton.SetToolTipString then
				m.MarkButton:SetToolTipString(markTooltip(pCity, tAllClaims))
			end
			-- 回调只在首次创建时注册一次；iCid 与实例一一对应，捕获它是安全的
			if m.MarkButton and not m.__wired then
				m.__wired = true
				-- 两个悬停回调都包 pcall：高亮只是装饰，
				-- 任何异常都不该影响点击，也不该污染日志。
				m.MarkButton:RegisterCallback(Mouse.eMouseEnter, function()
					pcall(UpdateClaimHighlight, iCid)
				end)
				m.MarkButton:RegisterCallback(Mouse.eMouseExit, function()
					if not g_bOpen then pcall(ClearClaimHighlight) end
				end)
				m.MarkButton:RegisterCallback(Mouse.eLClick, function()
					if g_bOpen then hide() else show(iCid) end
				end)
			end
			table.insert(g_Marks, { anchor = m.Anchor, x = pCity:GetX(), y = pCity:GetY() })
			end
		end
	end

	PoolHideUnused(g_MarkPool, used)
	UpdateMarkPositions()
	RefreshCsMarks()
	RefreshSubjMarks()
end

--==========================================================================================================================
-- SP CityBanner ExtMark 接口（SP v11.1dev 起）
--
--   把三个徽章交给城旗渲染，而不是各自摆 WorldAnchor：
--     · 同 Context / 同控件树 —— 不再和城旗抢图层，谁也不压谁；
--     · 位置由旗按**真实旗宽**（BannerButton:GetSizeX()）算 —— 不用再估算，
--       长名字（真实世界图的「拉萨(布鲁塞尔)」）也不会压到旗面上；
--     · 雪雾 / 战略视图 / 城市界面 / 切换活动玩家 / 城被毁，都随旗实例自动带走。
--
--   接口（SP 侧）：LuaEvents.SP_CityBanner_AddMarkProvider("HAN_DUHU", fn)
--                  fn(cityID, playerID) -> 徽章表
--                  徽章表字段：texture / offsetX / offsetY / tooltip / onClick / onEnter / onExit
--   SP 只提供「旗右缘锚点」，徽章圆心到旗边的距离（offsetX）由汉侧决定。
--
--   底部图标行接口（SP v11.1dev 起）：
--                  LuaEvents.SP_CityBanner_AddIconProvider("HAN_DUHU", fn)
--                  fn(cityID, playerID) -> 图标表；字段 texture / tooltip / onClick / onEnter / onExit
--                  贴图是 22×88 的四态竖条（常态/悬停/按下/禁用），尺寸与底部图标行一致。
--
--   旧的世界锚点实现保留在上方作降级：SP 没有这个接口时（v11.0 及更早）自动回退。
--   TODO: 下一版删掉旧路径（RefreshCsMarks / RefreshSubjMarks / RefreshMarksInner）
--==========================================================================================================================
-- 注意：Civ5 的 LuaEvents 对任意名字都返回一个事件对象（取了就有），
-- 所以「LuaEvents.X ~= nil」不能用来判断 SP 有没有这个接口。
-- 这里改用「回话探测」：乐观注册，provider 真被城旗调用过才认为接口存在；
-- 在那之前继续走旧的 WorldAnchor 路径 —— 老 SP 上纯降级，新 SP 上第一面旗刷新就切过来。
local g_bExtSeen = false        -- provider 被城旗调用过 = SP 支持接口
local g_ExtMarks = {}           -- ["playerID:cityID"] = mark 表
local g_bExtRegistered = false
local g_bIconSeen = false       -- 底部图标行 provider 被调用过
local g_ExtIcons = {}           -- ["playerID:cityID"] = 图标表
local g_bIconRegistered = false
-- 徽章圆心到旗可视右缘。三张贴图的可见内容左缩进不同（都护府 5px、城邦/属国 8px），
-- 同中心距会让城邦/属国章的可见左缘比都护府章远 3px；所以分别取值，保证可见间隙一致为 8.5px。
local g_ExtMarkOffsetX = 26     -- Han_DuhuMark（可见内容从 x=5 起）
local g_ExtMarkOffsetX_Cs = 23  -- Han_DuhuCsMark / Han_DuhuSubjMark（可见内容从 x=8 起）

local function ExtKey(iPlayerID, iCityID)
	return tostring(iPlayerID) .. ":" .. tostring(iCityID)
end

-- 跨 context 发事件：老 SP 上没有监听者，必须容错
local function ExtFire(sName, ...)
	local ev = LuaEvents[sName]
	if ev == nil then return end
	pcall(ev, ...)
end

-- 确认走新接口后，把旧路径留下的世界锚点收掉
local function ExtHideLegacy()
	PoolHideAll(g_MarkPool)
	PoolHideAll(g_CsPool)
	PoolHideAll(g_SubjPool)
	pcall(ClearClaimHighlight)
end

-- provider：城旗每刷一次就问一次，只做哈希查找
local function ExtProvider(iCityID, iPlayerID)
	if g_bIconSeen then return nil end   -- 新接口可用时不再显示右侧徽章
	if not g_bExtSeen then
		g_bExtSeen = true               -- 城旗真的问过来了 → SP v11.1dev+
		ExtHideLegacy()
	end
	local mk = g_ExtMarks[ExtKey(iPlayerID, iCityID)]
	if mk == nil then return nil end
	return { mk }
end

-- 底部图标行 provider：同样只做哈希查找
local function ExtIconProvider(iCityID, iPlayerID)
	if not g_bIconSeen then
		g_bIconSeen = true
		ExtHideLegacy()
	end
	local ic = g_ExtIcons[ExtKey(iPlayerID, iCityID)]
	if ic == nil then return nil end
	return { ic }
end

local function ExtRegister()
	if g_bExtRegistered then return end
	g_bExtRegistered = true
	ExtFire("SP_CityBanner_AddMarkProvider", "HAN_DUHU", ExtProvider)
end

local function ExtRegisterIcons()
	if g_bIconRegistered then return end
	g_bIconRegistered = true
	ExtFire("SP_CityBanner_AddIconProvider", "HAN_DUHU", ExtIconProvider)
end

-- 同一枚徽章同时准备右侧贴图和底部 22px 图标，由 SP 决定用哪套
local function ExtAddMark(sKey, sTex45, sTex22, iOffsetX, sTip, fnClick, fnEnter, fnExit)
	g_ExtMarks[sKey] = {
		texture = sTex45, offsetX = iOffsetX,
		tooltip = sTip,
		onClick = fnClick, onEnter = fnEnter, onExit = fnExit,
	}
	g_ExtIcons[sKey] = {
		texture = sTex22,
		tooltip = sTip,
		onClick = fnClick, onEnter = fnEnter, onExit = fnExit,
	}
end

-- 把三个徽章算成数据表（不含任何控件）
local function ExtBuildMarks()
	g_ExtMarks = {}
	g_ExtIcons = {}

	local iPlayer = Game.GetActivePlayer()
	local player = Players[iPlayer]
	if player == nil or not player:IsHuman() or not HanCiv.IsHan(player) then return end
	if UI.IsCityScreenUp() then return end          -- 与旧路径一致：进城市界面不画
	local iTeam = player:GetTeam()
	if iTeam == nil then return end

	local tAllClaims = nil
	if type(LocalDuhuClaims) == "function" then
		local ok0, t = pcall(LocalDuhuClaims, iPlayer)
		if ok0 then tAllClaims = t end
	end

	-- 1) 己方都护府城：白底座双阙
	for pCity in player:Cities() do
		if pCity:IsHasBuilding(g_DuhuID) and not pCity:IsPuppet() then
			local pPlot = Map.GetPlot(pCity:GetX(), pCity:GetY())
			if pPlot ~= nil and pPlot:IsVisible(iTeam) then
				local iCid = pCity:GetID()
				ExtAddMark(ExtKey(iPlayer, iCid),
					"Han_DuhuMark.dds", "Han_DuhuMark22.dds", g_ExtMarkOffsetX,
					markTooltip(pCity, tAllClaims),
					function() if g_bOpen then hide() else show(iCid) end end,
					function() pcall(UpdateClaimHighlight, iCid) end,
					function() if not g_bOpen then pcall(ClearClaimHighlight) end end)
			end
		end
	end

	-- 2) 被管辖城邦：挂在城邦首都那面旗上
	if tAllClaims ~= nil and tAllClaims.byCity ~= nil then
		local tByMinor, tOrder = {}, {}
		for iCityID, tMine in pairs(tAllClaims.byCity) do
			for k = 1, #tMine do
				local iMinor = tMine[k].minor
				if tByMinor[iMinor] == nil then
					tByMinor[iMinor] = {}
					tOrder[#tOrder + 1] = iMinor
				end
				tByMinor[iMinor][#tByMinor[iMinor] + 1] = {
					city = iCityID, slice = tMine[k].slice, sliceCount = tMine[k].sliceCount,
				}
			end
		end

		for k = 1, #tOrder do
			local iMinor = tOrder[k]
			local pMinor = Players[iMinor]
			if pMinor ~= nil and pMinor:IsAlive() then
				local pCapCity = pMinor:GetCapitalCity()
				if pCapCity ~= nil then
					local pPlot = Map.GetPlot(pCapCity:GetX(), pCapCity:GetY())
					if pPlot ~= nil and pPlot:IsVisible(iTeam) then
						local tFirst = tByMinor[iMinor]
						local tLines = { Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_CS_MARK_TIP") }
						for j = 1, #tFirst do
							local pOwner = player:GetCityByID(tFirst[j].city)
							if pOwner ~= nil then
								local sCity = Locale.ConvertTextKey(pOwner:GetName())
								if tFirst[j].slice and (tFirst[j].sliceCount or 1) > 1 then
									tLines[#tLines + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_CS_PROTECTED_SLICE",
										Locale.ConvertTextKey(tFirst[j].slice), sCity)
								else
									tLines[#tLines + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_CS_PROTECTED_BY", sCity)
								end
							end
						end
						if g_bDuhuGuardEnabled then
							local iGTotal, iGBase, iGExtra = LocalDuhuGuardParts(iPlayer,
								pCapCity:GetX(), pCapCity:GetY(), iMinor)
							tLines[#tLines + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_MARK_GUARD_SPLIT",
								iGTotal, iGBase, iGExtra)
						end
						local iOpen = tFirst[1] and tFirst[1].city or -1
						ExtAddMark(ExtKey(iMinor, pCapCity:GetID()),
							"Han_DuhuCsMark.dds", "Han_DuhuCsMark22.dds", g_ExtMarkOffsetX_Cs,
							table.concat(tLines, "[NEWLINE]"),
							function() if iOpen >= 0 then show(iOpen) end end)
					end
				end
			end
		end
	end

	-- 3) 属国：本方被领护的傀儡城，铜印黄绶
	if type(LocalDuhuPuppetClaims) == "function" then
		local okP, tAll = pcall(LocalDuhuPuppetClaims, iPlayer)
		if okP and tAll then
			local tByCity = {}
			for iDuhuCity, t in pairs(tAll) do
				for k = 1, #t do
					local cid = t[k].city
					tByCity[cid] = tByCity[cid] or {}
					tByCity[cid][#tByCity[cid] + 1] = { duhu = iDuhuCity, slice = t[k].slice }
				end
			end
			for cid, tLeads in pairs(tByCity) do
				local pSubj = player:GetCityByID(cid)
				local pPlot = pSubj and Map.GetPlot(pSubj:GetX(), pSubj:GetY()) or nil
				if pSubj ~= nil and pPlot ~= nil and pPlot:IsVisible(iTeam) then
					local tST = { Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SUBJ_TIP2") }
					for j = 1, #tLeads do
						local pLead = player:GetCityByID(tLeads[j].duhu)
						if pLead ~= nil then
							local sLead = Locale.ConvertTextKey(pLead:GetName())
							if tLeads[j].slice and #tLeads > 1 then
								tST[#tST + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SUBJ_PROTECTED_SLICE",
									Locale.ConvertTextKey(tLeads[j].slice), sLead)
							else
								tST[#tST + 1] = Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_SUBJ_PROTECTED_BY", sLead)
							end
						end
					end
					tST[#tST + 1] = g_bDuhuGuardEnabled and Locale.ConvertTextKey("TXT_KEY_HAN_DUHU_MARK_GUARD_SPLIT",
						LocalDuhuGuardParts(iPlayer, pSubj:GetX(), pSubj:GetY(), nil, pSubj:GetID())) or ""
					local iOpen = tLeads[1] and tLeads[1].duhu or -1
					ExtAddMark(ExtKey(iPlayer, cid),
						"Han_DuhuSubjMark.dds", "Han_DuhuSubjMark22.dds", g_ExtMarkOffsetX_Cs,
						table.concat(tST, "[NEWLINE]"),
						function()
							if iOpen < 0 then return end
							if g_bOpen and g_iCityID == iOpen then hide() else show(iOpen) end
						end)
				end
			end
		end
	end
end

-- 走接口：算数据 → 让城旗重刷
local function RefreshExtMarks()
	ExtRegister()
	ExtRegisterIcons()
	ExtBuildMarks()
	ExtFire("SP_CityBanner_RefreshMarks")
end

ExtRegister()
ExtRegisterIcons()

-- 脏标记：RefreshMarks 挂在 SerialEventCityInfoDirty 上，过回合时每座城
-- 信息变化都会触发一次。每次都要跑 markTooltip（遍历全部城邦）、
-- RefreshCsMarks、RefreshSubjMarks、UpdateMarkPositions。
-- 改成「事件只置位、每帧合并一次」，同一帧内不管触发多少次都只刷一遍。
local g_MarksDirty = true

function RefreshMarks()
	-- 有城旗接口就走城旗渲染（底部图标行优先，其次右侧），否则回退旧的 WorldAnchor 路径
	local fn = RefreshMarksInner
	if g_bIconSeen or g_bExtSeen then fn = RefreshExtMarks end
	local ok, err = pcall(fn)
	if not ok then
		print("[Han] DuhuPanel RefreshMarks 异常: " .. tostring(err))
	end
end

local function MarkMarksDirty() g_MarksDirty = true end

-- 注意：ContextPtr:SetUpdate 是覆盖语义，一个 Context 只有一个更新回调。
-- 这里只定义函数，真正的合并发生在下面 UpdateRingPulse 那一处的 SetUpdate。



-- 教程 6 的写法：世界坐标只设一次，WorldAnchor 自己跟随镜头
-- 注意：要和城旗同高，必须带上 z=35（否则标记掉在城砖上，不会贴着旗）
function UpdateMarkPositions()
	for _, mk in ipairs(g_Marks) do
		if mk.anchor and mk.anchor.SetWorldPosition then
			mk.anchor:SetWorldPosition(VecAdd(HexToWorld(ToHexFromGrid({ x = mk.x, y = mk.y })), g_WorldOffset))
		end
	end
end

-- 金环呼吸：每帧按正弦改 alpha（AlphaAnim 在动态实例上不生效，改 Lua 驱动）
local function UpdateRingPulse()
	if #g_RingList == 0 then return end
	g_RingPhase = g_RingPhase + 0.06
	if g_RingPhase > 6.2832 then g_RingPhase = g_RingPhase - 6.2832 end
	local a = 0.55 + 0.45 * (0.5 + 0.5 * math.sin(g_RingPhase))
	-- 这是每帧调用的。控件可能已被 ResetInstances 销毁而引用还在，
	-- 那样每帧都会抛一次错（每秒几十条日志）。
	-- 出错就整体放弃并清空列表，等下次高亮重建。
	local ok = pcall(function()
		for i = 1, #g_RingList do
			local c = g_RingList[i]
			if c ~= nil and c.SetAlpha ~= nil then c:SetAlpha(a) end
		end
	end)
	if not ok then
		g_RingList = {}
		g_HlCityID = nil
	end
end

-- 唯一的每帧回调：先消费脏标记（地图徽章合并刷新），再跑金环呼吸。
-- 两件事都必须在同一个 SetUpdate 里，因为 ContextPtr:SetUpdate 是覆盖语义。
ContextPtr:SetUpdate(function()
	if g_MarksDirty then
		g_MarksDirty = false
		RefreshMarks()
	end
	UpdateRingPulse()
end)

-- ---------------- 生命周期 ----------------
Controls.DuhuFrame:SetHide(true)
ContextPtr:SetInputHandler(function(uiMsg, wParam)
	if uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_ESCAPE and g_bOpen then
		hide()
		return true
	end
	return false
end)

Controls.DuhuClose:RegisterCallback(Mouse.eLClick, hide)

-- 不再每帧刷新：WorldAnchor 自带跟随

-- 教程 6：进城市界面时隐藏世界层控件
Events.SerialEventEnterCityScreen.Add(function()
	Controls.DuhuMarkers:SetHide(true)
	Controls.DuhuCsMarks:SetHide(true)
	Controls.DuhuSubjMarks:SetHide(true)
end)
Events.SerialEventExitCityScreen.Add(function()
	Controls.DuhuMarkers:SetHide(false)
	Controls.DuhuCsMarks:SetHide(false)
	Controls.DuhuSubjMarks:SetHide(false)
	RefreshMarks()
end)
Events.LoadScreenClose.Add(MarkMarksDirty)
Events.ActivePlayerTurnStart.Add(MarkMarksDirty)
Events.SerialEventCityInfoDirty.Add(MarkMarksDirty)
GameEvents.CityConstructed.Add(MarkMarksDirty)
GameEvents.CityCaptureComplete.Add(MarkMarksDirty)

LuaEvents.HanDuhuPanel_Show.Add(function()
	local pCity = UI.GetHeadSelectedCity()
	if pCity then show(pCity:GetID()) end
end)

if Game.GetGameTurn and Game.GetGameTurn() > 0 then RefreshMarks() end

print("[Han] DuhuPanel loaded")
