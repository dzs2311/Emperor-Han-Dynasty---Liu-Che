--==========================================================================================================================
-- 大汉编年 · 顶栏状态条（360×88）
--   只负责「一眼可见的当前状态」：纪年名 / 进度 / 11 段小点 / 五段信息
--   点击任意处 → 打开详情面板（HanChronicle），骏马轴在那边
--   面板打开时自动隐藏，避免 360 与 860 两种宽度同屏
--==========================================================================================================================
include("FLuaVector")
include("HanChronicleData")
include("HanRelics")
include("HanMeritData")
include("HanHou")
include("HanCivGate")
include("HanDuhuData")

local function T(key, ...)
	if Locale and Locale.ConvertTextKey then
		return Locale.ConvertTextKey(key, ...)
	end
	return key
end

local function TierName(tier)
	return tier and tier.nameKey and T(tier.nameKey) or ""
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

-- 都护府数量 = 真正建了都护府建筑的城市数
--   2026-12-06 修：原来用 #HanDuhuData.GetDuhuCities()，
--   那个函数只判断「城市周边半径内有没有城邦」，根本没有检查都护府建筑，
--   于是挨着城邦的城市不管建没建都护府都被算进去 —— 就是「程序自己推算」。
--   现在与 HanDuhuClaims 用同一个判据：IsHasBuilding(BUILDING_DUHU)。
local function CountDuhu(p)
	local n = 0
	pcall(function()
		local bid = GameInfoTypes.BUILDING_DUHU
		if not bid then return end
		for c in p:Cities() do
			if not c:IsPuppet() and c:IsHasBuilding(bid) then
				n = n + 1
			end
		end
	end)
	return n
end

-- 都护府实际管辖的城邦数（仅统计已建都护府、且城邦是己方盟友的）
local function CountDuhuStates(p)
	local n = 0
	pcall(function()
		local bid = GameInfoTypes.BUILDING_DUHU
		if not bid then return end
		for c in p:Cities() do
			if not c:IsPuppet() and c:IsHasBuilding(bid) then
				local ok, list = pcall(function()
					return HanDuhuData.GetNearbyCityStates(c)
				end)
				if ok and type(list) == "table" then
					for _, st in ipairs(list) do
						if st.ally then n = n + 1 end
					end
				end
			end
		end
	end)
	return n
end

-- 顶栏几何（与 HanChronicleHUD.xml 严格一致，改一处必须改另一处）
--   进度条 16 → 360（宽 344），右侧 364..470 留给威望标签
--     —— 进度条曾加宽到 454 满宽，威望就压到进度条与纪年点上了，这里恢复留白。
--     留白按英文算：「Prestige 17」约 88px，比中文「威望 17」长。
--   11 个纪年点：pitch 31、点宽 18、末点 30 → Dot10 在 326，结束 356
local BAR_X, BAR_W = 16, 344
local DOT_X0, DOT_PITCH, DOT_W, DOT_LAST_W = 16, 31, 18, 30

local g_TierPopupOpen = false
local g_DiagCount = 0
local g_FirstShownLogged = false

--==========================================================================================================================
-- 刷新
--==========================================================================================================================
-- 右对齐辅助：Civ5 的 Label 不支持 TextAnchor，也没有文字宽度 API。
-- 正确做法（原版 CityBanner 同款）：Label 不给 Size 让引擎自适应，
-- 再用 Stack:CalculateSize() 量出真实宽度，据此设置 Stack 的 Offset。
local RIGHT_EDGE = 470      -- 与底部横线（16..454）右缘一致

-- 把 Stack 的右缘对齐到基准线；失败时保持原位，不影响其它逻辑
local function AlignStackRight(stack, y)
	if not stack then return end
	pcall(function()
		stack:CalculateSize()
		local w = stack:GetSizeX() or 0
		if w <= 0 then return end
		stack:SetOffsetVal(RIGHT_EDGE - w, y)
	end)
end

local function Refresh()
	local p = Players[Game.GetActivePlayer()]

	local inCity = false
	local okCity, cityUp = pcall(function() return UI.IsCityScreenUp() end)
	if okCity then inCity = cityUp and true or false end

	local isHan = p and p:IsHuman() and HanCiv and HanCiv.IsHan and HanCiv.IsHan(p)
	-- 面板打开时也让位给面板
	-- HUD 与详情面板常驻共存；只有城市界面和改元模态弹窗让位。
	local show = (p ~= nil) and isHan and not inCity and not g_TierPopupOpen
	Controls.HUDRoot:SetHide(not show)
	if not show then return end
	if not g_FirstShownLogged then
		g_FirstShownLogged = true
		print("[Han] ChronicleHUD visible")
	end

	local cur = HanChronicleData.GetChronicleTier()
	local nxt = HanChronicleData.GetNextChronicleTier()
	local points = HanChronicleData.GetPoints()
	local current = HanChronicleData.GetChronicleTierIndex()

	Controls.EraName:SetText(TierName(cur))
	Controls.NextEra:SetText(nxt and ("→ " .. TierName(nxt)) or "")
	local function Fmt(n) return string.format("%g", n or 0) end
	local ptxt = nxt and (Fmt(points) .. " / " .. nxt.threshold) or Fmt(points)
	Controls.Points:SetText(ptxt)
	AlignStackRight(Controls.PointsStack, 12)

	-- 威望（SP 的 Diplomatic Prestige）：决定可维持的同盟城邦数。
	-- 大汉通过秘府三馆(+3)与四个后期编年(+4)给 +7 额外威望，
	-- 原生只出现在城邦 tooltip 里，不在这里显示玩家不会知道来源。
	-- 只给数值：「盟 5/12」太长；超额时补 ! 告警。
	if Controls.Prestige then
		local okP, pretxt = pcall(function()
			local pl = p
			if not pl or not pl.GetDiplomaticPrestige then return nil end
			local prestige = pl:GetDiplomaticPrestige() or 0
			local over = 0
			if pl.GetDiplomaticOverextensionCount then
				over = pl:GetDiplomaticOverextensionCount() or 0
			end
			local fmt = over > 0 and "%s%d!" or "%s%d"
			return string.format(fmt,
				Locale.ConvertTextKey("TXT_KEY_HAN_PRESTIGE_SHORT"), prestige)
		end)
		if okP and pretxt and pretxt ~= "" then
			Controls.Prestige:SetText(pretxt)
			AlignStackRight(Controls.PrestigeStack, 34)
		end
	end

	Controls.EraName:SetColor(Vector4(0.88, 0.72, 0.40, 1), 0)
	Controls.NextEra:SetColor(Vector4(0.62, 0.58, 0.47, 1), 0)
	Controls.Points:SetColor(Vector4(0.93, 0.88, 0.74, 1), 0)

	local ratio = 1
	if nxt then
		local base = cur.threshold
		ratio = math.max(0, math.min(1, (points - base) / math.max(1, nxt.threshold - base)))
	end
	Controls.ProgressFill:SetSizeVal(math.floor(BAR_W * ratio), 3)

	for i = 0, 10 do
		local dot = Controls["Dot" .. i]
		local width = (i == 10) and DOT_LAST_W or DOT_W
		dot:SetSizeVal(width, (i == current) and 5 or 3)
		dot:SetOffsetVal(DOT_X0 + i * DOT_PITCH, (i == current) and 44 or 45)
		if i < current then dot:SetColor(Vector4(0.55, 0.44, 0.25, 1))
		elseif i == current then dot:SetColor(Vector4(0.88, 0.77, 0.54, 1))
		else dot:SetColor(Vector4(0.35, 0.31, 0.24, 0.75)) end
	end

	Controls.InfoRankText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_RANK", CountRanks(p)))
	-- 底栏宽度有限：这里取整，精确值见 tooltip
	Controls.InfoMeritText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_MERIT", Fmt(math.floor((points or 0) + 0.0001))))
	-- 宝物数走真实计数（Defs 里 10 件，按位掩码统计）
	local relicN = 0
	pcall(function()
		if HanRelics and HanRelics.Count then relicN = HanRelics.Count() end
	end)
	Controls.InfoTreasureText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_TREASURE", relicN))
	local duhuN = CountDuhu(p)
	Controls.InfoDuhuText:SetText(T("TXT_KEY_HAN_CHRON_STRIP_DUHU", duhuN))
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

	-- 诊断：前 3 次刷新把五段数据连同存档段一起打出来，
	-- 数字与界面不符时，看 Lua.log 这一行就能定位是"没数据"还是"算错"。
	if (g_DiagCount or 0) < 3 then
		g_DiagCount = (g_DiagCount or 0) + 1
		local houSeg, duhuSeg = "", ""
		pcall(function()
			local sd = p:GetScriptData() or ""
			houSeg = sd:match("HANHOU=([^;]*)") or ""
			duhuSeg = sd:match("HAN_HDUHU=([^;]*)") or ""
		end)
		local okHou, used = pcall(function() return HanHou.UsedCount() end)
		local okCap, cap = pcall(function() return HanHou.GetUnlockedMax() end)
		print(string.format(
			"[Han] HUD diag: rank=%d merit=%s treasure=%d duhu=%d states=%d hou=%s/%s | HANHOU len=%d rec=%d",
			CountRanks(p), tostring(Fmt(points)), relicN, duhuN, CountDuhuStates(p),
			okHou and tostring(used) or "ERR", okCap and tostring(cap) or "ERR",
			#houSeg, select(2, houSeg:gsub("[^|]+", "")), #duhuSeg))
	end
end

--==========================================================================================================================
-- 交互
--==========================================================================================================================
-- 卡片上半区：单击展开/收起骏马轴与详情
Controls.HUDToggle:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanChronicle_Toggle()
end)

-- 五段：全部指向「大汉总览」对应页签
Controls.InfoRank:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanOverview_Open("RANK")
end)

-- 长卷：总览的第六个页签（与 HUD 六段一一对应）
if Controls.InfoScroll then
	Controls.InfoScroll:RegisterCallback(Mouse.eLClick, function()
		pcall(function() LuaEvents.HanOverview_Open("SCROLL") end)
	end)
end
Controls.InfoMerit:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanOverview_Open("MERIT")
end)
Controls.InfoTreasure:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanOverview_Open("TREASURE")
end)
Controls.InfoDuhu:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanOverview_Open("DUHU")
end)
Controls.InfoHou:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.HanOverview_Open("HOU")
end)

--==================================================================================================
-- 事件
--
--   全部改成「脏标记 + 每帧合并」，而不是直连 Refresh。
--   原因：SerialEventCityInfoDirty 在过回合时每座城都会发一次、
--   SerialEventResearchDirty 每回合多次，一回合能触发几十上百次。
--   而 Refresh 里要做多次 Locale.ConvertTextKey / string.format /
--   CalculateSize / 11 个纪年点的属性设置 —— 每次都是大量字符串分配，
--   Civ5 的 Lua GC 追不上这个分配速度，内存会一路涨到
--   Memory Allocation Error。
--
--   Refresh 的行为不变，只是同一帧内的 N 次调用合并成 1 次。
--==================================================================================================
local g_Dirty = true
local function MarkDirty() g_Dirty = true end

LuaEvents.HanChronicle_Updated.Add(MarkDirty)
LuaEvents.HanHou_Changed.Add(MarkDirty)
LuaEvents.HanMerit_Refresh.Add(MarkDirty)
Events.ActivePlayerTurnStart.Add(MarkDirty)
Events.SerialEventResearchDirty.Add(MarkDirty)
Events.SerialEventCityInfoDirty.Add(MarkDirty)
Events.LoadScreenClose.Add(MarkDirty)

ContextPtr:SetUpdate(function()
	if not g_Dirty then return end
	g_Dirty = false
	Refresh()
end)

-- HUD 与详情可同时显示；改元模态弹窗期间才暂时让位。
LuaEvents.HanChronicle_TierPopupVisibility.Add(function(isOpen)
	g_TierPopupOpen = isOpen and true or false
	g_Dirty = true
end)

Events.SerialEventEnterCityScreen.Add(function()
	Controls.HUDRoot:SetHide(true)
end)
Events.SerialEventExitCityScreen.Add(MarkDirty)

ContextPtr:SetHide(false)
Refresh()
print("[Han] ChronicleHUD loaded (status bar only)")
