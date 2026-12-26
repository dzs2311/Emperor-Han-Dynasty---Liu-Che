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
-- 高清字体版准入探针（由 tools/gen_han_popup_images.py 生成）：弹窗 Text 轨可能
-- 用到的全部非 ASCII 码点。只有已安装的烘焙字体真的覆盖它们，才允许渲染原版 Label。
include("HanEvtProbe")

local g_FontGateOk = false
local g_FontGateReason = "not checked"
local g_FontGateWarned = nil

local function GateReadText(path)
	if not (io and io.open) then return nil end
	local f = io.open(path, "rb")
	if not f then return nil end
	local ok, data = pcall(function() return f:read("*a") end)
	f:close()
	if ok and type(data) == "string" then return data end
	return nil
end

local function GateFileExists(path)
	if not (io and io.open) then return false end
	local f = io.open(path, "rb")
	if f then f:close(); return true end
	return false
end

local function GateIsChineseLocale()
	local ok, text = pcall(function()
		return Locale.ConvertTextKey("TXT_KEY_HAN_EVT_JY2_TITLE")
	end)
	return ok and type(text) == "string" and text:find("[\128-\255]") ~= nil
end

-- 字体文件必须同时有对应样式层，并且含全部弹窗非 ASCII 字形
local function GateFontCovers(xml, styleName)
	if type(xml) ~= "string" or #xml < 1024 then return false end
	if not xml:find('name="' .. styleName .. '"', 1, true) then return false end
	local have = {}
	for n in xml:gmatch('ch="(%d+)"') do
		have[tonumber(n)] = true
	end
	for n in HanEvtGlyphProbe:gmatch("%d+") do
		if not have[tonumber(n)] then return false end
	end
	return true
end

-- 一个候选字体目录必须让 14/16/20 三个实际绘制实例全部达标。
-- requireProxy=true 的 UIScale 目录只有在 msimg32.dll 代理实际存在时才算数；
-- 仅把字体文件解压出来但代理未启用，引擎仍会用原版字体，因此不能放行。
local function GateCheckFontDir(dir, requireProxy)
	if requireProxy then
		if not (GateFileExists("msimg32.dll") or GateFileExists("../msimg32.dll")) then
			return false, "UIScale files present but msimg32.dll proxy not found"
		end
	end
	local need = {
		{ "TwCenMT14.ggxml", "Shadow" },
		{ "TwCenMT16.ggxml", "Shadow" },
		{ "TwCenMT20.ggxml", "SoftShadow" },
	}
	for _, item in ipairs(need) do
		local xml = GateReadText(dir .. item[1])
		if not xml then return false, "missing " .. dir .. item[1] end
		if not GateFontCovers(xml, item[2]) then
			return false, dir .. item[1] .. " lacks complete Chinese glyphs or " .. item[2] .. " style"
		end
	end
	return true, "complete baked CJK fonts in " .. dir
end

local function GateDecide()
	if not GateIsChineseLocale() then
		return true, "non-Chinese locale; original TwCenMT has baked Latin glyphs"
	end
	if type(HanEvtGlyphProbe) ~= "string" or #HanEvtGlyphProbe < 10 then
		return false, "font probe missing"
	end
	if not (io and io.open) then
		return false, "io unavailable"
	end
	local candidates = {
		{ "UIScale/Fonts/x2/Assets/UI/Fonts/Tw Cent MT/", true },
		{ "UIScale\\Fonts\\x2\\Assets\\UI\\Fonts\\Tw Cent MT\\", true },
		{ "../UIScale/Fonts/x2/Assets/UI/Fonts/Tw Cent MT/", true },
		{ "..\\UIScale\\Fonts\\x2\\Assets\\UI\\Fonts\\Tw Cent MT\\", true },
		{ "Assets/UI/Fonts/Tw Cent MT/", false },
		{ "Assets\\UI\\Fonts\\Tw Cent MT\\", false },
	}
	local last = "no baked CJK font directory readable"
	local proxyReason = nil
	for _, item in ipairs(candidates) do
		local ok, reason = GateCheckFontDir(item[1], item[2])
		if ok then return true, reason end
		if item[2] and type(reason) == "string" and reason:find("msimg32", 1, true) then
			proxyReason = reason
		end
		last = reason
	end
	return false, proxyReason or last
end

do
	local ok, passed, reason = pcall(GateDecide)
	if ok and passed then
		g_FontGateOk = true
		g_FontGateReason = tostring(reason)
	else
		g_FontGateOk = false
		g_FontGateReason = ok and tostring(reason) or ("gate error: " .. tostring(passed))
	end
	print("[Han] EventPopup font-gate: " .. (g_FontGateOk and "OK" or "BLOCKED")
		.. " (" .. g_FontGateReason .. ")")
end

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
	-- 提前达成提示已移到面板外正下方（见 HanEvents.xml），面板内只到乙按钮。
	-- 底部留白必须给足：Grid9DetailFive140 的底框（70px 切片区）会向面板内侵入，
	-- 恢复到最初定稿的 58px 底部留白（panelH 494），乙按钮才不会压到底框；
	-- 不要再按「按钮底 + 34」去压缩面板高度（实测压到 470 后乙按钮直接贴住/盖住底框）。
	local BOTTOM_PAD = 58
	local panelH = optionB + 34 + BOTTOM_PAD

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
	-- EarlyHint 是 Context 下的独立 Label（Anchor C,C，高 20）：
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
	if not g_FontGateOk then
		-- 高清字体版没有兜底贴图：字体不满足时不渲染原版 Label，避免 GDI 字形缓存闪退。
		if g_FontGateWarned ~= id then
			g_FontGateWarned = id
			print("[Han] EventPopup font-gate BLOCKED: " .. g_FontGateReason
				.. "; event popup not shown: " .. tostring(id))
		end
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
