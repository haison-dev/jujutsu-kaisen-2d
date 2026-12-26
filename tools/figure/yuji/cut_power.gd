extends "res://tools/figure/cutter.gd"
# Cuts power.png, both arms open and the feet wide.
const FACE := [345,-5, 815,-5, 815,245, 735,270, 715,325, 680,368, 668,384, 640,388, 600,384, 570,384, 556,378, 520,357, 488,341, 472,320, 446,292, 425,272, 408,262, 345,240]
const HOOD := [286,428, 274,396, 289,345, 317,331, 322,294, 343,277, 405,273, 430,283, 475,325, 520,352, 562,377, 600,380, 660,380, 668,362, 703,390, 684,430, 684,452, 640,475, 595,483, 551,480, 490,469, 435,434, 385,419, 335,417, 300,424]
const ARM := [337,412, 305,413, 268,438, 254,464, 230,472, 221,495, 178,519, 167,540, 147,547, 119,590, 112,617, 77,667, 69,700, 83,725, 79,750, 89,797, 108,823, 140,833, 177,823, 190,800, 190,770, 208,750, 198,703,
	181,695, 185,673, 223,647, 230,619, 243,612, 250,592, 290,585, 324,567, 345,555, 368,532, 383,505, 382,478, 364,440, 345,418]
const SEAM := [337,417, 360,440, 378,480, 380,502, 360,535, 324,565]
const TORSO := [300,430, 340,412, 400,415, 500,460, 600,475, 680,445, 690,470, 706,510, 700,552, 677,590, 653,632, 653,652, 639,676, 650,700, 653,710, 676,742, 668,756, 580,757, 445,757, 350,758, 338,747, 363,706, 363,684,
	383,661, 371,643, 366,612, 322,570, 290,500]
const FAR_ARM := [640,440, 683,433, 707,444, 726,474, 728,489, 743,497, 755,522, 785,529, 793,547, 817,552, 845,588, 856,620, 889,660, 889,677, 907,677, 928,700, 946,719, 953,745, 943,777, 927,803, 896,828, 859,821, 839,802,
	834,767, 821,751, 823,728, 808,724, 789,707, 786,678, 734,643, 726,611, 700,609, 674,592, 640,580, 620,520]
const LEG := [350,745, 540,745, 545,765, 552,820, 543,838, 514,888, 485,910, 397,974, 344,1025, 335,1049, 284,1078, 281,1104, 237,1131, 221,1129, 212,1150, 130,1150, 118,1112, 113,1090, 126,1070, 118,1020, 166,973, 171,950,
	198,937, 203,899, 233,888, 304,797, 328,787, 333,772, 347,752]
const SHOE := [121,1113, 94,1113, 80,1145, 88,1166, 62,1205, 53,1230, 39,1252, 31,1296, 50,1303, 120,1307, 207,1302, 215,1290, 214,1258, 205,1243, 189,1205, 196,1177, 210,1167, 219,1142, 211,1133, 200,1138, 188,1123, 160,1117]
const FAR_LEG := [450,745, 662,745, 671,764, 688,772, 699,787, 757,816, 814,857, 829,897, 849,918, 849,993, 879,1032, 859,1080, 861,1092, 853,1109, 850,1135, 800,1150, 745,1160, 741,1143, 730,1140, 715,1129, 681,1104, 683,1074,
	641,1037, 646,994, 625,979, 589,974, 518,929, 483,910, 440,850]
const FAR_SHOE := [735,1145, 728,1155, 737,1185, 721,1225, 720,1250, 713,1257, 712,1290, 727,1302, 810,1305, 950,1310, 998,1302, 1005,1285, 1004,1256, 995,1238, 977,1222, 932,1211, 893,1179, 869,1154, 879,1125, 873,1109, 850,1106, 801,1119, 796,1140]

func _init() -> void:
	skins = preload("res://characters/yuji/skins.gd")
	open("power.png")
	_key()
	line = 3.0
	var face := P(FACE); var hood := P(HOOD); var arm := P(ARM); var torso := P(TORSO)
	_save("power_head", face, func(_p, c: Color): return c)
	_save("power_hood", hood, func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, face): return c if c.a < 0.95 else (Color8(62, 18, 28) if p.x < 485.0 else INK)
		return c)
	line = 4.0
	_save("power_torso", torso, func(p: Vector2, c: Color): return CLOTH if Geometry2D.is_point_in_polygon(p, hood) or Geometry2D.is_point_in_polygon(p, arm) else c)
	_save("power_arm", arm, func(p: Vector2, c: Color):
		if _line(p, P(SEAM)) < 3.5: return INK
		return CLOTH_LIT if Geometry2D.is_point_in_polygon(p, hood) else c, Vector2(335, 480))
	_save("power_far_arm", P(FAR_ARM), func(p: Vector2, c: Color):
		return CLOTH if Geometry2D.is_point_in_polygon(p, torso) or Geometry2D.is_point_in_polygon(p, hood) else c, Vector2(670, 510))
	_save("power_leg", P(LEG), func(p: Vector2, c: Color): return INK if Geometry2D.is_point_in_polygon(p, P(SHOE)) else c)
	_save("power_far_leg", P(FAR_LEG), func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, P(FAR_SHOE)): return INK
		return CLOTH if Geometry2D.is_point_in_polygon(p, P(LEG)) else c)
	_save("power_shoe", P(SHOE), func(_p, c: Color): return c)
	_save("power_far_shoe", P(FAR_SHOE), func(_p, c: Color): return c)
	quit()
