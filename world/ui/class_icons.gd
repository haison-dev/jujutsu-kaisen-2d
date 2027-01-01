extends RefCounted

# Portrait followed by the basic attack and four skills in combat-profile order.
const SHEETS := {
	&"caster": preload("res://characters/nobara/skills.png"),
}
const GRID := Vector2(3, 2)
const RADIUS := Vector2(0.465, 0.465) / GRID
const ADVANCED := preload("res://world/ui/art/advanced_skills.png")
const Classes := preload("res://characters/character_classes.gd")
const ROWS := {Classes.YUJI: 0, Classes.MEGUMI: 1, Classes.NOBARA: 2}

static func center(index: int) -> Vector2:
	return (Vector2(index % 3, floori(index / 3.0)) + Vector2.ONE * 0.5) / GRID

static func face(layer: CanvasItem, id: StringName, at: Vector2, radius: float) -> void:
	_draw_circle(layer, SHEETS[id], center(0), RADIUS, at, radius)

static func draw_advanced(id: StringName, layer: CanvasItem, skill: int, at: Vector2, radius: float) -> void:
	var cell := Vector2(skill - 5, ROWS[id]) + Vector2.ONE * 0.5
	var cell_uv := Vector2.ONE * (ADVANCED.get_width() / 4.0) / ADVANCED.get_size()
	_draw_circle(layer, ADVANCED, cell * cell_uv, cell_uv * 0.48, at, radius)

static func _draw_circle(layer: CanvasItem, sheet: Texture2D, origin: Vector2, extent: Vector2, at: Vector2, radius: float) -> void:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 48:
		var v := Vector2.from_angle(i * TAU / 48)
		vertices.append(at + v * radius)
		uv.append(origin + v * extent)
	layer.draw_polygon(vertices, PackedColorArray([Color.WHITE]), uv, sheet)
