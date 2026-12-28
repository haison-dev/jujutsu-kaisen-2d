extends Node2D

const HOT := Color("fffdf0")
const STEPS := 28
static var halo := GradientTexture2D.new()

# A brush with a white spine, saturated edge and translucent falloff.
static var brushes: Dictionary[Color, GradientTexture2D] = {}
static var indices := PackedInt32Array()
static var uv := PackedVector2Array()
var vertices := PackedVector2Array()
var opacity := PackedColorArray([Color.WHITE])

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vertices.resize((STEPS + 1) * 3)
	if not indices.is_empty(): return
	halo.width = 96
	halo.height = 96
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(.5, .5)
	halo.fill_to = Vector2(1, .5)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0, .36, 1])
	halo.gradient.colors = PackedColorArray([Color.WHITE, Color("ffffff72"), Color("ffffff00")])
	# A centre row keeps the bright line smooth where the brush narrows.
	for i in STEPS + 1:
		for j in 3:
			uv.append(Vector2(j * .5, .5))
			if i == STEPS or j == 2: continue
			var k := i * 3 + j
			indices.append_array([k, k + 1, k + 3, k + 3, k + 1, k + 4])

static func prepare_stroke(color: Color, edge: Color) -> void:
	if brushes.has(color): return
	var brush := GradientTexture2D.new()
	brush.width = 128
	brush.height = 2
	brush.fill_to = Vector2.RIGHT
	brush.gradient = Gradient.new()
	brush.gradient.offsets = PackedFloat32Array([0, .19, .27, .38, .42, .56, .72, .82, 1])
	brush.gradient.colors = PackedColorArray([Color(edge, 0), Color(edge, .35), edge, color, HOT, HOT, color, Color(color, .36), Color(color, 0)])
	brushes[color] = brush

func glow(at: Vector2, size: Vector2, tint: Color, alpha: float) -> void:
	draw_texture_rect(halo, Rect2(at - size, size * 2), false, Color(tint, alpha))

func _paint(tint: Color, alpha: float) -> void:
	opacity[0] = Color(Color.WHITE, alpha)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, vertices, opacity, uv, PackedInt32Array(), PackedFloat32Array(), brushes[tint].get_rid())

# Sweep a tapered brush along a bent trajectory. The tip travels faster than the tail.
func streak(start: Vector2, end: Vector2, bend: float, width: float, tint: Color, alpha: float) -> void:
	if width < 0.5 or alpha < 0.015: return
	var normal := start.direction_to(end).orthogonal()
	for i in STEPS + 1:
		var u := float(i) / STEPS
		var arch := 4 * u * (1.0 - u)
		var center := start.lerp(end, u) + normal * bend * arch
		var half_span := normal * (width * arch * (0.46 + u))
		vertices[3 * i + 1] = center
		vertices[3 * i] = center - half_span
		vertices[3 * i + 2] = center + half_span
	_paint(tint, alpha)

func crescent(at: Vector2, size: Vector2, angle: float, span: float, width: float, tint: Color, alpha: float) -> void:
	if alpha < 0.015: return
	for i in STEPS + 1:
		var u := float(i) / STEPS
		var axis := Vector2.from_angle(angle + span * (u - 0.5))
		var center := at + size * axis
		var edge := axis * width * sin(PI * u) * (1.4 - u * 0.8)
		vertices[3 * i + 1] = center
		vertices[3 * i] = center - edge
		vertices[3 * i + 2] = center + edge
	_paint(tint, alpha)

func flare(at: Vector2, angle: float, radius: float, tint: Color, t: float) -> void:
	var fade := 1.0 - smoothstep(0.04, 0.72, t)
	var burst := radius * (0.6 + 1.7 * sqrt(t))
	if fade > 0:
		glow(at, Vector2.ONE * radius * 2.3, tint, fade * .65)
		for i in 3:
			var ray := Vector2.from_angle(angle + i * 1.05) * burst
			streak(at - ray * 1.25, at + ray * 0.86, 0, radius * (0.35 - i * 0.06), tint, fade)
		draw_circle(at, radius * 0.24 * fade, Color(HOT, fade), true, -1, true)
	for i in 6:
		var dir := Vector2.from_angle(i * 2.4 + angle)
		var reach := radius * (1.1 + 0.26 * (i % 3))
		var end := at + dir * reach * (0.52 + t)
		streak(end - dir * radius * (1 - t), end, 1, 5 * (1 - t), tint, 1 - t)
