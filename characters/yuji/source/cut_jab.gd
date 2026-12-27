extends "res://tools/figure/cutter.gd"
# Cuts jab.png, the lead straight at the moment of the hit.
const FACE := [590,-5, 1060,-5, 1060,240, 985,275, 960,330, 925,380, 912,398, 880,400, 845,390, 812,385, 792,381, 755,360, 718,335, 706,328, 686,303, 662,277, 648,255, 627,245, 590,235]
const HOOD := [497,420, 504,390, 506,355, 549,324, 556,268, 590,250, 630,250, 650,258, 690,310, 755,362, 800,383, 870,392, 905,392, 916,380, 926,400, 914,437, 884,460, 840,463, 800,459, 710,447, 655,429, 610,418, 580,419, 552,437, 524,476, 505,453]
const FIST := [702,510, 699,475, 707,448, 723,428, 760,411, 783,422, 806,444, 826,478, 828,503, 815,533, 797,539, 758,556]
const ARM := [555,434, 590,418, 625,428, 645,450, 662,485, 668,520, 690,509, 702,508, 699,475, 707,448, 723,428, 760,411, 783,422, 806,444, 826,478, 828,503, 815,533, 797,539, 762,556, 764,571, 753,603, 712,638, 667,689, 626,714,
	580,726, 537,711, 511,667, 501,610, 508,560, 500,525, 506,490, 524,466]
const SEAM := [590,422, 620,430, 643,452, 660,488, 666,522]
const TORSO := [535,450, 590,425, 700,440, 800,455, 893,450, 896,492, 882,556, 839,661, 847,681, 840,703, 854,745, 852,760, 764,783, 750,787, 605,791, 518,785, 507,771, 533,712, 520,660, 515,560]
const FAR_ARM := [850,440, 895,405, 912,379, 942,390, 977,381, 1025,393, 1050,385, 1100,385, 1160,368, 1205,365, 1275,368, 1317,360, 1339,370, 1350,373, 1430,361, 1453,368, 1462,390, 1473,432, 1461,467, 1446,488, 1430,495, 1384,491, 1373,479,
	1346,470, 1342,478, 1329,480, 1314,500, 1255,498, 1125,522, 1052,524, 915,549, 877,566, 840,560, 825,500]
const LEG := [510,770, 748,775, 749,815, 716,866, 706,908, 661,993, 606,1049, 584,1100, 537,1121, 517,1139, 478,1135, 443,1114, 418,1094, 411,1080, 421,1057, 420,1018, 445,1000, 458,957, 492,937, 497,911, 512,888, 502,830, 512,785]
const SHOE := [415,1089, 399,1090, 383,1111, 381,1132, 354,1164, 332,1200, 346,1230, 376,1260, 391,1290, 418,1307, 460,1313, 544,1307, 553,1270, 544,1252, 513,1234, 501,1218, 496,1180, 509,1150, 503,1134, 492,1141, 445,1137, 435,1140, 411,1110]
const SOCK := [417,1091, 411,1110, 436,1143, 492,1144, 500,1134, 515,1110, 440,1050, 425,1070]
const FAR_LEG := [680,770, 850,762, 860,778, 903,810, 977,893, 983,915, 976,1002, 989,1041, 959,1089, 959,1110, 941,1123, 860,1127, 834,1135, 808,1124, 791,1100, 798,1072, 780,1035, 797,1000, 797,980, 768,969, 700,910, 670,870]
const FAR_SHOE := [836,1145, 822,1150, 817,1175, 826,1192, 811,1240, 813,1255, 804,1262, 805,1297, 820,1305, 1000,1312, 1102,1304, 1110,1262, 1100,1252, 1083,1228, 1031,1216, 987,1191, 969,1178, 961,1160, 966,1139, 954,1125, 937,1126, 898,1144, 896,1157, 840,1157]
const FAR_SOCK := [838,1159, 898,1159, 904,1145, 940,1131, 936,1100, 838,1105]
const DARK := Color8(38, 32, 42)

func _init() -> void:
	skins = preload("res://characters/yuji/skins.gd")
	open("jab.png")
	_key()
	line = 3.0
	cloth = 0.98
	var face := P(FACE); var hood := P(HOOD); var arm := P(ARM); var fist := P(FIST); var torso := P(TORSO)
	_save("jab_head", face, func(_p, c: Color): return c)
	_save("jab_hood", hood, func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, face): return c if c.a < 0.95 else (Color8(62, 18, 28) if p.x < 705.0 else INK)
		if not Geometry2D.is_point_in_polygon(p, fist): return c
		return INK if _line(p, P([700,441, 760,450, 806,455])) < 6.0 else Color8(138, 28, 40))
	line = 4.0
	_save("jab_torso", torso, func(p: Vector2, c: Color):
		return CLOTH if Geometry2D.is_point_in_polygon(p, hood) or Geometry2D.is_point_in_polygon(p, arm) else c)
	_save("jab_arm", arm, func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, fist): return Color.TRANSPARENT if c.s > 0.62 and c.v > 0.25 and (c.h < 0.025 or c.h > 0.095) else c
		if _line(p, P(SEAM)) < 3.5: return INK
		return CLOTH_LIT if Geometry2D.is_point_in_polygon(p, hood) else c, Vector2(590, 490))
	_save("jab_far_arm", P(FAR_ARM), func(p: Vector2, c: Color):
		return CLOTH if Geometry2D.is_point_in_polygon(p, torso) or Geometry2D.is_point_in_polygon(p, hood) else c, Vector2(870, 480))
	_save("jab_leg", P(LEG), func(_p, c: Color): return c)
	_save("jab_far_leg", P(FAR_LEG), func(p: Vector2, c: Color): return CLOTH if Geometry2D.is_point_in_polygon(p, P(LEG)) else c)
	_save("jab_shoe", [P(SHOE), P(SOCK)], func(p: Vector2, c: Color): return c if Geometry2D.is_point_in_polygon(p, P(SHOE)) else DARK)
	_save("jab_far_shoe", [P(FAR_SHOE), P(FAR_SOCK)], func(p: Vector2, c: Color): return c if Geometry2D.is_point_in_polygon(p, P(FAR_SHOE)) else DARK)
	quit()
