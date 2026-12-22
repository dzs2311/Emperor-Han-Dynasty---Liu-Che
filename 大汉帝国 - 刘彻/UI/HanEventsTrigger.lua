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

function TR.CheckAll()
	local p = P()
	if not p or not p.CheckModEvents then return end
	pcall(function() p:CheckModEvents() end)
	TR.ShowQueued()
end

function TR.ShowQueued()
	local q = HanEventsData.GetQueue()
	if not q or #q == 0 then return nil end
	-- 保持 C++ 队列的入队顺序，不再在 UI 侧重排
	local id = q[1]
	pcall(function() LuaEvents.HanEvents_Show(id) end)
	return id
end

print("[Han] EventsTrigger loaded")
