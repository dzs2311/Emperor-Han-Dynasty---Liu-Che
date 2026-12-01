--[[ ==========================================================================
  HanHou.lua — 侯位 / 册封数据层
  数据：XML/Text/Han_Hou_Data.xml（103 郡国 / 治所 / 可封县名，来自 MERIT_MIL12.html 表 9）
  · 本文件只有 ASCII 键名，中文全部在文本 XML 里
  · 郡治不可封；表内县名可封；表外城市按可封处理
  · 7 个侯位，第 1 位为「期门禁军」专属（固定长安，长平侯 / 冠军侯 二选一）
========================================================================== ]]

local HOU_MAX = 7
local JINJUN_UNIT = "UNIT_HAN_ELITE_RIDER"
local JINJUN_CITY_KEY = "TXT_KEY_HAN_HOU_S00"
local JINJUN_TITLES = { "TXT_KEY_HAN_HOU_CHANGPING", "TXT_KEY_HAN_HOU_CHAMPION" }
local MIL_REQ = 11

local JUN = {
	{ jun = "TXT_KEY_HAN_HOU_J00", seat = "TXT_KEY_HAN_HOU_S00",
	  counties = { "TXT_KEY_HAN_HOU_J00_C00", "TXT_KEY_HAN_HOU_J00_C01", "TXT_KEY_HAN_HOU_J00_C02", "TXT_KEY_HAN_HOU_J00_C03", "TXT_KEY_HAN_HOU_J00_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J01", seat = "TXT_KEY_HAN_HOU_S01",
	  counties = { "TXT_KEY_HAN_HOU_J01_C00", "TXT_KEY_HAN_HOU_J01_C01", "TXT_KEY_HAN_HOU_J01_C02", "TXT_KEY_HAN_HOU_J01_C03", "TXT_KEY_HAN_HOU_J01_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J02", seat = "TXT_KEY_HAN_HOU_S02",
	  counties = { "TXT_KEY_HAN_HOU_J02_C00", "TXT_KEY_HAN_HOU_J02_C01", "TXT_KEY_HAN_HOU_J02_C02", "TXT_KEY_HAN_HOU_J02_C03", "TXT_KEY_HAN_HOU_J02_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J03", seat = "TXT_KEY_HAN_HOU_S03",
	  counties = { "TXT_KEY_HAN_HOU_J03_C00", "TXT_KEY_HAN_HOU_J03_C01", "TXT_KEY_HAN_HOU_J03_C02", "TXT_KEY_HAN_HOU_J03_C03", "TXT_KEY_HAN_HOU_J03_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J04", seat = "TXT_KEY_HAN_HOU_S04",
	  counties = { "TXT_KEY_HAN_HOU_J04_C00", "TXT_KEY_HAN_HOU_J04_C01", "TXT_KEY_HAN_HOU_J04_C02", "TXT_KEY_HAN_HOU_J04_C03", "TXT_KEY_HAN_HOU_J04_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J05", seat = "TXT_KEY_HAN_HOU_S05",
	  counties = { "TXT_KEY_HAN_HOU_J05_C00", "TXT_KEY_HAN_HOU_J05_C01", "TXT_KEY_HAN_HOU_J05_C02", "TXT_KEY_HAN_HOU_J05_C03", "TXT_KEY_HAN_HOU_J05_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J06", seat = "TXT_KEY_HAN_HOU_S06",
	  counties = { "TXT_KEY_HAN_HOU_J06_C00", "TXT_KEY_HAN_HOU_J06_C01", "TXT_KEY_HAN_HOU_J06_C02", "TXT_KEY_HAN_HOU_J06_C03", "TXT_KEY_HAN_HOU_J06_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J07", seat = "TXT_KEY_HAN_HOU_S07",
	  counties = { "TXT_KEY_HAN_HOU_J07_C00", "TXT_KEY_HAN_HOU_J07_C01", "TXT_KEY_HAN_HOU_J07_C02", "TXT_KEY_HAN_HOU_J07_C03", "TXT_KEY_HAN_HOU_J07_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J08", seat = "TXT_KEY_HAN_HOU_S08",
	  counties = { "TXT_KEY_HAN_HOU_J08_C00", "TXT_KEY_HAN_HOU_J08_C01", "TXT_KEY_HAN_HOU_J08_C02", "TXT_KEY_HAN_HOU_J08_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J09", seat = "TXT_KEY_HAN_HOU_S09",
	  counties = { "TXT_KEY_HAN_HOU_J09_C00", "TXT_KEY_HAN_HOU_J09_C01", "TXT_KEY_HAN_HOU_J09_C02", "TXT_KEY_HAN_HOU_J09_C03", "TXT_KEY_HAN_HOU_J09_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J10", seat = "TXT_KEY_HAN_HOU_S10",
	  counties = { "TXT_KEY_HAN_HOU_J10_C00", "TXT_KEY_HAN_HOU_J10_C01", "TXT_KEY_HAN_HOU_J10_C02", "TXT_KEY_HAN_HOU_J10_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J11", seat = "TXT_KEY_HAN_HOU_S11",
	  counties = { "TXT_KEY_HAN_HOU_J11_C00", "TXT_KEY_HAN_HOU_J11_C01", "TXT_KEY_HAN_HOU_J11_C02", "TXT_KEY_HAN_HOU_J11_C03", "TXT_KEY_HAN_HOU_J11_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J12", seat = "TXT_KEY_HAN_HOU_S12",
	  counties = { "TXT_KEY_HAN_HOU_J12_C00", "TXT_KEY_HAN_HOU_J12_C01", "TXT_KEY_HAN_HOU_J12_C02", "TXT_KEY_HAN_HOU_J12_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J13", seat = "TXT_KEY_HAN_HOU_S13",
	  counties = { "TXT_KEY_HAN_HOU_J13_C00", "TXT_KEY_HAN_HOU_J13_C01", "TXT_KEY_HAN_HOU_J13_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J14", seat = "TXT_KEY_HAN_HOU_S14",
	  counties = { "TXT_KEY_HAN_HOU_J14_C00", "TXT_KEY_HAN_HOU_J14_C01", "TXT_KEY_HAN_HOU_J14_C02", "TXT_KEY_HAN_HOU_J14_C03", "TXT_KEY_HAN_HOU_J14_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J15", seat = "TXT_KEY_HAN_HOU_S15",
	  counties = { "TXT_KEY_HAN_HOU_J15_C00", "TXT_KEY_HAN_HOU_J15_C01", "TXT_KEY_HAN_HOU_J15_C02", "TXT_KEY_HAN_HOU_J15_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J16", seat = "TXT_KEY_HAN_HOU_S16",
	  counties = { "TXT_KEY_HAN_HOU_J16_C00", "TXT_KEY_HAN_HOU_J16_C01", "TXT_KEY_HAN_HOU_J16_C02", "TXT_KEY_HAN_HOU_J16_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J17", seat = "TXT_KEY_HAN_HOU_S17",
	  counties = { "TXT_KEY_HAN_HOU_J17_C00", "TXT_KEY_HAN_HOU_J17_C01", "TXT_KEY_HAN_HOU_J17_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J18", seat = "TXT_KEY_HAN_HOU_S18",
	  counties = { "TXT_KEY_HAN_HOU_J18_C00", "TXT_KEY_HAN_HOU_J18_C01", "TXT_KEY_HAN_HOU_J18_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J19", seat = "TXT_KEY_HAN_HOU_S19",
	  counties = { "TXT_KEY_HAN_HOU_J19_C00", "TXT_KEY_HAN_HOU_J19_C01", "TXT_KEY_HAN_HOU_J19_C02", "TXT_KEY_HAN_HOU_J19_C03", "TXT_KEY_HAN_HOU_J19_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J20", seat = "TXT_KEY_HAN_HOU_S20",
	  counties = { "TXT_KEY_HAN_HOU_J20_C00", "TXT_KEY_HAN_HOU_J20_C01", "TXT_KEY_HAN_HOU_J20_C02", "TXT_KEY_HAN_HOU_J20_C03", "TXT_KEY_HAN_HOU_J20_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J21", seat = "TXT_KEY_HAN_HOU_S21",
	  counties = { "TXT_KEY_HAN_HOU_J21_C00", "TXT_KEY_HAN_HOU_J21_C01", "TXT_KEY_HAN_HOU_J21_C02", "TXT_KEY_HAN_HOU_J21_C03", "TXT_KEY_HAN_HOU_J21_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J22", seat = "TXT_KEY_HAN_HOU_S22",
	  counties = { "TXT_KEY_HAN_HOU_J22_C00", "TXT_KEY_HAN_HOU_J22_C01", "TXT_KEY_HAN_HOU_J22_C02", "TXT_KEY_HAN_HOU_J22_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J23", seat = "TXT_KEY_HAN_HOU_S23",
	  counties = { "TXT_KEY_HAN_HOU_J23_C00", "TXT_KEY_HAN_HOU_J23_C01", "TXT_KEY_HAN_HOU_J23_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J24", seat = "TXT_KEY_HAN_HOU_S24",
	  counties = { "TXT_KEY_HAN_HOU_J24_C00", "TXT_KEY_HAN_HOU_J24_C01", "TXT_KEY_HAN_HOU_J24_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J25", seat = "TXT_KEY_HAN_HOU_S25",
	  counties = { "TXT_KEY_HAN_HOU_J25_C00", "TXT_KEY_HAN_HOU_J25_C01", "TXT_KEY_HAN_HOU_J25_C02", "TXT_KEY_HAN_HOU_J25_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J26", seat = "TXT_KEY_HAN_HOU_S26",
	  counties = { "TXT_KEY_HAN_HOU_J26_C00", "TXT_KEY_HAN_HOU_J26_C01", "TXT_KEY_HAN_HOU_J26_C02", "TXT_KEY_HAN_HOU_J26_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J27", seat = "TXT_KEY_HAN_HOU_S27",
	  counties = { "TXT_KEY_HAN_HOU_J27_C00", "TXT_KEY_HAN_HOU_J27_C01", "TXT_KEY_HAN_HOU_J27_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J28", seat = "TXT_KEY_HAN_HOU_S28",
	  counties = { "TXT_KEY_HAN_HOU_J28_C00", "TXT_KEY_HAN_HOU_J28_C01", "TXT_KEY_HAN_HOU_J28_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J29", seat = "TXT_KEY_HAN_HOU_S29",
	  counties = { "TXT_KEY_HAN_HOU_J29_C00", "TXT_KEY_HAN_HOU_J29_C01", "TXT_KEY_HAN_HOU_J29_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J30", seat = "TXT_KEY_HAN_HOU_S30",
	  counties = { "TXT_KEY_HAN_HOU_J30_C00", "TXT_KEY_HAN_HOU_J30_C01", "TXT_KEY_HAN_HOU_J30_C02", "TXT_KEY_HAN_HOU_J30_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J31", seat = "TXT_KEY_HAN_HOU_S31",
	  counties = { "TXT_KEY_HAN_HOU_J31_C00", "TXT_KEY_HAN_HOU_J31_C01", "TXT_KEY_HAN_HOU_J31_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J32", seat = "TXT_KEY_HAN_HOU_S32",
	  counties = { "TXT_KEY_HAN_HOU_J32_C00", "TXT_KEY_HAN_HOU_J32_C01", "TXT_KEY_HAN_HOU_J32_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J33", seat = "TXT_KEY_HAN_HOU_S33",
	  counties = { "TXT_KEY_HAN_HOU_J33_C00", "TXT_KEY_HAN_HOU_J33_C01", "TXT_KEY_HAN_HOU_J33_C02", "TXT_KEY_HAN_HOU_J33_C03", "TXT_KEY_HAN_HOU_J33_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J34", seat = "TXT_KEY_HAN_HOU_S34",
	  counties = { "TXT_KEY_HAN_HOU_J34_C00", "TXT_KEY_HAN_HOU_J34_C01", "TXT_KEY_HAN_HOU_J34_C02", "TXT_KEY_HAN_HOU_J34_C03", "TXT_KEY_HAN_HOU_J34_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J35", seat = "TXT_KEY_HAN_HOU_S35",
	  counties = { "TXT_KEY_HAN_HOU_J35_C00", "TXT_KEY_HAN_HOU_J35_C01", "TXT_KEY_HAN_HOU_J35_C02", "TXT_KEY_HAN_HOU_J35_C03", "TXT_KEY_HAN_HOU_J35_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J36", seat = "TXT_KEY_HAN_HOU_S36",
	  counties = { "TXT_KEY_HAN_HOU_J36_C00", "TXT_KEY_HAN_HOU_J36_C01", "TXT_KEY_HAN_HOU_J36_C02", "TXT_KEY_HAN_HOU_J36_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J37", seat = "TXT_KEY_HAN_HOU_S37",
	  counties = { "TXT_KEY_HAN_HOU_J37_C00", "TXT_KEY_HAN_HOU_J37_C01", "TXT_KEY_HAN_HOU_J37_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J38", seat = "TXT_KEY_HAN_HOU_S38",
	  counties = { "TXT_KEY_HAN_HOU_J38_C00", "TXT_KEY_HAN_HOU_J38_C01", "TXT_KEY_HAN_HOU_J38_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J39", seat = "TXT_KEY_HAN_HOU_S39",
	  counties = { "TXT_KEY_HAN_HOU_J39_C00", "TXT_KEY_HAN_HOU_J39_C01", "TXT_KEY_HAN_HOU_J39_C02", "TXT_KEY_HAN_HOU_J39_C03", "TXT_KEY_HAN_HOU_J39_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J40", seat = "TXT_KEY_HAN_HOU_S40",
	  counties = { "TXT_KEY_HAN_HOU_J40_C00", "TXT_KEY_HAN_HOU_J40_C01", "TXT_KEY_HAN_HOU_J40_C02", "TXT_KEY_HAN_HOU_J40_C03", "TXT_KEY_HAN_HOU_J40_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J41", seat = "TXT_KEY_HAN_HOU_S41",
	  counties = { "TXT_KEY_HAN_HOU_J41_C00", "TXT_KEY_HAN_HOU_J41_C01", "TXT_KEY_HAN_HOU_J41_C02", "TXT_KEY_HAN_HOU_J41_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J42", seat = "TXT_KEY_HAN_HOU_S42",
	  counties = { "TXT_KEY_HAN_HOU_J42_C00", "TXT_KEY_HAN_HOU_J42_C01", "TXT_KEY_HAN_HOU_J42_C02", "TXT_KEY_HAN_HOU_J42_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J43", seat = "TXT_KEY_HAN_HOU_S43",
	  counties = { "TXT_KEY_HAN_HOU_J43_C00", "TXT_KEY_HAN_HOU_J43_C01", "TXT_KEY_HAN_HOU_J43_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J44", seat = "TXT_KEY_HAN_HOU_S44",
	  counties = { "TXT_KEY_HAN_HOU_J44_C00", "TXT_KEY_HAN_HOU_J44_C01", "TXT_KEY_HAN_HOU_J44_C02", "TXT_KEY_HAN_HOU_J44_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J45", seat = "TXT_KEY_HAN_HOU_S45",
	  counties = { "TXT_KEY_HAN_HOU_J45_C00", "TXT_KEY_HAN_HOU_J45_C01", "TXT_KEY_HAN_HOU_J45_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J46", seat = "TXT_KEY_HAN_HOU_S46",
	  counties = { "TXT_KEY_HAN_HOU_J46_C00", "TXT_KEY_HAN_HOU_J46_C01", "TXT_KEY_HAN_HOU_J46_C02", "TXT_KEY_HAN_HOU_J46_C03", "TXT_KEY_HAN_HOU_J46_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J47", seat = "TXT_KEY_HAN_HOU_S47",
	  counties = { "TXT_KEY_HAN_HOU_J47_C00", "TXT_KEY_HAN_HOU_J47_C01", "TXT_KEY_HAN_HOU_J47_C02", "TXT_KEY_HAN_HOU_J47_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J48", seat = "TXT_KEY_HAN_HOU_S48",
	  counties = { "TXT_KEY_HAN_HOU_J48_C00", "TXT_KEY_HAN_HOU_J48_C01", "TXT_KEY_HAN_HOU_J48_C02", "TXT_KEY_HAN_HOU_J48_C03", "TXT_KEY_HAN_HOU_J48_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J49", seat = "TXT_KEY_HAN_HOU_S49",
	  counties = { "TXT_KEY_HAN_HOU_J49_C00", "TXT_KEY_HAN_HOU_J49_C01", "TXT_KEY_HAN_HOU_J49_C02", "TXT_KEY_HAN_HOU_J49_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J50", seat = "TXT_KEY_HAN_HOU_S50",
	  counties = { "TXT_KEY_HAN_HOU_J50_C00", "TXT_KEY_HAN_HOU_J50_C01", "TXT_KEY_HAN_HOU_J50_C02", "TXT_KEY_HAN_HOU_J50_C03", "TXT_KEY_HAN_HOU_J50_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J51", seat = "TXT_KEY_HAN_HOU_S51",
	  counties = { "TXT_KEY_HAN_HOU_J51_C00", "TXT_KEY_HAN_HOU_J51_C01", "TXT_KEY_HAN_HOU_J51_C02", "TXT_KEY_HAN_HOU_J51_C03", "TXT_KEY_HAN_HOU_J51_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J52", seat = "TXT_KEY_HAN_HOU_S52",
	  counties = { "TXT_KEY_HAN_HOU_J52_C00", "TXT_KEY_HAN_HOU_J52_C01", "TXT_KEY_HAN_HOU_J52_C02", "TXT_KEY_HAN_HOU_J52_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J53", seat = "TXT_KEY_HAN_HOU_S53",
	  counties = { "TXT_KEY_HAN_HOU_J53_C00", "TXT_KEY_HAN_HOU_J53_C01", "TXT_KEY_HAN_HOU_J53_C02", "TXT_KEY_HAN_HOU_J53_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J54", seat = "TXT_KEY_HAN_HOU_S54",
	  counties = { "TXT_KEY_HAN_HOU_J54_C00", "TXT_KEY_HAN_HOU_J54_C01", "TXT_KEY_HAN_HOU_J54_C02", "TXT_KEY_HAN_HOU_J54_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J55", seat = "TXT_KEY_HAN_HOU_S55",
	  counties = { "TXT_KEY_HAN_HOU_J55_C00", "TXT_KEY_HAN_HOU_J55_C01", "TXT_KEY_HAN_HOU_J55_C02", "TXT_KEY_HAN_HOU_J55_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J56", seat = "TXT_KEY_HAN_HOU_S56",
	  counties = { "TXT_KEY_HAN_HOU_J56_C00", "TXT_KEY_HAN_HOU_J56_C01", "TXT_KEY_HAN_HOU_J56_C02", "TXT_KEY_HAN_HOU_J56_C03", "TXT_KEY_HAN_HOU_J56_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J57", seat = "TXT_KEY_HAN_HOU_S57",
	  counties = { "TXT_KEY_HAN_HOU_J57_C00", "TXT_KEY_HAN_HOU_J57_C01", "TXT_KEY_HAN_HOU_J57_C02", "TXT_KEY_HAN_HOU_J57_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J58", seat = "TXT_KEY_HAN_HOU_S58",
	  counties = { "TXT_KEY_HAN_HOU_J58_C00", "TXT_KEY_HAN_HOU_J58_C01", "TXT_KEY_HAN_HOU_J58_C02", "TXT_KEY_HAN_HOU_J58_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J59", seat = "TXT_KEY_HAN_HOU_S59",
	  counties = { "TXT_KEY_HAN_HOU_J59_C00", "TXT_KEY_HAN_HOU_J59_C01", "TXT_KEY_HAN_HOU_J59_C02", "TXT_KEY_HAN_HOU_J59_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J60", seat = "TXT_KEY_HAN_HOU_S60",
	  counties = { "TXT_KEY_HAN_HOU_J60_C00", "TXT_KEY_HAN_HOU_J60_C01", "TXT_KEY_HAN_HOU_J60_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J61", seat = "TXT_KEY_HAN_HOU_S61",
	  counties = { "TXT_KEY_HAN_HOU_J61_C00", "TXT_KEY_HAN_HOU_J61_C01", "TXT_KEY_HAN_HOU_J61_C02", "TXT_KEY_HAN_HOU_J61_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J62", seat = "TXT_KEY_HAN_HOU_S62",
	  counties = { "TXT_KEY_HAN_HOU_J62_C00", "TXT_KEY_HAN_HOU_J62_C01", "TXT_KEY_HAN_HOU_J62_C02", "TXT_KEY_HAN_HOU_J62_C03", "TXT_KEY_HAN_HOU_J62_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J63", seat = "TXT_KEY_HAN_HOU_S63",
	  counties = { "TXT_KEY_HAN_HOU_J63_C00", "TXT_KEY_HAN_HOU_J63_C01", "TXT_KEY_HAN_HOU_J63_C02", "TXT_KEY_HAN_HOU_J63_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J64", seat = "TXT_KEY_HAN_HOU_S64",
	  counties = { "TXT_KEY_HAN_HOU_J64_C00", "TXT_KEY_HAN_HOU_J64_C01", "TXT_KEY_HAN_HOU_J64_C02", "TXT_KEY_HAN_HOU_J64_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J65", seat = "TXT_KEY_HAN_HOU_S65",
	  counties = { "TXT_KEY_HAN_HOU_J65_C00", "TXT_KEY_HAN_HOU_J65_C01", "TXT_KEY_HAN_HOU_J65_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J66", seat = "TXT_KEY_HAN_HOU_S66",
	  counties = { "TXT_KEY_HAN_HOU_J66_C00", "TXT_KEY_HAN_HOU_J66_C01", "TXT_KEY_HAN_HOU_J66_C02", "TXT_KEY_HAN_HOU_J66_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J67", seat = "TXT_KEY_HAN_HOU_S67",
	  counties = { "TXT_KEY_HAN_HOU_J67_C00", "TXT_KEY_HAN_HOU_J67_C01", "TXT_KEY_HAN_HOU_J67_C02", "TXT_KEY_HAN_HOU_J67_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J68", seat = "TXT_KEY_HAN_HOU_S68",
	  counties = { "TXT_KEY_HAN_HOU_J68_C00", "TXT_KEY_HAN_HOU_J68_C01", "TXT_KEY_HAN_HOU_J68_C02", "TXT_KEY_HAN_HOU_J68_C03", "TXT_KEY_HAN_HOU_J68_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J69", seat = "TXT_KEY_HAN_HOU_S69",
	  counties = { "TXT_KEY_HAN_HOU_J69_C00", "TXT_KEY_HAN_HOU_J69_C01", "TXT_KEY_HAN_HOU_J69_C02", "TXT_KEY_HAN_HOU_J69_C03", "TXT_KEY_HAN_HOU_J69_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J70", seat = "TXT_KEY_HAN_HOU_S70",
	  counties = { "TXT_KEY_HAN_HOU_J70_C00", "TXT_KEY_HAN_HOU_J70_C01", "TXT_KEY_HAN_HOU_J70_C02", "TXT_KEY_HAN_HOU_J70_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J71", seat = "TXT_KEY_HAN_HOU_S71",
	  counties = { "TXT_KEY_HAN_HOU_J71_C00", "TXT_KEY_HAN_HOU_J71_C01", "TXT_KEY_HAN_HOU_J71_C02", "TXT_KEY_HAN_HOU_J71_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J72", seat = "TXT_KEY_HAN_HOU_S72",
	  counties = { "TXT_KEY_HAN_HOU_J72_C00", "TXT_KEY_HAN_HOU_J72_C01", "TXT_KEY_HAN_HOU_J72_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J73", seat = "TXT_KEY_HAN_HOU_S73",
	  counties = { "TXT_KEY_HAN_HOU_J73_C00", "TXT_KEY_HAN_HOU_J73_C01", "TXT_KEY_HAN_HOU_J73_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J74", seat = "TXT_KEY_HAN_HOU_S74",
	  counties = { "TXT_KEY_HAN_HOU_J74_C00", "TXT_KEY_HAN_HOU_J74_C01", "TXT_KEY_HAN_HOU_J74_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J75", seat = "TXT_KEY_HAN_HOU_S75",
	  counties = { "TXT_KEY_HAN_HOU_J75_C00", "TXT_KEY_HAN_HOU_J75_C01", "TXT_KEY_HAN_HOU_J75_C02", "TXT_KEY_HAN_HOU_J75_C03", "TXT_KEY_HAN_HOU_J75_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J76", seat = "TXT_KEY_HAN_HOU_S76",
	  counties = { "TXT_KEY_HAN_HOU_J76_C00", "TXT_KEY_HAN_HOU_J76_C01", "TXT_KEY_HAN_HOU_J76_C02", "TXT_KEY_HAN_HOU_J76_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J77", seat = "TXT_KEY_HAN_HOU_S77",
	  counties = { "TXT_KEY_HAN_HOU_J77_C00", "TXT_KEY_HAN_HOU_J77_C01", "TXT_KEY_HAN_HOU_J77_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J78", seat = "TXT_KEY_HAN_HOU_S78",
	  counties = { "TXT_KEY_HAN_HOU_J78_C00", "TXT_KEY_HAN_HOU_J78_C01", "TXT_KEY_HAN_HOU_J78_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J79", seat = "TXT_KEY_HAN_HOU_S79",
	  counties = { "TXT_KEY_HAN_HOU_J79_C00", "TXT_KEY_HAN_HOU_J79_C01", "TXT_KEY_HAN_HOU_J79_C02", "TXT_KEY_HAN_HOU_J79_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J80", seat = "TXT_KEY_HAN_HOU_S80",
	  counties = { "TXT_KEY_HAN_HOU_J80_C00", "TXT_KEY_HAN_HOU_J80_C01", "TXT_KEY_HAN_HOU_J80_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J81", seat = "TXT_KEY_HAN_HOU_S81",
	  counties = { "TXT_KEY_HAN_HOU_J81_C00", "TXT_KEY_HAN_HOU_J81_C01", "TXT_KEY_HAN_HOU_J81_C02", "TXT_KEY_HAN_HOU_J81_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J82", seat = "TXT_KEY_HAN_HOU_S82",
	  counties = { "TXT_KEY_HAN_HOU_J82_C00", "TXT_KEY_HAN_HOU_J82_C01", "TXT_KEY_HAN_HOU_J82_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J83", seat = "TXT_KEY_HAN_HOU_S83",
	  counties = { "TXT_KEY_HAN_HOU_J83_C00", "TXT_KEY_HAN_HOU_J83_C01", "TXT_KEY_HAN_HOU_J83_C02", "TXT_KEY_HAN_HOU_J83_C03", "TXT_KEY_HAN_HOU_J83_C04", "TXT_KEY_HAN_HOU_J83_C05" } },
	{ jun = "TXT_KEY_HAN_HOU_J84", seat = "TXT_KEY_HAN_HOU_S84",
	  counties = { "TXT_KEY_HAN_HOU_J84_C00", "TXT_KEY_HAN_HOU_J84_C01", "TXT_KEY_HAN_HOU_J84_C02", "TXT_KEY_HAN_HOU_J84_C03", "TXT_KEY_HAN_HOU_J84_C04", "TXT_KEY_HAN_HOU_J84_C05" } },
	{ jun = "TXT_KEY_HAN_HOU_J85", seat = "TXT_KEY_HAN_HOU_S85",
	  counties = { "TXT_KEY_HAN_HOU_J85_C00", "TXT_KEY_HAN_HOU_J85_C01", "TXT_KEY_HAN_HOU_J85_C02", "TXT_KEY_HAN_HOU_J85_C03", "TXT_KEY_HAN_HOU_J85_C04", "TXT_KEY_HAN_HOU_J85_C05" } },
	{ jun = "TXT_KEY_HAN_HOU_J86", seat = "TXT_KEY_HAN_HOU_S86",
	  counties = { "TXT_KEY_HAN_HOU_J86_C00", "TXT_KEY_HAN_HOU_J86_C01", "TXT_KEY_HAN_HOU_J86_C02", "TXT_KEY_HAN_HOU_J86_C03", "TXT_KEY_HAN_HOU_J86_C04", "TXT_KEY_HAN_HOU_J86_C05" } },
	{ jun = "TXT_KEY_HAN_HOU_J87", seat = "TXT_KEY_HAN_HOU_S87",
	  counties = { "TXT_KEY_HAN_HOU_J87_C00", "TXT_KEY_HAN_HOU_J87_C01", "TXT_KEY_HAN_HOU_J87_C02", "TXT_KEY_HAN_HOU_J87_C03", "TXT_KEY_HAN_HOU_J87_C04", "TXT_KEY_HAN_HOU_J87_C05" } },
	{ jun = "TXT_KEY_HAN_HOU_J88", seat = "TXT_KEY_HAN_HOU_S88",
	  counties = { "TXT_KEY_HAN_HOU_J88_C00", "TXT_KEY_HAN_HOU_J88_C01", "TXT_KEY_HAN_HOU_J88_C02", "TXT_KEY_HAN_HOU_J88_C03", "TXT_KEY_HAN_HOU_J88_C04", "TXT_KEY_HAN_HOU_J88_C05" } },
	{ jun = "TXT_KEY_HAN_HOU_J89", seat = "TXT_KEY_HAN_HOU_S89",
	  counties = { "TXT_KEY_HAN_HOU_J89_C00", "TXT_KEY_HAN_HOU_J89_C01", "TXT_KEY_HAN_HOU_J89_C02", "TXT_KEY_HAN_HOU_J89_C03", "TXT_KEY_HAN_HOU_J89_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J90", seat = "TXT_KEY_HAN_HOU_S90",
	  counties = { "TXT_KEY_HAN_HOU_J90_C00", "TXT_KEY_HAN_HOU_J90_C01", "TXT_KEY_HAN_HOU_J90_C02", "TXT_KEY_HAN_HOU_J90_C03", "TXT_KEY_HAN_HOU_J90_C04", "TXT_KEY_HAN_HOU_J90_C05" } },
	{ jun = "TXT_KEY_HAN_HOU_J91", seat = "TXT_KEY_HAN_HOU_S91",
	  counties = { "TXT_KEY_HAN_HOU_J91_C00", "TXT_KEY_HAN_HOU_J91_C01", "TXT_KEY_HAN_HOU_J91_C02", "TXT_KEY_HAN_HOU_J91_C03", "TXT_KEY_HAN_HOU_J91_C04", "TXT_KEY_HAN_HOU_J91_C05", "TXT_KEY_HAN_HOU_J91_C06" } },
	{ jun = "TXT_KEY_HAN_HOU_J92", seat = "TXT_KEY_HAN_HOU_S92",
	  counties = { "TXT_KEY_HAN_HOU_J92_C00", "TXT_KEY_HAN_HOU_J92_C01", "TXT_KEY_HAN_HOU_J92_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J93", seat = "TXT_KEY_HAN_HOU_S93",
	  counties = { "TXT_KEY_HAN_HOU_J93_C00", "TXT_KEY_HAN_HOU_J93_C01", "TXT_KEY_HAN_HOU_J93_C02", "TXT_KEY_HAN_HOU_J93_C03", "TXT_KEY_HAN_HOU_J93_C04", "TXT_KEY_HAN_HOU_J93_C05" } },
	{ jun = "TXT_KEY_HAN_HOU_J94", seat = "TXT_KEY_HAN_HOU_S94",
	  counties = { "TXT_KEY_HAN_HOU_J94_C00", "TXT_KEY_HAN_HOU_J94_C01", "TXT_KEY_HAN_HOU_J94_C02", "TXT_KEY_HAN_HOU_J94_C03", "TXT_KEY_HAN_HOU_J94_C04", "TXT_KEY_HAN_HOU_J94_C05", "TXT_KEY_HAN_HOU_J94_C06" } },
	{ jun = "TXT_KEY_HAN_HOU_J95", seat = "TXT_KEY_HAN_HOU_S95",
	  counties = { "TXT_KEY_HAN_HOU_J95_C00", "TXT_KEY_HAN_HOU_J95_C01", "TXT_KEY_HAN_HOU_J95_C02", "TXT_KEY_HAN_HOU_J95_C03", "TXT_KEY_HAN_HOU_J95_C04", "TXT_KEY_HAN_HOU_J95_C05", "TXT_KEY_HAN_HOU_J95_C06" } },
	{ jun = "TXT_KEY_HAN_HOU_J96", seat = "TXT_KEY_HAN_HOU_S96",
	  counties = { "TXT_KEY_HAN_HOU_J96_C00", "TXT_KEY_HAN_HOU_J96_C01", "TXT_KEY_HAN_HOU_J96_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J97", seat = "TXT_KEY_HAN_HOU_S97",
	  counties = { "TXT_KEY_HAN_HOU_J97_C00", "TXT_KEY_HAN_HOU_J97_C01", "TXT_KEY_HAN_HOU_J97_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J98", seat = "TXT_KEY_HAN_HOU_S98",
	  counties = { "TXT_KEY_HAN_HOU_J98_C00", "TXT_KEY_HAN_HOU_J98_C01", "TXT_KEY_HAN_HOU_J98_C02", "TXT_KEY_HAN_HOU_J98_C03", "TXT_KEY_HAN_HOU_J98_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J99", seat = "TXT_KEY_HAN_HOU_S99",
	  counties = { "TXT_KEY_HAN_HOU_J99_C00", "TXT_KEY_HAN_HOU_J99_C01", "TXT_KEY_HAN_HOU_J99_C02", "TXT_KEY_HAN_HOU_J99_C03" } },
	{ jun = "TXT_KEY_HAN_HOU_J100", seat = "TXT_KEY_HAN_HOU_S100",
	  counties = { "TXT_KEY_HAN_HOU_J100_C00", "TXT_KEY_HAN_HOU_J100_C01", "TXT_KEY_HAN_HOU_J100_C02", "TXT_KEY_HAN_HOU_J100_C03", "TXT_KEY_HAN_HOU_J100_C04" } },
	{ jun = "TXT_KEY_HAN_HOU_J101", seat = "TXT_KEY_HAN_HOU_S101",
	  counties = { "TXT_KEY_HAN_HOU_J101_C00", "TXT_KEY_HAN_HOU_J101_C01", "TXT_KEY_HAN_HOU_J101_C02" } },
	{ jun = "TXT_KEY_HAN_HOU_J102", seat = "TXT_KEY_HAN_HOU_S102",
	  counties = { "TXT_KEY_HAN_HOU_J102_C00", "TXT_KEY_HAN_HOU_J102_C01", "TXT_KEY_HAN_HOU_J102_C02", "TXT_KEY_HAN_HOU_J102_C03", "TXT_KEY_HAN_HOU_J102_C04" } }
}

-- 运行时索引（首次使用时构建）
local SEAT_OF, COUNTY_OF

local function Build()
	if SEAT_OF then return end
	SEAT_OF, COUNTY_OF = {}, {}
	for _, j in ipairs(JUN) do
		local seatName = Locale.ConvertTextKey(j.seat)
		SEAT_OF[seatName] = j
		for _, key in ipairs(j.counties) do
			local nm = Locale.ConvertTextKey(key)
			if nm ~= seatName then COUNTY_OF[nm] = j end
		end
	end
end

HanHou = {}

function HanHou.GetMax() return HOU_MAX end
function HanHou.JinjunUnit() return JINJUN_UNIT end
function HanHou.JinjunCityKey() return JINJUN_CITY_KEY end
function HanHou.JinjunTitles() return JINJUN_TITLES end
function HanHou.MilReq() return MIL_REQ end
function HanHou.JunList() Build() return JUN end

local function CityName(city)
	return Locale.GetCityName(city:GetOwner(), city:GetID())
end

function HanHou.IsSeat(city)
	Build()
	return SEAT_OF[CityName(city)] ~= nil
end

function HanHou.JunOf(city)
	Build()
	local nm = CityName(city)
	return SEAT_OF[nm] or COUNTY_OF[nm]
end

function HanHou.CityFree(city, usedCities)
	if usedCities and usedCities[city:GetID()] then return false, "TAKEN" end
	if HanHou.IsSeat(city) then return false, "SEAT" end
	return true, "OK"
end

function HanHou.CityTitle(city)
	return Locale.ConvertTextKey("TXT_KEY_HAN_HOU_TITLE_FMT", CityName(city))
end

--==================== 存档 ====================
local function GetPD(p)
	local s = p:GetScriptData() or ""
	local seg = s:match("HANHOU=([^;]*)")
	if not seg then return {} end
	local t = {}
	for part in seg:gmatch("([^|]+)") do
		local slot, title, cty, jun, px, py, st =
			part:match("(%d+),([^,]*),([^,]*),([^,]*),(%-?%d+),(%-?%d+),([%w_]*)")
		if slot then
			t[tonumber(slot)] = {
				title = title, countyKey = cty, junKey = jun,
				plotX = tonumber(px) or -1, plotY = tonumber(py) or -1,
				state = (st ~= "" and st) or "NORMAL",
			}
		end
	end
	return t
end

local function SetPD(p, t)
	local parts = {}
	for slot = 1, HOU_MAX do
		local r = t[slot]
		if r then
			parts[#parts + 1] = string.format("%d,%s,%s,%s,%d,%d,%s",
				slot, r.title or "", r.countyKey or "", r.junKey or "",
				r.plotX or -1, r.plotY or -1, r.state or "NORMAL")
		end
	end
	local old = p:GetScriptData() or ""
	local new = old:gsub("HANHOU=[^;]*;?", "")
	if new ~= "" and not new:match(";$") then new = new .. ";" end
	p:SetScriptData(new .. "HANHOU=" .. table.concat(parts, "|") .. ";")
end

function HanHou.Player() return Players[Game.GetActivePlayer()] end
function HanHou.Slots() return GetPD(HanHou.Player()) end

function HanHou.UsedCount()
	local n = 0
	for _ in pairs(HanHou.Slots()) do n = n + 1 end
	return n
end

local function UnitMerit(u)
	local d = {}
	for k, v in (u:GetScriptData() or ""):gmatch("([%w_]+)=(%-?%d+)") do d[k] = tonumber(v) end
	d.MIL = d.MIL or 0
	d.WU = d.WU or 0
	return d
end


--==================== 界面演示（地块系统未接入前的占位） ====================
function HanHou.DemoPicks(slot)
	local out = {}
	local groups = { JUN[1], JUN[2] }
	local n = 1
	for _, j in ipairs(groups) do
		local seatName = Locale.ConvertTextKey(j.seat)
		local nCounty = 0
		for _, key in ipairs(j.counties) do
			local nm = Locale.ConvertTextKey(key)
			if nm ~= seatName then
				nCounty = nCounty + 1
				if nCounty <= 2 then
					out[#out + 1] = {
						name = nm, terrain = (nCounty == 1) and "草原" or "平原",
						yield = (nCounty == 1) and "2/1" or "1/1",
						ok = true, title = Locale.ConvertTextKey("TXT_KEY_HAN_HOU_TITLE_FMT", nm),
					}
				end
			end
		end
		-- 郡治：不可封
		table.insert(out, n, {
			name = seatName, terrain = "城址", yield = "—", ok = false, title = "",
		})
		n = n + 4
	end
	local res = {}
	for i = 1, 6 do res[i] = out[i] end
	return res
end

function HanHou.CanEnfeoff(unit, slot)
	if not unit then return false, "NOUNIT" end
	local slots = HanHou.Slots()
	if slots[slot] then return false, "OCCUPIED" end
	if HanHou.UsedCount() >= HOU_MAX then return false, "FULL" end
	local d = UnitMerit(unit)
	if slot == 1 then
		if unit:GetUnitType() ~= GameInfoTypes[JINJUN_UNIT] then return false, "NOTJINJUN" end
		if d.MIL < MIL_REQ then return false, "LOWRANK" end
		return true, "OK"
	end
	if d.MIL < MIL_REQ and d.WU < MIL_REQ then return false, "LOWRANK" end
	return true, "OK"
end

function HanHou.Enfeoff(unit, slot, titleKey, city)
	local ok, why = HanHou.CanEnfeoff(unit, slot)
	if not ok then return false, why end
	local t = GetPD(HanHou.Player())
	t[slot] = { title = titleKey, cityID = city and city:GetID() or -1 }
	SetPD(HanHou.Player(), t)
	return true, "OK"
end
