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

-- 爵位晋升数值表（HanMeritNums.lua 由 SQL/Han_Merit.sql 生成）
include("HanMeritNums")

HanMeritData = {}

--============================================================================================================
-- 一、常量
--============================================================================================================
HanMeritData.ATLAS   = "Han_Merit_atlas"
HanMeritData.MIL_MAX = 12      -- 军功爵 1..12（最高列侯）
HanMeritData.WU_MAX  = 11      -- 武功爵 1..11
HanMeritData.WEI_MAX = 11      -- 军卫名额上限

-- 军功爵：升到第 N+1 级所需的累计战功
-- 军功爵累计门槛（11 级：右庶长）
--	2026-12-13 下调：原 {2,5,9,15,23,34,48,66,88,116,150}
--	依据 136 回合无头实测（回合 90→226，9133 场战斗）：
--	  旧门槛下一整局打完全军最高只到 5 级，11 级阶梯有 6 级永远够不到。
--	  新门槛约 9~13 个单位可到 11 级（下城项修好后），符合「大庶长是精锐荣誉」。
--	  2026-12-14 微调：10→11 级台阶 9 分 → 14 分（46/52/66）。
--	    原 49/57/66 时实测「10 级 0~1 人、11 级 8~9 人」，两级台阶被跳过；
--	    拉开后终局 10 级 4 人、11 级 9 人，每级都有人。
HanMeritData.MIL_CUM = { 2, 4, 7, 11, 16, 23, 31, 40, 46, 52, 66 }

-- 武功爵：购买第 N 级的价格
HanMeritData.WU_PRICE = { 100, 150, 200, 300, 450, 650, 900, 1000, 1200, 1500, 2000 }

-- 8-11 级所需编年点数（= 功勋总分，与 HanChronicleData.ERAS 的 threshold 同源）
-- 武功爵 8/9/10/11 级分别对应元光 24 / 元朔 42 / 元狩 60 / 元鼎 80。
-- ⚠️ 必须与 ERAS.threshold 保持一致：曾因阈值翻倍而此表漏改，
--    导致 8~11 级在纪年到达之前就能购买（提前约一倍）。
HanMeritData.ERA_NEED = { 0, 0, 0, 0, 0, 0, 0, 24, 42, 60, 80 }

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

-- 精英判定改为数据驱动，不再硬编码名单：
--   单位的 ProjectPrereq 指向一个「全局只能完成一次」的项目（MaxGlobalInstances == 1）
--   → 该单位是唯一精英。
--   这样自动覆盖我们自己的（期门禁军/承影机甲/玄女战机）与 SP 的全部限量单位，
--   同时排除核弹（曼哈顿计划 MaxGlobal=-1）、海军探索（卡拉维尔/护卫舰）等
--   「需项目但不限量」的普通单位。
for info in GameInfo.Units() do
	local pj = info.ProjectPrereq
	if pj and pj ~= "" and pj ~= "NULL" then
		local proj = GameInfo.Projects[pj]
		if proj and proj.MaxGlobalInstances == 1 then
			HanMeritData.Elite[info.ID] = true
		end
	end
end

-- 次级：可重复获得的特供单位，出生给 2 级
HanMeritData.Junior = {}
for _, t in ipairs({ "UNIT_HAN_CROSSBOWMAN", "UNIT_HAN_VASSAL_MOUNTEDXBOW" }) do
	local id = GameInfoTypes[t]
	if id then HanMeritData.Junior[id] = true end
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

--======================================================================================
-- 六、效果汇总
--
--   累计效果文本是**预生成**的：阶数固定（军功 12 阶），数值静态（来自
--   SQL/Han_Merit.sql），所以每一阶的累计摘要就是确定的一句话，直接写在
--   XML 的 TXT_KEY_HAN_MERIT_SUM_<lv> 里，由 gen_merit_sum_text.py 生成。
--
--   早先这里是运行时拼装（名词表 + 格式串 + string.format），
--   也考虑过直接拼晋升的 HELP 说明，但 HELP 是「单阶」文本，
--   拼 12 阶会得到 12 段话且同类加成不合并（防御 +12% 与 +18% 并列），
--   既放不下也不好读。预生成可以预先合并成「防御 +30%」。
--
--   改数值 → 改 SQL → 重跑 gen_merit_sum_text.py（sync_balance.py 会带上）。
--======================================================================================
function HanMeritData.MilSum(lv)
	lv = tonumber(lv) or 0
	if lv <= 0 then return "—" end
	if lv > HanMeritData.MIL_MAX then lv = HanMeritData.MIL_MAX end

	local key = "TXT_KEY_" .. "HAN_MERIT_SUM_" .. lv
	local ok, v = pcall(function() return Locale.ConvertTextKey(key) end)
	if ok and v and v ~= "" and v ~= key then return v end
	return "—"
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
