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
local MIFU_BUILDING = "BUILDING_HAN_MIFU"      -- 洛阳武库（沿用旧名，兼容已有存档）
local MIFU_CLASS    = "BUILDINGCLASS_HAN_MIFU"
local GW_PREFIX     = "GREAT_WORK_HAN_T"

-- 三馆：每馆 <=4 槽（SP 的 CityView 只定义 4 个槽控件，超过会崩）
--   A 洛阳武库  汉室三宝
--   B 麒麟阁    武帝开边
--   C 尚方      器用之美
local HOUSES = {
	A = { building = "BUILDING_HAN_MIFU",       clsName = "BUILDINGCLASS_HAN_MIFU",       n = 3,
	      splash = "Han_MifuSplash.dds",      nameKey = "TXT_KEY_BUILDING_HAN_MIFU" },
	B = { building = "BUILDING_HAN_QILIN",      clsName = "BUILDINGCLASS_HAN_QILIN",      n = 4,
	      splash = "Han_QilinSplash.dds",     nameKey = "TXT_KEY_BUILDING_HAN_QILIN" },
	C = { building = "BUILDING_HAN_SHANGFANG",  clsName = "BUILDINGCLASS_HAN_SHANGFANG",  n = 3,
	      splash = "Han_ShangfangSplash.dds", nameKey = "TXT_KEY_BUILDING_HAN_SHANGFANG" },
}
local HOUSE_ORDER = { "A", "B", "C" }
R.HOUSES = HOUSES

-- id / 总览文本键序号 / 来源事件 / 插画
--   名字不写在这里：与总览页共用 XML 的 TXT_KEY_HAN_OVW_RELIC_<n>
-- house = 所属馆；pos = 该馆内的 0 基槽位
-- art  = 杰作弹窗用的大图（448×575，SetTextureAndResize 按原生尺寸显示）
-- icon = 秘府界面格子用的小图（340×240，SetTexture 不改变控件尺寸）
--        格子里只有 170×120，用大图靠 SetTextureAndResize 会把图撑出格子。
local DEFS = {
	{ id = "T01", n = 1,  src = "JY1", house = "A", pos = 0,
	  art = "Han_Treasure_Sword.dds",   icon = "Han_TreasureIcon_Sword.dds" },
	{ id = "T03", n = 3,  src = "HY5", house = "A", pos = 1,
	  art = "Han_Treasure_Shou.dds",    icon = "Han_TreasureIcon_Shou.dds" },
	{ id = "T04", n = 4,  src = "YF1", house = "A", pos = 2,
	  art = "Han_Treasure_Xishu.dds",   icon = "Han_TreasureIcon_Xishu.dds" },
	{ id = "T05", n = 5,  src = "TH1", house = "B", pos = 0,
	  art = "Han_Treasure_Jie.dds",     icon = "Han_TreasureIcon_Jie.dds" },
	{ id = "T06", n = 6,  src = "YS1", house = "B", pos = 1,
	  art = "Han_Treasure_Hufu.dds",    icon = "Han_TreasureIcon_Hufu.dds" },
	{ id = "T08", n = 8,  src = "YX4", house = "B", pos = 2,
	  art = "Han_Treasure_Jinren.dds",  icon = "Han_TreasureIcon_Jinren.dds" },
	{ id = "T09", n = 9,  src = "TC2", house = "B", pos = 3,
	  art = "Han_Treasure_Ding.dds",    icon = "Han_TreasureIcon_Ding.dds" },
	{ id = "T02", n = 2,  src = "YF2", house = "C", pos = 0,
	  art = "Han_Treasure_Shachan.dds", icon = "Han_TreasureIcon_Shachan.dds" },
	{ id = "T07", n = 7,  src = "TS2", house = "C", pos = 1,
	  art = "Han_Treasure_Deng.dds",    icon = "Han_TreasureIcon_Deng.dds" },
	{ id = "T10", n = 10, src = "TH4", house = "C", pos = 2,
	  art = "Han_Treasure_Yuyi.dds",    icon = "Han_TreasureIcon_Yuyi.dds" },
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
	-- 编年政策槽位通过通用状态计数器判断宝物数量。
	local p = Player()
	if p and p.SetChronicleCounter then
		local ok, cur = pcall(function() return p:GetChronicleCounter("HAN_CHRONICLE", "HAN_RELICS") end)
		if ok and cur ~= n then
			pcall(function() p:SetChronicleCounter("HAN_CHRONICLE", "HAN_RELICS", n) end)
		end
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

-- 某馆的建筑类 ID / 建筑 ID
local function HouseCls(house)
	local h = HOUSES[house]
	if not h then return nil end
	local ok, v = pcall(function() return GameInfoTypes[h.clsName] end)
	return ok and v or nil
end

local function HouseBid(house)
	local h = HOUSES[house]
	if not h then return nil end
	local ok, v = pcall(function() return GameInfoTypes[h.building] end)
	return ok and v or nil
end

-- 宝物 id → (所属馆, 建筑类, 馆内槽位)
local function TargetOf(id)
	local i = INDEX[id]
	local d = i and DEFS[i]
	if not d then return nil end
	return d.house, HouseCls(d.house), d.pos
end

-- 按宝物编号取杰作类型；**不要**用 DEFS 的序号：
-- DEFS 是按「馆」重排过的，序号与 T 编号不再一致。
local function GWTypeNum(num)
	local ok, v = pcall(function()
		return GameInfoTypes[GW_PREFIX .. string.format("%02d", num)]
	end)
	return ok and v or nil
end

local function GWTypeIDById(id)
	local num = tonumber(string.match(tostring(id), "T(%d+)"))
	if not num then return nil end
	return GWTypeNum(num)
end

-- 确保首都有三馆；缺哪座建哪座
function R.EnsureMifu(p)
	p = p or Player()
	if not p then return nil end
	local ok, city = pcall(function() return p:GetCapitalCity() end)
	if not ok or not city then return nil end

	for _, house in ipairs(HOUSE_ORDER) do
		local bid = HouseBid(house)
		if bid then
			local ok2, cnt = pcall(function() return city:GetNumBuilding(bid) end)
			if ok2 and (cnt or 0) == 0 then
				local ok3 = pcall(function() city:SetNumRealBuilding(bid, 1) end)
				if ok3 then
					print("[Han] Relics: " .. HOUSES[house].building .. " 立于首都")
					-- 新馆落成 → 请求显示该馆插画。
					-- 但「因获得宝物而建馆」时不弹：紧接着就要弹宝物窗，
					-- 馆插画会被当场顶掉，玩家只看到一闪。
					if not R._granting then
						pcall(function() LuaEvents.HanRelics_ShowHouse(house) end)
					end
				else
					print("[Han] Relics: " .. HOUSES[house].building .. " 建立失败")
				end
			end
		else
			print("[Han] Relics: DB 里没有 " .. tostring(HOUSES[house].building))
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

	local house, cls, slot = TargetOf(id)
	local gwType = GWTypeIDById(id)
	if not cls or not gwType then
		print("[Han] Relics: 缺杰作定义 " .. tostring(id))
		return false
	end

	-- 槽里已是同类型杰作 → 无需处理
	local okCur, cur = pcall(function() return city:GetBuildingGreatWork(cls, slot) end)
	if okCur and cur and cur >= 0 then
		local okT, ct = pcall(function() return Game.GetGreatWorkType(cur) end)
		if okT and ct == gwType then
			return true
		end
	end

	-- 创建杰作实例
	local okNew, idx = pcall(function()
		-- 必须点号：Method 的 C++ 实现从参数 1 开始读，冒号会多传 self
		return Game.CreateGreatWork(gwType, p:GetID(), p:GetCurrentEra(),
			Locale.ConvertTextKey("TXT_KEY_HAN_GW_CREATOR"))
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
	local _, cls, slot = TargetOf(id)
	if not cls then return -1 end
	local ok2, idx = pcall(function() return city:GetBuildingGreatWork(cls, slot) end)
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
					local isOurs = (row.Type == MIFU_BUILDING)
						or (row.Type == "BUILDING_HAN_QILIN")
						or (row.Type == "BUILDING_HAN_SHANGFANG")
					g_GWClasses[#g_GWClasses + 1] = { cls = cid, n = n,
					                                  isMifu = isOurs }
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
	if not city then return 0, false end

	-- 我方杰作类型 → 宝物序号
	local ours = {}
	for i = 1, #DEFS do
		local t = GWTypeIDById(DEFS[i].id)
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
						local gt = Game.GetGreatWorkType(idx)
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

	-- 2) 清空三馆所有槽位，准备按序重排
	pcall(function()
		for _, house in ipairs(HOUSE_ORDER) do
			local c = HouseCls(house)
			if c then
				for slot = 0, HOUSES[house].n - 1 do
					city:SetBuildingGreatWork(c, slot, -1)
				end
			end
		end
	end)

	-- 3) 按收藏顺序填回各馆本槽；缺实例的补建
	for i = 1, #DEFS do
		local d = DEFS[i]
		if R.Has(d.id) then
			local gw = found[i]
			local _, cls, slot = TargetOf(d.id)
			if gw and cls then
				pcall(function() city:SetBuildingGreatWork(cls, slot, gw) end)
			else
				R.PlaceGreatWork(p, d.id)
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

	-- 先落杰作，再记账：这样即使杰作失败也能看出问题。
	-- _granting 期间抑制馆落成插画，避免与宝物窗抢占。
	R._granting = true
	local okPlace, placed = pcall(R.PlaceGreatWork, Player(), id)
	R._granting = false
	if not okPlace or not placed then
		print("[Han] Relics: 杰作入库失败，不记为已拥有 " .. tostring(id))
		return false
	end

	R.SetMask(m + bit)
	print(string.format("[Han] Relics: 获得 %s（%s），共 %d 件",
		id, R.Name(id), R.Count()))
	-- 珍宝入库给「奇观完成」那一档的音效：
	-- 库存里没有「获得宝物」专用键，奇观完成是最贴近「珍贵藏品到手」的一个。
	-- 本文件会被 HanRelicPopup 之类没 include HanChronicleData 的 Context 复用，
	-- 所以这里只调引擎接口，不依赖任何我们自己的模块。
	pcall(function() Events.AudioPlay2DSound("AS2D_INTERFACE_WONDER_COMPLETED") end)
	pcall(function() LuaEvents.HanRelics_Changed() end)

	-- 弹原版杰作窗（HanRelicPopup）。Events are Context 间唯一的通信方式。
	-- 弹窗只需要宝物 id；实例索引仅用于取「创作者」，取不到也不影响显示
	local gwIdx = R.GreatWorkIndexOf(id)
	print(string.format("[Han] Relics: 弹窗 %s (index=%s)", tostring(id), tostring(gwIdx)))
	pcall(function() LuaEvents.HanRelics_ShowGreatWork(id, gwIdx) end)
	return true
end

--==========================================================================================================================
-- 主题组合（Lua 判定，指定具体几件）
--   原版 Building_ThemingBonuses 只能按年代/创作者组合判定，
--   做不出「汉室三宝」这种指名组合，所以这部分在 Lua 里判定并直加。
--   注意：这部分文化不吃政策乘算（引擎只对真杰作产出乘算）。
--==========================================================================================================================
--   house  = 该主题对应哪座馆
--   engine = true 表示已由原版 Building_ThemingBonuses 结算过，
--            Lua 只负责在界面上显示，不再重复加文化
-- key    长描述（用于旧的主题横幅，含宝物清单）
-- name   短名（用于套装行标题，避免文字堆叠）
-- culture 必须与 SQL 里 Building_ThemingBonuses.Bonus 一致（engine=true 的两组）
local THEMES = {
	{ key = "TXT_KEY_HAN_THEME_SANBAO", name = "TXT_KEY_HAN_THEME_SANBAO_NAME",
	  culture = 4, house = "A", engine = false,
	  ids = { "T01", "T03", "T04" } },
	{ key = "TXT_KEY_HAN_THEME_KAIBIAN", name = "TXT_KEY_HAN_THEME_KAIBIAN_NAME",
	  culture = 3, house = "B", engine = true,
	  ids = { "T05", "T06", "T08", "T09" } },
	{ key = "TXT_KEY_HAN_THEME_QYONG",  name = "TXT_KEY_HAN_THEME_QYONG_NAME",
	  culture = 3, house = "C", engine = true,   -- 原为 2，与 SQL 的 Bonus=3 不符
	  ids = { "T02", "T07", "T10" } },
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
	-- 只累加原版主题表做不出来的组合（洛阳武库），其余交给引擎
	local c = 0
	for _, t in ipairs(R.ActiveThemes()) do
		if not t.engine then c = c + t.culture end
	end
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
-- 注意：本文件会被多个 InGameUIAddin Context 分别 include，
-- 而每回合的套装文化只能结算一次。因此这里不再注册事件；
-- 统一由 Lua/Han Script.lua 的 PlayerDoTurn 钩子调用 ApplySetBonuses。
print("[Han] Relics loaded: " .. tostring(R.COUNT_ALL) .. " items")
