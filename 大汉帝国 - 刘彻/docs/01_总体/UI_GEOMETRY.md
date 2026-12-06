# Civ5 界面控件几何参考

> 自动提取自游戏安装目录的界面 XML（Expansion2 优先，缺省用基础版）。
> 坐标原点均为控件的锚点；`Offset` 单位为像素。

## 顶部资源条

`<游戏>\DLC\Expansion2\UI\InGame\TopPanel.xml`

控件数：18（含 ID）

| 类型 | ID | 锚点 | 偏移 | 尺寸 | 样式 | 贴图 |
|---|---|---|---|---|---|---|
| Stack | `TopPanelInfoStack` | L,T | 10,6 |  |  |  |
| TextButton | `SciencePerTurn` | C,T | 0,0 |  |  |  |
| TextButton | `GoldPerTurn` | C,T | -0,0 |  |  |  |
| TextButton | `InternationalTradeRoutes` | C,T | -0,0 |  |  |  |
| TextButton | `HappinessString` | C,T |  |  |  |  |
| TextButton | `GoldenAgeString` | C,T |  |  |  |  |
| TextButton | `CultureString` | C,T |  |  |  |  |
| TextButton | `TourismString` | C,T |  |  |  |  |
| TextButton | `FaithString` | C,T |  |  |  |  |
| TextButton | `ResourceString` | C,T |  |  |  |  |
| TextButton | `UnitSupplyString` | C,C |  |  |  |  |
| Image | `UnitSupplyString` | C,T | 0,-3 | 20.20 |  | OverSupplyLimit.dds |
| TextButton | `MenuButton` | C,C |  |  |  |  |
| TextButton | `CivilopediaButton` | C,C |  |  |  |  |
| Label | `CurrentDate` | C,C |  |  |  |  |
| Label | `CurrentTurn` | C,C |  |  |  |  |
| Grid | `TopPanelMouseover` |  | 8.0 | 530,90 | GridBlack8 |  |
| Label | `TooltipLabel` |  | 12,12 |  |  |  |

## 城旗

`<游戏>\DLC\Expansion2\UI\InGame\CityBannerManager.xml`

控件数：86（含 ID）

| 类型 | ID | 锚点 | 偏移 | 尺寸 | 样式 | 贴图 |
|---|---|---|---|---|---|---|
| Container | `CityBanners` |  |  |  |  |  |
| Container | `StrategicViewStrikeButtons` |  |  |  |  |  |
| WorldAnchor | `Anchor` |  |  |  |  |  |
| Image | `CityBannerBackgroundArch` | C,C | 0,-7 | 64,64 |  | CityBannerGrowthColor.dds |
| Button | `BannerButton` | C,C | 0,0 | 160,40 |  |  |
| Image | `CityBannerBackgroundIcon` | C,C |  | 111,32 |  | CityBannerBackground.dds |
| Image | `CityBannerBGRightHL` | R,C |  | 32,32 |  | CityBannerRightBackground.dds |
| Image | `CityBannerBGLeftHL` | L,C |  | 32,32 |  | CityBannerLeftBackground.dds |
| AlphaAnim | `CityBannerButtonGlow` |  | 0,-12 | 111,64 |  | CityBannerButtonGlow.dds |
| Image | `CityBannerButtonBase` | C,C | 0,0 | 140,64 |  | CityBannerButtonBase.dds |
| Image | `CityBannerBackground` | C,C | 0,0 | 111,32 |  | CityBannerBackground.dds |
| Image | `CityBannerLeftBackground` | R,C |  | 32,32 |  | CityBannerRightBackground.dds |
| Button | `CityBannerProductionButton` | L,C |  | 48,64 |  | CityBannerProductionBackground.dds |
| Image | `CityBannerProductionImage` | C,C | 0,0 | 45,45 |  | CityBannerProductionImage.dds |
| Image | `CityBannerRightBackground` | L,C |  | 32,32 |  | CityBannerLeftBackground.dds |
| Label | `CityPopulation` | C,C | 0,-1 |  |  |  |
| Image | `CityBannerBackgroundHL` | C,C | 0,0 | 111,32 |  | CityBannerBackgroundHL.dds |
| Box | `GrowthBox` | L,C | 0,0 | 6,30 |  |  |
| Bar | `GrowthBarShadow` | C,B | 0,0 | 4,30 |  |  |
| Bar | `GrowthBar` | C,B | 0,0 | 4,30 |  |  |
| Label | `CityGrowth` | R,B | 1,2 |  |  |  |
| Bar | `ProductionBarShadow` | C,B | 0,0 | 4,30 |  |  |
| Bar | `ProductionBar` | C,B | 0,0 | 4,30 |  |  |
| Label | `BuildGrowth` | L,B | 1,2 |  |  |  |
| Label | `CityProductionName` | C,C | 0,6 |  |  |  |
| Stack | `NameStack` | C,C | 0,0 |  |  |  |
| Label | `CityName` | L,C | 0,-1 |  |  |  |
| Container | `ReligiousIconContainer` |  |  | 32,32 |  |  |
| Image | `ReligiousIconShadow` | L,C | 1,1 | 32,32 |  | ReligiousSymbolsWhite32_Expansion.dds |
| Image | `ReligiousIcon` | L,C | 0,0 | 32,32 |  | ReligiousSymbolsWhite32_Expansion.dds |
| Button | `EjectGarrison` | C,T | 0,40 |  | Button_128 |  |
| Box | `CityBannerHealthBarBase` | C,B | 0,1 | 102,7 |  |  |
| Bar | `CityBannerHealthBar` | C,C | 0,0 | 98,3 |  |  |
| Image | `GarrisonFrame` | C,C | -42,-8 | 64,64 |  | GarrisonFrame.dds |
| Image | `CityBannerStrengthFrame` | C,C | 0,0 | 128,48 |  | CityBannerStrengthFrame.dds |
| Label | `CityStrength` | C,C | 6,4 |  |  |  |
| Button | `CityRangeStrikeButton` | C,C | 0,64 | 64,64 |  | CityBombard.dds |
| AlphaAnim | `CityRangeStrikeAnim` | C,C | 0,64 | 64,64 |  | CityBannerStrengthAlpha.dds |
| Stack | `IconsStack` | C,C | 0,30 |  |  |  |
| Label | `RazingIcon` | C,C | 0,0 |  |  |  |
| Label | `ResistanceIcon` | C,C | 0,0 |  |  |  |
| Label | `ConnectedIcon` | C,C | 0,0 |  |  |  |
| Label | `BlockadedIcon` | C,C | 0,0 |  |  |  |
| Label | `PuppetIcon` | C,C | 0,0 |  |  |  |
| Label | `OccupiedIcon` | C,C | 0,0 |  |  |  |
| Label | `SpyIcon` | C,C | 0,0 |  |  |  |
| Label | `DiplomatIcon` | C,C | 0,0 |  |  |  |
| WorldAnchor | `Anchor` |  |  |  |  |  |
| Button | `BannerButton` | C,C | 0,0 | 257,48 |  |  |
| Image | `CityBannerBackground` | C,C | 0,0 | 32,32 |  | CityBannerBackground.dds |
| Image | `CityBannerBackgroundHL` | C,C | 0,0 | 32,32 |  | CityBannerBackgroundHL.dds |
| Image | `CityBannerBaseFrame` | C,C | 0,0 | 32,32 |  | CityBannerFrame.dds |
| Image | `LeftBackground` | L,C |  | 32,32 |  | CityBannerLeftBackground.dds |
| Label | `CityPopulation` | C,C | 0,-2 |  |  |  |
| Image | `RightBackground` | R,C |  | 32,32 |  | CityBannerRightBackground.dds |
| Image | `StatusIconBG` | L,T |  | 32.32 |  | CityStateMeterBlack32.dds |
| Image | `StatusIcon` | L,T |  | 32.32 |  | CityStateMilitaristic.dds |
| Image | `StatusMeterFrame` | C,B | 0.2 | 161.7 |  | CityStateMeterBase.dds |
| TextureBar | `NegativeStatusMeter` | L,C |  | 81.7 |  | CityStateMeterBaseRed.dds |
| TextureBar | `PositiveStatusMeter` | R,C |  | 81.7 |  | CityStateMeterBaseBlue.dds |
| Image | `StatusMeterMarker` | C,C | 0,1 | 16,16 |  | CityStateMeterFrameIcon16.dds |
| Stack | `NameStack` | C,C | 0,1 |  |  |  |
| Image | `MinorIndicator` | L,C | 0,0 | 32,32 |  | CivSymbolAtlas32.dds |
| Label | `CityName` | L,C | 0,-1 |  |  |  |
| Container | `ReligiousIconContainer` | L,C |  | 32,32 |  |  |
| Image | `ReligiousIconShadow` | L,C | 1,1 | 32,32 |  | ReligiousSymbolsWhite32_Expansion.dds |
| Image | `ReligiousIcon` | L,C | 0,0 | 32,32 |  | ReligiousSymbolsWhite32_Expansion.dds |
| Box | `CityBannerHealthBarBase` | C,C | 0,-12 | 100,5 |  |  |
| Bar | `CityBannerHealthBar` | C,C | 0,0 | 98,3 |  |  |
| Label | `CityStrength` | C,C | 6,-24 |  |  |  |
| Label | `CityProductionName` | C,C | 0,5 |  |  |  |
| Label | `BuildGrowth` | C,C | 0,-22 |  |  |  |
| Stack | `IconsStack` | C,C | 0,30 |  |  |  |
| Label | `RazingIcon` | C,C | 0,0 |  |  |  |
| Label | `ResistanceIcon` | C,C | 0,0 |  |  |  |
| Label | `ConnectedIcon` | C,C | 0,0 |  |  |  |
| Label | `BlockadedIcon` | C,C | 0,0 |  |  |  |
| Label | `PuppetIcon` | C,C | 0,0 |  |  |  |
| Label | `OccupiedIcon` | C,C | 0,0 |  |  |  |
| Label | `SpyIcon` | C,C | 0,0 |  |  |  |
| Label | `DiplomatIcon` | C,C | 0,0 |  |  |  |
| WorldAnchor | `Anchor` |  |  |  |  |  |
| Button | `CityRangeStrikeButton` | C,C | 0,21 | 48,48 |  | CityBombard_Small.dds |
| AlphaAnim | `StrengthAlpha` | C,C |  | 48,48 |  | CityBannerStrengthAlpha_Small.dds |
| AlphaAnim | `MouseOver` | C,C |  | 48,48 |  | CityBannerStrengthAlpha_Small.dds |
| AlphaAnim | `CityRangeStrikeAnim` | C,C | 0,21 | 48,48 |  | CityBannerStrengthAlpha_Small.dds |

## 单位面板

`<游戏>\DLC\Expansion2\UI\InGame\WorldView\UnitPanel.xml`

控件数：64（含 ID）

| 类型 | ID | 锚点 | 偏移 | 尺寸 | 样式 | 贴图 |
|---|---|---|---|---|---|---|
| GridButton | `UnitActionButton` | R,T | 0,0 | 50,50 | BaseButton |  |
| Image | `UnitActionIcon` | C,C | 0,0 | 64,64 |  | UnitActions.dds |
| Image | `UnitPromotionImage` |  |  | 32,32 |  | Promotions256.dds |
| Box | `Base` |  |  | Full,Full |  |  |
| Image | `BackgroundCivFrame` | L,B | 234,18 | 64,64 |  | IconFrame64.dds |
| Image | `BackgroundCivSymbol` | C,C | 0,0 | 128,128 |  | CivSymbolsColor.dds |
| Grid | `SecondaryStretchy` | L,B | 70,-39 | 94,446 | Grid9Detail48Black |  |
| Grid | `PrimaryStretchy` | L,B | -154,-39 | 240,462 | Grid9DetailFive140 |  |
| Grid | `WorkerActionPanel` | L,B | 200,123 | 290,210 | Grid9DetailFive140 |  |
| TextButton | `EditButton` | R,T | 30,25 |  |  |  |
| Label | `WorkerText` | C,T | 0,18 |  |  |  |
| Label | `PromotionText` | L,T | 60,18 |  |  |  |
| FlipAnim | `PromotionAnimation` | L,T | 12,-12 | 64,64 |  | PromotionAnimation.dds |
| GridButton | `RecommendedActionButton` | R,T | 25,50 | 50,50 | BaseButton |  |
| Label | `RecommendedActionLabel` | L,C |  |  |  |  |
| Image | `RecommendedActionImage` | C,C | 0,0 | 64,64 |  | UnitActions.dds |
| Image | `RecommendedActionDivider` | C,T | 0,105 | 240.1 |  | bar300x2.dds |
| Grid | `` | L,B | 200,116 | 280,210 | Grid9DetailFive140 |  |
| GridButton | `PromotionButton` | L,B | 220,160 | 266,32 |  |  |
| Stack | `PromotionStack` | L,T | 0,-58 |  |  |  |
| Button | `UnitNameButton` | C,C |  | 280,22 |  |  |
| Label | `UnitName` | C,C | 0,-4 |  |  |  |
| Button | `CycleLeft` | R,C |  | 32,32 |  | UnitPanelArrows.dds |
| Button | `CycleRight` | L,C |  | 32,32 |  | UnitPanelArrows.dds |
| Stack | `EarnedPromotionStack` | R,T | -2,-4 |  |  |  |
| Grid | `XPFrame` | R,C | 0,0 | 275,12 | Grid9FrameTurns |  |
| TextureBar | `XPMeter` | L,T | 3,2 | 269,7 |  | XPmeter.dds |
| Grid | `UnitMovementBox` | R,C | 0,0 | 260,27 | Grid9FrameTurns |  |
| TextButton | `UnitStatMovement` | R,C | 10,-2 |  |  |  |
| TextButton | `UnitStatNameMovement` | R,C | 90,-2 |  |  |  |
| Grid | `UnitStatusInfo` | R,C | 2,0 | 260,27 | Grid9Frame27SquareBlack |  |
| Grid | `UnitStrengthBox` | R,C | 0,0 | 260,27 | Grid9FrameTurns |  |
| TextButton | `UnitStatStrength` | R,C | 10,-2 |  |  |  |
| TextButton | `UnitStatNameStrength` | R,C | 90,-2 |  |  |  |
| Grid | `UnitRangedAttackBox` | R,C | 0,0 | 260,27 | Grid9FrameTurns |  |
| TextButton | `UnitStatRangedAttack` | R,C | 10,-2 |  |  |  |
| TextButton | `UnitStatNameRangedAttack` | R,C | 90,-2 |  |  |  |
| Grid | `WorkerProgressIconFrame` | L,B | 155,12 | 50,50 | Grid9BlueFrame |  |
| Box | `WorkerProgressFrame` | C,C | 0,0 | 46,45 |  |  |
| Label | `WorkerProgressLabel` | R,B | 8,8 |  |  |  |
| TextureBar | `WorkerProgressBar` | C,C | 0,0 | 46.45 |  | WorkerMeter.dds |
| Image | `WorkerProgressIcon` | C,C | 0,0 | 45,45 |  |  |
| Image | `UnitPortrait` | L,B | -28,-23 | 256,256 |  | UnitPortraitsAncientMedieval.dds |
| Button | `UnitPortraitButton` | L,B | -28,-23 | 256,256 |  |  |
| Image | `UnitTypeFrame` | L,B | 0,0 | 54,54 |  | UnitTypeFrame.dds |
| Image | `UnitIconBackground` | C,C | 0,0 | 38,38 |  | unitbackteamcolor.dds |
| Image | `UnitIconShadow` | C,C |  | 32,32 |  | UnitFlagAtlasWhite.dds |
| Image | `UnitIcon` | C,C | 0,0 | 32,32 |  | UnitFlagAtlasWhite.dds |
| GridButton | `SecondaryButton` | L,B | 11,224 | 48,32 | SmallButton2 |  |
| Image | `SecondaryImageOpen` | C,C | 0,1 | 64,32 |  | OpenSecondary.dds |
| Image | `SecondaryImageClosed` | C,C | -1,1 | 64,32 |  | CloseSecondary.dds |
| Stack | `BuildStack` | L,B | 225,166 |  |  |  |
| Stack | `SecondaryStack` | L,B | 92,238 |  |  |  |
| Stack | `PrimaryStack` | L,B | 9,260 |  |  |  |
| Button | `BuildCityButton` | R,T | -8,2 | 64,64 |  | BuildCity64.dds |
| Grid | `UnitActionMouseover` |  | 8.0 | 530,90 | GridBlack8 |  |
| Label | `UnitActionHotKey` | R,T | 8,8 |  |  |  |
| Label | `UnitActionText` |  | 12,10 |  |  |  |
| Label | `UnitActionHelp` |  | 12,28 |  |  |  |
| Image | `HealthBar` | L,B | 490,1 | 17,127 |  | HealthBarBlack.dds |
| Image | `GreenBar` | C,B | -1,2 | 9,122 |  | HealthBarGreen.dds |
| Image | `YellowBar` | C,B | -1,2 | 9,122 |  | HealthBarYellow.dds |
| Image | `RedBar` | C,B | -1,2 | 14,30 |  | HealthBarRed.dds |
| AlphaAnim | `RedAnim` | R,B | 0,0 | 9,122 |  | HealthBarRed.dds |

## 小地图

`<游戏>\DLC\Expansion2\UI\InGame\WorldView\MiniMapPanel.xml`

控件数：26（含 ID）

| 类型 | ID | 锚点 | 偏移 | 尺寸 | 样式 | 贴图 |
|---|---|---|---|---|---|---|
| Stack | `Item` |  |  |  |  |  |
| Box | `KeyColor` | C,C |  | 12,12 |  |  |
| Label | `KeyName` | L,T | 5.0 |  |  |  |
| Stack | `SideStack` | R,B | 377,-39 |  |  |  |
| Grid | `LegendFrame` | R,B | 0,0 |  | Grid9DetailSix140 |  |
| Stack | `LegendStack` | C,C | 0,0 |  |  |  |
| Label | `OverlayTitle` | C,T | 0,0 |  |  |  |
| Grid | `OptionsPanel` | R,B |  | 300,300 | Grid9DetailSix140 |  |
| Stack | `MainStack` | C,C | 0,5 |  |  |  |
| Stack | `StrategicStack` | C,T | 0,0 |  |  |  |
| Label | `OverlayName` | L,T | 0,5 |  |  |  |
| PullDown | `OverlayDropDown` |  | 0,5 | 210,27 | GenericPullDown |  |
| Label | `IconName` | L,T | 0,5 |  |  |  |
| PullDown | `IconDropDown` |  | 0,5 | 210,27 | GenericPullDown |  |
| CheckBox | `ShowFeatures` | L,T | 0,0 |  |  |  |
| CheckBox | `ShowFogOfWar` | L,T | 0,0 |  |  |  |
| CheckBox | `HideRecommendation` | L,T | 0,0 |  |  |  |
| CheckBox | `ShowResources` | L,T | 0,0 |  |  |  |
| CheckBox | `ShowYield` | L,T | 0,0 |  |  |  |
| CheckBox | `ShowGrid` | L,T | 0,0 |  |  |  |
| CheckBox | `ShowTrade` | L,T | 0,0 |  |  |  |
| Button | `StrategicViewButton` | C,T | 0,0 | 45.45 |  | MainStrategicButton.dds |
| Image | `StrategicMO` | C,C | 0,0 | 45.45 |  | MainStrategicButton.dds |
| AlphaAnim | `StrategicHL` | C,C | 0,0 | 45.45 |  | MainStrategicButtonHL.dds |
| Button | `MapOptionsButton` | C,T |  | 45.45 |  | NotificationNotes.dds |
| Button | `Minimap` | C,C |  | 320,190 |  |  |

## 科技面板

`<游戏>\DLC\Expansion2\UI\InGame\TechPanel.xml`

控件数：13（含 ID）

| 类型 | ID | 锚点 | 偏移 | 尺寸 | 样式 | 贴图 |
|---|---|---|---|---|---|---|
| LuaContext | `TechPopup` |  |  |  |  |  |
| Grid | `ActiveStyle` | L,T | 30,4 | 0,0 | Grid9FrameBlack |  |
| Button | `B1` | C,C |  | 64,64 |  |  |
| Button | `B2` | C,C |  | 64,64 |  |  |
| Button | `B3` | C,C |  | 64,64 |  |  |
| Button | `B4` | C,C |  | 64,64 |  |  |
| Button | `B5` | C,C |  | 64,64 |  |  |
| GridButton | `TechButton` | L,T | 130,36 | 360,36 | BaseButton |  |
| Label | `TechText` | L,C | 60,0 |  |  |  |
| Label | `FinishedTechText` | L,C | 0,-1 |  |  |  |
| Button | `BigTechButton` | L,T | -1,24 | 220.220 |  | TechPanelBack.dds |
| Image | `TechIcon` | C,C |  | 214.214 |  |  |
| Meter | `ResearchMeter` | C,C |  | 220,220 |  | TechPanelMeter.dds |

## 巨作弹窗

`<游戏>\DLC\Expansion2\UI\InGame\Popups\GreatWorkPopup.xml`

控件数：10（含 ID）

| 类型 | ID | 锚点 | 偏移 | 尺寸 | 样式 | 贴图 |
|---|---|---|---|---|---|---|
| Grid | `Window` | C,C | 0,26 | 990,650 | Grid9DetailThree140 |  |
| Label | `Title` | C,T | 0,18 |  |  |  |
| Image | `TopIcon` | C,C | -1,20 | 128.128 |  | GreatWorksAtlas128_Exp2.dds |
| ScrollPanel | `GreatWorkSplashClip` | L,T | 17,45 | 957,563 |  |  |
| Box | `GreatWorkSplashContainer` | L,T |  | 957,563 |  |  |
| Image | `GreatWorkSplash` | L,T |  | 957,563 |  |  |
| GridButton | `LowerCaptionFrame` | C,B | 0,-10 | 240,46 | SmallButton |  |
| Label | `LowerCaption` | C,C | 0,-5 |  |  |  |
| Label | `Quote` | L,C | 100,-10 |  |  |  |
| GridButton | `CloseButton` | C,B | 0,-6 | 200,32 |  |  |

## 城邦外交弹窗

`<游戏>\DLC\Expansion2\UI\InGame\Popups\CityStateDiploPopup.xml`

控件数：99（含 ID）

| 类型 | ID | 锚点 | 偏移 | 尺寸 | 样式 | 贴图 |
|---|---|---|---|---|---|---|
| Box | `BGBlock` |  |  |  | BGBlock_ClearTopBar |  |
| Image | `TitleIcon` | C,T | 0,-33 | 300.200 |  | CityStatePopupTop100.dds |
| Label | `TitleLabel` | C,T | 0,0 |  |  |  |
| Image | `CivIcon` | L,C | 0,0 | 32,32 |  | CivSymbolAtlas32.dds |
| Label | `DescriptionLabel` | C,T | 0,0 |  |  |  |
| Image | `BackgroundImage` | C,T | 1,0 | 523.300 |  |  |
| Image | `StatusIconBG` | L,T | -32,0 | 32.32 |  | CityStateMeterBlack32.dds |
| Image | `StatusIcon` | C,C | 0.0 | 32.32 |  | CityStateMilitaristic.dds |
| TextureBar | `NegativeStatusMeter` | L,C |  | 81.7 |  | CityStateMeterBaseRed.dds |
| TextureBar | `PositiveStatusMeter` | R,C |  | 81.7 |  | CityStateMeterBaseBlue.dds |
| Label | `StatusLabel` | L,T | 22,5 |  |  |  |
| Label | `StatusInfo` | R,T | 12,0 |  |  |  |
| Image | `StatusMeterMarker` | C,C | 0,1 | 32.32 |  | CityStateMeterFrameIcon32.dds |
| Label | `QuestLabel` | R,T | -7,0 |  |  |  |
| TextButton | `QuestInfo` | R,T | 12,0 |  |  |  |
| Label | `AllyLabel` | R,T | -7,0 |  |  |  |
| Container | `AllyIconContainer` | R,T | 0,-8 | 32,32 |  |  |
| Image | `AllyIconBG` | C,C | 0,0 | 32,32 |  | CivIconBGSizes.dds |
| Image | `AllyIconShadow` | C,C | 0,1 | 24,24 |  | CivSymbolAtlas32.dds |
| Image | `AllyIcon` | C,C | -1,0 | 24,24 |  | CivSymbolsColor256.dds |
| Label | `AllyText` | R,T | 12,0 |  |  |  |
| Label | `TraitLabel` | R,T | 0,0 |  |  |  |
| Label | `TraitInfo` | R,T | 12,0 |  |  |  |
| Label | `PersonalityLabel` | R,T | 0,0 |  |  |  |
| Label | `PersonalityInfo` | R,T | 12,0 |  |  |  |
| Label | `ResourcesLabel` | R,T | 0,0 |  |  |  |
| Label | `ResourcesInfo` | R,T | 12,0 |  |  |  |
| ScrollPanel | `ButtonScrollPanel` | L,T | 0,57 | 495,225 |  |  |
| Stack | `ButtonStack` | C,T | 0,0 | 0,0 |  |  |
| Button | `PeaceButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `PeaceLabel` | C,C | 0,0 |  |  |  |
| AlphaAnim | `PeaceAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `PeaceButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `GiveButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `GiveLabel` | C,C | 0,0 |  |  |  |
| AlphaAnim | `GiveAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `GiveButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `PledgeButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `PledgeLabel` | C,C | 0,0 |  |  |  |
| AlphaAnim | `PledgeAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `PledgeButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `RevokePledgeButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `RevokePledgeLabel` | C,C | 0,0 |  |  |  |
| AlphaAnim | `RevokePledgeAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `RevokePledgeButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `TakeButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `TakeLabel` | C,C | 0,0 |  |  |  |
| AlphaAnim | `TakeAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `TakeButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `WarButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `WarLabel` | C,C | 0,0 |  |  |  |
| AlphaAnim | `WarAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `WarButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `NoUnitSpawningButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `NoUnitSpawningLabel` | C,C | 0,0 |  |  |  |
| AlphaAnim | `NoUnitSpawningAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `NoUnitSpawningButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `BuyoutButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `BuyoutLabel` | C,C | 0,0 |  |  |  |
| AlphaAnim | `BuyoutAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `BuyoutButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Stack | `GiveStack` | C,T | 0,0 | 0,0 |  |  |
| Button | `SmallGiftButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `SmallGift` | C,C | 0,0 |  |  |  |
| AlphaAnim | `SmallGiftAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `SmallGiftButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `MediumGiftButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `MediumGift` | C,C | 0,0 |  |  |  |
| AlphaAnim | `MediumGiftAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `MediumGiftButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `LargeGiftButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `LargeGift` | C,C | 0,0 |  |  |  |
| AlphaAnim | `LargeGiftAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `LargeGiftButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `UnitGiftButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `UnitGift` | C,C | 0,0 |  |  |  |
| AlphaAnim | `UnitGiftAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `UnitGiftButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `TileImprovementGiftButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `TileImprovementGift` | C,C | 0,0 |  |  |  |
| AlphaAnim | `TileImprovementGiftAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `TileImprovementGiftButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `ExitGiveButton` | C,C | 0,0 | 500,32 |  |  |
| Stack | `TakeStack` | C,T | 0,0 | 0,0 |  |  |
| Button | `GoldTributeButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `GoldTributeLabel` | C,C | 0,0 |  |  |  |
| AlphaAnim | `GoldTributeAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `GoldTributeButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `UnitTributeButton` | C,C | 0,0 | 500,32 |  |  |
| Label | `UnitTributeLabel` | C,C | 0,0 |  |  |  |
| AlphaAnim | `UnitTributeAnim` | C,C | 0,0 | 500,35 |  |  |
| Grid | `UnitTributeButtonHL` |  | 0,0 | 500,35 | Grid9FrameTurnsHL |  |
| Button | `ExitTakeButton` | C,C | 0,0 | 500,32 |  |  |
| GridButton | `CloseButton` | L,B | 14,0 | 150,32 | SmallButton |  |
| GridButton | `FindOnMapButton` | R,B | 14,0 | 150,32 | SmallButton |  |
| Box | `BullyConfirm` |  |  |  | BGBlock |  |
| Label | `BullyConfirmLabel` | C,T | 0,74 |  |  |  |
| GridButton | `YesBully` | C,T | 0,0 | 400,42 | BaseButton |  |
| GridButton | `NoBully` | C,T | 0,0 | 400,42 | BaseButton |  |
