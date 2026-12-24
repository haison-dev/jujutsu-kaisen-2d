extends RefCounted

const SIZE := Vector2(1632, 964)
const BRIDGE := preload("res://world/map/bridge.png")
const SHRUBS := preload("res://world/map/shrubs.png")
const BASE_COLORS: Array[Color] = [Color("91b55900"), Color("b38d55cc"), Color("f7dfa7f5")]
const FOCUS_COLORS: Array[Color] = [Color("91b55900"), Color("cb8a49df"), Color("ffe8a5")]
const STREAM: Array[Vector2] = [
	Vector2(638, 270), Vector2(675, 285), Vector2(663, 297), Vector2(713, 321),
	Vector2(704, 330), Vector2(715, 346), Vector2(688, 361), Vector2(690, 369),
	Vector2(675, 378), Vector2(616, 402), Vector2(608, 410), Vector2(618, 419),
	Vector2(673, 443), Vector2(697, 452), Vector2(697, 455), Vector2(674, 468),
	Vector2(674, 473), Vector2(711, 496), Vector2(710, 509), Vector2(655, 531),
	Vector2(668, 549), Vector2(649, 566), Vector2(636, 575)
]
const SHADE: Array[Rect2] = [
	Rect2(753, 381, 42, 20),
	Rect2(694, 348, 32, 14),
	Rect2(821, 354, 35, 18),
	Rect2(914, 277, 36, 18),
	Rect2(947, 249, 25, 22),
	Rect2(1035, 382, 42, 18),
	Rect2(853, 508, 48, 15),
	Rect2(708, 488, 22, 16),
]

var knots := PackedVector2Array()
var bridges: Array[Transform2D] = []
var bushes := PackedVector2Array()
var normal := ArrayMesh.new()
var highlighted := ArrayMesh.new()

func _init(start: Vector2, finish: Vector2, offsets: PackedVector2Array) -> void:
	for i in offsets.size():
		knots.append(start.lerp(finish, float(i) / (offsets.size() - 1)) + offsets[i])
	var curve := Curve2D.new()
	curve.bake_interval = 1.6
	for i in knots.size():
		var tangent := (knots[mini(i + 1, knots.size() - 1)] - knots[maxi(i - 1, 0)]) * (0.47 / 3.0)
		curve.add_point(knots[i], -tangent, tangent)
	var line := curve.get_baked_points()
	_find_bridges(line)
	_build_trail(line)

func get_stop_position() -> Vector2:
	return knots[knots.size() >> 1]

func _find_bridges(line: PackedVector2Array) -> void:
	for i in range(1, line.size()):
		for j in range(1, STREAM.size()):
			var point: Variant = Geometry2D.segment_intersects_segment(line[i - 1], line[i], STREAM[j - 1], STREAM[j])
			if point == null: continue
			if not bridges.is_empty() and bridges.back().origin.distance_to(point) < 27: continue
			var direction := line[i - 1].direction_to(line[i])
			if direction.x < 0: direction = -direction
			var stream_dir := STREAM[j - 1].direction_to(STREAM[j])
			var sine := absf(direction.cross(stream_dir))
			var length := minf(14.0 + 8.4 / maxf(sine, 0.01), 32.0)
			bridges.append(Transform2D(direction.angle(), Vector2(length / 24.0, 1), 0, point))

func _get_shade(point: Vector2) -> float:
	var shade := 0.0
	for tree in SHADE:
		shade = maxf(shade, 1.0 - ((point - tree.position) / tree.size).length_squared())
	return shade

# Each cross section runs from soft grass through the two verges to the sandy center.
# Cache both palettes once. Dragging or zooming only changes the canvas transform.
func _build_trail(line: PackedVector2Array) -> void:
	var positions := PackedVector2Array()
	var base := PackedColorArray()
	var focus := PackedColorArray()
	var indices := PackedInt32Array()
	var stop := get_stop_position()
	for i in line.size():
		var p := line[i]
		var along := line[maxi(i - 1, 0)].direction_to(line[mini(i + 1, line.size() - 1)])
		var across := Vector2(-along.y, along.x)
		var shade := _get_shade(p)
		var depth := clampf((p.y - 220) / 340, 0, 1)
		var width := 1.6 + depth * 0.86 + 0.26 * sin(p.x * 0.095 + p.y * 0.1675) + 0.18 * cos(i * 1.4)
		if shade > 0.19 and i % 14 == 1 and p.distance_to(stop) > 16:
			bushes.append(p + across * signf(sin(i * 37)) * (width + 2.2))
		var feather := width + 2.8 + 0.72 * sin(i * 0.71)
		var offsets: Array[float] = [-feather, -width - 0.45, -width * 0.72, width * 0.72, width + 0.9, feather]
		for j in offsets.size():
			var edge := mini(j, offsets.size() - 1 - j)
			var color := BASE_COLORS[edge]
			var active := FOCUS_COLORS[edge]
			base.append(color.lerp(Color("3a7168", color.a), shade * 0.42))
			focus.append(active.lerp(Color("3a7168", active.a), shade * 0.18))
			positions.append(p + across * offsets[j])
			if i == 0 or j == 0: continue
			var current := positions.size() - 1
			var previous := current - offsets.size()
			indices.append_array([previous - 1, previous, current, previous - 1, current, current - 1])
	_set_mesh(normal, positions, indices, base)
	_set_mesh(highlighted, positions, indices, focus)

func _set_mesh(mesh: ArrayMesh, positions: PackedVector2Array, indices: PackedInt32Array, colors: PackedColorArray) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_INDEX] = indices
	arrays[Mesh.ARRAY_COLOR] = colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

func draw_trail(art: CanvasItem, camera: Transform2D, is_active: bool) -> void:
	art.draw_set_transform_matrix(camera)
	art.draw_mesh(highlighted if is_active else normal, null)
	for p in bushes:
		art.draw_texture_rect(SHRUBS, Rect2(p - Vector2(6.4, 5.2), Vector2(12.8, 9.6)), false)
	for bridge in bridges:
		art.draw_set_transform_matrix(camera * bridge)
		art.draw_texture_rect(BRIDGE, Rect2(-14.4, -8.8, 28.8, 17.6), false)
	art.draw_set_transform(Vector2.ZERO)
