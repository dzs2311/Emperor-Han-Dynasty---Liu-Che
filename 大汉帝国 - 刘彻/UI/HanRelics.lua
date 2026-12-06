--==========================================================================================================================
-- 大汉编年 · 秘府宝物（真杰作版）
--
--   十件宝物不只是存档位标记，而是**真正的 Great Works**：
--     获得时 → Game:CreateGreatWork 创建杰作实例
--             → city:SetBuildingGreatWork 放进秘府槽位
--   这样每件宝物自动吃引擎的乘算链路（CvBuildingClasses.cpp:5968）：
--     每件文化 = BASE_CULTURE_PER_GREAT_WORK(2) + 政策 GetGreatWorkYieldChange
--     城市文化 = 上式 × 秘府杰作数 + Building_ThemingBonuses 主题加成
--     旅游     = 秘府 GreatWorksTourismModifier(+50%)
--   Lua 直加 ChangeJONSCulture 是绕过全部乘算的，所以不再用于基础产出。
--
--   存档：HANBOX= 位掩码（T01=bit0 … T10=bit9），只记录"拥有哪几件"。
--         杰作实例本身由城市建筑槽持久化，读档不丢。
--
--   整理（Tidy）：玩家可能在原版建筑界面把杰作挪走。
--     不每回合强制纠正（那样很别扭），改为宝库界面一个「整理秘府」按钮：
--     收回散落各处的汉家宝物，按收藏顺序重排。
--
--   套装：
--     · 主题组合（本文件发，Lua 直加，不吃乘算）
--         汉室三宝  斩蛇剑 + 王莽头 + 传国玺      → 文化 +4/回合
--         武帝开边  苏武节 + 铜虎符 + 金人 + 泗水鼎 → 文化 +3/回合
--         器用之美  素纱衣 + 长信灯 + 玉匣金缕      → 文化 +2/回合
--     · 10 件齐 → 纪年政策槽 +1（由 HanChroniclePolicies.GetSlotCapacity 判定）
--==========================================================================================================================

HanRelics = HanRelics or {}
local R = HanRelics

local BOX_PREFIX = "HANBOX="
local MIFU_BUILDING = "BUILDING_HAN_MIFU"
local MIFU_CLASS    = "BUILDINGCLASS_HAN_MIFU"
local GW_PREFIX     = "GREAT_WORK_HAN_T"

-- id / 总览文本键序号 / 来源事件 / 插画
--   名字不写在这里：与总览页共用 XML 的 TXT_KEY_HAN_OVW_RELIC_<n>
local DEFS = {
	{ id = "T01", n = 1,  src = "JY1", art = "Han_Treasure_Sword.dds" },
	{ id = "T02", n = 2,  src = "YF2", art = "Han_Treasure_Shachan.dds" },
	{ id = "T03", n = 3,  src = "HY5", art = "Han_Treasure_Shou.dds" },
	{ id = "T04", n = 4,  src = "YF1", art = "Han_Treasure_Xishu.dds" },
	{ id = "T05", n = 5,  src = "TH1", art = "Han_Treasure_Jie.dds" },
	{ id = "T06", n = 6,  src = "YS1", art = "Han_Treasure_Hufu.dds" },
	{ id = "T07", n = 7,  src = "TS2", art = "Han_Treasure_Deng.dds" },
	{ id = "T08", n = 8,  src = "YX4", art = "Han_Treasure_Jinren.dds" },
	{ id = "T09", n = 9,  src = "TC2", art = "Han_Treasure_Ding.dds" },
	{ id = "T10", n = 10, src = "TH4", art = "Han_Treasure_Yuyi.dds" },
}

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
local function BitSet(m, i)
	return math.floor(m / (2 ^ (i - 1))) % 2 == 1
end

function R.Has(id)
	local i = INDEX[id]
	if not i then return false end
	return BitSet(R.GetMask(), i)
end

function R.Count()
	local m = R.GetMask()
	local n = 0
	for i = 1, #DEFS do
		if BitSet(m, i) then n = n + 1 end
	end
	return n
end

function R.List()
	local m = R.GetMask()
	local out = {}
	for i, d in ipairs(DEFS) do
		out[i] = { id = d.id, n = d.n, src = d.src, got = BitSet(m, i) }
	end
	return out
end

function R.ResetAll()
	R.SetMask(0)
	pcall(function() LuaEvents.HanRelics_Changed() end)
end

--==========================================================================================================================
-- 秘府与杰作
--==========================================================================================================================
local function MifuClassID()
	local ok, v = pcall(function() return GameInfoTypes[MIFU_CLASS] end)
	return ok and v or nil
end

local function GWTypeID(idx)
	local ok, v = pcall(function()
		return GameInfoTypes[GW_PREFIX .. string.format("%02d", idx)]
	end)
	return ok and v or nil
end

-- 确保首都有秘府；不在则建
function R.EnsureMifu(p)
	p = p or Player()
	if not p then return nil end
	local ok, city = pcall(function() return p:GetCapitalCity() end)
	if not ok or not city then return nil end

	local bid = GameInfoTypes[MIFU_BUILDING]
	if not bid then
		print("[Han] Relics: DB 里没有 " .. MIFU_BUILDING)
		return nil
	end
	local ok2, cnt = pcall(function() return city:GetNumBuilding(bid) end)
	if not ok2 then return nil end
	if (cnt or 0) == 0 then
		local ok3 = pcall(function() city:SetNumRealBuilding(bid, 1) end)
		if ok3 then
			print("[Han] Relics: 秘府立于首都")
		else
			print("[Han] Relics: 秘府建立失败")
			return nil
		end
	end
	return city
end

-- 把某件宝物的杰作放进秘府对应槽位（i-1）
-- 已有同类型杰作则跳过，避免重复创建
function R.PlaceGreatWork(p, id)
	local i = INDEX[id]
	if not i then return false end
	p = p or Player()

	local city = R.EnsureMifu(p)
	if not city then return false end

	local cls = MifuClassID()
	local gwType = GWTypeID(i)
	if not cls or not gwType then
		print("[Han] Relics: 缺杰作定义 " .. tostring(id))
		return false
	end

	local slot = i - 1

	-- 槽里已是同类型杰作 → 无需处理
	local okCur, cur = pcall(function() return city:GetBuildingGreatWork(cls, slot) end)
	if okCur and cur and cur >= 0 then
		local okT, ct = pcall(function() return Game:GetGreatWorkType(cur) end)
		if okT and ct == gwType then
			return true
		end
	end

	-- 创建杰作实例
	local okNew, idx = pcall(function()
		return Game:CreateGreatWork(gwType, p:GetID(), p:GetCurrentEra(), "汉家")
	end)
	if not okNew or not idx or idx < 0 then
		print("[Han] Relics: 杰作创建失败 " .. tostring(id))
		return false
	end

	local okSet = pcall(function() city:SetBuildingGreatWork(cls, slot, idx) end)
	if not okSet then
		print("[Han] Relics: 杰作入槽失败 " .. tostring(id))
		return false
	end
	return true
end

-- 按宝物 id 查杰作实例索引（弹窗显示用）；没有则返回 -1
function R.GreatWorkIndexOf(id)
	local i = INDEX[id]
	if not i then return -1 end
	local p = Player()
	local ok, city = pcall(function() return p and p:GetCapitalCity() end)
	if not ok or not city then return -1 end
	local cls = MifuClassID()
	if not cls then return -1 end
	local ok2, idx = pcall(function() return city:GetBuildingGreatWork(cls, i - 1) end)
	if ok2 and idx and idx >= 0 then return idx end
	return -1
end

-- 有 GreatWorkCount 的建筑类列表（整理时只扫这些，避免遍历上百个建筑类）
local g_GWClasses = nil
local function GWClassList()
	if g_GWClasses then return g_GWClasses end
	g_GWClasses = {}
	local ok = pcall(function()
		for row in GameInfo.Buildings() do
			local n = row.GreatWorkCount
			if n and n > 0 then
				local cid = GameInfoTypes[row.BuildingClass]
				if cid then
					g_GWClasses[#g_GWClasses + 1] = { cls = cid, n = n,
					                                  isMifu = (row.Type == MIFU_BUILDING) }
				end
			end
		end
	end)
	if not ok then g_GWClasses = {} end
	return g_GWClasses
end

-- 整理：收回散落各处的汉家宝物，按收藏顺序重排秘府
-- 返回收回的件数
function R.Tidy()
	local p = Player()
	if not p then return 0, false end
	if R.Count() == 0 then return 0, false end

	local city = R.EnsureMifu(p)
	local cls = MifuClassID()
	if not city or not cls then return 0, false end

	-- 我方杰作类型 → 宝物序号
	local ours = {}
	for i = 1, #DEFS do
		local t = GWTypeID(i)
		if t then ours[t] = i end
	end

	-- 1) 扫描所有城市的杰作槽，收集我方杰作，清掉非秘府里的
	local found = {}         -- [宝物序号] = 杰作 index
	local moved = 0
	local okScan = pcall(function()
		for c in p:Cities() do
			for _, ent in ipairs(GWClassList()) do
				for slot = 0, ent.n - 1 do
					local idx = c:GetBuildingGreatWork(ent.cls, slot)
					if idx and idx >= 0 then
						local gt = Game:GetGreatWorkType(idx)
						local i = gt and ours[gt]
						if i then
							found[i] = idx
							if not ent.isMifu then
								c:SetBuildingGreatWork(ent.cls, slot, -1)
								moved = moved + 1
							end
						end
					end
				end
			end
		end
	end)
	if not okScan then return 0, false end

	-- 2) 清空秘府所有槽位，准备按序重排
	pcall(function()
		for slot = 0, #DEFS - 1 do
			city:SetBuildingGreatWork(cls, slot, -1)
		end
	end)

	-- 3) 按收藏顺序填回；缺实例的补建
	for i = 1, #DEFS do
		if R.Has(DEFS[i].id) then
			local gw = found[i]
			if gw then
				pcall(function() city:SetBuildingGreatWork(cls, i - 1, gw) end)
			else
				R.PlaceGreatWork(p, DEFS[i].id)
			end
		end
	end

	print(string.format("[Han] Relics: 整理秘府，收回 %d 件", moved))
	pcall(function() LuaEvents.HanRelics_Changed() end)
	return moved, true
end

--==========================================================================================================================
-- 获得
--==========================================================================================================================
function R.Grant(id)
	local i = INDEX[id]
	if not i then
		print("[Han] Relics: 未知宝物 " .. tostring(id))
		return false
	end
	local m = R.GetMask()
	local bit = 2 ^ (i - 1)
	if BitSet(m, i) then
		return true                     -- 已拥有，幂等
	end

	-- 先落杰作，再记账：这样即使杰作失败也能看出问题
	R.PlaceGreatWork(Player(), id)

	R.SetMask(m + bit)
	print(string.format("[Han] Relics: 获得 %s（%s），共 %d 件",
		id, R.Name(id), R.Count()))
	pcall(function() LuaEvents.HanRelics_Changed() end)

	-- 弹原版杰作窗（HanRelicPopup）。Events are Context 间唯一的通信方式。
	local gwIdx = R.GreatWorkIndexOf(id)
	if gwIdx and gwIdx >= 0 then
		pcall(function() LuaEvents.HanRelics_ShowGreatWork(gwIdx) end)
	end
	return true
end

--==========================================================================================================================
-- 主题组合（Lua 判定，指定具体几件）
--   原版 Building_ThemingBonuses 只能按年代/创作者组合判定，
--   做不出「汉室三宝」这种指名组合，所以这部分在 Lua 里判定并直加。
--   注意：这部分文化不吃政策乘算（引擎只对真杰作产出乘算）。
--==========================================================================================================================
local THEMES = {
	{ key = "TXT_KEY_HAN_THEME_SANBAO", culture = 4, ids = { "T01", "T03", "T04" } },
	{ key = "TXT_KEY_HAN_THEME_KAIBIAN", culture = 3, ids = { "T05", "T06", "T08", "T09" } },
	{ key = "TXT_KEY_HAN_THEME_QYONG",  culture = 2, ids = { "T02", "T07", "T10" } },
}
R.THEMES = THEMES

function R.ActiveThemes()
	local out = {}
	local m = R.GetMask()
	for _, t in ipairs(THEMES) do
		local all = true
		for _, id in ipairs(t.ids) do
			local i = INDEX[id]
			if not i or not BitSet(m, i) then all = false break end
		end
		if all then out[#out + 1] = t end
	end
	return out
end

function R.ThemeCulture()
	local c = 0
	for _, t in ipairs(R.ActiveThemes()) do c = c + t.culture end
	return c
end

-- 每回合只发主题组合的固定文化（基础产出已由真杰作承担）
function R.ApplySetBonuses()
	local p = Player()
	if not p then return end
	local c = R.ThemeCulture()
	if c > 0 then
		pcall(function() p:ChangeJONSCulture(c) end)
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
