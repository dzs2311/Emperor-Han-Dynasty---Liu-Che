-- ============================================================================
-- 汉文明判断（军功爵 / 侯位等界面共用）
--   用法：在界面 .lua 顶部 include("HanCivGate")
--   这些界面只应属于汉文明，玩家用 IGE 切到其它文明时不应显示。
-- ============================================================================

HanCiv = {}

-- 不在加载阶段强制读取 GameInfoTypes；读取失败时延后到调用时再取。
HanCiv.ID = (GameInfoTypes and GameInfoTypes.CIVILIZATION_SP_HAN) or nil

function HanCiv.IsHan(p)
	if p == nil then return false end
	local ok, v = pcall(function() return p:GetCivilizationType() end)
	if not ok or v == nil then return false end
	if HanCiv.ID == nil and GameInfoTypes then
		HanCiv.ID = GameInfoTypes.CIVILIZATION_SP_HAN
	end
	return HanCiv.ID ~= nil and v == HanCiv.ID
end

function HanCiv.Active()
	local ok, p = pcall(function() return Players[Game.GetActivePlayer()] end)
	if ok then return p end
	return nil
end

-- 当前玩家是否为汉文明
function HanCiv.ActiveIsHan()
	local p = HanCiv.Active()
	return p ~= nil and p:IsHuman() and HanCiv.IsHan(p)
end

return HanCiv
