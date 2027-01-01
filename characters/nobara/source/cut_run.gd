extends "res://characters/nobara/source/cloth.gd"
# Cuts run.png, one continuous picture, into large pieces that keep its coordinates. The belt and the pouch
# stay on the jacket. The skirt hangs under the belt and covers both legs. Each arm and each leg stays in one piece, the hammer in the fist.
const HEAD := [625,20, 1045,20, 1045,290, 1000,325, 975,365, 910,362, 892,356, 884,345, 880,331, 870,337, 853,347, 843,353, 840,341, 807,314, 790,303,
	775,293, 760,283, 756,284, 753,300, 750,309, 742,303, 733,300, 716,290, 700,283, 692,280, 680,272, 660,264, 625,262]
const COLLAR := [728,303, 735,292, 745,284, 757,278, 775,289, 807,310, 841,338, 850,344, 870,332, 881,338, 889,357, 886,367, 870,385,
	858,397, 840,400, 816,396, 786,377, 753,349, 735,322]
const COLLAR_BACK := [731,318, 731,304, 738,293, 757,281]
const JACKET := [720,302, 755,350, 786,376, 816,394, 838,399, 854,402, 854,440, 852,465, 849,488, 840,522, 816,544,
	782,564, 768,603, 728,604, 731,612, 721,642, 712,648, 690,653, 665,656, 642,650, 636,641, 612,635, 590,629, 572,627, 540,616, 522,611, 509,628, 500,641, 475,643,
	450,641, 430,628, 436,605, 462,548, 480,528, 545,528, 556,535, 526,495, 562,460, 560,405, 640,420, 700,330]
const SKIRT := [560,598, 640,622, 720,622, 750,625, 820,614, 905,618, 928,632, 938,658, 900,650, 874,656, 846,692, 825,747, 801,773,
	758,821, 722,854, 691,876, 660,884, 631,893, 622,908, 629,932, 600,940, 565,935, 522,928, 514,943, 480,936, 440,920, 408,905, 386,872, 384,846,
	350,870, 334,888, 318,878, 296,858, 258,840, 230,772, 270,735, 345,695, 425,664, 440,640, 500,600]
# The back of the jacket, seen when the near arm swings forward.
const BACK_LINE := [740,300, 712,289, 685,280, 655,278, 625,290, 600,312, 580,345, 568,385, 564,415, 565,465]
const SEAM := [645,268, 666,279, 682,297, 692,330, 685,367, 668,394, 651,414, 624,424]
const ARM := [642,262, 666,278, 683,297, 692,330, 685,367, 668,394, 651,414, 624,425, 600,424, 565,414, 455,388, 430,402, 396,445, 384,520, 372,535,
	425,560, 430,615, 385,640, 340,650, 250,630, 200,690, 140,690, 140,560, 230,480, 262,480, 330,370, 350,262, 560,262, 590,280]
const FAR_TOP := [853,408, 866,397, 880,390, 893,389, 903,397]
const FAR_ARM := [853,408, 866,397, 880,390, 893,387, 908,380, 940,420, 985,460, 1000,300, 1130,300, 1130,520, 1060,590, 1000,625, 950,606, 836,529, 846,498, 851,470, 853,440, 855,407]
const LEG := [840,692, 870,655, 900,649, 932,652, 965,655, 1000,760, 1025,850, 1062,950, 1066,990, 1050,1002, 1015,1012, 982,1020, 968,1000,
	930,930, 870,860, 855,800, 866,768, 870,757, 802,782, 797,771, 820,745]
const HEM_FRONT := [797,772, 822,745, 842,690, 872,654, 900,648, 934,654]
const THIGH := [590,622, 700,620, 800,626, 880,638, 940,655, 940,700, 870,762, 802,784, 700,788, 590,780]
const THIGH_TOP := [590,625, 700,623, 800,629, 880,641, 936,656]
const THIGH_LOW := [590,777, 700,785, 802,781, 868,760]
const ANKLE := [972,996, 1062,980, 1061,1050, 992,1056]
const SHOE := [976,1046, 992,1049, 1010,1052, 1028,1046, 1041,1032, 1047,1012, 1053,997, 1068,988, 1085,984, 1095,968, 1130,968, 1245,1000, 1254,1060, 1100,1170, 980,1178, 960,1100]
const TIGHTS_DARK := Color8(33, 24, 26)

func _init() -> void:
	prepare("run.png")
	var head := P(HEAD)
	var collar := P(COLLAR)
	var jacket := P(JACKET)
	var arm := P(ARM)
	var far := P(FAR_ARM)
	line = 3.0
	# The lock behind the neck took the green of the paper.
	_save("run_head", head, func(p: Vector2, c: Color): return Color.from_hsv(0.06, 0.68, c.v, c.a) if p.x > 878.0 and p.y > 326.0 and c.h > 0.085 and c.v < 0.62 else null)
	_save("run_hood", collar, func(p: Vector2, c: Color):
		var d := _line(p, P(COLLAR_BACK))
		if inside(p, head) or d < 7.0: return INK if d < 4.0 else dark
		return rim_white(c))
	line = 8.0
	var rim := curve(P(BACK_LINE))
	var back := rim + P([660,440, 740,380])
	_save("run_torso", [jacket, back], func(p: Vector2, c: Color):
		if inside(p, back) and (inside(p, arm) or inside(p, head) or c.a < 0.9 or _line(p, P(SEAM)) < 5.0):
			var d := _line(p, rim)
			return INK if d < 4.0 else (lit if d > 6.0 and d < 20.0 else dark)
		if inside(p, collar): return dark
		return null)
	_save("run_skirt", P(SKIRT), func(p: Vector2, _c: Color): return dark if inside(p, jacket) else null)
	_save("run_arm", arm, func(p: Vector2, _c: Color): return INK if _line(p, P(SEAM)) < 3.0 else null, Vector2(625, 345))
	var joint := Vector2(868, 455)
	_save("run_far_arm", [far, _disc(joint, 48)], func(p: Vector2, c: Color):
		if inside(p, far): return INK if _line(p, P(FAR_TOP)) < 5.0 else (dark if inside(p, collar) else c)
		return INK if p.distance_to(joint) > 42.0 else dark)
	var leg := P(LEG)
	var thigh := P(THIGH)
	var hip := Vector2(590, 700)
	var sock := P(ANKLE)
	_save("run_leg", [leg, thigh, _disc(hip, 78), sock, _disc(Vector2(1026, 1048), 35)], func(p: Vector2, c: Color):
		if p.x > 960.0 and p.y > 1006.0: return TIGHTS_DARK if p.x < 1000.0 else TIGHTS
		if inside(p, leg) and _line(p, P(HEM_FRONT)) > 5.0 and _line(p, P(THIGH_TOP)) > 5.0: return c
		if inside(p, leg) or inside(p, thigh):
			if minf(_line(p, P(THIGH_TOP)), _line(p, P(THIGH_LOW))) < 4.5: return INK
			return TIGHTS_DARK if _line(p, P(THIGH_LOW)) < 34.0 else TIGHTS
		if inside(p, sock): return TIGHTS
		return INK if p.distance_to(hip) > 73.0 else TIGHTS)
	_save("run_foot", P(SHOE), leather)
	quit()
