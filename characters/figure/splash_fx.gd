extends Node2D

const Classes := preload("res://characters/character_classes.gd")
const Flash := preload("res://characters/yuji/skill_fx.gd")
const Shadow := preload("res://characters/megumi/shadow_fx.gd")
const Brush := preload("res://characters/nobara/brush.gd")
const SECONDS := .34
const THREAD := Color("ffdaff")
const SEGMENTS := 6

class Impact:
	var origin: Vector2
	var extent: Vector2
	var who: StringName
	var age := 0.0

var _impacts: Array[Impact] = []
var _brush := Brush.new()
var _shadow := Shadow.new()
var _path := PackedVector2Array()
var _stone := PackedVector2Array()

func _init() -> void:
	z_index = 1
	texture_filter = TEXTURE_FILTER_LINEAR
	_path.resize(SEGMENTS + 1)
	_stone.resize(4)
	_brush.draw.connect(_draw_impacts)
	add_child(_brush)

func burst(origin: Vector2, radius: float, who: StringName, projection: Vector2) -> void:
	if radius <= 0.0: return
	var hit := Impact.new()
	hit.origin = origin
	hit.extent = projection * radius
	hit.who = who
	_impacts.append(hit)
	_brush.queue_redraw()

func tick(dt: float) -> void:
	if _impacts.is_empty() or dt <= 0.0: return
	for hit in _impacts:
		hit.age += dt
	while not _impacts.is_empty() and _impacts[0].age >= SECONDS:
		_impacts.pop_front()
	_brush.queue_redraw()

func clear() -> void:
	_impacts.clear()
	_brush.queue_redraw()

func _draw_impacts() -> void:
	for hit in _impacts:
		var t := hit.age / SECONDS
		var fade := 1.0 - smoothstep(.32, 1.0, t)
		var reach := hit.extent * (1.0 - .61 * pow(1.0 - t, 5.0))
		# Keep the projected spread at foot level, with room for the existing hit spark.
		_brush.draw_set_transform(hit.origin, 0)
		match hit.who:
			Classes.YUJI:
				_draw_flash(reach, t, fade)
				Flash.flash_core(_brush, hit.origin + Vector2.UP * 24, t)
			Classes.MEGUMI: _draw_claws(reach, t, fade)
			Classes.NOBARA: _draw_threads(reach, t, fade)
			Classes.PANDA: _draw_faults(reach, t, fade)
	_brush.draw_set_transform(Vector2.ZERO, 0)

func _bend_path(start: Vector2, end: Vector2, bend: Vector2, frequency: float, phase: float) -> void:
	_path[0] = start
	_path[SEGMENTS] = end
	for j in range(1, SEGMENTS):
		var u := float(j) / SEGMENTS
		_path[j] = start.lerp(end, u) + bend * sin(PI * u) * sin(frequency * u + phase)

func _draw_flash(reach: Vector2, t: float, fade: float) -> void:
	for i in 6:
		var ray := Vector2.from_angle(i * TAU / 6.0 + .23 * sin(i * 3.7)) * reach
		var side := ray.orthogonal() * (.08 + .03 * cos(i + t * 19.0))
		_bend_path(ray * t * t * .65, ray * (.83 + .15 * sin(i * 4.3)), side, 15.0, i)
		_brush.trace(_path, Flash.SCARLET, Flash.INK, 8.0 - t * 5.0, fade)
		_brush.spike(_path[3], _path[5] + side * 2.0, 4.0 * fade, Color(Flash.SCARLET, fade))

func _draw_claws(reach: Vector2, t: float, fade: float) -> void:
	_brush.glint(Vector2.ZERO, 42.0 * fade, Shadow.JADE, fade, -.6)
	for i in 6:
		var side := 1.0 if i < 3 else -1.0
		var lane := i % 3 - 1
		var tip := Vector2(side * (.99 - .11 * absi(lane)), lane * .34 - side * .32) * reach
		var start := Vector2(-side * .24, lane * .19 + side * .30) * reach
		start = start.lerp(tip, t * t * .82)
		var bow := side * reach.y * (.23 - .15 * t)
		_shadow.sweep(_brush, start, tip, bow, 18.0 * fade, Color(Shadow.INK, fade))
		_shadow.sweep(_brush, start, tip, bow, 10.0 * fade, Color(Shadow.JADE, fade))
		_shadow.sweep(_brush, start, tip, bow, 3.0 * fade, Color(Shadow.ICE, fade))

func _draw_threads(reach: Vector2, t: float, fade: float) -> void:
	_brush.glint(Vector2.ZERO, 40.0 * fade, Brush.PINK, fade, t)
	for i in 4:
		var tip := Vector2.from_angle(i * PI * .5 + .58) * reach
		var axis := Vector2(.26 * signf(tip.x), 1).normalized()
		var cap := tip - axis * 48.0
		var bow := cap.normalized().orthogonal() * (1.0 - t) * 14.0
		_bend_path(Vector2.ZERO, cap, bow, TAU, i + t * 16.0)
		_brush.trace(_path, Brush.PINK, THREAD, 4.0, fade)
		_brush.nail(tip, axis, .8, Brush.PINK, fade)
		_brush.glint(_path[mini(SEGMENTS, floori(t * SEGMENTS * 2.0))], 15.0, Brush.PINK, fade)

func _draw_faults(reach: Vector2, t: float, fade: float) -> void:
	_brush.halo(Vector2.ZERO, reach.x * .43, Brush.GOLD, fade * .66)
	for i in 5:
		var ray := Vector2.from_angle(i * TAU / 5.0 + .17) * reach
		var side := ray.orthogonal() * .24
		var tip := ray * (.85 + .11 * sin(i * 4.0))
		var start := tip - side
		var end := tip + side
		_shadow.sweep(_brush, start, end, -reach.y * .1, 19 * fade, Color(Brush.GOLD, fade))
		_shadow.sweep(_brush, start, end, -reach.y * .1, 6 * fade, Color(Brush.LIGHT, fade))
		_bend_path(Vector2.ZERO, tip, side * .31, 13.8, i)
		_brush.trace(_path, Brush.INK, Brush.GOLD, 6.0, fade)
		var rock := tip * (.47 + .53 * t) + Vector2.UP * (44 + i * 9) * 4.0 * t * (1.0 - t)
		var edge := Vector2.from_angle(i + t * 7.0) * (7 + i)
		_stone[0] = rock - edge
		_stone[1] = rock + edge.orthogonal()
		_stone[2] = rock + edge
		_stone[3] = rock - edge.orthogonal() * .55
		_brush.draw_colored_polygon(_stone, Color(Brush.INK, fade))
		_brush.draw_line(_stone[0], _stone[1], Color(Brush.GOLD, fade), 3.0, true)
