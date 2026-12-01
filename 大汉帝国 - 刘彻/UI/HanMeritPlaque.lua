--[[ ==========================================================================
  爵位牌 · UnitPanelAddin（SP UnitPanel 的子 Context）
  - 位置：屏幕底部居中，420×56，底距 40px（C,B 0,40），分辨率无关
  - 显隐：跟随单位面板——无选中/城市/平民隐藏，战斗单位显示
  - 内容：48 爵徽 + 爵名/等级 + 91/116 + 下一阶 + 细进度条
  - 效果与详情在卡片里；点击牌子发 LuaEvents.HanMerit_Open
========================================================================== ]]

include("IconSupport")
include("HanCivGate")
include("HanHou")

print("[Han] MeritPlaque loading")

local ATLAS = "Han_Merit_atlas"
local MIL_CUM = { 2, 5, 9, 15, 23, 34, 48, 66, 88, 116, 150 }
local WU_PRICE = { 100, 150, 200, 300, 450, 650, 900, 1200, 1000, 1500, 2000 }

local g_Visible = false
local g_ShownLogged = false

local function Position()
	Controls.Plaque:SetAnchor("C,B")
	Controls.Plaque:SetOffsetVal(0, 24)
	Controls.Plaque:SetSizeVal(360, 64)
end

local function GetD(u)
	local d = { MIL = 0, PTS = 0, WU = 0, CONV = 0 }
	for k, v in (u:GetScriptData() or ""):gmatch("([%w_]+)=(%-?%d+)") do
		if d[k] ~= nil then d[k] = tonumber(v) or 0 end
	end
	return d
end

local function MilName(lv)
	lv = lv or 0
	if lv<=0 then return Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NO_RANK") end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_"..lv)
end
local function WuName(lv)
	lv = lv or 0
	if lv<=0 then return Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_UNBOUGHT") end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_"..lv)
end
local g_ToastUntil=0
local function ToastTick()
	if g_ToastUntil > 0 and os.clock() > g_ToastUntil then
		g_ToastUntil = 0
		Controls.LevelUpText:SetHide(true)
		Controls.LevelUpGlow:SetHide(true)
	end
end
LuaEvents.HanMerit_LevelUp.Add(function(unitID,kind,level)
	local u=UI.GetHeadSelectedUnit()
	if not u or u:GetID()~=unitID then return end
	local nm = (kind=="MIL") and MilName(level) or WuName(level)
	Controls.LevelUpText:SetText(((kind=="MIL") and "军功爵晋升 · " or "武功爵晋升 · ")..nm)
	Controls.LevelUpText:SetHide(false)
	Controls.LevelUpGlow:SetHide(false)
	g_ToastUntil=os.clock()+3
end)

local g_AIProcessing=false

-- 人类是否处于自己的回合（AI 回合 / 回合处理中为 false）
local function HumanTurnActive()
	local ok, v = pcall(function()
		local p = Players[Game.GetActivePlayer()]
		-- AI 回合时 GetActivePlayer 返回的是 AI 玩家，IsTurnActive 依旧为 true
		if p == nil or not p:IsHuman() then return false end
		if not HanCiv.IsHan(p) then return false end
		if not p:IsTurnActive() then return false end
		if Game.IsProcessingMessages() then return false end
		return true
	end)
	if ok then return v end
	return not g_AIProcessing
end

local function Tick()
	if not HumanTurnActive() then
		if Controls.Plaque then Controls.Plaque:SetHide(true) end
		g_Visible = false
		return
	end

	local u = UI.GetHeadSelectedUnit()
	if not u or not u:IsCombatUnit() then
		Controls.Plaque:SetHide(true)
		g_Visible = false
		return
	end

	Position()
	g_Visible = true
	Controls.Plaque:SetHide(false)
	if not g_ShownLogged then
		print("[Han] MeritPlaque show", u:GetID(), u:GetUnitType())
		g_ShownLogged = true
	end
end

local function Update()
	if not HanCiv.ActiveIsHan() then
		if Controls.Plaque then Controls.Plaque:SetHide(true) end
		g_Visible = false
		return
	end
	local u = UI.GetHeadSelectedUnit()
	if not u or not u:IsCombatUnit() then
		Controls.Plaque:SetHide(true)
		g_Visible = false
		return
	end

	local d = GetD(u)
	local idx, line1, line2, pct

	if d.MIL > 0 then
		idx = d.MIL - 1
		local nxt = MIL_CUM[d.MIL + 1]
		line1 = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL") .. " · " .. Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. d.MIL)
		if nxt then
			line2 = d.PTS .. " / " .. nxt .. " · " .. Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NEXT") .. " " .. Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. (d.MIL + 1))
			pct = math.min(1, d.PTS / nxt)
		else
			line2 = d.PTS .. " / — · " .. Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MAX")
			pct = 1
		end
	elseif d.WU > 0 then
		idx = 11 + d.WU
		line1 = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU") .. " · " .. Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_" .. d.WU)
		local price = WU_PRICE[d.WU + 1]
		local gold = (Players[Game.GetActivePlayer()]):GetGold()
		if price then
			line2 = "[ICON_GOLD] " .. gold .. " / " .. price .. " · " .. Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NEXT")
			     .. " " .. Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_" .. (d.WU + 1))
			pct = math.min(1, gold / price)
		else
			line2 = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MAX")
			pct = 1
		end
	else
		idx = 0
		line1 = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NO_RANK")
		line2 = "0 / 2 · 攒战功或买爵"
		pct = 0
	end

	if d.MIL == 0 and d.WU == 0 then
		-- 无爵：与卡片一致，用 HAN_MERIT_NONE（斗笠+布卷）
		Controls.PlaqueIcon:SetHide(false)
		IconHookup(0, 52, "HAN_MERIT_NONE", Controls.PlaqueIcon)
	else
		Controls.PlaqueIcon:SetHide(false)
		IconHookup(idx, 52, ATLAS, Controls.PlaqueIcon)
	end
	-- 已封侯国：名牌主行显示封号
	local hSlot, hRec = HanHou.SlotOfUnit(u:GetID())
	if hRec then
		line1 = HanHou.TitleOf(hRec, hSlot)
		line2 = HanHou.JunNameOf(hRec) .. " · " .. HanHou.CountyNameOf(hRec)
	end
	Controls.PlaqueName:SetText(line1)
	Controls.PlaqueSub:SetText(line2)
	Controls.PlaqueBarFill:SetSizeVal(math.max(3, math.floor(282 * pct)), 3)
	Tick()
end

ContextPtr:SetHide(false)   -- 只隐藏 Controls.Plaque，Context 常显以保 updater
Position()

Controls.Plaque:RegisterCallback(Mouse.eLClick, function()
	if not HanCiv.ActiveIsHan() then return end
	local u = UI.GetHeadSelectedUnit()
	if u and u:IsCombatUnit() then
		LuaEvents.HanMerit_Open(u:GetID())
	end
end)

if GameEvents and GameEvents.PlayerDoTurn then
	GameEvents.PlayerDoTurn.Add(function(playerID)
		if playerID == Game:GetActivePlayer() then
			g_AIProcessing=false
			Update()
		end
	end)
end
if GameEvents and GameEvents.PlayerDoneTurn then
	GameEvents.PlayerDoneTurn.Add(function(playerID)
		if playerID == Game:GetActivePlayer() then
			g_AIProcessing=true
			if Controls.Plaque then Controls.Plaque:SetHide(true) end
		end
	end)
end
if Events.AIProcessingStarted then
	Events.AIProcessingStarted.Add(function()
		g_AIProcessing=true
		if Controls.Plaque then Controls.Plaque:SetHide(true) end
	end)
end
if Events.AIProcessingEnded then
	Events.AIProcessingEnded.Add(function()
		g_AIProcessing=false
		Update()
	end)
end
Events.ActivePlayerTurnEnd.Add(function()
	g_AIProcessing=true
	if Controls.Plaque then Controls.Plaque:SetHide(true) end
end)
Events.ActivePlayerTurnStart.Add(function()
	g_AIProcessing=false
	Update()
end)
Events.LoadScreenClose.Add(function()
	g_AIProcessing=false
	Update()
end)
Events.SerialEventUnitInfoDirty.Add(Update)
Events.UnitSelectionChanged.Add(Update)
Events.LoadScreenClose.Add(Update)
Events.ActivePlayerTurnStart.Add(Update)
LuaEvents.HanMerit_Refresh.Add(Update)
Update()

-- 常驻刷新：回合结束 / 面板被父级隐藏后，一旦重新选中战斗单位就恢复显示
local g_iFrame = 0
local g_iRestore = 0
ContextPtr:SetUpdate(function()
	ToastTick()
	g_iFrame = g_iFrame + 1
	if g_iFrame % 10 ~= 0 then return end

	local plaque = Controls.Plaque
	if plaque == nil then return end
	if not plaque:IsHidden() then return end

	local u = UI.GetHeadSelectedUnit()
	if u == nil or not u:IsCombatUnit() then return end
	if not HumanTurnActive() then return end
	g_iRestore = g_iRestore + 1
	if g_iRestore <= 3 then
		print("[Han] MeritPlaque restore #" .. g_iRestore .. " unit=" .. u:GetID())
	end
	Update()
end)

print("[Han] MeritPlaque loaded")
