-- 精简爵位卡 · 对齐设计稿：160 球徽 + 属性行 + 3×4 效果 + 主次路线互换
include("IconSupport")
print("[Han] MeritCard loading")

local ATLAS="Han_Merit_fill_atlas"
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


local function ShowPromos(route, lv)
	for i = 1, 11 do
		local ico = Controls["PromoIcon" .. i]
		local lbl = Controls["PromoName" .. i]
		if ico and lbl then
			if i <= lv then
				local pid = (route == "MIL") and ("PROMOTION_HAN_MIL_" .. i) or ("PROMOTION_HAN_WU_" .. i)
				local info = GameInfo.UnitPromotions[pid]
				if info then IconHookup(info.PortraitIndex, 32, info.IconAtlas, ico) end
				lbl:SetText((route == "MIL") and MilName(i) or WuName(i))
				local help = Locale.ConvertTextKey((route == "MIL" and "TXT_KEY_PROMOTION_HAN_MIL_" or "TXT_KEY_PROMOTION_HAN_WU_") .. i .. "_HELP")
				ico:SetToolTipString(help)
				lbl:SetToolTipString(help)
				ico:SetHide(false)
				lbl:SetHide(false)
			else
				ico:SetHide(true)
				lbl:SetHide(true)
			end
		end
	end
end
-- 无爵提示 / 阶级提示
local function ShowEmptyHint(show)
	if Controls.EmptyHint then Controls.EmptyHint:SetHide(not show) end
end
local function SetBandHint()
	if Controls.BandHint then
		Controls.BandHint:SetText("士 4 · 大夫 4 · 卿 3")
	end
end
SetBandHint()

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
	Controls.CardSub:SetText("大汉 · "..((uinfo and uinfo.Description) and Locale.ConvertTextKey(uinfo.Description) or ""))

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

	if wuPrimary then
		Controls.PrimHeader:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU"))
		Controls.SecHeader:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL"))
		IconHookup(11+d.WU,160,ATLAS,Controls.PrimIcon)
		Controls.PrimIcon:SetAlpha(1)
		Controls.PrimName:SetText(WuName(d.WU))
		Controls.PrimSub:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU").." "..d.WU.." 级")
		Controls.PrimProg:SetText(d.WU.." / 11")
		local nxt=WU_PRICE[d.WU+1]
		Controls.PrimNext:SetText(nxt and (WuName(d.WU+1).." · "..nxt.." 金") or "MAX")
		Controls.PrimBarFill:SetSizeVal(math.max(4,math.floor(274*d.WU/11)),8)
		Controls.PrimSrc:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_GOLD").." "..p:GetGold().." · "..Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_WEI").." "..GetWei().." / 11")
		ShowPromos("WU", d.WU)
		ShowEmptyHint(d.WU == 0)
		local helpWU=Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_"..(d.WU>0 and d.WU or 1).."_HELP")
		Controls.PrimIcon:SetToolTipString(helpWU)
		Controls.PrimName:SetToolTipString(helpWU)
		IconHookup(0,80,ATLAS,Controls.SecIcon)
		Controls.SecIcon:SetAlpha(0.45)
		Controls.SecName:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL").." · "..MilName(0))
		Controls.SecSub:SetText("战功冻结")
		Controls.SecState:SetText("")
		Controls.SecWarn:SetText("")
		Controls.ActionBtn:SetOffsetVal(204,206)
		Controls.ActionBtn:SetHide(not (d.WU<11))
		if d.WU==7 and d.CONV==0 then Controls.ActionLabel:SetText("折算") else Controls.ActionLabel:SetText("购爵") end
	else
		Controls.PrimHeader:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL"))
		Controls.SecHeader:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU"))
		IconHookup(d.MIL>0 and (d.MIL-1) or 0,160,ATLAS,Controls.PrimIcon)
		Controls.PrimIcon:SetAlpha(d.MIL>0 and 1 or 0.45)
		Controls.PrimName:SetText(MilName(d.MIL))
		Controls.PrimSub:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL").." "..d.MIL.." 级")
		local nxt=MIL_CUM[d.MIL+1]
		Controls.PrimProg:SetText(d.PTS.." / "..(nxt or "—"))
		if d.MIL>=11 then
			Controls.PrimNext:SetText("下一阶：列侯（需册封）")
		else
			Controls.PrimNext:SetText(nxt and ("下一阶 "..MilName(d.MIL+1)) or "MAX")
		end
		local pct=nxt and math.min(1,d.PTS/nxt) or 1
		Controls.PrimBarFill:SetSizeVal(math.max(4,math.floor(274*pct)),8)
		Controls.PrimSrc:SetText("累计战功 "..d.PTS)
		ShowPromos("MIL", d.MIL)
		ShowEmptyHint(d.MIL == 0)
		local helpMIL=Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_"..(d.MIL>0 and d.MIL or 1).."_HELP")
		Controls.PrimIcon:SetToolTipString(helpMIL)
		Controls.PrimName:SetToolTipString(helpMIL)
		-- 副：武功
		if d.WU>0 then
			IconHookup(11+d.WU,80,ATLAS,Controls.SecIcon)
			Controls.SecIcon:SetAlpha(1)
			Controls.SecName:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU").." · "..WuName(d.WU))
			Controls.SecSub:SetText(Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_"..d.WU.."_HELP"))
		else
			IconHookup(12,80,ATLAS,Controls.SecIcon)
			Controls.SecIcon:SetAlpha(0.55)
			Controls.SecName:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU").." · "..Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_UNBOUGHT"))
			Controls.SecSub:SetText("造士 100 金起")
		end
		local show=false; local label=""
		if d.MIL>0 then
			Controls.SecState:SetText("军功路线不可购")
			Controls.SecWarn:SetText("军功与购爵互斥")
		elseif d.WU==7 and d.CONV==0 then
			Controls.SecState:SetText("可折算"); Controls.SecWarn:SetText("千夫可折算一次")
			show=true; label="折算"
		elseif d.WU<11 then
			Controls.SecState:SetText((d.WU==0) and "未购" or "可购下一级")
			Controls.SecWarn:SetText("购爵后停止累积战功")
			show=true; label="购爵"
		else
			Controls.SecState:SetText("已满"); Controls.SecWarn:SetText("")
		end
		Controls.ActionBtn:SetOffsetVal(24,476)
		Controls.ActionBtn:SetHide(not show)
		Controls.ActionLabel:SetText(label)
	end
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


-- 列侯门：双轨共同顶点，需册封
local function RenderGate()
	local gate = Controls.PromoGate
	if gate == nil then return end
	local info = GameInfo.UnitPromotions["PROMOTION_HAN_MIL_12"]
	if info then IconHookup(info.PortraitIndex, 32, info.IconAtlas, gate) end
	Controls.PromoGateName:SetText("列侯")
	Controls.PromoGateHint:SetText("需册封")
	Controls.GateNote:SetText("列侯是双轨共同顶点：任一轨 11 级 + 空余侯位，由册封获得")
end
RenderGate()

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
	local id=g_UnitID
	if id<0 then return end
	Close(); LuaEvents.HanMerit_OpenScreen(id)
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
local EFFECT_PROMOS={
	"PROMOTION_MOBILITY","PROMOTION_SHOCK_1","PROMOTION_DRILL_1","PROMOTION_MARCH",
	"PROMOTION_BARRAGE_1","PROMOTION_MEDIC","PROMOTION_SENTRY","PROMOTION_MARCH",
	"PROMOTION_MARCH","PROMOTION_COVER_1","PROMOTION_WOODSMAN","PROMOTION_ALTITUDE_TRAINING"
}
for i,pid in ipairs(EFFECT_PROMOS) do
	local info=GameInfo.UnitPromotions[pid]
	local ctl=Controls["EffIcon"..i]
	if info and ctl then IconHookup(info.PortraitIndex,32,info.IconAtlas,ctl) end
end

ContextPtr:SetHide(true)
print("[Han] MeritCard loaded")
