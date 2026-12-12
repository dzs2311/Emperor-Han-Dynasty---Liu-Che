--[[ ==========================================================================
  HanHou.lua — 侯位 / 册封数据层
  数据：XML/Text/Han_Division.xml（103 郡 / 治所 / 可封县名，行政区划通用数据）
  · 本文件只有 ASCII 键名，中文全部在文本 XML 里
  · 郡治不可封；表内县名可封；表外城市按可封处理
  · 7 个侯位，第 1 位为「期门禁军」专属（固定长安，长平侯 / 冠军侯 二选一）
========================================================================== ]]

include("HanChronicleData")

local HOU_MAX = 7
local JINJUN_UNIT = "UNIT_HAN_ELITE_RIDER"
local JINJUN_CITY_KEY = "TXT_KEY_HAN_HOU_S00"
local JINJUN_TITLES = { "TXT_KEY_HAN_HOU_CHANGPING", "TXT_KEY_HAN_HOU_CHAMPION" }
-- 禁军侯位是「新建县」，不占郡县表：长平县 / 冠军县
local JINJUN_COUNTIES = { "TXT_KEY_HAN_HOU_CHANGPING_COUNTY",
                          "TXT_KEY_HAN_HOU_CHAMPION_COUNTY" }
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
function HanHou.GetUnlockedMax() return HanChronicleData.GetTotalHouCap() end
function HanHou.IsSlotUnlocked(slot)
	if slot == 1 then return true end   -- 期门特例
	return slot >= 2 and slot - 1 <= HanChronicleData.GetNormalHouCount()
end
function HanHou.JinjunUnit() return JINJUN_UNIT end
function HanHou.JinjunCityKey() return JINJUN_CITY_KEY end
function HanHou.JinjunTitles() return JINJUN_TITLES end
function HanHou.MilReq() return MIL_REQ end
function HanHou.JunList() Build() return JUN end

local function CityName(city)
	local nm = city:GetName()
	if nm and nm:sub(1, 8) == "TXT_KEY_" then
		nm = Locale.ConvertTextKey(nm)
	end
	return nm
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
-- 格式：HANHOU=slot,countyKey,junKey,plotX,plotY,founder,founderType,state,lostTurn|...
-- 不存城市名、不存城市 ID：改城名、地块在两城之间划转都不影响侯国（设计文档 §3.2）
local function GetPD(p)
	local seg = (p:GetScriptData() or ""):match("HANHOU=([^;]*)")
	local t = {}
	if not seg then return t end
	for part in seg:gmatch("([^|]+)") do
		local slot, cty, jun, px, py, found, ftype, st, lost = part:match(
			"(%d+),([^,]*),([^,]*),(%-?%d+),(%-?%d+),(%-?%d+),(%-?%d+),([%w_]*),(%-?%d+)")
		if slot then
			t[tonumber(slot)] = {
				countyKey = (cty ~= "" and cty) or nil,
				junKey    = (jun ~= "" and jun) or nil,
				plotX   = tonumber(px) or -1,
				plotY   = tonumber(py) or -1,
				founder = tonumber(found) or -1,
				founderType = tonumber(ftype) or -1,
				state   = (st ~= "" and st) or "NORMAL",
				lostTurn = tonumber(lost) or 0,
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
			parts[#parts + 1] = string.format("%d,%s,%s,%d,%d,%d,%d,%s,%d",
				slot, r.countyKey or "", r.junKey or "",
				r.plotX or -1, r.plotY or -1, r.founder or -1,
				r.founderType or -1,
				r.state or "NORMAL", r.lostTurn or 0)
		end
	end
	local old = p:GetScriptData() or ""
	local new = old:gsub("HANHOU=[^;]*;?", "")
	if new ~= "" and not new:match(";$") then new = new .. ";" end
	p:SetScriptData(new .. "HANHOU=" .. table.concat(parts, "|") .. ";")
end

function HanHou.Player() return Players[Game.GetActivePlayer()] end
function HanHou.Slots() return GetPD(HanHou.Player()) end

-- LOST 记录视为「无效」：不占名额、不阻挡该单位转封
function HanHou.IsActive(r)
	return r ~= nil and (r.state or "NORMAL") ~= "LOST"
end

function HanHou.UsedCount()
	-- 失地（LOST）也占名额；必须褫夺才释放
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

--==================== 侯国改良 ====================
local LAST_TOTAL  = 0      -- 上次 Candidates 找到的候选总数
local HOUGUO_ID   = GameInfoTypes.IMPROVEMENT_HAN_HOUGUO
local REPAIR_COST = 50     -- 界面修复费用（设计文档 §8）
local STRIP_TURNS = 20     -- 失地满 20 回合可褫夺（设计文档 §4.1）
local RING        = 3      -- 郡治 3 环内（设计文档 §2.2）
local LIEHOU_LV   = 12     -- 第 12 阶「列侯」：只能靠册封获得（PROMOTION_HAN_MIL_12）

HanHou.HouguoID  = function() return HOUGUO_ID end
HanHou.RepairCost = function() return REPAIR_COST end
HanHou.StripTurns = function() return STRIP_TURNS end

-- 平铺候选：把各郡的地块合并后按「距治所」从近到远排序
--   UI 用滚动列表展示，不再受「每组最多 N 个」限制
function HanHou.CandidatesFlat(slot, maxN)
	local groups = HanHou.Candidates(slot, 12, 99)
	local flat = {}
	for _, g in ipairs(groups) do
		for _, it in ipairs(g.items) do
			it.junName = g.junName
			it.junKey = g.junKey
			flat[#flat + 1] = it
		end
	end
	table.sort(flat, function(a, b)
		local da, db = a.dist or 99, b.dist or 99
		if da ~= db then return da < db end
		return (a.countyName or "") < (b.countyName or "")
	end)
	if maxN then
		local out = {}
		for k = 1, math.min(maxN, #flat) do out[k] = flat[k] end
		return out
	end
	return flat
end

-- 把某个侯位的开国单位补到「列侯」阶（幂等）
--   返回 true 表示这次真的改了
local function EnsureLiehou(p, r)
	if not r or (r.founder or -1) < 0 then return false end
	local u = p:GetUnitByID(r.founder)
	if not u then return false end
	-- 单位 ID 可能被复用：类型对不上就不动
	if (r.founderType or -1) > 0 and u:GetUnitType() ~= r.founderType then
		return false
	end
	local d = UnitMerit(u)
	if (d.MIL or 0) >= LIEHOU_LV then return false end

	d.MIL = LIEHOU_LV
	local keys = {}
	for k in pairs(d) do keys[#keys + 1] = k end
	table.sort(keys)
	local out = {}
	for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. tostring(d[k]) end
	u:SetScriptData(table.concat(out, ";") .. ";")

	-- 爵位链 1..12 全部授上，单位面板才会显示完整
	for i = 1, LIEHOU_LV do
		local pid = GameInfoTypes["PROMOTION_HAN_MIL_" .. i]
		if pid then u:SetHasPromotion(pid, true) end
	end
	-- 封侯是爵位体系的顶点：补一记奇观完成音，与「只升一级爵位」区分开
	pcall(function() Events.AudioPlay2DSound("AS2D_INTERFACE_WONDER_COMPLETED") end)
	print("[Han] liehou granted  unit=" .. tostring(r.founder)
		.. " slot founderType=" .. tostring(r.founderType))
	return true
end

-- 封号：禁军专属位用固定封号，其余 = 县名 + 侯
function HanHou.TitleOf(rec, slot)
	if not rec then return "" end
	if slot == 1 then
		-- 由存档里的「新建县键」反推封号：长平县 → 长平侯
		local ck = rec.countyKey
		if ck == JINJUN_COUNTIES[2] then
			return Locale.ConvertTextKey(JINJUN_TITLES[2])
		end
		return Locale.ConvertTextKey(JINJUN_TITLES[1])
	end
	if not rec.countyKey then return "" end
	return Locale.ConvertTextKey("TXT_KEY_HAN_HOU_TITLE_FMT",
		Locale.ConvertTextKey(rec.countyKey))
end

function HanHou.JunNameOf(rec)
	if not rec or not rec.junKey then return "" end
	return Locale.ConvertTextKey(rec.junKey)
end

function HanHou.CountyNameOf(rec)
	if not rec or not rec.countyKey then return "" end
	return Locale.ConvertTextKey(rec.countyKey)
end

-- 侯国改良的基础产出（读 DB，不写死）；返回带图标标记的字符串
local YIELD_ICON = {
	YIELD_FOOD = "[ICON_FOOD]", YIELD_PRODUCTION = "[ICON_PRODUCTION]",
	YIELD_GOLD = "[ICON_GOLD]", YIELD_CULTURE = "[ICON_CULTURE]",
	YIELD_SCIENCE = "[ICON_RESEARCH]", YIELD_FAITH = "[ICON_PEACE]",
}
function HanHou.HouguoYieldsText()
	local out = {}
	for row in GameInfo.Improvement_Yields() do
		if row.ImprovementType == "IMPROVEMENT_HAN_HOUGUO" and row.Yield > 0 then
			local ic = YIELD_ICON[row.YieldType] or ("[" .. tostring(row.YieldType) .. "]")
			out[#out + 1] = ic .. row.Yield
		end
	end
	return table.concat(out, " ")
end

-- 地块自身产出（粮/锤/金/文/科/信）
-- 合计产出：该地块当前的真实总产出（已含侯国改良与全部加成）
function HanHou.HouguoTotalText(plot)
	if not plot then return "" end
	local out = {}
	local ok = pcall(function()
		for _, o in ipairs(YIELD_ORDER) do
			local n = plot:GetYield(YieldTypes[o[1]]) or 0
			if n > 0 then out[#out + 1] = o[2] .. n end
		end
	end)
	if not ok then return "" end
	return table.concat(out, " ")
end



-- 侯国改良在该地块带来的总增量（基础 + 临路 + 资源），返回 {YIELD_X = n}
local function HouguoContribution(plot)
	local c = {}
	if not plot then return c end
	pcall(function()
		for row in GameInfo.Improvement_Yields() do
			if row.ImprovementType == "IMPROVEMENT_HAN_HOUGUO" then
				c[row.YieldType] = (c[row.YieldType] or 0) + (row.Yield or 0)
			end
		end
		if plot:GetRouteType() ~= -1 then
			for row in GameInfo.Improvement_RouteYieldChanges() do
				if row.ImprovementType == "IMPROVEMENT_HAN_HOUGUO" then
					c[row.YieldType] = (c[row.YieldType] or 0) + (row.Yield or 0)
				end
			end
		end
		if plot:GetResourceType() ~= -1 then
			for row in GameInfo.Improvement_ResourceType_Yields() do
				if row.ImprovementType == "IMPROVEMENT_HAN_HOUGUO" then
					c[row.YieldType] = (c[row.YieldType] or 0) + (row.Yield or 0)
				end
			end
		end
	end)
	return c
end

local YIELD_ORDER = {
	{ "YIELD_FOOD", "[ICON_FOOD]" },
	{ "YIELD_PRODUCTION", "[ICON_PRODUCTION]" },
	{ "YIELD_GOLD", "[ICON_GOLD]" },
	{ "YIELD_CULTURE", "[ICON_CULTURE]" },
	{ "YIELD_SCIENCE", "[ICON_RESEARCH]" },
	{ "YIELD_FAITH", "[ICON_PEACE]" },
}

-- 地块基础产出（扣掉侯国带来的增量）—— 与「侯国」行相加等于「合计」
function HanHou.PlotYieldText(plot)
	if not plot then return "" end
	local out = {}
	local ok = pcall(function()
		local extra = HouguoContribution(plot)
		for _, o in ipairs(YIELD_ORDER) do
			local n = (plot:GetYield(YieldTypes[o[1]]) or 0) - (extra[o[1]] or 0)
			if n > 0 then out[#out + 1] = o[2] .. n end
		end
	end)
	if not ok then return "" end
	return table.concat(out, " ")
end



-- 侯国在该地块上的加成（临路 / 含资源），全部读 DB，查不到就返回空
function HanHou.HouguoBonusText(plot)
	if not plot then return "" end
	local out = {}
	pcall(function()
		local hasRoute = plot:GetRouteType() ~= -1
		local hasRes   = plot:GetResourceType() ~= -1
		if hasRoute then
			for row in GameInfo.Improvement_RouteYieldChanges() do
				if row.ImprovementType == "IMPROVEMENT_HAN_HOUGUO" and row.Yield > 0 then
					out[#out + 1] = (YIELD_ICON[row.YieldType] or "") .. "+" .. row.Yield
				end
			end
		end
		if hasRes then
			for row in GameInfo.Improvement_ResourceType_Yields() do
				if row.ImprovementType == "IMPROVEMENT_HAN_HOUGUO" and row.Yield > 0 then
					out[#out + 1] = (YIELD_ICON[row.YieldType] or "") .. "+" .. row.Yield
				end
			end
		end
	end)
	return table.concat(out, " ")
end

-- 开国单位类型名（找不到返回空）
-- 剥掉 [COLOR...] / [ENDCOLOR] / [ICON_...] 标记（单位描述里可能带）
local function StripMarkup(s)
	if not s then return "" end
	s = s:gsub("%[COLOR[^%]]*%]", ""):gsub("%[ENDCOLOR%]", "")
	s = s:gsub("%[ICON_[%w_]+%]", "")
	return s
end

function HanHou.FounderNameOf(rec)
	if not rec or (rec.founderType or -1) <= 0 then return "" end
	local ok, nm = pcall(function()
		local info = GameInfo.Units[rec.founderType]
		if info and info.Description then
			return Locale.ConvertTextKey(info.Description)
		end
		return ""
	end)
	if ok then return StripMarkup(nm) end
	return ""
end

function HanHou.PlotOf(rec)
	if not rec or (rec.plotX or -1) < 0 then return nil end
	return Map.GetPlot(rec.plotX, rec.plotY)
end

local function TerrainName(plot)
	local tid = plot:GetTerrainType()
	if tid and tid >= 0 then
		local info = GameInfo.Terrains[tid]
		if info then return Locale.ConvertTextKey(info.Description) end
	end
	return ""
end

local function YieldText(plot)
	local f = plot:GetYield(YieldTypes.YIELD_FOOD)
	local h = plot:GetYield(YieldTypes.YIELD_PRODUCTION)
	-- 带专属图标：粮 / 锤
	return string.format("[ICON_FOOD]%d [ICON_PRODUCTION]%d", f, h)
end

--==================== 候选地块 ====================
-- 返回分组：{ {junKey, junName, items={ {plot,x,y,countyKey,countyName,title,
--                                        terrain,yield,dist}, ... }}, ... }
-- 规则（设计文档 §2.2 / §2.3）：
--   属玩家领土 · 距郡治 3 环内 · 非城址 · 无其它改良 · 未被其它侯国占用
--   县名从该郡未使用者里按顺序分配，同郡禁重复
function HanHou.Candidates(slot, maxGroup, maxPerGroup)
	maxGroup   = maxGroup   or 2
	maxPerGroup = maxPerGroup or 3
	Build()
	local p = HanHou.Player()
	if not p then return {} end
	local saved = GetPD(p)

	-- 已用县名 / 已占坐标
	local usedCounty, usedPlot = {}, {}
	for _, r in pairs(saved) do
		if r.countyKey then usedCounty[r.countyKey] = true end
		if (r.plotX or -1) >= 0 then
			usedPlot[r.plotX * 10000 + r.plotY] = true
		end
	end

	-- 侯国不能相邻：先把已封侯国及其相邻格标记为不可用
	local nearHouguo = {}
	local houguoPlots = {}
	for _, r in pairs(saved) do
		if (r.plotX or -1) >= 0 then
			houguoPlots[#houguoPlots + 1] = r
		end
	end
	local function AdjacentToHouguo(plot)
		for _, r in ipairs(houguoPlots) do
			if Map.PlotDistance(plot:GetX(), plot:GetY(),
				r.plotX, r.plotY) <= 1 then
				return true
			end
		end
		return false
	end

	-- 自己领土内、非城址、无改良、未被占、且不与已有侯国相邻的地块
	local freePlots = {}
	for i = 0, Map.GetNumPlots() - 1 do
		local plot = Map.GetPlotByIndex(i)
		if plot and plot:GetOwner() == p:GetID()
			and not plot:IsCity()
			-- 海洋与山脉不能封侯（侯国是陆地改良）
			and not plot:IsWater()
			and not plot:IsMountain()
			and plot:GetImprovementType() == -1
			and not usedPlot[plot:GetX() * 10000 + plot:GetY()] then
			if not AdjacentToHouguo(plot) then
				freePlots[#freePlots + 1] = plot
			end
		end
	end
	if #freePlots == 0 then return {} end

	-- 自己拥有的「治所城市」→ 郡
	-- 禁军位封地不再固定长安：everywhere 可选，故 onlySeatName 恒为 nil
	local onlySeatName = nil

	local seats = {}
	for city in p:Cities() do
		local nm = CityName(city)
		-- 禁军位也全国可选（封地不再固定长安），onlySeatName 保持 nil
		if SEAT_OF[nm] and (not onlySeatName or nm == onlySeatName) then
			seats[#seats + 1] = { jun = SEAT_OF[nm], city = city,
				x = city:GetX(), y = city:GetY() }
		end
	end
	table.sort(seats, function(a, b) return a.jun.jun < b.jun.jun end)

	local groups, nGroup, claimed = {}, 0, {}
	local total = 0
	for _, s in ipairs(seats) do
		if nGroup >= maxGroup then break end
		-- 该郡未用县名（counties[1] 是治所 C00，跳过）
		-- 禁军位例外：用「新建县」（长平县/冠军县），不占郡县表，也不受已用限制
		local pool = {}
		if slot == 1 then
			pool = { JINJUN_COUNTIES[1], JINJUN_COUNTIES[2] }
		else
			for k = 2, #s.jun.counties do
				local key = s.jun.counties[k]
				if not usedCounty[key] then pool[#pool + 1] = key end
			end
		end
		if #pool > 0 then
			local hits = {}
			for _, plot in ipairs(freePlots) do
				if not claimed[plot:GetPlotIndex()] then
					local d = Map.PlotDistance(s.x, s.y, plot:GetX(), plot:GetY())
					if d <= RING then hits[#hits + 1] = { plot = plot, d = d } end
				end
			end
			table.sort(hits, function(a, b) return a.d < b.d end)

			local items = {}
			for k, h in ipairs(hits) do
				if #items >= maxPerGroup then break end
				local ck = pool[k]
				-- 禁军位：县名与地块无关（新建县由封号决定），取第一项占位
				if slot == 1 then ck = JINJUN_COUNTIES[1] end
				if not ck then break end
				claimed[h.plot:GetPlotIndex()] = true
				total = total + 1
				items[#items + 1] = {
					plot = h.plot, x = h.plot:GetX(), y = h.plot:GetY(),
					junKey = s.jun.jun,
					junName = Locale.ConvertTextKey(s.jun.jun),
					seatKey = s.jun.seat,
					seatName = Locale.ConvertTextKey(s.jun.seat),
					countyKey = ck,
					countyName = Locale.ConvertTextKey(ck),
					title = Locale.ConvertTextKey("TXT_KEY_HAN_HOU_TITLE_FMT",
						Locale.ConvertTextKey(ck)),
					terrain = TerrainName(h.plot),
					yield = YieldText(h.plot),
					dist = h.d,
				}
			end
			if #items > 0 then
				nGroup = nGroup + 1
				groups[#groups + 1] = {
					junKey = s.jun.jun,
					junName = Locale.ConvertTextKey(s.jun.jun),
					seatKey = s.jun.seat,
					seatName = Locale.ConvertTextKey(s.jun.seat),
					items = items,
				}
			end
		end
	end
	LAST_TOTAL = total
	return groups
end

function HanHou.CandidateTotal() return LAST_TOTAL or 0 end

--==================== 操作 ====================
function HanHou.CanEnfeoff(unit, slot)
	if not unit then return false, "NOUNIT" end
	local slots = HanHou.Slots()
	-- 该席位有任何记录（含失地）都不能再封，必须先褫夺
	if slots[slot] then return false, "OCCUPIED" end
	-- 同一单位不能持两个侯位（含失地记录），转封也要先褫夺
	local uid = unit:GetID()
	for _, rr in pairs(slots) do
		if (rr.founder or -1) == uid then return false, "ALREADY" end
	end
	if not HanHou.IsSlotUnlocked(slot) then return false, "CHRONICLE" end
	if HanHou.UsedCount() >= HanHou.GetUnlockedMax() then return false, "FULL" end
	local d = UnitMerit(unit)
	if slot == 1 then
		if unit:GetUnitType() ~= GameInfoTypes[JINJUN_UNIT] then return false, "NOTJINJUN" end
		if d.MIL < MIL_REQ then return false, "LOWRANK" end
		return true, "OK"
	end
	if unit:GetUnitType() == GameInfoTypes[JINJUN_UNIT] then
		return false, "JINJUNONLY"   -- 期门禁军只能受封禁军专属侯位
	end
	if d.MIL < MIL_REQ and d.WU < MIL_REQ then return false, "LOWRANK" end
	return true, "OK"
end

-- 落地：铺改良 + 写档（县名与郡名在册封瞬间写入，之后永不重算）
function HanHou.Enfeoff(unit, slot, cand)
	local ok, why = HanHou.CanEnfeoff(unit, slot)
	if not ok then return false, why end
	if not cand or not cand.plot then return false, "NOPLOT" end
	local p = HanHou.Player()
	local plot = cand.plot
	if plot:GetOwner() ~= p:GetID() then return false, "NOTMINE" end
	if plot:IsCity() then return false, "CITY" end
	if plot:GetImprovementType() ~= -1 then return false, "IMPROVED" end

	plot:SetImprovementType(HOUGUO_ID)

	local utype = unit:GetUnitType()
	local t = GetPD(p)
	t[slot] = {
		-- 禁军位：由调用方传入 titleIdx 决定新建县（长平县/冠军县）
		countyKey = (slot == 1 and cand.jinjunCountyKey) or cand.countyKey,
		junKey    = cand.junKey,
		plotX = cand.x, plotY = cand.y,
		founder = unit:GetID(),
		founderType = utype,
		state = "NORMAL",
		lostTurn = 0,
	}
	SetPD(p, t)

	-- 册封即列侯；编年计数在侯国数据落档后追加，保留 HANHOU 段。
	EnsureLiehou(p, t[slot])
	-- 传侯国名（县名），让长卷能记录「封了哪个侯国」
	local houName = ""
	pcall(function() houName = HanHou.CountyNameOf(t[slot]) end)
	local counted = HanChronicleData.RecordEnfeoffment(slot, houName)
	if not counted then
		-- 写入失败不静默吞掉：回滚侯国数据，避免玩家误以为册封已完成。
		t[slot] = nil
		SetPD(p, t)
		return false, "CHRON_WRITE_FAILED"
	end
	HanHou.NotifyChanged()
	return true, "OK"
end

-- 失地掉爵：列侯 12 → 11，并撤掉 MIL_12 晋升
local function DemoteLiehou(p, r)
	if not r or (r.founder or -1) < 0 then return end
	local u = p:GetUnitByID(r.founder)
	if not u then return end
	if (r.founderType or -1) > 0 and u:GetUnitType() ~= r.founderType then return end
	local d = UnitMerit(u)
	if (d.MIL or 0) < LIEHOU_LV then return end
	d.MIL = LIEHOU_LV - 1
	local keys = {}
	for k in pairs(d) do keys[#keys + 1] = k end
	table.sort(keys)
	local out = {}
	for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. tostring(d[k]) end
	u:SetScriptData(table.concat(out, ";") .. ";")
	local pid = GameInfoTypes["PROMOTION_HAN_MIL_" .. LIEHOU_LV]
	if pid then u:SetHasPromotion(pid, false) end
	print("[Han] fief lost, liehou revoked unit=" .. tostring(r.founder))
end

-- 按开国单位反查侯位：返回 slot, rec
function HanHou.SlotOfUnit(uid)
	if not uid or uid < 0 then return nil end
	for slot, r in pairs(HanHou.Slots()) do
		if (r.founder or -1) == uid then return slot, r end
	end
	return nil
end

function HanHou.Repair(slot)
	local p = HanHou.Player()
	local t = GetPD(p)
	local r = t[slot]
	if not r then return false, "EMPTY" end
	if r.state ~= "PILLAGED" then return false, "STATE" end
	local plot = HanHou.PlotOf(r)
	if not plot or plot:GetOwner() ~= p:GetID() then return false, "PLOT" end
	if p:GetGold() < REPAIR_COST then return false, "GOLD" end
	plot:SetImprovementPillaged(false)
	p:ChangeGold(-REPAIR_COST)
	r.state = "NORMAL"
	SetPD(p, t)
	HanHou.NotifyChanged()
	return true, "OK"
end

function HanHou.Strip(slot)
	local p = HanHou.Player()
	local t = GetPD(p)
	local r = t[slot]
	if not r then return false, "EMPTY" end
	if r.state ~= "LOST" then return false, "STATE" end
	t[slot] = nil
	SetPD(p, t)
	HanHou.NotifyChanged()
	return true, "OK"
end

function HanHou.Locate(slot)
	local r = HanHou.Slots()[slot]
	local plot = HanHou.PlotOf(r)
	if not plot then return false end
	UI.LookAt(plot, 1)
	return true
end

-- 每回合校验：地块属己方 + 改良在 + 未掠夺 → NORMAL（状态可自愈）
function HanHou.Validate()
	local p = HanHou.Player()
	if not p then return end
	local t = GetPD(p)
	local changed, turn = false, Game.GetGameTurn()
	local me = p:GetID()
	for slot, r in pairs(t) do
		local plot = HanHou.PlotOf(r)
		local owner = plot and plot:GetOwner() or -1
		local ours  = plot and owner == me
		local hasImpr = plot and plot:GetImprovementType() == HOUGUO_ID
		if not ours then
			-- 失地：掉爵（名额自动释放），侯国改良留在原地不动
			if r.state ~= "LOST" then
				r.state = "LOST"
				r.lostTurn = turn
				changed = true
				DemoteLiehou(p, r)
			end
		elseif hasImpr then
			-- 自己的地 + 侯国在 → 自动复原（含夺回后恢复）
			if r.state ~= "NORMAL" then
				r.state = "NORMAL"
				r.lostTurn = 0
				changed = true
				print("[Han] fief restored slot=" .. tostring(slot))
			end
		else
			-- 自己的地但侯国没了：保持 LOST，名额不释放（须褫夺才清）
			if r.state ~= "LOST" then
				r.state = "LOST"
				r.lostTurn = turn
				changed = true
				DemoteLiehou(p, r)
			end
		end
	end
	if changed then SetPD(p, t) end
	-- 有效侯位的开国单位保持列侯
	for _, r in pairs(t) do
		if (r.state or "NORMAL") == "NORMAL" then EnsureLiehou(p, r) end
	end
end

-- 褫夺是否已可执行（供界面判断按钮显隐）
-- 褫夺 = 立即清掉失地记录（不再等 20 回合）
function HanHou.CanStrip(slot)
	local r = HanHou.Slots()[slot]
	if not r or r.state ~= "LOST" then return false, 0 end
	return true, 0
end

-- 按开国单位反查侯位：返回 slot, rec
function HanHou.SlotOfUnit(uid)
	if not uid or uid < 0 then return nil end
	for slot, r in pairs(HanHou.Slots()) do
		if (r.founder or -1) == uid then return slot, r end
	end
	return nil
end

-- 每回合校验：地块属己方 + 改良在 + 未掠夺 → NORMAL（状态可自愈）
function HanHou.Validate()
	local p = HanHou.Player()
	if not p then return end
	local t = GetPD(p)
	local changed, turn = false, Game.GetGameTurn()
	for _, r in pairs(t) do
		local plot = HanHou.PlotOf(r)
		local st
		if not plot or plot:GetOwner() ~= p:GetID() then
			st = "LOST"
		elseif plot:IsImprovementPillaged() then
			st = "PILLAGED"
		else
			st = "NORMAL"
		end
		if st ~= r.state then
			r.state = st
			r.lostTurn = (st == "LOST") and turn or 0
			changed = true
		end
	end
	if changed then SetPD(p, t) end
	-- 老存档兼容：已封且状态正常的侯位，把开国单位补到列侯阶
	for _, r in pairs(t) do
		if (r.state or "NORMAL") == "NORMAL" then
			EnsureLiehou(p, r)
		end
	end
end

--============================================================================================================
-- 变更广播：HanHouFlag（地图旗帜）等监听者据此刷新
--   注意：LuaEvents 的事件对象必须在所有 Context 加载后才可靠，
--        所以这里只做「有则调用」的包装。
--============================================================================================================
function HanHou.NotifyChanged()
	if LuaEvents and LuaEvents.HanHou_Changed then
		LuaEvents.HanHou_Changed()
	end
end
