--[[ ==========================================================================
  爵位牌 · UnitPanelAddin（SP UnitPanel 的子 Context）
  - 位置：屏幕底部居中，420×56，底距 40px（C,B 0,40），分辨率无关
  - 显隐：跟随单位面板——无选中/城市/平民隐藏，战斗单位显示
  - 内容：48 爵徽 + 爵名/等级 + 91/116 + 下一阶 + 细进度条
  - 效果与详情在卡片里；点击牌子发 LuaEvents.HanMerit_Open
========================================================================== ]]

include("IconSupport")
include("HanCivGate")
include("HanMeritData")
include("HanHou")

print("[Han] MeritPlaque loading")

local ATLAS    = HanMeritData.ATLAS
local MIL_CUM  = HanMeritData.MIL_CUM
local WU_PRICE = HanMeritData.WU_PRICE

local g_Visible = false
local g_ShownLogged = false

local function Position()
	Controls.Plaque:SetAnchor("C,B")
	Controls.Plaque:SetOffsetVal(0, 8)
	Controls.Plaque:SetSizeVal(360, 64)
end

local GetD = HanMeritData.Get

local MilName = HanMeritData.MilName
local WuName  = HanMeritData.WuName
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
	Controls.LevelUpText:SetText(Locale.ConvertTextKey((kind=="MIL")
		and "TXT_KEY_HAN_MERIT_TOAST_MIL" or "TXT_KEY_HAN_MERIT_TOAST_WU", nm))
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
		-- 无爵（士伍）：必须和爵位卡用同一套算法，否则两边进度对不上。
		-- 原先这里把 "0 / 2" 和 pct = 0 写死了，卡片按 d.PTS 算，
		-- 于是同一支部队卡片显示 1/2、牌子显示 0/2。
		idx = 0
		line1 = Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NO_RANK")
		local nxt0 = MIL_CUM[1]
		local pts0 = d.PTS or 0
		if nxt0 and nxt0 > 0 then
			line2 = pts0 .. " / " .. nxt0 .. " · "
				.. Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NEXT") .. " "
				.. Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_1")
			pct = math.min(1, pts0 / nxt0)
		else
			line2 = pts0 .. " / — · " .. Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MAX")
			pct = 0
		end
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
if Events.AIProcessingStartedForPlayer then
	Events.AIProcessingStartedForPlayer.Add(function()
		g_AIProcessing=true
		if Controls.Plaque then Controls.Plaque:SetHide(true) end
	end)
end
if Events.AIProcessingEndedForPlayer then
	Events.AIProcessingEndedForPlayer.Add(function()
		g_AIProcessing=false
		Update()
	end)
end
Events.ActivePlayerTurnEnd.Add(function()
	g_AIProcessing=true
	if Controls.Plaque then Controls.Plaque:SetHide(true) end
end)
-- 脏标记：所有事件只置位，真正的渲染交给下面的 SetUpdate 合并成一帧一次。
--   SerialEventUnitInfoDirty 在单位选中/移动/受伤/行动时都会发，
--   一回合几百次；直接接 Update 会做几百次 ConvertTextKey + IconHookup，
--   字符串分配量足以让 Civ5 的 Lua GC 跟不上。
local g_Dirty = true
local function MarkDirty() g_Dirty = true end

Events.ActivePlayerTurnStart.Add(function()
	g_AIProcessing=false
	g_Dirty=true
end)
Events.LoadScreenClose.Add(function()
	g_AIProcessing=false
	g_Dirty=true
end)
Events.SerialEventUnitInfoDirty.Add(MarkDirty)
Events.UnitSelectionChanged.Add(MarkDirty)
LuaEvents.HanMerit_Refresh.Add(MarkDirty)
g_Dirty = true

-- 常驻刷新：回合结束 / 面板被父级隐藏后，一旦重新选中战斗单位就恢复显示
local g_iFrame = 0
local g_iRestore = 0
ContextPtr:SetUpdate(function()
	ToastTick()

	-- 事件置的脏标记：每帧最多消费一次
	if g_Dirty then
		g_Dirty = false
		Update()
		return
	end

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
