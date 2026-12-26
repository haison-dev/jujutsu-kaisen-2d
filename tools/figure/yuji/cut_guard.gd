extends "res://tools/figure/cutter.gd"
# Cuts guard.png, the standing guard. The head and hood serve every other set too.
const FACE := [430,-5, 925,-5, 925,262, 835,300, 806,350, 778,384, 754,412, 743,416, 723,409, 680,388, 637,368, 627,346, 607,346, 593,338,
	578,356, 568,346, 560,334, 530,296, 510,276, 486,268, 497,246, 462,246, 430,232]
const HOOD := [330,220, 455,240, 505,240, 560,280, 640,325, 715,365, 738,392, 756,402, 765,387, 773,384, 794,405, 795,418, 762,451, 751,464,
	731,488, 700,508, 650,511, 617,505, 597,499, 550,478, 500,434, 450,398, 427,383, 400,384, 362,403, 351,401, 338,391, 330,380]
const SEAM := [420,380, 436,398, 446,418, 455,448, 459,487, 454,520, 441,550]
const ARM := [420,380, 436,398, 446,418, 455,448, 459,487, 454,520, 441,550, 400,557, 357,555, 340,554, 318,570, 318,600, 305,617, 305,645,
	325,650, 346,690, 325,740, 290,780, 250,790, 205,775, 175,720, 185,690, 155,685, 155,630, 170,560, 172,510, 240,430, 300,415, 318,395, 345,398, 400,378]
const TORSO := [420,370, 520,330, 640,380, 740,420, 757,455, 735,480, 715,508, 703,516, 691,570, 674,637, 667,665, 667,684, 686,693, 700,726, 698,734,
	612,751, 540,747, 450,732, 380,717, 360,714, 345,690, 352,660, 378,636, 365,610, 352,556, 400,556, 441,550, 459,487, 455,448, 446,418, 436,398]
const BACK := [362,395, 350,450, 347,505, 352,560, 441,556, 470,487, 450,380]
const FAR_ARM := [740,440, 790,440, 780,520, 790,560, 830,545, 840,430, 1000,440, 1000,560, 930,640, 915,690, 750,732, 700,690, 667,664, 674,637, 691,570, 703,516, 715,508, 735,480]
const LEG := [372,708, 450,724, 540,739, 584,744, 586,757, 589,800, 573,836, 556,863, 531,888, 460,955, 390,1015, 378,1042, 328,1062, 320,1102, 275,1124,
	256,1119, 232,1108, 190,1100, 150,1098, 140,1092, 135,1075, 145,1045, 140,1005, 200,945, 210,915, 235,925, 235,875, 285,860, 300,825, 330,795, 330,745, 360,722]
const FAR_LEG := [583,744, 620,747, 697,730, 715,722, 740,742, 885,805, 935,890, 930,975, 965,1018, 944,1090, 915,1094, 884,1099, 872,1108, 874,1125, 832,1133,
	815,1124, 790,1126, 748,1097, 745,1062, 700,1022, 708,972, 675,956, 645,956, 528,884, 556,863, 573,836, 589,800, 586,757]
const SHOE := [112,1140, 122,1105, 148,1094, 190,1097, 230,1103, 240,1116, 258,1123, 264,1145, 242,1165, 242,1200, 266,1250, 262,1310, 58,1310, 58,1250, 98,1190]
const FAR_SHOE := [805,1140, 816,1124, 828,1122, 834,1133, 874,1126, 873,1108, 885,1098, 935,1086, 968,1095, 966,1130, 1012,1182, 1032,1202, 1097,1212, 1118,1245, 1118,1310, 792,1310, 792,1245, 803,1200]

func _init() -> void:
	skins = preload("res://characters/yuji/skins.gd")
	open("guard.png")
	line = 3.0
	cloth = 1.27
	var face := P(FACE); var hood := P(HOOD); var torso := P(TORSO); var back := P(BACK); var leg := P(LEG); var far_leg := P(FAR_LEG)
	_save("head", face, func(_p, c: Color): return _clean(c))
	_save("hood", hood, func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, face): return _clean(c) if c.a < 0.95 else (Color8(62, 18, 28) if p.x < 572.0 else INK)
		if p.x < 764.0 and _line(p, P([640,370, 680,388, 723,409, 743,416, 754,412, 766,397])) < 7.0: return INK
		return _clean(c))
	line = 4.0
	_save("guard_torso", [torso, back], func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, hood): return CLOTH
		if Geometry2D.is_point_in_polygon(p, torso): return _clean(c)
		var d := _line(p, P([360,395, 350,450, 347,505, 352,560]))
		return INK if d < 9.0 else (CLOTH_LIT if d < 20.0 else CLOTH))
	_save("guard_arm", P(ARM), func(p: Vector2, c: Color):
		if _line(p, P(SEAM)) < 3.5: return INK
		return CLOTH_LIT if Geometry2D.is_point_in_polygon(p, hood) else _clean(c), Vector2(415, 465))
	_save("guard_far_arm", [P(FAR_ARM), _disc(Vector2(728, 520), 48)], func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, hood): return CLOTH
		return _clean(c) if Geometry2D.is_point_in_polygon(p, P(FAR_ARM)) else CLOTH)
	_save("guard_leg", [leg, _disc(Vector2(470, 745), 92), P([148,1085, 262,1100, 252,1150, 162,1142])], func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, leg): return _clean(c)
		return CLOTH if p.y < 760.0 or p.y > 1080.0 else Color.TRANSPARENT)
	_save("guard_far_leg", [far_leg, _disc(Vector2(620, 752), 88), P([826,1100, 936,1080, 930,1145, 836,1150])], func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, far_leg): return _clean(c)
		return CLOTH if p.y < 760.0 or p.x < 600.0 or p.y > 1080.0 else Color.TRANSPARENT)
	_save("guard_shoe", P(SHOE), func(_p, c: Color): return _clean(c))
	_save("guard_far_shoe", P(FAR_SHOE), func(_p, c: Color): return _clean(c))
	quit()
