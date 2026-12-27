extends "res://tools/figure/cutter.gd"
# Cuts upper.png, the uppercut at its highest point.
const FACE := [330,-5, 800,-5, 800,250, 720,275, 700,330, 668,372, 650,385, 613,385, 590,377, 572,381, 566,376, 513,356, 485,345, 468,335, 440,310, 425,291, 400,275, 385,266, 330,250]
const HOOD := [286,498, 268,492, 255,430, 268,385, 300,350, 303,300, 320,276, 380,270, 425,280, 470,330, 520,352, 570,372, 600,374, 650,378, 662,362, 680,378, 682,395, 666,408, 659,432, 640,446, 603,456, 563,459, 513,449, 453,434, 393,426, 353,429, 325,443, 305,466, 291,487]
const ARM := [300,455, 330,425, 362,424, 390,443, 412,475, 428,510, 428,530, 418,552, 410,563, 440,578, 460,592, 467,620, 462,643, 451,647, 451,668, 440,691, 397,703, 373,701, 352,710,
	327,722, 280,714, 230,697, 190,652, 208,597, 218,567, 240,545, 250,511, 276,495, 285,480]
const SEAM := [362,430, 387,447, 410,477, 425,510, 425,530, 414,553, 409,566]
const FIST := [341,612, 352,590, 380,572, 409,566, 440,579, 460,592, 466,620, 461,642, 450,647, 450,668, 440,690, 397,702, 372,700, 348,680, 339,640]
const TORSO := [300,455, 340,425, 400,420, 500,436, 600,446, 657,425, 655,440, 661,483, 674,537, 683,553, 689,597, 692,620, 702,645, 698,706, 655,704, 607,699, 513,689, 463,684, 440,688, 408,700, 385,665, 360,612, 350,560, 320,500]
const FAR_ARM := [660,404, 677,411, 697,423, 725,425, 790,420, 802,405, 846,318, 876,258, 878,240, 886,233, 874,200, 875,170, 891,144, 908,126, 925,119, 962,126, 999,143, 1007,175, 994,212, 969,252, 964,277, 959,302, 904,432,
	879,502, 863,529, 830,540, 740,550, 680,556, 640,545, 625,480, 632,430]
const CHEST_EDGE := [657,425, 655,440, 661,483, 674,537, 683,556]
const LEG := [410,690, 625,690, 626,700, 621,755, 595,802, 558,852, 512,902, 457,944, 403,986, 368,1031, 313,1055, 298,1086, 232,1118, 210,1111, 173,1089, 139,1063, 126,1037, 129,1018, 157,992, 168,942, 248,907, 263,866, 300,858, 373,765, 381,724, 404,714]
const SHOE := [127,1085, 104,1086, 92,1108, 58,1136, 36,1165, 42,1212, 41,1270, 53,1307, 95,1318, 190,1316, 195,1270, 182,1246, 167,1238, 170,1210, 180,1180, 211,1148, 209,1118, 196,1116, 192,1137, 165,1137, 133,1126, 121,1102]
const SOCK := [127,1085, 121,1102, 133,1128, 165,1140, 193,1139, 215,1105, 225,1075, 165,1030, 142,1056]
const FAR_LEG := [560,690, 694,690, 694,722, 711,732, 714,758, 811,868, 806,968, 841,1025, 824,1085, 821,1106, 808,1118, 760,1120, 703,1141, 682,1131, 633,1115, 628,1095, 633,1070, 601,1025, 613,980, 583,963, 505,893, 520,800]
const FAR_SHOE := [695,1145, 682,1150, 683,1178, 688,1194, 672,1226, 667,1263, 666,1318, 972,1318, 974,1262, 960,1241, 902,1216, 852,1184, 830,1160, 838,1135, 829,1116, 805,1113, 760,1120, 754,1143]
const FAR_SOCK := [695,1148, 757,1148, 765,1122, 808,1118, 800,1070, 690,1085]
const DARK := Color8(38, 32, 42)

func _init() -> void:
	skins = preload("res://characters/yuji/skins.gd")
	open("upper.png")
	_key()
	line = 3.0
	cloth = 1.01
	var face := P(FACE); var hood := P(HOOD); var arm := P(ARM)
	_save("upper_head", face, func(_p, c: Color): return c)
	_save("upper_hood", hood, func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, face): return c if c.a < 0.95 else (Color8(62, 18, 28) if p.x < 480.0 else INK)
		return c)
	line = 4.0
	_save("upper_torso", P(TORSO), func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, hood): return CLOTH
		if Geometry2D.is_point_in_polygon(p, arm): return INK if _line(p, P([350,560, 360,612, 385,665, 408,700])) < 8.0 else CLOTH
		return c)
	_save("upper_arm", arm, func(p: Vector2, c: Color):
		if _line(p, P(SEAM)) < 3.5: return INK
		if Geometry2D.is_point_in_polygon(p, hood): return CLOTH_LIT
		return INK if c.v > 0.6 and not Geometry2D.is_point_in_polygon(p, P(FIST)) and p.x > 322.0 and p.y > 575.0 else c, Vector2(365, 480))
	_save("upper_far_arm", P(FAR_ARM), func(p: Vector2, c: Color):
		return CLOTH if Geometry2D.is_point_in_polygon(p, P(TORSO)) or Geometry2D.is_point_in_polygon(p, hood) else c, Vector2(650, 480))
	_save("upper_leg", [P(LEG), _disc(Vector2(500, 755), 75)], func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, P(LEG)): return c
		return CLOTH if p.y < 720.0 else Color.TRANSPARENT)
	_save("upper_far_leg", P(FAR_LEG), func(p: Vector2, c: Color): return CLOTH if p.x < 620.0 and Geometry2D.is_point_in_polygon(p, P(LEG)) else c)
	_save("upper_shoe", [P(SHOE), P(SOCK)], func(p: Vector2, c: Color): return c if Geometry2D.is_point_in_polygon(p, P(SHOE)) else DARK)
	_save("upper_far_shoe", [P(FAR_SHOE), P(FAR_SOCK)], func(p: Vector2, c: Color): return c if Geometry2D.is_point_in_polygon(p, P(FAR_SHOE)) else DARK)
	quit()
