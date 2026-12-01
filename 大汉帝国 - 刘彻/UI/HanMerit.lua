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

print("[Han] MeritUI loading")
local g_ScreenX, g_ScreenY = UIManager:GetScreenSizeVal()
print(string.format("[Han] MeritUI screen %dx%d", g_ScreenX or -1, g_ScreenY or -1))

local ATLAS = "Han_Merit_atlas"
local SMALL = OptionsManager.GetSmallUIAssets() and not UI.IsTouchScreenEnabled()

local MIL_CUM = { 2, 5, 9, 15, 23, 34, 48, 66, 88, 116, 150 }
local WU_PRICE = { 100, 150, 200, 300, 450, 650, 900, 1200, 1000, 1500, 2000 }
local ERA_NEED = { 0, 0, 0, 0, 0, 0, 0, 0, 12, 21, 30, 40 }   -- 8 元光 / 9 元朔 / 10 元狩 / 11 元鼎

local g_PromMil, g_PromWu = {}, {}
for i = 1, 12 do g_PromMil[i] = GameInfoTypes["PROMOTION_HAN_MIL_" .. i] end
for i = 1, 11 do g_PromWu[i] = GameInfoTypes["PROMOTION_HAN_WU_" .. i] end

-- 精英单位（出生 9 级）；冠军骠骑等 SP 单位后续补名单
local g_Elite = {}
local function AddElite(t)
	local id = GameInfoTypes[t]
	if id then g_Elite[id] = true end
end
AddElite("UNIT_HAN_ELITE_RIDER")
AddElite("UNIT_HAN_ELITE_MECH")
AddElite("UNIT_HAN_XUANNV")
AddElite("UNIT_HAN_CROSSBOWMAN")
for info in GameInfo.Units() do
	if info.Type:sub(1, 11) == "UNIT_ELITE_" then
		AddElite(info.Type)
	end
end
local _nElite = 0
for _ in pairs(g_Elite) do _nElite = _nElite + 1 end
print("[Han] Merit elite types", _nElite, "promo", tostring(g_PromMil[1]), tostring(g_PromWu[11]))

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
-- TODO(编年/时间)：改为读玩家 ScriptData 的 HAN_ERA，并驱动 8–11 级的解锁
local function GetEraIndex() return 0 end
-- TODO(军卫名额)：按纪年累积（建元 1 → 后元 11），并记录被占用数
local function GetWeiUsed() return 0 end
local g_WeiMax = 11

--==========================================================================================================================
-- 单位数据（ScriptData：MIL / PTS / WU / CONV）
--==========================================================================================================================
-- 读写单位 ScriptData；保留其它 mod 写入的数值键（k=v; 形式）
-- TODO：若将来与 SP/SaveUtils 冲突，改用 SaveUtils 命名空间
local function GetD(u)
	local d = {}
	local s = u:GetScriptData() or ""
	for k, v in s:gmatch("([%w_]+)=(%-?%d+)") do d[k] = tonumber(v) end
	d.MIL = d.MIL or 0
	d.PTS = d.PTS or 0
	d.WU = d.WU or 0
	d.CONV = d.CONV or 0
	return d
end

local function SetD(u, d)
	local keys = {}
	for k in pairs(d) do keys[#keys + 1] = k end
	table.sort(keys)
	local out = {}
	for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. tostring(d[k]) end
	u:SetScriptData(table.concat(out, ";") .. ";")
end

local function MilName(lv)
	if lv <= 0 then return Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NO_RANK") end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. lv)
end

local function WuName(lv)
	if lv <= 0 then return Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_UNBOUGHT") end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_" .. lv)
end

local function MilEff(lv)
	if lv <= 0 then return "—" end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. lv .. "_HELP")
end

local function MilEffCum(lv)
	if lv <= 0 then return "—" end
	local t = {}
	for i = 1, math.min(lv, 12) do
		t[#t + 1] = Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. i .. "_HELP")
	end
	return table.concat(t, "；")
end

local function MilSum(lv)
	if lv <= 0 then return "—" end
	local atk, def, mv, hp, sp, heal, sight, dr = 0, 0, 0, 0, 0, 0, 0, 0
	local sp1, sp2, sp3, full, half = false, false, false, false, false
	for i = 1, math.min(lv, 12) do
		local t = Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. i .. "_HELP")
		local n
		n = t:match("攻击 %+(%d+)%%"); if n then atk = atk + tonumber(n) end
		n = t:match("防御 %+(%d+)%%"); if n then def = def + tonumber(n) end
		n = t:match("移动 %+(%d+)"); if n then mv = mv + tonumber(n) end
		n = t:match("生命上限 %+(%d+)"); if n then hp = hp + tonumber(n) end
		n = t:match("生命 %+(%d+)"); if n then hp = hp + tonumber(n) end
		n = t:match("溅射 (%d+)"); if n then sp = sp + tonumber(n) end
		n = t:match("击杀回血 (%d+)"); if n then heal = heal + tonumber(n) end
		n = t:match("视野 %+(%d+)"); if n then sight = sight + tonumber(n) end
		n = t:match("免伤 (%d+)%%"); if n then dr = dr + tonumber(n) end
		if t:find("无视地形", 1, true) then sp1 = true end
		if t:find("无视森林", 1, true) then sp2 = true end
		if t:find("穿越山地", 1, true) then sp3 = true end
		if t:find("满血", 1, true) then full = true end
		if t:find("半血", 1, true) then half = true end
	end
	local p = {}
	if mv > 0 then p[#p + 1] = "移动+" .. mv end
	if atk > 0 then p[#p + 1] = "攻击+" .. atk .. "%" end
	if def > 0 then p[#p + 1] = "防御+" .. def .. "%" end
	if hp > 0 then p[#p + 1] = "生命+" .. hp end
	if sp > 0 then p[#p + 1] = "溅射" .. sp end
	if heal > 0 then p[#p + 1] = "回血" .. heal end
	if sight > 0 then p[#p + 1] = "视野+" .. sight end
	if dr > 0 then p[#p + 1] = "免伤" .. dr .. "%" end
	if full then p[#p + 1] = "满血+15%" end
	if half then p[#p + 1] = "半血+20%" end
	if sp1 then p[#p + 1] = "无视地形" end
	if sp2 then p[#p + 1] = "无视森林" end
	if sp3 then p[#p + 1] = "可穿山" end
	return table.concat(p, "  ")
end

local function GrantMil(u, lv)
	if not u:IsCombatUnit() then return end
	for i = 1, lv do
		local id = g_PromMil[i]
		if id then u:SetHasPromotion(id, true) end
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
local function IsEliteType(ut)
	if g_Elite[ut] then return true end
	local info = GameInfo.Units[ut]
	if info and info.ProjectPrereq and info.ProjectPrereq ~= "" then return true end
	return false
end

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
	if d.MIL > oldMil then LuaEvents.HanMerit_LevelUp(u:GetID(), "MIL", d.MIL) end
	if g_Unit and g_Unit:GetID() == u:GetID() then RefreshAll() end
end

local ROLE_ATTACKER = GameInfoTypes["BATTLEROLE_ATTACKER"]
local ROLE_DEFENDER = GameInfoTypes["BATTLEROLE_DEFENDER"]
local ROLE_INTERCEPTOR = GameInfoTypes["BATTLEROLE_INTERCEPTOR"]
print("[Han] Merit battle roles", tostring(ROLE_ATTACKER), tostring(ROLE_DEFENDER), tostring(ROLE_INTERCEPTOR))
local g_Battle = nil

local function OnBattleStarted(iType, x, y)
	g_Battle = { attPlayer = -1, attUnit = -1, defPlayer = -1, defUnit = -1, defType = -1, bCity = false }
end

local function OnBattleJoined(iPlayer, iUnitOrCity, iRole, bIsCity)
	if not g_Battle then return end
	if bIsCity then
		g_Battle.bCity = true
		g_Battle.defPlayer = iPlayer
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

local function OnBattleFinished()
	local b = g_Battle
	g_Battle = nil
	if not b or b.attPlayer ~= Game.GetActivePlayer() then return end
	if b.attUnit < 0 or b.defUnit < 0 then return end
	local p = Players[b.attPlayer]
	local u = p and p:GetUnitByID(b.attUnit)
	if not u or u:IsDead() then return end
	local dp = Players[b.defPlayer]
	local du = dp and dp:GetUnitByID(b.defUnit)
	if du and not du:IsDead() then return end
	local pts = 1
	if b.defType and b.defType >= 0 and IsEliteType(b.defType) then pts = 3 end
	AddPoints(u, pts)
	print("[Han] Merit battle kill", b.attUnit, b.defUnit, pts)
end

local function OnCityCaptured(hexPos, playerID, cityID, newPlayerID)
	if newPlayerID ~= Game.GetActivePlayer() then return end
	local p = Players[newPlayerID]
	local c = p and p:GetCityByID(cityID)
	local u = UI.GetHeadSelectedUnit()
	if c and u and u:IsCombatUnit() and u:GetX() == c:GetX() and u:GetY() == c:GetY() then
		AddPoints(u, 8 + math.floor(c:GetPopulation() / 4))
		print("[Han] Merit city captured", cityID, c:GetPopulation())
	end
end

local function OnUnitCreated(playerID, unitID, hexVec, unitType)
	if playerID ~= Game.GetActivePlayer() then return end
	local p = Players[playerID]
	if not p then return end
	local u = p:GetUnitByID(unitID)
	if not u or not u:IsCombatUnit() then return end
	if not g_Elite[u:GetUnitType()] then return end
	local d = GetD(u)
	if d.MIL > 0 then return end
	d.MIL = 9
	d.PTS = 88
	SetD(u, d)
	GrantMil(u, 9)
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

local function UpdatePlaqueOld()
	if not g_Unit then
		Controls.Plaque:SetHide(true)
		return
	end
	local d = GetD(g_Unit)
	local idx
	if d.MIL > 0 then idx = d.MIL - 1
	elseif d.WU > 0 then idx = 11 + d.WU
	else idx = 0 end
	IconHookup(idx, 45, ATLAS, Controls.PlaqueIcon)

	local line1, line2
	if d.MIL > 0 then
		local nxt = MIL_CUM[d.MIL + 1]
		line1 = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL") .. " · " .. MilName(d.MIL)
		line2 = d.PTS .. " / " .. (nxt or "—") .. " · " .. Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NEXT") .. " " .. (nxt and MilName(d.MIL + 1) or Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MAX"))
	elseif d.WU > 0 then
		line1 = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU") .. " · " .. WuName(d.WU)
		line2 = (d.WU == 7 and d.CONV == 0) and "战功冻结 · 可折算" or "战功冻结 · 只能买爵"
	else
		line1 = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NO_RANK")
		line2 = "0 / 2 · 攒战功或买爵"
	end
	Controls.PlaqueName:SetText(line1)
	Controls.PlaqueSub:SetText(line2)
	Controls.Plaque:SetHide(false)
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
	if lv >= 8 and GetEraIndex() < ERA_NEED[lv] then return nil, Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_STATE_ERA") end
	if lv == d.WU + 1 then
		if lv == 11 and GetWeiUsed() >= g_WeiMax then return nil, Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_STATE_WEI") end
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
	Controls.ShopGold:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_GOLD") .. " " .. p:GetGold() .. " ｜ " .. Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_WEI") .. " " .. GetWeiUsed() .. " / " .. g_WeiMax)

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
			LuaEvents.HanMerit_LevelUp(u:GetID(), "WU", lv)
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
	if not g_Elite[ut] then return end
	local d = GetD(u)
	if d.MIL == 0 and d.WU == 0 then
		d.MIL = 9
		d.PTS = 88
		SetD(u, d)
		GrantMil(u, 9)
		print("[Han] Merit elite start", ut, u:GetID())
	end
end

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
Events.SerialEventCityCaptured.Add(OnCityCaptured)

print("[Han] MeritUI loaded")
