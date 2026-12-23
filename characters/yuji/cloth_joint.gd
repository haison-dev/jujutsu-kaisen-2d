extends RefCounted

# Keep the outline behind both pieces of fabric and the fold over their cut edges.
# Positive local X points out of the bend, including on the mirrored elbow.
var outline: Polygon2D
var fabric: Polygon2D
var _combat_size: Vector2
var _base_color: Color

func _init(upper: Bone2D, lower: Bone2D, width: float, elbow: bool) -> void:
	var top := upper.get_node("Skin") as Sprite2D
	var bottom := lower.get_node("Skin") as Sprite2D
	var size := Vector2(-1 if elbow else 1, 1) * (width / 27.0)
	_combat_size = size
	_base_color = bottom.self_modulate
	outline = _panel(upper, Color("09080c"), [
		-9,-5, -6,-10, 5,-11, 10,-7, 12,-3, 12,4, 8,9, 3,11, -6,10, -9,5])
	outline.z_index = top.z_index
	outline.position = lower.position
	outline.scale = size
	upper.move_child(outline, top.get_index())
	fabric = _panel(lower, Color("27233a"), [
		-7,-3, -4,-8, 2,-9, 8,-5, 9,3, 5,8, 0,9, -5,7, -7,3])
	fabric.z_index = bottom.z_index
	fabric.modulate = bottom.self_modulate
	fabric.scale = size
	lower.move_child(fabric, bottom.get_index() + 1)
	_panel(fabric, Color("36334e"), [
		-3,-8, 4,-8, 8,-4, 8,1, 5,1, 3,5, -1,8, -2,3, 2,-2, -3,-2])
	_panel(fabric, Color("19172a"), [-7,-2, -1,0, -6,3])

func _panel(parent: Node2D, color: Color, coordinates: PackedFloat32Array) -> Polygon2D:
	var panel := Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(0, coordinates.size(), 2):
		points.append(Vector2(coordinates[i], coordinates[i+1]))
	panel.polygon = points
	panel.color = color
	parent.add_child(panel)
	return panel

func bend(angle: float) -> void:
	# The two layers share a world transform halfway between the bones.
	outline.rotation = angle * 0.5
	fabric.rotation = -angle * 0.5


func set_running(running: bool) -> void:
	var elbow := _combat_size.x < 0
	var size := Vector2(-1, 1) * (23.0 / 27.0) if elbow else Vector2.ONE
	outline.scale = size if running else _combat_size
	fabric.scale = outline.scale
	fabric.modulate = Color("edeaf2") if running and _base_color != Color.WHITE else _base_color
	fabric.color = Color("0e0c13") if running else Color("27233a")
	fabric.get_child(0).color = Color("1c1a2a") if running else Color("36334e")
	fabric.get_child(1).color = Color("09080d") if running else Color("19172a")
