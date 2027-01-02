extends "res://characters/nobara/source/cloth.gd"
# Cuts strike.png: the hammer has just met the nail. The nail itself flies as an effect and is left out.
const HEAD := [555,10, 940,10, 940,240, 892,272, 874,304, 858,311, 846,308, 824,299, 819,310, 811,310, 803,298, 796,294, 786,298, 770,291, 740,275, 712,262, 688,251, 682,262, 664,274, 650,268, 625,262, 600,252, 555,250]
const COLLAR := [662,291, 680,257, 691,249, 715,261, 745,276, 775,293, 790,297, 802,297, 803,313, 790,321, 760,320, 712,304, 690,297]
const SEAM := [715,303, 690,318, 668,340, 658,365, 662,395, 685,423]
const ARM := [715,303, 760,317, 795,315, 820,320, 838,327, 960,320, 1130,330, 1135,200, 1290,200, 1332,255, 1332,325, 1300,330, 1300,500, 1190,500, 1180,447, 1115,458, 960,443, 810,430, 740,427, 685,423, 662,395, 658,365, 668,340, 690,318]
const JACKET := [660,283, 690,300, 750,318, 800,312, 818,330, 822,432, 806,468, 766,503, 750,541, 737,547, 733,580, 702,598, 655,593, 610,581, 582,572, 562,576, 546,595, 478,579, 476,562, 508,494, 535,486, 563,493, 577,486, 554,462,
	583,430, 585,405, 598,360, 625,313]
const SKIRT := [540,570, 580,568, 660,585, 700,590, 726,575, 750,566, 780,571, 850,569, 920,579, 954,592, 950,597, 925,598, 890,631, 850,696, 840,712, 890,706, 850,743, 800,788, 748,801, 743,821, 695,838, 596,831, 586,855, 540,847, 487,823, 473,832,
	421,804, 416,796, 380,766, 350,729, 330,731, 308,668, 390,640, 407,613, 460,598, 480,578]
const LEG := [328,729, 350,728, 380,766, 420,800, 425,803, 330,827, 250,850, 185,882, 172,892, 160,884, 135,887, 118,868, 115,850, 132,832, 200,783, 270,738]
const THIGH := [540,600, 660,640, 570,770, 425,803, 328,729, 420,660]
const FAR_LEG := [850,698, 890,631, 925,597, 955,593, 980,625, 993,655, 1002,715, 1035,800, 1072,882, 1062,892, 1040,912, 1010,914, 988,904, 986,890, 972,858, 926,800, 902,752, 891,707]
const FAR_THIGH := [600,590, 760,580, 945,592, 930,640, 895,706, 700,720, 600,680]
const SHOE := [100,850, 118,834, 128,838, 119,868, 136,886, 160,880, 185,888, 185,930, 222,960, 222,1006, 100,1006, 35,950, 35,925, 62,890]
const FAR_SHOE := [982,945, 988,908, 1000,905, 1035,914, 1062,892, 1080,882, 1085,865, 1112,862, 1150,905, 1160,930, 1230,950, 1230,1006, 980,1006]
const FAR_ARM := [658,281, 620,285, 600,289, 575,298, 560,304, 543,314, 530,300, 572,275, 568,168, 480,162, 425,200, 410,275, 380,285, 350,400, 362,432, 440,438, 586,408, 600,360, 625,314]

func _init() -> void:
	prepare("strike.png")
	var head := P(HEAD)
	var collar := P(COLLAR)
	var jacket := P(JACKET)
	var arm := P(ARM)
	var far := P(FAR_ARM)
	var leg := P(LEG)
	var far_leg := P(FAR_LEG)
	line = 2.5
	_save("strike_head", head, func(p: Vector2, c: Color): return hair(c, p.x > 795.0 and p.y > 288.0))
	_save("strike_hood", collar, func(p: Vector2, c: Color):
		if inside(p, arm): return dark
		return rim_white(c))
	line = 6.7
	_save("strike_torso", jacket, func(p: Vector2, _c: Color):
		return dark if inside(p, collar) or inside(p, arm) else null)
	_save("strike_skirt", P(SKIRT), func(p: Vector2, _c: Color): return dark if inside(p, jacket) else null)
	_save("strike_arm", arm, func(p: Vector2, _c: Color): return INK if _line(p, P(SEAM)) < 2.6 else null, Vector2(705, 365))
	_save("strike_far_arm", [far, _disc(Vector2(635, 350), 42)], func(p: Vector2, c: Color):
		if c.h > 0.12 and c.h < 0.5 and c.s > 0.15: return INK # Paper between the fingers.
		return c if inside(p, far) and not (c.h > 0.03 and c.h < 0.09 and c.s > 0.55 and p.x > 575.0) else dark)
	_save("strike_leg", [leg, P(THIGH), P([120,838, 185,880, 165,915, 112,880])], tights.bind(leg, P(SKIRT)))
	_save("strike_far_leg", [far_leg, P(FAR_THIGH), P([988,885, 1066,885, 1064,930, 995,930])], tights.bind(far_leg, P(SKIRT)))
	_save("strike_shoe", P(SHOE), leather)
	_save("strike_far_shoe", P(FAR_SHOE), leather)
	_save("strike_nail", P([1333,266, 1484,266, 1484,316, 1333,316]), func(_p: Vector2, _c: Color): return null)
	quit()
