--==========================================================================================================================
-- 大汉编年 · 纪年政策槽位
--   状态、容量、解锁、基线、实际授予/撤销都在 MPDLL 的 PolicySlotSets 表族和 C++ 状态里；
--   本文件只做 Lua 兼容接口、音效、文本和界面辅助。
--==========================================================================================================================

HanChroniclePolicies = HanChroniclePolicies or {}
local P = HanChroniclePolicies
local SET_TYPE = "HAN_CHRONICLE"

P.SET_TYPE = SET_TYPE
P.TYPES = {}
for i = 0, 10 do P.TYPES[i] = "POLICY_HAN_CHRON_" .. i end

local function ActivePlayer()
	return Players[Game.GetActivePlayer()]
end

function P.GetTreasureCount()
	if HanRelics and HanRelics.Count then
		local ok, n = pcall(HanRelics.Count)
		if ok and type(n) == "number" then return n end
	end
	return 0
end

-- 让 C++ 的 HAN_RELICS 状态计数器与 HanRelics 的 HANBOX 位图一致。
local function SyncRelics()
	if HanRelics and HanRelics.Count then pcall(HanRelics.Count) end
end

function P.GetSlotCapacity()
	SyncRelics()
	local p = ActivePlayer()
	if p and p.GetPolicySlotSetCapacity then
		local ok, cap = pcall(function() return p:GetPolicySlotSetCapacity(SET_TYPE) end)
		if ok and type(cap) == "number" then return cap end
	end
	return 0
end

function P.GetActiveSlots()
	SyncRelics()
	local p = ActivePlayer()
	if p and p.GetPolicySlotSetSlots then
		local ok, a, b, c, d = pcall(function() return p:GetPolicySlotSetSlots(SET_TYPE) end)
		if ok then return a or -1, b or -1, c or -1, d or -1 end
	end
	return -1, -1, -1, -1
end

function P.SlotIndexOf(idx)
	if type(idx) ~= "number" then return 0 end
	local a, b, c, d = P.GetActiveSlots()
	local list = { a, b, c, d }
	for i = 1, 4 do
		if list[i] == idx then return i end
	end
	return 0
end

function P.IsUnlocked(idx)
	local p = ActivePlayer()
	if not p or not p.IsPolicySlotOptionUnlocked then return false end
	local ok, v = pcall(function() return p:IsPolicySlotOptionUnlocked(SET_TYPE, idx) end)
	return ok and v == true
end

function P.IsPassive(idx)
	local p = ActivePlayer()
	if not p or not p.IsPolicySlotOptionPassive then
		return idx == 0
	end
	local ok, v = pcall(function() return p:IsPolicySlotOptionPassive(SET_TYPE, idx) end)
	return ok and v == true
end

function P.IsActive(idx)
	return P.SlotIndexOf(idx) > 0
end

function P.EnsureBaseline()
	SyncRelics()
	local p = ActivePlayer()
	if not p or not p.EnsurePolicySlotBaseline then return false end
	local ok, res = pcall(function() return p:EnsurePolicySlotBaseline(SET_TYPE) end)
	return ok and res == true
end

function P.Reconcile()
	SyncRelics()
	local p = ActivePlayer()
	if not p or not p.ReconcilePolicySlots then return end
	pcall(function() p:ReconcilePolicySlots(SET_TYPE) end)
end

function P.ClearSlot(slot)
	local p = ActivePlayer()
	if not p or not p.ClearPolicySlot then return false end
	local ok, res = pcall(function() return p:ClearPolicySlot(SET_TYPE, slot) end)
	return ok and res == true
end

function P.Toggle(idx, selectedSlot)
	SyncRelics()
	local p = ActivePlayer()
	if not p or not p.TogglePolicySlotOption then return false end
	local wasActive = P.SlotIndexOf(idx) > 0
	local ok, res = pcall(function()
		return p:TogglePolicySlotOption(SET_TYPE, idx, selectedSlot or 0)
	end)
	if ok and res and not wasActive and P.SlotIndexOf(idx) > 0 then
		pcall(function() Events.AudioPlay2DSound("AS2D_INTERFACE_POLICY") end)
	end
	return ok and res == true
end

function P.GetUnlockedList()
	local out = {}
	for i = 0, HanChronicleData.GetChronicleTierIndex() do
		if P.IsUnlocked(i) then out[#out + 1] = i end
	end
	return out
end

-- 兼容旧调用：实际同步由 MPDLL 的 PolicySlotSet_PromotionSync + C++ 完成。
function P.SyncMayiPromotions()
	local p = ActivePlayer()
	if p and p.SyncPolicySlotPromotions then
		pcall(function() p:SyncPolicySlotPromotions(SET_TYPE) end)
	end
end

-- 手工调试入口；正常回合由 CvPlayer::doTurn 内的 C++ 钩子执行。
function P.ApplyTurnEffects()
	local p = ActivePlayer()
	if p and p.ApplyPolicySlotTurnEffects then
		pcall(function() p:ApplyPolicySlotTurnEffects() end)
	end
end

function P.ResetForDebug()
	local p = ActivePlayer()
	if p and p.ResetPolicySlotSet then
		pcall(function() p:ResetPolicySlotSet(SET_TYPE) end)
	end
end

-- 新单位晋升由 CvUnit::create 内的 C++ 钩子执行；保留兼容入口。
function P.OnUnitCreated(iPlayer, iUnit)
	if iPlayer ~= Game.GetActivePlayer() then return end
	local p = ActivePlayer()
	if p and p.SyncPolicySlotPromotions then
		pcall(function() p:SyncPolicySlotPromotions(SET_TYPE) end)
	end
end

print("[Han] ChroniclePolicies loaded")
