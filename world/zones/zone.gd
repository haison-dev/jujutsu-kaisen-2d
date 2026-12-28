extends Resource

const Encounter := preload("res://world/encounters/encounter_definition.gd")

# World units. A larger zone keeps the same aspect ratio, so the minimap frame still fits.
const BASE_SIZE := Vector2(3520, 2136)
const BASE_YARD := Rect2(196, 465, 3128, 1221)

enum Region { TOKYO, KAWASAKI, KYOTO, YASOHACHI, OKINAWA, OUTER_SHIBUYA, SHIBUYA }
const REGION_TITLES := ["Tokyo", "Kawasaki", "Kyoto", "Cầu Yasohachi", "Okinawa", "Ngoại vi Shibuya", "Trung tâm Shibuya"]
# Suggested story levels only. Access is determined by mission progress.
const REGION_LEVELS := [Vector2i(1, 19), Vector2i(20, 29), Vector2i(30, 39), Vector2i(40, 49), Vector2i(50, 59), Vector2i(60, 69), Vector2i(70, 80)]

@export var region := Region.TOKYO
@export var area: int
@export var title: String
@export var background: Texture2D
@export var background_tint := Color.WHITE
# RGB lifts the shadows. W reduces saturation away from light sources.
@export var floor_light := Vector4.ZERO
@export var map_size := BASE_SIZE
# The walkable area grows with the painting and covers the same part of every background.
var growth: float:
	get: return map_size.x / BASE_SIZE.x
var yard: Rect2:
	get: return Rect2(BASE_YARD.position * growth, BASE_YARD.size * growth)
# Safe zones have no encounter.
@export var encounter: Encounter
# Town, services and revival point of its region.
@export var is_haven := false
# Opens once the chapter with this ID is accepted, or once it is finished.
@export var opens_with: String
@export var opens_after: String
const Gate := preload("res://world/zones/gate.gd")
@export var gates: Array[Gate] = []
# First gate is the way back on the atlas and the local map shortcut.
var gate: Vector2:
	get: return gates[0].at
var destination: int:
	get: return gates[0].destination
# Normalized center and painted extent on the world map.
@export var landmark: Vector2
@export var landmark_size: Vector2
@export var landmark_art: Texture2D
# Part of its parent, behind one extra gate and off the main route.
@export var is_side_area := false
@export var stop_name: String
# Offsets from the straight line between landmark bases in 1632 × 964 terrain units.
@export var trail_offsets: PackedVector2Array
@export var menu_row: int
# Zero uses the full yard.
@export var walk_y := Vector2.ZERO

func gate_to(target: int) -> Gate:
	for exit in gates:
		if exit and exit.destination == target: return exit
	return null

func constrain(point: Vector2) -> Vector2:
	if walk_y != Vector2.ZERO:
		point.y = clampf(point.y, walk_y.x, walk_y.y)
	return point

func validation_error(count: int) -> String:
	if region < 0 or region >= REGION_TITLES.size(): return "Unknown region."
	if title.strip_edges().is_empty() or not background:
		return "Missing title or background."
	if not map_size.is_finite() or map_size.x < BASE_SIZE.x or absf(map_size.aspect() / BASE_SIZE.aspect() - 1.0) > 0.001:
		return "Invalid map size."
	if gates.is_empty(): return "Missing gate."
	var seen: Array[int] = []
	for exit in gates:
		if not exit or exit.destination < 0 or exit.destination >= count or exit.destination == area or exit.destination in seen:
			return "Invalid gate destination."
		seen.append(exit.destination)
		for spot: Vector2 in [exit.at, exit.arrival]:
			if not yard.has_point(spot) or constrain(spot) != spot: return "Gate outside walking limits."
		for other in gates:
			if other and other.at.distance_to(exit.arrival) < 120.0: return "Arrival overlaps gate."
	if walk_y != Vector2.ZERO and (not walk_y.is_finite() or walk_y.x < yard.position.y or walk_y.y > yard.end.y or walk_y.x >= walk_y.y):
		return "Invalid walking limits."
	# Zones past the old map have no landmark. The region map lists them instead.
	return "" if is_side_area or landmark == Vector2.ZERO else _marker_error()

func _marker_error() -> String:
	var bounds := Rect2(landmark - landmark_size * 0.5, landmark_size)
	if not landmark_art or not bounds.is_finite() or not bounds.has_area() or not Rect2(0, 0, 1, 1).encloses(bounds):
		return "Invalid world marker."
	if area != 0 and (stop_name.strip_edges().is_empty() or trail_offsets.size() < 3 or trail_offsets.size() % 2 == 0):
		return "Invalid route stop."
	for offset in trail_offsets:
		if not offset.is_finite(): return "Invalid trail offset."
	return ""
