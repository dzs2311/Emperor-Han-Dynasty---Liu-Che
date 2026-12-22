--==========================================================================================================================
-- 大汉编年 · 事件数据层（D 组：DB/C++ 事件系统）
--
--   事件定义、选项、条件、效果、AI 偏好均来自 MPDLL 的 ModEvent_* 表；
--   状态由 C++ 的 CvModEvents 保存在 CvPlayer 中。
--   本文件只负责把 DB 行整理成 UI 需要的 LIST/BY_ID/BY_ERA，并把状态 API 薄封装给 Lua。
--==========================================================================================================================

HanEventsData = HanEventsData or {}

local E = HanEventsData
local function P()
	return Players[Game.GetActivePlayer()]
end

local function BuildList()
	E.LIST = {}
	E.BY_ID = {}
	E.BY_ERA = {}
	local ok = pcall(function()
		for row in GameInfo.ModEvents() do
			local id = row.Type
			local era = row.ChronicleTier or 0
			local ev = {
				id = id,
				era = era,
				img = "Han_Evt_" .. id .. ".dds",
				a = { eventType = id, choiceIndex = 1 },
				b = { eventType = id, choiceIndex = 2 },
				scope = row.Scope or "PLAYER",
			}
			E.BY_ID[id] = ev
			if ev.scope == "PLAYER" then
				E.LIST[#E.LIST + 1] = ev
				E.BY_ERA[era] = E.BY_ERA[era] or {}
				table.insert(E.BY_ERA[era], ev)
			end
		end
	end)
	if ok then
		table.sort(E.LIST, function(a, b)
			if a.era ~= b.era then return a.era < b.era end
			return a.id < b.id
		end)
	end
	E.COUNT = #E.LIST
	E.ERA_COUNT = 11
end
BuildList()

function E.Get(id)
	return E.BY_ID[id]
end

function E.EraName(index)
	local ok, v = pcall(function()
		local e = HanChronicleData and HanChronicleData.TIERS
			and HanChronicleData.TIERS[(index or 0) + 1]
		if e and e.nameKey and Locale then
			return Locale.ConvertTextKey(e.nameKey)
		end
		return nil
	end)
	if ok and v and v ~= "" then return v end
	return ""
end

--==========================================================================================================================
-- 状态（薄封装到 C++）
--==========================================================================================================================
function E.GetDone()
	local p = P()
	if not p or not p.GetModEventDone then return {} end
	local ok, done = pcall(function() return p:GetModEventDone() end)
	return (ok and type(done) == "table") and done or {}
end

function E.IsDone(id)
	local p = P()
	if not p or not p.IsModEventDone then return false end
	local ok, res = pcall(function() return p:IsModEventDone(id) end)
	return ok and res == true
end

function E.GetQueue()
	local p = P()
	if not p or not p.GetModEventQueue then return {} end
	local ok, q = pcall(function() return p:GetModEventQueue() end)
	return (ok and type(q) == "table") and q or {}
end

function E.SaveDone(tbl)
	-- 仅调试入口会调用：空表表示清空全部事件状态。
	if type(tbl) == "table" and next(tbl) == nil then
		local p = P()
		if p and p.ResetModEventState then
			pcall(function() p:ResetModEventState() end)
		end
	end
	return true
end

function E.SaveQueue(q)
	return true
end

function E.GetVars()
	return {}
end

function E.SaveVars(tbl)
	return true
end

function E.Enqueue(id)
	return false
end

function E.Dequeue(id)
	return false
end

function E.ResetAll()
	local p = P()
	if p and p.ResetModEventState then
		pcall(function() p:ResetModEventState() end)
	end
end

function E.CurrentEra()
	local ok, v = pcall(function() return HanChronicleData.GetChronicleTierIndex() end)
	if ok and type(v) == "number" then return v end
	return 0
end

function E.DoneCount()
	local n = 0
	for _ in pairs(E.GetDone()) do n = n + 1 end
	return n
end

print("[Han] EventsData loaded: " .. tostring(E.COUNT) .. " events")
