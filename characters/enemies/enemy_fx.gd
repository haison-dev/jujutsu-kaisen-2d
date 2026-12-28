extends Node2D

const Target := preload("res://world/combat/combat_target.gd")
const SPARK := preload("res://characters/enemies/hit_spark.png")
const HIT_SECONDS := 0.26
const MAX_HITS := 16
const CORE := Color("fff4bc")
const ORB := preload("res://characters/enemies/ember_core.png")
const WAVE := preload("res://characters/enemies/ember_wave.png")
const BURST := preload("res://characters/enemies/ember_burst.png")
const FRAMES := 16
const COLUMNS := 4
const LOOP_SECONDS := 0.48
const BURST_X := [173, 476, 778, 1088]
const BURST_Y := [161, 467, 780, 1090]

class Hit:
	var point: Vector2
	var radius: float
	var age := 0.0

var hits: Array[Hit] = []

func _init() -> void:
	z_index = 5
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func on_damage(amount: int, critical: bool, target: Target) -> void:
	if amount <= 0: return
	var point := target.position - Vector2(0, 142 if target.boss else 83)
	spark(point, critical)

func spark(point: Vector2, heavy := false) -> void:
	var hit := Hit.new()
	hit.point = point
	hit.radius = 96.0 if heavy else 64.0
	if hits.size() >= MAX_HITS: hits.pop_front()
	hits.append(hit)
	queue_redraw()

func clear_hits() -> void:
	hits.clear()
	queue_redraw()

func tick(dt: float) -> void:
	if hits.is_empty(): return
	for hit in hits:
		hit.age += dt
	while not hits.is_empty() and hits[0].age >= HIT_SECONDS:
		hits.pop_front()
	queue_redraw()

func _draw() -> void:
	for hit in hits:
		var t := hit.age / HIT_SECONDS
		_draw_frames(self, SPARK, hit.point, hit.radius, cursor(t, false), 1.0 - smoothstep(0.6, 1.0, t))

# The cores sit slightly off the grid. Keep their centers fixed through the loop.
static func region(sheet: Texture2D, frame: int) -> Rect2:
	var column := frame % COLUMNS
	var row := frame / COLUMNS
	if sheet == ORB:
		return Rect2(24 + 307 * column, 14 + 306 * row, 290, 290)
	if sheet == BURST:
		return Rect2(BURST_X[column] - 150, BURST_Y[row] - 150, 300, 300)
	var cell := sheet.get_size() / COLUMNS
	return Rect2(Vector2(column, row) * cell, cell).grow(-3.0)

static func cursor(progress: float, loop: bool) -> float:
	return fposmod(progress, 1.0) * FRAMES if loop else clampf(progress, 0.0, 1.0) * (FRAMES - 1)

static func _draw_frames(node: Node2D, sheet: Texture2D, at: Vector2, radius: float, phase: float, opacity: float) -> void:
	if radius <= 0.0 or opacity <= 0.0: return
	var index := int(phase)
	var blend := phase - index
	var dest := Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	node.draw_texture_rect_region(sheet, dest, region(sheet, index), Color(Color.WHITE, opacity * sqrt(1.0 - blend)))
	if blend > 0.0:
		node.draw_texture_rect_region(sheet, dest, region(sheet, (index + 1) % FRAMES), Color(Color.WHITE, opacity * sqrt(blend)))

static func orb(node: Node2D, at: Vector2, seconds: float, radius: float, opacity := 1.0) -> void:
	_draw_frames(node, ORB, at, radius * 1.22, cursor(seconds / LOOP_SECONDS, true), opacity)

# A narrow stream travels along the aim, with no footprint for the damage radius.
static func draw_aim(layer: Node2D, start: Vector2, target: Vector2, charge: float, tint := Color("ff8839")) -> void:
	var gap := target - start
	var length := gap.length()
	if length < 1.0 or charge < 0.0 or charge >= 1.0: return
	var axis := gap / length
	var power := 0.45 + 0.55 * smoothstep(0.0, 0.88, charge)
	var trail := minf(96.0, length * 0.58)
	layer.draw_line(start, target, Color(tint, 0.22 * power), 9.0, true)
	layer.draw_line(start, target, Color(tint, 0.84 * power), 3.0, true)
	for i in 2:
		var u := fposmod(charge * 1.5 + 0.5 * i, 1.0)
		var tip := start + gap * u
		var tail := tip - axis * minf(length * u, trail)
		var alpha := power * sin(PI * u)
		layer.draw_line(tail, tip, Color(tint, alpha * 0.54), 7.0, true)
		layer.draw_line(tail.lerp(tip, 0.34), tip, Color(CORE, alpha), 2.6, true)
	var back := target - axis * minf(length * 0.32, 26.0)
	var wing := (target - back).orthogonal() * 0.36
	layer.draw_colored_polygon([back + wing, target, back - wing, back.lerp(target, 0.36)], Color(tint, power))
	layer.draw_line(back, target, Color(CORE, power), 2.5, true)

static func wave(node: Node2D, radius: float, progress: float) -> void:
	var fade := 1.0 - smoothstep(0.82, 1.0, progress)
	_draw_frames(node, WAVE, Vector2.ZERO, radius * 1.36, cursor(progress, false), fade)

static func impact(node: Node2D, at: Vector2, progress: float, radius: float, opacity := 1.0) -> void:
	var fade := 1.0 - smoothstep(0.68, 1.0, progress)
	_draw_frames(node, BURST, at, radius * 1.1, cursor(progress, false), fade * opacity)
