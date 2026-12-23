extends RefCounted

const CORE := Color("fff4bc")
const HEAT := Color("ff832a")
const BLAST := preload("res://world/jogo/effects.png")
const BURST := Rect2(628,22,624,590)

static func impact(node: Node2D, at: Vector2, progress: float, radius: float) -> void:
	var fade := 1.0 - smoothstep(0.24, 1.0, progress)
	var size := radius * (0.45 + 0.75 * (1.0 - pow(1.0 - progress, 4)))
	var center := at - Vector2(0, size * (0.38 + progress * 0.38))
	node.draw_texture_rect_region(BLAST, Rect2(center - Vector2.ONE * size, Vector2.ONE * size * 2), BURST, Color(Color.WHITE, fade))
	for i in 9:
		var direction := Vector2.from_angle(TAU * i / 9.0)
		var point := at + direction * radius * (0.45 + progress) * (1.0 + 0.2 * sin(i * 7.0))
		point.y -= radius * sin(PI * progress) * 0.65
		node.draw_circle(point, (2.0 + i % 3) * fade, Color(CORE, fade))

static func swipe(node: Node2D, progress: float, reach: float) -> void:
	var arc := PackedVector2Array()
	var center := Vector2(-0.2, -0.52) * reach
	var head := 0.45 + smoothstep(0.0, 0.72, progress) * 1.94
	for i in 13:
		var angle := head - (1.0 - i / 12.0) * minf(1.55, progress * 5.0)
		arc.append(center - Vector2(sin(angle), cos(angle)) * reach * 0.81)
	var fade := sin(PI * progress)
	if fade < 0.01: return
	node.draw_polyline(arc, Color(HEAT, fade * 0.38), 21 * fade, true)
	node.draw_polyline(arc, Color(CORE, fade), 6 * fade, true)
	impact(node, arc[-1], progress, reach * 0.31)
