--==========================================================================================================================
-- 大汉编年 · 事件触发器（D 组：DB/C++ 事件系统）
--
--   条件判定、计数、标志、随机、冷却、队列和 AI 选择全部在 C++ 的 CvModEvents 中；
--   本文件只保留 UI/调试需要的薄封装。
--==========================================================================================================================

include("HanEventsData")

HanEventsTrigger = HanEventsTrigger or {}
local TR = HanEventsTrigger

local function P()
	return Players[Game.GetActivePlayer()]
end

local function SortQueue(q)
	table.sort(q, function(a, b)
		local ea, eb = HanEventsData.Get(a), HanEventsData.Get(b)
		if not ea or not eb then return tostring(a) < tostring(b) end
		if ea.era ~= eb.era then return ea.era < eb.era end
		return a < b
	end)
end

function TR.CheckAll()
	local p = P()
	if not p or not p.CheckModEvents then return end
	pcall(function() p:CheckModEvents() end)
	TR.ShowQueued()
end

function TR.ForceCheck()
	TR.CheckAll()
end

function TR.ReloadVars()
	-- 状态在 C++，读档后无需额外重载。
end

function TR.ShowQueued()
	local q = HanEventsData.GetQueue()
	if not q or #q == 0 then return nil end
	SortQueue(q)
	local id = q[1]
	pcall(function() LuaEvents.HanEvents_Show(id) end)
	return id
end

function TR.ShowFirstUnfinished()
	for _, ev in ipairs(HanEventsData.LIST) do
		if not HanEventsData.IsDone(ev.id) then
			pcall(function() LuaEvents.HanEvents_Show(ev.id) end)
			return ev.id
		end
	end
	return nil
end

print("[Han] EventsTrigger loaded")
