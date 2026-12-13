--[[ ==========================================================================
  大汉爵位 UI（第一版接入）
  - 入口：单位面板上方的爵位牌（选中单位时显示）
  - 单位爵位卡：军功爵 / 武功爵 / 购爵 / 折算
  - 武功爵购爵：逐级购买；8–11 级编年门槛、11 级军卫名额
  - 编年 / 时间：本版固定建元（0），GetEraIndex / GetWeiUsed 留 TODO
  - 与都护府面板完全独立：新文件，不碰 HanDuhuPanel.* / 既有文本文件
========================================================================== ]]

include("InstanceManager")
include("IconSupport")
include("HanCivGate")
include("HanMeritData")
include("HanChronicleData")

print("[Han] MeritUI loading")
local g_ScreenX, g_ScreenY = UIManager:GetScreenSizeVal()
print(string.format("[Han] MeritUI screen %dx%d", g_ScreenX or -1, g_ScreenY or -1))

-- 数据层：常量、晋升 ID、精英表统一由 HanMeritData 提供
local ATLAS    = HanMeritData.ATLAS
local MIL_CUM  = HanMeritData.MIL_CUM
local WU_PRICE = HanMeritData.WU_PRICE
local ERA_NEED = HanMeritData.ERA_NEED
local g_PromMil, g_PromWu = HanMeritData.PromMil, HanMeritData.PromWu
local g_Elite  = HanMeritData.Elite
local g_Junior = HanMeritData.Junior or {}

-- 出生授爵等级：精英 5 级（大夫）、次级 2 级（上造）、普通 0（无爵）。
--   精英与次级的出生授爵有两条路径（单位创建时的 OnUnitCreated、选中时的 EnsureElite），
--   两条必须用同一套等级，否则同一个精英单位会因为「什么时候被检查到」而拿到 5 级或 9 级。
--   2026-12-14：EnsureElite 原先固定给 9 级，与 OnUnitCreated 的 5 级不一致，已统一到本函数。
local function BirthRank(ut)
	if g_Elite[ut] then return 5 end
	if g_Junior[ut] then return 2 end
	return 0
end
local SMALL = OptionsManager.GetSmallUIAssets() and not UI.IsTouchScreenEnabled()

local g_Unit = nil
local g_PlayerID = -1
local g_CardOpen = false
local g_ShopQueued = false
local g_ConfirmQueued = false
local g_ShopOpen = false
local g_Pending = nil

local g_RowIM = nil
local g_RowBound = {}
local g_RowBoundCtl = {}

--==========================================================================================================================
-- 编年 / 时间占位：等编年系统统一接入后替换
--==========================================================================================================================
-- 编年 / 军卫名额：实现移到 HanMeritData
local GetEraPoints = HanMeritData.GetEraPoints
local GetWeiUsed  = HanMeritData.GetWeiUsed
local function WeiMax() return HanChronicleData.GetWeiMax() end

--==========================================================================================================================
-- 单位数据（ScriptData：MIL / PTS / WU / CONV）
--==========================================================================================================================
-- ScriptData 读写：实现移到 HanMeritData
local GetD = HanMeritData.Get
local SetD = HanMeritData.Set

local MilName = HanMeritData.MilName
local WuName  = HanMeritData.WuName

local MilSum = HanMeritData.MilSum

local function GrantMil(u, lv)
	if not u:IsCombatUnit() then return end
	for i = 1, lv do
		local id = g_PromMil[i]
		-- 精英出生自带爵位；重复授爵不能把后续真实晋升吞掉。
		if id and not u:IsHasPromotion(id) then u:SetHasPromotion(id, true) end
	end
end

local function GrantWu(u, lv)
	if not u:IsCombatUnit() then return end
	local id = g_PromWu[lv]
	if id then u:SetHasPromotion(id, true) end
end

--==========================================================================================================================
-- 战功 / 晋爵
--==========================================================================================================================
local IsEliteType = HanMeritData.IsEliteType

local function AddPoints(u, pts)
	if not u:IsCombatUnit() then return end
	local d = GetD(u)
	-- 双轨互斥：买了武功爵就冻结战功，直到千夫折算；8 级以上永久冻结
	if d.WU > 0 and d.CONV == 0 then return end
	d.PTS = d.PTS + pts
	local oldMil = d.MIL
	while d.MIL < 11 and d.PTS >= MIL_CUM[d.MIL + 1] do
		d.MIL = d.MIL + 1
		GrantMil(u, d.MIL)
	end
	SetD(u, d)
	if d.MIL > oldMil then
		-- 一次战斗可能连升数级，按实际级数计数，而不是每次战斗只算 1。
		local okC, resC = pcall(function()
			return HanChronicleData.AddCounter("WAR_LEVEL", d.MIL - oldMil)
		end)
		print(string.format("[Han] LEVELUP diag: unit=%s %d->%d counter=%s ok=%s",
			tostring(u:GetName()), oldMil, d.MIL, tostring(resC), tostring(okC)))
		-- 升爵音效：用单位晋升那一档，语义完全对应
		pcall(function() Events.AudioPlay2DSound("AS2D_INTERFACE_UNIT_PROMOTION") end)
		LuaEvents.HanMerit_LevelUp(u:GetID(), "MIL", d.MIL)
		pcall(function()
		local un = ""
		pcall(function() un = u:GetName() end)
		HanChronicleData.AddMeritLog("MIL", d.MIL, un)
	end)
	end
	if g_Unit and g_Unit:GetID() == u:GetID() then RefreshAll() end
end

-- BattleJoined 的 iRole 是 C++ 枚举 BattleUnitTypes 的序号（见 CustomMods.h），
-- 不是 DB 里的 Type。原来写 GameInfoTypes["BATTLEROLE_*"] 取到 nil，
-- 三个分支永不成立 → 战功永远记不上。
local ROLE_ATTACKER    = 0   -- BATTLE_UNIT_ATTACKER
local ROLE_DEFENDER    = 1   -- BATTLE_UNIT_DEFENDER
local ROLE_INTERCEPTOR = 2   -- BATTLE_UNIT_INTERCEPTOR
local g_Battle = nil

local function OnBattleStarted(iType, x, y)
	g_Battle = { attPlayer = -1, attUnit = -1, defPlayer = -1, defUnit = -1, defType = -1,
	             bCity = false, attDmg = 0, defDmg = 0, dmgDone = false }
end

--==================================================================================================
-- 伤害计功：GameEvents.BattleCustomDamage
--
--   为什么需要它：原来只按斩首给分（普通+1/精英+3），一个单位一辈子最多打 10~30 次仗，
--   13 回合激战下来全军最高只到 5 级。按「造成伤害 + 承受伤害」计功后，
--   顶阵线的肉盾、远程支援同样能积累军功，符合西汉军功爵「斩首/破阵/先登/抗敌」的多元口径。
--
--   两个必须注意的实现细节（无头实测踩到的）：
--     1. 这个事件每场战斗触发 2 次（iBattleUnitType=0 攻方视角、=1 守方视角，
--        两次数值相同）。只取 type==0，否则伤害翻倍。
--     2. 偶发 31903 这种异常伤害值（SP 的秒杀/溢出机制）。单次 clamp 到 200，
--        否则一场普通战斗就能刷满封顶分。
--==================================================================================================
local DMG_DIVISOR = 25      -- 每 25 点伤害 = 1 分
local DMG_PER_BATTLE_CAP = 6 -- 单次战斗的伤害分上限
local DMG_CLAMP = 200       -- 单次数值上限（过滤异常值）

local function clampDmg(v)
	if v == nil or v < 0 then return 0 end
	if v > DMG_CLAMP then return DMG_CLAMP end
	return v
end

local function OnBattleDamage(iBattleUnitType, iBattleType,
	iAttP, iAttU, bAttCity, iAttDmg,
	iDefP, iDefU, bDefCity, iDefDmg)
	-- 注意：这个事件走引擎的 CallAccumulator，会把所有回调的返回值累加。
	-- Han Script.lua 里已有 HanBattleCustomDamage 返回伤害修正，这里必须显式返回 0，
	-- 否则 nil 在累加语义下行为不确定。本函数只做记账，不改伤害。
	if iBattleUnitType ~= 0 then return 0 end     -- 只取攻方视角，避免重复
	if not g_Battle then return 0 end
	if g_Battle.dmgDone then return 0 end
	g_Battle.dmgDone = true
	g_Battle.attDmg = clampDmg(iAttDmg)
	g_Battle.defDmg = clampDmg(iDefDmg)
	return 0
end

local function OnBattleJoined(iPlayer, iUnitOrCity, iRole, bIsCity)
	if not g_Battle then return end
	if bIsCity then
		g_Battle.bCity = true
		g_Battle.defPlayer = iPlayer
		-- 城战时 iUnitOrCity 是【城市 ID】。必须记下来，
		-- 否则破城时无法知道「刚才打的是哪座城」，只能按玩家取最近一次攻城，
		-- 攻打多座城时会记给错城的攻方。
		g_Battle.defUnit = iUnitOrCity
	elseif iRole == ROLE_ATTACKER then
		g_Battle.attPlayer = iPlayer
		g_Battle.attUnit = iUnitOrCity
	elseif iRole == ROLE_DEFENDER or iRole == ROLE_INTERCEPTOR then
		g_Battle.defPlayer = iPlayer
		g_Battle.defUnit = iUnitOrCity
		local du = Players[iPlayer] and Players[iPlayer]:GetUnitByID(iUnitOrCity)
		if du then g_Battle.defType = du:GetUnitType() end
	end
end

-- 攻城战的攻方单位：攻城时 BattleJoined 只报城市守方、没有 defUnit，
-- 而 SerialEventCityCaptured 触发时 UI 的选中单位往往已经切走了，
-- 所以在这里先把攻方记下来，破城时再结算军功。
local g_CityAttacker = {}      -- playerID -> { unit = unitID, turn = turn }

-- 出战分：造成伤害 + 承受伤害，每 25 点 1 分，单次战斗封顶 6 分。
--   攻守双方都给 —— 顶阵线的肉盾、远程支援、抗住猛攻同样是军功。
local function BattleDamagePoints(b)
	local n = math.floor((b.attDmg + b.defDmg) / DMG_DIVISOR)
	if n > DMG_PER_BATTLE_CAP then n = DMG_PER_BATTLE_CAP end
	return n
end

local function OnBattleFinished()
	local b = g_Battle
	g_Battle = nil
	if not b then return end
	local iMe = Game.GetActivePlayer()

	--============================================================
	-- 情况一：我方是攻方
	--============================================================
	if b.attPlayer == iMe and b.attUnit >= 0 then
		local p = Players[b.attPlayer]
		local u = p and p:GetUnitByID(b.attUnit)

		-- 攻城战：先记伤害分，再把攻方记下来等 CityCaptureComplete 结算破城功。
		--   原来这里先 return 了，导致「攻城造成的伤害」一分不算。
		--   攻城打的是城市，同样是实打实的战功；只是不给斩首分（城不是单位）。
		if b.bCity then
			if u and not u:IsDead() then
				local dmgPts = BattleDamagePoints(b)
				if dmgPts > 0 then
					AddPoints(u, dmgPts)
					print("[Han] Merit siege dmg=" .. dmgPts .. " unit=" .. tostring(b.attUnit))
				end
			end
			-- 按【城市 ID】记：同一玩家可能同时围几座城，按玩家记会被互相覆盖。
			local iCityID = b.defUnit
			if iCityID and iCityID >= 0 then
				g_CityAttacker[iCityID] = { unit = b.attUnit, turn = Game.GetGameTurn() }
			end
			-- 保留按玩家记的一份作兼容兜底（老存档路径 / 城战未报城市 ID 时）
			g_CityAttacker[b.attPlayer] = { unit = b.attUnit, turn = Game.GetGameTurn() }
			print("[Han] Merit city attack recorded unit=" .. tostring(b.attUnit)
				.. " city=" .. tostring(iCityID))
			return
		end

		if u and not u:IsDead() then
			local dmgPts = BattleDamagePoints(b)
			if dmgPts > 0 then AddPoints(u, dmgPts) end

			-- 斩首分：普通 +3 / 精英 +8
			if b.defUnit >= 0 then
				local dp = Players[b.defPlayer]
				local du = dp and dp:GetUnitByID(b.defUnit)
				if du == nil or du:IsDead() then
					local pts = 3
					if b.defType and b.defType >= 0 and IsEliteType(b.defType) then pts = 8 end
					AddPoints(u, pts)
					print("[Han] Merit battle dmg=" .. dmgPts .. " kill=" .. pts
						.. " att=" .. tostring(b.attUnit) .. " def=" .. tostring(b.defUnit))
				else
					if dmgPts > 0 then
						print("[Han] Merit battle dmg=" .. dmgPts .. " att=" .. tostring(b.attUnit))
					end
				end
			end
		end
		return
	end

	--============================================================
	-- 情况二：我方是守方（被打）
	--   这是「顶住阵线」的路径：原来这里直接 return 了，防守一分不给。
	--   只记伤害分（防守没有斩首）；单位战死则不给（人没了谈不上晋爵）。
	--============================================================
	if b.defPlayer == iMe and b.defUnit and b.defUnit >= 0 and not b.bCity then
		local p = Players[iMe]
		local u = p and p:GetUnitByID(b.defUnit)
		if u and not u:IsDead() then
			local dmgPts = BattleDamagePoints(b)
			if dmgPts > 0 then
				AddPoints(u, dmgPts)
				print("[Han] Merit battle dmg=" .. dmgPts .. " (def) unit=" .. tostring(b.defUnit))
			end
		end
	end
end

-- 下城结算：用 GameEvents.CityCaptureComplete，不用 Events.SerialEventCityCaptured。
--   SerialEventCityCaptured 是 UI 事件，且触发时 UI 选中单位已被切走（原来②③兜底几乎总是失败）；
--   CityCaptureComplete 由 CvPlayer.cpp:3820-3837 通过 LuaSupport::CallHook 触发。
--
--   ⚠ 参数以 C++ 的 Push 顺序为准（没有独立的 iNewPlayer）：
--       (iOldOwner, bIsCapital, iX, iY, iNewOwner,
--        iOldPopulation, bConquest, iNumGreatWorks, iGreatWorksCaptured, iCityID)
--     第 5 个就是新所有者。之前误用第 6 个当新所有者，拿到的是「旧人口」，
--     于是 `旧人口 ~= GetActivePlayer()` 恒成立 → 每次都提前 return，永远不结算。
local function OnCityCaptured(iOldOwner, bIsCapital, iX, iY, iNewOwner,
	iOldPopulation, bConquest, iNumGreatWorks, iGreatWorksCaptured, iCityID)
	if iNewOwner ~= Game.GetActivePlayer() then return end
	local newPlayerID = iNewOwner
	local p = Players[newPlayerID]
	if not p then return end
	local c = nil
	-- 优先用第 10 个参数直接取城（最可靠）
	if type(iCityID) == "number" and iCityID >= 0 then
		local ok, got = pcall(function() return p:GetCityByID(iCityID) end)
		if ok then c = got end
	end
	-- 兜底：按坐标找
	if c == nil then
		c = Map.GetPlot(iX, iY) and Map.GetPlot(iX, iY):GetPlotCity()
	end
	if c == nil then
		for pc in p:Cities() do
			if pc:GetX() == iX and pc:GetY() == iY then c = pc; break end
		end
	end
	if not c then
		print("[Han] Merit city captured 但找不到城市 x=" .. tostring(iX)
			.. " y=" .. tostring(iY) .. " cid=" .. tostring(iCityID))
		return
	end

	-- 取功顺序（越靠前越准）：
	--   ① 按【城市 ID】查这一座城的攻方 —— 最准，多线围城也不会串
	--   ② 按【玩家】查最近一次攻城 —— 兼容城战未上报城市 ID 的情况
	--   ③ 城格上的本方作战单位 —— CityCaptureComplete 在单位入城之前触发，
	--      这一级常常落空，只作补充
	--   找不到就不记功（宁缺毋滥）。
	--
	--   ⚠ 原来还有第 ④ 级「当前选中单位」，那是错的：
	--     选中单位与下城没有任何因果关系，破城瞬间选中往往已经切到别的单位，
	--     于是功勋记给了路过的部队。整级已删除。
	local iTurnNow = Game.GetGameTurn()

	local function pickFrom(rec)
		if not rec then return nil end
		if (iTurnNow - (rec.turn or 0)) > 3 then return nil end   -- 太久，视为失效
		local pu = p and p:GetUnitByID(rec.unit)
		if pu and not pu:IsDead() then return pu end
		return nil
	end

	local u = nil
	-- ① 城市 ID
	if type(iCityID) == "number" and iCityID >= 0 then
		u = pickFrom(g_CityAttacker[iCityID])
		g_CityAttacker[iCityID] = nil
	end
	-- ② 玩家
	if not u then
		u = pickFrom(g_CityAttacker[newPlayerID])
		g_CityAttacker[newPlayerID] = nil
	end
	-- ③ 城格上的本方作战单位
	if not u then
		local plot = Map.GetPlot(c:GetX(), c:GetY())
		if plot then
			for i = 0, plot:GetNumUnits() - 1 do
				local cand = plot:GetUnit(i)
				if cand and cand:GetOwner() == newPlayerID and cand:IsCombatUnit()
				   and not cand:IsDead() then
					u = cand
					break
				end
			end
		end
	end

	if not u then
		print("[Han] Merit city captured 但找不到攻方单位 city=" .. tostring(c:GetID())
			.. "（不记功，避免记给无关单位）")
		return
	end

	AddPoints(u, 15 + math.floor(c:GetPopulation() / 4))
	print("[Han] Merit city captured", c:GetID(), c:GetPopulation(), "unit", u:GetID())
end

local function OnUnitCreated(playerID, unitID, hexVec, unitType)
	if playerID ~= Game.GetActivePlayer() then return end
	local p = Players[playerID]
	if not p then return end
	local u = p:GetUnitByID(unitID)
	if not u or not u:IsCombatUnit() then return end
	local ut = u:GetUnitType()
	local birth = BirthRank(ut)
	if birth == 0 then return end
	local d = GetD(u)
	if d.MIL > 0 then return end
	d.MIL = birth
	d.PTS = MIL_CUM[birth] or 0
	SetD(u, d)
	GrantMil(u, birth)
	print("[Han] Merit birth rank " .. birth .. " unit=" .. tostring(u:GetName()))
end

--==========================================================================================================================
-- 显示
--==========================================================================================================================
local function ShowConfirm(title, body, fn)
	g_Pending = fn
	Controls.ConfirmTitle:SetText(title)
	Controls.ConfirmBody:SetText(body)
	Controls.Confirm:SetHide(false)
	Controls.Dim:SetHide(false)
	if not g_ConfirmQueued then
		g_ConfirmQueued = true
		ContextPtr:SetHide(false)
		UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost)
		if UI.incTurnTimerSemaphore then UI.incTurnTimerSemaphore() end
	end
end

local function CloseConfirm()
	Controls.Confirm:SetHide(true)
	Controls.Dim:SetHide(true)
	g_Pending = nil
	if g_ConfirmQueued then
		UIManager:DequeuePopup(ContextPtr)
		if UI.decTurnTimerSemaphore then UI.decTurnTimerSemaphore() end
		g_ConfirmQueued = false
		ContextPtr:SetHide(true)
	end
end

local function UpdatePlaque()
	-- 旧浮牌已由 UI/HanMeritPlaque（UnitPanelAddin）替代
	Controls.Plaque:SetHide(true)
	return
end

local function RenderCard()
	if not HanCiv.ActiveIsHan() then return end
	if not g_Unit then return end
	local p = Players[g_PlayerID]
	local u = g_Unit
	local d = GetD(u)

	local nm = u:GetName()
	if nm and nm:sub(1, 8) == "TXT_KEY_" then nm = Locale.ConvertTextKey(nm) end
	Controls.CardName:SetText(nm or "")
	Controls.CardType:SetText(g_Elite[u:GetUnitType()] and "精英" or "")
	local uinfo = GameInfo.Units[u:GetUnitType()]
	Controls.CardSub:SetText("大汉 · " .. ((uinfo and uinfo.Description) and Locale.ConvertTextKey(uinfo.Description) or ""))

	-- 军功爵
	local idx = d.MIL > 0 and (d.MIL - 1) or 0
	IconHookup(idx, SMALL and 80 or 96, ATLAS, Controls.CardMilIcon)
	Controls.CardMilIcon:SetHide(d.MIL == 0)
	Controls.CardMilName:SetText(MilName(d.MIL))
	Controls.CardMilSub:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL") .. " " .. d.MIL .. " 级")
	local nxt = MIL_CUM[d.MIL + 1]
	Controls.CardMilProg:SetText(d.PTS .. " / " .. (nxt or "—"))
	Controls.CardMilNext:SetText(nxt and (Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NEXT") .. " " .. MilName(d.MIL + 1)) or Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MAX"))
	local pct = nxt and math.min(1, d.PTS / nxt) or 1
	Controls.CardBarFill:SetSizeVal(math.max(3, math.floor(444 * pct)), 10)
	Controls.CardSrc:SetText("累计战功：" .. d.PTS)

	-- 武功爵
	if d.WU > 0 then
		Controls.CardWuIcon:SetHide(false)
		IconHookup(11 + d.WU, SMALL and 80 or 96, ATLAS, Controls.CardWuIcon)
		Controls.CardWuName:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU") .. " · " .. WuName(d.WU))
		Controls.CardWuSub:SetText(Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_" .. d.WU .. "_HELP"))
	else
		Controls.CardWuIcon:SetHide(true)
		Controls.CardWuName:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU") .. " · " .. Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_UNBOUGHT"))
		Controls.CardWuSub:SetText("造士 100 金起")
	end

	-- 按钮：可折算 > 可购爵
	if d.WU == 7 and d.CONV == 0 then
		Controls.CardWuAction:SetHide(false)
		Controls.CardWuActionLabel:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_CONVERT"))
	elseif d.WU < 11 then
		Controls.CardWuAction:SetHide(false)
		Controls.CardWuActionLabel:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_BUY"))
	else
		Controls.CardWuAction:SetHide(true)
	end

	-- 警示
	local warn
	if d.WU == 0 and d.MIL > 0 then
		warn = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WARN_FREEZE")
	elseif d.WU > 0 and d.CONV == 1 then
		warn = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WARN_CONVERTED")
	elseif d.WU > 0 then
		warn = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WARN_FROZEN")
	else
		warn = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WARN_FREEZE")
	end
	Controls.CardWarn:SetText(warn)

	Controls.CardEffTitle:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_CARD_EFFECT"))
	Controls.CardEffText:SetText(MilSum(d.MIL))
	Controls.CardEffNote:SetHide(true)

	-- 总览：下一版接入
	Controls.CardOverview:SetHide(true)

	Controls.Card:SetHide(false)
	Controls.Dim:SetHide(true)
end

local function StateOf(u, lv)
	local d = GetD(u)
	if lv <= d.WU then return nil, Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_STATE_BOUGHT") end
	if lv >= 8 and GetEraPoints() < ERA_NEED[lv] then return nil, Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_STATE_ERA") end
	if lv == d.WU + 1 then
		if lv == 11 and GetWeiUsed() >= WeiMax() then return nil, Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_STATE_WEI") end
		return Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_STATE_BUY"), nil
	end
	return nil, Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_STATE_NEED_PREV")
end

local function RenderShop()
	if not g_Unit then return end
	local p = Players[g_PlayerID]
	local u = g_Unit
	local d = GetD(u)

	local nm = u:GetName()
	if nm and nm:sub(1, 8) == "TXT_KEY_" then nm = Locale.ConvertTextKey(nm) end
	Controls.ShopFoot1:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_FOOT"))
	Controls.ShopSub:SetText((nm or "") .. " · " .. MilName(d.MIL))
	Controls.ShopGold:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_GOLD") .. " " .. p:GetGold() .. " ｜ " .. Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_WEI") .. " " .. GetWeiUsed() .. " / " .. WeiMax())

	if not g_RowIM then
		g_RowIM = InstanceManager:new("ShopRow", "Anchor", Controls.ShopRows)
	end
	g_RowIM:ResetInstances()

	for lv = 1, 11 do
		local row = g_RowIM:GetInstance()
		row.Lv:SetText(tostring(lv))
		IconHookup(11 + lv, SMALL and 45 or 52, ATLAS, row.Icon)
		row.Icon:SetSizeVal(SMALL and 45 or 52, SMALL and 45 or 52)
		row.Name:SetText(WuName(lv))
		row.Eff:SetText(Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_" .. lv .. "_HELP"))
		row.Price:SetText(tostring(WU_PRICE[lv]))

		local buyLabel, stateLabel = StateOf(u, lv)
		if buyLabel then
			row.Buy:SetHide(false)
			row.State:SetHide(true)
			row.BuyLabel:SetText(buyLabel)
			g_RowBound[row.Buy] = lv
			if not g_RowBoundCtl[row.Buy] then
				row.Buy:RegisterCallback(Mouse.eLClick, function()
					local l = g_RowBound[row.Buy]
					if l then BuyLevel(l) end
				end)
				g_RowBoundCtl[row.Buy] = true
			end
		else
			row.Buy:SetHide(true)
			row.State:SetHide(false)
			row.State:SetText(stateLabel)
		end
	end

	Controls.Shop:SetHide(false)
	Controls.Card:SetHide(true)
	Controls.Dim:SetHide(false)
	g_ShopOpen = true
	if not g_ShopQueued then
		g_ShopQueued = true
		ContextPtr:SetHide(false)
		UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost)
		if UI.incTurnTimerSemaphore then UI.incTurnTimerSemaphore() end
	end
end

function RefreshAll()
	if not g_Unit then return end
	UpdatePlaque()
	if g_ShopOpen then RenderShop()
	elseif g_CardOpen then RenderCard() end
	LuaEvents.HanMerit_Refresh()
end

--==========================================================================================================================
-- 购爵 / 折算
--==========================================================================================================================
function BuyLevel(lv)
	if not g_Unit then return end
	local p = Players[g_PlayerID]
	local u = g_Unit
	local d = GetD(u)
	if d.MIL > 0 then return end
	if lv ~= d.WU + 1 then return end
	local cost = WU_PRICE[lv]
	if not cost then return end
	-- LuaEvents 也可直达这里，不能只靠商店行的隐藏状态拦截。
	if lv >= 8 and GetEraPoints() < ERA_NEED[lv] then return end
	if lv == 11 and GetWeiUsed() >= WeiMax() then return end
	if p:GetGold() < cost then
		Controls.ShopFoot1:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_GOLD_NOT_ENOUGH"))
		return
	end
	ShowConfirm(
		Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_CONFIRM_BUY"),
		"将以 " .. cost .. " 金购买「" .. WuName(lv) .. "」。[NEWLINE]购爵后停止累积战功，直到千夫折算或弃爵。",
		function()
			p:ChangeGold(-cost)
			d.WU = lv
			GrantWu(u, lv)
			SetD(u, d)
			-- 花金币买爵：用购买音；买到顶点（12 级列侯）再补一记奇观完成音
			pcall(function()
				Events.AudioPlay2DSound("AS2D_INTERFACE_CITY_SCREEN_PURCHASE")
			end)
			if lv >= 11 then
				pcall(function()
					Events.AudioPlay2DSound("AS2D_INTERFACE_WONDER_COMPLETED")
				end)
			end
			LuaEvents.HanMerit_LevelUp(u:GetID(), "WU", lv)
			pcall(function()
		local un = ""
		pcall(function() un = u:GetName() end)
		HanChronicleData.AddMeritLog("WU", lv, un)
	end)
			CloseConfirm()
			RefreshAll()
		end)
end

local function Convert()
	if not g_Unit then return end
	local u = g_Unit
	local d = GetD(u)
	if d.WU ~= 7 or d.CONV == 1 then return end
	ShowConfirm(
		Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_CONFIRM_CONV"),
		"千夫（武功爵 7 级）折算为军功爵大夫（5 级），仅一次。[NEWLINE]折算后军功爵恢复累积，武功爵保留。",
		function()
			d.CONV = 1
			if d.MIL < 5 then
				d.MIL = 5
				d.PTS = math.max(d.PTS, 23)
				GrantMil(u, 5)
			end
			SetD(u, d)
			LuaEvents.HanMerit_LevelUp(u:GetID(), "MIL", d.MIL)
			pcall(function()
		local un = ""
		pcall(function() un = u:GetName() end)
		HanChronicleData.AddMeritLog("MIL", d.MIL, un)
	end)
			CloseConfirm()
			RefreshAll()
		end)
end

--==========================================================================================================================
-- 交互
--==========================================================================================================================
local function HideAll()
	if g_ConfirmQueued then
		UIManager:DequeuePopup(ContextPtr)
		if UI.decTurnTimerSemaphore then UI.decTurnTimerSemaphore() end
		g_ConfirmQueued = false
		Controls.Confirm:SetHide(true)
		g_Pending = nil
	end
	if g_ShopQueued then
		UIManager:DequeuePopup(ContextPtr)
		if UI.decTurnTimerSemaphore then UI.decTurnTimerSemaphore() end
		g_ShopQueued = false
	end
	g_CardOpen = false
	g_ShopOpen = false
	Controls.Card:SetHide(true)
	Controls.Shop:SetHide(true)
	Controls.Confirm:SetHide(true)
	Controls.Dim:SetHide(true)
	Controls.Plaque:SetHide(true)
end

local function EnsureElite(u)
	if not u:IsCombatUnit() then return end
	local ut = u:GetUnitType()
	-- 与 OnUnitCreated 同一套出生等级（精英 5 / 次级 2）。
	--   原来这里是精英固定 9 级，导致「新建的精英 5 级、旧存档 MIL=0 的精英补到 9 级」。
	local birth = BirthRank(ut)
	if birth == 0 then return end
	local d = GetD(u)
	if d.MIL == 0 and d.WU == 0 then
		d.MIL = birth
		d.PTS = MIL_CUM[birth] or 0
		SetD(u, d)
		GrantMil(u, birth)
		print("[Han] Merit birth rank (ensure) " .. birth .. " unit=" .. tostring(u:GetName()))
	end
end

--==================================================================================================
-- 单位升级：军功与爵位要跟着走
--
--   军功和爵位都存在单位的 ScriptData 里（HanMeritData.Get / Set）。
--   Civ5 的升级是「销毁旧单位 → 创建新单位」，新单位既没有旧单位的
--   ScriptData，也没有旧单位的晋升 —— 于是升级后军功归零、爵位消失。
--
--   GameEvents.UnitUpgraded(iPlayer, iOldUnit, iNewUnit, bGoodyHut)
--   （CustomMods.h：参数类型 "iiib"）
--==================================================================================================
local function MergeMerit(oldD, newD)
	-- 以旧单位为权威；但新单位可能已被「出生授爵」写过数据（精英 5 级），
	-- 所以遇到更大的值就采纳，避免事件顺序不同导致等级倒退。
	-- MIL / WU 是双轨互斥，保证合并后只有一个 > 0。
	local out = {
		MIL  = oldD.MIL  or 0,
		PTS  = oldD.PTS  or 0,
		WU   = oldD.WU   or 0,
		CONV = oldD.CONV or 0,
	}
	local nMil = newD.MIL or 0
	local nWu  = newD.WU  or 0
	if nMil > out.MIL and out.WU == 0 then out.MIL = nMil end
	if nWu  > out.WU  and out.MIL == 0 then out.WU = nWu end
	if (newD.PTS or 0) > out.PTS then out.PTS = newD.PTS end
	return out
end

local function OnUnitUpgraded(iPlayer, iOldID, iNewID, bGoodyHut)
	local p = Players[iPlayer]
	if not p then return end

	local old = p:GetUnitByID(iOldID)
	if not old then
		-- 旧单位已被移除：无法迁移。升级链路上这是唯一的信息来源，
		-- 拿不到就只能放弃（并在日志里留痕，便于排查）。
		print("[Han] Merit upgrade: 旧单位已移除，军功未迁移 old=" .. tostring(iOldID))
		return
	end
	local oldD = GetD(old)
	-- 注意也要看 PTS：无爵（MIL=0）但已经攒了零头战功的单位很常见，
	--   原来只判断 MIL/WU，这类单位升级时直接 return，攒的点数就丢了。
	if (oldD.MIL or 0) <= 0 and (oldD.WU or 0) <= 0 and (oldD.PTS or 0) <= 0 then
		return                                  -- 什么记录都没有，不用管
	end

	local new = p:GetUnitByID(iNewID)
	if not new then
		print("[Han] Merit upgrade: 新单位不存在 new=" .. tostring(iNewID))
		return
	end

	local d = MergeMerit(oldD, GetD(new))
	SetD(new, d)
	if d.MIL > 0 then GrantMil(new, d.MIL) end
	if d.WU  > 0 then GrantWu(new, d.WU)  end

	print(string.format("[Han] Merit upgrade 迁移: %d→%d  MIL=%d WU=%d PTS=%d",
		iOldID, iNewID, d.MIL, d.WU, d.PTS))
end

GameEvents.UnitUpgraded.Add(function(iPlayer, iOldID, iNewID, bGoodyHut)
	pcall(OnUnitUpgraded, iPlayer, iOldID, iNewID, bGoodyHut)
end)

local function OnSelectionChanged(playerID, unitID, x, y, z, isSelected)
	if playerID ~= Game.GetActivePlayer() or not isSelected then
		g_Unit = nil
		HideAll()
		return
	end
	local p = Players[playerID]
	local u = p and p:GetUnitByID(unitID)
	if not u or u:IsDead() or not u:IsCombatUnit() then
		g_Unit = nil
		HideAll()
		return
	end
	g_Unit = u
	g_PlayerID = playerID
	EnsureElite(u)
	LuaEvents.HanMerit_Refresh()
	print("[Han] Merit select", unitID, u:GetUnitType(), g_Elite[u:GetUnitType()] and "elite" or "normal", GetD(u).MIL)
	UpdatePlaque()
	if g_CardOpen then RenderCard() end
	if g_ShopOpen then RenderShop() end
end

local function OnPlaque()
	if not HanCiv.ActiveIsHan() then return end
	if not g_Unit then return end
	EnsureElite(g_Unit)
	g_CardOpen = not g_CardOpen
	if g_CardOpen then
		RenderCard()
	else
		Controls.Card:SetHide(true)
	end
end

local function OnWuAction()
	if not g_Unit then return end
	local d = GetD(g_Unit)
	if d.WU == 7 and d.CONV == 0 then
		Convert()
	elseif d.WU < 11 then
		g_ShopOpen = true
		g_CardOpen = false
		RenderShop()
	end
end

local function OnOverview()
	-- TODO(总览)：下一版实现 806×566 列表；先隐藏入口，避免死按钮
end

--==========================================================================================================================
-- 初始化
--==========================================================================================================================
-- 卡片定位：面板顶 = 屏高-277；卡片高 584，顶边 = 屏高-861，正好落在面板上方
local function PositionCard()
	-- 用 C,B 锚点而不是屏幕宽高计算：底边 = 屏幕底 - 96，水平居中
	Controls.Card:SetSizeVal(520, 680)
	local isz = SMALL and 80 or 96
	Controls.CardMilIcon:SetSizeVal(isz, isz)
	Controls.CardWuIcon:SetSizeVal(isz, isz)
end
PositionCard()

Controls.Dim:SetHide(true)
Controls.Card:SetHide(true)
Controls.Shop:SetHide(true)
Controls.Confirm:SetHide(true)
Controls.Plaque:SetHide(true)
Controls.CardOverview:SetHide(true)

Controls.Plaque:RegisterCallback(Mouse.eLClick, OnPlaque)
Controls.CardWuAction:RegisterCallback(Mouse.eLClick, OnWuAction)
Controls.CardOverview:RegisterCallback(Mouse.eLClick, OnOverview)
Controls.CardClose:RegisterCallback(Mouse.eLClick, function()
	g_CardOpen = false
	Controls.Card:SetHide(true)
end)
local function CloseShop()
	if g_ShopQueued then
		UIManager:DequeuePopup(ContextPtr)
		if UI.decTurnTimerSemaphore then UI.decTurnTimerSemaphore() end
		g_ShopQueued = false
	end
	g_ShopOpen = false
	g_CardOpen = false
	Controls.Shop:SetHide(true)
	Controls.Dim:SetHide(true)
	ContextPtr:SetHide(true)
	if g_Unit and g_Unit:IsCombatUnit() then
		LuaEvents.HanMerit_Open(g_Unit:GetID())
	end
end
Controls.ShopClose:RegisterCallback(Mouse.eLClick, CloseShop)

ContextPtr:SetInputHandler(function(uiMsg, wParam, lParam)
	if g_ShopOpen and uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_ESCAPE then
		CloseShop()
		return true
	end
end)

ContextPtr:SetHide(true)
Controls.ConfirmYes:RegisterCallback(Mouse.eLClick, function()
	if g_Pending then g_Pending() end
end)
Controls.ConfirmNo:RegisterCallback(Mouse.eLClick, CloseConfirm)

LuaEvents.HanMerit_CardAction.Add(function(unitID)
	local p = Players[Game.GetActivePlayer()]
	local u = p and p:GetUnitByID(unitID)
	if not u or not u:IsCombatUnit() then return end
	g_Unit = u
	g_PlayerID = Game.GetActivePlayer()
	EnsureElite(u)
	LuaEvents.HanMerit_Refresh()
	local d = GetD(u)
	if d.WU == 7 and d.CONV == 0 then
		Convert()
	elseif d.WU < 11 then
		LuaEvents.HanMerit_OpenTab(unitID, "WU")
	end
end)

LuaEvents.HanMerit_Buy.Add(function(unitID, lv)
	local p = Players[Game.GetActivePlayer()]
	local u = p and p:GetUnitByID(unitID)
	if not u or not u:IsCombatUnit() then return end
	g_Unit = u
	g_PlayerID = Game.GetActivePlayer()
	EnsureElite(u)
	BuyLevel(lv)
end)

LuaEvents.HanMerit_Enfeoff.Add(function(unitID)
	print("[Han] enfeoff stub", unitID)
	-- TODO: 侯位/侯国册封；先只留接口
	LuaEvents.HanMerit_Refresh()
end)

Events.UnitSelectionChanged.Add(OnSelectionChanged)
Events.SerialEventUnitInfoDirty.Add(function()
	local u = UI.GetHeadSelectedUnit()
	if (not u or not u:IsCombatUnit()) and (g_CardOpen or g_ShopOpen) then
		g_Unit = nil
		HideAll()
	end
end)
Events.SerialEventUnitCreated.Add(OnUnitCreated)
GameEvents.BattleStarted.Add(OnBattleStarted)
GameEvents.BattleJoined.Add(OnBattleJoined)
GameEvents.BattleFinished.Add(OnBattleFinished)
-- 下城：CityCaptureComplete 是 GameEvents，UI 与无头都能触发。
--   用 pcall 兜住异常，但要把错误打出来 —— 静默吞掉会让「下城不涨军功」这类问题无法定位。
GameEvents.CityCaptureComplete.Add(function(iOldOwner, bIsCapital, iX, iY, iNewOwner,
	iOldPopulation, bConquest, iNumGreatWorks, iGreatWorksCaptured, iCityID)
	local ok, err = pcall(OnCityCaptured, iOldOwner, bIsCapital, iX, iY, iNewOwner,
		iOldPopulation, bConquest, iNumGreatWorks, iGreatWorksCaptured, iCityID)
	if not ok then
		print("[Han] Merit CityCaptureComplete 异常: " .. tostring(err))
	end
end)

-- 伤害计功：BattleCustomDamage 是「返回值」事件，Lua 侧不返回值 = 不改伤害
pcall(function() GameEvents.BattleCustomDamage.Add(OnBattleDamage) end)

print("[Han] MeritUI loaded")
