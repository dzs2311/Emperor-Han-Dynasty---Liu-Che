--[[ ==========================================================================
   HanHouFlag.lua — 侯国领地标记

   职责：
     · 在每个侯国地块上显示方形朱印旗帜（与单位圆形旗帜区分）
     · 旗帜下方常驻县名
     · 悬停：浮层显示受封单位（头像 + 名字 + 爵位 + 状态）+ 高亮本格与 6 邻格
     · 点击：跳转并选中受封单位

   定位：WorldAnchor + SetWorldPosition，自带镜头跟随（源自 HanDuhuPanel 的做法）

   数据：HanHou.Slots() → { slot → {plotX, plotY, countyKey, founder, founderType, state} }
   ========================================================================== ]]

include("InstanceManager")
include("IconSupport")
include("FLuaVector.lua")
include("HanHou")
include("HanMeritData")
include("HanCivGate")

print("[Han] HouFlag loading")

-- 世界高度：与城旗同高（CityBannerManager 用 z=35，这里 26 略低）
--   z=12 会掉到地块产出图标那一层，和资源图标叠在一起
-- 世界高度：原为 26（略低于城旗 z=35），结果旗面正好压在城市横幅上；
-- 抬到 46，让旗章浮在城旗之上而不是叠在横幅上。
local WORLD_OFFSET = { x = 0, y = 0, z = 46 }

local g_MarkIM = nil
local g_Marks = {}          -- { {anchor=control, x=, y=}, ... }
local g_FlagByCache = {}    -- slot → mark table（用于刷新 tooltip）

--============================================================================================================
-- 工具
--============================================================================================================

-- 受封单位（可能已阵亡/解散，返回 nil）
local function FounderUnit(rec)
	if not rec then return nil end
	local p = HanHou.Player()
	if not p or (rec.founder or -1) < 0 then return nil end
	local u = p:GetUnitByID(rec.founder)
	if not u then return nil end
	-- 单位 ID 可能被复用：类型对不上视为已故
	if (rec.founderType or -1) > 0 and u:GetUnitType() ~= rec.founderType then
		return nil
	end
	return u
end

-- 单位类型名
-- 保留 [COLOR...] 标记：单位描述自带颜色（如 [COLOR_CYAN]），
-- 剥掉会变成默认米白色，与游戏内其他单位名不一致。
-- 只去掉 [ICON_...]（在窄浮层里会挤乱排版）。
local function UnitName(founderType)
	if not founderType or founderType <= 0 then return "" end
	local ok, nm = pcall(function()
		local info = GameInfo.Units[founderType]
		if info and info.Description then
			return Locale.ConvertTextKey(info.Description)
		end
		return ""
	end)
	if not ok or not nm then return "" end
	return (nm:gsub("%[ICON_[%w_]+%]", ""))
end

-- 状态文字
local function StateText(rec, unit)
	if not unit then
		return Locale.ConvertTextKey("TXT_KEY_HAN_HOU_FLAG_DEAD")
	end
	local st = (rec and rec.state) or "NORMAL"
	if st == "PILLAGED" then
		return Locale.ConvertTextKey("TXT_KEY_HAN_HOU_ST_PILLAGED")
	elseif st == "LOST" then
		return Locale.ConvertTextKey("TXT_KEY_HAN_HOU_ST_LOST")
	end
	return Locale.ConvertTextKey("TXT_KEY_HAN_HOU_FLAG_ALIVE")
end



--============================================================================================================
-- 高亮：本格亮金 + 6 邻格淡金
--   邻居用 Map.PlotDistance == 1 判定，不猜偏移（offset 六边形网格奇偶行不同）
--============================================================================================================
local g_HlHexes = {}

local function ClearHighlight()
	for i = 1, #g_HlHexes do
		Events.SerialEventHexHighlight(g_HlHexes[i], false)
	end
	g_HlHexes = {}
end

local function MarkHighlight(plot)
	ClearHighlight()
	if not plot then return end
	pcall(function()
		local px, py = plot:GetX(), plot:GetY()
		local hx = ToHexFromGrid(Vector2(px, py))
		g_HlHexes[#g_HlHexes + 1] = hx
		Events.SerialEventHexHighlight(hx, true, Vector4(1.00, 0.82, 0.25, 1.0))

		for dy = -1, 1 do
			for dx = -1, 1 do
				if dx ~= 0 or dy ~= 0 then
					local n = Map.GetPlot(px + dx, py + dy)
					if n and Map.PlotDistance(px, py, n:GetX(), n:GetY()) == 1 then
						local nh = ToHexFromGrid(Vector2(n:GetX(), n:GetY()))
						g_HlHexes[#g_HlHexes + 1] = nh
						Events.SerialEventHexHighlight(nh, true,
							Vector4(0.95, 0.72, 0.20, 0.55))
					end
				end
			end
		end
	end)
end


--============================================================================================================
-- 悬停浮层内容
--============================================================================================================
local function FillTip(mark, rec, slot, unit)
	if not mark or not mark.TipPanel then return end

	-- 受封单位头像（找不到单位就画空白盘并压暗）
	local icon = mark.TipUnitIcon
	if icon then
		local drawn = false
		if rec and (rec.founderType or -1) > 0 then
			local uinfo = GameInfo.Units[rec.founderType]
			if uinfo and uinfo.IconAtlas and uinfo.PortraitIndex then
				local ok, r = pcall(function()
					return IconHookup(uinfo.PortraitIndex, 64, uinfo.IconAtlas, icon)
				end)
				drawn = ok and r and true or false
			end
		end
		if not drawn then
			IconHookup(0, 64, "HAN_MERIT_NONE", icon)
		end
		icon:SetAlpha(unit and 1.0 or 0.45)
	end

	-- 封号
	if mark.TipTitle then
		mark.TipTitle:SetText(HanHou.TitleOf(rec, slot))
	end

	-- 受封单位名
	if mark.TipUnit then
		local uname = UnitName(rec.founderType)
		mark.TipUnit:SetText((uname ~= "" and uname)
			or Locale.ConvertTextKey("TXT_KEY_HAN_HOU_NONE"))
	end

	-- 爵位 · 状态
	if mark.TipRank then
		local d = nil
		if unit then
			local ok, dd = pcall(function() return HanMeritData.Get(unit) end)
			if ok then d = dd end
		end
		local mil = (d and d.MIL) or 0
		mark.TipRank:SetText(HanMeritData.MilName(mil) .. " · " .. StateText(rec, unit))
	end
end

--============================================================================================================
-- 创建 / 刷新标记
--============================================================================================================
local function UpdatePositions()
	for i = 1, #g_Marks do
		local mk = g_Marks[i]
		if mk.anchor and mk.anchor.SetWorldPosition then
			mk.anchor:SetWorldPosition(VecAdd(
				HexToWorld(ToHexFromGrid({ x = mk.x, y = mk.y })), WORLD_OFFSET))
		end
	end
end

-- 实例池：slot → mark。按槽位复用，不再 ResetInstances 销毁重建。
--   WorldAnchor 是 3D 世界层控件，创建/销毁成本最高；
--   本函数挂在 UnitSelectionChanged 上（每次选单位都触发），
--   原来每次选单位就把所有侯国旗标销毁重建一遍 —— 与都护府徽章同一个病根。
local g_FlagPool = {}
local g_LastMarkCount = -1

function RefreshHouFlags()
	if not g_MarkIM then return end
	g_Marks = {}
	g_FlagByCache = {}
	ClearHighlight()

	local p = HanHou.Player()
	if not p or not p:IsHuman() or not HanCiv.IsHan(p) then
		for _, m in pairs(g_FlagPool) do
			if m.Anchor and m.Anchor.SetHide then m.Anchor:SetHide(true) end
		end
		return
	end
	local slots = HanHou.Slots()

	local used = {}
	for slot = 1, HanHou.GetMax() do
		local rec = slots[slot]
		local shown = false
		if rec and (rec.plotX or -1) >= 0 then
			local plot = HanHou.PlotOf(rec)
			-- 只画自己领土上、可见的侯国
			if plot and plot:GetOwner() == p:GetID() then
				local m = g_FlagPool[slot]
				if m == nil then
					m = g_MarkIM:GetInstance()
					g_FlagPool[slot] = m
				end
				if m.Anchor and m.Anchor.SetHide then m.Anchor:SetHide(false) end
				used[slot] = true
				shown = true

				local unit = FounderUnit(rec)

				-- 侯国名优先用县名（长平），无封地时才回退到封号（长平侯）
				-- 2026-12-06：原来禁军位直接显封号，地图上就出现「长平侯」当国名
				if m.CountyLabel then
					local nm = HanHou.CountyNameOf(rec)
					if nm == nil or nm == "" then
						nm = HanHou.TitleOf(rec, slot)
					end
					m.CountyLabel:SetText(nm)
				end

				-- 旗面图标（列侯印，索引 11 = PROMOTION_HAN_MIL_12）
				-- iconSize 必须等于图鉴档位（52），控件 Size 也是 52×52
				-- 同一个 slot 的图标永远一样，只在首次创建时设置，避免高频 IconHookup
				if m.FlagIcon and not m.__iconSet then
					m.__iconSet = true
					IconHookup(11, 52, "Han_Merit_atlas", m.FlagIcon)
				end

				-- 填悬停浮层
				FillTip(m, rec, slot, unit)

				m.__plot = plot
				m.__slot = slot

				-- 回调只在首次创建时注册一次；目标 plot/rec 存在实例上、回调里现读，
				-- 避免闭包捕获过期的 plot（封地被移动后旧 plot 会失效）
				if m.FlagBtn and not m.__wired then
					m.__wired = true
					m.FlagBtn:RegisterCallback(Mouse.eMouseEnter, function()
						if m.TipPanel then m.TipPanel:SetHide(false) end
						if m.__plot then pcall(MarkHighlight, m.__plot) end
					end)
					m.FlagBtn:RegisterCallback(Mouse.eMouseExit, function()
						if m.TipPanel then m.TipPanel:SetHide(true) end
						pcall(ClearHighlight)
					end)
					m.FlagBtn:RegisterCallback(Mouse.eLClick, function()
						local sl = HanHou.Slots()[m.__slot]
						local u = FounderUnit(sl)
						if u then
							pcall(function() UI.LookAt(u:GetPlot(), 1) end)
							pcall(function() UI.SelectUnit(u) end)
						elseif m.__plot then
							-- 单位已故：只把镜头移到封地
							pcall(function() UI.LookAt(m.__plot, 1) end)
						end
					end)
				end

				g_Marks[#g_Marks + 1] = { anchor = m.Anchor,
					x = plot:GetX(), y = plot:GetY() }
				g_FlagByCache[slot] = m
			end
		end
		if not shown then
			local m = g_FlagPool[slot]
			if m and m.Anchor and m.Anchor.SetHide then m.Anchor:SetHide(true) end
		end
	end

	UpdatePositions()
	-- 日志限流：这个函数挂在选单位事件上，每次打就是刷屏（日志也吃内存）
	if #g_Marks ~= g_LastMarkCount then
		g_LastMarkCount = #g_Marks
		print("[Han] HouFlag marks: " .. #g_Marks)
	end
end

--============================================================================================================
-- 初始化
--============================================================================================================
function Initialize()
	g_MarkIM = InstanceManager:new("HouFlagMark", "MarkRoot", Controls.HouFlagMarks)
	RefreshHouFlags()
end

Initialize()

-- 册封/褫夺后刷新（HanHou 在 Enfeoff/Strip 里发这个事件）
-- 若事件未注册则忽略
pcall(function()
	LuaEvents.HanHou_Changed.Add(RefreshHouFlags)
end)

-- 单位被消灭/解散后，标记的状态需要更新
-- 注意：Civ5 没有 UnitKilledInCombat，正确的是 SerialEventUnitDestroyed
-- 所有事件注册都用 pcall 包住：任一事件名不存在时不影响整个文件加载
pcall(function()
	Events.SerialEventUnitDestroyed.Add(function() RefreshHouFlags() end)
end)
pcall(function()
	Events.UnitSelectionChanged.Add(function() RefreshHouFlags() end)
end)
-- AI 回合（含 AI 汉）会让当前玩家不是人类，标记组会隐藏；回到自己回合时恢复
pcall(function() Events.ActivePlayerTurnStart.Add(RefreshHouFlags) end)
pcall(function() Events.LoadScreenClose.Add(RefreshHouFlags) end)

--============================================================================================================
-- 面板打开时隐藏侯国标记
--   世界锚点的绘制层级不受 modinfo 里 EntryPoint 顺序控制（实测：把本 Context
--   排到最前，旗帜仍画在都护面板之上）。所以不再依赖层级，改为主动让路：
--   我方任一面板可见时，整组侯国标记隐藏。
--============================================================================================================
local g_Overlays = {}

local function ApplyOverlayVisibility()
	local anyOpen = false
	for _, v in pairs(g_Overlays) do
		if v then anyOpen = true break end
	end
	if Controls.HouFlagMarks then
		Controls.HouFlagMarks:SetHide(anyOpen)
	end
end

-- 统一走 LuaEvents.HanOverlayVisibility(source, shown)：
-- 都护面板、编年面板、大汉总览在打开/关闭时各自广播一次，
-- 侯国标记据此整组让路。（不能用 HanDuhuPanel_Show —— 那是「请求打开」的
-- 输入信号，都护面板自己也订阅它，从 show() 里再发会递归。）
pcall(function()
	LuaEvents.HanOverlayVisibility.Add(function(source, shown)
		g_Overlays[tostring(source)] = shown and true or false
		ApplyOverlayVisibility()
	end)
end)

-- 编年面板已有自己的开关事件
pcall(function()
	LuaEvents.HanChronicle_PanelToggled.Add(function(shown)
		g_Overlays.chronicle = shown and true or false
		ApplyOverlayVisibility()
	end)
end)
