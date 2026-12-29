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
	var cap := tip - axis * 60.0 * size
	var side := axis.orthogonal() * 10.0 * size
	halo(cap, size * 34, color, alpha)
	spike(cap, tip, size * 8, Color(INK, alpha))
	spike(cap + side * 0.24, tip, size * 2.7, Color(color, alpha))
	draw_line(cap - side, cap + side, Color(INK, alpha), size * 10, true)
	draw_line(cap - side, cap + side, Color(color, alpha), size * 4, true)
	draw_line(cap - side * 0.6, cap + side * 0.6, Color(Color.WHITE, alpha), size * 2, true)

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
	for i in [-1, 1]:
		_straw(Vector2(0, 4), Vector2(i * 17, 48), alpha)
		_straw(Vector2(0, -12), Vector2(i * 41, -19), alpha)
	_straw(Vector2(0, 23), Vector2(0, -25), alpha)
	draw_circle(Vector2(0, -37), 15, Color(INK, alpha), true, -1, true)
	draw_circle(Vector2(0, -37), 13, Color(GOLD, alpha), true, -1, true)
	draw_arc(Vector2(0, -37), 11, 2.7, 5.5, 13, Color(LIGHT, alpha), 3, true)

func _straw(a: Vector2, b: Vector2, alpha: float) -> void:
	var normal := a.direction_to(b).orthogonal()
	draw_line(a, b, Color(INK, alpha), 20, true)
	draw_line(a, b, Color(GOLD, alpha), 15, true)
	for i in [-1, 1]:
		draw_line(a + normal * i * 4, b + normal * i * 5, Color(LIGHT, alpha), 2, true)
	var tie := a.lerp(b, 0.65)
	draw_line(tie - normal * 8, tie + normal * 8, Color(PINK, alpha), 5, true)
