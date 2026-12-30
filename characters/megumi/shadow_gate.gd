extends RefCounted

# The rear half of the aperture is painted first. The near bank masks the
# cut edge of the sprite, so the animal can keep its original animation.
const INK := Color("060b1b")
const DEPTH := Color("071b2c")
const SEA := Color("009984")
const JADE := Color("25f4ca")
const FOAM := Color("befff7")
const SECTIONS := 28
var foot := Vector2.ZERO
var face := 1.0
var radius := Vector2.ZERO
var center := Vector2.ZERO
var phase := 0.0
var opening := 0.0
var crossing := 0.0
var _arc := PackedVector2Array()
var _lip := PackedVector2Array()

func _init() -> void:
	_arc.resize(SECTIONS + 1)
	_lip.resize(SECTIONS + 1)

func sample(at: Vector2, direction: float, size: Vector2, progress: float) -> void:
	foot = at
	face = direction
	phase = clampf(progress, 0.0, 1.0)
	opening = smoothstep(0.0, 0.22, phase) * (1.0 - smoothstep(0.72, 1.0, phase))
	crossing = smoothstep(0.14, 0.71, phase)
	radius = size * Vector2(opening, sqrt(opening))
	center = foot - Vector2(0, radius.y)

# The visual offset goes to zero before the creature can strike.
func passage(at: Vector2, reach: float, lift := 0.0) -> Vector2:
	var advance := clampf((phase - 0.11) / 0.50, 0.0, 1.0)
	var depth := lerpf(-reach, reach + radius.x, advance)
	var point := foot.lerp(at, crossing)
	point.x = lerpf(foot.x + face * depth, at.x, smoothstep(0.34, 0.71, phase))
	return point - Vector2(0, lift * 4.0 * crossing * (1.0 - crossing))

func _edge(canvas: Node2D, near: bool) -> void:
	var side := face if near else -face
	for j in SECTIONS + 1:
		var angle := PI * (float(j) / SECTIONS - 0.5)
		var p := Vector2(cos(angle) * side, sin(angle)) * radius
		_lip[j] = center + p
		_arc[j] = center + p * (1.07 + 0.056 * sin(j * 2.6 - 24.0 * phase))
	if near:
		canvas.draw_colored_polygon(_lip, INK)
		_vortex(canvas)
	canvas.draw_polyline(_arc, Color(SEA, 0.50 * opening), 13.0 * opening, true)
	canvas.draw_polyline(_arc, Color(JADE, opening), 2.0 * opening, true)
	canvas.draw_polyline(_lip, Color(SEA, opening), 8.0 * opening, true)
	canvas.draw_polyline(_lip, Color(FOAM, opening), 3.0 * opening, true)

func behind(canvas: Node2D) -> void:
	if opening < 0.02: return
	canvas.draw_set_transform(foot, 0, Vector2(1.65, 0.29))
	canvas.draw_circle(Vector2.ZERO, radius.x, Color(INK, 0.93 * opening))
	canvas.draw_circle(Vector2.ZERO, radius.x * 0.93, Color(JADE, 0.52 * opening), false, 3.8, true)
	canvas.draw_set_transform(center, 0, radius)
	canvas.draw_circle(Vector2.ZERO, 1.0, DEPTH)
	canvas.draw_circle(Vector2.ZERO, 0.66, INK)
	canvas.draw_set_transform(Vector2.ZERO)
	_edge(canvas, false)

func _vortex(canvas: Node2D) -> void:
	for strand in 3:
		for j in SECTIONS + 1:
			var u := float(j) / SECTIONS
			var a := u * 4.9 + strand * TAU / 3.0 - 9.7 * phase
			_arc[j] = center + Vector2(cos(a) * face, sin(a)) * radius * (0.09 + 0.87 * u)
		canvas.draw_polyline(_arc, Color(SEA, 0.27 * opening), 8.0 * opening, true)
		canvas.draw_polyline(_arc, Color(JADE, 0.82 * opening), 1.7 * opening, true)

func in_front(canvas: Node2D) -> void:
	if opening < 0.02: return
	_edge(canvas, true)
	for i in 13:
		var u := fposmod(i * 0.62 + 1.4 * phase, 1.0)
		var angle := float(i) * 2.4 - phase * 4.0
		var origin := center + Vector2(face * cos(angle), sin(angle)) * radius
		var pull := (0.18 + 0.82 * crossing) * u
		var trail := Vector2(face * (58 + 94 * sin(i * 1.7)), -34 + 54 * sin(i * 2.24)) * pull
		if trail.length_squared() < 1 or u > 0.996: continue
		var width := trail.orthogonal().normalized() * (4.3 * sin(PI * u))
		var edge := origin + trail * 0.42
		canvas.draw_colored_polygon([origin, edge + width, origin + trail, edge - width], Color(JADE if i % 2 else INK, opening))

# Source space faces right. Only the part of the rectangle beyond the plane
# is sampled. The curved near lip is composited over this straight cut.
func through(canvas: Node2D, sheet: Texture2D, dst: Rect2, src: Rect2, at: Vector2, ratio: float) -> void:
	if crossing <= 0: return
	var cut := clampf(((foot.x - at.x) * face / ratio - dst.position.x) / dst.size.x, 0.0, 1.0)
	if cut >= 1: return
	src.position.x += src.size.x * cut
	src.size.x *= 1.0 - cut
	dst.position.x += dst.size.x * cut
	dst.size.x *= 1.0 - cut
	canvas.draw_set_transform(at, 0, Vector2(face, 1) * ratio)
	canvas.draw_texture_rect_region(sheet, dst, src)
	canvas.draw_set_transform(Vector2.ZERO)

# A wing, the wheel and the elephant's articulated legs can rotate independently.
# Intersect their textured quads with the same plane in the gate's coordinates.
func layer(canvas: Node2D, sheet: Texture2D, dst: Rect2, src: Rect2, matrix: Transform2D) -> void:
	if crossing <= 0: return
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var prev := matrix * Vector2(dst.position.x, dst.end.y)
	var previous := Vector2(src.position.x, src.end.y) / sheet.get_size()
	for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
		var point := matrix * (dst.position + dst.size * Vector2(corner))
		var tex := (src.position + src.size * Vector2(corner)) / sheet.get_size()
		var a := (prev.x - foot.x) * face
		var b := (point.x - foot.x) * face
		if a * b < 0.0:
			var u := a / (a - b)
			points.append(prev.lerp(point, u))
			uv.append(previous.lerp(tex, u))
		if b >= 0.0:
			points.append(point)
			uv.append(tex)
		prev = point
		previous = tex
	if points.size() >= 3:
		canvas.draw_polygon(points, [Color.WHITE], uv, sheet)
