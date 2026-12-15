-- 精简爵位卡 · 对齐设计稿：160 球徽 + 属性行 + 3×4 效果 + 主次路线互换
include("IconSupport")
include("InstanceManager")
include("HanHou")
include("HanMeritData")
include("HanCivGate")
include("HanChronicleData")
include("HanDebug")
print("[Han] MeritCard loading")

-- 界面文案统一走文本键（英文环境不再出现硬编码中文）
local function T(k, ...)
	return Locale.ConvertTextKey(k, ...)
end

-- 侯国择地列表的地形着色：按地块类型判断，不用本地化地名做字符串匹配
local TC_HILL   = Vector4(0.80, 0.68, 0.45, 1)
local TC_GRASS  = Vector4(0.66, 0.82, 0.55, 1)
local TC_PLAINS = Vector4(0.72, 0.78, 0.52, 1)
local TC_DESERT = Vector4(0.80, 0.74, 0.56, 1)
local TC_TUNDRA = Vector4(0.62, 0.66, 0.58, 1)
local TC_SNOW   = Vector4(0.82, 0.86, 0.90, 1)
local function PickTerrainColor(plot)
	if plot == nil then return nil end
	if plot:IsHills() then return TC_HILL end
	local t = plot:GetTerrainType()
	local G = GameInfoTypes
	if G == nil or t == nil then return nil end
	if t == G.TERRAIN_GRASS then return TC_GRASS end
	if t == G.TERRAIN_PLAINS then return TC_PLAINS end
	if t == G.TERRAIN_DESERT then return TC_DESERT end
	if t == G.TERRAIN_TUNDRA then return TC_TUNDRA end
	if t == G.TERRAIN_SNOW then return TC_SNOW end
	return nil
end

local ATLAS=HanMeritData.ATLAS   -- 显示用主图集；fill 版只作进度填充
local MIL_CUM=HanMeritData.MIL_CUM
local WU_PRICE=HanMeritData.WU_PRICE
local SMALL=OptionsManager.GetSmallUIAssets() and not UI.IsTouchScreenEnabled()
local g_Unit=nil; local g_UnitID=-1; local g_Open=false
-- 这两个 local 在文件后半段才真正赋值；先声明避免 Open() 里解析成全局 nil。
local g_Dbg=false
local RefreshDbg

local GetD=HanMeritData.Get
local MilName=HanMeritData.MilName
local WuName=HanMeritData.WuName
local GetWei=HanMeritData.GetWeiUsed
local IsEliteType=HanMeritData.IsEliteType
local function SetIcon(ctl,pid)
	local info=GameInfo.UnitPromotions[pid]
	if info then IconHookup(info.PortraitIndex,32,info.IconAtlas,ctl) end
end
-- 12 格横向晋升带的槽位 X（与 XML 的 SlotTint/SlotDark/PromoIcon 一致）
-- 复刻 UnitPanel：单个 Stack + InstanceManager，12 格贴排
local BAND_RGB = {
	{181 / 255, 138 / 255, 90 / 255},    -- 士 · 铜
	{174 / 255, 185 / 255, 191 / 255},   -- 大夫 · 银
	{226 / 255, 197 / 255, 129 / 255},   -- 卿 · 金
	{217 / 255, 138 / 255, 106 / 255},   -- 侯 · 朱
}
local BAND_OF = {1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 4}
local BAR_MIL = {206 / 255, 158 / 255, 74 / 255}     -- 主条：军功=金
local BAR_WU = {176 / 255, 120 / 255, 64 / 255}      -- 主条：武功=铜
local GREEN = {127 / 255, 191 / 255, 95 / 255}       -- 阶段条：亮绿
local GREEN_HI = {150 / 255, 209 / 255, 110 / 255}   -- 当前段更亮
local STAGE_MIL = {4, 4, 3, 1}
local STAGE_WU = {4, 3, 4, 1}   -- 军卫属卿；第 4 段为共用顶点「列侯」
local GOLD = {196 / 255, 158 / 255, 92 / 255}      -- 压暗的金，不再发白
local SILVER = {132 / 255, 146 / 255, 160 / 255}    -- 压暗的银
local STEP = 32            -- 32 格，不重叠
local X0 = 30

local g_PromoIM = nil

local function PaintStageBar(route, lv)
	local segs = (route == "MIL") and STAGE_MIL or STAGE_WU
	local cum = {}
	local acc = 0
	for i = 1, #segs do cum[i] = acc; acc = acc + segs[i] end

	local x = X0
	for i = 1, 4 do
		local bg = Controls["StageBg" .. i]
		local fl = Controls["StageFill" .. i]
		if not segs[i] then
			if bg then bg:SetHide(true) end
			if fl then fl:SetHide(true) end
		else
			local w = segs[i] * STEP - 3
			if bg then
				bg:SetHide(false)
				bg:SetOffsetVal(x, 338)
				bg:SetSizeVal(w, 6)
			end
			if fl then
				local done = math.max(0, math.min(segs[i], lv - cum[i]))
				if done > 0 then
					fl:SetHide(false)
					fl:SetOffsetVal(x, 338)
					fl:SetSizeVal(math.max(2, math.floor(w * done / segs[i])), 6)
					local c = (lv > cum[i] and lv <= cum[i] + segs[i]) and GREEN_HI or GREEN
					fl:SetColor(Vector4(c[1], c[2], c[3], 1))
				else
					fl:SetHide(true)
				end
			end
			x = x + segs[i] * STEP
		end
	end

	local dm = Controls.StageDiamond
	if dm then
		if lv >= 1 and lv <= 12 then
			dm:SetHide(false)
			dm:SetOffsetVal(X0 + (lv - 1) * STEP + 9, 333)
			-- 注意：cum 存的是「本段之前」的累计（MIL = {0,4,8,11}），
			-- 末值 11 小于第 12 阶「列侯」。所以循环必须用 stage < #segs 兜住，
			-- 否则 lv=12 时 12 > cum[4]=11 恒成立，stage 无限增长 → 卡死游戏线程。
			local stage = 1
			while stage < #segs and lv > (cum[stage + 1] or 0) do
				stage = stage + 1
			end
			stage = math.min(stage, #segs)
			local c = BAND_RGB[stage] or GOLD
			dm:SetColor(Vector4(c[1], c[2], c[3], 1))
		else
			dm:SetHide(true)
		end
	end
end

-- UTF-8 按「字符」计数与截断。
--   Lua 5.1 的 # 和 string.sub 都是按**字节**，中文一个字 3 字节，
--   直接 sub(1, 22) 会把某个汉字的 UTF-8 序列劈成两半 → 界面显示乱码
--   （爵位卡「11 级」下面那行就是这个原因：大庶长的效果文本被切在第 8 个字的中间）。
local function utf8CharLen(b)
	if b >= 0xF0 then return 4
	elseif b >= 0xE0 then return 3
	elseif b >= 0xC0 then return 2
	end
	return 1
end

local function Utf8Len(s)
	local i, n = 1, 0
	while i <= #s do
		i = i + utf8CharLen(s:byte(i))
		n = n + 1
	end
	return n
end

-- 取前 n 个字符
local function Utf8Sub(s, n)
	local i, c = 1, 0
	while i <= #s and c < n do
		i = i + utf8CharLen(s:byte(i))
		c = c + 1
	end
	return s:sub(1, i - 1)
end

-- 单行爵位效果：超长按 "；" 截断（中文 14pt 在 460 宽约 22 字）
local function ShortEffect(key)
	local txt = Locale.ConvertTextKey(key)
	if not txt or txt == key or txt == "" then return "" end
	-- 只按分号取第一段。
	--   旧实现按「字符数」硬截，会把 [COLOR_POSITIVE_TEXT]/[ICON_x] 这类标记切成两半；
	--   Civ5 遇到没闭合的标记会把后面整段吞掉，于是只剩「攻击时」这样的残句。
	--   另外 Lua 的字符串模式是**按字节**匹配的，不能用 "[^；;]" 这种字节类（中文的
	--   EF/BC/9B 字节会被当成 ；），必须用 plain find 定位分隔符再 sub。
	local p1 = txt:find("；", 1, true)
	local p2 = txt:find(";", 1, true)
	local cut = math.min(p1 or #txt + 1, p2 or #txt + 1)
	local out = (cut <= #txt) and txt:sub(1, cut - 1) or txt
	-- 卡片里这行现在是两行（WrapWidth 282 / 高 34），上限放到 40 个可见字符；
	-- 仍然按「标记整体 / 整字」安全截断，绝不切在标记或汉字中间
	local vis = out:gsub("%[[^%]]*%]", "")
	if Utf8Len(vis) <= 40 then return out end
	local res, n, i = {}, 0, 1
	while i <= #out and n < 40 do
		local tag = out:match("^%[[^%]]*%]", i)
		if tag then
			res[#res + 1] = tag
			i = i + #tag
		else
			local ch = out:sub(i, i):match("^[%z\1-\127\194-\244][\128-\191]*") or out:sub(i, i)
			res[#res + 1] = ch
			n = n + 1
			i = i + #ch
		end
	end
	return table.concat(res) .. "…"
end

local function ShowPromosInner(route, lv)
	if not g_PromoIM then
		g_PromoIM = InstanceManager:new("PromoCell", "PromoRoot", Controls.PromoStack)
	end
	g_PromoIM:ResetInstances()

	for i = 1, 12 do
		local inst = g_PromoIM:GetInstance()
		local pid = (route == "MIL" or i == 12) and ("PROMOTION_HAN_MIL_" .. i)
		                                         or ("PROMOTION_HAN_WU_" .. i)
		local info = GameInfo.UnitPromotions[pid]
		if info then
			IconHookup(info.PortraitIndex, 32, info.IconAtlas, inst.PromoIcon)
		end
		-- 第 12 格「列侯」是两条线共用的同一个晋升
		local tipKey = (i == 12) and ("TXT_KEY_PROMOTION_HAN_MIL_" .. i)
		                                or ((route == "MIL" and "TXT_KEY_PROMOTION_HAN_MIL_" or "TXT_KEY_PROMOTION_HAN_WU_") .. i)
		local tipName = Locale.ConvertTextKey(tipKey)
		local tipHelp = Locale.ConvertTextKey(tipKey .. "_HELP")
		inst.PromoIcon:SetToolTipString(tipName .. "[NEWLINE]" .. tipHelp)

		local gained = (i <= lv)
		local rgb = BAND_RGB[BAND_OF[i]]

		-- 不再给格子加底色（图标自带盘面）；只区分已得/未得
		if gained then
			inst.PromoIcon:SetAlpha(1)
		else
			inst.PromoIcon:SetAlpha((i == lv + 1) and 0.85 or 0.5)
		end

		if i == lv then
			inst.PromoRing:SetColor(Vector4(GOLD[1], GOLD[2], GOLD[3], 0.9))
			inst.PromoRing:SetHide(false)
		elseif i == lv + 1 then
			inst.PromoRing:SetColor(Vector4(SILVER[1], SILVER[2], SILVER[3], 0.9))
			inst.PromoRing:SetHide(false)
		else
			inst.PromoRing:SetHide(true)
		end
	end

	local st = Controls.PromoStack
	if st then
		st:CalculateSize()
		st:ReprocessAnchoring()
	end

	PaintStageBar(route, lv)

	if lv >= 1 and lv <= 12 then
		-- 当前爵名跟随对应格子的横向中心（卡片中心 260）
		Controls.CurName:SetOffsetVal(X0 + (lv - 1) * STEP + 16 - 260, 386)
		Controls.CurName:SetText((route == "MIL" or lv == 12) and MilName(lv) or WuName(lv))
		Controls.CurName:SetHide(false)
		-- 淡色圆点的位置保持默认（不显示）
	else
		Controls.CurName:SetHide(true)
	end
end

local function ShowPromos(route, lv)
	local ok, err = pcall(ShowPromosInner, route, lv)
	if not ok then
		print("[Card] ShowPromos 失败: " .. tostring(err))
	end
end

local function Render(u)
	if not u then return end
	local d=GetD(u)
	local p=Players[Game.GetActivePlayer()]
	local wuPrimary=(d.MIL==0 and d.WU>0)

	local nm=u:GetName()
	if nm and nm:sub(1,8)=="TXT_KEY_" then nm=Locale.ConvertTextKey(nm) end
	Controls.CardName:SetText(nm or "")
	Controls.CardType:SetText(IsEliteType(u:GetUnitType()) and T("TXT_KEY_HAN_MERIT_ELITE") or "")
	local uinfo=GameInfo.Units[u:GetUnitType()]
	-- 单位类型：优先用运行期 UnitCombatType，再兜底远近战
	local tname = ""
	local okc, uct = pcall(function() return u:GetUnitCombatType() end)
	if okc and uct ~= nil then
		local uctype = GameInfo.UnitCombatInfos[uct]
		if uctype and uctype.Description then
			tname = Locale.ConvertTextKey(uctype.Description)
		end
	end
	if tname == "" then
		tname = u:IsRanged() and T("TXT_KEY_HAN_MERIT_KIND_RANGED") or T("TXT_KEY_HAN_MERIT_KIND_MELEE")
	end
	Controls.CardSub:SetText(T("TXT_KEY_CIV_SP_HAN_SHORT_DESC").." · "..tname)

	-- 单位头像：原版传的是「单位类型 ID」（CityBanner 等都这么用），不是单位实例 ID
	local okp, poff, patlas = pcall(function()
		return UI.GetUnitPortraitIcon(u:GetUnitType(), Game.GetActivePlayer())
	end)
	if okp and poff ~= nil and patlas ~= nil and patlas ~= "" then
			local okh, err = pcall(function()
			IconHookup(poff, 128, patlas, Controls.UnitPortrait)
		end)
		end

	-- 属性行
	local str=u:GetBaseCombatStrength() or 0
	local moveDenom=GameDefines["MOVE_DENOMINATOR"] or 60
	local mov=math.floor((u:MaxMoves() or 0)/moveDenom)
	local rng=0
	local ok,rv=pcall(function() return u:Range() end)
	if ok then rng=rv or 0 end
	Controls.StatVal1:SetText(T("TXT_KEY_HAN_MERIT_STAT_STR").." [ICON_STRENGTH] "..str)
	Controls.StatVal2:SetText(T("TXT_KEY_HAN_MERIT_STAT_MOVE").." [ICON_MOVES] "..mov)
	Controls.StatVal3:SetText(T("TXT_KEY_HAN_MERIT_STAT_RANGE").." [ICON_RANGE_STRENGTH] "..(rng>0 and rng or "—"))

	-- 时代横幅：沿用历史事件窗口的做法（SetTextureAndResize）
	local ERA_INDEX = {
		ERA_ANCIENT = 1, ERA_CLASSICAL = 2, ERA_MEDIEVAL = 3, ERA_RENAISSANCE = 4,
		ERA_INDUSTRIAL = 5, ERA_MODERN = 6, ERA_WORLDWAR = 7, ERA_POSTMODERN = 8,
		ERA_INFORMATION = 9, ERA_FUTURE = 10,
	}
	local pEra = Players[Game.GetActivePlayer()]
	local eraID, eraType, eraIdx = 0, "?", 1
	if pEra then
		local okE, e = pcall(function() return pEra:GetCurrentEra() end)
		if okE and e then eraID = e end
		local okRow, eraRow = pcall(function() return GameInfo.Eras[eraID] end)
		if okRow and eraRow and eraRow.Type then eraType = eraRow.Type end
		eraIdx = ERA_INDEX[eraType] or math.max(1, math.min(10, eraID + 1))
	end
	if Controls.EraBanner then
		pcall(function()
			Controls.EraBanner:SetTextureAndResize("Han_MeritEra" .. eraIdx .. ".dds")
		end)
	end

	print("[Card] prim text ok")
	if wuPrimary then
		Controls.PrimHeader:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU"))
		Controls.SecHeader:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL"))
		if d.WU > 0 then
			IconHookup(11+d.WU,128,ATLAS,Controls.PrimIcon)
			Controls.PrimIcon:SetAlpha(1)
		else
			IconHookup(0, 128, "HAN_MERIT_NONE", Controls.PrimIcon)
			Controls.PrimIcon:SetAlpha(1)
		end
		Controls.PrimName:SetText(WuName(d.WU))
		Controls.PrimSub:SetText(T("TXT_KEY_HAN_MERIT_LEVEL_FMT", d.WU))
		if d.WU > 0 then
			Controls.PrimEffect:SetText(ShortEffect("TXT_KEY_PROMOTION_HAN_WU_"..d.WU.."_HELP"))
			Controls.PrimEffect:SetHide(false)
		else
			Controls.PrimEffect:SetHide(true)
		end
		Controls.PrimProg:SetText(d.WU.." / 11")
		local nxt=WU_PRICE[d.WU+1]
		Controls.PrimNext:SetText(nxt and (WuName(d.WU+1).." · [ICON_GOLD] "..nxt) or "MAX")
		local wuPrice = WU_PRICE[d.WU+1] or 0
		local goldNow = p:GetGold() or 0
		local gpct = (wuPrice > 0) and math.min(1, goldNow / wuPrice) or 1
		Controls.PrimBarFill:SetSizeVal(math.max(4, math.floor(286 * gpct)), 8)
		Controls.PrimBarFill:SetColor(Vector4(BAR_WU[1], BAR_WU[2], BAR_WU[3], 1))
		Controls.PrimSrc:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_GOLD").." "..p:GetGold().." · "..Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_WEI").." "..GetWei().." / "..HanMeritData.GetWeiMax())
		print("[Card] before ShowPromos WU")
		ShowPromos("WU", d.WU)
		print("[Card] after ShowPromos WU")
		local helpWU=Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_"..(d.WU>0 and d.WU or 1).."_HELP")
		Controls.PrimIcon:SetToolTipString(helpWU)
		Controls.PrimName:SetToolTipString(helpWU)
		IconHookup(0, 64, "HAN_MERIT_NONE", Controls.SecIcon)
		Controls.SecIcon:SetAlpha(0.95)
		Controls.SecName:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL"))
		Controls.SecSub:SetText(T("TXT_KEY_HAN_MERIT_FROZEN_TAG"))
		Controls.SecState:SetText("")
		Controls.SecWarn:SetText("")
		Controls.ActionBtn:SetOffsetVal(352,228)
		Controls.ActionBtn:SetHide(not (d.WU<11))
		Controls.ActionLabel:SetText(T("TXT_KEY_HAN_MERIT_BUY"))
		-- 千夫（7 级）且未折算：折算单独占一个按钮，不再和购爵抢同一个
		--   —— 原来折算优先，导致 8~11 级根本买不了。
		if Controls.ActionBtn2 then
			Controls.ActionBtn2:SetOffsetVal(246,228)
			Controls.ActionBtn2:SetHide(not (d.WU==7 and d.CONV==0))
			Controls.ActionBtn2:SetToolTipString(T("TXT_KEY_HAN_MERIT_CONVERT_TIP"))
			if Controls.ActionLabel2 then Controls.ActionLabel2:SetText(T("TXT_KEY_HAN_MERIT_CONVERT")) end
		end
	else
		Controls.PrimHeader:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL"))
		Controls.SecHeader:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU"))
		if d.MIL > 0 then
			IconHookup(d.MIL-1,128,ATLAS,Controls.PrimIcon)
			Controls.PrimIcon:SetAlpha(1)
		else
			IconHookup(0, 128, "HAN_MERIT_NONE", Controls.PrimIcon)
			Controls.PrimIcon:SetAlpha(1)
		end
		Controls.PrimName:SetText(MilName(d.MIL))
		Controls.PrimSub:SetText(T("TXT_KEY_HAN_MERIT_LEVEL_FMT", d.MIL))
		if d.MIL > 0 then
			Controls.PrimEffect:SetText(ShortEffect("TXT_KEY_PROMOTION_HAN_MIL_"..d.MIL.."_HELP"))
			Controls.PrimEffect:SetHide(false)
		else
			Controls.PrimEffect:SetHide(true)
		end
		local nxt=MIL_CUM[d.MIL+1]
		Controls.PrimProg:SetText(d.PTS.." / "..(nxt or "—"))
		if d.MIL>=12 then
			Controls.PrimNext:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_HOU_TITLE"))
		elseif d.MIL>=11 then
			Controls.PrimNext:SetText(T("TXT_KEY_HAN_MERIT_NEXT_LIEHOU"))
		else
			Controls.PrimNext:SetText(nxt and (T("TXT_KEY_HAN_MERIT_NEXT").." "..MilName(d.MIL+1)) or "MAX")
		end
		local pct=nxt and math.min(1,d.PTS/nxt) or 1
		Controls.PrimBarFill:SetSizeVal(math.max(4,math.floor(286*pct)),8)
		Controls.PrimBarFill:SetColor(Vector4(BAR_MIL[1], BAR_MIL[2], BAR_MIL[3], 1))
		Controls.PrimSrc:SetText(T("TXT_KEY_HAN_MERIT_ACC_PTS").." "..d.PTS)
		print("[Card] before ShowPromos MIL")
		ShowPromos("MIL", d.MIL)
		print("[Card] after ShowPromos MIL")
		local helpMIL=Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_"..(d.MIL>0 and d.MIL or 1).."_HELP")
		Controls.PrimIcon:SetToolTipString(helpMIL)
		Controls.PrimName:SetToolTipString(helpMIL)
		-- 副：武功
		if d.WU>0 then
			IconHookup(11+d.WU,64,ATLAS,Controls.SecIcon)
			Controls.SecIcon:SetAlpha(1)
			Controls.SecName:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU").." · "..WuName(d.WU))
			Controls.SecSub:SetText(Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_"..d.WU.."_HELP"))
		else
			IconHookup(0, 64, "HAN_MERIT_NONE", Controls.SecIcon)
			Controls.SecIcon:SetAlpha(0.95)
			Controls.SecName:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU").." · "..Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_UNBOUGHT"))
			Controls.SecSub:SetText(T("TXT_KEY_HAN_MERIT_WU_START_FMT",
				T("TXT_KEY_PROMOTION_HAN_WU_1"), WU_PRICE[1] or 100))
		end
		local show=false; local label=""; local tip=""
		if d.MIL>0 then
			tip=T("TXT_KEY_HAN_MERIT_TIP_MIL_LOCKED")
		elseif d.WU<11 then
			tip=T("TXT_KEY_HAN_MERIT_TIP_FREEZE")
			show=true; label=T("TXT_KEY_HAN_MERIT_BUY")
		else
			tip=T("TXT_KEY_HAN_MERIT_TIP_WU_MAX")
		end
		Controls.SecState:SetText("")
		Controls.SecWarn:SetText("")
		Controls.ActionBtn:SetToolTipString(tip)
		-- 军功爵为主时，「购爵」属于底部武功爵区块
		Controls.ActionBtn:SetOffsetVal(352,446)
		Controls.ActionBtn:SetHide(not show)
		Controls.ActionLabel:SetText(label)
		-- 折算按钮（千夫未折算、且未走军功路线）：与购爵分列两个按钮
		if Controls.ActionBtn2 then
			Controls.ActionBtn2:SetOffsetVal(246,446)
			Controls.ActionBtn2:SetHide(not (d.MIL==0 and d.WU==7 and d.CONV==0))
		Controls.ActionBtn2:SetToolTipString(T("TXT_KEY_HAN_MERIT_CONVERT_TIP"))
			if Controls.ActionLabel2 then Controls.ActionLabel2:SetText(T("TXT_KEY_HAN_MERIT_CONVERT")) end
		end
	end
	-- 已封侯国：把「封地：建立侯国」换成真实封号与封地
	local hSlot, hRec = HanHou.SlotOfUnit(u:GetID())
	if hRec then
		Controls.PrimEffect:SetText(Locale.ConvertTextKey(
			"TXT_KEY_HAN_HOU_FIEF_FMT",
			HanHou.TitleOf(hRec, hSlot),
			HanHou.JunNameOf(hRec),
			HanHou.CountyNameOf(hRec)))
		Controls.PrimEffect:SetHide(false)
	end
	print("[Card] render end")
end

local g_ToastUntil=0
local function CardToastTick()
	if os.clock() > g_ToastUntil then
		Controls.CardLevelUpText:SetHide(true)
		Controls.CardLevelUpGlow:SetHide(true)
		ContextPtr:SetUpdate(nil)
	end
end
LuaEvents.HanMerit_LevelUp.Add(function(unitID,kind,level)
	if not g_Open or not g_Unit or g_Unit:GetID()~=unitID then return end
	local nm = (kind=="MIL") and MilName(level) or WuName(level)
	Controls.CardLevelUpText:SetText(T((kind=="MIL")
		and "TXT_KEY_HAN_MERIT_TOAST_MIL" or "TXT_KEY_HAN_MERIT_TOAST_WU", nm))
	Controls.CardLevelUpText:SetHide(false)
	Controls.CardLevelUpGlow:SetHide(false)
	g_ToastUntil=os.clock()+3
	ContextPtr:SetUpdate(CardToastTick)
end)

local function Close()
	if not g_Open then return end
	g_Open=false
	UIManager:DequeuePopup(ContextPtr)
	if UI.decTurnTimerSemaphore then UI.decTurnTimerSemaphore() end
	Controls.Card:SetHide(true); Controls.BGBlock:SetHide(true); ContextPtr:SetHide(true)
	Controls.CardLevelUpText:SetHide(true); Controls.CardLevelUpGlow:SetHide(true)
	g_Unit=nil; g_UnitID=-1
end
local function Open(unitID)
	local p=Players[Game.GetActivePlayer()]
	local u=p and p:GetUnitByID(unitID)
	if not u or not u:IsCombatUnit() then return end
	if not p or not p:IsHuman() or not HanCiv.IsHan(p) then return end
	g_Unit=u; g_UnitID=unitID
	Render(u)
	if not g_Open then
		g_Open=true
		ContextPtr:SetHide(false); Controls.BGBlock:SetHide(false); Controls.Card:SetHide(false)
	if g_Dbg and Controls.DbgPanel then Controls.DbgPanel:SetHide(false); RefreshDbg() end
	HouToggle(false)
		UIManager:QueuePopup(ContextPtr,PopupPriority.InGameUtmost)
		if UI.incTurnTimerSemaphore then UI.incTurnTimerSemaphore() end
	end
end
local function InputHandler(uiMsg,wParam,lParam)
	if g_Open and uiMsg==KeyEvents.KeyDown and wParam==Keys.VK_ESCAPE then Close(); return true end
end
ContextPtr:SetInputHandler(InputHandler)

Controls.CardClose:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_CLOSE"))
Controls.CardClose:RegisterCallback(Mouse.eLClick,Close)
Controls.CardDetails:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_EXPAND"))
Controls.CardDetails:RegisterCallback(Mouse.eLClick,function()
	if g_UnitID<0 then return end
	HouToggle(true)
end)
Controls.CardDetailsClose:RegisterCallback(Mouse.eLClick,function()
	HouToggle(false)
end)
Controls.ActionBtn:RegisterCallback(Mouse.eLClick,function()
	if not g_Unit then return end
	local d=GetD(g_Unit)
	if d.MIL>0 then return end
	-- 只负责「购爵」；折算改由 ActionBtn2 处理
	if d.WU<11 then
		LuaEvents.HanMerit_Buy(g_UnitID,d.WU+1)
	end
end)

-- 折算按钮：仅千夫（7 级）未折算时可见。
--   CardAction 的既有语义就是「WU==7 且未折算 → 折算」，这里直接复用。
if Controls.ActionBtn2 then
	Controls.ActionBtn2:RegisterCallback(Mouse.eLClick,function()
		if not g_Unit then return end
		local d=GetD(g_Unit)
		if d.MIL>0 then return end
		if d.WU==7 and d.CONV==0 then
			LuaEvents.HanMerit_CardAction(g_UnitID)
		end
	end)
end
LuaEvents.HanMerit_Open.Add(Open)
Events.ActivePlayerTurnStart.Add(function()
	if g_Open and HanCiv.ActiveIsHan() then HanHou.Validate() end
end)
LuaEvents.HanMerit_Refresh.Add(function() if g_Open and g_Unit then Render(g_Unit) end end)
Events.UnitSelectionChanged.Add(function(playerID,unitID,x,y,z,isSelected)
	if g_Open and (not isSelected or unitID~=g_UnitID) then Close() end
end)
ContextPtr:SetHide(true)

--==========================================================================================================================
-- 侯位侧栏（三态：名册 / 择地 / 侯国详情）
--==========================================================================================================================
local g_HouOpen=false
local g_HouMode="roster"
local g_HouSlot=1
local g_PickSel=0

function HouClose()
	g_HouOpen=false
	Controls.HouDrawer:SetHide(true)
	if Controls.CardDetails then Controls.CardDetails:SetHide(false) end
	if Controls.CardDetailsClose then Controls.CardDetailsClose:SetHide(true) end
end

--====================================================================================================================
-- 面板位置：居中成对 / 向两侧让开
--====================================================================================================================
local HOU_W   = 600      -- 侧栏宽度
local SPREAD  = 340      -- 让开时每侧额外位移
local g_Spread = false

-- 卡片左移量由侧栏宽度推算：cardDx = -3 - W/2
-- 侧栏居中对齐，左缘恒等于「卡片右缘 + 6」，所以其中心偏移恒为 263
local function ApplyPanelPos(open)
	local base  = open and (-3 - HOU_W / 2) or 0
	local extra = (open and g_Spread) and SPREAD or 0
	local dx    = base - extra
	if Controls.Card then Controls.Card:SetOffsetVal(dx, 0) end
	if Controls.HouDrawer then
		Controls.HouDrawer:SetOffsetVal(263 + extra, 0)
	end
	-- 卡外按钮是 Context 子级、不随卡片移动，必须同步位移
	if Controls.CardClose then Controls.CardClose:SetOffsetVal(-60 + dx, 314) end
	if Controls.CardDetails then Controls.CardDetails:SetOffsetVal(150 + dx, 314) end
	if Controls.CardDetailsClose then Controls.CardDetailsClose:SetOffsetVal(150 + dx, 314) end
end

-- 遮罩浓度：让开看图时调淡，正常时恢复
local DIM_NORMAL = 1.0
local DIM_LOOK   = 0.35
local function ApplyDim(spread)
	if Controls.BGBlock then
		Controls.BGBlock:SetAlpha(spread and DIM_LOOK or DIM_NORMAL)
	end
end

-- 让开 / 收回（只在择地视图里用）
function SetPanelsSpread(open)
	if g_Spread == open then return end
	g_Spread = open
	ApplyPanelPos(g_HouOpen)
	ApplyDim(open)
end

LuaEvents.HanHou_OpenRoster.Add(function(unitID)
	Open(unitID)
	if g_Open and g_Unit then HouToggle(true) end
end)

function HouToggle(show)
	g_HouOpen=show
	Controls.HouDrawer:SetHide(not show)
	-- 展开时整组居中；选地块时再向两侧让开（见 ApplyPanelPos）
	g_Spread = false
	ApplyPanelPos(show)
	if Controls.BGBlock then Controls.BGBlock:SetAlpha(DIM_NORMAL) end
	if Controls.CardDetails then Controls.CardDetails:SetHide(show) end
	if Controls.CardDetailsClose then Controls.CardDetailsClose:SetHide(not show) end
	if show then
		g_HouMode="roster"
		HanHou.Validate()
		RenderHou()
	end
end

local function SetMode(mode)
	-- 择地与详情都可能正在看地图，只有回到名册才收回面板、清高亮
	if mode == "roster" then
		if ClearPickHighlight then ClearPickHighlight() end
		if SetPanelsSpread then SetPanelsSpread(false) end
	end
	g_HouMode=mode
	RenderHou()
end

-- ---------- 名册 ----------
local function RenderRoster()
	local slots = HanHou.Slots()
	local used = 0
	for _ in pairs(slots) do used = used + 1 end
	local yieldsTxt = HanHou.HouguoYieldsText()
	-- 颜色
	local C_OK   = Vector4(0.55, 0.80, 0.42, 1)
	local C_PL   = Vector4(0.85, 0.40, 0.30, 1)
	local C_LOST = Vector4(0.62, 0.58, 0.48, 1)
	for i = 1, 7 do
		local row = Controls["HouRow"..i]
		if i <= HanHou.GetMax() then
			row:SetHide(false)
			local r = slots[i]
			local line = Controls["HouRowLine"..i]
			local stCtl = Controls["HouRowState"..i]
			local yCtl  = Controls["HouRowYield"..i]
			local tagCtl = Controls["HouRowTag"..i]
			if r then
				row:SetAlpha(1)
				Controls["HouRowName"..i]:SetText(HanHou.TitleOf(r, i))
				local jun = HanHou.JunNameOf(r)
				local cty = HanHou.CountyNameOf(r)
				-- 副行补地形，利用行内空白
				local plot0 = HanHou.PlotOf(r)
				local terr0 = ""
				if plot0 then
					local ok0, t0 = pcall(function()
						local ti = GameInfo.Terrains[plot0:GetTerrainType()]
						return (ti and ti.Description)
							and Locale.ConvertTextKey(ti.Description) or ""
					end)
					if ok0 then terr0 = t0 or "" end
				end
				-- 副行只放「郡国 · 县名」：行宽收窄到 440，加地形会截断
				Controls["HouRowSub"..i]:SetText(jun.." · "..cty)
				local ctl = Controls["HouRowIcon"..i]
				ctl:SetHide(false)
				local drawn = false
				if r.founderType and r.founderType > 0 then
					local uinfo = GameInfo.Units[r.founderType]
					if uinfo and uinfo.IconAtlas and uinfo.PortraitIndex then
						drawn = IconHookup(uinfo.PortraitIndex, 45,
							uinfo.IconAtlas, ctl) and true or false
					end
				end
				if not drawn then
					IconHookup(11, 45, "Han_Merit_atlas", ctl)
				end
				-- 产出摘要（被劫掠/失地时置灰）
				yCtl:SetText(yieldsTxt)
				local st = r.state or "NORMAL"
				yCtl:SetAlpha((st == "NORMAL") and 1 or 0.4)
				-- 状态圆点
				stCtl:SetHide(false)
				stCtl:SetColor((st == "PILLAGED") and C_PL
					or (st == "LOST") and C_LOST or C_OK, 0)
				tagCtl:SetHide(true)
				line:SetColor(Vector4(60/255,66/255,60/255,0.78))
			else
				-- 禁军专属位：不叫「空位」，直接显示可选的封号
				if i == 1 then
					Controls["HouRowName"..i]:SetText(
						Locale.ConvertTextKey("TXT_KEY_HAN_HOU_JINJUN_SLOT"))
					Controls["HouRowSub"..i]:SetText(
						Locale.ConvertTextKey("TXT_KEY_HAN_HOU_JINJUN_SLOT_SUB"))
				else
					Controls["HouRowName"..i]:SetText(
						Locale.ConvertTextKey("TXT_KEY_HAN_HOU_EMPTY"))
					Controls["HouRowSub"..i]:SetText(
						Locale.ConvertTextKey("TXT_KEY_HAN_HOU_PENDING"))
				end
				Controls["HouRowIcon"..i]:SetHide(true)
				stCtl:SetHide(true)
				yCtl:SetText("")
				-- 空位标签：专属 / 可册封 / 条件不足；不可封时整行变淡
				local ok, why = HanHou.CanEnfeoff(g_Unit, i)
				tagCtl:SetHide(false)
				if ok then
					tagCtl:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_CAN"))
					tagCtl:SetColor(Vector4(0.78, 0.68, 0.40, 1), 0)
					row:SetAlpha(1)
				else
					if why == "NOTJINJUN" then
						tagCtl:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_JINJUN_TAG"))
					elseif why == "JINJUNONLY" then
						tagCtl:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_JINJUN_ONLY_TAG"))
					elseif why == "LOWRANK" then
						tagCtl:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_LOWRANK_TAG"))
					elseif why == "CHRONICLE" or why == "FULL" then
						tagCtl:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_CHRON_LOCKED"))
					else
						tagCtl:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_CANDENY"))
					end
					tagCtl:SetColor(Vector4(0.48, 0.46, 0.40, 1), 0)
					row:SetAlpha(0.45)     -- 变淡，表示点不进去
				end
				line:SetColor(Vector4(60/255,66/255,60/255,0.78))
			end
			if i == g_HouSlot then
				line:SetColor(Vector4(206/255,172/255,104/255,0.95))
			end
		else
			row:SetHide(true)
		end
	end
	-- 汇总：可册封数 / 失地待处理数
	local canCnt, lostCnt = 0, 0
	for i = 1, HanHou.GetMax() do
		local r = slots[i]
		if not r then
			local ok = HanHou.CanEnfeoff(g_Unit, i)
			if ok then canCnt = canCnt + 1 end
		elseif (r.state or "NORMAL") == "LOST" then
			lostCnt = lostCnt + 1
		end
	end
	if Controls.HouSum1 then
		Controls.HouSum1:SetText(Locale.ConvertTextKey(
			"TXT_KEY_HAN_HOU_SUM_SEALED", used, HanHou.GetMax()))
		Controls.HouSum2:SetText(Locale.ConvertTextKey(
			"TXT_KEY_HAN_HOU_SUM_CAN", canCnt))
		Controls.HouSum3:SetText(Locale.ConvertTextKey(
			"TXT_KEY_HAN_HOU_SUM_LOST", lostCnt))
	end

	Controls.HouCount:SetText(string.format("%d / %d", used, HanHou.GetMax()))
end

-- ---------- 择地（按郡国分组 + 滚动，组内按距治所排序） ----------
local g_PickList = {}
local g_PickIM = nil
local g_PickInstIdx = {}   -- inst 表 → 当前行索引（控件复用时更新）
local g_PickRegd = {}      -- inst 表 → 是否已注册回调（只注册一次）
local g_PickHex = nil
local g_PickRing = {}
local g_JinjunIdx = 1   -- 禁军位封号：1=长平侯 2=冠军侯

-- 按单位已选的禁军晋升，决定封号默认值。
--   禁军的晋升是二选一（互斥）：
--     PROMOTION_HAN_ELITE_RIDER1  长平烈烈  → 封号「长平侯」
--     PROMOTION_HAN_ELITE_RIDER2  骠骑冠军  → 封号「冠军侯」
--   原来 g_JinjunIdx 只由界面点击决定、默认恒为 1，
--   于是选了「骠骑冠军」晋升的单位也可能被封成「长平侯」，名实不符。
--   这里在进入择地界面时按晋升同步默认值；玩家仍可手动改（保留自由）。
local function SyncJinjunIdx(unit)
	if not unit then return end
	local id1 = GameInfoTypes["PROMOTION_HAN_ELITE_RIDER1"]
	local id2 = GameInfoTypes["PROMOTION_HAN_ELITE_RIDER2"]
	if id1 and unit:IsHasPromotion(id1) then
		g_JinjunIdx = 1
	elseif id2 and unit:IsHasPromotion(id2) then
		g_JinjunIdx = 2
	end
	-- 两个晋升都没有：保持上次的选择，不擅自改动
end

-- 清掉上次留下的地块高亮（含周围一圈）
function ClearPickHighlight()
	if not g_PickHex then return end
	pcall(function()
		Events.SerialEventHexHighlight(g_PickHex, false)
		for i = 1, #g_PickRing do
			Events.SerialEventHexHighlight(g_PickRing[i], false)
		end
	end)
	g_PickHex = nil
	g_PickRing = {}
end

-- 高亮目标地块 + 周围一圈
--   注意：不能用固定六方向偏移。Civ5 是 offset 六边形网格，
--        奇数行与偶数行的 NE/SE/NW/SW 偏移不同，固定偏移会缺角、错位。
--        这里遍历 3×3 邻域，用 PlotDistance == 1 判定真正的相邻格。
function MarkPickPlot(plot)
	ClearPickHighlight()
	if not plot then return end
	pcall(function()
		local px, py = plot:GetX(), plot:GetY()
		g_PickHex = ToHexFromGrid(Vector2(px, py))
		-- 中心：叠两层加强（暖青 + 纯白青）
		Events.SerialEventHexHighlight(g_PickHex, true, Vector4(0.00, 0.70, 1.00, 1.0))
		Events.SerialEventHexHighlight(g_PickHex, true, Vector4(0.00, 1.00, 1.00, 1.0))

		g_PickRing = {}
		for dy = -1, 1 do
			for dx = -1, 1 do
				if dx ~= 0 or dy ~= 0 then
					local n = Map.GetPlot(px + dx, py + dy)
					-- PlotDistance 是引擎的六边形距离，自动处理行列偏移
					if n and Map.PlotDistance(px, py, n:GetX(), n:GetY()) == 1 then
						local hx = ToHexFromGrid(Vector2(n:GetX(), n:GetY()))
						g_PickRing[#g_PickRing + 1] = hx
						Events.SerialEventHexHighlight(hx, true,
							Vector4(0.00, 0.45, 0.85, 0.90))
					end
				end
			end
		end
	end)
end

local g_GrpIM = nil

local function CkMark(ok) return ok and "✓" or "×" end

local function RenderPick()
	local isJj = (g_HouSlot == 1)    -- 禁军专属位：封号二选一 + 新建县
	local groups = HanHou.Candidates(g_HouSlot, 12, 99)

	if not g_PickIM then
		g_PickIM = InstanceManager:new("HouPickRow", "RowRoot",
			Controls.HouPickStack)
	end
	if not g_GrpIM then
		g_GrpIM = InstanceManager:new("HouPickGroup", "GrpRoot",
			Controls.HouPickStack)
	end
	-- 注意：这里只能用 ResetInstances。
	-- DestroyInstances 会在事件处理栈中销毁控件，点一下就崩。
	-- 回调累积问题由下面的「只注册一次 + 动态索引」解决。
	g_PickIM:ResetInstances()
	g_GrpIM:ResetInstances()

	g_PickList = {}
	for _, g in ipairs(groups) do
		-- 组内按距治所由近到远（跨郡的 dist 不可比，所以只在组内排）
		table.sort(g.items, function(a, b)
			local da, db = a.dist or 99, b.dist or 99
			if da ~= db then return da < db end
			return (a.countyName or "") < (b.countyName or "")
		end)
		local gh = g_GrpIM:GetInstance()
		-- 距离是「距该郡治所」的距离，所以组标题必须带上治所名
		gh.GrpLabel:SetText(T("TXT_KEY_HAN_MERIT_PICK_GROUP",
			g.junName or "", g.seatName or "", #g.items))

		for _, it in ipairs(g.items) do
			g_PickList[#g_PickList + 1] = it
			local idx = #g_PickList
			local inst = g_PickIM:GetInstance()
			-- 禁军位：封号随「长平/冠军」切换，不是「长平县侯」
			if isJj then
				it.title = Locale.ConvertTextKey(g_JinjunIdx == 2
					and "TXT_KEY_HAN_HOU_CHAMPION" or "TXT_KEY_HAN_HOU_CHANGPING")
			end
			inst.RowName:SetText(it.countyName or "")
			inst.RowName:SetHide(isJj)   -- 禁军位不显示「从郡县表挑的县名」
			inst.RowTer:SetText(it.terrain or "")
			inst.RowYield:SetText(it.yield or "")
			inst.RowDist:SetText(
				Locale.ConvertTextKey("TXT_KEY_HAN_HOU_RING_FMT", it.dist or 0))
			inst.RowMark:SetText((g_PickSel == idx) and "◉" or "○")
			-- 选中：整行底色 + 左侧金条
			local isSel = (g_PickSel == idx)
			if inst.RowSel then inst.RowSel:SetHide(not isSel) end
			if inst.RowSelBar then inst.RowSelBar:SetHide(not isSel) end
			-- 地形着色：按地块类型判断（不依赖本地化地名，英文环境同样生效）
			if inst.RowTer then
				local col = PickTerrainColor(it.plot)
				if col then inst.RowTer:SetColor(col, 0) end
			end
			-- 记录这块控件当前代表第几行（复用时覆盖）
			g_PickInstIdx[inst] = idx
			if not g_PickRegd[inst] then
				g_PickRegd[inst] = true
				inst.RowBtn:RegisterCallback(Mouse.eLClick, function()
					-- 关键：动态读索引，而不是闭包捕获 idx
					local k = g_PickInstIdx[inst]
					local item = k and g_PickList[k]
					if not item then return end
					g_PickSel = k
					if item.plot then
						SetPanelsSpread(true)
						MarkPickPlot(item.plot)
						pcall(function() UI.LookAt(item.plot, 1) end)
					end
					RenderHou()
				end)
			end
		end
	end

	-- ScrollPanel 必须在填充后重算尺寸，否则不出现滚动条（原版 ChooseFreeItem 同款三行）
	Controls.HouPickStack:CalculateSize()
	Controls.HouPickStack:ReprocessAnchoring()
	Controls.HouPickScroll:CalculateInternalSize()

	-- 禁军位：封号二选一（选项卡），隐藏县名列
	if Controls.HouPickJjLabel then
		Controls.HouPickJjLabel:SetHide(not isJj)
		Controls.HouPickJjOpt1:SetHide(not isJj)
		Controls.HouPickJjOpt2:SetHide(not isJj)
		-- 选中态：亮的金字 + 不透明；未选：暗灰 + 半透明
		local sel1 = (g_JinjunIdx ~= 2)
		Controls.HouPickJjOpt1:SetAlpha(sel1 and 1 or 0.45)
		Controls.HouPickJjOpt2:SetAlpha(sel1 and 0.45 or 1)
		Controls.HouPickJjOpt1Text:SetColor(sel1
			and Vector4(1.00, 0.90, 0.62, 1)
			or Vector4(0.55, 0.53, 0.48, 1), 0)
		Controls.HouPickJjOpt2Text:SetColor(sel1
			and Vector4(0.55, 0.53, 0.48, 1)
			or Vector4(1.00, 0.90, 0.62, 1), 0)
	end
	Controls.HouPickCol1:SetHide(isJj)

	-- 表头
	Controls.HouPickCol1:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COL_NAME"))
	Controls.HouPickCol2:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COL_TER"))
	Controls.HouPickCol3:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COL_YIELD"))
	Controls.HouPickCol4:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COL_DIST"))

	-- 底部提示：选中时显示封号预览，未选中显示候选数
	local it = g_PickList[g_PickSel]
	if it then
		Controls.HouPickHint:SetText(Locale.ConvertTextKey(
			"TXT_KEY_HAN_HOU_PREVIEW_FMT", it.title))
	elseif #g_PickList > 0 then
		Controls.HouPickHint:SetText(
			Locale.ConvertTextKey("TXT_KEY_HAN_HOU_CAND_FMT", #g_PickList))
	else
		Controls.HouPickHint:SetText(
			Locale.ConvertTextKey("TXT_KEY_HAN_HOU_NOCAND"))
	end

	-- 条件
	local canOk, why = HanHou.CanEnfeoff(g_Unit, g_HouSlot)
	local rankOK = canOk or (why ~= "LOWRANK" and why ~= "NOTJINJUN")
	local fullOK = HanHou.UsedCount() < HanHou.GetMax()
	Controls.HouPickCond:SetText(
		CkMark(rankOK)..Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COND_RANK").."　"
		..CkMark(fullOK)..Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COND_FULL").."　"
		..CkMark(#g_PickList > 0)..Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COND_RING"))
end

-- ---------- 详情（封域 / 产出 / 沿革） ----------
-- 地形色：取自 9 张场景图四角区域的中位色（避开中心城邑），与大图呼应
-- 注意：GameInfoTypes 在文件加载阶段可能尚未填充，所以不能在顶层求值，
--       改为首次调用时按名字取一次并缓存。
local g_TerrainId = nil
local function TerrainIds()
	if g_TerrainId then return g_TerrainId end
	local t = {}
	for _, k in ipairs({ "TERRAIN_GRASS", "TERRAIN_PLAINS", "TERRAIN_DESERT",
	                     "TERRAIN_TUNDRA", "TERRAIN_SNOW", "TERRAIN_COAST",
	                     "TERRAIN_OCEAN" }) do
		local id = GameInfoTypes[k]
		if id == nil then
			-- 兜底：直接查 GameInfo（某些加载顺序下 GameInfoTypes 不完整）
			for info in GameInfo.Terrains() do
				if info.Type == k then id = info.ID break end
			end
		end
		t[k] = id
	end
	g_TerrainId = t
	return t
end

local SCENE_COLOR_KEY = {
	TERRAIN_GRASS = { 0.658, 0.713, 0.419 },
	TERRAIN_PLAINS    = { 0.902, 0.807, 0.559 },
	TERRAIN_DESERT    = { 0.866, 0.848, 0.699 },
	TERRAIN_TUNDRA    = { 0.595, 0.564, 0.528 },
	TERRAIN_SNOW      = { 0.906, 0.934, 0.979 },
	TERRAIN_COAST     = { 0.470, 0.660, 0.780 },
	TERRAIN_OCEAN     = { 0.397, 0.555, 0.758 },
}
local C_HILL = Vector4(0.555, 0.555, 0.460, 1)
local C_MTN  = Vector4(0.483, 0.501, 0.496, 1)
local C_DEF  = Vector4(0.45, 0.45, 0.40, 1)

local function TerrainColorOf(p)
	if not p then return C_DEF end
	if p:IsMountain() then return C_MTN end
	if p:IsHills()    then return C_HILL end
	local t = p:GetTerrainType()
	local ids = TerrainIds()
	for k, id in pairs(ids) do
		if id ~= nil and t == id then
			local c = SCENE_COLOR_KEY[k]
			if c then return Vector4(c[1], c[2], c[3], 1) end
		end
	end
	return C_DEF
end

-- 降饱和：向中性灰混合，避免高对比色块像马赛克
local function Desat(c, k)
	local g = (c.x + c.y + c.z) / 3
	return Vector4(c.x + (g - c.x) * k,
	               c.y + (g - c.y) * k,
	               c.z + (g - c.z) * k, 1)
end

-- 地形 → 场景图（侯国不能建在海洋/山地，但那两种可作为「周边」展示）
local SCENE_FILE = {
	GRASSLAND = "Han_Scene_Grass.dds",
	PLAINS    = "Han_Scene_Plains.dds",
	HILL      = "Han_Scene_Hill.dds",
	MOUNTAIN  = "Han_Scene_Mtn.dds",
	COAST     = "Han_Scene_Water.dds",
	OCEAN     = "Han_Scene_Ocean.dds",
	DESERT    = "Han_Scene_Desert.dds",
	TUNDRA    = "Han_Scene_Tundra.dds",
	SNOW      = "Han_Scene_Snow.dds",
}

-- 取某个地块该用哪张场景图
local function SceneOf(p)
	if not p then return SCENE_FILE.GRASSLAND end
	if p:IsMountain() then return SCENE_FILE.MOUNTAIN end
	if p:IsHills()    then return SCENE_FILE.HILL end
	local ids = TerrainIds()
	local t = p:GetTerrainType()
	if p:IsWater() then
		if ids.TERRAIN_COAST ~= nil and t == ids.TERRAIN_COAST then
			return SCENE_FILE.COAST
		end
		return SCENE_FILE.OCEAN
	end
	if ids.TERRAIN_PLAINS ~= nil and t == ids.TERRAIN_PLAINS then return SCENE_FILE.PLAINS
	elseif ids.TERRAIN_DESERT ~= nil and t == ids.TERRAIN_DESERT then return SCENE_FILE.DESERT
	elseif ids.TERRAIN_TUNDRA ~= nil and t == ids.TERRAIN_TUNDRA then return SCENE_FILE.TUNDRA
	elseif ids.TERRAIN_SNOW ~= nil and t == ids.TERRAIN_SNOW then return SCENE_FILE.SNOW
	end
	return SCENE_FILE.GRASSLAND
end

-- 小地图状态
local MINI_CELL, MINI_GAP = 34, 2
local MINI_X, MINI_Y = 387, 290
local g_MiniPlot = {}          -- [ry*10+rx] = plot
local g_MiniRegd = false

local function MiniRefresh(selKey)
	for ry = 1, 5 do
		for rx = 1, 5 do
			local box = Controls["MiniC"..ry..rx]
			if box then
				local n = g_MiniPlot[ry * 10 + rx]
				if n then
					box:SetHide(false)
					local col = TerrainColorOf(n)
					if ry == 3 and rx == 3 then
						box:SetColor(Vector4(math.min(1, col.x + 0.12),
							math.min(1, col.y + 0.12), math.min(1, col.z + 0.12), 1))
					else
						box:SetColor(Desat(col, 0.10))
					end
				else
					box:SetHide(true)
				end
			end
		end
	end
	-- 选框：只框住当前选中的格子
	local f = Controls.MiniSelFrame
	if f then
		local key = selKey or 33
		local ry = math.floor(key / 10)
		local rx = key - ry * 10
		f:SetOffsetVal(MINI_X + (rx - 1) * (MINI_CELL + MINI_GAP) - 1,
		               MINI_Y + (ry - 1) * (MINI_CELL + MINI_GAP) - 1)
		f:SetSizeVal(MINI_CELL + 2, MINI_CELL + 2)
		f:SetHide(false)
	end
end

local function MiniSelect(key)
	g_MiniSelKey = key
	local n = g_MiniPlot[key]
	if n and Controls.HouScene then
		Controls.HouScene:SetTexture(SceneOf(n))
		Controls.HouScene:SetHide(false)
	end
	MiniRefresh(key)
end

-- 绑定点击（只绑一次）
local function MiniBind()
	if g_MiniRegd then return end
	g_MiniRegd = true
	for ry = 1, 5 do
		for rx = 1, 5 do
			local btn = Controls["Mini"..ry..rx]
			if btn then
				local key = ry * 10 + rx
				btn:RegisterCallback(Mouse.eLClick, function()
					if g_MiniPlot[key] then MiniSelect(key) end
				end)
			end
		end
	end
end

-- 渲染小地图 + 默认选中中心格
local function RenderMiniMap(px, py)
	MiniBind()
	g_MiniPlot = {}
	for ry = 1, 5 do
		for rx = 1, 5 do
			g_MiniPlot[ry * 10 + rx] = Map.GetPlot(px + rx - 3, py + ry - 3)
		end
	end
	MiniSelect(33)
end

-- 本郡其他侯国一行
local function RenderJunList(r)
	if not Controls.HouDetJun then return end
	if not r or not r.junKey then Controls.HouDetJun:SetText("") return end
	local list = {}
	for slot, rr in pairs(HanHou.Slots()) do
		if slot ~= g_HouSlot and rr.junKey == r.junKey then
			list[#list + 1] = HanHou.CountyNameOf(rr)
		end
	end
	if #list > 0 then
		table.sort(list)
		Controls.HouDetJun:SetText(Locale.ConvertTextKey(
			"TXT_KEY_HAN_HOU_JUN_LIST", table.concat(list, " · ")))
	else
		Controls.HouDetJun:SetText(Locale.ConvertTextKey(
			"TXT_KEY_HAN_HOU_JUN_LIST_ONLY"))
	end
end

local function RenderDetail()
	local r = HanHou.Slots()[g_HouSlot]
	if not r then SetMode("roster") return end
	local plot = HanHou.PlotOf(r)

	IconHookup(11, 52, "Han_Merit_atlas", Controls.HouDetIcon)
	Controls.HouDetName:SetText(HanHou.TitleOf(r, g_HouSlot))
	Controls.HouDetSince:SetText(HanHou.JunNameOf(r).." · "..HanHou.CountyNameOf(r))

	-- 封域
	Controls.HouDetFief:SetText(HanHou.JunNameOf(r).." · "..HanHou.CountyNameOf(r))
	local pos = ""
	if r.plotX and r.plotX >= 0 then
		pos = string.format("(%d, %d)", r.plotX, r.plotY)
	end
	Controls.HouDetPos:SetText(pos)
	local terr = ""
	if plot then
		local ok, t = pcall(function()
			local ti = GameInfo.Terrains[plot:GetTerrainType()]
			return (ti and ti.Description)
				and Locale.ConvertTextKey(ti.Description) or ""
		end)
		if ok then terr = t or "" end
	end
	Controls.HouDetTer:SetText(terr)

	-- 产出
	Controls.HouDetTile:SetText(HanHou.PlotYieldText(plot))
	Controls.HouDetBase:SetText(HanHou.HouguoYieldsText())
	Controls.HouDetSum:SetText(HanHou.HouguoTotalText(plot))

	-- 沿革
	local founder = HanHou.FounderNameOf(r)
	Controls.HouDetFirst:SetText((founder ~= "" and founder or "—"))
	local st = r.state or "NORMAL"
	local stKey = (st == "PILLAGED") and "TXT_KEY_HAN_HOU_ST_PILLAGED"
		or (st == "LOST") and "TXT_KEY_HAN_HOU_ST_LOST"
		or "TXT_KEY_HAN_HOU_ST_NORMAL"
	local stTxt = Locale.ConvertTextKey(stKey)
	-- 失地记录现在可立即褫夺（HanHou.CanStrip 不再等待回合数），不再显示倒计时
	Controls.HouDetState:SetText(stTxt)

	-- 小地图 + 本郡侯国
	if plot then
		RenderMiniMap(plot:GetX(), plot:GetY())
	else
		if Controls.HouScene then Controls.HouScene:SetHide(true) end
		if Controls.MiniSelFrame then Controls.MiniSelFrame:SetHide(true) end
	end
	RenderJunList(r)

	-- 按钮
	Controls.HouDetRepair:SetHide(st ~= "PILLAGED")
	local canStrip = HanHou.CanStrip(g_HouSlot)
	Controls.HouDetStrip:SetHide(not canStrip)
end

function RenderHou()
	Controls.HouRoster:SetHide(g_HouMode~="roster")
	Controls.HouPick:SetHide(g_HouMode~="pick")
	Controls.HouDetail:SetHide(g_HouMode~="detail")
	Controls.HouTitle:SetText(Locale.ConvertTextKey(
		g_HouMode=="pick" and "TXT_KEY_HAN_HOU_PICK_TITLE"
		or g_HouMode=="detail" and "TXT_KEY_HAN_HOU_DETAIL_TITLE"
		or "TXT_KEY_HAN_HOU_ROSTER"))
	if g_HouMode=="roster" then RenderRoster()
	elseif g_HouMode=="pick" then RenderPick()
	else RenderDetail() end
	if Controls.HouEmblem then IconHookup(11,45,"Han_Merit_atlas",Controls.HouEmblem) end
end

-- ---------- 交互 ----------
	for i=1,7 do
	Controls["HouRowBtn"..i]:RegisterCallback(Mouse.eLClick,function()
		g_HouSlot=i
		if HanHou.Slots()[i] then
			SetMode("detail")          -- 已有侯国：查看详情，不受门禁限制
			return
		end
		-- 空位：条件不足就不让进择地界面
		local ok, why = HanHou.CanEnfeoff(g_Unit, i)
		if not ok then
			print("[Han] pick denied slot="..i.." reason="..tostring(why))
			return
		end
		g_PickSel=0
		-- 禁军位：按单位已选的晋升同步封号默认值（长平烈烈→长平侯 / 骠骑冠军→冠军侯）
		if i == 1 then SyncJinjunIdx(g_Unit) end
		SetMode("pick")
	end)
end
-- 禁军位封号：两个选项卡直接点选
if Controls.HouPickJjOpt1 then
	Controls.HouPickJjOpt1:RegisterCallback(Mouse.eLClick, function()
		g_JinjunIdx = 1
		RenderHou()
	end)
end
if Controls.HouPickJjOpt2 then
	Controls.HouPickJjOpt2:RegisterCallback(Mouse.eLClick, function()
		g_JinjunIdx = 2
		RenderHou()
	end)
end

Controls.HouPickBack:RegisterCallback(Mouse.eLClick,function() SetMode("roster") end)
Controls.HouDetBack:RegisterCallback(Mouse.eLClick,function() SetMode("roster") end)
Controls.HouPickConfirm:RegisterCallback(Mouse.eLClick,function()
	local it = g_PickList[g_PickSel]
	if not it then return end
	-- 禁军位：把玩家选的封号对应「新建县键」带进册封
	if g_HouSlot == 1 then
		it.jinjunCountyKey = (g_JinjunIdx == 2)
			and "TXT_KEY_HAN_HOU_CHAMPION_COUNTY"
			or "TXT_KEY_HAN_HOU_CHANGPING_COUNTY"
	end
	local ok, why = HanHou.Enfeoff(g_Unit, g_HouSlot, it)
	if ok then
		g_PickSel = 0
		SetMode("roster")
		LuaEvents.HanMerit_Refresh()
		print("[Han] enfeoff slot="..g_HouSlot.." "..tostring(it.countyName))
	else
		print("[Han] enfeoff failed: "..tostring(why))
	end
end)
Controls.HouDetLocate:RegisterCallback(Mouse.eLClick,function()
	local r = HanHou.Slots()[g_HouSlot]
	local plot = HanHou.PlotOf(r)
	if not plot then print("[Han] locate failed") return end
	-- 和择地一样：面板让开 + 高亮 + 对准，否则目标会被面板压住
	SetPanelsSpread(true)
	MarkPickPlot(plot)
	pcall(function() UI.LookAt(plot, 1) end)
end)
Controls.HouDetRepair:RegisterCallback(Mouse.eLClick,function()
	local ok, why = HanHou.Repair(g_HouSlot)
	if ok then RenderHou() else print("[Han] repair failed: "..tostring(why)) end
end)
Controls.HouDetStrip:RegisterCallback(Mouse.eLClick,function()
	local ok, why = HanHou.Strip(g_HouSlot)
	if ok then SetMode("roster") else print("[Han] strip failed: "..tostring(why)) end
end)


--==========================================================================================================================
-- 临时调试：军功 / 武功 / 战功
--   受总开关 HanDebug.ENABLE 控制：关闭时 DbgTopBtn 隐藏、所有调试回调不注册。
--   发布版必须关闭，否则玩家可以直接把爵位点到最高。
--==========================================================================================================================
local g_DbgOn = HanDebug.On("MERIT_CARD_BTNS")
if not g_DbgOn then
	if Controls.DbgTopBtn then Controls.DbgTopBtn:SetHide(true) end
	if Controls.DbgPanel then Controls.DbgPanel:SetHide(true) end
	print("[Han] MeritCard debug bar hidden (HanDebug.ENABLE=false)")
end

local SetD=HanMeritData.Set

local function PromoID(route, lv)
	if lv<=0 then return nil end
	if route=="MIL" then
		if lv>12 then return nil end
		return GameInfoTypes["PROMOTION_HAN_MIL_"..lv]
	end
	if lv>11 then return nil end
	return GameInfoTypes["PROMOTION_HAN_WU_"..lv]
end

local function SyncPromos(u, d)
	if not u:IsCombatUnit() then return end
	for i=1,12 do
		local id=GameInfoTypes["PROMOTION_HAN_MIL_"..i]
		if id then u:SetHasPromotion(id, i<=d.MIL) end
	end
	for i=1,11 do
		local id=GameInfoTypes["PROMOTION_HAN_WU_"..i]
		if id then u:SetHasPromotion(id, i<=d.WU) end
	end
end

function RefreshDbg()
	if not g_Unit then return end
	local d=GetD(g_Unit)
	Controls.DbgInfo:SetText(string.format("M%d  W%d  P%d", d.MIL, d.WU, d.PTS))
end

local g_DbgBusy=false
local function DbgApply(fn)
	if not g_Unit or g_DbgBusy then return end
	g_DbgBusy=true
	local d=GetD(g_Unit)
	local oldMil = d.MIL or 0
	fn(d)
	d.MIL=math.max(0, math.min(11, d.MIL or 0))
	d.WU=math.max(0, math.min(11, d.WU or 0))
	d.PTS=math.max(0, d.PTS or 0)
	pcall(function() SetD(g_Unit, d) end)
	pcall(function() SyncPromos(g_Unit, d) end)

	-- 修改器升爵也计入战功与年表（与自然升爵走同一条记账链路）。
	-- 自然升爵在 HanMerit.AddPoints 里做：AddCounter("WAR_LEVEL", 级数差)
	-- + AddMeritLog("MIL", 等级, 单位名)；这里照同一口径补上。
	local delta = (d.MIL or 0) - oldMil
	if delta > 0 and HanChronicleData then
		local un = ""
		pcall(function() un = g_Unit:GetName() end)
		pcall(function() HanChronicleData.AddCounter("WAR_LEVEL", delta, un) end)
		pcall(function() HanChronicleData.AddMeritLog("MIL", d.MIL, un) end)
		print(string.format("[Han] DbgApply: MIL %d->%d 记战功 %d",
			oldMil, d.MIL, delta))
	end

	pcall(function() Render(g_Unit) end)
	pcall(function() RefreshDbg() end)
	g_DbgBusy=false
end

local function DbgToggle()
	if not g_DbgOn then return end
	g_Dbg=not g_Dbg
	Controls.DbgPanel:SetHide(not g_Dbg)
	if g_Dbg then RefreshDbg() end
end

if g_DbgOn then
Controls.DbgTopBtn:RegisterCallback(Mouse.eLClick,function()
	DbgToggle()
end)
Controls.DbgMilPlus:RegisterCallback(Mouse.eLClick,function()
	DbgApply(function(d) d.MIL=(d.MIL or 0)+1; d.WU=0 end) end)
Controls.DbgMilMinus:RegisterCallback(Mouse.eLClick,function()
	DbgApply(function(d) d.MIL=(d.MIL or 0)-1 end) end)
Controls.DbgWuPlus:RegisterCallback(Mouse.eLClick,function()
	DbgApply(function(d) d.WU=(d.WU or 0)+1; d.MIL=0 end) end)
Controls.DbgWuMinus:RegisterCallback(Mouse.eLClick,function()
	DbgApply(function(d) d.WU=(d.WU or 0)-1 end) end)
Controls.DbgPtsPlus:RegisterCallback(Mouse.eLClick,function()
	DbgApply(function(d) d.PTS=(d.PTS or 0)+10 end) end)
Controls.DbgReset:RegisterCallback(Mouse.eLClick,function()
	DbgApply(function(d) d.MIL=0; d.WU=0; d.PTS=0; d.CONV=0 end) end)
end

print("[Han] MeritCard loaded")
