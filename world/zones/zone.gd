extends Resource

const Encounter := preload("res://world/encounter_definition.gd")

@export var area: int
@export var title: String
@export var background: Texture2D
# Safe zones have no encounter.
@export var encounter: Encounter
@export var gate: Vector2
@export var destination: int
# Normalized center and painted extent on the world map.
@export var landmark: Vector2
@export var landmark_size: Vector2
@export var landmark_art: Texture2D
@export var stop_name: String
# Offsets from the straight line between landmark bases in 1632 × 964 terrain units.
@export var trail_offsets: PackedVector2Array
@export var menu_row: int
# Zero uses the full shared yard.
@export var walk_y := Vector2.ZERO

func constrain(point: Vector2) -> Vector2:
	if walk_y != Vector2.ZERO:
		point.y = clampf(point.y, walk_y.x, walk_y.y)
	return point

func validation_error(yard: Rect2, count: int) -> String:
	if title.strip_edges().is_empty() or not background:
		return "Missing title or background."
	if destination < 0 or destination >= count or destination == area:
		return "Invalid gate destination."
	var bounds := Rect2(landmark - landmark_size * 0.5, landmark_size)
	if not landmark_art or not bounds.is_finite() or not bounds.has_area() or not Rect2(0, 0, 1, 1).encloses(bounds):
		return "Invalid world marker."
	if area != 0 and (stop_name.strip_edges().is_empty() or trail_offsets.size() < 3 or trail_offsets.size() % 2 == 0):
		return "Invalid route stop."
	for offset in trail_offsets:
		if not offset.is_finite(): return "Invalid trail offset."
	if walk_y != Vector2.ZERO and (not walk_y.is_finite() or walk_y.x < yard.position.y or walk_y.y > yard.end.y or walk_y.x >= walk_y.y):
		return "Invalid walking limits."
	if not yard.has_point(gate) or constrain(gate) != gate:
		return "Gate outside walking limits."
	return ""
