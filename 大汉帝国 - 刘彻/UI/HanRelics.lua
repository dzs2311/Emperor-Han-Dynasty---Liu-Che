--==========================================================================================================================
-- 大汉编年 · 秘府宝物
--
--   十件宝物对应总览「宝　物」页签已排好的位置与字形：
--     1 传国玉玺  2 轮台诏书  3 卫青长戟  4 玄甲      5 汾阴宝鼎
--     6 五经简册  7 天马弓    8 昭明镜    9 都护符节  10 汉家玉印
--
--   存档：HANBOX=  位掩码（T01=bit0 … T10=bit9），整型，读档不丢。
--         HanChroniclePolicies.GetTreasureCount() 与总览都从这里取数，
--         不再各自维护一套计数。
--
--   套装（每回合结算，只用引擎可增量的接口）：
--     3 件   文化 +2/回合
--     6 件   文化再 +2/回合（累计 +4）
--     10 件  纪年政策槽 +1（由 HanChroniclePolicies.GetSlotCapacity 判定，本文件不重复发）
--
--   为什么不用「+1 快乐 / +1 旅游」：
--     CvLuaPlayer 里没有 ChangeHappiness / ChangeTourism，只有 Set/Get。
--     用 Set 覆盖会抹掉其它来源的快乐，属于隐患，故不采用。
--==========================================================================================================================

HanRelics = HanRelics or {}
local R = HanRelics

local BOX_PREFIX = "HANBOX="

-- id / 总览文本键序号 / 来源事件
--   名字不写在这里：与总览页共用 XML 的 TXT_KEY_HAN_OVW_RELIC_<n>
--   （传国玉玺 / 轮台诏书 / 卫青长戟 / 玄甲 / 汾阴宝鼎 /
--     五经简册 / 天马弓 / 昭明镜 / 都护符节 / 汉家玉印）
-- id / 总览文本键序号 / 来源事件 / 插画
local DEFS = {
	{ id = "T01", n = 1, src = "JY1", art = "Han_Treasure_Sword.dds" },
	{ id = "T02", n = 2, src = "YF2", art = "Han_Treasure_Shachan.dds" },
	{ id = "T03", n = 3, src = "HY5", art = "Han_Treasure_Shou.dds" },
	{ id = "T04", n = 4, src = "YF1", art = "Han_Treasure_Xishu.dds" },
	{ id = "T05", n = 5, src = "TH1", art = "Han_Treasure_Jie.dds" },
	{ id = "T06", n = 6, src = "YS1", art = "Han_Treasure_Hufu.dds" },
	{ id = "T07", n = 7, src = "TS2", art = "Han_Treasure_Deng.dds" },
	{ id = "T08", n = 8, src = "YX4", art = "Han_Treasure_Jinren.dds" },
	{ id = "T09", n = 9, src = "TC2", art = "Han_Treasure_Ding.dds" },
	{ id = "T10", n = 10, src = "TH4", art = "Han_Treasure_Yuyi.dds" },
}

-- 名字统一从这里取（XML），失败时回退 id，绝不让界面出现空串

R.DEFS = DEFS
R.COUNT_ALL = #DEFS

local INDEX = {}
for i, d in ipairs(DEFS) do
	INDEX[d.id] = i
end
R.INDEX = INDEX

function R.Name(id)
	local i = INDEX[id]
	if not i then return tostring(id) end
	local ok, v = pcall(function()
		return Locale.ConvertTextKey("TXT_KEY_HAN_OVW_RELIC_" .. DEFS[i].n)
	end)
	if ok and v and v ~= "" then return v end
	return tostring(id)
end

--==========================================================================================================================
-- 存档
--==========================================================================================================================
local function Player()
	return Players[Game.GetActivePlayer()]
end

-- 从 "A=1;B=2;..." 里取某段
local function FindValue(data, prefix)
	local from = 1
	while true do
		local a, b = string.find(data, prefix, from, true)
		if not a then return nil end
		if a == 1 or string.sub(data, a - 1, a - 1) == ";" then
			local vs = b + 1
			local e = string.find(data, ";", vs, true) or (#data + 1)
			return string.sub(data, vs, e - 1)
		end
		from = b + 1
	end
end

local function ReplaceValue(data, prefix, value)
	local from = 1
	while true do
		local a, b = string.find(data, prefix, from, true)
		if not a then break end
		if a == 1 or string.sub(data, a - 1, a - 1) == ";" then
			local vs = b + 1
			local e = string.find(data, ";", vs, true) or (#data + 1)
			return string.sub(data, 1, a - 1) .. prefix .. value
				.. ";" .. string.sub(data, e + 1)
		end
		from = b + 1
	end
	if data ~= "" and string.sub(data, -1) ~= ";" then data = data .. ";" end
	return data .. prefix .. value .. ";"
end

function R.GetMask()
	local p = Player()
	if not p then return 0 end
	local raw = FindValue(p:GetScriptData() or "", BOX_PREFIX)
	return math.max(0, math.floor(tonumber(raw) or 0))
end

function R.SetMask(mask)
	local p = Player()
	if not p then return false end
	local ok = pcall(function()
		p:SetScriptData(ReplaceValue(p:GetScriptData() or "",
			BOX_PREFIX, tostring(math.floor(mask))))
	end)
	return ok
end

--==========================================================================================================================
-- 查询
--==========================================================================================================================
function R.Has(id)
	local i = INDEX[id]
	if not i then return false end
	-- 位运算在 Lua 5.1 里没有原生运算符，用除模取位
	local m = R.GetMask()
	local v = math.floor(m / (2 ^ (i - 1))) % 2
	return v == 1
end

function R.Grant(id)
	local i = INDEX[id]
	if not i then
		print("[Han] Relics: 未知宝物 " .. tostring(id))
		return false
	end
	local m = R.GetMask()
	local bit = 2 ^ (i - 1)
	if math.floor(m / bit) % 2 == 1 then
		return true                     -- 已拥有，幂等
	end
	R.SetMask(m + bit)
	print(string.format("[Han] Relics: 获得 %s（%s），共 %d 件",
		id, R.Name(id), R.Count()))
	pcall(function() LuaEvents.HanRelics_Changed() end)
	return true
end

function R.Count()
	local m = R.GetMask()
	local n = 0
	for i = 1, #DEFS do
		if math.floor(m / (2 ^ (i - 1))) % 2 == 1 then n = n + 1 end
	end
	return n
end

-- 返回 { {id=, name=, src=, got=} … } 供总览逐格渲染
function R.List()
	local m = R.GetMask()
	local out = {}
	for i, d in ipairs(DEFS) do
		out[i] = {
			id = d.id, n = d.n, src = d.src,
			got = (math.floor(m / (2 ^ (i - 1))) % 2 == 1),
		}
	end
	return out
end

-- 调试/测试用：清空
function R.ResetAll()
	R.SetMask(0)
	pcall(function() LuaEvents.HanRelics_Changed() end)
end

--==========================================================================================================================
-- 套装：每回合结算
--   只发增量文化；10 件套的政策槽由 HanChroniclePolicies.GetSlotCapacity 判定，不在这里重复给。
--==========================================================================================================================
local T3_CULTURE = 2      -- 3 件：文化 +2/回合
local T6_CULTURE = 2      -- 6 件：再 +2/回合（累计 +4）

function R.ApplySetBonuses()
	local p = Player()
	if not p then return end
	local n = R.Count()

	local culture = 0
	if n >= 3 then culture = culture + T3_CULTURE end
	if n >= 6 then culture = culture + T6_CULTURE end

	if culture > 0 then
		pcall(function() p:ChangeJONSCulture(culture) end)
	end
end

-- 当前套装档位（0 / 3 / 6 / 10），供总览高亮
function R.Tier()
	local n = R.Count()
	if n >= 10 then return 10 end
	if n >= 6 then return 6 end
	if n >= 3 then return 3 end
	return 0
end

--==========================================================================================================================
-- 事件挂接
--   只在第一次 include 时注册，避免多 Context 重复加文化。
--==========================================================================================================================
if not R._inited then
	R._inited = true
	local ok = pcall(function()
		Events.ActivePlayerTurnStart.Add(function()
			pcall(R.ApplySetBonuses)
		end)
	end)
	if ok then
		print("[Han] Relics loaded: " .. tostring(R.COUNT_ALL) .. " items")
	end
end
