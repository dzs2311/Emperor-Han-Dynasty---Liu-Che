--==========================================================================================================================
-- 大汉编年 · 事件调试按钮
--
--   只负责两件事：把点击转成 LuaEvents，以及在调试关闭时整块隐藏。
--   真正的取事件逻辑在 HanEvents.lua 里（那边才有事件数据）。
--
--   之所以要独立一个 Context：HanEvents.xml 是 QueuePopup 弹窗，
--   不弹就不可见，没法当「常驻按钮」用。
--==========================================================================================================================

include("HanEventsDebug")

local function Ready()
	return HanEventsDebug and HanEventsDebug.ENABLE
end

local function Init()
	if not Ready() then
		ContextPtr:SetHide(true)
		print("[Han] EventDebugBtn hidden (ENABLE=false)")
		return
	end

	Controls.NextLabel:SetText("测")
	Controls.ResetLabel:SetText("清")

	Controls.NextBtn:RegisterCallback(Mouse.eLClick, function()
		pcall(function() LuaEvents.HanEvents_DebugNext() end)
	end)

	Controls.ResetBtn:RegisterCallback(Mouse.eLClick, function()
		pcall(function() LuaEvents.HanEvents_DebugReset() end)
	end)

	print("[Han] EventDebugBtn loaded")
end

Init()
