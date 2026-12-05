--==========================================================================================================================
-- 大汉编年 · 事件弹窗
--
--   职责：显示一条事件（诗名 / 事件 / 诗句 / 出处 / 甲乙方框），
--         等玩家选一个选项后执行效果并记录。
--
--   触发由 HanEventsTrigger 负责（它决定什么时候把事件推给本文件），
--   本文件只处理「显示 → 选择 → 生效 → 记录」。
--==========================================================================================================================
include("InstanceManager")
include("HanCivGate")
include("HanChronicleData")
include("HanEventsData")
include("HanEventsEffects")
-- 触发器放在弹窗同一 Context 里：它推事件时用的 LuaEvents.HanEvents_Show
-- 由本文件的监听器接收，两者必须活在同一个 Lua state。
include("HanEventsTrigger")

local g_EventId = nil       -- 当前显示的事件 ID
local g_Open = false
local g_TimerHeld = false
local g_FirstShown = false

-- 前向声明：Chosen 会调用 Hide，而 Hide 在后面才赋值
local Hide

local function T(k, ...)
	if Locale and Locale.ConvertTextKey then
		return Locale.ConvertTextKey(k, ...)
	end
	return k
end

local function P()
	return Players[Game.GetActivePlayer()]
end

-- 文本键按 "TXT_KEY_HAN_EVT_<ID><后缀>" 拼接。
-- 前缀拆成两段写，避免静态检查把半截键名当成一个完整但未定义的键。
local TXT_PREFIX = "TXT_KEY_" .. "HAN_EVT_"

local function K(prefix, id)
	return TXT_PREFIX .. id .. prefix
end

--==========================================================================================================================
-- 显示
--==========================================================================================================================
local function SetOption(slot, phraseKey, effectText, selectable)
	local btn = Controls["Option" .. slot]
	local tag = Controls["Option" .. slot .. "Tag"]
	local ph = Controls["Option" .. slot .. "Phrase"]
	local ef = Controls["Option" .. slot .. "Effect"]
	local lock = Controls["Lock" .. slot]
	local lockTxt = Controls["Lock" .. slot .. "Text"]

	tag:SetText(slot == "A" and T("TXT_KEY_HAN_EVT_TAG_A") or T("TXT_KEY_HAN_EVT_TAG_B"))
	ph:SetText(T(phraseKey))
	ef:SetText(effectText)

	if selectable then
		btn:SetHide(false)
		lock:SetHide(true)
		ph:SetColor(Vector4(0.89, 0.84, 0.71, 1), 0)
		ef:SetColor(Vector4(0.59, 0.56, 0.47, 1), 0)
	else
		-- 不可选：整块压暗 + 显示「尚不可用」
		btn:SetHide(false)
		lock:SetHide(false)
		lockTxt:SetText(T("TXT_KEY_HAN_EVT_LOCKED"))
	end
end

local function Render(id)
	local ev = HanEventsData.Get(id)
	if not ev then return false end
	g_EventId = id

	Controls.EventImage:SetTexture(ev.img)

	Controls.PoemNameLabel:SetText(T(K("_POEMNAME", id)))
	Controls.EventTitleLabel:SetText(T(K("_TITLE", id)) .. "　·　"
		.. T("TXT_KEY_HAN_EVT_CAPTION"))

	local poem = T(K("_POEM", id))
	local src = T(K("_SRC", id))
	Controls.PoemLabel:SetText(poem)
	Controls.SourceLabel:SetText("—— " .. src .. " ——")

	SetOption("A", K("_A_PHRASE", id), T(K("_A", id)),
		HanEventsEffects.IsSelectable(ev.a))
	SetOption("B", K("_B_PHRASE", id), T(K("_B", id)),
		HanEventsEffects.IsSelectable(ev.b))

	-- 提前达成提示：事件已达成触发条件但纪年未到
	local early = HanEventsData.CurrentEra() < ev.era
	if early then
		Controls.EarlyHint:SetText(T("TXT_KEY_HAN_EVT_EARLY"))
		Controls.EarlyHint:SetHide(false)
	else
		Controls.EarlyHint:SetHide(true)
	end

	return true
end

--==========================================================================================================================
-- 选择 → 生效 → 记录
--==========================================================================================================================
local function Chosen(opt)
	local id = g_EventId
	if not id then return end
	local ev = HanEventsData.Get(id)
	if not ev then return end

	local eff = (opt == 1) and ev.a or ev.b
	local ok = HanEventsEffects.Apply(eff)

	if not ok then
		-- 不可选的效果（宝物未实装）：不记录，让玩家选另一项
		print("[Han] Events: 选项不可用 " .. tostring(eff))
		return
	end

	-- 记录
	local done = HanEventsData.GetDone()
	done[id] = { opt = opt, turn = Game.GetGameTurn() }
	HanEventsData.SaveDone(done)
	HanEventsData.Dequeue(id)

	-- 提前达成：额外给该纪年进度 +1
	if HanEventsData.CurrentEra() < ev.era then
		pcall(function() HanChronicleData.AddWarPoints(1) end)
	end

	print(string.format("[Han] Event %s 选 %s", id, opt == 1 and "甲" or "乙"))
	LuaEvents.HanEvents_Chosen(id, opt)

	Hide()
end

--==========================================================================================================================
-- 打开 / 关闭
--==========================================================================================================================
-- 对外暴露为全局：其他 Context 与离线测试需要能关掉弹窗。
-- （Context 内的 local 函数在测试桩里不可见）
function HideEventPopup()
	if not g_Open then return end
	UIManager:DequeuePopup(ContextPtr)
	if g_TimerHeld and UI.decTurnTimerSemaphore then
		UI.decTurnTimerSemaphore()
		g_TimerHeld = false
	end
	g_Open = false
	ContextPtr:SetHide(true)
	pcall(function() LuaEvents.HanOverlayVisibility("event", false) end)
end
Hide = HideEventPopup

function Show(id)
	if g_Open then return end
	if not Render(id) then return end

	ContextPtr:SetHide(false)
	UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost)
	if UI.incTurnTimerSemaphore then
		UI.incTurnTimerSemaphore()
		g_TimerHeld = true
	end
	g_Open = true
	pcall(function() LuaEvents.HanOverlayVisibility("event", true) end)

	if not g_FirstShown then
		g_FirstShown = true
		print("[Han] EventPopup visible")
	end
	print("[Han] Event shown: " .. tostring(id))
end

--==========================================================================================================================
-- 事件绑定
--==========================================================================================================================
Controls.OptionA:RegisterCallback(Mouse.eLClick, function() Chosen(1) end)
Controls.OptionB:RegisterCallback(Mouse.eLClick, function() Chosen(2) end)

function InputHandler(uiMsg, wParam, lParam)
	if uiMsg == KeyEvents.KeyDown and wParam == Keys.VK_ESCAPE then
		-- 事件必须选一项才能关闭，Esc 不生效
		return true
	end
end
ContextPtr:SetInputHandler(InputHandler)

-- 外部推入
LuaEvents.HanEvents_Show.Add(function(id) Show(id) end)

-- 编年数据变化时若正打开则重绘
LuaEvents.HanChronicle_Updated.Add(function()
	if g_Open and g_EventId then Render(g_EventId) end
end)

Events.SerialEventEnterCityScreen.Add(Hide)

ContextPtr:SetHide(true)
print("[Han] EventPopup loaded")
