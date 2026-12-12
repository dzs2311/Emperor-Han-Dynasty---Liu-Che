--==========================================================================================================================
-- 大汉帝国 · 调试 / 作弊总开关
--
--   ⚠ 发布版必须保持 ENABLE = false。
--
--   把总开关关掉时，下列入口全部隐藏或失效：
--     EVENTS_BTN       事件调试按钮（左侧浮动「测」「清」两个）
--     CHRONICLE_BTNS   编年面板底部四个作弊按钮（战功 +5 / 清空 / 推进一纪年 / 同步）
--     MERIT_CARD_BTNS  爵位卡上的调试小按钮与调试条（加减爵位、加战功、重置）
--     DUHU_LOG         都护府调试打印（在 Lua/Han Script.lua 里单独一行控制）
--
--   需要调试时只改 ENABLE 一处即可，不必逐个文件找。
--   若只想临时关掉其中某一项，把对应分项设为 false（仅在 ENABLE = true 时才有意义）。
--
--   注意：本文件被各个 InGameUIAddin Context 分别 include，
--   每个 Context 有一份独立的 Lua state，所以这里只做「纯数据 + 纯函数」，
--   不保存任何运行时状态，避免不同 Context 之间出现分歧。
--==========================================================================================================================

HanDebug = {
	ENABLE = false,

	EVENTS_BTN      = true,
	CHRONICLE_BTNS  = true,
	MERIT_CARD_BTNS = true,
	DUHU_LOG        = true,
}

-- 查询某个分项是否启用；kind 省略时只问总开关
function HanDebug.On(kind)
	if HanDebug.ENABLE ~= true then return false end
	if kind == nil then return true end
	return HanDebug[kind] ~= false
end
