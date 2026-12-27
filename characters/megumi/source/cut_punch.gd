extends "res://characters/megumi/source/base_cut.gd"
# Cuts punch.png, the straight punch of the far arm.
const HEAD := [490,-5, 900,-5, 900,275, 835,283, 825,312, 800,335, 784,354, 768,355, 740,348, 716,345, 700,341, 670,327, 632,310, 610,299, 592,283, 560,281, 490,281]
const COLLAR := [545,337, 550,282, 566,281, 600,293, 632,310, 672,328, 714,344, 752,356, 769,352, 767,368, 754,388, 735,404, 705,407, 670,401, 630,391, 600,378, 570,358]
const RIM := [566,287, 600,300, 632,316, 672,335, 714,351, 752,361]
const SEAM := [485,371, 520,371, 545,388, 562,418, 571,447]
const ARM := [455,360, 500,340, 530,352, 520,371, 545,388, 562,418, 571,447, 595,441, 600,430, 602,403, 626,368, 657,359, 678,378, 703,413, 706,436, 688,460, 654,476, 660,490, 648,521, 607,557, 552,597,
	512,627, 490,628, 468,616, 425,560, 420,420]
const BACK_LINE := [512,360, 484,385, 470,425, 464,480, 466,540, 468,618]
const TORSO := [500,372, 530,350, 547,328, 600,365, 700,395, 740,398, 760,382, 773,394, 770,430, 762,470, 757,497, 750,512, 722,570, 731,590, 721,612, 741,655, 735,663, 667,679, 655,681, 550,679,
	445,674, 440,667, 450,643, 468,616]
const FAR_ARM := [790,488, 765,470, 770,430, 773,394, 757,384, 767,366, 778,340, 800,325, 1140,310, 1290,310, 1290,440, 1160,442, 960,475]
const LEG := [438,672, 550,677, 655,680, 648,705, 626,748, 609,790, 574,868, 526,916, 508,957, 458,982, 434,986, 424,998, 376,993, 357,977, 352,962, 356,945, 350,880, 388,833, 424,793, 440,780, 428,715]
const FAR_LEG := [650,680, 735,662, 750,662, 768,680, 805,725, 862,790, 866,812, 856,880, 864,915, 838,957, 835,978, 822,985, 822,990, 783,998, 780,1008, 725,1008, 726,995, 718,982, 692,962, 696,935, 678,897, 696,870,
	693,852, 668,842, 609,790, 626,748, 648,705]
const SHOE := [325,962, 336,942, 354,942, 357,977, 376,993, 390,989, 424,994, 436,988, 440,1010, 428,1060, 475,1100, 475,1145, 350,1145, 275,1050, 280,1015]
const FAR_SHOE := [712,1035, 718,1003, 728,1002, 780,1007, 783,996, 826,985, 840,1000, 838,1022, 905,1068, 968,1098, 968,1148, 698,1148, 698,1095, 712,1060]
const INSIDE := Color8(17, 14, 24)

func _init() -> void:
	dark = Color8(31, 27, 43); lit = Color8(54, 47, 80)
	cloth = 1.12
	start(Rect2(735, 235, 50, 40), "punch.png")
	tone(-0.045, 0.80)
	var head := P(HEAD); var collar := P(COLLAR); var torso := P(TORSO); var arm := P(ARM); var far := P(FAR_ARM); var leg := P(LEG); var far_leg := P(FAR_LEG)
	line = 2.5
	_save("punch_head", head, func(_p, _c): return null)
	_save("punch_hood", collar, func(p: Vector2, c: Color):
		if above(p, P(RIM)): return INK if p.x < 568.0 else INSIDE
		if inside(p, arm): return dark
		return Color(c, 1.0) if c.a > 0.6 else c)
	line = 6.5
	var rim := curve(P(BACK_LINE)); var back := rim + P([700,618, 700,360])
	_save("punch_torso", torso, func(p: Vector2, c: Color):
		if not inside(p, arm): return dark if inside(p, collar) else c
		var d := _line(p, rim)
		if not inside(p, back): return Color.TRANSPARENT if d > 3.5 else INK
		return INK if d < 3.5 else (lit if d > 5.0 and d < 17.0 else dark))
	_save("punch_arm", arm, func(p: Vector2, _c): return INK if _line(p, P(SEAM)) < 2.6 else null, Vector2(500, 440))
	var joint := Vector2(805, 420)
	_save("punch_far_arm", [far, _disc(Vector2(785, 425), 42)], func(p: Vector2, c: Color):
		if inside(p, far): return dark if inside(p, collar) else c
		return dark)
	_save("punch_leg", [leg, _disc(Vector2(530, 695), 78), P([348,935, 432,970, 412,1030, 340,1000])], func(p: Vector2, c: Color):
		if inside(p, leg): return c
		return dark if p.y < 720.0 or p.y > 930.0 else Color.TRANSPARENT)
	_save("punch_far_leg", [far_leg, _disc(Vector2(680, 695), 66), P([727,980, 822,975, 822,1035, 730,1035])], func(p: Vector2, c: Color):
		if inside(p, far_leg): return c
		return dark if p.y < 720.0 or p.y > 970.0 else Color.TRANSPARENT)
	_save("punch_shoe", P(SHOE), func(_p, _c): return null)
	_save("punch_far_shoe", P(FAR_SHOE), func(_p, _c): return null)
	quit()
