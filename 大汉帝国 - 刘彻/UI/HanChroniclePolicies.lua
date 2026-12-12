--==========================================================================================================================
-- 大汉编年 · 纪年政策槽状态
--   建元为常驻被动，不占槽；其余按纪年解锁。
--   槽位容量：基础 2 张；宝物集齐 10 件 +1；元封（纪年 5）起再 +1，最多 4 张。
--   可撤销/替换；所有授予与撤销都标 bFree=true，不涨政策阈值。
--   存档：HANCHRON_POL=槽1,槽2,槽3,槽4;  空位为 -1（兼容旧的两位格式）
--==========================================================================================================================

HanChroniclePolicies = HanChroniclePolicies or {}
local P = HanChroniclePolicies

local POL_PREFIX = "HANCHRON_POL="
local BASE_PREFIX = "HANCHRON_POLBASE="   -- 已自动初始化到第几个基线
local INIT_PREFIX = "HANCHRON_POL_INIT="
local TREASURE_PREFIX = "HANBOX="

local BASE_SLOTS = 2
local TREASURE_SLOTS = 10      -- 集齐 10 件宝物解锁第 3 槽
local ERA_SLOT4 = 5            -- 元封起解锁第 4 槽

local TYPES = {}
for i = 0, 10 do
	TYPES[i] = "POLICY_HAN_CHRON_" .. i
end
P.TYPES = TYPES

local function ActivePlayer()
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
			return string.sub(data, 1, a - 1) .. prefix .. value .. ";" .. string.sub(data, e + 1)
		end
		from = b + 1
	end
	if data ~= "" and string.sub(data, -1) ~= ";" then data = data .. ";" end
	return data .. prefix .. value .. ";"
end

-- 宝物件数：统一从 HanRelics 取（它读 HANBOX= 位掩码）。
-- 原先这里自己读 HANBOX= 的整数，与 HanRelics 会成为两套口径，故改为转调。
function P.GetTreasureCount()
	if HanRelics and HanRelics.Count then
		local ok, n = pcall(HanRelics.Count)
		if ok and type(n) == "number" then return n end
	end
	-- 兜底：HanRelics 未加载时按 0 处理（不影响政策槽下限）
	return 0
end

-- 当前可用槽数
function P.GetSlotCapacity()
	local cap = BASE_SLOTS
	if P.GetTreasureCount() >= TREASURE_SLOTS then cap = cap + 1 end
	if HanChronicleData.GetEraIndex() >= ERA_SLOT4 then cap = cap + 1 end
	return cap
end

-- 返回四个槽位（-1 为空/不可用），并做合法性清洗
function P.GetActiveSlots()
	local p = ActivePlayer()
	if not p then return -1, -1, -1, -1 end
	local raw = FindValue(p:GetScriptData() or "", POL_PREFIX)
	if not raw then return -1, -1, -1, -1 end

	local era = HanChronicleData.GetEraIndex()
	local cap = P.GetSlotCapacity()
	local out = {}
	for i = 1, 4 do
		out[i] = -1
	end
	local n = 0
	for piece in string.gmatch(raw .. ",", "([^,]*),") do
		n = n + 1
		if n > 4 then break end
		local v = tonumber(piece) or -1
		if v < 1 or v > 10 or v > era or n > cap then
			v = -1
		end
		out[n] = v
	end
	-- 去重：同一政策不能占两个槽
	local seen = {}
	for i = 1, 4 do
		local v = out[i]
		if v >= 0 then
			if seen[v] then out[i] = -1 else seen[v] = true end
		end
	end
	return out[1], out[2], out[3], out[4]
end

function P.SlotIndexOf(idx)
	local a, b, c, d = P.GetActiveSlots()
	local list = { a, b, c, d }
	for i = 1, 4 do
		if list[i] == idx then return i end
	end
	return 0
end

local function GetSlotList()
	local a, b, c, d = P.GetActiveSlots()
	return { a, b, c, d }
end

local function SaveSlots(list)
	local p = ActivePlayer()
	if not p then return false end
	local parts = {}
	for i = 1, 4 do
		parts[i] = tostring(list[i] or -1)
	end
	local data = ReplaceValue(p:GetScriptData() or "", POL_PREFIX, table.concat(parts, ","))
	local ok = pcall(function() p:SetScriptData(data) end)
	if ok then
		print("[Han] Chronicle policy slots: " .. table.concat(parts, ","))
	end
	return ok
end

function P.IsUnlocked(idx)
	return type(idx) == "number" and idx >= 0 and idx <= 10
		and idx <= HanChronicleData.GetEraIndex()
end

function P.IsPassive(idx)
	return idx == 0
end

function P.IsActive(idx)
	return P.SlotIndexOf(idx) > 0
end

local function SetPolicy(idx, enabled)
	if idx < 0 then return true end
	local typ = TYPES[idx]
	local pid = typ and GameInfoTypes[typ]
	if not pid then
		print("[Han] policy type missing: " .. tostring(typ))
		return false
	end
	local p = ActivePlayer()
	if not p then return false end
	local ok = pcall(function()
		p:SetHasPolicy(pid, enabled and true or false, true)
	end)
	if not ok then return false end
	local changed = (p:HasPolicy(pid) == (enabled and true or false))
	-- 只在「激活」时给音效；撤销是静默操作，不需要声音
	if changed and enabled then
		pcall(function() Events.AudioPlay2DSound("AS2D_INTERFACE_POLICY") end)
	end
	return changed
end

-- 该纪年应自动填到第几个基线槽
local function BaselineTarget(era)
	local cap = P.GetSlotCapacity()
	local n = 0
	if era >= 1 and cap >= 1 then n = 1 end
	if era >= 2 and cap >= 2 then n = 2 end
	return n
end

-- 建立/补齐默认槽位。
--   已初始化到第几槽记在 BASE_PREFIX 里；纪年推进只补新增的槽，
--   玩家主动撤销的旧槽不动。
function P.EnsureBaseline()
	local p = ActivePlayer()
	if not p then return false end
	local data = p:GetScriptData() or ""

	local era = HanChronicleData.GetEraIndex()
	local target = BaselineTarget(era)

	-- 被动政策（POLICY_HAN_CHRON_0）始终启用
	pcall(function() SetPolicy(0, true) end)

	-- 已初始化到哪一档
	local already = math.floor(tonumber(FindValue(data, BASE_PREFIX)) or 0)
	already = math.max(0, math.min(4, already))

	-- 首次运行：把槽位数据落盘（哪怕全空），并记 INIT
	local fresh = not (FindValue(data, POL_PREFIX) or FindValue(data, INIT_PREFIX))
	if fresh then
		if not SaveSlots({ -1, -1, -1, -1 }) then return false end
		data = ReplaceValue(p:GetScriptData() or "", INIT_PREFIX, "1")
		p:SetScriptData(data)
		data = p:GetScriptData() or ""
	end

	-- 需要补的槽：already+1 .. target
	if target <= already then return true end

	local list = GetSlotList()
	local changed = false
	local reached = already          -- 实际补到第几档
	for slot = already + 1, target do
		-- 只补空槽；已有内容的不覆盖
		if (list[slot] or -1) < 0 then
			local idx = slot            -- 基线：槽 n 用政策 n
			if GameInfoTypes[TYPES[idx]] and SetPolicy(idx, true) then
				list[slot] = idx
				changed = true
			end
		end
		-- 该槽已有内容也算补齐；政策启用失败则不推进，
		-- 否则会记成「已初始化」却实际没生效，下次永远不会再补
		if (list[slot] or -1) >= 0 then
			reached = slot
		else
			break
		end
	end

	if changed and not SaveSlots(list) then return false end

	data = ReplaceValue(p:GetScriptData() or "", BASE_PREFIX, tostring(reached))
	return pcall(function() p:SetScriptData(data) end)
end

-- 读档/刷新时把存档里的槽位同步到实际政策状态。
function P.Reconcile()
	local p = ActivePlayer()
	if not p then return end
	P.EnsureBaseline()
	local list = GetSlotList()
	local era = HanChronicleData.GetEraIndex()

	for i = 0, 10 do
		local should = (i == 0)
		if i > 0 then
			should = false
			for s = 1, 4 do
				if list[s] == i then should = true end
			end
			if i > era then should = false end
		end
		SetPolicy(i, should)
	end
	P.SyncMayiPromotions()
end

function P.ClearSlot(slot)
	local list = GetSlotList()
	local idx = list[slot]
	if not idx or idx < 0 then return false end
	list[slot] = -1
	if not SetPolicy(idx, false) then return false end
	if not SaveSlots(list) then
		SetPolicy(idx, true)
		return false
	end
	if idx == 1 then P.SyncMayiPromotions() end
	return true
end

-- 点击一个已解锁政策：
--   已启用 → 撤销；未启用 → 先填空位，满槽则替换 selectedSlot。
function P.Toggle(idx, selectedSlot)
	if not P.IsUnlocked(idx) or P.IsPassive(idx) then return false end
	local list = GetSlotList()
	local cap = P.GetSlotCapacity()

	local mine = 0
	for s = 1, 4 do
		if list[s] == idx then mine = s end
	end
	if mine > 0 then return P.ClearSlot(mine) end

	if not GameInfoTypes[TYPES[idx]] then return false end
	local p = ActivePlayer()
	if not p then return false end

	-- 优先填空位
	local target = 0
	for s = 1, cap do
		if list[s] < 0 then
			target = s
			break
		end
	end
	local replaced = -1
	if target == 0 then
		target = math.max(1, math.min(selectedSlot or 1, cap))
		replaced = list[target]
		list[target] = idx
	else
		list[target] = idx
	end

	if not SetPolicy(idx, true) then
		list[target] = (replaced >= 0) and replaced or -1
		return false
	end
	if replaced >= 0 and not SetPolicy(replaced, false) then
		SetPolicy(idx, false)
		list[target] = replaced
		return false
	end
	if not SaveSlots(list) then
		SetPolicy(idx, false)
		if replaced >= 0 then SetPolicy(replaced, true) end
		return false
	end
	if idx == 1 or replaced == 1 then P.SyncMayiPromotions() end
	return true
end

function P.GetUnlockedList()
	local out = {}
	for i = 0, HanChronicleData.GetEraIndex() do out[#out + 1] = i end
	return out
end

--==========================================================================================================================
-- 专属晋升、每回合效果与加载对账
--==========================================================================================================================
local MAYI_PROMO = "PROMOTION_HAN_CHRON_MAYI"

local function ApplyMayiPromotion(u, enabled)
	if not u or u:IsDead() then return end
	local id = GameInfoTypes[MAYI_PROMO]
	if not id then return end
	local ok, combat = pcall(function() return u:GetUnitCombatType() end)
	if not ok or combat ~= GameInfoTypes.UNITCOMBAT_MOUNTED then return end
	if enabled then
		if not u:IsHasPromotion(id) then u:SetHasPromotion(id, true) end
	else
		if u:IsHasPromotion(id) then u:SetHasPromotion(id, false) end
	end
end

function P.SyncMayiPromotions()
	local p = ActivePlayer()
	if not p then return end
	local enabled = P.IsActive(1)
	for u in p:Units() do ApplyMayiPromotion(u, enabled) end
end

function P.ApplyTurnEffects()
	local p = ActivePlayer()
	if not p or not HanCiv.IsHan(p) or not p:IsHuman() then return end

	-- 封禅：+3 信仰/回合（另有每座神庙 +1 信仰由 SQL 的
	-- Policy_BuildingClassYieldChanges 提供，不在这里重复发放）
	if P.IsActive(5) then p:ChangeFaith(3) end

	if P.IsActive(7) then
		for i = 0, GameDefines.MAX_CIV_PLAYERS - 1 do
			local minor = Players[i]
			if minor and minor:IsMinorCiv() and minor:IsAlive()
				and minor:GetAlly() == p:GetID() then
				minor:ChangeMinorCivFriendshipWithMajor(p:GetID(), 2)
			end
		end
	end
end

-- 仅供界面调试重置使用：清空槽位，保留建元常驻。
function P.ResetForDebug()
	for i = 1, 10 do SetPolicy(i, false) end
	SaveSlots({ -1, -1, -1, -1 })
	SetPolicy(0, true)
	P.SyncMayiPromotions()
end

-- 新单位也享受马邑之谋。
function P.OnUnitCreated(iPlayer, iUnit)
	local p = ActivePlayer()
	if not p or p:GetID() ~= iPlayer or not P.IsActive(1) then return end
	local u = p:GetUnitByID(iUnit)
	if u then ApplyMayiPromotion(u, true) end
end
