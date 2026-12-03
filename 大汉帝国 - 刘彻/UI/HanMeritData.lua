--============================================================================================================
-- HanMeritData.lua — 爵位系统数据层（唯一来源）
--
--   职责：军功爵 / 武功爵的阶数、门槛、价格、名称、效果解析
--   约束：0 行界面代码（不碰 Controls / ContextPtr / 任何 UI 调用）
--   被   ：HanMerit.lua / HanMeritCard.lua / HanMeritPlaque.lua 共同 include
--
--   改动前：ATLAS / MIL_CUM / WU_PRICE / GetD / MilName / WuName 在 3 个文件里各存一份
--   改动后：只在这里维护一次
--============================================================================================================

HanMeritData = {}

--============================================================================================================
-- 一、常量
--============================================================================================================
HanMeritData.ATLAS   = "Han_Merit_atlas"
HanMeritData.MIL_MAX = 12      -- 军功爵 1..12（最高列侯）
HanMeritData.WU_MAX  = 11      -- 武功爵 1..11
HanMeritData.WEI_MAX = 11      -- 军卫名额上限

-- 军功爵：升到第 N+1 级所需的累计战功
HanMeritData.MIL_CUM = { 2, 5, 9, 15, 23, 34, 48, 66, 88, 116, 150 }

-- 武功爵：购买第 N 级的价格
HanMeritData.WU_PRICE = { 100, 150, 200, 300, 450, 650, 900, 1000, 1200, 1500, 2000 }

-- 8-11 级所需纪年（占位：等编年系统接入后改为读玩家 ScriptData 的 HAN_ERA）
-- 武功爵 8/9/10/11 级所需编年点数：元光 12 / 元朔 21 / 元狩 30 / 元鼎 40
HanMeritData.ERA_NEED = { 0, 0, 0, 0, 0, 0, 0, 12, 21, 30, 40 }

--============================================================================================================
-- 二、晋升 ID 缓存（GameInfoTypes 查询有开销）
--============================================================================================================
HanMeritData.PromMil = {}
HanMeritData.PromWu  = {}
for i = 1, HanMeritData.MIL_MAX do
	HanMeritData.PromMil[i] = GameInfoTypes["PROMOTION_HAN_MIL_" .. i]
end
for i = 1, HanMeritData.WU_MAX do
	HanMeritData.PromWu[i] = GameInfoTypes["PROMOTION_HAN_WU_" .. i]
end

--============================================================================================================
-- 三、精英单位（出生带爵）
--============================================================================================================
HanMeritData.Elite = {}

local function AddElite(t)
	local id = GameInfoTypes[t]
	if id then HanMeritData.Elite[id] = true end
end

AddElite("UNIT_HAN_ELITE_RIDER")
AddElite("UNIT_HAN_ELITE_MECH")
AddElite("UNIT_HAN_XUANNV")
AddElite("UNIT_HAN_CROSSBOWMAN")
for info in GameInfo.Units() do
	if info.Type:sub(1, 11) == "UNIT_ELITE_" then
		AddElite(info.Type)
	end
end

--============================================================================================================
-- 四、单位 ScriptData 读写
--     格式：k=v;k=v;  保留其它 mod 写入的数值键
--============================================================================================================
function HanMeritData.Get(unit)
	local d = {}
	local s = unit:GetScriptData() or ""
	for k, v in s:gmatch("([%w_]+)=(%-?%d+)") do d[k] = tonumber(v) end
	d.MIL  = d.MIL  or 0
	d.PTS  = d.PTS  or 0
	d.WU   = d.WU   or 0
	d.CONV = d.CONV or 0
	return d
end

function HanMeritData.Set(unit, d)
	local keys = {}
	for k in pairs(d) do keys[#keys + 1] = k end
	table.sort(keys)
	local out = {}
	for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. tostring(d[k]) end
	unit:SetScriptData(table.concat(out, ";") .. ";")
end

--============================================================================================================
-- 五、名称
--============================================================================================================
function HanMeritData.MilName(lv)
	lv = lv or 0
	if lv <= 0 then return Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NO_RANK") end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. lv)
end

function HanMeritData.WuName(lv)
	lv = lv or 0
	if lv <= 0 then return Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_UNBOUGHT") end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_" .. lv)
end

--============================================================================================================
-- 六、效果解析
--     数据源是各阶晋升的 _HELP 文本（中文），用模式匹配累加
--============================================================================================================

-- 单阶效果原文
function HanMeritData.MilEff(lv)
	if lv <= 0 then return "—" end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. lv .. "_HELP")
end

-- 累计效果原文
function HanMeritData.MilEffCum(lv)
	if lv <= 0 then return "—" end
	local t = {}
	for i = 1, math.min(lv, HanMeritData.MIL_MAX) do
		t[#t + 1] = Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. i .. "_HELP")
	end
	return table.concat(t, "；")
end

-- 累计数值 → 一行文本（爵位面板顶部用）
function HanMeritData.MilSum(lv)
	if lv <= 0 then return "—" end
	local atk, def, mv, hp, sp, heal, sight, dr = 0, 0, 0, 0, 0, 0, 0, 0
	local sp1, sp2, sp3, full, half = false, false, false, false, false
	for i = 1, math.min(lv, HanMeritData.MIL_MAX) do
		local t = Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. i .. "_HELP")
		local n
		n = t:match("攻击 %+(%d+)%%");  if n then atk   = atk   + tonumber(n) end
		n = t:match("防御 %+(%d+)%%");  if n then def   = def   + tonumber(n) end
		n = t:match("移动 %+(%d+)");    if n then mv    = mv    + tonumber(n) end
		n = t:match("生命上限 %+(%d+)");if n then hp    = hp    + tonumber(n) end
		n = t:match("生命 %+(%d+)");    if n then hp    = hp    + tonumber(n) end
		n = t:match("溅射 (%d+)");      if n then sp    = sp    + tonumber(n) end
		n = t:match("击杀回血 (%d+)");  if n then heal  = heal  + tonumber(n) end
		n = t:match("视野 %+(%d+)");    if n then sight = sight + tonumber(n) end
		n = t:match("免伤 (%d+)%%");    if n then dr    = dr    + tonumber(n) end
		if t:find("无视地形", 1, true) then sp1  = true end
		if t:find("无视森林", 1, true) then sp2  = true end
		if t:find("穿越山地", 1, true) then sp3  = true end
		if t:find("满血",     1, true) then full = true end
		if t:find("半血",     1, true) then half = true end
	end
	local p = {}
	if mv    > 0 then p[#p + 1] = "移动+" .. mv end
	if atk   > 0 then p[#p + 1] = "攻击+" .. atk .. "%" end
	if def   > 0 then p[#p + 1] = "防御+" .. def .. "%" end
	if hp    > 0 then p[#p + 1] = "生命+" .. hp end
	if sp    > 0 then p[#p + 1] = "溅射" .. sp end
	if heal  > 0 then p[#p + 1] = "回血" .. heal end
	if sight > 0 then p[#p + 1] = "视野+" .. sight end
	if dr    > 0 then p[#p + 1] = "免伤" .. dr .. "%" end
	if full  then p[#p + 1] = "满血+15%" end
	if half  then p[#p + 1] = "半血+20%" end
	if sp1   then p[#p + 1] = "无视地形" end
	if sp2   then p[#p + 1] = "无视森林" end
	if sp3   then p[#p + 1] = "可穿山" end
	return table.concat(p, "  ")
end

-- 累计效果 → 12 项数组（爵位卡 3×4 网格用）
function HanMeritData.MilEffects(lv)
	local mv, atk, def, hp, sp, heal, sight, dr = 0, 0, 0, 0, 0, 0, 0, 0
	local full, half, ter, forest, mount = false, false, false, false, false
	for i = 1, math.min(lv, HanMeritData.WU_MAX) do
		local t = Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_" .. i .. "_HELP")
		local n
		n = t:match("移动 %+(%d+)");    if n then mv    = mv    + tonumber(n) end
		n = t:match("攻击 %+(%d+)%%");  if n then atk   = atk   + tonumber(n) end
		n = t:match("防御 %+(%d+)%%");  if n then def   = def   + tonumber(n) end
		n = t:match("生命上限 %+(%d+)");if n then hp    = hp    + tonumber(n) end
		n = t:match("生命 %+(%d+)");    if n then hp    = hp    + tonumber(n) end
		n = t:match("溅射 (%d+)");      if n then sp    = sp    + tonumber(n) end
		n = t:match("击杀回血 (%d+)");  if n then heal  = heal  + tonumber(n) end
		n = t:match("视野 %+(%d+)");    if n then sight = sight + tonumber(n) end
		n = t:match("免伤 (%d+)%%");    if n then dr    = dr    + tonumber(n) end
		if t:find("无视地形", 1, true) then ter    = true end
		if t:find("无视森林", 1, true) then forest = true end
		if t:find("穿越山地", 1, true) then mount  = true end
		if t:find("满血",     1, true) then full   = true end
		if t:find("半血",     1, true) then half   = true end
	end
	local o = {}
	o[1]  = mv    > 0 and ("移动+" .. mv)      or nil
	o[2]  = atk   > 0 and ("攻击+" .. atk .. "%") or nil
	o[3]  = def   > 0 and ("防御+" .. def .. "%") or nil
	o[4]  = hp    > 0 and ("生命+" .. hp)      or nil
	o[5]  = sp    > 0 and ("溅射" .. sp)       or nil
	o[6]  = heal  > 0 and ("回血" .. heal)     or nil
	o[7]  = sight > 0 and ("视野+" .. sight)   or nil
	o[8]  = full  and "满血+15%"               or nil
	o[9]  = half  and "半血+20%"               or nil
	o[10] = ter   and "无视地形"                or nil
	o[11] = forest and "无视森林"               or nil
	o[12] = mount and "可穿山"                  or nil
	return o
end

-- 武功爵累计效果 → 条目数组（{kind=..., text=...}）
function HanMeritData.WUItems(lv)
	local v = { gold = 0, move = 0, attack = 0, defense = 0, hold = 0,
	            hp = 0, heal = 0, sight = 0, dr = 0, immune = 0 }
	for i = 1, math.min(lv, HanMeritData.WU_MAX) do
		local t = Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_" .. i .. "_HELP")
		for seg in t:gmatch("[^；]+") do
			local n
			n = seg:match("维护费 [−%-](%d+)"); if n then v.gold    = v.gold    + tonumber(n) end
			n = seg:match("移动 %+(%d+)");      if n then v.move    = v.move    + tonumber(n) end
			n = seg:match("攻击 %+(%d+)%%");    if n then v.attack  = v.attack  + tonumber(n) end
			n = seg:match("防御 %+(%d+)%%");    if n then v.defense = v.defense + tonumber(n) end
			n = seg:match("驻守再 %+(%d+)%%");  if n then v.hold    = v.hold    + tonumber(n) end
			n = seg:match("生命上限 %+(%d+)");  if n then v.hp      = v.hp      + tonumber(n) end
			n = seg:match("生命 %+(%d+)");      if n then v.hp      = v.hp      + tonumber(n) end
			n = seg:match("击杀回血 (%d+)");    if n then v.heal    = v.heal    + tonumber(n) end
			n = seg:match("视野 %+(%d+)");      if n then v.sight   = v.sight   + tonumber(n) end
			n = seg:match("无视伤害 (%d+)%%");  if n then v.dr      = v.dr      + tonumber(n) end
			n = seg:match("免伤 (%d+)%%");      if n then v.dr      = v.dr      + tonumber(n) end
			n = seg:match("免疫 (%d+)%%");      if n then v.immune  = v.immune  + tonumber(n) end
		end
	end
	local items = {}
	if v.gold    > 0 then items[#items + 1] = { kind = "gold",    text = "维护费 −" .. v.gold } end
	if v.move    > 0 then items[#items + 1] = { kind = "move",    text = "移动 +" .. v.move } end
	if v.attack  > 0 then items[#items + 1] = { kind = "attack",  text = "攻击 +" .. v.attack .. "%" } end
	if v.defense > 0 then items[#items + 1] = { kind = "defense", text = "防御 +" .. v.defense .. "%" } end
	if v.hold    > 0 then items[#items + 1] = { kind = "hold",    text = "驻守 +" .. v.hold .. "%" } end
	if v.hp      > 0 then items[#items + 1] = { kind = "hp",      text = "生命 +" .. v.hp } end
	if v.heal    > 0 then items[#items + 1] = { kind = "heal",    text = "回血 " .. v.heal } end
	if v.sight   > 0 then items[#items + 1] = { kind = "sight",   text = "视野 +" .. v.sight } end
	if v.dr      > 0 then items[#items + 1] = { kind = "dr",      text = "免伤 " .. v.dr .. "%" } end
	if v.immune  > 0 then items[#items + 1] = { kind = "immune",  text = "免疫 " .. v.immune .. "%" } end
	return items
end

--============================================================================================================
-- 七、派生查询
--============================================================================================================
function HanMeritData.IsEliteType(ut)
	if HanMeritData.Elite[ut] then return true end
	local info = GameInfo.Units[ut]
	if info and info.ProjectPrereq and info.ProjectPrereq ~= "" then return true end
	if info and info.Type and info.Type:find("ELITE", 1, true) then return true end
	return false
end

-- 已占用的军卫名额：以存活单位的实际 WU 为准。
-- 不依赖 HAN_WEI_USED：该键没有写入者，且单位阵亡后名额必须自然释放。
function HanMeritData.GetWeiUsed()
	local p = Players[Game.GetActivePlayer()]
	if not p then return 0 end
	local n = 0
	for u in p:Units() do
		if not u:IsDead() then
			local d = HanMeritData.Get(u)
			if d and (d.WU or 0) >= 11 then n = n + 1 end
		end
	end
	return n
end

-- 编年：当前纪年序号与点数；数据层未载入时保留安全回退。
function HanMeritData.GetEraIndex()
	if HanChronicleData and HanChronicleData.GetEraIndex then
		return HanChronicleData.GetEraIndex()
	end
	return 0
end

function HanMeritData.GetEraPoints()
	if HanChronicleData and HanChronicleData.GetPoints then
		return HanChronicleData.GetPoints()
	end
	return 0
end

function HanMeritData.GetWeiMax()
	if HanChronicleData and HanChronicleData.GetWeiMax then
		return HanChronicleData.GetWeiMax()
	end
	return HanMeritData.WEI_MAX
end

--============================================================================================================
-- 八、晋升槽位表
--============================================================================================================
HanMeritData.SLOT_PROMOS = {
	"PROMOTION_MOBILITY", "PROMOTION_SHOCK_1", "PROMOTION_DRILL_1", "PROMOTION_MARCH",
	"PROMOTION_BARRAGE_1", "PROMOTION_MEDIC", "PROMOTION_SENTRY", "PROMOTION_MARCH",
	"PROMOTION_MARCH", "PROMOTION_COVER_1", "PROMOTION_WOODSMAN",
	"PROMOTION_ALTITUDE_TRAINING",
}

HanMeritData.WU_PROMOS = {
	move = "PROMOTION_MOBILITY", attack = "PROMOTION_SHOCK_1",
	defense = "PROMOTION_DRILL_1", hp = "PROMOTION_MARCH",
	heal = "PROMOTION_MEDIC", sight = "PROMOTION_SENTRY",
	dr = "PROMOTION_COVER_1", immune = "PROMOTION_COVER_1",
	hold = "PROMOTION_DRILL_1", other = "PROMOTION_MOBILITY",
}

print("[Han] MeritData loaded: MIL_MAX=" .. HanMeritData.MIL_MAX
	.. " WU_MAX=" .. HanMeritData.WU_MAX
	.. " promoTip=" .. tostring(HanMeritData.PromMil[1]))
