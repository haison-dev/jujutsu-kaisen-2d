extends RefCounted

enum Gait { WALK, HOP, CRAWL, KNUCKLE }
const Target := preload("res://world/combat/combat_target.gd")
const BREATH_SECONDS := 1.35
const CELLS := 10
const ROW := CELLS + 1
static var _triangles := _build_triangles()
static var _no_bones := PackedInt32Array()
static var _no_weights := PackedFloat32Array()

var frame := -1
var previous := -1
var blend := 1.0
var gait := 0.0
var offset := Vector2.ZERO
var style := Gait.WALK
var _step := Vector2.ZERO
var _swing := 0.0
var _jump := 0.0
var _phase := 0.0
var _points := PackedVector2Array()
var _uvs := PackedVector2Array()
var _colors := PackedColorArray([Color.WHITE])
var _region := Rect2()

static func _build_triangles() -> PackedInt32Array:
	var indices := PackedInt32Array()
	for y in CELLS:
		for x in CELLS:
			var i := y * ROW + x
			indices.append_array([i, i + 1, i + ROW, i + 1, i + ROW + 1, i + ROW])
	return indices

func _init(movement := Gait.WALK) -> void:
	style = movement
	_points.resize(ROW * ROW)
	_uvs.resize(ROW * ROW)

func advance(dt: float, next: int, time: float, stride: float, walking: bool, drive: float, size: float) -> void:
	if next != frame:
		previous = frame
		frame = next
		blend = 1.0 if previous < 0 else 0.0
	blend = minf(1.0, blend + dt * (32.0 if walking else 24.0))
	gait = move_toward(gait, float(walking), dt * 8.0)
	_phase = TAU * stride
	var swing := sin(_phase)
	var lift := swing * swing * gait
	var cycle := TAU * time / BREATH_SECONDS
	var breath := (0.78 * sin(2 * cycle) + 0.22 * sin(cycle)) * (1.0 - gait)
	var weight := 1.0 - exp(-dt * 32.0)
	var bob := 5.0 * lift
	if style == Gait.HOP:
		var flight := clampf((stride - 0.19) / 0.59, 0.0, 1.0)
		_jump = 4.0 * flight * (1.0 - flight) * gait * 26.0
		bob = -cos(_phase) * gait * 5.0
	elif style == Gait.CRAWL:
		bob = swing * gait * 3.0
	var target := Vector2(-drive * 23.0 + sin(_phase * 2.0) * gait * 2.0, -bob - breath * 2.5 + absf(drive) * 3.0)
	offset = offset.lerp(target * size, weight)
	_step = Vector2(-cos(_phase) * gait, -swing * lift) * size
	_swing = (swing * gait * 5.0 - drive * 12.0 + breath * 1.5) * size

func apply(node: Node2D, facing: int) -> void:
	node.draw_set_transform(Vector2(offset.x * facing, offset.y - _jump), 0, Vector2(facing, 1))

func tint(color: Color, old: bool) -> Color:
	var alpha := 1.0 - smoothstep(0.25, 1.0, blend) if old else smoothstep(0.0, 0.75, blend)
	return Color(color, color.a * alpha)

# Body coordinates face left. Cancel the torso translation at the planted foot.
func foot_delta(x: float) -> Vector2:
	if style == Gait.CRAWL:
		var wave := _phase * 2.0 - x * TAU
		return Vector2(cos(wave) * 5.0, -maxf(0.0, sin(wave)) * 4.0) * gait
	if style == Gait.HOP:
		return Vector2((x - 0.5) * _jump * 0.65, -_jump * 0.22)
	var side := smoothstep(0.32, 0.68, x) * 2.0 - 1.0
	if style == Gait.KNUCKLE:
		# Front paws and the opposite hind leg support the weight together.
		side = -1.0 + 2.0 * (smoothstep(0.18, 0.48, x) - smoothstep(0.61, 0.89, x))
	return Vector2(side * _step.x * 13.0, -maxf(0.0, side * _step.y) * 10.0)

func _map_region(sheet: Texture2D, src: Rect2) -> void:
	var texture_size := sheet.get_size()
	var region := Rect2(src.position / texture_size, src.size / texture_size)
	if _region == region: return
	_region = region
	for row in ROW:
		for column in ROW:
			_uvs[row * ROW + column] = region.position + region.size * Vector2(column, row) / CELLS

func draw_pose(node: Target, sheet: Texture2D, src: Rect2, dest: Rect2, color: Color,
		head := Vector2.ZERO, paw := Vector2.ZERO) -> void:
	_map_region(sheet, src)
	var hip := 0.64 if style == Gait.KNUCKLE else 0.48
	# Damage already owns a 100 ms flash. Lift the shoulders on contact, keeping each sole fixed.
	var recoil := Vector2.ZERO
	if node.flash > 0.0:
		var phase := clampf(1.0 - node.flash / 0.11, 0, 1)
		var power := sin(PI * sqrt(phase))
		recoil = Vector2(0.115, -0.064) * minf(173, dest.size.y) * power * (0.26 if node.boss else 1.0)
	for column in ROW:
		var x := float(column) / CELLS
		var foot := foot_delta(x) - offset
		foot += paw * (1.0 - smoothstep(0.2, 0.48, x))
		var neck := head * (1.0 - smoothstep(0.32, 0.86, x))
		var arm := _swing * (smoothstep(0.25, 0.75, x) * 2.0 - 1.0)
		for row in ROW:
			var y := float(row) / CELLS
			var index := row * ROW + column
			var unit := Vector2(x, y)
			var leg := smoothstep(hip, 0.95, y)
			var delta := foot * leg + neck * (1.0 - smoothstep(0.5, 0.96, y))
			delta += recoil * (1.0 - smoothstep(0.18, 0.94, y)) * (1.0 - 0.58 * x)
			if style == Gait.WALK:
				delta.x += arm * maxf(0.0, 1.0 - absf(y - 0.5) * 4.0)
				delta.x -= absf(foot.y + offset.y) * leg * (1.0 - leg) * 1.8
			_points[index] = dest.position + dest.size * unit + delta
	_colors[0] = color
	RenderingServer.canvas_item_add_triangle_array(node.get_canvas_item(), _triangles, _points,
		_colors, _uvs, _no_bones, _no_weights, sheet.get_rid())
