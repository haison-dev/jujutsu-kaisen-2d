extends Resource

const Encounter := preload("res://world/encounter_definition.gd")

@export var area: int
@export var title: String
@export var background: Texture2D
@export var encounter: Encounter
@export var gate: Vector2
@export var destination: int
@export var landmark: Vector2
@export var menu_row: int
# Zero uses the full shared yard.
@export var walk_y := Vector2.ZERO

func constrain(point: Vector2) -> Vector2:
	if walk_y != Vector2.ZERO:
		point.y = clampf(point.y, walk_y.x, walk_y.y)
	return point

func validation_error(yard: Rect2, count: int) -> String:
	if title.strip_edges().is_empty() or not background or not encounter:
		return "Missing title, background or encounter."
	if destination < 0 or destination >= count or destination == area:
		return "Invalid gate destination."
	if not landmark.is_finite() or landmark != landmark.clamp(Vector2.ZERO, Vector2.ONE):
		return "Invalid world marker."
	if walk_y != Vector2.ZERO and (not walk_y.is_finite() or walk_y.x < yard.position.y or walk_y.y > yard.end.y or walk_y.x >= walk_y.y):
		return "Invalid walking limits."
	if not yard.has_point(gate) or constrain(gate) != gate:
		return "Gate outside walking limits."
	return ""
