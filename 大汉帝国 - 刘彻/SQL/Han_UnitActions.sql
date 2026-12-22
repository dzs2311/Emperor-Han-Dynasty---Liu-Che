-- 大汉 · 单位动作（DB 定义；校验/执行/AI 在 MPDLL 的 CvUnitActions）
-- 天子剑：承影机甲轨道空投（原 Lua 按钮效果迁入 DB/C++）

INSERT OR REPLACE INTO UnitActions
(Type, ActionType, NameKey, TitleKey, ToolTipKey, IconAtlas, PortraitIndex,
 RequiredPromotionType, RequiredPolicyType, Range,
 RequireCityPlot, RequireFriendlyTerritory, RequireFullMoves, SetMovesZero,
 AIUse, AIWeight, AIRequiresWar)
VALUES
('HAN_ORBITAL_DROP', 'TELEPORT', 'TXT_KEY_TITLE_HAN_EMPEROR', 'TXT_KEY_TITLE_HAN_EMPEROR', 'TXT_KEY_COND_HAN_EMPEROR',
 'promoHan_atlas', 16, 'PROMOTION_HAN_ELITE_MECH', NULL, 40,
 1, 0, 1, 1, 1, 100, 1);
