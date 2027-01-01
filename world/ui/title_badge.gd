extends RefCounted

const Look := preload("res://world/ui/hud_look.gd")
const FONT_SIZE := 21
const HALF_HEIGHT := 19.0

# One flare, mirrored at the ends of the nameplate. Only the centre stretches.
static var _flare := PackedVector2Array([
	Vector2(0, -17), Vector2(9, -19), Vector2(19, -10), Vector2(44, -17),
	Vector2(34, -4), Vector2(46, -6), Vector2(32, 6), Vector2(21, 8),
	Vector2(27, 12), Vector2(8, 19), Vector2(-1, 16), Vector2(8, 0),
])
static var _flame := PackedVector2Array([
	Vector2(9, -16), Vector2(18, -7), Vector2(38, -13), Vector2(27, -1),
	Vector2(39, -3), Vector2(30, 4), Vector2(16, 6), Vector2(21, 11),
	Vector2(9, 16), Vector2(12, 0),
])
static var _spark := PackedVector2Array([
	Vector2(15, -3), Vector2(34, -11), Vector2(23, 0), Vector2(31, 0),
	Vector2(15, 5), Vector2(19, 0),
])
static var _hook := PackedVector2Array([
	Vector2(-5, -15), Vector2(8, -17), Vector2(15, -7), Vector2(15, 5),
	Vector2(8, 16), Vector2(-4, 15), Vector2(6, 11), Vector2(10, 0), Vector2(6, -11),
])
static var _seal := PackedVector2Array([Vector2(10, 0), Vector2(15, -7), Vector2(20, 0), Vector2(15, 7)])

static func draw(layer: CanvasItem, font: Font, center: Vector2, label: String, scale: float) -> void:
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var half := width * 0.5
	var face := Look.chamfer(Rect2(center - Vector2(half + 14, 14), Vector2(width + 28, 28)), 8)
	Look.shaded(layer, face, Color("7835a2"), Color("291348"))
	Look.outline(layer, face, Look.INK, 6)
	Look.outline(layer, face, Look.CREAM, 2)
	for side: float in [-1.0, 1.0]:
		layer.draw_set_transform(center + Vector2(side * (half + 3), 0), 0, Vector2(side, 1))
		layer.draw_colored_polygon(_flare, Color("24132f"))
		Look.shaded(layer, _flame, Color("ed93ff"), Color("5921b9"))
		layer.draw_colored_polygon(_spark, Color("99f6ff"))
		Look.shaded(layer, _hook, Look.LIGHT, Look.TAN)
		layer.draw_colored_polygon(_seal, Look.DISC)
		layer.draw_circle(Vector2(15, 0), 2.6, Look.LIGHT, true, -1, true)
	layer.draw_set_transform(Vector2.ZERO)
	var baseline := center + Vector2(-half, (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5)
	layer.draw_string_outline(font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 4, Color("230e31"), 3, 0, 0, scale)
	layer.draw_string(font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.WHITE, 3, 0, 0, scale)
