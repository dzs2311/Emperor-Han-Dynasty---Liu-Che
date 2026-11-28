--[[ 汉爵位 · 详细界面（军功爵 / 武功爵 同壳）
  设计稿：E:\CIV5MOD\.tmp\han_mock\index.html
  左单位头像 / 中路线 / 下详情 / 侯位 7 槽 / 同壳两页
]]
include("IconSupport")
print("[Han] MeritScreen loading")

local ATLAS = "Han_Merit_atlas"   -- 显示用主图集；fill 版只作进度填充
local MIL_CUM = { 2,5,9,15,23,34,48,66,88,116,150 }
local WU_PRICE = { 100,150,200,300,450,650,900,1200,1000,1500,2000 }
local ERA_NEED = { [8]=12,[9]=21,[10]=30,[11]=40 }
local HOU_MAX = 7
local PROMO = {
	move="PROMOTION_MOBILITY", attack="PROMOTION_SHOCK_1", defense="PROMOTION_DRILL_1",
	hold="PROMOTION_DRILL_1", hp="PROMOTION_MARCH", heal="PROMOTION_MEDIC",
	sight="PROMOTION_SENTRY", dr="PROMOTION_COVER_1", immune="PROMOTION_COVER_1",
	terrain="PROMOTION_WOODSMAN", forest="PROMOTION_WOODSMAN", mountain="PROMOTION_ALTITUDE_TRAINING",
	other="PROMOTION_MOBILITY"
}

local g_Unit=nil; local g_UnitID=-1; local g_Tab="MIL"; local g_Sel=1
local g_Open=false; local g_Action=nil

local function GetD(u)
	local d={MIL=0,PTS=0,WU=0,CONV=0}
	for k,v in (u:GetScriptData() or ""):gmatch("([%w_]+)=(%-?%d+)") do
		if d[k]~=nil then d[k]=tonumber(v) or 0 end
	end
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
local function GetHouUsed()
	local p=Players[Game.GetActivePlayer()]; if not p then return 0 end
	local n=0
	for k,v in (p:GetScriptData() or ""):gmatch("([%w_]+)=(%-?%d+)") do
		if k=="HAN_HOU_USED" then n=tonumber(v) or 0 end
	end
	return n
end
local function GetWeiUsed()
	local p=Players[Game.GetActivePlayer()]; if not p then return 0 end
	local n=0
	for k,v in (p:GetScriptData() or ""):gmatch("([%w_]+)=(%-?%d+)") do
		if k=="HAN_WEI_USED" then n=tonumber(v) or 0 end
	end
	return n
end
local function GetEra()
	local p=Players[Game.GetActivePlayer()]; if not p then return 0 end
	local n=0
	for k,v in (p:GetScriptData() or ""):gmatch("([%w_]+)=(%-?%d+)") do
		if k=="HAN_ERA" then n=tonumber(v) or 0 end
	end
	return n
end
local function HouState(d)
	if d.MIL>=12 then return "已册封",false end
	if (d.MIL>=11 or d.WU>=11) and GetHouUsed()<HOU_MAX then return "可册封",true end
	return "未达",false
end
local function IsEliteType(ut)
	local info=GameInfo.Units[ut]
	if info and info.ProjectPrereq and info.ProjectPrereq~="" then return true end
	if info and info.Type and info.Type:find("ELITE",1,true) then return true end
	return false
end
local function ParseItems(t)
	local out={}
	for seg in t:gmatch("[^；]+") do
		seg=seg:gsub("^%s+",""):gsub("%s+$","")
		if seg~="" then
			local kind="other"
			if seg:find("维护费") then kind="gold"
			elseif seg:find("移动") then kind="move"
			elseif seg:find("攻击") then kind="attack"
			elseif seg:find("防御") or seg:find("驻守") then kind="defense"
			elseif seg:find("生命") then kind="hp"
			elseif seg:find("回血") then kind="heal"
			elseif seg:find("视野") then kind="sight"
			elseif seg:find("无视伤害") or seg:find("免伤") then kind="dr"
			elseif seg:find("免疫") then kind="immune"
			elseif seg:find("无视地形") then kind="terrain"
			elseif seg:find("无视森林") then kind="forest"
			elseif seg:find("穿越山地") then kind="mountain"
			end
			out[#out+1]={kind=kind,text=seg}
		end
	end
	return out
end
local function MilItems(lv)
	if lv<=0 then return {} end
	return ParseItems(Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_MIL_"..lv.."_HELP"))
end
local function WuItems(lv)
	if lv<=0 then return {} end
	return ParseItems(Locale.ConvertTextKey("TXT_KEY_PROMOTION_HAN_WU_"..lv.."_HELP"))
end
local function SetIcon(ctrl,pid)
	local info=GameInfo.UnitPromotions[pid]
	if info then IconHookup(info.PortraitIndex,32,info.IconAtlas,ctrl) end
end
local function RenderEffects(items)
	for i=1,6 do
		local it=items[i]
		local pill=Controls["DetailEff"..i]
		if it then
			pill:SetHide(false)
			if it.kind=="gold" then
				Controls["EffIcon"..i]:SetHide(true)
				Controls["EffText"..i]:SetText("[ICON_GOLD] "..it.text)
			else
				Controls["EffIcon"..i]:SetHide(false)
				SetIcon(Controls["EffIcon"..i],PROMO[it.kind] or PROMO.other)
				Controls["EffText"..i]:SetText(it.text)
			end
		else
			pill:SetHide(true)
		end
	end
end

local function RenderHou(d)
	IconHookup(11,32,ATLAS,Controls.HouIcon)
	local used=GetHouUsed()
	for i=1,7 do
		local dia=Controls["HouDia"..i]
		dia:SetTextureOffset(i<=used and 0 or 16,0)
	end
	Controls.HouCount:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_HOU_COUNT").." "..used.." / "..HOU_MAX)
	local state,can=HouState(d)
	Controls.HouState:SetText(state)
	Controls.HouBtn:SetAlpha(can and 1 or 0.4)
	Controls.HouBtnLabel:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_HOU_ENFEOFF"))
end

local function RenderHero(u,d,p)
	local nm=u:GetName()
	if nm and nm:sub(1,8)=="TXT_KEY_" then nm=Locale.ConvertTextKey(nm) end
	Controls.HeroName:SetText(nm or "")
	Controls.HeroElite:SetText(IsEliteType(u:GetUnitType()) and "精英" or "")
	local uinfo=GameInfo.Units[u:GetUnitType()]
	Controls.HeroSub:SetText("大汉 · "..((uinfo and uinfo.Description) and Locale.ConvertTextKey(uinfo.Description) or ""))
	local ok,off,atlas=pcall(function() return UI.GetUnitPortraitIcon(u) end)
	if ok and off and atlas then
		local texOff,texAtlas=IconLookup(off,128,atlas)
		if texAtlas then
			Controls.HeroPortrait:SetTexture(texAtlas)
			Controls.HeroPortrait:SetTextureOffset(texOff)
		end
	end
	if g_Tab=="MIL" then
		Controls.RouteTitle:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_MIL").." · "..MilName(d.MIL))
		local nxt=MIL_CUM[d.MIL+1]
		local pct=nxt and math.min(1,d.PTS/nxt) or 1
		local ntxt = d.MIL>=11 and "列侯（需册封）" or (MilName(d.MIL+1).." · "..(nxt or "—"))
		Controls.RouteProgress:SetText(d.PTS.." / "..(nxt or "—").." · 下一阶 "..ntxt)
		Controls.RouteBarFill:SetSizeVal(math.max(3,math.floor(300*pct)),6)
		Controls.HeroRes:SetText("累计战功 "..d.PTS)
	else
		Controls.RouteTitle:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_WU").." · "..WuName(d.WU))
		local pct=math.min(1,d.WU/11)
		Controls.RouteProgress:SetText(d.WU.." / 11 · 下一阶 "..(d.WU>=11 and "MAX" or WuName(d.WU+1)))
		Controls.RouteBarFill:SetSizeVal(math.max(3,math.floor(300*pct)),6)
		Controls.HeroRes:SetText(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_GOLD").." "..p:GetGold().."[NEWLINE]"..Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_SHOP_WEI").." "..GetWeiUsed().." / 11")
	end
end

local function WuStateOf(d,lv)
	if d.MIL>0 then return "mil" end
	if lv<=d.WU then
		if lv==7 and d.CONV==0 then return "convert" end
		return "bought"
	end
	if lv>=8 and GetEra()<ERA_NEED[lv] then return "era" end
	if lv==d.WU+1 then
		if lv==11 and GetWeiUsed()>=11 then return "wei" end
		return "buy"
	end
	return "need"
end

local function RenderNodes(u,d)
	for i=1,11 do
		local btn=Controls["NodeButton"..i]; btn:SetHide(false)
		local icon=Controls["NodeIcon"..i]
		local nm=Controls["NodeName"..i]
		local pts=Controls["NodePts"..i]
		local st=Controls["NodeState"..i]
		local alpha=1; local stateTxt=""; local cur=false; local nxt=false
		if g_Tab=="MIL" then
			IconHookup(i-1,64,ATLAS,icon)
			nm:SetText(MilName(i))
			pts:SetText(tostring(MIL_CUM[i]))
			local passed=i<=d.MIL; nxt=(i==d.MIL+1); cur=(i==d.MIL and d.MIL>0)
			alpha=(passed or nxt) and 1 or 0.45
			stateTxt=passed and "已达成" or (nxt and "下一阶" or "")
			if nxt and d.MIL>10 then nxt=false end
		else
			IconHookup(11+i,64,ATLAS,icon)
			nm:SetText(WuName(i))
			pts:SetText(WU_PRICE[i].." 金")
			local s=WuStateOf(d,i)
			if s=="bought" then stateTxt="已购"; alpha=1
			elseif s=="convert" then stateTxt="可折算"; alpha=1
			elseif s=="buy" then stateTxt="可购"; alpha=1
			elseif s=="need" then stateTxt="需先购前级"; alpha=0.45
			elseif s=="era" then stateTxt="编年未达"; alpha=0.45
			elseif s=="wei" then stateTxt="军卫已满"; alpha=0.45
			else stateTxt="军功路线不可购"; alpha=0.45 end
			cur=(i==d.WU and d.WU>0); nxt=(i==d.WU+1 and s=="buy")
		end
		icon:SetAlpha(alpha); nm:SetAlpha(alpha); pts:SetAlpha(alpha); st:SetAlpha(alpha)
		st:SetText(stateTxt)
		local isSel=(i==g_Sel)
		Controls["NodeCur"..i]:SetHide(not (cur and not isSel))
		Controls["NodeNext"..i]:SetHide(not (nxt and not isSel))
		Controls["NodeSel"..i]:SetHide(not isSel)
		Controls["NodeSel"..i]:SetAlpha(1)
		Controls["NodeCur"..i]:SetAlpha(0.8)
		Controls["NodeNext"..i]:SetAlpha(0.55)
		local okT,txt=pcall(function() return nm:GetText() end)
		local okO,ox,oy=pcall(function() local x,y=nm:GetOffsetVal(); return x,y end)
		local okP,pid,pox,poy=pcall(function()
			local p=nm:GetParent()
			local px,py=p:GetOffsetVal()
			return p:GetID(),px,py
		end)
		print("[HanMerit] node",i,"text=",tostring(okT and txt or "?"),"expect=",(g_Tab=="MIL") and MilName(i) or WuName(i),"off=",tostring(okO and (tostring(ox)..","..tostring(oy)) or "?"),"parent=",tostring(okP and pid or "?"),"poff=",tostring(okP and (tostring(pox)..","..tostring(poy)) or "?"))
	end
end

local function RenderDetail(u,d)
	local i=g_Sel
	local rname, lv, req, items, actionTxt, note, act, enabled
	if g_Tab=="MIL" then
		rname=MilName(i); lv="军功爵 "..i.." 级"
		req="需求：累计战功 "..MIL_CUM[i]; items=MilItems(i)
		actionTxt="自动晋升"; note="战功达标自动晋爵"; act=nil; enabled=false
		IconHookup(i-1,64,ATLAS,Controls.DetailIcon)
	else
		rname=WuName(i); lv="武功爵 "..i.." 级"
		req="售价："..WU_PRICE[i].." 金"; items=WuItems(i)
		IconHookup(11+i,64,ATLAS,Controls.DetailIcon)
		local s=WuStateOf(d,i)
		if s=="buy" then actionTxt="购爵"; note="购后冻结战功"; act="buy"; enabled=true
		elseif s=="convert" then actionTxt="折算"; note="千夫可折算一次"; act="convert"; enabled=true
		elseif s=="bought" then actionTxt="已购"; note=""; enabled=false
		elseif s=="need" then actionTxt="需先购前级"; note=""; enabled=false
		elseif s=="era" then actionTxt="编年未达"; note=""; enabled=false
		elseif s=="wei" then actionTxt="军卫已满"; note=""; enabled=false
		else actionTxt="军功路线不可购"; note=""; enabled=false end
	end
	Controls.DetailName:SetText(rname)
	Controls.DetailLv:SetText(lv)
	Controls.DetailReq:SetText(req)
	for j=1,6 do Controls["DetailEff"..j]:SetHide(true) end
	local help=Locale.ConvertTextKey((g_Tab=="MIL" and "TXT_KEY_PROMOTION_HAN_MIL_" or "TXT_KEY_PROMOTION_HAN_WU_")..i.."_HELP")
	Controls.DetailDesc:SetText(help)
	Controls.DetailAction:SetHide(false)
	Controls.DetailActionLabel:SetText(actionTxt)
	Controls.DetailAction:SetAlpha(enabled and 1 or 0.4)
	Controls.DetailNote:SetText(note)
	g_Action=act
end

local function Render()
	local u=g_Unit; if not u then return end
	local d=GetD(u)
	local p=Players[Game.GetActivePlayer()]
	if g_Sel<1 then g_Sel=1 elseif g_Sel>11 then g_Sel=11 end
	RenderHero(u,d,p)
	RenderHou(d)
	RenderNodes(u,d)
	RenderDetail(u,d)
	Controls.TabMilHi:SetHide(g_Tab~="MIL")
	Controls.TabWuHi:SetHide(g_Tab~="WU")
end

local function TabSelect(tab)
	g_Tab=tab
	if g_Unit then
		local d=GetD(g_Unit)
		g_Sel=math.min(11,(tab=="MIL" and d.MIL or d.WU)+1)
	end
	Render()
end
local function NodeSelect(i)
	g_Sel=i
	Render()
end

local function Close()
	if not g_Open then return end
	g_Open=false
	UIManager:DequeuePopup(ContextPtr)
	if UI.decTurnTimerSemaphore then UI.decTurnTimerSemaphore() end
	Controls.Screen:SetHide(true); Controls.BGBlock:SetHide(true); ContextPtr:SetHide(true)
	g_Unit=nil; g_UnitID=-1
end
local function Open(unitID,tab)
	local p=Players[Game.GetActivePlayer()]
	local u=p and p:GetUnitByID(unitID)
	if not u or not u:IsCombatUnit() then return end
	g_Unit=u; g_UnitID=unitID; g_Tab=tab or "MIL"
	local d=GetD(u)
	g_Sel=math.min(11,(g_Tab=="MIL" and d.MIL or d.WU)+1)
	Render()
	if not g_Open then
		g_Open=true
		ContextPtr:SetHide(false); Controls.BGBlock:SetHide(false); Controls.Screen:SetHide(false)
		UIManager:QueuePopup(ContextPtr,PopupPriority.InGameUtmost)
		if UI.incTurnTimerSemaphore then UI.incTurnTimerSemaphore() end
		Controls.TabMilHi:SetHide(g_Tab~="MIL")
		Controls.TabWuHi:SetHide(g_Tab~="WU")
	end
end
local function InputHandler(uiMsg,wParam,lParam)
	if g_Open and uiMsg==KeyEvents.KeyDown and wParam==Keys.VK_ESCAPE then Close(); return true end
end
ContextPtr:SetInputHandler(InputHandler)

Controls.TabMil:RegisterCallback(Mouse.eLClick,function() TabSelect("MIL") end)
Controls.TabWu:RegisterCallback(Mouse.eLClick,function() TabSelect("WU") end)
for i=1,11 do
	Controls["NodeButton"..i]:RegisterCallback(Mouse.eLClick,function() NodeSelect(i) end)
end
Controls.Simple:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_COLLAPSE"))
Controls.Simple:RegisterCallback(Mouse.eLClick,function()
	local id=g_UnitID; Close(); if id>=0 then LuaEvents.HanMerit_Open(id) end
end)
Controls.Close:SetToolTipString(Locale.ConvertTextKey("TXT_KEY_HAN_MERIT_CLOSE"))
Controls.Close:RegisterCallback(Mouse.eLClick,Close)
Controls.DetailAction:RegisterCallback(Mouse.eLClick,function()
	if not g_Unit then return end
	if g_Action=="buy" then
		LuaEvents.HanMerit_Buy(g_UnitID,g_Sel)
	elseif g_Action=="convert" then
		LuaEvents.HanMerit_CardAction(g_UnitID)
	end
end)
Controls.HouBtn:RegisterCallback(Mouse.eLClick,function()
	if g_UnitID>=0 then LuaEvents.HanMerit_Enfeoff(g_UnitID) end
end)
LuaEvents.HanMerit_OpenScreen.Add(function(id) Open(id,"MIL") end)
LuaEvents.HanMerit_OpenTab.Add(function(id,tab) Open(id,tab or "MIL") end)
LuaEvents.HanMerit_Refresh.Add(function() if g_Open and g_Unit then Render() end end)
Events.UnitSelectionChanged.Add(function(playerID,unitID,x,y,z,isSelected)
	if g_Open and (not isSelected or unitID~=g_UnitID) then Close() end
end)
ContextPtr:SetHide(true)
print("[Han] MeritScreen loaded")
