extends Node2D
# Local drawing space keeps the tips of small shards stable on large maps.
const INK := Color("160927")
const ICE := Color("44fbff")
const BLUE := Color("0064ff")
const FIRE := Color("ff3814")
const GOLD := Color("ffbd32")
const PLUM := Color("7c05ed")
const PINK := Color("ff1366")
const LIGHT := Color("fff7de")
const ZERO := Vector2.ZERO
static var glow: GradientTexture2D

func _ready() -> void:
	if glow: return
	glow = GradientTexture2D.new()
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.5, 1.0])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(Color.WHITE, 0.78), Color(Color.WHITE, 0.29), Color(Color.WHITE, 0.0)])

func halo(at: Vector2, radius: float, color: Color, alpha: float) -> void:
	var corner := Vector2.ONE * radius
	draw_texture_rect(glow, Rect2(at - corner, corner * 2.0), false, Color(color, alpha))

func spike(at: Vector2, tip: Vector2, width: float, color: Color) -> void:
	if width < 0.16 or at.distance_squared_to(tip) < 0.5: return
	var side := at.direction_to(tip).orthogonal() * width
	draw_colored_polygon([at - side, tip, at + side], color)

func glint(at: Vector2, radius: float, color: Color, alpha: float, tilt := 0.0) -> void:
	halo(at, radius * 1.4, color, alpha)
	for i in 4:
		var ray := Vector2.from_angle(tilt + i * PI / 2.0)
		spike(at, at + ray * radius * (1.0 if i % 2 else 0.6), radius * 0.12, Color(Color.WHITE, alpha))

func trace(path: PackedVector2Array, outer: Color, inner: Color, width: float, alpha: float) -> void:
	draw_polyline(path, Color(outer, alpha * 0.26), width * 2.7, true)
	draw_polyline(path, Color(outer, alpha), width, true)
	draw_polyline(path, Color(inner, alpha), maxf(1.0, width * 0.38), true)

func nail(tip: Vector2, axis: Vector2, size: float, color: Color, alpha: float) -> void:
	if alpha <= 0.0 or size < 0.01 or axis.is_zero_approx(): return
	var along := axis.normalized() * size
	var side := along.orthogonal()
	var cap := tip - along * 60
	var waist := tip - along * 14
	halo(cap, size * 34, color, alpha)
	draw_colored_polygon([cap - side * 6, cap + side * 6, waist + side * 5, tip, waist - side * 5], Color(INK, alpha))
	draw_colored_polygon([cap - side * 4, cap, tip - along * 6, waist - side * 3], Color("5d5f8e", alpha))
	draw_colored_polygon([cap, cap + side * 4, waist + side * 3, tip - along * 5], Color(color, alpha))
	draw_line(cap + side * 2, waist + side, Color(Color.WHITE, alpha), 1.32 * size, true)
	draw_line(cap - side * 9, cap + side * 9, Color(INK, alpha), size * 12, true)
	draw_line(cap - side * 8, cap + side * 8, Color(color.darkened(0.47), alpha), size * 8, true)
	var lip := cap - along * 2
	draw_line(lip - side * 8, lip + side * 8, Color(color, alpha), 4 * size, true)
	draw_line(lip - side * 6, lip + side * 3, Color(Color.WHITE, alpha), 1.8 * size, true)

func debris(t: float, count: int, radius: float, tint: Color, spin: float) -> void:
	var fade := 1.0 - t
	for i in count:
		var axis := Vector2.from_angle(i * 2.4 + spin + t * 0.12)
		var distance := radius * (0.55 + 0.45 * sin(i * 17.4 + 2.2) ** 2)
		var tip := axis * distance * (1.0 - fade ** 3) + Vector2.UP * t * 44.0
		var start := tip - axis * (9 + i % 7 * 3) * fade
		if i % 4 == 0:
			glint(tip, fade * 22, tint, fade, t + i)
		else:
			spike(start, tip, 4 * fade, Color(tint, fade))
			draw_line(start, tip, Color(LIGHT, fade), 1.6, true)

func bands(radius: float, turn: float, color: Color, alpha: float) -> void:
	for i in 3:
		var start := turn + TAU * i / 3
		draw_arc(ZERO, radius, start, start + 1.63, 32, Color(color, alpha * 0.33), 13, true)
		draw_arc(ZERO, radius, start, start + 1.63, 32, Color(color, alpha), 5, true)
		draw_arc(ZERO, radius, start, start + 1.33, 32, Color(LIGHT, alpha), 2, true)
		draw_arc(ZERO, radius * 1.09, start + 0.43, start + 1.83, 32, Color(color, alpha), 2, true)

func effigy(alpha: float) -> void:
	if alpha < 0.01: return
	# Follow the woven figure on Nobara's doll painting, including the red waist tie.
	for i in [-1, 1]:
		_straw(Vector2(i * 4, 4), Vector2(i * 14, 46), 7, alpha)
		_straw(Vector2(0, -18), Vector2(i * 39, -22), 7, alpha)
	_straw(Vector2(0, -23), Vector2(0, 13), 10, alpha)
	_straw(Vector2(0, -21), Vector2(0, -45), 11, alpha)
	for i in [-1, 1]:
		var tie := PackedVector2Array([Vector2.ZERO, Vector2(i * 10, -4), Vector2(i * 13, 0),
			Vector2(i * 9, 3), Vector2.ZERO, Vector2(i * 9, 14)])
		draw_polyline(tie, Color(INK, alpha), 5, true)
		draw_polyline(tie, Color(FIRE, alpha), 2.5, true)
	draw_circle(ZERO, 3, Color(PINK, alpha), true, -1, true)

func _straw(a: Vector2, b: Vector2, width: float, alpha: float) -> void:
	var axis := a.direction_to(b)
	var side := axis.orthogonal() * width
	var root := a - axis * 3
	var tip := b + axis * 3
	draw_colored_polygon([root - side, root + side, b + side * 1.35, tip, b - side * 1.35], Color(INK, alpha))
	draw_colored_polygon([a - side * 0.79, a + side * 0.79, b + side, b - side], Color("be7329", alpha))
	draw_colored_polygon([a - side * 0.6, a + side * 0.29, b + side * 0.42, b - side * 0.83], Color(GOLD, alpha))
	for i in [-1, 1]:
		draw_line(a + side * i * 0.34, b + side * i * 0.56, Color("6d401c", alpha), 1.4, true)
		draw_line(a + side * i * 0.2, b + side * i * 0.31, Color(LIGHT, alpha), 1.2, true)
	var tie := a.lerp(b, 0.72 if width < 10 else 0.16)
	draw_line(tie - side, tie + side, Color(INK, alpha), 5, true)
	draw_line(tie - side, tie + side, Color(GOLD, alpha), 2.1, true)
