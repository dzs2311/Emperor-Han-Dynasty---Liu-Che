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
	TR.RefreshNotice()
end

-- 只通知 HUD 刷新待处理提示，不自动弹窗。
function TR.RefreshNotice()
	pcall(function() LuaEvents.HanEvents_NoticeRefresh() end)
end

-- 兼容旧调用名：现在只刷新提示，不再自动 Show。
function TR.ShowQueued()
	TR.RefreshNotice()
	return nil
end

print("[Han] EventsTrigger loaded")
