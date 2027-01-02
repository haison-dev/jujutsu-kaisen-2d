extends RefCounted

# Draw through the boss's existing ground layer. Its next redraw also clears the
# entire effect on death, transfer, timeout or revival, even off camera.
const Domain := preload("res://characters/enemies/story/boss_domain.gd")
const Brush := preload("res://characters/enemies/story/boss_fx.gd")
const HEIGHT := 720.0
const SIDES := [-1.0, 1.0]
const LIGHT := {
	&"sukuna": [Color("240514"), Color("fa2937")],
	&"todo": [Color("33152b"), Color("ff952d")],
	&"toji": [Color("06142b"), Color("78caff")],
	&"hanami": [Color("062c29"), Color("bfe654")],
	&"mahito": [Color("180e2c"), Color("b359ff")],
}

static func paint(canvas: Brush, effect: Domain) -> void:
	if not effect.running: return
	var fade := smoothstep(0.0, 0.78, effect.phase_progress) if effect.phase == Domain.Phase.WINDUP else 1.0
	if effect.phase == Domain.Phase.RECOVERY: fade = 1.0 - smoothstep(0.0, 0.88, effect.phase_progress)
	if fade <= 0.0: return
	var size := canvas.get_viewport_rect().size
	var width := HEIGHT * size.aspect()
	var basis := canvas.get_global_transform_with_canvas().affine_inverse().scaled_local(Vector2.ONE * (size.y / HEIGHT))
	canvas.draw_set_transform_matrix(basis)
	var pulse := 1.0 - smoothstep(0.0, 0.48, effect.pulse_age)
	var light: Array = LIGHT[effect.who]
	var tint: Color = Brush.COLORS[effect.who][0]
	canvas.draw_rect(Rect2(-2, -2, width + 4, HEIGHT + 4), Color(light[0], fade * 0.69))
	canvas.glow(Vector2(width * 0.5, 146), Vector2(width * 0.61, 350), light[1], fade * (0.38 + pulse * 0.18))
	canvas.glow(Vector2(width * 0.5, 650), Vector2(width * 0.75, 260), light[1], fade * (0.09 + pulse * 0.22))
	match effect.who:
		&"sukuna": _shrine(canvas, basis, width, effect.age, fade, pulse, tint)
		&"todo": _clap(canvas, basis, width, effect.age, fade, pulse, tint)
		&"toji": _armory(canvas, basis, width, effect.age, fade, pulse, tint)
		&"hanami": _grove(canvas, basis, width, effect.age, fade, pulse, tint)
		&"mahito": _seams(canvas, basis, width, effect.age, fade, pulse, tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

# A gabled roof rising through the red haze. The bright slashes cross the
# whole field, separate from the smaller, world-space cuts on the victim.
static var _eaves := PackedVector2Array([
	Vector2(-216, -8), Vector2(-150, 3), Vector2(-79, -13), Vector2(-44, -31), Vector2(-37, -40),
	Vector2(37, -40), Vector2(44, -31), Vector2(79, -13), Vector2(150, 3), Vector2(216, -8),
	Vector2(186, 15), Vector2(139, 25), Vector2(0, 21), Vector2(-139, 25), Vector2(-186, 15)])
static var _fang := PackedVector2Array([Vector2(-8, 0), Vector2(8, 0), Vector2(6, 17), Vector2(0, 28), Vector2(-4, 11)])

static func _shrine(c: Brush, basis: Transform2D, w: float, t: float, fade: float, pulse: float, tint: Color) -> void:
	var altar := Vector2(w * 0.5, 140 + (1.0 - fade) * 58.0)
	var dark := Color("1e0914", 0.87 * fade)
	var rim := Color("fd7662", 0.65 * fade)
	c.glow(altar, Vector2(390, 202), tint, 0.47 * fade)
	c.draw_circle(altar, 97 + pulse * 5, Color("ff694b", 0.40 * fade), true, -1, true)
	c.draw_arc(altar, 104 + pulse * 13, 0, TAU, 80, rim, 1.6, true)
	for side: float in SIDES:
		for j in 3:
			var x := side * (230 + 128 * j + 23 * j * j)
			var post := altar + Vector2(x, 62 - 22 * j)
			var span := 40 + 15.0 * j
			var foot := 55 + 22.0 * j
			for sign_x: float in SIDES:
				var top := post + Vector2(span * sign_x, -5)
				var base := post + Vector2((span + 6) * sign_x, foot)
				c.draw_line(top, base, dark, 9 + 3 * j, true)
				c.draw_line(top + Vector2.RIGHT * 3, base + Vector2.RIGHT * 3, rim, 1.4, true)
				c.draw_line(base, base + Vector2.UP * 17, dark, 16 + 3 * j, true)
			var beam := Vector2(span * 1.5, -4)
			c.draw_line(post - beam.abs(), post + beam, dark, 12 + 3 * j, true)
			c.draw_line(post - Vector2(span + 12, -12), post + Vector2(span + 12, 12), dark, 6.0, true)
			c.draw_line(post, post + Vector2(0, 19), dark, 9, true)
			c.streak(post - Vector2(span * 1.72, 20), post + Vector2(span * 1.72, -20), -10, 4, tint, 0.76 * fade)
	for i in 4:
		var ledge := altar + Vector2(-130 - i * 14, 98 + i * 6)
		c.draw_rect(Rect2(ledge, Vector2(260 + i * 28, 6)), dark)
		c.draw_line(ledge, ledge + Vector2(260 + i * 28, 0), rim, 1.1, true)
	c.draw_set_transform_matrix(basis.translated_local(altar))
	c.draw_rect(Rect2(-99, 8, 198, 93), dark)
	c.draw_rect(Rect2(-143, 4, 286, 24), dark)
	for side: float in SIDES:
		for i in 3:
			var x := side * (95 + i * 15)
			c.draw_rect(Rect2(x - 5, 18, 11, 82), dark)
			c.draw_line(Vector2(x, 31), Vector2(x, 91), rim, 1.8, true)
		var horn := Vector2(side * 66, -5)
		_ribbon(c, horn, horn + Vector2(7 * side, -51), horn + Vector2(58 * side, -47), horn + Vector2(66 * side, -91), 19, 0.8, dark)
		c.streak(horn, horn + Vector2(69 * side, -91), side * 8, 5, tint, 0.78 * fade)
		c.draw_arc(Vector2(61 * side, 49), 27, 0, PI, 26, rim, 3.2, true)
		c.draw_arc(Vector2(61 * side, 49), 21, 0, PI, 26, dark, 7, true)
	c.draw_colored_polygon(_eaves, dark)
	c.draw_polyline(_eaves, rim, 1.8, true)
	c.draw_set_transform_matrix(basis.translated_local(altar + Vector2(0, -21)).scaled_local(Vector2(0.67, 0.77)))
	c.draw_colored_polygon(_eaves, dark)
	c.draw_polyline(_eaves, rim, 1.7, true)
	c.draw_circle(Vector2(0, -3), 12, rim, true, -1, true)
	c.draw_circle(Vector2(0, -3), 9, dark, true, -1, true)
	for i in 11:
		var point := altar + Vector2((i - 5) * 16, 26 + absf(i - 5) * 1.3)
		c.draw_set_transform_matrix(basis.translated_local(point).scaled_local(Vector2(1, 0.45 + 0.15 * (i % 3) + 0.38 * pulse)))
		c.draw_colored_polygon(_fang, Color("ffc295", 0.61 * fade))
		c.draw_set_transform_matrix(basis.translated_local(altar + Vector2((i - 5) * 16, 95)).scaled_local(Vector2(0.93, -0.37 - (i % 2) * 0.16)))
		c.draw_colored_polygon(_fang, Color("ff977e", 0.47 * fade))
	c.draw_set_transform_matrix(basis)
	for i in 21:
		var drift := fposmod(0.23 * t + i * 0.17, 1.0)
		var spot := Vector2(w * fposmod(0.7548 * i, 1.0), 268.0 + drift * 61)
		c.streak(spot - Vector2(90, 0), spot + Vector2(90, 0), 2, 3.4, tint, 0.55 * sin(PI * drift) * fade)
	for i in 38:
		var rise := fposmod(0.21 * t + i * 0.38197, 1.0)
		var ember := Vector2(fposmod(i * 0.75488, 1.0) * w + sin(5 * rise + i) * 56, (1.0 - rise) * HEIGHT)
		var alpha := sin(rise * PI) * fade
		c.glow(ember, Vector2(10, 21), tint, alpha * 0.53)
		c.draw_line(ember, ember + Vector2(2, -4 - i % 9), Color("ffb873", alpha), 1.8, true)
	for i in 9:
		var y := (i - 2) * 156.0 + 62 * sin(t + i)
		var h := 197.0 if i % 2 else -306.0
		c.streak(Vector2(-110, y - h), Vector2(w + 110, y + h), (i - 4) * 2.0,
			2 + 11.0 * pulse, tint, (0.17 + 0.6 * pulse) * fade)

# Two pressure fronts travel in opposite directions before a single clap.
static func _clap(c: Brush, basis: Transform2D, w: float, t: float, fade: float, pulse: float, tint: Color) -> void:
	var mid := Vector2(w * 0.5, 342)
	for side: float in SIDES:
		var hub := mid + Vector2(side * (w * 0.34 + 74 * (1.0 - fade) - 30 * pulse), side * sin(t * 4.3) * 45)
		c.glow(hub, Vector2(235, 280), tint, 0.46 * fade)
		for i in 4:
			var u := fposmod(t * 0.72 + i * 0.25, 1.0)
			var radii := Vector2(0.64, 1.0) * (72.0 + 336.0 * u)
			var alpha := sin(PI * u) * fade
			c.crescent(hub, radii, side * (t * 2.1 + i * 1.85), 5.1, 6 + 9 * pulse, tint, alpha * 0.76)
			c.crescent(hub, radii * 0.94, -side * (t * 3.4 + i), 2.2, 2.7, tint, alpha * 0.82)
		for i in 16:
			var u := fposmod(t * 0.8 + i * 0.382, 1.0)
			var ray := Vector2.from_angle(i * 2.4 + t * 0.4)
			var p := hub + ray * (46.0 + u * 260.0)
			c.streak(p, p + ray * (37 + pulse * 84), 4 * side, 3 + i % 5, tint, sin(PI * u) * fade)
		var reach := w * 0.37
		for i in 3:
			var from := mid + Vector2(-reach * side, side * (42 + i * 48))
			var to := mid + Vector2(reach * side, -side * (42 + i * 48))
			c.streak(from, to, 83 * side * cos(t * 5 + i), 3 + 9 * pulse, tint, fade * (0.36 + pulse * 0.45))
		var turn := (0.14 + sin(t * 3.7) * 0.075) * side
		c.draw_set_transform_matrix(basis * Transform2D(turn, Vector2(-side, 1), 0, hub))
		_clapping_palm(c, tint, fade)
		c.draw_set_transform_matrix(basis)
	if pulse > 0.0: c.crescent(mid, Vector2(w, 560) * (1.0 - pulse * 0.9), t, TAU, 25, tint, pulse * fade)

static var _palm := _smooth_outline([
	Vector2(-350, 364), Vector2(-103, 151), Vector2(-57, 76), Vector2(-51, 42), Vector2(-51, -10),
	Vector2(-40, -78), Vector2(-36, -92), Vector2(-22, -91), Vector2(-26, -34),
	Vector2(-14, -117), Vector2(-10, -135), Vector2(4, -135), Vector2(0, -35),
	Vector2(13, -151), Vector2(29, -151), Vector2(26, -121), Vector2(22, -36),
	Vector2(35, -127), Vector2(50, -127), Vector2(45, -30), Vector2(36, 12),
	Vector2(62, -30), Vector2(77, -38), Vector2(84, -30), Vector2(64, -4), Vector2(51, 35),
	Vector2(-1, 87), Vector2(-24, 155), Vector2(-112, 323), Vector2(-180, 465)])

static func _clapping_palm(c: Brush, tint: Color, fade: float) -> void:
	var light := Color(tint, fade * 0.83)
	c.draw_colored_polygon(_palm, Color("602534", fade * 0.88))
	c.draw_polyline(_palm, light, 2.1, true)
	c.streak(Vector2(-187, 340), Vector2(-20, 91), -39, 18, tint, fade * 0.44)
	c.streak(Vector2(-45, 77), Vector2(34, -14), -15, 5, tint, fade * 0.95)
	c.streak(Vector2(-43, -9), Vector2(18, 49), 12, 3.5, tint, fade * 0.68)
	c.draw_arc(Vector2(24, 73), 45, -PI + 0.12, -1.55, 21, light, 1.6, true)
	for i in 4:
		var knuckle := Vector2(-35 + 22 * i, -41 - 8 * sin(i))
		for j in 2:
			c.draw_line(knuckle, knuckle + Vector2(10, 2), light, 1.4, true)
			knuckle += Vector2(4, -26)

# Steel links swing at different depths. The hook and the blade are facets
# of the same tool so the glint stays attached as the angle changes.
static var _blade := PackedVector2Array([
	Vector2(-15, 2), Vector2(-16, -104), Vector2(-34, -109), Vector2(-36, -158),
	Vector2(-25, -176), Vector2(-24, -132), Vector2(-8, -132), Vector2(-6, -205),
	Vector2(14, -180), Vector2(17, -15), Vector2(27, -10), Vector2(27, 2)])
static var _facet := PackedVector2Array([Vector2(-5, -194), Vector2(10, -175), Vector2(11, -14), Vector2(0, -28)])

static func _armory(c: Brush, basis: Transform2D, w: float, t: float, fade: float, pulse: float, tint: Color) -> void:
	var steel := Color("9ac7e1", fade * 0.75)
	var dark := Color("08152b", fade * 0.91)
	for i in 16:
		var y := fposmod(i * 167.0 + t * (39 + i % 5 * 19), 1100.0) - 160
		var offset := 162.0 if i % 3 else -235.0
		var streak := Vector2(-40, y + offset)
		c.streak(streak, Vector2(w + 60, y - offset), 0, (1.0 + 2 * (i % 4)) * (1 + 2 * pulse), tint, fade * (0.22 + 0.49 * pulse))
	for side: float in SIDES:
		var swing := sin(t * 2.8 + side) * 0.18
		var grip := Vector2(w * (0.5 + side * 0.34), 392 + side * swing * 310 + 84 * (1.0 - fade))
		var tilt := -side * (0.78 + pulse * 0.56) + swing
		var chain := grip + Vector2(0, 121).rotated(tilt)
		var tail := Vector2(w * (0.5 + side * 0.54), 56 + 69 * cos(t * 2.4))
		var arc := chain.lerp(tail, 0.46) + Vector2(-140 * side, 39 + 75 * swing)
		var links := maxi(3, roundi((chain.distance_to(arc) + arc.distance_to(tail)) / 23.0))
		for i in links:
			var u := float(i) / (links - 1)
			var p := chain.lerp(arc, u).lerp(arc.lerp(tail, u), u)
			var axis := (arc - chain).lerp(tail - arc, u).angle()
			var thickness := 0.23 if i % 2 else 0.57
			c.draw_set_transform_matrix(basis * Transform2D(axis, Vector2(1, thickness), 0, p))
			c.draw_arc(Vector2.ZERO, 15, 0, TAU, 16, dark, 7, true)
			c.draw_arc(Vector2.ZERO, 15, -2.4, 1.4, 12, steel, 3.4, true)
		c.draw_set_transform_matrix(basis * Transform2D(tilt, Vector2(side, 1), 0, grip))
		c.glow(Vector2(0, -90), Vector2(103, 202), tint, fade * (0.22 + pulse * 0.15))
		c.draw_rect(Rect2(-11, 0, 22, 112), dark)
		for i in 8: c.draw_line(Vector2(-11, 8 + 12 * i), Vector2(11, 15 + 12 * i), steel, 3, true)
		c.draw_colored_polygon(_blade, dark)
		c.draw_colored_polygon(_facet, steel)
		c.draw_polyline(_blade, Color(tint, fade), 2.5, true)
		c.draw_rect(Rect2(-24, -2, 49, 9), steel)
		var glint := Vector2(13, -154 + 116 * fposmod(t * 1.5, 1.0))
		c.glow(glint, Vector2.ONE * 82, tint, 0.64 * fade)
		for i in 3:
			var ray := Vector2.from_angle(i * 1.05 + 0.36) * (31 + 15 * pulse)
			c.streak(glint - ray, glint + ray, 0, 6, tint, fade)
		c.draw_set_transform_matrix(basis)

# A pair of living roots split into thorns at each bend. Loose leaves roll
# through the clearing at different speeds and catch the light on each beat.
static func _grove(c: Brush, basis: Transform2D, w: float, t: float, fade: float, pulse: float, tint: Color) -> void:
	var root := Color("211b19", 0.92 * fade)
	var sap := Color("9cbb54", 0.82 * fade)
	for i in 9:
		var x := w * (i * 0.14 + 0.07) + sin(t * 0.7 + i) * 56
		c.streak(Vector2(x, -90), Vector2(x - 240, 628), 1, 46 + 17 * (i % 4), tint, 0.08 * fade)
	for side: float in SIDES:
		for i in 3:
			var height := 6 + i * 340.0
			var start := Vector2(w * (0.5 + side * 0.55), height)
			var drift := 32 * sin(1.82 * t + i + side)
			var tip := start + Vector2(-side * (w * (0.37 - 0.061 * i) + 49 * pulse) * (0.68 + fade * 0.32), 52 + drift)
			var fork := start.lerp(tip, 0.33) + Vector2(0, drift + 133 * cos(i * 2.44))
			var knot := start.lerp(tip, 0.67) + Vector2(0, drift - 106 * cos(i * 2.44))
			_ribbon(c, start, fork, knot, tip, 47, 3, root)
			_ribbon(c, start + Vector2(0, 18), fork, knot + Vector2(0, -9), tip, 18, 1.4, Color("65432a", fade * 0.84))
			_ribbon(c, start + Vector2(0, 26), fork, knot, tip, 4.5, 0.9, sap)
			for j in 4:
				var u := 0.24 + j * 0.178
				var anchor := start.bezier_interpolate(fork, knot, tip, u)
				var ray := start.bezier_derivative(fork, knot, tip, u).normalized()
				var branch := ray.orthogonal() * (1 if j % 2 else -1) * (89 - 12 * j + 22 * pulse)
				var thorn := anchor + ray * 56 + branch
				_ribbon(c, anchor, anchor + branch * 0.84, thorn - ray * 32, thorn, 17 - 3 * j, 0.4, root)
				c.streak(anchor, thorn, side * (25 if j % 2 else -25), 4, tint, 0.53 * fade)
				if j % 2:
					c.draw_set_transform_matrix(basis.translated_local(thorn).rotated_local(t * 0.5 + i))
					_blossom(c, 6 + pulse * 4, fade, tint)
					c.draw_set_transform_matrix(basis)
			c.draw_set_transform_matrix(basis.translated_local(tip).rotated_local(t * 0.5 + i))
			_blossom(c, 11 + pulse * 7, fade, tint)
			c.draw_set_transform_matrix(basis)
	for i in 40:
		var fall := fposmod(t * (0.17 + 0.044 * (i % 4)) + i * 0.638, 1.0)
		var p := Vector2(w * fposmod(i * 0.75488, 1.0) + sin(t * 1.7 + i) * 60, fall * 800 - 40)
		var axis := Vector2.from_angle(i * 2.4 + t * 2.1) * (7.0 + i % 9)
		var span := 3.5 + 3 * sin(t * 4 + i)
		c.streak(p - axis, p + axis, 3.0, span, tint, fade * sin(fall * PI))

const SEGMENTS := 16
static var _strip := PackedVector2Array()
static var _indices := PackedInt32Array()
static var _color := PackedColorArray([Color.WHITE])

static func _ribbon(c: Brush, a: Vector2, b: Vector2, d: Vector2, end: Vector2, start_width: float, end_width: float, color: Color) -> void:
	# A thick root can fold over itself. Triangulate adjacent sections directly.
	if _strip.is_empty():
		_strip.resize(2 * (SEGMENTS + 1))
		for i in SEGMENTS:
			var j := _strip.size() - i - 1
			_indices.append_array([i, j, i + 1, i + 1, j, j - 1])
	for i in SEGMENTS + 1:
		var u := float(i) / SEGMENTS
		var p := a.bezier_interpolate(b, d, end, u)
		var n := a.bezier_derivative(b, d, end, u).normalized().orthogonal() * lerpf(start_width, end_width, u)
		_strip[i] = p - n
		_strip[-i - 1] = p + n
	_color[0] = color
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _indices, _strip, _color)

static func _blossom(c: Brush, radius: float, fade: float, tint: Color) -> void:
	c.glow(Vector2.ZERO, Vector2.ONE * radius * 4, tint, 0.33 * fade)
	for i in 6:
		var petal := Vector2.from_angle(i * TAU / 6) * radius
		c.draw_circle(petal, radius * 0.69, Color("f9d2ba", fade * 0.87), true, -1, true)
		c.draw_line(petal, petal * 0.42, Color("d56570", fade * 0.91), 3, true)
	c.draw_circle(Vector2.ZERO, radius * 0.42, Color(tint, fade), true, -1, true)

# Reaching shadows fold in from the edges as the seams tighten.
static func _seams(c: Brush, basis: Transform2D, w: float, t: float, fade: float, pulse: float, tint: Color) -> void:
	for side: float in SIDES:
		var previous := Vector2.ZERO
		for i in 56:
			var u := i / 55.0
			var p := Vector2(w * u, 360 + side * (246 + sin(u * TAU + t * 2.1) * 65 - pulse * 53))
			if i > 0:
				var stitch := p.direction_to(previous).orthogonal().rotated(0.26) * (12 + 6 * pulse)
				c.draw_line(previous, p, Color("10061c", fade), 9, true)
				c.draw_line(p - stitch, p + stitch, Color(tint, 0.79 * fade), 2, true)
			previous = p
		for i in 5:
			var u := i * 0.25
			var size := 135 + (i % 3) * 42.0 + pulse * 20
			var sway := sin(t * 3.8 + 1.78 * i + side)
			var palm := Vector2(w * (0.5 + side * (0.48 - 0.07 * fade)), 60 + u * 584 + sway * 28)
			var turn := side * ((u - 0.5) * 1.8 + sway * 0.17)
			c.draw_set_transform_matrix(basis * Transform2D(turn, Vector2(-side, 1) * size, 0, palm))
			c.glow(Vector2.ZERO, Vector2(1.3, 0.94), tint, (0.34 + pulse * 0.26) * fade)
			c.draw_colored_polygon(_hand, Color("1c0d2b", 0.87 * fade))
			c.draw_polyline(_hand, Color(tint, 0.6 * fade), 2.0 / size, true)
			c.draw_arc(Vector2(-0.05, 0.07), 0.19, -2.8, -0.3, 18, Color(tint, 0.54 * fade), 2.4 / size, true)
			c.draw_arc(Vector2(0.16, -0.08), 0.27, 1.2, 2.82, 14, Color(tint, 0.45 * fade), 1.6 / size, true)
			for j in 5:
				var knot := Vector2(-0.51 + j * 0.094, 0.12 - j * 0.064)
				c.draw_line(knot, knot + Vector2(0.037, 0.093), Color(tint, 0.7 * fade), 2.2 / size, true)
			c.draw_set_transform_matrix(basis)
	for i in 20:
		var u := fposmod(t * 0.23 + i * 0.376, 1.0)
		var p := Vector2(w * fposmod(i * 0.75488, 1.0) + 45 * sin(i + t), 760 - u * 810)
		var alpha := sin(PI * u) * fade
		c.glow(p, Vector2(30, 56), tint, alpha * 0.46)
		c.streak(p, p + Vector2(sin(i + t * 6) * 15, -46), 8, 7, tint, alpha)

static var _hand := _smooth_outline(Brush.HAND_OUTLINE)

static func _smooth_outline(raw: Array[Vector2]) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i in raw.size():
		var point := raw[i]
		shape.append(point.lerp(raw[i - 1], 0.15))
		shape.append(point.lerp(raw[(i + 1) % raw.size()], 0.15))
	return shape
