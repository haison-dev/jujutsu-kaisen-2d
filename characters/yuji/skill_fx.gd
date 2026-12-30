extends RefCounted

# Each row is a four-cel sequence. Anchors are local pixels in the artwork:
# nose of the plume, eye of the vortex, lightning origin, then ground line.
const SHEET := preload("res://characters/yuji/skill_bursts.png")
const CELL := Vector2(313, 313)
const OFFSETS := [0, 313, 627, 940]
const ANCHORS := [
	Vector2(260,174), Vector2(250,167), Vector2(260,169), Vector2(236,164),
	Vector2(132,182), Vector2(137,165), Vector2(154,164), Vector2(155,160),
	Vector2(159,163), Vector2(157,161), Vector2(153,163), Vector2(156,160),
	Vector2(153,268), Vector2(156,268), Vector2(157,268), Vector2(158,268)
]
const ICE := Color("86faff")
const BLUE := Color("1160c6")
const SCARLET := Color("ff1132")
const INK := Color("160316")

static func _paint(hero: Node2D, id: int, at: Vector2, size: Vector2, opacity := 1.0, angle := 0.0) -> void:
	if opacity < 0.01: return
	var source := Rect2(Vector2(OFFSETS[id % 4], OFFSETS[id / 4]), CELL)
	hero.draw_set_transform(at, angle, size / CELL)
	hero.draw_texture_rect_region(SHEET, Rect2(-ANCHORS[id], CELL), source, Color(Color.WHITE, opacity))
	hero.draw_set_transform(Vector2.ZERO)

static func wrap_fist(layer: Node2D, fist: Vector2, u: float) -> void:
	var at := fist + Vector2(6, 0)
	_paint(layer, 0, at, Vector2(94, 134), smoothstep(0.0, 0.65, u) * 0.85)
	_paint(layer, 4, at, Vector2(64, 88), u, -0.42)

# Two thin trails frame the painted glove, leaving the middle of the arm clear.
# The sweep is visible on a miss. Contact is drawn only for a reported hit.
static func rapid_fist(layer: Node2D, fist: Vector2, elbow: Vector2, elapsed: float, timing: Vector2, beat: int) -> void:
	var finish := beat == 4
	var age := elapsed - timing.y
	var fade := smoothstep(timing.x - 0.05, timing.x, elapsed) * (1.0 - smoothstep(0.0, 0.09 if finish else 0.04, age))
	if fade <= 0.0: return
	var push := smoothstep(timing.x, timing.y, elapsed)
	var axis := elbow.direction_to(fist)
	var normal := axis.orthogonal()
	var length := (35.0 + push * 49.0) * (1.24 if finish else 1.0)
	var tint := BLUE if beat % 2 == 0 else Color("0c98d2")
	_paint(layer, 0, fist + axis * 4, Vector2(length, 64), fade * 0.45, axis.angle())
	for i: int in [-1, 1]:
		var tip := fist + normal * i * 9
		var tail := tip - axis * length + normal * i * 6
		layer.draw_line(tail.lerp(tip, 0.24), tip, Color(tint, fade * 0.85), 3.4, true)
		layer.draw_line(tail, tip, Color(ICE, fade * 0.92), 1.4, true)

static func contact(layer: Node2D, fist: Vector2, phase: float) -> void:
	var fade := 1.0 - smoothstep(0.17, 0.73, phase)
	var point := fist + Vector2(7 + 32 * phase, 0)
	_paint(layer, 0, point, Vector2(124, 150), fade * 0.92)
	_paint(layer, 4 if phase < 0.2 else 5, point, Vector2(100, 166) * (0.69 + phase), fade * 0.83, -0.28)

static func downstroke(layer: Node2D, fist: Vector2, elbow: Vector2, elapsed: float) -> void:
	var power := smoothstep(0.13, 0.24, elapsed)
	var angle := (fist - elbow).angle()
	# Keep the leading spark on the knuckles, the longer stream behind the face.
	var length := 57.0 + 28.0 * smoothstep(0.24, 0.30, elapsed)
	_paint(layer, 0, fist, Vector2(length, 91), power * 0.79, angle)
	_paint(layer, 4, fist, Vector2(60, 71), power * 0.67, angle)

static func ground_spark(layer: Node2D, at: Vector2, t: float) -> void:
	_paint(layer, 12 if t < 0.46 else 13, at, Vector2(102, 81) * (0.72 + t), 1.0 - t)

# All fragments and cracks radiate from the same ground point as the area hit.
static func fracture(layer: Node2D, center: Vector2, extent: Vector2, age: float) -> void:
	var growth := 1.0 - pow(1.0 - clampf(age / 0.18, 0.0, 1.0), 3.0)
	var fade := 1.0 - smoothstep(0.13, 0.35, age)
	if fade <= 0: return
	var shock := 1.0 - smoothstep(0.045, 0.22, age)
	if shock > 0.0:
		var rim := PackedVector2Array()
		var reach := Vector2(52, 12).lerp(extent * Vector2(0.84, 0.55), growth)
		for i in 49:
			var ray := Vector2.from_angle(i * TAU / 48.0)
			rim.append(center + ray * reach * (1.0 + 0.032 * sin(i * 3.0)))
		layer.draw_polyline(rim, Color(BLUE, 0.8 * shock), 14.5, true)
		layer.draw_polyline(rim, Color(ICE, shock), 6.5, true)
		layer.draw_polyline(rim, Color(Color.WHITE, shock), 2.8, true)
	var fissure := PackedVector2Array()
	fissure.resize(8)
	for i in 11:
		var axis := Vector2.from_angle(i * TAU / 11.0 + sin(i * 5.2) * 0.11)
		var end := center + axis * extent * (0.83 + 0.135 * sin(i * 2.7))
		var side := axis.orthogonal() * extent * 0.075
		for step in fissure.size():
			var u := minf(float(step) / 7.0, growth)
			fissure[step] = center.lerp(end, u) + side * sin(u * PI) * sin(21.0 * u + i)
		if growth > 0.0:
			layer.draw_polyline(fissure, Color("1b1123", 0.81 * fade), 5.4, true)
			layer.draw_polyline(fissure, Color(ICE, fade * (0.31 + 0.69 * shock)), 2.2, true)
			var fork := fissure[3] + (axis + axis.orthogonal()) * extent * maxf(0.0, growth - 0.5) * 0.35
			layer.draw_line(fissure[3], fork, Color(INK, 0.81 * fade), 2.7, true)
		var flight := clampf((age - 0.014 * (i % 3)) / (0.24 + 0.05 * sin(i * 1.60)), 0.0, 1.0)
		var at := center.lerp(end, flight * (0.62 + 0.15 * sin(i)))
		_stone(layer, at, flight, i, fade)
	_paint(layer, 12 + mini(3, int(age * 15.0)), center, Vector2(157, 101) * (0.5 + growth), 1.0 - smoothstep(0.08, 0.24, age))

# Keep foreground chips below the faces as they fall back to the ground.
static func debris(layer: Node2D, center: Vector2, age: float) -> void:
	var fade := 1.0 - smoothstep(0.18, 0.32, age)
	if fade <= 0.0: return
	for i in 7:
		var flight := clampf(age / (0.215 + 0.07 * cos(i * 2.7)), 0.0, 1.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var land := Vector2(side * (94.0 + 83.0 * sin(1.7 + 2.7 * i)), 72.0 + 45.0 * sin(i * 3.6))
		var at := center + land * (1.0 - (1.0 - flight) * (1.0 - flight))
		_stone(layer, at, flight, 11 + i, fade)

static func _stone(layer: Node2D, ground: Vector2, flight: float, index: int, fade: float) -> void:
	if flight <= 0.0: return
	var lift := (82.0 + 37.0 * cos(index * 1.98)) * 4.0 * flight * (1.0 - flight)
	var radius := (7.4 + 2.9 * sin(index * 2.09)) * smoothstep(0.0, 0.12, flight)
	if radius < 0.1: return
	layer.draw_set_transform(ground, 0.0, Vector2(1.0, 0.32))
	layer.draw_circle(Vector2.ZERO, radius * 1.08, Color(INK, fade * 0.36))
	layer.draw_set_transform(ground - Vector2(0, lift + radius), index + flight * 4.2, Vector2.ONE * radius)
	var a := Vector2(-1, -0.32)
	var b := Vector2(0.26, -1)
	var c := Vector2(1.16, 0.34)
	var d := Vector2(-0.36, 1.0)
	layer.draw_colored_polygon([a, b, c, d], Color("221a31", fade))
	layer.draw_colored_polygon([a * 0.82, b * 0.89, c * 0.75], Color("b59b87", fade))
	layer.draw_colored_polygon([a * 0.82, d * 0.74, c * 0.75], Color("645266", fade))
	layer.draw_colored_polygon([a, b, b * 0.72, a * 0.70], Color(ICE, fade * (1.0 - flight)))
	layer.draw_set_transform(Vector2.ZERO)

static func flash_core(layer: Node2D, fist: Vector2, phase: float) -> void:
	var fade := 1.0 - smoothstep(0.18, 0.65, phase)
	_paint(layer, 8, fist, Vector2(235, 209) * (0.8 + phase), fade, 0.15)

# Use the actual local blink displacement, including vertical attacks and wall reversals.
static func rush_trail(hero: Node2D, offset: Vector2, start: Vector2, fade: float) -> void:
	var path := offset - start
	var length := minf(360.0, path.length())
	if length < 10.0: return
	var origin := offset + Vector2(24, -103)
	var direction := path.normalized()
	var normal := direction.orthogonal()
	_paint(hero, 0, origin, Vector2(length * 1.3, 280 * fade), fade, path.angle())
	for i in 5:
		var tip := origin + normal * (i - 2) * 21.0
		var tail := tip - direction * length * (0.69 + 0.25 * sin(i * 7.3))
		hero.queue_streak(tail, tip, 3 * fade, Color(BLUE, fade))
		hero.queue_streak(tail.lerp(tip, 0.32), tip, fade, Color(ICE, fade))
	hero.draw_streaks()

static func punch_impact(hero: Node2D, fist: Vector2, phase: float) -> void:
	var surge := 1.0 - pow(1.0 - phase, 4)
	var fade := 1.0 - smoothstep(0.49, 1.0, phase)
	var point := fist + Vector2(9 + 71 * surge, -3 * surge)
	hero.glow(point, Vector2(154, 106), Color(BLUE, 0.58 * fade))
	_paint(hero, 1 if phase < 0.19 else (2 if phase < 0.52 else 3), point,
		Vector2(190 + 138 * surge, 175 + 128 * surge), fade, -0.05)
	_paint(hero, 0, fist, Vector2(132, 143), 1.0 - smoothstep(0.24, 0.58, phase))
	hero.glow(point, Vector2(85, 65), Color(ICE, 0.83 * fade))
	hero.sparks(fist, phase, 186, ICE, 15, 0.86)

# First a compact physical strike, then the energy curls around the elbow and catches up.
static func echo(hero: Node2D, fist: Vector2, u: float) -> void:
	var gather := smoothstep(0.0, 1.0, u)
	var focus := fist + Vector2(-116 * (1.0 - gather), 10 * sin(u * PI))
	hero.glow(focus, Vector2(94, 76), Color(BLUE, u))
	_paint(hero, 4, focus, Vector2(118 + 88 * u, 152 + 62 * u), minf(1.0, u * 4), -u * 0.54)
	_paint(hero, 0, focus, Vector2(133, 105), gather)

static func release_echo(hero: Node2D, fist: Vector2, u: float) -> void:
	var push := 1.0 - pow(1.0 - u, 3)
	var center := fist + Vector2(112 * push, -9 * push)
	var fade := 1.0 - smoothstep(0.48, 1.0, u)
	hero.glow(center, Vector2(162, 141), Color(BLUE, fade * 0.56))
	_paint(hero, 5 if u < 0.32 else (6 if u < 0.65 else 7), center,
		Vector2(160 + 120 * push, 201 + 159 * push), fade, -0.22 - u * 0.27)
	_paint(hero, 4, fist + Vector2(38 * push, 0), Vector2(160, 252) * push, fade * push, 0.18)
	hero.glow(center, Vector2(105, 72), Color(ICE, (1.0 - u) * 0.75))
	hero.sparks(center, u, 149, ICE, 18, 0.52)

static func compression(hero: Node2D, fist: Vector2, u: float) -> void:
	var power := smoothstep(0.05, 0.95, u)
	hero.glow(fist, Vector2(92, 77), Color(INK, power * 0.84))
	_paint(hero, 11 if u < 0.56 else 9, fist, Vector2(216, 194) * (1.0 - power * 0.58), power, -u * 0.92)
	hero.glow(fist, Vector2(61, 45), Color(SCARLET, power * 0.7))

static func shock(hero: Node2D, fist: Vector2, u: float) -> void:
	var reach := 1.0 - pow(1.0 - u, 5)
	var fade := 1.0 - smoothstep(0.55, 1.0, u)
	var flash := 1.0 - smoothstep(0.06, 0.34, u)
	var id := 8 if u < 0.055 else (9 if u < 0.22 else (10 if u < 0.58 else 11))
	hero.glow(fist, Vector2(275, 197), Color(INK, fade * 0.94))
	hero.glow(fist, Vector2(264, 115), Color(SCARLET, fade * 0.58))
	_paint(hero, id, fist, Vector2(438 + reach * 236, 335 + reach * 172), fade, -0.09)
	hero.glow(fist, Vector2(202, 32), Color(SCARLET, flash))
	hero.glow(fist, Vector2(65, 55), Color(Color.WHITE, flash))
	hero.sparks(fist, u, 281, SCARLET, 23, 0.42)
	hero.sparks(fist, u, 195, INK, 16, 0.2)
