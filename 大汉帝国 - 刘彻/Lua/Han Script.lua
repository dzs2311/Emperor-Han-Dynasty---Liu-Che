-- Han Script
-- Author: dzs2311
-- DateCreated: 2023/5/20 17:58:37
--------------------------------------------------------------
include("FLuaVector.lua")
-- SP Code
include("UtilityFunctions")
include("HanChronicleData")
include("HanMeritData")
include("HanCivGate")
include("HanChroniclePolicies")
include("HanRelics")
include("HanHou")
--------------------------------------------------------------
-- 汉文明判定（含 AI 汉）：都护府等机制只对汉文明生效，
-- 避免其它文明占领带 BUILDING_DUHU 的城市后继续吃汉的都护府收益/城防。
local function IsHanCivPlayer(iPlayer)
	local p = Players[iPlayer]
	if p == nil or not p:IsAlive() then return false end
	local ok, v = pcall(function()
		return p:GetCivilizationType() == GameInfoTypes.CIVILIZATION_SP_HAN
	end)
	return ok and v == true
end
--------------------------------------------------------------
local KnightID              = GameInfo.UnitPromotions["PROMOTION_KNIGHT_COMBAT"].ID
local TankID                = GameInfo.UnitPromotions["PROMOTION_TANK_COMBAT"].ID
local HanInfantryID			= GameInfo.UnitPromotions['PROMOTION_XILIUYING'].ID
local HanNuID               = GameInfo.UnitPromotions["PROMOTION_HAN_CROSSBOWMAN"].ID
local HanRiderID            = GameInfo.UnitPromotions["PROMOTION_HUOQUBING_RIDER"].ID
local HanSakaID             = GameInfo.UnitPromotions["PROMOTION_HAN_VASSAL_MOUNTEDXBOW"].ID
local HanEliteRiderID       = GameInfo.UnitPromotions["PROMOTION_HAN_ELITE_RIDER"].ID
local HanEliteRiderEffectID = GameInfo.UnitPromotions["PROMOTION_HAN_ELITE_RIDER_EFFECT"].ID
local HanEliteRider1ID      = GameInfo.UnitPromotions["PROMOTION_HAN_ELITE_RIDER1"].ID
local HanEliteRider2ID      = GameInfo.UnitPromotions["PROMOTION_HAN_ELITE_RIDER2"].ID
local HanXuanNvID			= GameInfo.UnitPromotions["PROMOTION_HAN_XUANNV"].ID
local HanEH1ID				= GameInfo.UnitPromotions["PROMOTION_HAN_HISTORY1"].ID
--------------------------------------------------------------
-- 文明过回合
--------------------------------------------------------------
-- function HanOnPlayerDoTurn(playerID)
-- 	local player = Players[playerID]

-- 	if player == nil or player:IsBarbarian() or player:IsMinorCiv() then
--     	return
-- 	end

-- 	local pEraType = player:GetCurrentEra()
-- 	local pEraID = GameInfo.Eras[pEraType].ID
-- 	local pCapital = player:GetCapitalCity()

-- end
-- GameEvents.PlayerDoTurn.Add(HanOnPlayerDoTurn)
--------------------------------------------------------------
-- 单位固定伤害
--------------------------------------------------------------
function HanBattleCustomDamage(iBattleUnitType, iBattleType,
	iAttackPlayerID, iAttackUnitOrCityID, bAttackIsCity, iAttackDamage,
	iDefensePlayerID, iDefenseUnitOrCityID, bDefenseIsCity, iDefenseDamage,
	iInterceptorPlayerID, iInterceptorUnitOrCityID, bInterceptorIsCity, iInterceptorDamage)

	local additionalDamage = 0

	local attPlayer = Players[iAttackPlayerID]
	local defPlayer = Players[iDefensePlayerID]
	if attPlayer == nil or defPlayer == nil then
		return 0
	end

	if iBattleUnitType == GameInfoTypes["BATTLEROLE_ATTACKER"] then
		if bAttackIsCity then
			return 0
		end

		local attUnit = attPlayer:GetUnitByID(iAttackUnitOrCityID)
		if attUnit == nil then
			return 0
		end

	end
	return additionalDamage
end
GameEvents.BattleCustomDamage.Add(HanBattleCustomDamage)
--------------------------------------------------------------
-- 单位回合效果
--------------------------------------------------------------
function HanOnUnitDoTurn(playerID, unitID, iPlotX, iPlotY)
	if Players[playerID] == nil or not Players[playerID]:IsAlive()
	or Players[playerID]:GetUnitByID(unitID) == nil
	or Players[playerID]:GetUnitByID(unitID):IsDead()
	or Players[playerID]:GetUnitByID(unitID):IsDelayedDeath()
	then
		return
	end

	local player = Players[playerID]
	local unit = Players[playerID]:GetUnitByID(unitID)
    local plot = Map.GetPlot(iPlotX, iPlotY)

    if unit:IsHasPromotion(HanNuID) then
        -- 佽飞射士彍强弩
        local plot = unit:GetPlot()
        if plot and plot:GetImprovementType() == GameInfoTypes.IMPROVEMENT_SP_HAN_POST then
            -- 驻扎于丝路驿站
            local unitCount = plot:GetNumUnits()
            -- GetMaxRangedCombatStrength 返回的是「显示值」（如 14），不是 ×100 的内部值；
            -- 文案口径是「远程最大攻击力 / 4」，早期按 ×100 写成 /400 会导致取整后恒为 0。
            local iGold = unit:GetMaxRangedCombatStrength() / 4
            player:ChangeGold(iGold)
            if player:IsHuman() then
                local hex = ToHexFromGrid(Vector2(unit:GetX(), unit:GetY()))
                Events.AddPopupTextEvent(HexToWorld(hex),
                    Locale.ConvertTextKey("[COLOR_YIELD_GOLD]+{1_Num}[ENDCOLOR][ICON_GOLD]", iGold))
            end
        elseif plot and plot:GetImprovementType() == GameInfoTypes.IMPROVEMENT_SP_HAN_FORT then
            -- 驻扎于汉塞
            unit:ChangeDamage(-5)
            local iCulture = unit:GetBaseRangedCombatStrength() / 10
            player:ChangeJONSCulture(iCulture)
            if player:IsHuman() then
                local hex = ToHexFromGrid(Vector2(unit:GetX(), unit:GetY()))
                Events.AddPopupTextEvent(HexToWorld(hex),
                    Locale.ConvertTextKey("[COLOR_MAGENTA]+{1_Num}[ENDCOLOR][ICON_CULTURE]", iCulture))
            end
        end
    end

	if unit:IsHasPromotion(HanSakaID) then
        -- 解忧
		local plot = unit:GetPlot()
        if plot and plot:GetImprovementType() == GameInfoTypes.IMPROVEMENT_SP_HAN_POST then
			unit:ChangeMoves(120)
		end
	end
end
GameEvents.UnitDoTurn.Add(HanOnUnitDoTurn)
--------------------------------------------------------------
-- 单位产生
--------------------------------------------------------------
function HanUnitCreated( iPlayerID, iUnitID )
	if Players[ iPlayerID ] == nil or not Players[ iPlayerID ]:IsAlive()
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ) == nil
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ):IsDead()
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ):IsDelayedDeath()
	then
		return
	end
	local unit = Players[ iPlayerID ]:GetUnitByID( iUnitID )
    local player = Players[iPlayerID]

	if unit:IsHasPromotion(HanRiderID) 
	and player:GetUnitClassCount(GameInfoTypes.UNITCLASS_HAN_VASSAL_MOUNTEDXBOW) > 0 
	then
		-- 解忧
        for pUnit in player:Units() do
            if pUnit:IsHasPromotion(HanSakaID) then
                pUnit:ChangeCombatStrengthChangeFromKilledUnits(1)
				pUnit:ChangeRangedCombatStrengthChangeFromKilledUnits(1)
            end
        end
	end	
end
GameEvents.UnitCreated.Add(HanUnitCreated)
--------------------------------------------------------------
-- 发现城邦
--------------------------------------------------------------
function HanTeamMeetHook (eTeamMet, eTeamMoving)
	local pPlayerMoving
	for iPlayer = 0, GameDefines.MAX_CIV_PLAYERS - 1, 1 do
		local pPlayer = Players[iPlayer]
		if(pPlayer:GetTeam() == eTeamMoving) then
			pPlayerMoving = pPlayer
		end
	end
	
	local pPlayerMet
	for iPlayer = 0, GameDefines.MAX_CIV_PLAYERS - 1, 1 do
		local pPlayer = Players[iPlayer]
		if(pPlayer:GetTeam() == eTeamMet) then
			pPlayerMet = pPlayer
		end
	end

    -- 文明被城邦发现
    if(pPlayerMet ~= nil and (pPlayerMet:GetCivilizationType() == GameInfoTypes.CIVILIZATION_SP_HAN)) then
        if (Teams[eTeamMoving] ~= nil and Teams[eTeamMoving]:IsMinorCiv()) then
			-- 乌孙弓骑兵加战斗力
			if pPlayerMet:GetUnitClassCount(GameInfoTypes.UNITCLASS_HAN_VASSAL_MOUNTEDXBOW) > 0 then
				for pUnit in pPlayerMet:Units() do
					if pUnit:IsHasPromotion(HanSakaID) then
						pUnit:ChangeCombatStrengthChangeFromKilledUnits(1)
						pUnit:ChangeRangedCombatStrengthChangeFromKilledUnits(1)
					end
				end
			end
			-- 城邦没有见过其他主要文明
			local bFirstMajorCiv = true
			for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1, 1 do
				local pPlayer = Players[iPlayer]
				if (iPlayer ~= pPlayerMet:GetID() and pPlayer:IsAlive() and not pPlayer:IsMinorCiv() 
				and Teams[eTeamMoving]:IsHasMet(pPlayer:GetTeam())) 
				then
					bFirstMajorCiv = false
					break
				end
			end
			-- 汉文明加关系
			if (bFirstMajorCiv) then
				pPlayerMoving:ChangeMinorCivFriendshipWithMajor(pPlayerMet:GetID(), 200)		----增加200点关系
				if pPlayerMet:IsHuman() then
					local citystateCapital = pPlayerMoving:GetCapitalCity()	---获取城邦的首都
					if citystateCapital ~= nil then
						pPlayerMet:AddNotification(NotificationTypes.NOTIFICATION_MINOR_QUEST, 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_2") , 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_1"), 
						citystateCapital:GetX(), citystateCapital:GetY())
					else
						pPlayerMet:AddNotification(NotificationTypes.NOTIFICATION_MINOR_QUEST, 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_2") , 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_1"), -1,-1)
					end
				end
			end
        end
    end

    -- 文明发现城邦
    if (pPlayerMoving ~= nil and (pPlayerMoving:GetCivilizationType() == GameInfoTypes.CIVILIZATION_SP_HAN)) then
	    if (Teams[eTeamMet] ~= nil and Teams[eTeamMet]:IsMinorCiv()) then
			-- 乌孙弓骑兵加战斗力
			if pPlayerMoving:GetUnitClassCount(GameInfoTypes.UNITCLASS_HAN_VASSAL_MOUNTEDXBOW) > 0 then
				for pUnit in pPlayerMoving:Units() do
					if pUnit:IsHasPromotion(HanSakaID) then
						pUnit:ChangeCombatStrengthChangeFromKilledUnits(1)
						pUnit:ChangeRangedCombatStrengthChangeFromKilledUnits(1)
					end
				end
			end
			-- 城邦没有见过其他主要文明
			local bFirstMajorCiv = true
			for iPlayer = 0, GameDefines.MAX_MAJOR_CIVS - 1, 1 do
				local pPlayer = Players[iPlayer]
				if (iPlayer ~= pPlayerMoving:GetID() and pPlayer:IsAlive() and not pPlayer:IsMinorCiv() 
				and Teams[eTeamMet]:IsHasMet(pPlayer:GetTeam())) 
				then
					bFirstMajorCiv = false
					break
				end
			end
			-- 汉文明加关系
			if (bFirstMajorCiv) then
				pPlayerMet:ChangeMinorCivFriendshipWithMajor(pPlayerMoving:GetID(), 200)		----增加200点关系
				if pPlayerMoving:IsHuman() then
					local citystateCapital = pPlayerMet:GetCapitalCity()	---获取城邦的首都
					if citystateCapital ~= nil then
						pPlayerMoving:AddNotification(NotificationTypes.NOTIFICATION_MINOR_QUEST, 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_2") , 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_1"), 
						citystateCapital:GetX(), citystateCapital:GetY())
					else
						pPlayerMoving:AddNotification(NotificationTypes.NOTIFICATION_MINOR_QUEST, 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_2") , 
						Locale.ConvertTextKey("TXT_KEY_TRAIT_HAN_NOTI_1"), -1,-1)
					end
				end
			end
	    end
	end
end
GameEvents.TeamMeet.Add(HanTeamMeetHook)
--------------------------------------------------------------
-- 完成城邦任务
--------------------------------------------------------------
function HanPlayerCompletedMinorCivQuest(iMajor, iMinor, iQuestType, iStartTurn, iOldInfluence, iNewInfluence) 
	local pPlayer = Players[iMajor]
	local civPlayer = Players[iMinor]
	if pPlayer == nil or civPlayer == nil or pPlayer:IsMinorCiv() or pPlayer:IsBarbarian() then
	 	return
	end

	if pPlayer:GetCivilizationType() == GameInfoTypes["CIVILIZATION_SP_HAN"] then
		-- 完成城邦任务送乌孙弓骑兵
		local capCity = pPlayer:GetCapitalCity()
		if capCity ~= nil then
			local unitType = GameInfoTypes["UNIT_HAN_VASSAL_MOUNTEDXBOW"]
			local plotX = capCity:GetX()
			local plotY = capCity:GetY()
			
			local NewUnit = pPlayer:InitUnit(unitType, plotX, plotY, GameInfoTypes.UNITAI_ATTACK)
			if NewUnit then
				NewUnit:JumpToNearestValidPlot()
				local domainLandID = GameInfoTypes["DOMAIN_LAND"]
				local LANDTotal =  capCity:GetFreeExperience() + capCity:GetDomainFreeExperience(domainLandID)
				NewUnit:ChangeExperience(LANDTotal)
			end
		end
	end


end
GameEvents.PlayerCompletedQuest.Add(HanPlayerCompletedMinorCivQuest)
--------------------------------------------------------------
-- 乌孙弓骑兵攻击友方单位
--------------------------------------------------------------
-- 乌孙弓骑兵可以射击「非交战方」的单位（中立/友方/自己），用于刷信仰。
--
-- 原先的实现有三处会让这个功能「偶尔失效」：
--   ① 只看 pPlot:GetUnit(0) —— 格子上有多个单位时，取到哪一个取决于遍历顺序，
--      第一个若不是可射击目标就直接判 false；
--   ② 对自家单位额外要求 unitCount == 1 —— 自家单位叠放时一律失败；
--   ③ 没有 nil 保护 —— GetUnitByID / GetUnit(0) 返回 nil 时整个回调抛错，
--      引擎把「回调出错」当成「不允许」，表现就是偶尔点不动。
-- 另外「格子上只有平民（BaseCombatStrength = 0）」时返回 true 也没意义：
-- 伤害循环会全部跳过，玩家看到的就是「点了没反应」。
-- 现在改为：遍历整格，只要存在一个「非交战方且能受伤」的作战单位就放行。
function OnHanSakaCanRangeAttackAt(iPlayer, iUnit, iX, iY, bNeedWar)
	local ok, allow = pcall(function()
		local pPlayer = Players[iPlayer]
		if not pPlayer then return false end
		local pUnit = pPlayer:GetUnitByID(iUnit)
		if not pUnit then return false end
		if not pUnit:IsHasPromotion(HanSakaID) then return false end

		local pPlot = Map.GetPlot(iX, iY)
		if not pPlot then return false end
		if pPlot == pUnit:GetPlot() then return false end          -- 不能射击自己所在格

		local myTeam = pPlayer:GetTeam()
		local unitCount = pPlot:GetNumUnits() or 0
		if unitCount <= 0 then return false end

		for i = 0, unitCount - 1 do
			local u = pPlot:GetUnit(i)
			if u then
				local owner = u:GetOwner()
				-- 只考虑能受伤的作战单位：平民射击没有伤害，等于白点
				local canHurt = false
				pcall(function() canHurt = (u:GetBaseCombatStrength() or 0) > 0 end)
				if canHurt then
					local other = Players[owner]
					local atWar = true
					pcall(function()
						atWar = Teams[myTeam]:IsAtWar(other:GetTeam())
					end)
					-- 交战方由引擎正常处理，不走本回调；这里只放行非交战方
					if not atWar then return true end
				end
			end
		end
		return false
	end)
	if not ok then
		print("[Han] Saka CanRangeAttackAt 回调异常: " .. tostring(allow))
		return false
	end
	return allow == true
end
GameEvents.UnitCanRangeAttackAt.Add(OnHanSakaCanRangeAttackAt)
-- 射击结算：对目标格上所有「作战单位」逐个造成伤害，并按伤害换算信仰。
-- 同样加了 nil 保护：GetUnitByID / Map.GetPlot / GameInfo.Units 任一为空时
-- 原先会在这里抛错，整段结算被跳过（表现为「打了但没伤害、没信仰」）。
function OnHanSakaRangeAttackAt(iPlayer, iUnit, iX, iY)
	local ok, err = pcall(function()
		local pPlayer = Players[iPlayer]
		if not pPlayer then return end
		local pUnit = pPlayer:GetUnitByID(iUnit)
		if not pUnit then return end
		if not pUnit:IsHasPromotion(HanSakaID) then return end

		local pPlot = Map.GetPlot(iX, iY)
		if not pPlot then return end

		local pUnitInfo = GameInfo.Units[pUnit:GetUnitType()]
		local iEraID = pPlayer:GetCurrentEra() or 0
		local iXP = (pUnitInfo and pUnitInfo.XPValueAttack) or 2

		local unitCount = pPlot:GetNumUnits() or 0
		local iFaith = 0
		local iHit = 0
		for i = 0, unitCount - 1 do
			local u = pPlot:GetUnit(i)
			if u then
				local dmg = 0
				local hurtable = false
				pcall(function()
					hurtable = (u:GetBaseCombatStrength() or 0) > 0
				end)
				if hurtable then
					pcall(function()
						local d = pUnit:GetRangeCombatDamage(u, nil, false) or 0
						-- 至少留 1 点血：射友方不该把单位打死
						d = math.min((u:GetCurrHitPoints() or 1) - 1, d)
						if d > 0 then
							u:ChangeDamage(d)
							dmg = d
						end
					end)
					if dmg > 0 then
						iHit = iHit + 1
						pcall(function() pUnit:ChangeExperience(iXP) end)
						iFaith = iFaith + math.ceil(math.log(2 * dmg + 1)) * (1 + iEraID)
					end
				end
			end
		end

		if iFaith > 0 then
			pPlayer:ChangeFaith(iFaith)
			pcall(function()
				local hex = ToHexFromGrid(Vector2(iX, iY))
				Events.AddPopupTextEvent(HexToWorld(hex),
					Locale.ConvertTextKey("+{1_Num}[ICON_PEACE]", iFaith))
			end)
		end
		print(string.format("[Han] Saka 射击 %d 格 / 命中 %d 个单位 / +%d 信仰",
			unitCount, iHit, iFaith))
	end)
	if not ok then
		print("[Han] Saka RangeAttackAt 回调异常: " .. tostring(err))
	end
	return 1
end
GameEvents.UnitRangeAttackAt.Add(OnHanSakaRangeAttackAt)
--------------------------------------------------------------
-- 单位作战效果
--------------------------------------------------------------
local g_DoNewAttackEffect = nil
function NewAttackEffectStarted(iType, iPlotX, iPlotY)
	if (PreGame.GetGameOption("GAMEOPTION_SP_NEWATTACK_OFF") == 1) then
		print("SP Attack Effect - OFF!")
		return
	end

	if iType == GameInfoTypes["BATTLETYPE_MELEE"]
		or iType == GameInfoTypes["BATTLETYPE_RANGED"]
		or iType == GameInfoTypes["BATTLETYPE_AIR"]
		or iType == GameInfoTypes["BATTLETYPE_SWEEP"]
	then
		g_DoNewAttackEffect = {
			attPlayerID = -1,
			attUnitID   = -1,
			defPlayerID = -1,
			defUnitID   = -1,
			attODamage  = 0,
			defODamage  = 0,
			PlotX       = iPlotX,
			PlotY       = iPlotY,
			bIsCity     = false,
			defCityID   = -1,
			battleType  = iType,
		}
	end
end

GameEvents.BattleStarted.Add(NewAttackEffectStarted)
-- local tCaptureSPUnits = {}
function NewAttackEffectJoined(iPlayer, iUnitOrCity, iRole, bIsCity)
	if g_DoNewAttackEffect == nil
		or Players[iPlayer] == nil or not Players[iPlayer]:IsAlive()
		or (not bIsCity and Players[iPlayer]:GetUnitByID(iUnitOrCity) == nil)
		or (bIsCity and (Players[iPlayer]:GetCityByID(iUnitOrCity) == nil or iRole == GameInfoTypes["BATTLEROLE_ATTACKER"]))
		or iRole == GameInfoTypes["BATTLEROLE_BYSTANDER"]
	then
		return
	end
	if bIsCity then
		g_DoNewAttackEffect.defPlayerID = iPlayer
		g_DoNewAttackEffect.defCityID = iUnitOrCity
		g_DoNewAttackEffect.bIsCity = bIsCity
	elseif iRole == GameInfoTypes["BATTLEROLE_ATTACKER"] then
		g_DoNewAttackEffect.attPlayerID = iPlayer
		g_DoNewAttackEffect.attUnitID = iUnitOrCity
		g_DoNewAttackEffect.attODamage = Players[iPlayer]:GetUnitByID(iUnitOrCity):GetDamage()
	elseif iRole == GameInfoTypes["BATTLEROLE_DEFENDER"] or iRole == GameInfoTypes["BATTLEROLE_INTERCEPTOR"] then
		g_DoNewAttackEffect.defPlayerID = iPlayer
		g_DoNewAttackEffect.defUnitID = iUnitOrCity
		g_DoNewAttackEffect.defODamage = Players[iPlayer]:GetUnitByID(iUnitOrCity):GetDamage()
	end
end

GameEvents.BattleJoined.Add(NewAttackEffectJoined)
function NewAttackEffect()
	--Defines and status checks
	if g_DoNewAttackEffect == nil or Players[g_DoNewAttackEffect.defPlayerID] == nil
		or Players[g_DoNewAttackEffect.attPlayerID] == nil or not Players[g_DoNewAttackEffect.attPlayerID]:IsAlive()
		or Players[g_DoNewAttackEffect.attPlayerID]:GetUnitByID(g_DoNewAttackEffect.attUnitID) == nil
		-- or Players[ g_DoNewAttackEffect.attPlayerID ]:GetUnitByID(g_DoNewAttackEffect.attUnitID):IsDead()
		or Map.GetPlot(g_DoNewAttackEffect.PlotX, g_DoNewAttackEffect.PlotY) == nil
	then
		return
	end

	local attPlayerID = g_DoNewAttackEffect.attPlayerID
	local attPlayer = Players[attPlayerID]
	local defPlayerID = g_DoNewAttackEffect.defPlayerID
	local defPlayer = Players[defPlayerID]

	local attUnit = attPlayer:GetUnitByID(g_DoNewAttackEffect.attUnitID)
	local attPlot = attUnit:GetPlot()

	local plotX = g_DoNewAttackEffect.PlotX
	local plotY = g_DoNewAttackEffect.PlotY
	local batPlot = Map.GetPlot(plotX, plotY)
	local batType = g_DoNewAttackEffect.battleType

	local bIsCity = g_DoNewAttackEffect.bIsCity
	local defUnit = nil
	local defPlot = nil
	local defCity = nil

	local attFinalUnitDamage = attUnit:GetDamage()
	local defFinalUnitDamage = 0
	local attUnitDamage = attFinalUnitDamage - g_DoNewAttackEffect.attODamage
	local defUnitDamage = 0

	if not bIsCity and defPlayer:GetUnitByID(g_DoNewAttackEffect.defUnitID) then
		defUnit = defPlayer:GetUnitByID(g_DoNewAttackEffect.defUnitID)
		defPlot = defUnit:GetPlot()
		defFinalUnitDamage = defUnit:GetDamage()
		defUnitDamage = defFinalUnitDamage - g_DoNewAttackEffect.defODamage
	elseif bIsCity and defPlayer:GetCityByID(g_DoNewAttackEffect.defCityID) then
		defCity = defPlayer:GetCityByID(g_DoNewAttackEffect.defCityID)
	end

	g_DoNewAttackEffect = nil

	--Complex Effects Only for Human VS AI(reduce time and enhance stability)
	-- if not attPlayer:IsHuman() and not defPlayer:IsHuman() then
	-- 	return
	-- end

	if attUnit and attUnit:IsHasPromotion(HanNuID)
    and defUnit 
	then
        --佽飞射士彍强弩
        if not defUnit:IsDead() then
            defUnit:SetMoves(0)
        end
	end

	if not defCity and attUnit:IsHasPromotion(HanSakaID) then
		-- 解忧
		local HanSakaDamageBonus = 0
		if defUnit then
			local iEraID = attPlayer:GetCurrentEra()
			HanSakaDamageBonus = math.ceil(math.log(2*defUnitDamage+1)) * (1 + iEraID)
		end
		attPlayer:ChangeOverflowResearch(HanSakaDamageBonus)
		if attPlayer:IsHuman() and HanSakaDamageBonus > 0 then
			local hex = ToHexFromGrid(Vector2(plotX,plotY))
			Events.AddPopupTextEvent(HexToWorld(hex), Locale.ConvertTextKey("[COLOR_RESEARCH_STORED]+{1_Num}[ENDCOLOR][ICON_RESEARCH]", HanSakaDamageBonus))
		end
	end

	-- 解忧
	if attUnit and attUnit:IsHasPromotion(HanSakaID) then
		if batType == GameInfoTypes["BATTLETYPE_MELEE"] then
			attUnit:ChangeDamage(-10)
		elseif batType == GameInfoTypes["BATTLETYPE_RANGED"] then
			attUnit:SetMoves(attUnit:MovesLeft() + GameDefines["MOVE_DENOMINATOR"] * 2)
			local hex = ToHexFromGrid(Vector2(attPlot:GetX(), attPlot:GetY()))
            Events.AddPopupTextEvent(HexToWorld(hex), Locale.ConvertTextKey("+{1_Num}[ICON_MOVES]", 2))
		end
 	end

	-- 六郡良家子
	if defUnit and attUnit then
		if defUnit:IsHasPromotion(HanEH1ID) and not defUnit:IsDead()
		and not attUnit:IsDead()
		and batType == GameInfoTypes["BATTLETYPE_MELEE"] 
		then
			attUnit:SetMoves(0)
		end
	end

end --function END

GameEvents.BattleFinished.Add(NewAttackEffect)
--------------------------------------------------------------
-- 单位升级
-- 废弃，使用骑射手属性替代
--------------------------------------------------------------
--[[function HanUnitUpgraded(iPlayer, iOldUnit, iNewUnit)
	if Players[iPlayer] == nil or not Players[iPlayer]:IsAlive()
		or Players[iPlayer]:GetUnitByID(iOldUnit) == nil
		or Players[iPlayer]:GetUnitByID(iOldUnit):IsDead()
		or Players[iPlayer]:GetUnitByID(iOldUnit):IsDelayedDeath()
	then
		return
	end

	-- 解忧：乌孙弓骑兵保额外战斗力
	
	local pOldUnit 					= Players[iPlayer]:GetUnitByID(iOldUnit)
	local pNewUnit 					= Players[iPlayer]:GetUnitByID(iNewUnit)
	if pOldUnit:IsHasPromotion(HanSakaID) then
		local dCombatStrenghth 			= pOldUnit:GetBaseCombatStrength() - GameInfo.Units[pOldUnit:GetUnitType()].Combat
		local dRangedCombatStrenghth 	= pOldUnit:GetBaseRangedCombatStrength() - GameInfo.Units[pOldUnit:GetUnitType()].RangedCombat
		pNewUnit:SetBaseCombatStrength(pNewUnit:GetBaseCombatStrength() + dCombatStrenghth)
		pNewUnit:SetBaseRangedCombatStrength(pNewUnit:GetBaseRangedCombatStrength() + dRangedCombatStrenghth)
	end

end
GameEvents.UnitUpgraded.Add(HanUnitUpgraded)
--------------------------------------------------------------
-- 单位登陆
-- 废弃，使用骑射手属性替代
--------------------------------------------------------------
function HanUnitEmbark(iPlayerID, iUnitID)
	if Players[iPlayerID] == nil or Players[iPlayerID]:GetUnitByID(iUnitID) == nil
		or Players[iPlayerID]:GetUnitByID(iUnitID):IsEmbarked()
		or Players[iPlayerID]:GetUnitByID(iUnitID):IsDead()
		or Players[iPlayerID]:GetUnitByID(iUnitID):IsDelayedDeath()
	then
		return;
	end
	local pUnit = Players[iPlayerID]:GetUnitByID(iUnitID);
	if pUnit:IsHasPromotion(HanSakaID) then
		local dRangedCombatStrenghth = pUnit:GetBaseRangedCombatStrength() - GameInfo.Units[pUnit:GetUnitType()].RangedCombat
		pUnit:SetBaseCombatStrength(GameInfo.Units[pUnit:GetUnitType()].Combat + dRangedCombatStrenghth)
	end
end
Events.UnitEmbark.Add(HanUnitEmbark);]]
--------------------------------------------------------------
-- 战机转场
--------------------------------------------------------------
function HanCanRebaseInCity( iPlayerID, iUnitID, iPlotX, iPlotY)
	if Players[ iPlayerID ] == nil or not Players[ iPlayerID ]:IsAlive()
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ) == nil
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ):IsDead()
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ):IsDelayedDeath()
	then
		return
	end
	local cityPlot = Map.GetPlot(iPlotX, iPlotY)
	local pCity = cityPlot:GetPlotCity()
	if pCity == nil then return end

	local unit = Players[ iPlayerID ]:GetUnitByID( iUnitID )
    local player = Players[iPlayerID]

	if unit:IsHasPromotion(HanXuanNvID) 
	and pCity:GetOwner() == unit:GetOwner()
	then
		-- 九天玄女无限制转场
		return true;
	end
end
GameEvents.CanRebaseInCity.Add(HanCanRebaseInCity)

function HanRebaseTo( iPlayerID, iUnitID, iPlotX, iPlotY)
	if Players[ iPlayerID ] == nil or not Players[ iPlayerID ]:IsAlive()
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ) == nil
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ):IsDead()
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ):IsDelayedDeath()
	then
		return
	end

	local unit = Players[ iPlayerID ]:GetUnitByID( iUnitID )
    local player = Players[iPlayerID]

	if unit:IsHasPromotion(HanXuanNvID) 
	then
		-- 九天玄女转场回复全部移动力
		local move_denominator = GameDefines["MOVE_DENOMINATOR"]
		local max_moves = unit:MaxMoves() / move_denominator
		unit:SetMoves(max_moves * move_denominator)
	end
end
GameEvents.RebaseTo.Add(HanRebaseTo)
--[[
--==========================================================================================================================
-- CanHavePromotion EVENTS
-- 废弃，使用DLL接口
--==========================================================================================================================
function HanCanHavePromotion(iPlayer, iUnit, iPromotionType)
	local player = Players[iPlayer]; -----获取player
	if player == nil then return end
	if (not player:IsAlive()) then return end
	if player:IsBarbarian() or player:IsMinorCiv() then return end

	local pUnit = Players[iPlayer]:GetUnitByID(iUnit);

	-- 期门禁军互斥晋升
	if iPromotionType == GameInfoTypes.PROMOTION_HAN_ELITE_RIDER1 
	and pUnit:IsHasPromotion(HanEliteRider2ID)
	then
		return false;
	end

	if iPromotionType == GameInfoTypes.PROMOTION_HAN_ELITE_RIDER2
	and pUnit:IsHasPromotion(HanEliteRider1ID)
	then
		return false;
	end

	return true;
end

GameEvents.CanHavePromotion.Add(HanCanHavePromotion)
--------------------------------------------------------------
-- 光环效果
-- 废弃，使用DLL接口
--------------------------------------------------------------
-- 遍历某单位(pUnit)附近单位，判断其是否拥有晋升A，若有则给与当前单位晋升B，没有则去掉当前单位晋升B
--------------------------------------------------------------
function plotDistancePromotion(pPlayer, pUnit, unitPromotionAID, unitPromotionBID, radius, pFlag)
	local Patronage = 0;
	if pFlag then 
		for sUnit in pPlayer:Units() do
			if sUnit:IsHasPromotion(unitPromotionAID) then
				if Map.PlotDistance(pUnit:GetX(), pUnit:GetY(), sUnit:GetX(), sUnit:GetY()) < radius + 1 then -- 人类2格
					Patronage = 1;
					break;
				end
			end
		end			
		if Patronage == 1 then
			if not pUnit:IsHasPromotion(unitPromotionBID) then
				pUnit:SetHasPromotion(unitPromotionBID, true)
			end
		else
			if pUnit:IsHasPromotion(unitPromotionBID) and not pUnit:IsHasPromotion(unitPromotionAID) then
				pUnit:SetHasPromotion(unitPromotionBID, false)
			end
		end		
	else
		if pUnit:IsHasPromotion(unitPromotionBID) and not pUnit:IsHasPromotion(unitPromotionAID) then
			pUnit:SetHasPromotion(unitPromotionBID, false)
		end
	end

end

function SPUE_Unit_Effect_UnitSetXY(playerID)
	local pPlayer                = Players[playerID]

	-- 期门禁军
	if pPlayer:GetUnitCountFromHasPromotion() > 0 then
		for pUnit in pPlayer:Units() do
			-- local Patronage = 0;
			local pFlag = false;
			if (pUnit:IsHasPromotion(KnightID) or pUnit:IsHasPromotion(TankID))
			and not pUnit:IsHasPromotion(HanEliteRiderID)
			then
				pFlag = true
			end
			plotDistancePromotion(pPlayer, pUnit, HanEliteRiderID, HanEliteRiderEffectID, 3, pFlag)
		end
	end
end
GameEvents.UnitSetXY.Add(SPUE_Unit_Effect_UnitSetXY)
GameEvents.UnitCreated.Add(SPUE_Unit_Effect_UnitSetXY)]]
--------------------------------------------------------------
-- 单位命名
--------------------------------------------------------------
function SetEliteUnitName( iPlayerID, iUnitID )
	if Players[ iPlayerID ] == nil or not Players[ iPlayerID ]:IsAlive()
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ) == nil
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ):IsDead()
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ):IsDelayedDeath()
	or Players[ iPlayerID ]:GetUnitByID( iUnitID ):HasName()
	then
		return;
	end

	local pUnit = Players[ iPlayerID ]:GetUnitByID( iUnitID );

	-- 期门禁军特殊命名
	if pUnit:IsHasPromotion(HanEliteRider1ID) and pUnit:GetUnitType() ~= GameInfoTypes.UNIT_HAN_ELITE_RIDER
	then
		pUnit:SetName("TXT_KEY_UNIT_HAN_ELITE_RIDER1_NAME");
	elseif pUnit:IsHasPromotion(HanEliteRider2ID) and pUnit:GetUnitType() ~= GameInfoTypes.UNIT_HAN_ELITE_RIDER
	then
		pUnit:SetName("TXT_KEY_UNIT_HAN_ELITE_RIDER2_NAME");
	elseif pUnit:IsHasPromotion(HanEliteRiderID) and pUnit:GetUnitType() ~= GameInfoTypes.UNIT_HAN_ELITE_RIDER
	then
		pUnit:SetName("TXT_KEY_UNIT_HAN_ELITE_RIDER");
	end

end
Events.SerialEventUnitCreated.Add(SetEliteUnitName)

--==========================================================================================================================
-- 都护府：管辖范围（v1 无状态；面板与建造判定共用）
--==========================================================================================================================
g_DuhuCfg = {
	baseRange            = 10,  -- 兼容回退值（通用接口不可用时使用）
	rangePatronage       = 1,   -- 兼容回退值
	rangePatronageDone   = 1,   -- 兼容回退值
	-- rangeYumenPass   = 1,    -- TODO 玉门关（国家奇观）建成后 +1：等奇观做好再启用
	-- rangeYear        = 1,    -- TODO 公元前 60 年（汉宣帝设西域都护府）+1：等大汉编年系统做完再接
}

-- 返回该都护府城当前的管辖距离
function HanDuhuRange(iPlayer, iCity)
	local cfg = g_DuhuCfg
	local player = Players[iPlayer]
	if player ~= nil and player.GetBuildingCityAuraRange then
		local ok, range = pcall(function() return player:GetBuildingCityAuraRange("HAN_DUHU") end)
		if ok and range and range > 0 then return range end
	end
	local iRange = cfg.baseRange
	if player == nil then return iRange end
	if player:HasPolicy(GameInfoTypes.POLICY_PATRONAGE) then
		iRange = iRange + cfg.rangePatronage
	end
	if player:HasPolicy(GameInfoTypes.POLICY_PATRONAGE_FINISHER) then
		iRange = iRange + cfg.rangePatronageDone
	end
	return iRange
end

--==========================================================================================================================
-- UB：都护府
--==========================================================================================================================
--------------------------------------------------------------
-- 统计文明的城邦盟友及各城邦盟友的人口数量\关系\单位数\单元格数
--------------------------------------------------------------
function Han_AllyCityStateData(playerID)
	local g_MinorCivsAndPopWithMajor = {};

	local player = Players[playerID];

	if (not player:IsAlive()) then return end;
	if player:IsMinorCiv() or player:GetMinorAllyCount() < 1 then return false end
	local index = 1;
	if not (player:IsMinorCiv() or player:IsBarbarian()) then
		for iCS = GameDefines.MAX_MAJOR_CIVS, GameDefines.MAX_PLAYERS-2, 1 do
			if  Players[iCS]:IsAlive() and Players[iCS]:IsMinorCiv()
			and Players[iCS]:GetAlly() ~= -1 and Players[Players[iCS]:GetAlly()]:IsAlive()
			and Players[iCS]:GetAlly() == playerID
			then
				local CityPop = Players[iCS]:GetTotalPopulation()
				local iFriendShip = Players[iCS]:GetMinorCivFriendshipWithMajor(playerID)
				local numUnits = Players[iCS]:GetNumUnits()
				local numPlots = Players[iCS]:GetNumPlots()
				g_MinorCivsAndPopWithMajor[index] = {iCS, CityPop, iFriendShip, numUnits, numPlots}
				index = index + 1
			end
		end
		if index == 1 then
			return false
		end
	end

	return g_MinorCivsAndPopWithMajor;
end
--------------------------------------------------------------
-- 都护府建造城市限制
--------------------------------------------------------------
function HanUB(iPlayer, iCity, iBuilding)
	if iBuilding ~= GameInfoTypes.BUILDING_DUHU then return true end

	local pPlayer = Players[iPlayer]
	local pCity = pPlayer and pPlayer:GetCityByID(iCity)
	if pCity == nil then return true end

	-- 首都不设都护府；傀儡城也不设（傀儡无外交与基建自主权）
	if pCity:IsCapital() then return false end
	if pCity:IsPuppet() then return false end

	-- 本城管辖范围内必须有城邦首都（范围随政策/奇观/纪年变化）
	local iRange = HanDuhuRange(iPlayer, iCity)
	for iCS = GameDefines.MAX_MAJOR_CIVS, GameDefines.MAX_PLAYERS - 2, 1 do
		local pCS = Players[iCS]
		if pCS ~= nil and pCS:IsAlive() and pCS:IsMinorCiv() then
			local pCap = pCS:GetCapitalCity()
			if pCap ~= nil then
				local d = Map.PlotDistance(pCity:GetX(), pCity:GetY(), pCap:GetX(), pCap:GetY())
				if d <= iRange then
					return true
				end
			end
		end
	end
	return false
end
GameEvents.CityCanConstruct.Add(HanUB)
--------------------------------------------------------------
-- 都护府：产出结算由 MPDLL 的 BuildingCityAura 规则计算并发放；
-- 这里只保留 Lua 侧的触发入口、弹字和旧建筑清理。
--==========================================================================================================================
-- 傀儡城不该有都护府：发现就清掉（老存档可能带一个）
function HanDuhuCleanPuppetDuhu(iPlayer)
	local player = Players[iPlayer]
	if player == nil then return end
	if not IsHanCivPlayer(iPlayer) then return end
	local iDuhuB = GameInfoTypes.BUILDING_DUHU
	if iDuhuB == nil then return end
	for pCity in player:Cities() do
		if pCity:IsPuppet() and pCity:IsHasBuilding(iDuhuB) then
			pCity:SetNumRealBuilding(iDuhuB, 0)
			print("[Han] 已清除傀儡城上的都护府：" .. Locale.ConvertTextKey(pCity:GetName()))
		end
	end
end

-- 旧存档里遗留的两个效果载体建筑：效果已改由 DLL 直接修正，这里清掉旧实例。
function HanDuhuCleanLegacyBuildings(iPlayer)
	local player = Players[iPlayer]
	if player == nil then return end
	local iUpkeep = GameInfoTypes["BUILDING_HAN_DUHU_UPKEEP"]
	local iGuard = GameInfoTypes["BUILDING_HAN_DUHU_GUARD"]
	for pCity in player:Cities() do
		for _, iB in ipairs({ iUpkeep, iGuard }) do
			if iB ~= nil then
				local ok, n = pcall(function() return pCity:GetNumRealBuilding(iB) end)
				if ok and n and n > 0 then
					pCity:SetNumRealBuilding(iB, 0)
					pcall(function() pCity:UpdateStrengthValue() end)
				end
			end
		end
	end
end

function HanDuhuDoTurn(iPlayer)
	if not IsHanCivPlayer(iPlayer) then return end
	HanDuhuCleanPuppetDuhu(iPlayer)
	HanDuhuCleanLegacyBuildings(iPlayer)
	HanDuhuRefreshGuard(iPlayer)
end

-- 都护城防已由 DLL 直接计算；这里只让目标城市的战力缓存立即重算。
function HanDuhuRefreshGuard(iPlayer)
	local player = Players[iPlayer]
	if player == nil or not player.RefreshBuildingCityAuraDefense then return end
	pcall(function() player:RefreshBuildingCityAuraDefense("HAN_DUHU") end)
end

-- 产出触发（保持原有“建筑/训练/买地完成时结算一次”的节奏）
function HanCityProcessCompleted(iPlayer, iCity)
	local player = Players[iPlayer]
	if player == nil or not player:IsAlive() then return end
	if player.GrantBuildingCityAuraYields then
		player:GrantBuildingCityAuraYields("HAN_DUHU", iCity)
	end
end
GameEvents.CityTrained.Add(HanCityProcessCompleted)
GameEvents.CityConstructed.Add(HanCityProcessCompleted)
GameEvents.CityBoughtPlot.Add(HanCityProcessCompleted)

-- 弹字：DLL 结算并发放后触发
local function HanOnBuildingCityAuraYields(iPlayer, iCity, iCulture, iFood, iProd, iSci, iGold, iSlices, iPups)
	if iPlayer ~= Game.GetActivePlayer() then return end
	local player = Players[iPlayer]
	local city = player and player:GetCityByID(iCity)
	if city == nil then return end
	if (iSlices or 0) == 0 and (iPups or 0) == 0 then return end
	local parts = {}
	if (iSlices or 0) > 0 then
		parts[#parts + 1] = "[COLOR_MAGENTA]+" .. iCulture .. "[ENDCOLOR][ICON_CULTURE]"
		parts[#parts + 1] = "[COLOR_YIELD_FOOD]+" .. iFood .. "[ENDCOLOR][ICON_FOOD]"
		parts[#parts + 1] = "[COLOR_CITY_BROWN]+" .. iProd .. "[ENDCOLOR][ICON_PRODUCTION]"
	end
	if (iPups or 0) > 0 then
		parts[#parts + 1] = "[COLOR_YIELD_SCIENCE]+" .. iSci .. "[ENDCOLOR][ICON_RESEARCH]"
		parts[#parts + 1] = "[COLOR_YIELD_GOLD]+" .. iGold .. "[ENDCOLOR][ICON_GOLD]"
	end
	local hex = ToHexFromGrid(Vector2(city:GetX(), city:GetY()))
	Events.AddPopupTextEvent(HexToWorld(hex), table.concat(parts, "[NEWLINE]"))
end
if GameEvents.BuildingCityAuraYieldsGranted ~= nil then
	GameEvents.BuildingCityAuraYieldsGranted.Add(HanOnBuildingCityAuraYields)
end

-- 旧存档清理：非汉城市上的都护府、旧维护费/守备建筑
Events.LoadScreenClose.Add(function()
	local iDuhuB = GameInfoTypes.BUILDING_DUHU
	for i = 0, GameDefines.MAX_PLAYERS - 1 do
		local p = Players[i]
		if p ~= nil and p:IsAlive() then
			if p:IsMajorCiv() and not IsHanCivPlayer(i) and iDuhuB ~= nil then
				for pCity in p:Cities() do
					if pCity:IsHasBuilding(iDuhuB) then
						pCity:SetNumRealBuilding(iDuhuB, 0)
					end
				end
			end
			HanDuhuCleanLegacyBuildings(i)
		end
	end
end)

-- 城市被占领后不保留都护府
GameEvents.CityCaptureComplete.Add(function(iOldOwner, bIsCapital, iX, iY, iNewOwner)
	local iDuhuB = GameInfoTypes.BUILDING_DUHU
	if iDuhuB ~= nil and iOldOwner ~= iNewOwner then
		local plot = Map.GetPlot(iX, iY)
		local city = plot and plot:GetPlotCity()
		if city ~= nil and city:GetOwner() == iNewOwner and city:IsHasBuilding(iDuhuB) then
			city:SetNumRealBuilding(iDuhuB, 0)
		end
	end
end)

GameEvents.CityConstructed.Add(function(iPlayer)
	HanDuhuRefreshGuard(iPlayer)
end)
GameEvents.PlayerAdoptPolicy.Add(function(iPlayer)
	HanDuhuRefreshGuard(iPlayer)
end)
GameEvents.TeamMeet.Add(function()
	HanDuhuRefreshGuard(Game.GetActivePlayer())
end)
GameEvents.UnitSetXY.Add(function(iPlayer)
	if iPlayer == Game.GetActivePlayer() then
		HanDuhuRefreshGuard(iPlayer)
	end
end)
if GameEvents.CityPuppeted ~= nil then
	GameEvents.CityPuppeted.Add(function(iPlayer)
		if iPlayer == nil or type(iPlayer) ~= "number" then return end
		HanDuhuRefreshGuard(iPlayer)
		if iPlayer == Game.GetActivePlayer() then
			HanDuhuRefreshGuard(iPlayer)
		end
	end)
end
-- 攻占弹窗选傀儡的路径不一定抛 CityPuppeted，保留 UI 兜底刷新。
if Events.SerialEventGameMessagePopupProcessed ~= nil then
	Events.SerialEventGameMessagePopupProcessed.Add(function()
		HanDuhuRefreshGuard(Game.GetActivePlayer())
	end)
end
if Events.SerialEventCityScreenDirty ~= nil then
	Events.SerialEventCityScreenDirty.Add(function()
		HanDuhuRefreshGuard(Game.GetActivePlayer())
	end)
end
Events.ActivePlayerTurnStart.Add(function()
	HanDuhuRefreshGuard(Game.GetActivePlayer())
end)
GameEvents.CityCaptureComplete.Add(function(iOldOwner, bIsCapital, iX, iY, iNewOwner)
	HanDuhuRefreshGuard(iOldOwner)
	if iNewOwner ~= iOldOwner then
		HanDuhuRefreshGuard(iNewOwner)
	end
end)
Events.LoadScreenClose.Add(function()
	for i = 0, GameDefines.MAX_MAJOR_CIVS - 1 do
		HanDuhuRefreshGuard(i)
	end
end)

GameEvents.PlayerDoTurn.Add(HanDuhuDoTurn)

--==========================================================================================================================
-- 大汉编年：事件计数（签名以本机 MPDLL 源码为准）
--==========================================================================================================================
local function HanChronicleTarget(iPlayer)
	local p = Players[iPlayer]
	if not p or not p:IsAlive() or not p:IsHuman() then return false end
	if iPlayer ~= Game.GetActivePlayer() then return false end
	return p:GetCivilizationType() == GameInfoTypes.CIVILIZATION_SP_HAN
end

local function HanChronicleBump(key, n, ctx)
	-- ctx = 相关对象名（城市/奇观/伟人），写进年表供长卷显示
	if not HanChronicleData.AddCounter(key, n or 1, ctx) then
		print("[Han] Chronicle counter write failed: " .. tostring(key))
	end
end

GameEvents.CityCaptureComplete.Add(function(iOldOwner, bIsCapital, iX, iY, iNewOwner,
	iOldPopulation, bConquest, iGWPresent, iGWXferred, iCityID)
	if bConquest and iOldOwner ~= iNewOwner and HanChronicleTarget(iNewOwner) then
		local cname = ""
		pcall(function()
			local pl = Map.GetPlot(iX, iY)
			local ct = pl and pl:GetPlotCity()
			if ct then cname = ct:GetName() end
		end)
		HanChronicleBump("WAR_CITY", 1, cname)
	end
end)

GameEvents.CityConstructed.Add(function(iPlayer, iCity, iBuilding, bGold, bFaith)
	if not HanChronicleTarget(iPlayer) then return end
	local info = GameInfo.Buildings[iBuilding]
	if info and info.BuildingClass == "BUILDINGCLASS_PALACE" then return end
	local cls = info and GameInfo.BuildingClasses[info.BuildingClass]
	if not cls then return end
	local bname = ""
	pcall(function() bname = Locale.Lookup(info.Description) end)
	if (cls.MaxGlobalInstances or 0) == 1 then
		HanChronicleBump("SVC_WONDER", 1, bname)
	elseif (cls.MaxPlayerInstances or 0) == 1 then
		HanChronicleBump("SVC_NWONDER", 1, bname)
	end
end)

GameEvents.PlayerCityFounded.Add(function(iPlayer, x, y)
	if not HanChronicleTarget(iPlayer) then return end
	local plot = Map.GetPlot(x, y)
	local city = plot and plot:GetPlotCity()
	if city and city:GetOwner() == iPlayer and not city:IsOriginalCapital()
	and city:GetOriginalOwner() == iPlayer then
		local cname = ""
		pcall(function() cname = city:GetName() end)
		print(string.format("[Han] Chronicle 自建城 %s (%d,%d) 原主=%s",
			tostring(cname), x, y, tostring(city:GetOriginalOwner())))
		HanChronicleBump("SVC_CITY", 1, cname)
	else
		print(string.format("[Han] Chronicle 建城未计数 (%d,%d) city=%s owner=%s origOwner=%s isOrigCap=%s",
			x, y, tostring(city ~= nil),
			city and tostring(city:GetOwner()) or "-",
			city and tostring(city:GetOriginalOwner()) or "-",
			city and tostring(city:IsOriginalCapital()) or "-"))
	end
end)

GameEvents.SetAlly.Add(function(iMinor, iOldAlly, iNewAlly)
	if iNewAlly ~= iOldAlly and HanChronicleTarget(iNewAlly) then
		HanChronicleData.RecordAlliance(iMinor)
	end
end)

GameEvents.UnitCreated.Add(function(iPlayer, iUnit, iUnitType, x, y)
	if not HanChronicleTarget(iPlayer) then return end
	local u = Players[iPlayer]:GetUnitByID(iUnit)
	if u and not u:IsDead() and u:IsGreatPerson() then
		local uname = ""
		pcall(function() uname = u:GetName() end)
		HanChronicleBump("SVC_GP", 1, uname)
	end
end)

GameEvents.CityCreated.Add(function(iPlayer, iCity, iProject, bGold, bFaith)
	if not HanChronicleTarget(iPlayer) then return end
	local info = GameInfo.Projects[iProject]
	local t = info and info.Type
	if t == "PROJECT_HAN_ELITE_RIDER_TRAINING"
	or t == "PROJECT_HAN_ELITE_MECH_TRAINING" then
		local pname = ""
		pcall(function() pname = Locale.Lookup(info.Description) end)
		HanChronicleBump("WAR_ELITE", 1, pname)
	end
end)

GameEvents.PlayerDoTurn.Add(function(iPlayer)
	-- 不在这里扫奇观：单次 30 城 × 280 建筑 ≈ 8400 次 IsHasBuilding，
	-- 每回合都做是浪费。正常建造有 CityConstructed 事件实时计数，
	-- IGE 等外部改动在读档或手动「同步奇观」时对账即可。
	if HanChronicleTarget(iPlayer) then
		HanChroniclePolicies.ApplyTurnEffects()
		HanChroniclePolicies.SyncMayiPromotions()
		-- 每回合对账自建城：PlayerCityFounded 有静默漏计的可能
		-- （此前只在读档时对账一次，中途建的城永远补不上）。
		-- 只遍历自己的城市，开销可忽略。
		pcall(HanChronicleData.SyncCities)
		HanChronicleData.NotifyChanged()
		-- 秘府主题套装文化（汉室三宝）与侯国失地/掠夺校验：只在主回合钩子里各跑一次
		pcall(function() HanRelics.ApplySetBonuses() end)
		pcall(function() HanHou.Validate() end)
	end
end)

GameEvents.UnitCreated.Add(function(iPlayer, iUnit)
	if HanChronicleTarget(iPlayer) then HanChroniclePolicies.OnUnitCreated(iPlayer, iUnit) end
end)

print("[Han] Chronicle hooks loaded")
Events.LoadScreenClose.Add(function()
	if HanChronicleTarget(Game.GetActivePlayer()) then
		pcall(HanChronicleData.MigrateLegacy)
		pcall(HanChronicleData.MigrateLegacyV2)
		pcall(HanChronicleData.SyncWonders)
		pcall(HanChronicleData.SyncCities)
		pcall(HanChroniclePolicies.Reconcile)
	end
end)
