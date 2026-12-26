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
-- IconHookup 由 IconSupport 提供（照 Han_HistEvents 的做法，用来填顶部徽记）
include("IconSupport")
include("HanCivGate")
include("HanChronicleData")
include("HanRelics")
include("HanEventsData")
include("HanEventsEffects")
-- 触发器放在弹窗同一 Context 里：它推事件时用的 LuaEvents.HanEvents_Show
-- 由本文件的监听器接收，两者必须活在同一个 Lua state。
include("HanEventsTrigger")

local g_EventId = nil       -- 当前显示的事件 ID
local g_Open = false
local g_SkipLogged = nil    -- 上一次打印「已有弹窗」的事件 id（日志节流用）
local g_TimerHeld = false
local g_FirstShown = false

-- 前向声明：Chosen 会调用 Hide，而 Hide 在后面才赋值
local Hide
local g_EventLocale = "zh_CN"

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

-- 文字贴图按当前语言选择（生成脚本 tools/gen_han_popup_images.py）。
-- 不依赖 Locale.GetCurrentLanguage 的返回格式：用本模组自己的标题翻译判断。
local function CurrentEventLocale()
	local s = T("TXT_KEY_HAN_EVT_JY2_TITLE")
	if type(s) == "string" then
		if s:find("東方朔", 1, true) then return "zh_Hant_HK" end
		if s:find("东方朔", 1, true) then return "zh_CN" end
	end
	return "en_US"
end

local function EventTexture(id, suffix)
	return string.format("HanEvtT_%s_%s_%s.dds", g_EventLocale, id, suffix)
end

--==========================================================================================================================
-- 显示
--
--   只用工程内两个已能正常工作的弹窗（Han_HistEvents / HanEraChangePopup）
--   用过的控件方法：SetText / SetTexture / SetHide / IsHidden /
--   RegisterCallback / SetToolTipString。
--   另外两点经验：
--     · 不用 Label:SetColor(Vector4(...))——全工程没有先例；灰字改用独立 Label 显隐
--     · 每一步单独 pcall，某一项失败只跳过它并记下行号，不许整条事件渲染失败
--==========================================================================================================================
local g_Step = "?"

local function Try(name, fn, ...)
	g_Step = name
	local ok, err = pcall(fn, ...)
	if not ok then
		print("[Han] Events: 步骤失败 [" .. name .. "] " .. tostring(err))
	end
	return ok
end

-- 把文本里的 {N} 换成该选项的实际给量。
-- 动态量（政策成本 / 科技成本 / 首都人口 / 时代）只能运行时算，
-- 所以文本里留占位符，这里用 HanEventsEffects.Preview 填入。
local function FillAmount(text, eff)
	-- 占位符用 #N# 而不是 {N}：
	--   Civ5 的 Locale.ConvertTextKey 会把 {..} 当参数占位符剥掉，
	--   {N} 传进来时只剩字母 N，gsub 就匹配不到了。
	if not text or not text:find("#N#", 1, true) then return text end
	local n = nil
	local ok, v = pcall(function() return HanEventsEffects.Preview(eff) end)
	if ok and v then n = v end
	return (text:gsub("#N#", tostring(n or "?")))
end

local function SetOption(slot, id, selectable, tipKey, eff)
	local ph   = Controls["Option" .. slot .. "Phrase"]
	local lock = Controls["Option" .. slot .. "Lock"]
	local btn  = Controls["Option" .. slot]

	if ph == nil or lock == nil then
		print("[Han] Events: 控件缺失 Option" .. tostring(slot))
		return
	end

	-- 选项文字是预烘焙透明图，不再调用 Label:SetText / 任何 Font。
	local key = string.lower(slot)
	if selectable then
		Try("phraseTex" .. slot, function() ph:SetTexture(EventTexture(id, key)) end)
		Try("phraseShow" .. slot, function() ph:SetHide(false) end)
		Try("lockHide" .. slot, function() lock:SetHide(true) end)
	else
		-- 不可用：灰字图（短语 + 尚不可用）盖在同一位置
		Try("lockTex" .. slot, function() lock:SetTexture(EventTexture(id, key .. "lock")) end)
		Try("lockShow" .. slot, function() lock:SetHide(false) end)
		Try("phraseHide" .. slot, function() ph:SetHide(true) end)
	end

	-- 效果仍在原版 tooltip 里（引擎全局 ToolTip 字体，不属于弹窗正文贴图）。
	Try("tip" .. slot, function()
		if btn and btn.SetToolTipString then
			btn:SetToolTipString(FillAmount(T(tipKey), eff))
		end
	end)
end

-- 其余控件（分隔线/甲乙/提前达成提示/面板）固定排布；正文图位置由 XML 固定
local function ApplyLayout()
	local sourceTop = 318
	local dividerTop = sourceTop + 18 + 8
	local optionA = dividerTop + 12
	local optionB = optionA + 34 + 12
	-- 提前达成提示已移到面板外正下方（见 HanEvents.xml），面板内只到乙按钮。
	-- 底部留白必须给足：Grid9DetailFive140 的底框（70px 切片区）会向面板内侵入，
	-- 恢复到最初定稿的 58px 底部留白（panelH 494），乙按钮才不会压到底框；
	-- 不要再按「按钮底 + 34」去压缩面板高度（实测压到 470 后乙按钮直接贴住/盖住底框）。
	local BOTTOM_PAD = 58
	local panelH = optionB + 34 + BOTTOM_PAD

	local function Move(ctrl, y)
		if ctrl ~= nil then ctrl:SetOffsetVal(0, y) end
	end
	Move(Controls.Divider, dividerTop)
	Move(Controls.OptionA, optionA)
	Move(Controls.OptionB, optionB)
	-- EarlyHint 是 Context 下的独立 Image（Anchor C,C，高 20）：
	-- 面板底边 = 屏幕中心 + panelH/2；提示行顶边 = 中心 + offset - 10。
	-- 要求「顶边 - 面板底边 = 10px」→ offset = panelH/2 + 20。
	if Controls.EarlyHint ~= nil then
		Controls.EarlyHint:SetOffsetVal(0, panelH / 2 + 20)
	end
	if Controls.Panel ~= nil then
		Controls.Panel:SetSizeVal(560, panelH)
	end
end

local function Render(id)
	local ev = HanEventsData.Get(id)
	if not ev then
		print("[Han] Events: 找不到事件 " .. tostring(id)
			.. "（已加载 " .. tostring(HanEventsData.COUNT) .. " 条）")
		return false
	end
	g_EventId = id
	g_EventLocale = CurrentEventLocale()

	local tPoemName = T(K("_POEMNAME", id))
	local tTitle    = T(K("_TITLE", id))
	local tSrc      = T(K("_SRC", id))

	Try("image", function() Controls.EventImage:SetTexture(ev.img) end)
	-- 诗名 / 正文（副标+纪名、两行诗句、出处） / 提前提示：全部预烘焙透明贴图
	Try("poemname", function()
		Controls.PoemNameLabel:SetTexture(string.format("HanEvtT_%s_name_%s.dds", g_EventLocale, id))
	end)
	Try("body", function() Controls.BodyImage:SetTexture(EventTexture(id, "body")) end)
	-- 弹窗不再显示触发条件（条件统一在总览的纪事长卷里查看）
	Try("layout", function() ApplyLayout() end)

	SetOption("A", id, HanEventsEffects.IsSelectable(ev.a), K("_A_TIP", id), ev.a)
	SetOption("B", id, HanEventsEffects.IsSelectable(ev.b), K("_B_TIP", id), ev.b)

	-- 提前达成提示：事件已达成触发条件但纪年未到
	local early = HanEventsData.CurrentEra() < ev.era
	Try("early", function()
		if early then
			Controls.EarlyHint:SetTexture(string.format("HanEvtT_%s_early.dds", g_EventLocale))
			Controls.EarlyHint:SetHide(false)
		else
			Controls.EarlyHint:SetHide(true)
		end
	end)

	-- 顶部徽记：用【文明彩色图标】，不是领袖头像、也不用 Alpha 图集。
	-- 本文明在 Civilizations 表里是 IconAtlas = 'SP_HAN_ATLAS'（Han_IconAtlas064.dds 等），
	-- AlphaIconAtlas 是单色剪影版，用在这里会变成灰白云纹。
	Try("icon", function()
		local p = Players[Game.GetActivePlayer()]
		local civ = GameInfo.Civilizations[p:GetCivilizationType()]
		if civ and IconHookup and civ.PortraitIndex ~= nil then
			IconHookup(civ.PortraitIndex, 64, civ.IconAtlas, Controls.CivIconBG)
		end
	end)

	print(string.format("[Han] Event render %s tex=%s poem='%s' title='%s' src='%s'",
		id, tostring(ev.img), tostring(tPoemName), tostring(tTitle), tostring(tSrc)))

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

	-- 不可选的效果（宝物未实装）：忽略这次点击，弹窗留着让玩家选另一项。
	-- 判定用 IsSelectable，而不是事后看 Apply 的返回值——
	-- 后者会把「效果执行失败」也当成不可选，导致选项点不动、弹窗卡死
	-- （战功选项就是这么卡住的）。
	if not HanEventsEffects.IsSelectable(eff) then
		print("[Han] Events: 该选项不可用 " .. tostring(eff))
		return
	end

	local okApply, applied = pcall(HanEventsEffects.Apply, eff)
	if not (okApply and applied) then
		print("[Han] Events: 选项结算失败 " .. tostring(id) .. " / " .. tostring(opt))
		return
	end

	print(string.format("[Han] Event %s 选 %s", id, opt == 1 and "甲" or "乙"))
	LuaEvents.HanEvents_Chosen(id, opt)

	Hide(true)      -- 接力：队列里还有就直接弹下一条
end

--==========================================================================================================================
-- 打开 / 关闭
--==========================================================================================================================
-- 对外暴露为全局：其他 Context 与离线测试需要能关掉弹窗。
-- （Context 内的 local 函数在测试桩里不可见）
-- bChain = true 时，关闭后自动接上队列里的下一条。
--   只有「选项已确认」才传 true；按 Esc 关闭不接力（玩家主动中断），
--   队列保留，等下一次 CheckAll 再弹。
function HideEventPopup(bChain)
	if not g_Open then return end
	UIManager:DequeuePopup(ContextPtr)
	if g_TimerHeld and UI.decTurnTimerSemaphore then
		UI.decTurnTimerSemaphore()
		g_TimerHeld = false
	end
	g_Open = false
	g_SkipLogged = nil
	ContextPtr:SetHide(true)
	pcall(function() LuaEvents.HanOverlayVisibility("event", false) end)

	-- 纪年跳级/多条同时达成时，CheckAll 会一次入队多条；
	-- 若不在这里接上，要等下一个游戏事件（可能很久）才弹下一条。
	if bChain and HanEventsTrigger and HanEventsTrigger.ShowQueued then
		pcall(function() HanEventsTrigger.ShowQueued() end)
	end
end
Hide = HideEventPopup

function Show(id)
	-- 只有当前人类汉玩家才弹事件窗（避免 AI 汉或其它文明的玩家误弹）
	local active = Players[Game.GetActivePlayer()]
	if not active or not active:IsHuman() or not HanCiv.IsHan(active) then
		return
	end
	print("[Han] Event show-request: " .. tostring(id)
		.. " open=" .. tostring(g_Open)
		.. " hidden=" .. tostring(ContextPtr and ContextPtr:IsHidden()))

	-- g_Open 可能是「僵尸」：上次 Show 置了 true，但弹窗被别的途径关掉
	-- （切城市、UIManager 出队、Esc…），此后所有 Show 都会在这里提前 return，
	-- 表现为「永远不弹窗」。用 Context 的真实可见性纠正。
	if g_Open and ContextPtr and ContextPtr:IsHidden() then
		print("[Han] Event: 修正残留 g_Open")
		g_Open = false
		if g_TimerHeld and UI.decTurnTimerSemaphore then
			UI.decTurnTimerSemaphore()
			g_TimerHeld = false
		end
	end

	if g_Open then
		-- 日志节流：CheckAll 由 10 个游戏事件驱动（单位创建、击杀、建城……），
		-- 弹窗开着时它们都会走到这里，每次打印会刷屏（实测一帧 73 行）。
		-- 同一 id 只记一次，Show 成功时重置。
		if g_SkipLogged ~= id then
			g_SkipLogged = id
			print("[Han] Event: 已有弹窗，跳过 " .. tostring(id))
		end
		return
	end

	-- 渲染失败必须直接放弃：若在 QueuePopup / incTurnTimerSemaphore 之后再抛错，
	-- 回合计时器信号量不会被释放，游戏会卡在「等待弹窗」而锁死。
	-- 只跑一次，失败时用 xpcall 的 handler 拿到真实错误文本。
	-- 注意：Lua 5.1 的 xpcall 只接受 (f, handler)，不接受额外参数
	-- （传参是 Lua 5.2 才加的）。直接写 xpcall(Render, h, id) 会让 Render 收到 nil，
	-- 表现为「找不到事件 nil」，弹窗永远是空框。必须用闭包把参数带进去。
	--
	-- 处理器本身必须绝不出错：游戏沙箱里没有 debug 库，
	-- 之前用 debug.traceback 导致处理器自己抛错，日志只剩 "error in error handling"，
	-- 真正的渲染错误反而看不到。
	local ok, ret = xpcall(function() return Render(id) end, function(e)
		return tostring(e)
	end)
	if not ok then
		print("[Han] Events: 渲染异常 " .. tostring(id))
		print("[Han] Events: " .. tostring(ret))
		-- 有 debug 库时再补一条调用栈；没有就跳过，绝不让它影响主流程
		pcall(function()
			if debug and debug.traceback then
				print("[Han] Events: " .. tostring(debug.traceback("", 2)))
			end
		end)
		return
	end
	if ret == false then
		-- Render 返回 false 表示「这条事件不存在」，此时绝不能弹空框
		print("[Han] Events: 渲染未成功，放弃弹出 " .. tostring(id))
		return
	end

	ContextPtr:SetHide(false)
	UIManager:QueuePopup(ContextPtr, PopupPriority.InGameUtmost)
	-- 弹窗出现：用「通知」那一档轻提示音。
	-- 放在 QueuePopup 之后，确保是「真的弹出来了」才响。
	pcall(function() Events.AudioPlay2DSound("AS2D_INTERFACE_NOTIFICATION") end)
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

-- 外部推入。不要在这里 pcall 吞掉错误——Show 内部已经对渲染做了 xpcall，
-- 外层再包一层只会把真实异常藏起来（排查时表现为「什么都不发生」）。
LuaEvents.HanEvents_Show.Add(function(id) Show(id) end)
print("[Han] EventPopup listener registered")

if GameEvents and GameEvents.PlayerModEventQueued then
	GameEvents.PlayerModEventQueued.Add(function(iPlayer, sType)
		if iPlayer == Game.GetActivePlayer() then
			Show(sType)
		end
	end)
end

-- 编年数据变化时若正打开则重绘
LuaEvents.HanChronicle_Updated.Add(function()
	if g_Open and g_EventId then Render(g_EventId) end
end)

Events.SerialEventEnterCityScreen.Add(Hide)

ContextPtr:SetHide(true)
print("[Han] EventPopup loaded")
