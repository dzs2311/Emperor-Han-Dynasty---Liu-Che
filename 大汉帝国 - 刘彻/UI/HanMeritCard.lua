-- 精简爵位卡 · 对齐设计稿：160 球徽 + 属性行 + 3×4 效果 + 主次路线互换
include("IconSupport")
include("InstanceManager")
include("HanHou")
include("HanCivGate")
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
		if d.MIL>=12 then
			Controls.PrimNext:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_HOU_TITLE"))
		elseif d.MIL>=11 then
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
	if not HanCiv.ActiveIsHan() then return end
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
Events.ActivePlayerTurnStart.Add(function()
	if g_Open then HanHou.Validate() end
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
				Controls["HouRowName"..i]:SetText(HanHou.TitleOf(r, i))
				local jun = HanHou.JunNameOf(r)
				local cty = HanHou.CountyNameOf(r)
				Controls["HouRowSub"..i]:SetText(jun.." · "..cty)
				local ctl = Controls["HouRowIcon"..i]
				ctl:SetHide(false)
				local drawn = false
				if r.founderType and r.founderType > 0 then
					local uinfo = GameInfo.Units[r.founderType]
					if uinfo and uinfo.IconAtlas and uinfo.PortraitIndex then
						drawn = IconHookup(uinfo.PortraitIndex, 32,
							uinfo.IconAtlas, ctl) and true or false
					end
				end
				if not drawn then
					IconHookup(11, 32, "Han_Merit_atlas", ctl)
				end
				-- 产出摘要（被劫掠/失地时置灰）
				yCtl:SetText(yieldsTxt)
				local st = r.state or "NORMAL"
				yCtl:SetAlpha((st == "NORMAL") and 1 or 0.4)
				-- 状态圆点
				stCtl:SetHide(false)
				stCtl:SetColor((st == "PILLAGED") and C_PL
					or (st == "LOST") and C_LOST or C_OK)
				tagCtl:SetHide(true)
				line:SetColor(Vector4(60/255,66/255,60/255,0.78))
			else
				Controls["HouRowName"..i]:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_EMPTY"))
				Controls["HouRowSub"..i]:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_PENDING"))
				Controls["HouRowIcon"..i]:SetHide(true)
				stCtl:SetHide(true)
				yCtl:SetText("")
				-- 空位标签：专属 / 可册封 / 条件不足
				local ok, why = HanHou.CanEnfeoff(g_Unit, i)
				tagCtl:SetHide(false)
				if i == 1 and not ok then
					tagCtl:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_JINJUN_TAG"))
				elseif ok then
					tagCtl:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_CAN"))
				else
					tagCtl:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_CANDENY"))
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
	Controls.HouCount:SetText(string.format("%d / %d", used, HanHou.GetMax()))
end

-- ---------- 择地（按郡国分组 + 滚动，组内按距治所排序） ----------
local g_PickList = {}
local g_PickIM = nil
local g_PickHex = nil
local g_PickRing = {}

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

-- 高亮目标地块 + 周围 6 格淡标（单格描边太细，看不清）
local RING_DX = {1, 1, 0, -1, -1, 0}
local RING_DY = {0, 1, 1, 0, -1, -1}
function MarkPickPlot(plot)
	ClearPickHighlight()
	if not plot then return end
	pcall(function()
		g_PickHex = ToHexFromGrid(Vector2(plot:GetX(), plot:GetY()))
		-- 亮青白：在草地/沙漠/海面上都比金黄显眼
		Events.SerialEventHexHighlight(g_PickHex, true, Vector4(0.55, 1.0, 1.0, 1.0))
		g_PickRing = {}
		local px, py = plot:GetX(), plot:GetY()
		for i = 1, 6 do
			local n = Map.GetPlot(px + RING_DX[i], py + RING_DY[i])
			if n then
				local hx = ToHexFromGrid(Vector2(n:GetX(), n:GetY()))
				g_PickRing[#g_PickRing + 1] = hx
				Events.SerialEventHexHighlight(hx, true, Vector4(0.45, 0.85, 1.0, 0.55))
			end
		end
	end)
end

local g_GrpIM = nil

local function CkMark(ok) return ok and "✓" or "×" end

local function RenderPick()
	local groups = HanHou.Candidates(g_HouSlot, 12, 99)

	if not g_PickIM then
		g_PickIM = InstanceManager:new("HouPickRow", "RowRoot",
			Controls.HouPickStack)
	end
	if not g_GrpIM then
		g_GrpIM = InstanceManager:new("HouPickGroup", "GrpRoot",
			Controls.HouPickStack)
	end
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
		gh.GrpLabel:SetText(string.format("%s · %s　%d 可封",
			g.junName or "", g.seatName or "", #g.items))

		for _, it in ipairs(g.items) do
			g_PickList[#g_PickList + 1] = it
			local idx = #g_PickList
			local inst = g_PickIM:GetInstance()
			inst.RowName:SetText(it.countyName or "")
			inst.RowTer:SetText(it.terrain or "")
			inst.RowYield:SetText(it.yield or "")
			inst.RowDist:SetText(
				Locale.ConvertTextKey("TXT_KEY_HAN_HOU_RING_FMT", it.dist or 0))
			inst.RowMark:SetText((g_PickSel == idx) and "◉" or "○")
			-- 选中：整行底色 + 左侧金条
			local isSel = (g_PickSel == idx)
			if inst.RowSel then inst.RowSel:SetHide(not isSel) end
			if inst.RowSelBar then inst.RowSelBar:SetHide(not isSel) end
			-- 地形着色：草原绿 / 丘陵褐 / 海滨蓝 / 其他灰
			local tc = { ["草原"] = Vector4(0.66,0.82,0.55,1),
			             ["平原"] = Vector4(0.72,0.78,0.52,1),
			             ["丘陵"] = Vector4(0.80,0.68,0.45,1),
			             ["海滨"] = Vector4(0.55,0.74,0.86,1),
			             ["山地"] = Vector4(0.66,0.62,0.58,1) }
			local tv = it.terrain or ""
			for k, col in pairs(tc) do
				if tv:find(k, 1, true) then inst.RowTer:SetColor(col) break end
			end
			inst.RowBtn:RegisterCallback(Mouse.eLClick, function()
				g_PickSel = idx
				if it.plot then
					-- 面板先向两侧让开，中间空出来才能看到地图
					SetPanelsSpread(true)
					MarkPickPlot(it.plot)
					pcall(function() UI.LookAt(it.plot, 1) end)
				end
				RenderHou()
			end)
		end
	end

	-- ScrollPanel 必须在填充后重算尺寸，否则不出现滚动条（原版 ChooseFreeItem 同款三行）
	Controls.HouPickStack:CalculateSize()
	Controls.HouPickStack:ReprocessAnchoring()
	Controls.HouPickScroll:CalculateInternalSize()

	-- 表头
	Controls.HouPickCol1:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COL_NAME"))
	Controls.HouPickCol2:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COL_TER"))
	Controls.HouPickCol3:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COL_YIELD"))
	Controls.HouPickCol4:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_COL_DIST"))

	-- 预览与统计
	local it = g_PickList[g_PickSel]
	if it then
		Controls.HouPickPreview:SetText(Locale.ConvertTextKey(
			"TXT_KEY_HAN_HOU_PREVIEW_FMT", it.title)
			.. "　" .. (it.junKey and Locale.ConvertTextKey(it.junKey) or ""))
	elseif #g_PickList > 0 then
		Controls.HouPickPreview:SetText("")
	else
		Controls.HouPickPreview:SetText(
			Locale.ConvertTextKey("TXT_KEY_HAN_HOU_NOCAND"))
	end
	Controls.HouPickHint:SetText(
		Locale.ConvertTextKey("TXT_KEY_HAN_HOU_CAND_FMT", #g_PickList))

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
local function RenderDetail()
	local r = HanHou.Slots()[g_HouSlot]
	if not r then SetMode("roster") return end
	local plot = HanHou.PlotOf(r)

	IconHookup(11, 56, "Han_Merit_atlas", Controls.HouDetIcon)
	Controls.HouDetName:SetText(HanHou.TitleOf(r, g_HouSlot))
	Controls.HouDetSince:SetText(HanHou.JunNameOf(r).." · "..HanHou.CountyNameOf(r))

	-- 封域
	Controls.HouDetFief:SetText(HanHou.JunNameOf(r).." · "..HanHou.CountyNameOf(r))
	local pos = ""
	if r.plotX and r.plotX >= 0 then
		pos = string.format("(%d, %d)", r.plotX, r.plotY)
	end
	if plot then
		local d = Map.PlotDistance(r.plotX, r.plotY,
			r.plotX, r.plotY)  -- 占位，实际距离下面按治所算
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
	local bonus = HanHou.HouguoBonusText(plot)
	Controls.HouDetBonus:SetText(bonus ~= "" and bonus
		or Locale.ConvertTextKey("TXT_KEY_HAN_HOU_NONE"))

	-- 沿革
	local founder = HanHou.FounderNameOf(r)
	Controls.HouDetFirst:SetText((founder ~= "" and founder or "—"))
	Controls.HouDetLord:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_HOU_LORD_FIRST"))
	local st = r.state or "NORMAL"
	local stKey = (st == "PILLAGED") and "TXT_KEY_HAN_HOU_ST_PILLAGED"
		or (st == "LOST") and "TXT_KEY_HAN_HOU_ST_LOST"
		or "TXT_KEY_HAN_HOU_ST_NORMAL"
	local stTxt = Locale.ConvertTextKey(stKey)
	if st == "LOST" and (r.lostTurn or 0) > 0 then
		local left = HanHou.StripTurns() - (Game.GetGameTurn() - r.lostTurn)
		if left > 0 then
			stTxt = stTxt .. string.format("（%d 回合后可褫夺）", left)
		end
	end
	Controls.HouDetState:SetText(stTxt)
	Controls.HouDetRepair:SetHide(st ~= "PILLAGED")
	-- 褫夺：只有「失地且已满 20 回合」才显示，避免点了没反应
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
			SetMode("detail")
		else
			g_PickSel=0
			SetMode("pick")
		end
	end)
end
Controls.HouPickBack:RegisterCallback(Mouse.eLClick,function() SetMode("roster") end)
Controls.HouDetBack:RegisterCallback(Mouse.eLClick,function() SetMode("roster") end)
Controls.HouPickConfirm:RegisterCallback(Mouse.eLClick,function()
	local it = g_PickList[g_PickSel]
	if not it then return end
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
