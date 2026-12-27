extends "res://characters/megumi/source/base_cut.gd"
# Cuts run.png, one continuous picture, into large pieces that keep its coordinates. The body is drawn over Yuji's run,
# so sleeves, jacket, trousers and boots follow his cut. Only the head and the standing collar have their own.
const HEAD := [630,-5, 1105,-5, 1105,330, 985,345, 968,372, 952,402, 930,404, 905,399, 893,393, 880,385, 868,377, 866,387, 850,379,
	800,350, 777,337, 750,321, 743,299, 722,294, 716,282, 680,275, 630,240]
const COLLAR := [683,300, 686,290, 694,287, 744,300, 800,300, 868,350, 890,392, 903,404, 906,412, 899,422, 885,432, 872,446, 862,454, 850,456,
	835,454, 810,443, 780,421, 750,393, 725,371, 702,349, 687,337, 683,328]
const RIM := [694,293, 750,324, 800,352, 850,380, 885,402, 899,408]
# The back of the jacket, seen when the near arm swings forward.
const BACK_LINE := [686,326, 655,320, 618,320, 580,328, 550,347, 530,380, 521,415, 521,448, 527,480]
const INSIDE := Color8(17, 14, 24)

func _init() -> void:
	zoom = 1.0085; move = Vector2(14.5, 25.5)
	dark = Color8(31, 27, 43); lit = Color8(54, 47, 80)
	cloth = 1.12
	start(Rect2(958, 285, 20, 40))
	# The painter left a hole in the far eye.
	for y in range(285, 325):
		for x in range(958, 978):
			var c := src.get_pixel(x, y)
			if c.g - maxf(c.r, c.b) > 0.12: src.set_pixel(x, y, Color8(34, 92, 86))
	var head := P(HEAD); var collar := P(COLLAR)
	line = 3.0
	_save("run_head", head, func(_p, _c): return null)
	_save("run_hood", collar, func(p: Vector2, c: Color):
		var above := _line(p, P(RIM)) > 0.0 and _over(p)
		if above: return INK if _line(p, P([694,289, 744,300])) < 3.0 else INSIDE
		return Color(c, 1.0) if c.a > 0.6 else c)
	line = 8.0
	var torso := T(Yuji.TORSO); var back := P(BACK_LINE + [600,476, 655,440, 690,380]); var hem := T(Yuji.HEM); var leg := T(Yuji.LEG); var far := T(Yuji.FAR_ARM)
	_save("run_torso", [torso, back], func(p: Vector2, c: Color):
		if inside(p, hem): return INK if _line(p, T([500,650, 600,649, 688,629, 706,604])) < 4.0 else dark
		if inside(p, torso) and not inside(p, head) and not inside(p, collar): return c
		if inside(p, torso) and not inside(p, back): return dark
		var d := _line(p, P(BACK_LINE))
		return INK if d < 4.0 else (lit if d > 6.0 and d < 20.0 else dark))
	_save("run_arm", T(Yuji.ARM), func(p: Vector2, _c):
		return INK if _line(p, T([606,296, 612,310, 620,340, 616,380, 602,412, 582,440])) < 3.5 else null, T([556,362])[0])
	var joint := T([838,440])[0]
	_save("run_far_arm", [far, _disc(joint, 50)], func(p: Vector2, c: Color):
		if inside(p, far): return dark if inside(p, collar) else c
		return INK if p.distance_to(joint) > 44 else dark)
	var hip := T([520,705])[0]; var top := T(Yuji.THIGH_TOP)
	_save("run_leg", [leg, _disc(hip, 107), top], func(p: Vector2, c: Color):
		if inside(p, leg): return INK if _line(p, T([833,943, 862,929, 902,898, 937,874, 988,849])) < 4.5 else c
		if inside(p, top): return INK if _line(p, T([500,602, 520,600, 612,601, 714,607])) < 5.0 else lit
		if p.y > hip.y - 15.0 or p.x > hip.x + 120.0: return Color.TRANSPARENT
		return INK if p.distance_to(hip) > 100.0 else dark)
	var foot := T(Yuji.FOOT)
	_save("run_foot", [foot, T(Yuji.SOCK)], func(p: Vector2, c: Color):
		if inside(p, foot): return c
		return INK if minf(_line(p, T([845,885, 902,958])), _line(p, T([925,835, 969,905]))) < 4.0 else Color8(38, 33, 41))
	quit()

# Above the rim of the collar only its dark inside shows, behind the neck.
func _over(p: Vector2) -> bool:
	var rim := P(RIM)
	for i in rim.size() - 1:
		if p.x >= rim[i].x and p.x < rim[i + 1].x: return p.y < lerpf(rim[i].y, rim[i + 1].y, inverse_lerp(rim[i].x, rim[i + 1].x, p.x)) - 4.0
	return p.x >= rim[-1].x and p.y < rim[-1].y - 6.0
