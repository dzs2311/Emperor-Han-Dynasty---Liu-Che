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

local EVT_PREFIX = "HANEVT="
local QUEUE_PREFIX = "HANEVTQ="

-- 纪年表（与编年系统一致，索引从 0 起）
local ERAS = {
	"建元", "元光", "元朔", "元狩", "元鼎", "元封",
	"太初", "天汉", "太始", "征和", "后元",
}

--==========================================================================================================================
-- 事件表
--   { id, era, poem, title, trig, a, b, img }
--   era 为该纪年在 ERAS 中的索引（0 起）
--   a / b 为效果描述字符串；由 HanEventsEffects 解析执行
--==========================================================================================================================
local T = {
	-- ============ 建元（0）============
	{ "JY1", 0, "大风起兮日", "高祖歌大风", "BUILDING_FIRST_MONUMENT",
	  "金+50/城", "黄金时代+3回合" },
	{ "JY2", 0, "大隐金门者", "东方朔上书", "POLICY_FIRST",
	  "文化+50/城", "政策+1" },
	{ "JY3", 0, "皑如山上雪", "卓文君当垆", "TRADE_ROUTE_FIRST",
	  "金+80/城", "文化+20/城" },
	{ "JY4", 0, "日出东南隅", "罗敷采桑时", "CITY_COUNT_3",
	  "食物+30/城", "黄金时代+3回合" },
	{ "JY5", 0, "卫娘发薄时", "卫子夫为后", "POLICY_FIRST",
	  "文化+50/城", "黄金时代+3回合" },
	{ "JY6", 0, "昼短苦夜长", "淮南王求仙", "BUILDING_FIRST_TEMPLE",
	  "信仰+50/城", "黄金时代+3回合" },

	-- ============ 元光（1）============
	{ "YG1", 1, "龙城飞将在", "李广出雁门", "KILL_10",
	  "经验+40", "黄金时代+3回合" },
	{ "YG2", 1, "卫青不败时", "卫青出上谷", "UNIT_MOUNTED_FIRST",
	  "晋升:骑术一级（所有骑乘单位）", "经验+40" },
	{ "YG3", 1, "子虚赋初奏", "相如奏子虚", "BUILDING_FIRST_GARDEN",
	  "文化+50/城", "政策+1" },
	{ "YG4", 1, "战城南郭北", "士卒死塞外", "LOSE_3",
	  "经验+40", "金+50/城" },

	-- ============ 元朔（2）============
	{ "YS1", 2, "直到夜郎西", "唐蒙通夜郎", "DECLARE_WAR_ANY",
	  "影响+100", "地块+2" },
	{ "YS2", 2, "无处问张骞", "张骞初凿空", "ALLY_1",
	  "影响+100", "金+50/城" },
	{ "YS3", 2, "夜半虚前席", "宣室问鬼神", "BUILDING_FIRST_TEMPLE",
	  "信仰+50/城", "黄金时代+3回合" },
	{ "YS4", 2, "十五从军征", "老兵还故乡", "LOSE_5",
	  "文化+50/城", "食物+30/城" },
	{ "YS5", 2, "会稽愚妇轻", "朱买臣负薪", "BUILDING_FIRST_GRANARY",
	  "金+50/城", "文化+20/城" },
	{ "YS6", 2, "长安有狭斜", "推恩令初下", "CITY_COUNT_8",
	  "金+50/城", "政策+1" },

	-- ============ 元狩（3）============
	{ "YX1", 3, "封狼居胥处", "霍去病出塞", "KILL_25",
	  "战功+5", "黄金时代+3回合" },
	{ "YX2", 3, "长杨羽猎时", "上林苑校猎", "BUILDING_FIRST_GARDEN",
	  "经验+40", "黄金时代+3回合" },
	{ "YX3", 3, "出东门不顾", "贫士迫饥寒", "CITY_COUNT_5",
	  "食物+30/城", "金+50/城" },
	{ "YX4", 3, "驱车上东门", "人生如朝露", "LOSE_ELITE",
	  "文化+50/城", "信仰+50/城" },

	-- ============ 元鼎（4）============
	{ "YD1", 4, "昆明池水功", "昆明池初成", "CITY_COUNT_7",
	  "金+50/城", "地块+2" },
	{ "YD2", 4, "太液芙蓉开", "太液池三山", "BUILDING_FIRST_WONDER",
	  "文化+50/城", "黄金时代+4回合" },
	{ "YD3", 4, "江南可采莲", "江南采莲时", "ALLY_3",
	  "食物+30/城", "金+50/城" },
	{ "YD4", 4, "秋风起兮时", "武帝秋风辞", "TECH_5",
	  "文化+50/城", "黄金时代+4回合" },

	-- ============ 元封（5）============
	{ "YF1", 5, "一览众山小", "封禅泰山礼", "ERA_REACHED_5",
	  "黄金时代+4回合", "宝物:T07" },
	{ "YF2", 5, "北方有佳人", "李延年新声", "ALLY_2",
	  "文化+50/城", "黄金时代+3回合" },
	{ "YF3", 5, "金屋无人时", "金屋藏娇事", "BUILDING_FIRST_PALACE",
	  "文化+50/城", "政策+1" },
	{ "YF4", 5, "少壮不努力", "劝学惜寸阴", "TECH_8",
	  "科技+50/城", "政策+1" },
	{ "YF5", 5, "盐商十五年", "盐铁均输法", "GOLD_800",
	  "金+50/城", "黄金时代+3回合" },

	-- ============ 太初（6）============
	{ "TC1", 6, "天马徕西极", "汗血马入汉", "RESOURCE_HORSE_3",
	  "移动+1（骑乘单位）", "金+50/城" },
	{ "TC2", 6, "宝鼎出兮时", "汾阴得宝鼎", "BUILDING_FIRST_TEMPLE",
	  "文化+50/城", "宝物:T04" },
	{ "TC3", 6, "孔雀东南飞", "焦刘殉情事", "PEACE_3",
	  "文化+50/城", "黄金时代+3回合" },
	{ "TC4", 6, "山无陵乃敢", "誓言不相负", "ALLY_3_2",
	  "影响+100", "文化+20/城" },
	{ "TC5", 6, "空见蒲桃入", "贰师伐大宛", "KILL_40",
	  "战功+5", "金+50/城" },

	-- ============ 天汉（7）============
	{ "TH1", 7, "陇上羊归时", "苏武牧北海", "ALLY_ATTACKED",
	  "影响+100", "宝物:T10" },
	{ "TH2", 7, "径万里度沙", "李陵降匈奴", "LOSE_3_2",
	  "经验+40", "金+50/城" },
	{ "TH3", 7, "独留青冢在", "昭君出塞外", "PEACE_2",
	  "影响+100", "文化+20/城" },
	{ "TH4", 7, "薤上露易晞", "王公挽歌起", "LOSE_ELITE_2",
	  "文化+50/城", "信仰+50/城" },

	-- ============ 太始（8）============
	{ "TS1", 8, "吾家嫁我兮", "细君嫁乌孙", "PEACE_3_2",
	  "影响+100", "信仰+50/城" },
	{ "TS2", 8, "新裂齐纨素", "班婕妤退居", "BUILDING_FIRST_PALACE",
	  "文化+50/城", "黄金时代+3回合" },
	{ "TS3", 8, "是邪非邪否", "李夫人之殇", "GREAT_PEOPLE_15",
	  "文化+50/城", "信仰+50/城" },
	{ "TS4", 8, "有所思海南", "相思隔山海", "ALLY_3_3",
	  "影响+100", "黄金时代+3回合" },
	{ "TS5", 8, "飞燕倚新妆", "赵飞燕入宫", "BUILDING_FIRST_PALACE",
	  "文化+50/城", "黄金时代+3回合" },

	-- ============ 征和（9）============
	{ "ZH1", 9, "瓠子决兮时", "瓠子治黄河", "CITY_COUNT_10",
	  "食物+30/城", "金+50/城" },
	{ "ZH2", 9, "日月星辰和", "柏梁台联句", "POLICY_10",
	  "文化+50/城", "政策+1" },
	{ "ZH3", 9, "涉江采芙蓉", "采芳寄所思", "CITY_COUNT_12",
	  "文化+20/城", "黄金时代+3回合" },
	{ "ZH4", 9, "迢迢牵牛星", "牛女隔银河", "GREAT_PEOPLE_20",
	  "伟人点+30/城", "文化+20/城" },
	{ "ZH5", 9, "史家之绝唱", "司马迁著书", "POLICY_10_2",
	  "文化+50/城", "政策+1" },

	-- ============ 后元（10）============
	{ "HY1", 10, "白圭之玷也", "轮台罪己诏", "ERA_REACHED_10",
	  "黄金时代+4回合", "食物+30/城" },
	{ "HY2", 10, "行行重行行", "游子远别离", "LOSE_5_2",
	  "文化+20/城", "经验+40" },
	{ "HY3", 10, "青青河畔草", "思妇望远人", "CAPITAL_POP_20",
	  "食物+30/城", "文化+20/城" },
	{ "HY4", 10, "西北有高楼", "知音何处寻", "BUILDING_FIRST_WONDER",
	  "文化+50/城", "伟人点+30/城" },
	{ "HY5", 10, "泪下一何翩", "钩弋夫人死", "GREAT_PEOPLE_15_2",
	  "文化+50/城", "信仰+50/城" },
}

-- 建立索引
E.LIST = {}
E.BY_ID = {}
E.BY_ERA = {}
for i, row in ipairs(T) do
	E.LIST[i] = { id = row[1], era = row[2], poem = row[3], title = row[4],
	              trig = row[5], a = row[6], b = row[7],
	              img = "Han_Evt_" .. row[1] .. ".dds" }
	E.BY_ID[row[1]] = E.LIST[i]
	E.BY_ERA[row[2]] = E.BY_ERA[row[2]] or {}
	table.insert(E.BY_ERA[row[2]], E.LIST[i])
end

E.ERAS = ERAS
E.COUNT = #E.LIST

function E.Get(id)
	return E.BY_ID[id]
end

function E.EraName(index)
	return ERAS[index + 1] or ""
end

--==========================================================================================================================
-- 存档读写
--==========================================================================================================================
local function Player()
	return Players[Game.GetActivePlayer()]
end

-- 解析存档：返回 { [id] = {opt=, turn=} }
function E.GetDone()
	local out = {}
	local p = Player()
	if not p then return out end
	pcall(function()
		local data = p:GetScriptData() or ""
		local s = 1
		while true do
			local a = string.find(data, EVT_PREFIX, s, true)
			if not a then break end
			local b = string.find(data, ";", a + #EVT_PREFIX, true) or (#data + 1)
			local seg = string.sub(data, a + #EVT_PREFIX, b - 1)
			for rec in string.gmatch(seg, "[^;]+") do
				local id, opt, turn = string.match(rec, "^(%w+):(%d+):(%d+)$")
				if id then
					out[id] = { opt = tonumber(opt), turn = tonumber(turn) or 0 }
				end
			end
			s = b + 1
		end
	end)
	return out
end

-- 写回（整段重建，避免增量拼接出错）
function E.SaveDone(tbl)
	local p = Player()
	if not p then return end
	local parts = {}
	for _, ev in ipairs(E.LIST) do
		local rec = tbl[ev.id]
		if rec then
			table.insert(parts, string.format("%s:%d:%d", ev.id, rec.opt or 0, rec.turn or 0))
		end
	end
	local block = EVT_PREFIX .. table.concat(parts, ";")
	if #parts > 0 then block = block .. ";" end

	local data = p:GetScriptData() or ""
	local a = string.find(data, EVT_PREFIX, 1, true)
	if a then
		local b = string.find(data, ";", a + #EVT_PREFIX, true)
		-- 找到该段结束（下一个大写前缀或末尾）
		local nxt = string.find(data, "|", a, true)
		local stop = nxt or (#data + 1)
		-- 简化：整段替换到 stop 前
		local head = string.sub(data, 1, a - 1)
		local tail = string.sub(data, stop)
		data = head .. block .. tail
	else
		data = data .. block
	end
	p:SetScriptData(data)
end

-- 待选队列
function E.GetQueue()
	local out = {}
	local p = Player()
	if not p then return out end
	pcall(function()
		local data = p:GetScriptData() or ""
		local a = string.find(data, QUEUE_PREFIX, 1, true)
		if not a then return end
		local b = string.find(data, ";", a + #QUEUE_PREFIX, true) or (#data + 1)
		for id in string.gmatch(string.sub(data, a + #QUEUE_PREFIX, b - 1), "[^;]+") do
			out[#out + 1] = id
		end
	end)
	return out
end

function E.Enqueue(id)
	local q = E.GetQueue()
	for _, v in ipairs(q) do
		if v == id then return end
	end
	table.insert(q, id)
	E.SaveQueue(q)
end

function E.Dequeue(id)
	local q = E.GetQueue()
	for i = #q, 1, -1 do
		if q[i] == id then table.remove(q, i) end
	end
	E.SaveQueue(q)
end

function E.SaveQueue(q)
	local p = Player()
	if not p then return end
	local block = QUEUE_PREFIX .. table.concat(q, ";") .. ";"
	local data = p:GetScriptData() or ""
	local a = string.find(data, QUEUE_PREFIX, 1, true)
	if a then
		local stop = string.find(data, "|", a, true) or (#data + 1)
		data = string.sub(data, 1, a - 1) .. block .. string.sub(data, stop)
	else
		data = data .. block
	end
	p:SetScriptData(data)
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
local VAR_PREFIX = "HANVAR="

function E.GetVars()
	local out = {}
	local p = Player()
	if not p then return out end
	pcall(function()
		local data = p:GetScriptData() or ""
		local a = string.find(data, VAR_PREFIX, 1, true)
		if not a then return end
		local b = string.find(data, ";", a + #VAR_PREFIX, true) or (#data + 1)
		local seg = string.sub(data, a + #VAR_PREFIX, b - 1)
		for k, v in string.gmatch(seg, "([%w_]+)=(%-?%d+)") do
			out[k] = tonumber(v) or 0
		end
	end)
	return out
end

function E.SaveVars(tbl)
	local p = Player()
	if not p then return end
	local keys = {}
	for k in pairs(tbl) do keys[#keys + 1] = k end
	table.sort(keys)                       -- 稳定顺序，便于肉眼比对存档
	local parts = {}
	for _, k in ipairs(keys) do
		parts[#parts + 1] = string.format("%s=%d", k, math.floor(tonumber(tbl[k]) or 0))
	end
	local block = VAR_PREFIX .. table.concat(parts, ",") .. ";"

	local data = p:GetScriptData() or ""
	local a = string.find(data, VAR_PREFIX, 1, true)
	if a then
		local stop = string.find(data, ";", a + #VAR_PREFIX, true)
		local tail = stop and string.sub(data, stop + 1) or ""
		data = string.sub(data, 1, a - 1) .. block .. tail
	else
		data = data .. block
	end
	p:SetScriptData(data)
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
	for i = 0, #ERAS - 1 do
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
