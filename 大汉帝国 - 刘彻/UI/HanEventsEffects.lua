--==========================================================================================================================
-- 大汉编年 · 事件效果执行器（D 组：DB/C++ 事件系统）
--
--   效果公式、代价、随机、AI 选择、编年奖励都由 C++ 的 CvModEvents 执行；
--   本文件只保留 UI 需要的查询薄封装。
--==========================================================================================================================

HanEventsEffects = HanEventsEffects or {}
local F = HanEventsEffects

local function P()
	return Players[Game.GetActivePlayer()]
end

function F.TreasureImplemented()
	return true
end

function F.IsSelectable(eff)
	if type(eff) ~= "table" then return false end
	local p = P()
	if not p or not p.IsModEventChoiceValid then return false end
	local ok, res = pcall(function()
		return p:IsModEventChoiceValid(eff.eventType, eff.choiceIndex)
	end)
	return ok and res == true
end

function F.Preview(eff)
	if type(eff) ~= "table" then return 0 end
	local p = P()
	if not p or not p.PreviewModEventChoice then return 0 end
	local ok, v = pcall(function()
		return p:PreviewModEventChoice(eff.eventType, eff.choiceIndex)
	end)
	return (ok and type(v) == "number") and v or 0
end

function F.Apply(eff)
	if type(eff) ~= "table" then return false end
	local p = P()
	if not p or not p.ChooseModEventChoice then return false end
	local ok, res = pcall(function()
		return p:ChooseModEventChoice(eff.eventType, eff.choiceIndex)
	end)
	return ok and res == true
end

print("[Han] EventsEffects loaded")
