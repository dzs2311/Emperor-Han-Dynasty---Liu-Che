-- 精简爵位卡 · 对齐设计稿：160 球徽 + 属性行 + 3×4 效果 + 主次路线互换
include("IconSupport")
include("InstanceManager")
include("HanHou")
print("[Han] MeritCard loading")

local ATLAS="Han_Merit_atlas"   -- 显示用主图集；fill 版只作进度填充
local MIL_CUM={2,5,9,15,23,34,48,66,88,116,150}
local WU_PRICE={100,150,200,300,450,650,900,1200,1000,1500,2000}
local SMALL=OptionsManager.GetSmallUIAssets() and not UI.IsTouchScreenEnabled()
local g_Unit=nil; local g_UnitID=-1; local g_Open=false

local function GetD(u)
	local d={MIL=0,PTS=0,WU=0,CONV=0}
	for k,v in (u:GetScriptData() or ""):gmatch("([%w_]+)=(%-?%d+)") do if d[k]~=nil then d[k]=tonumber(v) or 0 end end
	return d
end
local function MilName(lv)
	if lv<=0 then return Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_NO_RANK") end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_"..lv)
end
local function WuName(lv)
	if lv<=0 then return Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_UNBOUGHT") end
	return Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_"..lv)
end
local function GetWei()
	print("[Card] header ok")
	local p=Players[Game.GetActivePlayer()]; if not p then return 0 end
	local n=0
	for k,v in (p:GetScriptData() or ""):gmatch("([%w_]+)=(%-?%d+)") do if k=="HAN_WEI_USED" then n=tonumber(v) or 0 end end
	return n
end
local function IsEliteType(ut)
	local info=GameInfo.Units[ut]
	if info and info.ProjectPrereq and info.ProjectPrereq~="" then return true end
	if info and info.Type and info.Type:find("ELITE",1,true) then return true end
	return false
end
local function MilEffects(lv)
	local mv,atk,def,hp,sp,heal,sight,dr=0,0,0,0,0,0,0,0
	local full,half,ter,forest,mount=false,false,false,false,false
	for i=1,math.min(lv,11) do
		local t=Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_"..i.."_HELP")
		local n
		n=t:match("移动 %+(%d+)"); if n then mv=mv+tonumber(n) end
		n=t:match("攻击 %+(%d+)%%"); if n then atk=atk+tonumber(n) end
		n=t:match("防御 %+(%d+)%%"); if n then def=def+tonumber(n) end
		n=t:match("生命上限 %+(%d+)"); if n then hp=hp+tonumber(n) end
		n=t:match("生命 %+(%d+)"); if n then hp=hp+tonumber(n) end
		n=t:match("溅射 (%d+)"); if n then sp=sp+tonumber(n) end
		n=t:match("击杀回血 (%d+)"); if n then heal=heal+tonumber(n) end
		n=t:match("视野 %+(%d+)"); if n then sight=sight+tonumber(n) end
		n=t:match("免伤 (%d+)%%"); if n then dr=dr+tonumber(n) end
		if t:find("无视地形",1,true) then ter=true end
		if t:find("无视森林",1,true) then forest=true end
		if t:find("穿越山地",1,true) then mount=true end
		if t:find("满血",1,true) then full=true end
		if t:find("半血",1,true) then half=true end
	end
	local o={}
	o[1]=mv>0 and ("移动+"..mv) or nil
	o[2]=atk>0 and ("攻击+"..atk.."%") or nil
	o[3]=def>0 and ("防御+"..def.."%") or nil
	o[4]=hp>0 and ("生命+"..hp) or nil
	o[5]=sp>0 and ("溅射"..sp) or nil
	o[6]=heal>0 and ("回血"..heal) or nil
	o[7]=sight>0 and ("视野+"..sight) or nil
	o[8]=full and "满血+15%" or nil
	o[9]=half and "半血+20%" or nil
	o[10]=ter and "无视地形" or nil
	o[11]=forest and "无视森林" or nil
	o[12]=mount and "可穿山" or nil
	return o
end
local SLOT_PROMOS={
	"PROMOTION_MOBILITY","PROMOTION_SHOCK_1","PROMOTION_DRILL_1","PROMOTION_MARCH",
	"PROMOTION_BARRAGE_1","PROMOTION_MEDIC","PROMOTION_SENTRY","PROMOTION_MARCH",
	"PROMOTION_MARCH","PROMOTION_COVER_1","PROMOTION_WOODSMAN","PROMOTION_ALTITUDE_TRAINING"
}
local WU_PROMOS={
	move="PROMOTION_MOBILITY",attack="PROMOTION_SHOCK_1",defense="PROMOTION_DRILL_1",
	hp="PROMOTION_MARCH",heal="PROMOTION_MEDIC",sight="PROMOTION_SENTRY",
	dr="PROMOTION_COVER_1",immune="PROMOTION_COVER_1",hold="PROMOTION_DRILL_1",other="PROMOTION_MOBILITY"
}
local function SetIcon(ctl,pid)
	local info=GameInfo.UnitPromotions[pid]
	if info then IconHookup(info.PortraitIndex,32,info.IconAtlas,ctl) end
end
local function WUItems(lv)
	local v={gold=0,move=0,attack=0,defense=0,hold=0,hp=0,heal=0,sight=0,dr=0,immune=0}
	for i=1,math.min(lv,11) do
		local t=Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_"..i.."_HELP")
		for seg in t:gmatch("[^；]+") do
			local n
			n=seg:match("维护费 [−%-](%d+)"); if n then v.gold=v.gold+tonumber(n) end
			n=seg:match("移动 %+(%d+)"); if n then v.move=v.move+tonumber(n) end
			n=seg:match("攻击 %+(%d+)%%"); if n then v.attack=v.attack+tonumber(n) end
			n=seg:match("防御 %+(%d+)%%"); if n then v.defense=v.defense+tonumber(n) end
			n=seg:match("驻守再 %+(%d+)%%"); if n then v.hold=v.hold+tonumber(n) end
			n=seg:match("生命上限 %+(%d+)"); if n then v.hp=v.hp+tonumber(n) end
			n=seg:match("生命 %+(%d+)"); if n then v.hp=v.hp+tonumber(n) end
			n=seg:match("击杀回血 (%d+)"); if n then v.heal=v.heal+tonumber(n) end
			n=seg:match("视野 %+(%d+)"); if n then v.sight=v.sight+tonumber(n) end
			n=seg:match("无视伤害 (%d+)%%"); if n then v.dr=v.dr+tonumber(n) end
			n=seg:match("免伤 (%d+)%%"); if n then v.dr=v.dr+tonumber(n) end
			n=seg:match("免疫 (%d+)%%"); if n then v.immune=v.immune+tonumber(n) end
		end
	end
	local items={}
	if v.gold>0 then items[#items+1]={kind="gold",text="维护费 −"..v.gold} end
	if v.move>0 then items[#items+1]={kind="move",text="移动 +"..v.move} end
	if v.attack>0 then items[#items+1]={kind="attack",text="攻击 +"..v.attack.."%"} end
	if v.defense>0 then items[#items+1]={kind="defense",text="防御 +"..v.defense.."%"} end
	if v.hold>0 then items[#items+1]={kind="hold",text="驻守 +"..v.hold.."%"} end
	if v.hp>0 then items[#items+1]={kind="hp",text="生命 +"..v.hp} end
	if v.heal>0 then items[#items+1]={kind="heal",text="回血 "..v.heal} end
	if v.sight>0 then items[#items+1]={kind="sight",text="视野 +"..v.sight} end
	if v.dr>0 then items[#items+1]={kind="dr",text="免伤 "..v.dr.."%"} end
	if v.immune>0 then items[#items+1]={kind="immune",text="免疫 "..v.immune.."%"} end
	return items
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
			local stage = 1
			while cum[math.min(stage + 1, #segs)] and lv > cum[math.min(stage + 1, #segs)] do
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

-- 单行爵位效果：超长按 "；" 截断（中文 14pt 在 460 宽约 22 字）
local function ShortEffect(key)
	local txt = Locale.ConvertTextKey(key)
	if not txt or txt == key or txt == "" then return "" end
	if #txt <= 22 then return txt end
	local cut = txt:sub(1, 24)
	local p = cut:match("^(.+)[；;]")
	if p then return p end
	return txt:sub(1, 22) .. "…"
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
	Controls.CardType:SetText(IsEliteType(u:GetUnitType()) and "精英" or "")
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
		tname = u:IsRanged() and "远程单位" or "近战单位"
	end
	Controls.CardSub:SetText("大汉 · "..tname)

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
	Controls.StatVal1:SetText("战力 [ICON_STRENGTH] "..str)
	Controls.StatVal2:SetText("移动 [ICON_MOVES] "..mov)
	Controls.StatVal3:SetText("射程 [ICON_RANGE_STRENGTH] "..(rng>0 and rng or "—"))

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
		Controls.PrimSub:SetText(d.WU.." 级")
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
		Controls.PrimSrc:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_GOLD").." "..p:GetGold().." · "..Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_WEI").." "..GetWei().." / 11")
		print("[Card] before ShowPromos WU")
		ShowPromos("WU", d.WU)
		print("[Card] after ShowPromos WU")
		local helpWU=Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_"..(d.WU>0 and d.WU or 1).."_HELP")
		Controls.PrimIcon:SetToolTipString(helpWU)
		Controls.PrimName:SetToolTipString(helpWU)
		IconHookup(0, 64, "HAN_MERIT_NONE", Controls.SecIcon)
		Controls.SecIcon:SetAlpha(0.95)
		Controls.SecName:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL"))
		Controls.SecSub:SetText("战功冻结")
		Controls.SecState:SetText("")
		Controls.SecWarn:SetText("")
		Controls.ActionBtn:SetOffsetVal(352,228)
		Controls.ActionBtn:SetHide(not (d.WU<11))
		if d.WU==7 and d.CONV==0 then Controls.ActionLabel:SetText("折算") else Controls.ActionLabel:SetText("购爵") end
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
		Controls.PrimSub:SetText(d.MIL.." 级")
		if d.MIL > 0 then
			Controls.PrimEffect:SetText(ShortEffect("TXT_KEY_PROMOTION_HAN_MIL_"..d.MIL.."_HELP"))
			Controls.PrimEffect:SetHide(false)
		else
			Controls.PrimEffect:SetHide(true)
		end
		local nxt=MIL_CUM[d.MIL+1]
		Controls.PrimProg:SetText(d.PTS.." / "..(nxt or "—"))
		if d.MIL>=11 then
			Controls.PrimNext:SetText("下一阶：列侯（需册封）")
		else
			Controls.PrimNext:SetText(nxt and ("下一阶 "..MilName(d.MIL+1)) or "MAX")
		end
		local pct=nxt and math.min(1,d.PTS/nxt) or 1
		Controls.PrimBarFill:SetSizeVal(math.max(4,math.floor(286*pct)),8)
		Controls.PrimBarFill:SetColor(Vector4(BAR_MIL[1], BAR_MIL[2], BAR_MIL[3], 1))
		Controls.PrimSrc:SetText("累计战功 "..d.PTS)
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
			Controls.SecSub:SetText("造士 [ICON_GOLD]100 起")
		end
		local show=false; local label=""; local tip=""
		if d.MIL>0 then
			tip="已走军功路线：军功与购爵互斥，不可再买爵"
		elseif d.WU==7 and d.CONV==0 then
			tip="千夫可折算为军功爵大夫，仅一次"
			show=true; label="折算"
		elseif d.WU<11 then
			tip="购爵后战功冻结，不再累积；可与军功二选一"
			show=true; label="购爵"
		else
			tip="武功爵已满级（军卫）"
		end
		Controls.SecState:SetText("")
		Controls.SecWarn:SetText("")
		Controls.ActionBtn:SetToolTipString(tip)
		-- 军功爵为主时，「购爵」属于底部武功爵区块
		Controls.ActionBtn:SetOffsetVal(352,446)
		Controls.ActionBtn:SetHide(not show)
		Controls.ActionLabel:SetText(label)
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
	Controls.CardLevelUpText:SetText(((kind=="MIL") and "军功爵晋升 · " or "武功爵晋升 · ")..nm)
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
	if d.WU==7 and d.CONV==0 then
		LuaEvents.HanMerit_CardAction(g_UnitID)
	elseif d.WU<11 then
		LuaEvents.HanMerit_Buy(g_UnitID,d.WU+1)
	end
end)
LuaEvents.HanMerit_Open.Add(Open)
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

function HouToggle(show)
	g_HouOpen=show
	Controls.HouDrawer:SetHide(not show)
	-- 展开时整组居中：卡片 -213 / 侧栏 263
	if Controls.Card then Controls.Card:SetOffsetVal(show and -213 or 0, 0) end
	if Controls.CardDetails then Controls.CardDetails:SetHide(show) end
	if Controls.CardDetailsClose then Controls.CardDetailsClose:SetHide(not show) end
	if show then
		g_HouMode="roster"
		RenderHou()
	end
end

local function SetMode(mode)
	g_HouMode=mode
	RenderHou()
end

-- ---------- 名册 ----------
local function RenderRoster()
	local slots=HanHou.Slots()
	local used=0
	for _ in pairs(slots) do used=used+1 end
	for i=1,7 do
		local row=Controls["HouRow"..i]
		if i<=HanHou.GetMax() then
			row:SetHide(false)
			local r=slots[i]
			local line=Controls["HouRowLine"..i]
			if r then
				local nm=Locale.ConvertTextKey(r.title or "TXT_KEY_HAN_HOU_EMPTY")
				Controls["HouRowName"..i]:SetText(nm)
				local jun=r.junKey and Locale.ConvertTextKey(r.junKey) or ""
				local cty=r.countyKey and Locale.ConvertTextKey(r.countyKey) or ""
				Controls["HouRowSub"..i]:SetText(jun.." · "..cty)
				Controls["HouRowIcon"..i]:SetHide(false)
				IconHookup(11,24,"Han_Merit_atlas",Controls["HouRowIcon"..i])
				line:SetColor(Vector4(60/255,66/255,60/255,0.78))
			else
				Controls["HouRowName"..i]:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_EMPTY"))
				Controls["HouRowSub"..i]:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_PENDING"))
				Controls["HouRowIcon"..i]:SetHide(true)
				line:SetColor(Vector4(60/255,66/255,60/255,0.78))
			end
			Controls["HouRowTag"..i]:SetHide(not (i==1 and not r))
			if i==g_HouSlot then
				line:SetColor(Vector4(206/255,172/255,104/255,0.95))
			end
		else
			row:SetHide(true)
		end
	end
	Controls.HouCount:SetText(string.format("%d / %d", used, HanHou.GetMax()))
end

-- ---------- 择地（演示数据） ----------
local function RenderPick()
	local list=HanHou.DemoPicks(g_HouSlot)
	for i=1,6 do
		local row=Controls["HouPickRow"..i]
		local it=list[i]
		if it then
			row:SetHide(false)
			Controls["HouPickName"..i]:SetText(it.name)
			Controls["HouPickTer"..i]:SetText(it.terrain or "")
			Controls["HouPickYield"..i]:SetText(it.yield or "")
			local sel=(g_PickSel==i)
			Controls["HouPickMark"..i]:SetText(sel and "◉" or (it.ok and "○" or "×"))
			Controls["HouPickName"..i]:SetAlpha(it.ok and 1 or 0.45)
			Controls["HouPickTer"..i]:SetAlpha(it.ok and 1 or 0.45)
			Controls["HouPickYield"..i]:SetAlpha(it.ok and 1 or 0.45)
		else
			row:SetHide(true)
		end
	end
	local it=list[g_PickSel]
	Controls.HouPickPreview:SetText(it and it.ok and ("封号："..it.title) or "")
	Controls.HouPickCond:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COND")
		.."  ✓"..Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COND_RANK")
		.."  ✓"..Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COND_FULL")
		.."  "..Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COND_RING"))
end

-- ---------- 详情 ----------
local function RenderDetail()
	local r=HanHou.Slots()[g_HouSlot]
	if not r then SetMode("roster") return end
	IconHookup(11,60,"Han_Merit_atlas",Controls.HouDetIcon)
	Controls.HouDetName:SetText(Locale.ConvertTextKey(r.title or "TXT_KEY_HAN_HOU_EMPTY"))
	Controls.HouDetSince:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_FIXED_CITY"))
	local jun=r.junKey and Locale.ConvertTextKey(r.junKey) or ""
	local cty=r.countyKey and Locale.ConvertTextKey(r.countyKey) or ""
	Controls.HouDetFief:SetText(cty.." · "..jun)
	Controls.HouDetYield:SetText("+2 [ICON_GOLD] · +1 文化")
	Controls.HouDetFirst:SetText("—")
	local st=r.state or "NORMAL"
	local stKey=(st=="PILLAGED") and "TXT_KEY_HAN_HOU_ST_PILLAGED"
		or (st=="LOST") and "TXT_KEY_HAN_HOU_ST_LOST" or "TXT_KEY_HAN_HOU_ST_NORMAL"
	Controls.HouDetState:SetText(Locale.ConvertTextKey(stKey))
	Controls.HouDetRepair:SetHide(st~="PILLAGED")
	Controls.HouDetStrip:SetHide(st~="LOST")
end

function RenderHou()
	Controls.HouRoster:SetHide(g_HouMode~="roster")
	Controls.HouPick:SetHide(g_HouMode~="pick")
	Controls.HouDetail:SetHide(g_HouMode~="detail")
	Controls.HouTitle:SetText(Locale.ConvertTextKey(
		g_HouMode=="pick" and "TXT_KEY_HAN_HOU_PICK_TITLE"
		or g_HouMode=="detail" and "TXT_KEY_HAN_HOU_DETAIL_TITLE"
		or "TXT_KEY_HAN_HOU_ROSTER"))
	Controls.HouClose:SetHide(g_HouMode~="roster")
	Controls.HouOpenPick:SetHide(g_HouMode~="roster")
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
			SetMode("detail")
		else
			g_PickSel=0
			SetMode("pick")
		end
	end)
end
for i=1,6 do
	Controls["HouPickBtn"..i]:RegisterCallback(Mouse.eLClick,function()
		local it=HanHou.DemoPicks(g_HouSlot)[i]
		if it and it.ok then g_PickSel=i; RenderHou() end
	end)
end
Controls.HouPickBack:RegisterCallback(Mouse.eLClick,function() SetMode("roster") end)
Controls.HouDetBack:RegisterCallback(Mouse.eLClick,function() SetMode("roster") end)
Controls.HouClose:RegisterCallback(Mouse.eLClick,function() HouClose() end)
Controls.HouOpenPick:RegisterCallback(Mouse.eLClick,function()
	g_HouSlot=1; g_PickSel=0; SetMode("pick")
end)
Controls.HouPickConfirm:RegisterCallback(Mouse.eLClick,function()
	-- 接口：HanHou.EnfeoffPlot(g_Unit, g_HouSlot, plot)
end)
Controls.HouDetLocate:RegisterCallback(Mouse.eLClick,function()
	-- 接口：HanHou.LocatePlot(g_HouSlot)
end)
Controls.HouDetRepair:RegisterCallback(Mouse.eLClick,function()
	-- 接口：HanHou.RepairHou(g_HouSlot)
end)
Controls.HouDetStrip:RegisterCallback(Mouse.eLClick,function()
	-- 接口：HanHou.StripHou(g_HouSlot)
end)


--==========================================================================================================================
-- 临时调试：军功 / 武功 / 战功（F2 开关）
--==========================================================================================================================
local g_Dbg=false

local function SetD(u, d)
	local keys={}
	for k in pairs(d) do keys[#keys+1]=k end
	table.sort(keys)
	local out={}
	for _,k in ipairs(keys) do out[#out+1]=k.."="..tostring(d[k]) end
	u:SetScriptData(table.concat(out,";")..";")
end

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

local function RefreshDbg()
	if not g_Unit then return end
	local d=GetD(g_Unit)
	Controls.DbgInfo:SetText(string.format("M%d  W%d  P%d", d.MIL, d.WU, d.PTS))
end

local g_DbgBusy=false
local function DbgApply(fn)
	if not g_Unit or g_DbgBusy then return end
	g_DbgBusy=true
	local d=GetD(g_Unit)
	fn(d)
	d.MIL=math.max(0, math.min(11, d.MIL or 0))
	d.WU=math.max(0, math.min(11, d.WU or 0))
	d.PTS=math.max(0, d.PTS or 0)
	pcall(function() SetD(g_Unit, d) end)
	pcall(function() SyncPromos(g_Unit, d) end)
	pcall(function() Render(g_Unit) end)
	pcall(function() RefreshDbg() end)
	g_DbgBusy=false
end

local function DbgToggle()
	g_Dbg=not g_Dbg
	Controls.DbgPanel:SetHide(not g_Dbg)
	if g_Dbg then RefreshDbg() end
end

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

print("[Han] MeritCard loaded")
