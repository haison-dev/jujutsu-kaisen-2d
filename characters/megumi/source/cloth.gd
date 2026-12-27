extends "res://characters/megumi/source/base_cut.gd"
# What the fighting pictures of Megumi share: how a picture falls into its nine pieces and what is painted where one covered another.
const INSIDE := Color8(17, 14, 24)

func prepare(picture: String, eye: Rect2) -> void:
	dark = Color8(31, 27, 43); lit = Color8(54, 47, 80)
	cloth = 1.12
	start(eye, picture)

# s holds the outlines by name. size is the thickness of the drawing against the guard.
func pieces(id: String, s: Dictionary, size := 1.0) -> void:
	var collar := P(s.collar); var torso := P(s.torso); var arm := P(s.arm); var far := P(s.far_arm); var leg := P(s.leg); var far_leg := P(s.far_leg)
	var rim := P(s.rim); var seam := P(s.seam); var back := curve(P(s.back))
	line = 3.0 / size
	_save(id + "_head", P(s.head), func(_p, _c): return null)
	_save(id + "_hood", collar, func(p: Vector2, c: Color):
		if above(p, rim): return INK if p.x < rim[0].x + 3.0 else INSIDE
		if inside(p, arm): return dark
		return Color(c, 1.0) if c.a > 0.6 else c)
	line = 8.0 / size
	var fill := back + P(s.back_fill)
	_save(id + "_torso", [torso, fill], func(p: Vector2, c: Color):
		if inside(p, collar): return dark
		if inside(p, torso) and not inside(p, arm): return c
		var d := _line(p, back) * size
		if not inside(p, fill): return dark
		return INK if d < 4.0 else (lit if d > 6.0 and d < 20.0 else dark))
	_save(id + "_arm", arm, func(p: Vector2, _c): return INK if _line(p, seam) * size < 3.0 else null, s.calm)
	_save(id + "_far_arm", [far, _disc(s.joint, 46.0 / size)], func(p: Vector2, c: Color):
		if s.get("sleeve", false) and c.h < 0.14 and c.s > 0.15 and c.v > 0.3: return INSIDE # The hand is on the near arm.
		return c if inside(p, far) and not inside(p, collar) and not inside(p, arm) else dark)
	_save(id + "_leg", [leg] + s.leg_fill, patch.bind(leg, dark))
	_save(id + "_far_leg", [far_leg] + s.far_leg_fill, patch.bind(far_leg, dark))
	_save(id + "_shoe", P(s.shoe), func(_p, _c): return null)
	_save(id + "_far_shoe", P(s.far_shoe), func(_p, _c): return null)
