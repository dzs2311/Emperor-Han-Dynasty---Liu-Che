include("FLuaVector.lua")
--------------------------------------------------------------
-- 汉 MOD · 单位动作按钮（纯 UI）
--   动作定义来自 DB UnitActions；条件/目标/执行/AI 全部在 MPDLL 的 CvUnitActions。
--   本文件只负责生成按钮、显示目标高亮和把点击转发给 C++。
--------------------------------------------------------------
local g_Pending = nil
local lButtonDown = false
local rButtonDown = false

local function MakeButton(row)
	return {
		Name = row.Type,
		Title = row.TitleKey or row.NameKey or row.Type,
		OrderPriority = 200,
		IconAtlas = row.IconAtlas or "",
		PortraitIndex = row.PortraitIndex or 0,
		ToolTip = row.ToolTipKey or "",
		Condition = function(action, unit)
			return unit ~= nil and unit:IsUnitActionAvailable(row.Type)
		end,
		Disabled = function(action, unit)
			return unit == nil or not unit:CanDoUnitAction(row.Type)
		end,
		Action = function(action, unit, eClick)
			if eClick == Mouse.eRClick then return end
			if not unit then return end
			local targets = unit:GetUnitActionTargets(row.Type)
			if not targets or #targets == 0 then return end
			g_Pending = { unitID = unit:GetID(), action = row.Type }
			Events.ClearHexHighlights()
			for _, t in ipairs(targets) do
				Events.SerialEventHexHighlight(ToHexFromGrid(Vector2(t.x, t.y)), true, Vector4(1, 0, 0, 1))
			end
		end,
	}
end

if GameInfo and GameInfo.UnitActions then
	for row in GameInfo.UnitActions() do
		LuaEvents.UnitPanelActionAddin(MakeButton(row))
	end
end

function Han_SetInputHandler(uiMsg, wParam, lParam)
	if g_Pending then
		if uiMsg == MouseEvents.LButtonDown then
			lButtonDown = true
			local hex = UI.GetMouseOverHex()
			local pPlot = hex and Map.GetPlot(hex) or nil
			local pSelUnit = UI.GetHeadSelectedUnit()
			local pending = g_Pending
			local function Cancel()
				g_Pending = nil
				Events.ClearHexHighlights()
			end
			if pSelUnit == nil or pPlot == nil or pSelUnit:GetID() ~= pending.unitID then
				Cancel()
				return false
			end
			if pSelUnit:IsUnitActionTargetValid(pending.action, pPlot:GetX(), pPlot:GetY()) then
				if pSelUnit:DoUnitAction(pending.action, pPlot:GetX(), pPlot:GetY()) then
					local fxHex = ToHexFromGrid(Vector2(pPlot:GetX(), pPlot:GetY()))
					Events.GameplayFX(fxHex.x, fxHex.y, -1)
				end
			end
			Cancel()
		elseif uiMsg == MouseEvents.LButtonUp then
			if lButtonDown then
				lButtonDown = false
			end
		elseif uiMsg == MouseEvents.RButtonDown then
			rButtonDown = true
		elseif uiMsg == MouseEvents.RButtonUp then
			if rButtonDown then
				rButtonDown = false
				if g_Pending then
					g_Pending = nil
					Events.ClearHexHighlights()
				end
			end
		end
	end
	return false
end

ContextPtr:SetInputHandler(Han_SetInputHandler)
