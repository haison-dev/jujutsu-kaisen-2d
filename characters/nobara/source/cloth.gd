extends "res://characters/megumi/source/base_cut.gd"
# What all fighting pictures of Nobara share.
const TIGHTS := Color8(57, 43, 43)

func prepare(picture: String) -> void:
	dark = Color8(42, 41, 63)
	lit = Color8(85, 87, 126)
	start(Rect2(), picture)

# The lock behind the neck took the green of the paper.
func hair(c: Color, near: bool) -> Variant:
	if c.h > 0.13 and c.h < 0.5 and c.s > 0.25: return Color.from_hsv(0.06, 0.68, minf(c.v, 0.45), c.a)
	return Color.from_hsv(0.06, 0.68, c.v, c.a) if near and c.h > 0.085 and c.h < 0.5 and c.v < 0.62 else null

func rim_white(c: Color) -> Variant:
	return Color8(196, 192, 198) if c.h < 0.14 and c.s > 0.12 and c.v > 0.3 else null

func tights(p: Vector2, c: Color, seen: PackedVector2Array, skirt: PackedVector2Array) -> Variant:
	return c if inside(p, seen) and not inside(p, skirt) else TIGHTS

func leather(_p: Vector2, c: Color) -> Variant:
	return Color.from_hsv(0.04, 0.35, c.v, c.a) if c.h > 0.085 and c.h < 0.5 and c.s > 0.15 else null

# s holds the outlines by name. size is the thickness of the drawing against the guard.
func pieces(id: String, s: Dictionary, size := 1.0) -> void:
	var collar := P(s.collar)
	var jacket := P(s.torso)
	var arm := P(s.arm)
	var far := P(s.far_arm)
	var skirt := P(s.skirt)
	var leg := P(s.leg)
	var far_leg := P(s.far_leg)
	var seam := P(s.seam)
	var back := curve(P(s.back)) if s.has("back") else PackedVector2Array()
	line = 3.0 / size
	_save(id + "_head", P(s.head), func(p: Vector2, c: Color): return hair(c, p.x > s.lock.x and p.y > s.lock.y))
	_save(id + "_hood", collar, func(p: Vector2, c: Color):
		if inside(p, arm) or s.has("rim") and above(p, P(s.rim)): return dark
		return rim_white(c))
	line = 8.0 / size
	var fill := back + P(s.get("back_fill", []))
	_save(id + "_torso", [jacket, fill] if back else [jacket], func(p: Vector2, c: Color):
		if inside(p, collar): return dark
		if inside(p, jacket) and not inside(p, arm): return c
		if not back or not inside(p, fill): return dark
		var d := _line(p, back) * size
		return INK if d < 4.0 else (lit if d > 6.0 and d < 20.0 else dark))
	_save(id + "_skirt", skirt, func(p: Vector2, _c: Color): return dark if inside(p, jacket) else null)
	_save(id + "_arm", arm, func(p: Vector2, _c: Color): return INK if _line(p, seam) * size < 3.0 else null, s.calm)
	_save(id + "_far_arm", [far, _disc(s.joint, 44.0 / size)], func(p: Vector2, c: Color):
		var lock := c.h > 0.03 and c.h < 0.09 and c.s > 0.55 and p.distance_to(s.joint) < 110.0
		return c if inside(p, far) and not inside(p, collar) and not inside(p, arm) and not lock else dark)
	_save(id + "_leg", [leg] + s.leg_fill, tights.bind(leg, skirt))
	_save(id + "_far_leg", [far_leg] + s.far_leg_fill, tights.bind(far_leg, skirt))
	_save(id + "_shoe", P(s.shoe), leather)
	_save(id + "_far_shoe", P(s.far_shoe), leather)
