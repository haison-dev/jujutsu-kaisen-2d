extends "res://characters/megumi/source/base_cut.gd"
# Cuts guard.png, the standing guard, into large pieces that keep its coordinates.
const HEAD := [430,-5, 915,-5, 915,330, 815,350, 795,400, 778,424, 750,426, 728,418, 706,410, 690,401, 650,382, 600,356, 575,344, 550,332, 520,325, 495,322, 430,322]
const COLLAR := [502,384, 505,332, 513,326, 550,322, 600,340, 690,385, 724,406, 734,432, 713,460, 704,471, 690,483, 670,481, 645,473, 610,458, 580,440, 550,418, 520,398]
const RIM := [513,329, 550,337, 600,361, 650,386, 690,406, 726,421]
const SEAM := [447,383, 465,400, 477,430, 480,460, 475,500, 465,530, 447,552]
const ARM := [447,381, 465,400, 477,430, 480,460, 475,500, 465,530, 447,552, 425,560, 378,569, 335,575, 325,600, 318,640, 355,660, 358,720, 330,795, 200,795,
	165,680, 165,560, 180,490, 255,440, 320,405, 400,370]
const BACK_LINE := [503,382, 470,388, 428,405, 398,440, 384,490, 379,540, 380,572]
const TORSO := [495,378, 520,392, 600,425, 690,462, 709,462, 697,487, 690,530, 675,575, 660,610, 646,642, 634,672, 650,700, 660,730, 670,738, 640,754, 590,771, 550,780, 515,782, 465,773,
	415,758, 358,746, 372,719, 361,690, 369,670, 396,640, 384,605, 377,566, 425,560, 447,552, 465,530, 475,500, 480,460, 477,430, 465,400, 447,383]
const FAR_ARM := [704,470, 713,460, 725,445, 775,470, 775,535, 790,590, 835,555, 825,440, 985,440, 985,560, 920,700, 740,745, 700,710, 646,642, 660,610, 675,575, 690,530, 697,487]
const LEG := [335,760, 350,744, 415,758, 465,773, 515,782, 550,780, 561,775, 563,805, 569,817, 557,842, 537,875, 526,892, 480,930, 390,1005, 375,1045, 320,1065, 305,1115, 270,1125,
	233,1133, 220,1138, 213,1118, 150,1109, 145,1090, 135,1050, 135,1000, 200,940, 225,910, 230,880, 270,860, 290,820]
const FAR_LEG := [561,775, 590,771, 640,754, 670,736, 700,732, 760,745, 850,785, 905,870, 930,905, 922,980, 955,1015, 950,1050, 930,1090, 921,1095, 870,1111, 870,1130, 820,1137, 812,1119,
	800,1122, 740,1095, 738,1055, 698,1010, 704,975, 660,956, 600,930, 526,892, 537,875, 557,842, 569,817, 563,805]
const SHOE := [112,1150, 116,1118, 128,1106, 148,1103, 212,1116, 219,1128, 217,1137, 232,1134, 241,1145, 226,1180, 250,1240, 250,1300, 70,1300, 70,1240, 100,1180]
const FAR_SHOE := [800,1155, 808,1136, 820,1135, 870,1130, 868,1112, 880,1105, 922,1092, 937,1098, 940,1130, 1000,1170, 1110,1215, 1110,1300, 790,1300, 790,1240]
const INSIDE := Color8(17, 14, 24)

func _init() -> void:
	dark = Color8(31, 27, 43); lit = Color8(54, 47, 80)
	cloth = 1.12
	start(Rect2(735, 285, 55, 45), "guard.png")
	# A crumb of paper between the lock and the brow.
	for y in range(306, 326):
		for x in range(782, 791):
			var c := src.get_pixel(x, y)
			if c.g - maxf(c.r, c.b) > 0.02: src.set_pixel(x, y, INK)
	var head := P(HEAD); var collar := P(COLLAR); var torso := P(TORSO); var arm := P(ARM); var far := P(FAR_ARM); var leg := P(LEG); var far_leg := P(FAR_LEG)
	line = 3.0
	_save("guard_head", head, func(_p, _c): return null)
	_save("guard_hood", collar, func(p: Vector2, c: Color):
		if above(p, P(RIM)): return INK if p.x < 516.0 else INSIDE
		return Color(c, 1.0) if c.a > 0.6 else c)
	line = 8.0
	var rim := curve(P(BACK_LINE)); var back := rim + P([470,560, 520,440])
	_save("guard_torso", [torso, back], func(p: Vector2, c: Color):
		if inside(p, collar): return dark
		if inside(p, torso): return c
		var d := _line(p, rim)
		return INK if d < 4.0 else (lit if d > 6.0 and d < 20.0 else dark))
	_save("guard_arm", arm, func(p: Vector2, _c): return INK if _line(p, P(SEAM)) < 3.0 else null, Vector2(425, 465))
	var joint := Vector2(712, 525)
	_save("guard_far_arm", [far, _disc(joint, 50)], func(p: Vector2, c: Color):
		if inside(p, far): return dark if inside(p, collar) else c
		return INK if p.distance_to(joint) > 44.0 else dark)
	_save("guard_leg", [leg, _disc(Vector2(455, 770), 88), P([152,1095, 246,1105, 232,1165, 158,1160])], func(p: Vector2, c: Color):
		if inside(p, leg): return c
		return dark if p.y < 800.0 or p.y > 1085.0 else Color.TRANSPARENT)
	_save("guard_far_leg", [far_leg, _disc(Vector2(605, 772), 84), P([814,1105, 922,1080, 922,1150, 824,1168])], func(p: Vector2, c: Color):
		if inside(p, far_leg): return c
		return dark if p.y < 800.0 or p.y > 1075.0 else Color.TRANSPARENT)
	_save("guard_shoe", P(SHOE), func(_p, _c): return null)
	_save("guard_far_shoe", P(FAR_SHOE), func(_p, _c): return null)
	# Keep a square portrait for the HUD and the small class button.
	var face := Image.load_from_file(folder.path_join("art/guard_head.png"))
	var box := face.get_used_rect()
	var side := maxi(box.size.x, box.size.y)
	var portrait := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	portrait.blit_rect(face, box, (Vector2i.ONE * side - box.size) / 2)
	portrait.fix_alpha_edges()
	quit(portrait.save_png(folder.get_base_dir().path_join("head.png")))
