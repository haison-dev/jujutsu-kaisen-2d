extends RefCounted

# Portrait followed by the basic attack and four skills in combat-profile order.
const SHEETS := {
	&"caster": preload("res://world/hud_art/nobara_icons.png"),
	&"guardian": preload("res://world/hud_art/panda_icons.png"),
}
const GRID := Vector2(3, 2)
const RADIUS := Vector2(0.465, 0.465) / GRID

static func center(index: int) -> Vector2:
	return (Vector2(index % 3, floori(index / 3.0)) + Vector2.ONE * 0.5) / GRID

static func face(layer: CanvasItem, id: StringName, at: Vector2, radius: float) -> void:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 48:
		var v := Vector2.from_angle(i * TAU / 48)
		vertices.append(at + v * radius)
		uv.append(center(0) + v * RADIUS)
	layer.draw_polygon(vertices, PackedColorArray([Color.WHITE]), uv, SHEETS[id])
