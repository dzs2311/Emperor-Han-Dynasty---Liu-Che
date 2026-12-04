--==========================================================================================================================
-- 大汉编年 · 顶栏状态条（360×88）
--   只负责「一眼可见的当前状态」：纪年名 / 进度 / 11 段小点 / 五段信息
--   点击任意处 → 打开详情面板（HanChronicle），骏马轴在那边
--   面板打开时自动隐藏，避免 360 与 860 两种宽度同屏
--==========================================================================================================================
include("FLuaVector")
include("HanChronicleData")
include("HanMeritData")
include("HanHou")
include("HanCivGate")

local function T(key, ...)
	if Locale and Locale.ConvertTextKey then
		return Locale.ConvertTextKey(key, ...)
	end
	return key
end

local function EraName(era)
	return era and era.nameKey and T(era.nameKey) or ""
end

local function CountRanks(p)
	local n = 0
	local ok = pcall(function()
		for u in p:Units() do
			if not u:IsDead() then
				local d = HanMeritData and HanMeritData.Get and HanMeritData.Get(u)
				if d and ((d.MIL or 0) > 0 or (d.WU or 0) > 0) then n = n + 1 end
			end
		end
	end)
	return ok and n or 0
end

local function CountDuhu(p)
	local n = 0
	pcall(function()
		local d = p:GetScriptData() or ""
		local s = 1
		while true do
			local a, b = string.find(d, "HAN_DUHU=", s, true)
			if not a then break end
			local e = string.find(d, ";", b + 1, true)
			if not e then break end
			for _ in string.gmatch(string.sub(d, b + 1, e - 1), "[^,]+") do n = n + 1 end
			s = e + 1
		end
	end)
	return n
end

local g_EraPopupOpen = false
local g_FirstShownLogged = false

--==========================================================================================================================
-- 刷新
--==========================================================================================================================
local function Refresh()
	local p = Players[Game.GetActivePlayer()]

	local inCity = false
	local okCity, cityUp = pcall(function() return UI.IsCityScreenUp() end)
	if okCity then inCity = cityUp and true or false end

	local isHan = p and HanCiv and HanCiv.IsHan and HanCiv.IsHan(p)
	-- 面板打开时也让位给面板
	-- HUD 与详情面板常驻共存；只有城市界面和改元模态弹窗让位。
	local show = (p ~= nil) and isHan and not inCity and not g_EraPopupOpen
	Controls.HUDRoot:SetHide(not show)
	if not show then return end
	if not g_FirstShownLogged then
		g_FirstShownLogged = true
		print("[Han] ChronicleHUD visible")
	end

	local cur = HanChronicleData.GetEra()
	local nxt = HanChronicleData.GetNextEra()
	local points = HanChronicleData.GetPoints()
	local current = HanChronicleData.GetEraIndex()

	Controls.EraName:SetText(EraName(cur))
	Controls.NextEra:SetText(nxt and ("→ " .. EraName(nxt)) or "")
	local function Fmt(n) return string.format("%g", n or 0) end
	Controls.Points:SetText(nxt and (Fmt(points) .. " / " .. nxt.threshold) or Fmt(points))

	Controls.EraName:SetColor(Vector4(0.88, 0.72, 0.40, 1), 0)
	Controls.NextEra:SetColor(Vector4(0.62, 0.58, 0.47, 1), 0)
	Controls.Points:SetColor(Vector4(0.93, 0.88, 0.74, 1), 0)

	local ratio = 1
	if nxt then
		local base = cur.threshold
		ratio = math.max(0, math.min(1, (points - base) / math.max(1, nxt.threshold - base)))
	end
	Controls.ProgressFill:SetSizeVal(math.floor(328 * ratio), 3)

	for i = 0, 10 do
		local dot = Controls["Dot" .. i]
		local width = (i == 10) and 38 or 26
		dot:SetSizeVal(width, (i == current) and 5 or 3)
		dot:SetOffsetVal(16 + i * 29, (i == current) and 44 or 45)
		if i < current then dot:SetColor(Vector4(0.55, 0.44, 0.25, 1))
		elseif i == current then dot:SetColor(Vector4(0.88, 0.77, 0.54, 1))
		else dot:SetColor(Vector4(0.35, 0.31, 0.24, 0.75)) end
	end

	Controls.InfoRankText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_RANK", CountRanks(p)))
	Controls.InfoMeritText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_MERIT", Fmt(points)))
	Controls.InfoTreasureText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_TREASURE", 0))
	Controls.InfoDuhuText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_DUHU", CountDuhu(p)))
	Controls.InfoHouText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_HOU", HanHou.UsedCount()))

	Controls.InfoRankText:SetColor(Vector4(0.55, 0.72, 0.92, 1), 0)
	Controls.InfoMeritText:SetColor(Vector4(0.88, 0.72, 0.40, 1), 0)
	Controls.InfoTreasureText:SetColor(Vector4(0.78, 0.62, 0.88, 1), 0)
	Controls.InfoDuhuText:SetColor(Vector4(0.50, 0.80, 0.72, 1), 0)
	Controls.InfoHouText:SetColor(Vector4(0.92, 0.66, 0.40, 1), 0)

	Controls.InfoRank:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_RANK_TIP",
		HanChronicleData.GetWeiMax()))
	Controls.InfoMerit:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_MERIT_TIP",
		HanChronicleData.GetWarPoints(), HanChronicleData.GetServicePoints()))
	Controls.InfoTreasure:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_TREASURE_TIP"))
	Controls.InfoDuhu:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_DUHU_TIP"))
	Controls.InfoHou:SetToolTipString(T("TXT_KEY_HAN_CHRON_STRIP_HOU_TIP"))
end

--==========================================================================================================================
-- 交互
--==========================================================================================================================
-- 卡片上半区：单击展开/收起骏马轴与详情
Controls.HUDToggle:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanChronicle_Toggle()
end)

-- 五段各自跳转
Controls.InfoMerit:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanChronicle_Open()
end)
Controls.InfoRank:RegisterCallback(Mouse.eLClick, function()
	local u = UI.GetHeadSelectedUnit()
	if u and u:IsCombatUnit() then LuaEvents.HanMerit_Open(u:GetID()) end
end)
Controls.InfoHou:RegisterCallback(Mouse.eLClick, function()
	local u = UI.GetHeadSelectedUnit()
	if u and u:IsCombatUnit() then LuaEvents.HanHou_OpenRoster(u:GetID()) end
end)
Controls.InfoDuhu:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanDuhuPanel_Show()
end)

--==========================================================================================================================
-- 事件
--==========================================================================================================================
LuaEvents.HanChronicle_Updated.Add(Refresh)
LuaEvents.HanHou_Changed.Add(Refresh)
LuaEvents.HanMerit_Refresh.Add(Refresh)
Events.ActivePlayerTurnStart.Add(Refresh)
Events.SerialEventResearchDirty.Add(Refresh)
Events.SerialEventCityInfoDirty.Add(Refresh)
Events.LoadScreenClose.Add(Refresh)

-- HUD 与详情可同时显示；改元模态弹窗期间才暂时让位。
LuaEvents.HanChronicle_EraPopupVisibility.Add(function(isOpen)
	g_EraPopupOpen = isOpen and true or false
	Refresh()
end)

Events.SerialEventEnterCityScreen.Add(function()
	Controls.HUDRoot:SetHide(true)
end)
Events.SerialEventExitCityScreen.Add(Refresh)

ContextPtr:SetHide(false)
Refresh()
print("[Han] ChronicleHUD loaded (status bar only)")
