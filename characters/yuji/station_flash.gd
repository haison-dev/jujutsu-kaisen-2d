extends RefCounted

# Light stays below the fighters. Only the very thin cut and fingertips use
# the foreground. All angles and offsets are visual, never a collision shape.
const Paint := preload("res://characters/yuji/skill_fx.gd")
const BLUE := Color("0f62ff")
const ICE := Color("a2ffff")
const RED := Color("ff1236")
const INK := Color("1a081f")
const PEACH := Color("ffce97")

static func _bolt(layer: Node2D, start: Vector2, end: Vector2, bend: float, clock: float, width: float, alpha: float, dark: bool) -> void:
	var points := PackedVector2Array([start])
	var normal := start.direction_to(end).orthogonal()
	for j in range(1, 10):
		var u := j * 0.1
		var jag := 11 * sin(j * 4.9 - clock) + 6 * cos(j * 8.1 + clock)
		points.append(start.lerp(end, u) + normal * (bend + jag) * sin(u * PI))
	points.append(end)
	var tint := RED if dark else BLUE
	layer.draw_polyline(points, Color(tint, alpha * 0.22), width * 3.0)
	layer.draw_polyline(points, Color(tint, alpha), width * 1.47)
	layer.draw_polyline(points, Color(INK if dark else ICE, alpha), width * 0.68)
	var fork := points[4] + points[4].direction_to(end).rotated(sin(clock) * 1.08) * 65
	layer.draw_line(points[4], fork, Color(PEACH if dark else Color.WHITE, alpha * 0.91), width * 0.21)

static func _glow(layer: Node2D, halo: Texture2D, at: Vector2, size: Vector2, color: Color) -> void:
	layer.draw_texture_rect(halo, Rect2(at - size, size * 2), false, color)

# Two opposed currents close around the seal. The left arcs stay blue,
# the counter-current changes to red as the fingers come apart.
static func gather(layer: Node2D, halo: Texture2D, hand: Vector2, age: float) -> void:
	var charge := smoothstep(0.0, 1.08, age)
	var flash := smoothstep(0.91, 1.20, age)
	var power := 0.55 + 0.45 * charge
	var spin := age * 16.0
	_glow(layer, halo, hand, Vector2(270, 225), Color(BLUE, power))
	_glow(layer, halo, hand, Vector2(114, 91), Color(Color.WHITE, power))
	_glow(layer, halo, Vector2.ZERO, Vector2(221, 27), Color(ICE, power))
	for side: int in [-1, 1]:
		var dark := side == 1 and age > 0.54
		var tint := RED if dark else BLUE
		var light := PEACH if dark else ICE
		var root := Vector2(123 * side, -112)
		_glow(layer, halo, root, Vector2(153, 234), Color(tint, 0.83 * power))
		for i in 4:
			var wing := Vector2((164 + i * 27) * side, -40 - 88 * i + 17 * cos(spin + i))
			wing.x *= (0.7 + 0.31 * charge)
			var foot := Vector2(43 * side, -4)
			var end := foot.lerp(hand, smoothstep(0.0, 0.57, age)) if i < 3 else hand
			_bolt(layer, wing, end, side * (59 - 36 * i), spin + 2 * i, 4.1 + i * 1.7, power, dark)
		for i in 15:
			var u := fposmod(i * 0.711 + age * 2.21, 1.0)
			var drift := Vector2((62 + i * 11 + 28 * sin(spin * 0.52 + u * 4.2 + i)) * side, -u * 341)
			var trail := drift + Vector2(side * 13, 24 + 35 * u)
			layer.draw_line(trail, drift, Color(light, power * sin(PI * u)), 2 + (i % 4))
	if flash > 0.0:
		_glow(layer, halo, hand, Vector2(480, 65) * flash, Color(Color.WHITE, flash))

# This is an expanding flash, then a wave along the edge of the real field.
# No targets are inferred from its radius.
static func wave(layer: Node2D, halo: Texture2D, extent: Vector2, beat: int, age: float) -> void:
	var last := beat == 5
	var t := clampf(age / (0.78 if last or beat == -1 else 0.54), 0.0, 1.0)
	if t >= 1.0: return
	var fade := 1.0 - smoothstep(0.16, 1.0, t)
	var spread := 1.0 - pow(1.0 - t, 4.4)
	var tint := RED if last else BLUE
	var bright := PEACH if last else ICE
	var size := extent * lerpf(0.19, 1.0, spread)
	_glow(layer, halo, Vector2(0, -82), Vector2(size.x * 1.4, size.y), Color(tint, fade * 0.76))
	var sectors := 16 if beat < 0 or last else 10
	for i in sectors:
		var angle := (i + 0.16 * beat) * TAU / sectors
		var outer := Vector2.from_angle(angle) * size
		var tip := Vector2.from_angle(angle + 0.18) * extent
		var foot := outer * 0.92
		var lift := Vector2.UP * (94.0 + 74.0 * sin(2.7 * i + 4.1 * t))
		if i % 2 == 0:
			_glow(layer, halo, outer + lift * 0.40, Vector2(111, 139), Color(tint, fade))
			_bolt(layer, foot, tip + lift, 18 * sin(angle), i + t * 11, 7.5, fade, last)
		for j in 3:
			var back := Vector2.from_angle(angle + j * 0.10) * size
			var ray := back * (1.0 - t * t * 0.67)
			layer.draw_line(ray, back + lift * 0.35, Color(bright, fade), 2.7 + 1.3 * j)
	layer.draw_set_transform(Vector2.ZERO, 0, size / size.x)
	layer.draw_arc(Vector2.ZERO, size.x, 0, TAU, 96, Color(tint, fade * 0.67), 15)
	layer.draw_arc(Vector2.ZERO, size.x, 0, TAU, 96, Color(bright, fade), 5)
	layer.draw_set_transform(Vector2.ZERO)
	if beat == -1:
		Paint._paint(layer, 4 + mini(3, int(t * 6)), Vector2(0, -97), Vector2(777, 544), fade, t * 1.3)

static func soul(layer: Node2D, halo: Texture2D, point: Vector2, beat: int, age: float) -> void:
	var t := clampf(age / 0.48, 0.0, 1.0)
	if t >= 1.0: return
	var fade := 1.0 - smoothstep(0.29, 1.0, t)
	var side := 1.0 if beat % 2 == 0 else -1.0
	var at := point + Vector2(side * (21 + 63 * smoothstep(0, 0.38, t)), -89 - 62 * t)
	_glow(layer, halo, at, Vector2(134, 173), Color(BLUE, 0.97 * fade))
	_glow(layer, halo, at, Vector2(77, 99), Color(ICE, 0.63 * fade))
	layer.draw_set_transform(at, side * 0.34, Vector2(1 - t * 0.33, 1 + 0.55 * t))
	layer.draw_circle(Vector2(0, -39), 18, Color(ICE, 0.87 * fade))
	layer.draw_colored_polygon([Vector2(-31, 28), Vector2(-33, 2), Vector2(-28, -15), Vector2(-16, -22), Vector2(15, -22), Vector2(32, -12), Vector2(35, 10), Vector2(24, 35), Vector2(18, 6), Vector2(12, 44), Vector2(1, 81), Vector2(-11, 41), Vector2(-16, 3)], Color(ICE, 0.72 * fade))
	layer.draw_set_transform(Vector2.ZERO)
	var axis := Vector2.from_angle(-0.87 * side + 0.075 * beat)
	var cut := at.lerp(point + Vector2.UP * 95, 0.5)
	var span := axis * (150 + 76 * smoothstep(0.0, 0.41, t))
	_bolt(layer, cut - span, cut + span, 6.0, beat + 4.7 * t, 9.1, fade, false)
	layer.draw_line(cut - span, cut + span, Color(Color.WHITE, fade), 4.7)

static func finish(layer: Node2D, halo: Texture2D, point: Vector2, age: float) -> void:
	var t := clampf(age / 0.66, 0.0, 1.0)
	if t >= 1.0: return
	var fade := 1.0 - smoothstep(0.27, 1.0, t)
	var core := point + Vector2.UP * 104
	_glow(layer, halo, core, Vector2(273, 224), Color(RED, fade))
	Paint._paint(layer, 8 + mini(3, int(t * 6)), core, Vector2(611, 539), fade, -0.12)
	for j in 7:
		var end := Vector2.from_angle(j * TAU / 7 + 0.24) * Vector2(232, 198)
		_bolt(layer, core + end * t * t, core + end, 36 * sin(j * 1.8), j + 11 * t, 10.2, fade, true)
		_glow(layer, halo, core + end * 0.62, Vector2(96, 67), Color(RED, fade * 0.62))

static func hit(layer: Node2D, point: Vector2, beat: int, age: float) -> void:
	if age >= 0.20: return
	var at := point + Vector2.UP * 99
	if beat == 5:
		Paint.flash_core(layer, at, age / 0.20)
		return
	var side := 1.0 if beat % 2 == 0 else -1.0
	var cut := Vector2.from_angle(-0.87 * side + 0.075 * beat) * 99.0
	var fade := 1.0 - smoothstep(0.08, 0.20, age)
	layer.draw_line(at - cut, at + cut, Color(BLUE, 0.76 * fade), 5.3)
	layer.draw_line(at - cut, at + cut, Color(Color.WHITE, fade), 2.1)
