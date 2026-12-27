extends Node2D

const ICE := Color("28dfff")
const SUN := Color("ffbe25")
const INK := Color("362038")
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
	for color in [ICE, SUN]:
		var edge := Color("3156ea") if color == ICE else Color("ff4b12")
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

func fracture(at: Vector2, t: float, radius: float, projection: Vector2) -> void:
	var fade := 1.0 - smoothstep(0.4, 1.0, t)
	glow(at, projection * radius, SUN, fade * .52)
	var reach := radius * (1.0 - pow(1.0 - t, 6.0) * 0.78)
	for i in 11:
		var axis := Vector2.from_angle(i * 2.4) * projection
		var ray := axis * reach * (0.52 + (i * 37 % 41) * 0.01)
		var bend := axis.orthogonal() * (11 + i % 4 * 4)
		var mid := at + ray * 0.55 + bend
		var first := at + ray * 0.4
		var tip := at + ray
		draw_polyline([at, first, mid, tip], Color(INK, fade), 5, true)
		streak(at, first, -2, 11, SUN, fade)
		streak(mid, tip, 2, 5, SUN, fade * 0.8)
		var jump := 4.0 * t * (1.0 - t)
		var rock := at + ray * (0.4 + t * 0.8) + Vector2.UP * jump * (46 + i * 51 % 106)
		var edge := Vector2.from_angle(i + t * 6) * (5.0 + i % 5 * 2)
		var normal := edge.orthogonal()
		draw_colored_polygon([rock - edge, rock + normal, rock + edge, rock - normal * 0.5], Color(INK, fade))
		draw_colored_polygon([rock - edge, rock + normal, rock], Color(SUN, fade))
		if i % 2 == 0:
			var base := at + ray * 0.92
			streak(base, base + ray * 0.35 + Vector2.UP * (52 + i * 8) * jump, 10, 21 * fade, SUN, fade)
	for i in 5:
		var phase := i * TAU / 5 + t * 0.58
		crescent(at, reach * projection, phase, 1.38, 26 * (1 - t), SUN, fade)
		crescent(at, reach * projection * .84, phase + .33, .96, 8, SUN, fade * .83)

func rush(from: Vector2, at: Vector2, fade: float) -> void:
	var path := at - from
	if path.length_squared() < 16.0 or fade <= 0.01: return
	var n := path.normalized().orthogonal()
	var shoulder := at + Vector2.UP * 87
	var length := minf(path.length(), 390) * sqrt(fade)
	var back := -path.normalized() * length
	glow(shoulder + back * .33, Vector2(154, 88), ICE, fade * .66)
	streak(shoulder + back, shoulder, 10, 46, ICE, fade)
	for i: int in [-1, 1]:
		var side := n * i
		var start := shoulder + back * (.82 + i * .12)
		streak(start + side * 11, shoulder + side * 20, i * 44, 23, ICE, fade)
		streak(start + side * 43, shoulder + side * 27, i * 29, 8, ICE, fade)
		streak(start - side * 22, shoulder + side * 47, i * 5, 9, ICE, fade * .82)

func pierce(at: Vector2, axis: Vector2, t: float, echo: bool) -> void:
	var fade := 1.0 - t
	var push := 1.0 - fade * fade * fade
	var reach := 114.0 if echo else 212.0
	draw_set_transform(at, axis.angle())
	var head := Vector2.RIGHT * (30 + reach * push)
	var tail := Vector2.RIGHT * (reach * t * t - 40)
	glow(head.lerp(tail, .5), Vector2(130, 76), SUN, .7 * fade)
	streak(tail, head, 0, 36 * fade, SUN, fade)
	for i: int in [-1, 1]:
		var tip := head - Vector2(27, i * 14)
		streak(tail, tip, i * (26 + 10 * push), 14 * fade, SUN, fade)
		streak(tail, tip + Vector2(28, i * 30), -i * 20, 6, SUN, fade)
		crescent(head * 0.42, Vector2(28, 68) * (push + 0.34), i * 0.94, 2.4, 14, SUN, fade)
	draw_set_transform(Vector2.ZERO)

func swing(at: Vector2, axis: Vector2, combo: int, t: float) -> void:
	var power := 1.36 if combo == 2 else 1.0
	var side := -1.0 if combo == 1 else 1.0
	var start := at - axis * (100 - 122 * t) * power
	var end := at + axis * (35 + 56 * t) * power
	streak(start, end, 28 * side, 15 * power * (1 - t), ICE, 1 - t)
	streak(start, end, 46 * side, 5 * power, ICE, 1 - t)
