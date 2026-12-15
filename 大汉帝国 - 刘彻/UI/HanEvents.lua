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
include("HanEventsDebug")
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

local function SetOption(slot, phraseKey, selectable, tipKey, eff)
	local ph   = Controls["Option" .. slot .. "Phrase"]
	local lock = Controls["Option" .. slot .. "Lock"]
	local btn  = Controls["Option" .. slot]

	if ph == nil or lock == nil then
		print("[Han] Events: 控件缺失 Option" .. tostring(slot))
		return
	end

	local phrase = FillAmount(T(phraseKey), eff)

	Try("phrase" .. slot, function() ph:SetText(phrase) end)

	if selectable then
		Try("phraseShow" .. slot, function() ph:SetHide(false) end)
		Try("lockHide" .. slot, function() lock:SetHide(true) end)
	else
		-- 不可用：灰字盖在同一位置
		Try("lockText" .. slot, function()
			lock:SetText(phrase .. "　" .. T("TXT_KEY_HAN_EVT_LOCKED"))
		end)
		Try("lockShow" .. slot, function() lock:SetHide(false) end)
		Try("phraseHide" .. slot, function() ph:SetHide(true) end)
	end

	-- 效果只在 tooltip：短语 + 换行 + 效果（含 [ICON_x] 与数值）
	Try("tip" .. slot, function()
		if btn and btn.SetToolTipString then
			btn:SetToolTipString(FillAmount(T(tipKey), eff))
		end
	end)
end

-- 诗句固定两行（中英文都是），一行一个 Label（见 XML 注释），行高 22。
local POEM_LINE_H = 22
local POEM_LINES = 2

-- 按 [NEWLINE] 拆行写入 PoemLine1/2。
--   文本一律按两行写；万一有多余断行，用空格并进第二行，避免溢出。
local function FillPoem(tPoem)
	local lines = {}
	local s = tPoem or ""
	while true do
		local p = s:find("[NEWLINE]", 1, true)
		if not p then
			lines[#lines + 1] = s
			break
		end
		lines[#lines + 1] = s:sub(1, p - 1)
		s = s:sub(p + 9)
	end
	if #lines > POEM_LINES then
		local extra = {}
		for i = POEM_LINES + 1, #lines do extra[#extra + 1] = lines[i] end
		lines[POEM_LINES] = lines[POEM_LINES] .. " " .. table.concat(extra, " ")
	end
	for i = 1, POEM_LINES do
		local ctrl = Controls["PoemLine" .. i]
		if ctrl ~= nil then
			local v = lines[i]
			if v ~= nil and v ~= "" then
				ctrl:SetText(v)
				ctrl:SetHide(false)
			else
				ctrl:SetText("")
				ctrl:SetHide(true)
			end
		end
	end
end

-- 其余控件（出处/分隔线/甲乙/提前达成提示/面板）按固定两行诗句排布
local function ApplyLayout()
	local poemH = POEM_LINES * POEM_LINE_H
	local sourceTop = 268 + poemH + 6
	local dividerTop = sourceTop + 18 + 8
	local optionA = dividerTop + 12
	local optionB = optionA + 34 + 12
	local earlyTop = optionB + 34 + 6
	-- 底部留白：面板下沿是带厚框的 Grid9DetailFive140，20px 视觉上会贴着
	-- 乙按钮/提示行，改成 34px 留出呼吸空间。
	local panelH = earlyTop + 18 + 34

	local function Move(ctrl, y)
		if ctrl ~= nil then ctrl:SetOffsetVal(0, y) end
	end
	if Controls.PoemBox ~= nil then
		Controls.PoemBox:SetSizeVal(440, poemH)
	end
	Move(Controls.SourceLabel, sourceTop)
	Move(Controls.Divider, dividerTop)
	Move(Controls.OptionA, optionA)
	Move(Controls.OptionB, optionB)
	Move(Controls.EarlyHint, earlyTop)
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

	local tPoemName = T(K("_POEMNAME", id))
	local tTitle    = T(K("_TITLE", id))
	local tPoem     = T(K("_POEM", id))
	local tSrc      = T(K("_SRC", id))
	-- 副标题：事件名 · 纪名
	-- 纪名优先取 XML 的 TXT_KEY_HAN_EVT_<id>_ERA；取不到再退回数据层的纪年表，
	-- 这样正常运行时文本全走 XML，Lua 里的中文只在异常时兜底。
	local tEra = ""
	local okEra, vEra = pcall(function() return T(K("_ERA", id)) end)
	if okEra and vEra and vEra ~= "" and vEra ~= K("_ERA", id) then
		tEra = vEra
	else
		tEra = HanEventsData.EraName(ev.era) or ""
	end

	Try("image", function() Controls.EventImage:SetTexture(ev.img) end)
	Try("poemname", function() Controls.PoemNameLabel:SetText(tPoemName) end)
	Try("title", function()
		Controls.EventTitleLabel:SetText(tTitle .. "　·　" .. tEra)
	end)
	Try("poem", function() FillPoem(tPoem) end)
	Try("source", function() Controls.SourceLabel:SetText("—— " .. tSrc .. " ——") end)
	-- 弹窗不再显示触发条件（条件统一在总览的纪事长卷里查看）
	Try("layout", function() ApplyLayout() end)

	SetOption("A", K("_A_PHRASE", id),
		HanEventsEffects.IsSelectable(ev.a), K("_A_TIP", id), ev.a)
	SetOption("B", K("_B_PHRASE", id),
		HanEventsEffects.IsSelectable(ev.b), K("_B_TIP", id), ev.b)

	-- 提前达成提示：事件已达成触发条件但纪年未到
	local early = HanEventsData.CurrentEra() < ev.era
	Try("early", function()
		if early then
			Controls.EarlyHint:SetText(T("TXT_KEY_HAN_EVT_EARLY"))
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

	local okApply, errApply = pcall(HanEventsEffects.Apply, eff)
	if not (okApply and errApply) then
		-- 只记日志，不阻断：玩家已经做了选择，卡在弹窗上比少发一次收益更糟
		print("[Han] Events: 效果执行未成功（仍记录并关闭） "
			.. tostring(eff) .. " / " .. tostring(errApply))
	end

	-- 记录
	local done = HanEventsData.GetDone()
	done[id] = { opt = opt, turn = Game.GetGameTurn() }
	HanEventsData.SaveDone(done)
	HanEventsData.Dequeue(id)

	-- 事功：完成一次历史事件 +1；提前达成（当前纪年低于该事件所属纪年）再 +1。
	-- 旧版只有提前达成才给，导致 SVC_EVENT 上限 20 几乎永远摸不到，
	-- 界面「历史事件」一行恒为 0。现在先判定再记录，年表存的是真实值。
	local early = (HanEventsData.CurrentEra() < ev.era)
	local pts = 0
	if HanChronicleData.AddCounter("SVC_EVENT", 1) then pts = pts + 1 end
	if early then
		if HanChronicleData.AddCounter("SVC_EVENT", 1) then pts = pts + 1 end
	end

	-- 年表：记下这次事件（含回合、纪年与实际功勋），供纪事长卷按序展示
	pcall(function() HanChronicleData.AddEventLog(id, pts) end)

	print(string.format("[Han] Event %s 选 %s", id, opt == 1 and "甲" or "乙"))
	LuaEvents.HanEvents_Chosen(id, opt)

	Hide(true)      -- 接力：队列里还有就直接弹下一条

	-- 调试：连点浏览下一条未完成事件
	if HanEventsDebug and HanEventsDebug.ENABLE and HanEventsDebug.CHAIN then
		pcall(function()
			local nextId = HanEventsTrigger.ShowFirstUnfinished()
			if nextId then
				print("[Han] DEBUG chain -> " .. nextId)
				Show(nextId)
			end
		end)
	end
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

-- 调试：外部可 FireLuaEvent("HanEvents_DebugShow", "JY1") 直接调出任意一条
LuaEvents.HanEvents_DebugShow.Add(function(id)
	if id and id ~= "" then Show(id) end
end)

-- 编年数据变化时若正打开则重绘
LuaEvents.HanChronicle_Updated.Add(function()
	if g_Open and g_EventId then Render(g_EventId) end
end)

Events.SerialEventEnterCityScreen.Add(Hide)

--==========================================================================================================================
-- 调试入口
--==========================================================================================================================
-- 进游戏后按配置弹事件，不必等触发条件，便于验证弹窗与配图。
-- 挂三个入口是因为读档、进城、换回合都可能绕过其中之一。
-- 三个开关都关闭时这里完全不动作，也不打日志——默认行为就该是「什么都不发生」，
-- 由玩家点「测」按钮或真实条件触发来决定何时弹。
local g_DebugTried = false

local function DebugKick(reason)
	local D = HanEventsDebug
	if not (D and D.ENABLE) then return end

	local wantForce = (D.FORCE_ID and D.FORCE_ID ~= "")
	local wantAll = D.SHOW_ALL
	if not (wantForce or wantAll) then return end     -- 未配置：静默返回
	if g_DebugTried then return end

	g_DebugTried = true
	print("[Han] DEBUG kick (" .. tostring(reason) .. ")")

	if wantForce then
		print("[Han] DEBUG force show " .. D.FORCE_ID)
		Show(D.FORCE_ID)
	elseif wantAll then
		local id = HanEventsTrigger.ShowFirstUnfinished()
		print("[Han] DEBUG show all -> " .. tostring(id))
	end
end

Events.LoadScreenClose.Add(function() pcall(DebugKick, "loadscreen") end)
Events.ActivePlayerTurnStart.Add(function() pcall(DebugKick, "turnstart") end)
Events.GameplaySetActivePlayer.Add(function() pcall(DebugKick, "setplayer") end)

--==========================================================================================================================
-- 调试：常驻按钮的两个动作
--==========================================================================================================================
local g_DebugIdx = 0

-- 调出下一条未完成事件；全部完成则从头再走一遍（调试用，不影响正常触发）
function DebugNextEvent()
	if g_Open then HideEventPopup() end

	local list = HanEventsData.LIST
	local n = #list
	if n == 0 then return nil end

	for _ = 1, n do
		g_DebugIdx = g_DebugIdx % n + 1
		local ev = list[g_DebugIdx]
		if not HanEventsData.IsDone(ev.id) then
			print("[Han] DEBUG next -> " .. ev.id)
			Show(ev.id)
			return ev.id
		end
	end

	-- 全部完成了：从头重放，方便反复看版式
	g_DebugIdx = 0
	HanEventsData.SaveDone({})
	print("[Han] DEBUG 全部已完成，已清空记录从头开始")
	g_DebugIdx = 1
	local ev = list[1]
	Show(ev.id)
	return ev.id
end

function DebugResetEvents()
	if g_Open then HideEventPopup() end
	HanEventsData.SaveDone({})
	HanEventsData.SaveQueue({})
	HanEventsData.SaveVars({})
	pcall(function() HanEventsTrigger.ReloadVars() end)
	g_DebugIdx = 0
	print("[Han] DEBUG 事件记录已清空")
end

LuaEvents.HanEvents_DebugNext.Add(function() pcall(DebugNextEvent) end)
LuaEvents.HanEvents_DebugReset.Add(function() pcall(DebugResetEvents) end)

ContextPtr:SetHide(true)
print("[Han] EventPopup loaded")
