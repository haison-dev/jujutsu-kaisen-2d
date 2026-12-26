extends "res://tools/figure/cutter.gd"
# Cuts run.png into six large pieces that keep its coordinates, and paints what the pose hid.
const HEAD := [480,180, 640,170, 650,20, 1050,10, 1050,250, 960,310, 935,350, 905,376, 880,372, 873,380, 866,392, 848,406,
	826,415, 790,421, 765,417, 749,411, 706,378, 668,343, 632,309, 606,293, 585,287, 560,288, 540,297, 520,290, 490,262]
const TORSO := [600,270, 612,300, 620,340, 616,380, 602,412, 582,440, 545,437, 518,428, 500,440, 455,500, 455,545, 432,556,
	424,590, 411,614, 437,637, 515,654, 600,653, 690,634, 714,606, 730,582, 772,552, 797,517, 820,498, 840,479, 866,448, 888,404, 886,383, 873,372, 850,340, 700,280]
const BACK := [530,265, 508,310, 498,360, 499,410, 507,445, 530,460, 600,440, 625,400, 630,300, 605,265]
const HEM := [505,655, 540,640, 595,619, 655,605, 682,611, 703,600, 716,604, 692,636, 600,655]
const ARM := [612,310, 620,340, 616,380, 602,412, 582,440, 545,440, 518,432, 470,428, 440,425, 400,480, 395,530, 419,575,
	419,590, 410,612, 395,636, 330,640, 300,560, 270,500, 275,460, 340,280, 480,275, 525,293, 560,286, 590,290]
const FAR_ARM := [886,413, 905,411, 925,400, 955,320, 1095,320, 1095,520, 1000,600, 945,622, 890,600, 797,520, 797,512, 820,496,
	840,477, 864,447, 880,418]
const LEG := [412,668, 411,697, 416,722, 432,750, 457,774, 490,792, 530,801, 580,809, 650,820, 700,797, 740,802,
	752,807, 745,835, 800,885, 818,940, 835,947, 862,933, 902,902, 937,878, 992,853, 940,760, 915,660, 890,618, 760,602, 714,607, 702,613, 682,619, 655,612, 595,623, 540,643, 515,655, 440,668]
const THIGH_TOP := [520,599, 612,600, 712,605, 716,612, 700,616, 682,622, 655,614, 595,626, 540,646, 515,658, 440,672, 430,650]
const FOOT := [925,935, 898,956, 905,985, 900,1165, 1205,1165, 1205,985, 1060,960, 1000,905, 973,904, 950,908]
const SOCK := [845,885, 925,835, 969,905, 902,958]

func _init() -> void:
	skins = preload("res://characters/yuji/skins.gd")
	open("run.png")
	cloth = 1.25
	_key()
	var head := P(HEAD); var torso := P(TORSO); var hem := P(HEM); var back := P(BACK); var leg := P(LEG)
	_save("run_torso", _join(torso, back), func(p: Vector2, c: Color):
		if p.distance_to(Vector2(819, 443)) < 19.0: return CLOTH_LIT
		if Geometry2D.is_point_in_polygon(p, hem):
			return INK if _line(p, P([500,650, 600,649, 688,629, 706,604])) < 4.0 else CLOTH
		if Geometry2D.is_point_in_polygon(p, torso) and not Geometry2D.is_point_in_polygon(p, head): return c
		if Geometry2D.is_point_in_polygon(p, back) or Geometry2D.is_point_in_polygon(p, torso):
			var d := _line(p, P([533,262, 512,310, 502,360, 503,410, 512,447]))
			return INK if d < 4.0 else (CLOTH_LIT if d > 7.0 and d < 17.0 else CLOTH)
		return Color.TRANSPARENT)
	_save("run_arm", P(ARM), func(p: Vector2, _c):
		if _line(p, P([606,296, 612,310, 620,340, 616,380, 602,412, 582,440])) < 3.5: return INK
		return Color.TRANSPARENT if Geometry2D.is_point_in_polygon(p, head) and p.y < 289 else (CLOTH_LIT if Geometry2D.is_point_in_polygon(p, head) else null), Vector2(556, 362))
	_save("run_far_arm", _join(P(FAR_ARM), _disc(Vector2(838, 440), 50)), func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, P(FAR_ARM)): return c
		return INK if p.distance_to(Vector2(838, 440)) > 44 else CLOTH)
	_save("run_leg", [leg, _disc(Vector2(520, 705), 106), P(THIGH_TOP)], func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, leg):
			return INK if _line(p, P([833,943, 862,929, 902,898, 937,874, 988,849])) < 4.5 else c
		if Geometry2D.is_point_in_polygon(p, P(THIGH_TOP)):
			return INK if _line(p, P([500,602, 520,600, 612,601, 714,607])) < 5.0 else CLOTH_LIT
		if p.y > 690 or p.x > 640: return Color.TRANSPARENT
		var r := p.distance_to(Vector2(520, 705))
		return INK if r > 99 else CLOTH)
	_save("run_foot", _join(P(FOOT), P(SOCK)), func(p: Vector2, c: Color):
		if Geometry2D.is_point_in_polygon(p, P(FOOT)): return c
		return INK if minf(_line(p, P([845,885, 902,958])), _line(p, P([925,835, 969,905]))) < 4.0 else Color8(46, 40, 48))
	quit()
