--==========================================================================================================================
-- 大汉编年 · 事件数据层
--
--   职责：53 条事件的静态表 + 存档读写 + 进度计算，不含任何 UI。
--   三个 Context 都会 include 本文件（事件弹窗、纪事长卷、大汉总览），
--   规则集中在此，避免各处各写一套。
--
--   存档格式（玩家 GetScriptData）：
--     HANEVT=id:opt:turn;id:opt:turn;...
--       id   事件 ID（如 "JY1"）
--       opt  1=甲 2=乙
--       turn 触发回合（供长卷排序与显示）
--     HANEVTQ=id;id;...          已触发但未选择（等待玩家确认）
--==========================================================================================================================

HanEventsData = HanEventsData or {}

local E = HanEventsData

-- 纪年表（与编年系统一致，索引从 0 起）
-- 纪年数（11 个）与显示名统一由 HanChronicleData 提供，
-- 这里只保留数量，不再复制中文名。
local ERA_COUNT = 11

--==========================================================================================================================
-- 事件表
--   { id, era, trig, a, b }
--     id    事件 ID（TXT_KEY_HAN_EVT_<id>_* 的后缀）
--     era   纪年在 ERAS 中的索引（0 起）
--     trig  触发条件键（HanEventsTrigger 的 COND 表里判定）
--     a / b 甲乙效果串（HanEventsEffects.Parse 解析执行）
--
--   诗名 / 事件名 / 诗句 / 出处 / 纪名一律在 XML 文本表：
--     TXT_KEY_HAN_EVT_<id>_POEMNAME / _TITLE / _POEM / _SRC / _ERA
--   下面每行上方的中文注释只是便于人工对照，不参与任何逻辑。
--==========================================================================================================================
local T = {
	-- ============ 建元（0）============
	-- JY1 大风起兮日 · 高祖歌大风
	{ id = "JY1", era = 0, trig = "BUILDING_FIRST_MONUMENT",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "treasure", id = "T01" } },
	-- JY2 大隐金门者 · 东方朔上书
	{ id = "JY2", era = 0, trig = "POLICY_FIRST",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "policy", n = 1 } },
	-- JY3 皑如山上雪 · 卓文君当垆
	{ id = "JY3", era = 0, trig = "TRADE_ROUTE_FIRST",
	  a = { y = "gold", n = 80, per = true },
	  b = { y = "culture", n = 20, per = true } },
	-- JY4 日出东南隅 · 罗敷采桑时
	{ id = "JY4", era = 0, trig = "CITY_COUNT_3",
	  a = { y = "food", n = 30, per = true },
	  b = { k = "goldenAge", n = 3 } },
	-- JY5 卫娘发薄时 · 卫子夫为后
	{ id = "JY5", era = 0, trig = "POLICY_FIRST",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "goldenAge", n = 3 } },
	-- JY6 昼短苦夜长 · 淮南王求仙
	{ id = "JY6", era = 0, trig = "BUILDING_FIRST_TEMPLE",
	  a = { y = "faith", n = 50, per = true },
	  b = { k = "goldenAge", n = 3 } },
	-- ============ 元光（1）============
	-- YG1 龙城飞将在 · 李广出雁门
	{ id = "YG1", era = 1, trig = "KILL_10",
	  a = { k = "warPoints", n = 3 },
	  b = { k = "goldenAge", n = 3 } },
	-- YG2 牙璋辞凤阙 · 卫青出上谷
	{ id = "YG2", era = 1, trig = "UNIT_MOUNTED_FIRST",
	  a = { k = "grantPolicy", id = "POLICY_SP_HAN_HIST_EVENT3", label = "六郡良家子" },
	  b = { k = "warPoints", n = 5 } },
	-- YG3 子虚赋初奏 · 相如奏子虚
	{ id = "YG3", era = 1, trig = "BUILDING_FIRST_GARDEN",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "policy", n = 1 } },
	-- YG4 战城南郭北 · 士卒死塞外
	{ id = "YG4", era = 1, trig = "LOSE_3",
	  a = { y = "food", n = 30, per = true },
	  b = { y = "gold", n = 50, per = true } },
	-- ============ 元朔（2）============
	-- YS1 直到夜郎西 · 唐蒙通夜郎
	{ id = "YS1", era = 2, trig = "DECLARE_WAR_ANY",
	  a = { k = "influence", n = 100 },
	  b = { k = "treasure", id = "T06" } },
	-- YS2 无处问张骞 · 张骞初凿空
	{ id = "YS2", era = 2, trig = "ALLY_1",
	  a = { k = "influence", n = 100 },
	  b = { y = "gold", n = 50, per = true } },
	-- YS3 夜半虚前席 · 宣室问鬼神
	{ id = "YS3", era = 2, trig = "BUILDING_FIRST_TEMPLE",
	  a = { y = "faith", n = 50, per = true },
	  b = { k = "goldenAge", n = 3 } },
	-- YS4 十五从军征 · 老兵还故乡
	{ id = "YS4", era = 2, trig = "LOSE_5",
	  a = { y = "culture", n = 50, per = true },
	  b = { y = "food", n = 30, per = true } },
	-- YS5 会稽愚妇轻 · 朱买臣负薪
	{ id = "YS5", era = 2, trig = "BUILDING_FIRST_GRANARY",
	  a = { y = "gold", n = 50, per = true },
	  b = { y = "culture", n = 20, per = true } },
	-- YS6 长安有狭斜 · 推恩令初下
	{ id = "YS6", era = 2, trig = "CITY_COUNT_8",
	  a = { y = "gold", n = 50, per = true },
	  b = { k = "policy", n = 1 } },
	-- ============ 元狩（3）============
	-- YX1 封狼居胥处 · 霍去病出塞
	{ id = "YX1", era = 3, trig = "KILL_25",
	  a = { k = "warPoints", n = 5 },
	  b = { k = "goldenAge", n = 3 } },
	-- YX2 长杨羽猎时 · 上林苑校猎
	{ id = "YX2", era = 3, trig = "BUILDING_FIRST_GARDEN",
	  a = { k = "experience", n = 40 },
	  b = { k = "goldenAge", n = 3 } },
	-- YX3 出东门不顾 · 贫士迫饥寒
	{ id = "YX3", era = 3, trig = "CITY_COUNT_5",
	  a = { y = "food", n = 30, per = true },
	  b = { y = "gold", n = 50, per = true } },
	-- YX4 驱车上东门 · 人生如朝露
	{ id = "YX4", era = 3, trig = "LOSE_ELITE",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "treasure", id = "T08" } },
	-- ============ 元鼎（4）============
	-- YD1 昆明池水功 · 昆明池初成
	{ id = "YD1", era = 4, trig = "CITY_COUNT_7",
	  a = { y = "gold", n = 50, per = true },
	  b = { k = "plots", n = 2 } },
	-- YD2 太液芙蓉开 · 太液池三山
	{ id = "YD2", era = 4, trig = "BUILDING_FIRST_WONDER",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "goldenAge", n = 4 } },
	-- YD3 江南可采莲 · 江南采莲时
	{ id = "YD3", era = 4, trig = "ALLY_3",
	  a = { y = "food", n = 30, per = true },
	  b = { y = "gold", n = 50, per = true } },
	-- YD4 秋风起兮时 · 武帝秋风辞
	{ id = "YD4", era = 4, trig = "TECH_5",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "goldenAge", n = 4 } },
	-- ============ 元封（5）============
	-- YF1 一览众山小 · 封禅泰山礼
	{ id = "YF1", era = 5, trig = "ERA_REACHED_5",
	  a = { k = "goldenAge", n = 4 },
	  b = { k = "treasure", id = "T04" } },
	-- YF2 北方有佳人 · 李延年新声
	{ id = "YF2", era = 5, trig = "ALLY_2",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "treasure", id = "T02" } },
	-- YF3 金屋无人时 · 金屋藏娇事
	{ id = "YF3", era = 5, trig = "POP_CAPITAL_15",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "policy", n = 1 } },
	-- YF4 少壮不努力 · 劝学惜寸阴
	{ id = "YF4", era = 5, trig = "TECH_8",
	  a = { y = "science", n = 50, per = true },
	  b = { k = "policy", n = 1 } },
	-- YF5 盐商十五年 · 盐铁均输法
	{ id = "YF5", era = 5, trig = "GOLD_800",
	  a = { y = "gold", n = 50, per = true },
	  b = { k = "goldenAge", n = 3 } },
	-- ============ 太初（6）============
	-- TC1 天马徕西极 · 汗血马入汉
	{ id = "TC1", era = 6, trig = "RESOURCE_HORSE_3",
	  a = { k = "grantPolicy", id = "POLICY_SP_HAN_HIST_EVENT2", label = "西极天马" },
	  b = { y = "gold", n = 50, per = true } },
	-- TC2 宝鼎出兮时 · 汾阴得宝鼎
	{ id = "TC2", era = 6, trig = "BUILDING_FIRST_TEMPLE",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "treasure", id = "T09" } },
	-- TC3 孔雀东南飞 · 焦刘殉情事
	{ id = "TC3", era = 6, trig = "PEACE_3",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "goldenAge", n = 3 } },
	-- TC4 山无陵乃敢 · 誓言不相负
	{ id = "TC4", era = 6, trig = "ALLY_3_2",
	  a = { k = "influence", n = 100 },
	  b = { y = "culture", n = 20, per = true } },
	-- TC5 空见蒲桃入 · 贰师伐大宛
	{ id = "TC5", era = 6, trig = "KILL_40",
	  a = { k = "warPoints", n = 5 },
	  b = { y = "gold", n = 50, per = true } },
	-- ============ 天汉（7）============
	-- TH1 陇上羊归时 · 苏武牧北海
	{ id = "TH1", era = 7, trig = "ALLY_ATTACKED",
	  a = { k = "influence", n = 100 },
	  b = { k = "treasure", id = "T05" } },
	-- TH2 径万里度沙 · 李陵降匈奴
	{ id = "TH2", era = 7, trig = "LOSE_3_2",
	  a = { k = "warPoints", n = 3 },
	  b = { y = "gold", n = 50, per = true } },
	-- TH3 独留青冢在 · 昭君出塞外
	{ id = "TH3", era = 7, trig = "PEACE_2",
	  a = { k = "influence", n = 100 },
	  b = { y = "culture", n = 20, per = true } },
	-- TH4 薤上露易晞 · 王公挽歌起
	{ id = "TH4", era = 7, trig = "LOSE_ELITE_2",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "treasure", id = "T10" } },
	-- ============ 太始（8）============
	-- TS1 吾家嫁我兮 · 细君嫁乌孙
	{ id = "TS1", era = 8, trig = "PEACE_3_2",
	  a = { k = "influence", n = 100 },
	  b = { y = "faith", n = 50, per = true } },
	-- TS2 新裂齐纨素 · 班婕妤退居
	{ id = "TS2", era = 8, trig = "POLICY_COUNT_8",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "treasure", id = "T07" } },
	-- TS3 是邪非邪否 · 李夫人之殇
	{ id = "TS3", era = 8, trig = "GREAT_PEOPLE_15",
	  a = { y = "culture", n = 50, per = true },
	  b = { y = "faith", n = 50, per = true } },
	-- TS4 有所思海南 · 相思隔山海
	{ id = "TS4", era = 8, trig = "ALLY_3_3",
	  a = { k = "influence", n = 100 },
	  b = { k = "goldenAge", n = 3 } },
	-- TS5 飞燕倚新妆 · 赵飞燕入宫
	{ id = "TS5", era = 8, trig = "GREAT_PEOPLE_12",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "goldenAge", n = 3 } },
	-- ============ 征和（9）============
	-- ZH1 瓠子决兮时 · 瓠子治黄河
	{ id = "ZH1", era = 9, trig = "CITY_COUNT_10",
	  a = { y = "food", n = 30, per = true },
	  b = { y = "gold", n = 50, per = true } },
	-- ZH2 日月星辰和 · 柏梁台联句
	{ id = "ZH2", era = 9, trig = "POLICY_10",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "policy", n = 1 } },
	-- ZH3 涉江采芙蓉 · 采芳寄所思
	{ id = "ZH3", era = 9, trig = "CITY_COUNT_12",
	  a = { y = "culture", n = 20, per = true },
	  b = { k = "goldenAge", n = 3 } },
	-- ZH4 迢迢牵牛星 · 牛女隔银河
	{ id = "ZH4", era = 9, trig = "GREAT_PEOPLE_20",
	  a = { y = "greatPeople", n = 30, per = true },
	  b = { y = "culture", n = 20, per = true } },
	-- ZH5 史家之绝唱 · 司马迁著书
	{ id = "ZH5", era = 9, trig = "POLICY_10_2",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "policy", n = 1 } },
	-- ============ 后元（10）============
	-- HY1 白圭之玷也 · 轮台罪己诏
	{ id = "HY1", era = 10, trig = "ERA_REACHED_10",
	  a = { k = "goldenAge", n = 4 },
	  b = { y = "food", n = 30, per = true } },
	-- HY2 行行重行行 · 游子远别离
	{ id = "HY2", era = 10, trig = "LOSE_5_2",
	  a = { y = "culture", n = 20, per = true },
	  b = { y = "faith", n = 50, per = true } },
	-- HY3 青青河畔草 · 思妇望远人
	{ id = "HY3", era = 10, trig = "CAPITAL_POP_20",
	  a = { y = "food", n = 30, per = true },
	  b = { y = "culture", n = 20, per = true } },
	-- HY4 西北有高楼 · 知音何处寻
	{ id = "HY4", era = 10, trig = "BUILDING_FIRST_WONDER",
	  a = { y = "culture", n = 50, per = true },
	  b = { y = "greatPeople", n = 30, per = true } },
	-- HY5 泪下一何翩 · 钩弋夫人死
	{ id = "HY5", era = 10, trig = "GREAT_PEOPLE_15_2",
	  a = { y = "culture", n = 50, per = true },
	  b = { k = "treasure", id = "T03" } },
}

-- 建立索引
E.LIST = {}
E.BY_ID = {}
E.BY_ERA = {}
for i, row in ipairs(T) do
	row.img = "Han_Evt_" .. row.id .. ".dds"
	E.LIST[i] = row
	E.BY_ID[row.id] = row
	E.BY_ERA[row.era] = E.BY_ERA[row.era] or {}
	table.insert(E.BY_ERA[row.era], row)
end

E.ERA_COUNT = ERA_COUNT
E.COUNT = #E.LIST

function E.Get(id)
	return E.BY_ID[id]
end

function E.EraName(index)
	-- 显示名取编年的 nameKey（XML 文本），语言无关
	local ok, v = pcall(function()
		local e = HanChronicleData and HanChronicleData.ERAS
			and HanChronicleData.ERAS[(index or 0) + 1]
		if e and e.nameKey and Locale then
			return Locale.ConvertTextKey(e.nameKey)
		end
		return nil
	end)
	if ok and v and v ~= "" then return v end
	return ""
end

--==========================================================================================================================
-- 存档读写
--
--   玩家 script data 里共存三段，靠各自的 "PREFIX=" 标识：
--     HANEVT=ID:opt:turn;ID:opt:turn;        已完成事件
--     HANEVTQ=ID;ID;                         待选队列
--     HANVAR=key=数字,key=数字;              累计计数与标志
--
--   段与段之间没有任何分隔符（都是直接拼接），所以不能拿「第一个分号」
--   当段落结尾——HANEVT / HANEVTQ 段内部本身就有分号。
--   正确做法：段的结尾 = 下一个已知前缀出现处（或字符串末尾）。
--   旧实现正是踩了这个坑，导致 53 条记录只有第一条能被读回来。
--==========================================================================================================================
local PREFIXES = { "HANEVT=", "HANEVTQ=", "HANVAR=" }

-- 段落结束标记。
--   为什么需要它：同一份 script data 里还有编年（HANCHRON=）、都护等别的模块在写，
--   而「下一个已知前缀」只能认出本模块的三个前缀，遇到 HANCHRON= 之类会一路吞下去
--   ——实际表现就是队列里读出一整串 "HANCHRON=WAR_HOU=0,..."，然后报「找不到事件」。
--   '#' 不会出现在任何段的正文里（ID、数字、冒号、等号、逗号、分号），做终止符最稳。
local END_MARK = "#"

-- 返回 body, start, stop：data:sub(start, stop - 1) 是整段（含前缀与终止符）
local function BlockSpan(data, prefix)
	local a = string.find(data, prefix, 1, true)
	if not a then return nil end
	local from = a + #prefix

	-- 新格式：前缀 正文 #
	local h = string.find(data, END_MARK, from, true)
	if h then
		return string.sub(data, from, h - 1), a, h + 1
	end

	-- 旧格式兜底（没有终止符的老存档）：到下一个已知前缀或末尾
	local stop = #data + 1
	for _, mk in ipairs(PREFIXES) do
		local p = string.find(data, mk, from, true)
		if p and p < stop then stop = p end
	end
	local body = string.sub(data, from, stop - 1)
	if string.sub(body, -1) == ";" then
		body = string.sub(body, 1, -2)
	end
	return body, a, stop
end

-- 替换或追加一段
local function PutBlock(data, prefix, body)
	local block = prefix .. body .. END_MARK

	local _, a, stop = BlockSpan(data, prefix)
	if not a then
		return data .. block
	end
	return string.sub(data, 1, a - 1) .. block .. string.sub(data, stop)
end

local function Player()
	return Players[Game.GetActivePlayer()]
end

local function GetData()
	local p = Player()
	if not p then return "" end
	local ok, d = pcall(function() return p:GetScriptData() end)
	return (ok and d) or ""
end

local function SetData(d)
	local p = Player()
	if not p then return end
	pcall(function() p:SetScriptData(d) end)
end

-- 解析存档：返回 { [id] = {opt=, turn=} }
function E.GetDone()
	local out = {}
	local body = BlockSpan(GetData(), "HANEVT=")
	if not body then return out end

	for rec in string.gmatch(body, "[^;]+") do
		local id, opt, turn = string.match(rec, "^(%w+):(%d+):(%d+)$")
		if id then
			out[id] = { opt = tonumber(opt), turn = tonumber(turn) or 0 }
		end
	end
	return out
end

-- 写回（按事件表顺序重建，保证存档稳定可读）
function E.SaveDone(tbl)
	local parts = {}
	for _, ev in ipairs(E.LIST) do
		local rec = tbl[ev.id]
		if rec then
			parts[#parts + 1] = string.format("%s:%d:%d",
				ev.id, rec.opt or 0, rec.turn or 0)
		end
	end
	SetData(PutBlock(GetData(), "HANEVT=", table.concat(parts, ";")))
end

-- 待选队列
function E.GetQueue()
	local out = {}
	local body = BlockSpan(GetData(), "HANEVTQ=")
	if not body then return out end
	for id in string.gmatch(body, "[^;]+") do
		-- 只接受合法 ID（如 JY1 / YS12）。老存档或其他模块的数据混进来时直接丢弃，
		-- 否则会拿 "HANCHRON=..." 这种串去查事件表，日志里全是「找不到事件」。
		if string.match(id, "^[A-Z]+%d+$") then
			out[#out + 1] = id
		end
	end
	return out
end

function E.SaveQueue(q)
	SetData(PutBlock(GetData(), "HANEVTQ=", table.concat(q, ";")))
end

function E.Enqueue(id)
	local q = E.GetQueue()
	for _, v in ipairs(q) do
		if v == id then return end
	end
	q[#q + 1] = id
	E.SaveQueue(q)
end

function E.Dequeue(id)
	local q = E.GetQueue()
	for i = #q, 1, -1 do
		if q[i] == id then table.remove(q, i) end
	end
	E.SaveQueue(q)
end

--==========================================================================================================================
-- 累计计数与首次标志的存档
--
--   为什么必须存：引擎没有「历史累计击杀数 / 损失数」这类接口
--   （CvLuaPlayer 里只有 GetNumUnits 这类当下状态，没有 lifetime stats），
--   而这类计数又必须跨读档保持，否则玩家中途读档后计数归零、
--   后续事件永远无法触发。
--
--   格式：HANVAR=kills=0,lost=0,flag_temple=0,...
--   统一一张扁平表，读写都走同一处，避免两套格式各自漂移。
--==========================================================================================================================
function E.GetVars()
	local out = {}
	local body = BlockSpan(GetData(), "HANVAR=")
	if not body then return out end
	for k, v in string.gmatch(body, "([%w_]+)=(%-?%d+)") do
		out[k] = tonumber(v) or 0
	end
	return out
end

function E.SaveVars(tbl)
	local keys = {}
	for k in pairs(tbl) do keys[#keys + 1] = k end
	table.sort(keys)                       -- 稳定顺序，便于肉眼比对存档
	local parts = {}
	for _, k in ipairs(keys) do
		parts[#parts + 1] = string.format("%s=%d", k, math.floor(tonumber(tbl[k]) or 0))
	end
	SetData(PutBlock(GetData(), "HANVAR=", table.concat(parts, ",")))
end


function E.IsDone(id)
	return E.GetDone()[id] ~= nil
end

-- 当前纪年索引（由编年系统提供）
function E.CurrentEra()
	local ok, v = pcall(function() return HanChronicleData.GetEraIndex() end)
	if ok and type(v) == "number" then return v end
	return 0
end

-- 某事件当前是否"可发放"：纪年达到或已提前达成
function E.IsAvailable(id)
	local ev = E.BY_ID[id]
	if not ev then return false end
	return E.CurrentEra() >= ev.era
end

-- 已触发数量
function E.DoneCount()
	local n = 0
	for _ in pairs(E.GetDone()) do n = n + 1 end
	return n
end

-- 按纪年分组返回已完成事件（供长卷）
function E.DoneByEra()
	local done = E.GetDone()
	local out = {}
	for i = 0, ERA_COUNT - 1 do
		local list = {}
		for _, ev in ipairs(E.BY_ERA[i] or {}) do
			local rec = done[ev.id]
			if rec then
				table.insert(list, { ev = ev, opt = rec.opt, turn = rec.turn })
			end
		end
		table.sort(list, function(a, b) return a.turn < b.turn end)
		out[i] = list
	end
	return out
end

print("[Han] EventsData loaded: " .. tostring(E.COUNT) .. " events")
