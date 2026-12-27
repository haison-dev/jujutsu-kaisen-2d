extends "res://tools/figure/cutter.gd"
# Cuts cross.png, the rear straight at the moment of the hit.
const FACE := [630,-5, 1130,-5, 1130,250, 1060,300, 1030,380, 1012,395, 981,431, 940,424, 890,409, 860,394, 838,376, 815,366, 785,348, 745,312, 705,286, 688,272, 655,262, 630,240]
const HOOD := [520,400, 585,265, 640,255, 690,262, 700,285, 740,310, 780,345, 830,375, 890,402, 975,428, 1000,415, 1020,440, 1017,470, 990,499, 950,494, 913,486, 888,485, 872,474,
	853,461, 797,451, 753,455, 693,473, 655,499, 623,529, 603,558, 583,552, 565,535, 520,480]
const ARM := [753,446, 797,442, 853,450, 876,466, 890,476, 915,478, 950,488, 985,488, 1000,495, 1020,506, 1070,488, 1170,480, 1305,450, 1330,464, 1460,430, 1512,480, 1510,565, 1455,614,
	1396,607, 1388,592, 1345,587, 1327,592, 1310,617, 1232,622, 1080,662, 1015,674, 925,662, 903,653, 853,642, 787,633, 727,641, 700,604, 685,570, 686,530, 705,497, 725,472]
const SEAM := [745,450, 725,472, 705,497, 687,530, 686,570, 701,603, 727,640]
const TORSO := [600,550, 620,523, 653,493, 693,467, 753,450, 870,470, 985,488, 978,560, 945,625, 925,652, 912,694, 897,715, 907,733, 904,748, 916,775, 905,785, 835,818, 720,830, 620,808, 566,788,
	546,767, 570,735, 585,722, 571,700, 610,668, 594,620, 582,583, 592,553]
const FAR_ARM := [1055,340, 1190,315, 1205,420, 1188,452, 1172,482, 1070,490, 1075,440, 1055,400]
const CUFF := [1072,486, 1170,478, 1168,575, 1156,612, 1120,634, 1075,634, 1052,575]
# The upper sleeve is hidden in the drawing and shows only while the other arm passes low.
const SLEEVE := [860,480, 960,478, 1064,505, 1110,600, 1080,636, 960,640, 860,640]
# Folds painted on the jacket and the sleeve that the punching arm hides: shadows, then lights.
const SHINE := Color8(98, 66, 130)
const CHEST_DARK := [[690,440, 990,488, 984,524, 850,512, 750,506, 700,540], [700,652, 790,604, 935,640, 800,640]]
const CHEST_LIT := [[728,540, 790,520, 890,566, 800,550], [712,616, 830,572, 878,578, 800,602]]
const SLEEVE_DARK := [[860,585, 990,598, 1100,566, 1172,560, 1160,614, 1120,640, 860,646], [1062,500, 1078,482, 1094,566, 1072,548]]
const SLEEVE_LIT := [[880,500, 1000,512, 1056,548, 960,528], [1128,496, 1156,492, 1140,580, 1118,560]]
const NAPE := [645,262, 690,235, 760,262, 830,325, 880,390, 862,398, 815,372, 745,318, 688,278]
const LEG := [566,778, 600,790, 650,806, 720,824, 806,818, 810,870, 758,934, 694,981, 675,995, 530,1066, 472,1111, 408,1116, 357,1157, 300,1136, 284,1139, 262,1112, 240,1075, 231,1045,
	226,1035, 248,1016, 254,983, 282,976, 312,942, 357,942, 387,912, 431,912, 505,830, 522,828, 532,806]
const SHOE := [236,1050, 246,1080, 264,1115, 283,1138, 273,1152, 237,1182, 232,1240, 272,1262, 278,1316, 125,1316, 95,1270, 62,1190, 64,1158, 90,1138, 148,1093, 163,1058, 190,1052, 208,1068]
const SOCK := [236,1050, 283,1138, 335,1105, 288,1016]
const FAR_LEG := [806,816, 834,815, 905,782, 912,770, 930,769, 943,780, 1003,783, 1116,815, 1148,872, 1159,946, 1211,1000, 1187,1063, 1193,1086, 1180,1101, 1120,1119, 1075,1147, 1053,1136, 986,1133, 976,1093,
	935,1059, 945,1022, 936,1007, 910,1013, 840,1003, 672,996, 694,981, 758,934, 810,870]
const FAR_SHOE := [1078,1142, 1120,1119, 1176,1099, 1184,1113, 1215,1106, 1229,1125, 1225,1155, 1262,1193, 1307,1220, 1367,1226, 1386,1258, 1386,1316, 1050,1316, 1050,1260, 1061,1240, 1072,1190, 1060,1165, 1064,1145]
const FAR_SOCK := [1078,1146, 1177,1103, 1160,1055, 1062,1098]
const DARK := Color8(46, 40, 48)

func _fold(p: Vector2, dark: Array, lit: Array) -> Color:
	for shape: Array in lit:
		if Geometry2D.is_point_in_polygon(p, P(shape)): return SHINE
	for shape: Array in dark:
		if Geometry2D.is_point_in_polygon(p, P(shape)): return CLOTH
	return CLOTH_LIT

func _init() -> void:
	skins = preload("res://characters/yuji/skins.gd")
	open("cross.png")
	_key()
	line = 3.0
	var face := P(FACE); var hood := P(HOOD); var arm := P(ARM)
	_save("cross_head", face, func(_p, c: Color): return c)
	_save("cross_hood", [hood, P(NAPE)], func(p: Vector2, c: Color):
		if not Geometry2D.is_point_in_polygon(p, hood): return Color8(62, 18, 28) if p.x < 790.0 else INK
		if Geometry2D.is_point_in_polygon(p, face): return c if c.a < 0.95 else (Color8(62, 18, 28) if p.x < 790.0 else INK)
		return INK if p.x < 985.0 and _line(p, P([860,396, 890,411, 940,426, 981,433])) < 5.0 else c)
	line = 4.0
	_save("cross_torso", P(TORSO), func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, hood): return CLOTH
		if Geometry2D.is_point_in_polygon(p, arm):
			if p.distance_to(Vector2(917, 588)) < 19.0: return src.get_pixelv(p + Vector2(-27, 87))
			return INK if minf(_line(p, P([985,488, 978,560, 945,625, 925,652])) - 4.0, _line(p, P([874,650, 886,570, 896,480]))) < 4.0 else _fold(p, CHEST_DARK, CHEST_LIT)
		return c)
	_save("cross_arm", arm, func(p: Vector2, c: Color):
		if _line(p, P(SEAM)) < 3.5: return INK
		return CLOTH_LIT if Geometry2D.is_point_in_polygon(p, hood) else c, Vector2(760, 545))
	_save("cross_far_arm", [P(FAR_ARM), P(CUFF), P(SLEEVE)], func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, P(FAR_ARM)) and p.y < 478.0: return c
		var edge := _line(p, P([860,480, 960,478, 1064,505, 1073,478]))
		edge = minf(edge, _line(p, P([1171,474, 1168,575, 1156,612, 1120,634, 960,640, 860,640])))
		return INK if edge < 7.0 else _fold(p, SLEEVE_DARK, SLEEVE_LIT))
	_save("cross_leg", [P(LEG), _disc(Vector2(655, 850), 80)], func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, P(LEG)): return c
		return CLOTH if p.y < 830.0 else Color.TRANSPARENT)
	_save("cross_far_leg", [P(FAR_LEG), _disc(Vector2(825, 840), 75)], func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, P(FAR_LEG)): return c
		return CLOTH if p.y < 830.0 or p.x < 810.0 else Color.TRANSPARENT)
	_save("cross_shoe", [P(SHOE), P(SOCK)], func(p: Vector2, c: Color): return c if Geometry2D.is_point_in_polygon(p, P(SHOE)) else DARK)
	_save("cross_far_shoe", [P(FAR_SHOE), P(FAR_SOCK)], func(p: Vector2, c: Color): return c if Geometry2D.is_point_in_polygon(p, P(FAR_SHOE)) else DARK)
	quit()
