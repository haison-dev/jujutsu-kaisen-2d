extends "res://world/story/story_mission.gd"

# The base area is the theatre. Flies use mob_hp and clusters use boss_hp.
@export var sewer_area: int
@export var clue_positions: PackedVector2Array
@export var clue_notes: PackedStringArray
@export var stairs: Vector2

func fight_area() -> int:
	return sewer_area

func valid() -> bool:
	if clue_positions.size() != 2 or clue_notes.size() != 2 or "" in clue_notes: return false
	for point: Vector2 in [clue_positions[0], clue_positions[1], stairs]:
		if not point.is_finite(): return false
	return sewer_area > 0 and sewer_area != area and super()
