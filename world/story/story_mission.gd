extends Resource

const ExpFormat := preload("res://world/progression/exp_format.gd")
const Chests := preload("res://world/equipment/chests.gd")
const Definition := preload("res://world/encounters/encounter_definition.gd")

@export var id: String
@export var area: int
@export var title: String
@export var enemy: String
@export var boss: String
@export var mob_hp: int
@export var boss_hp: int
@export var exp: int
@export var yen: int
@export var briefing: PackedStringArray
@export var search: String
@export var encounter: PackedStringArray
@export var objective: String
@export var turning_point: PackedStringArray
@export var finish: String
@export var aftermath: PackedStringArray
# The safe zone where this chapter is given and paid.
@export var giver_area: int
@export var min_level := 1
# Chapters after S05 bring their own enemies. Wave zero is the search, later waves are the boss step.
@export var fight: Definition
# One line per wave after the search. The objective covers the rest.
@export var wave_goals: PackedStringArray
# Told when the last wave begins, unless that is the first of the boss step.
@export var interlude: PackedStringArray
# Reach this spot after the last wave. Zero ends the chapter with the fight.
@export var way_out: Vector2

func fight_area() -> int:
	return area

func wave_goal(wave: int) -> String:
	return wave_goals[wave - 1] if wave >= 1 and wave <= wave_goals.size() else objective

func valid() -> bool:
	for lines in [briefing, encounter, turning_point, aftermath]:
		if lines.size() != 2 or "" in lines: return false
	for value in [id, title, enemy, boss, search, objective, finish]:
		if value.is_empty(): return false
	if not interlude.is_empty() and (interlude.size() != 2 or "" in interlude): return false
	if fight and not fight.validation_error().is_empty(): return false
	if min_level < 1 or giver_area < 0 or not way_out.is_finite(): return false
	return mob_hp > 0 and boss_hp > 1 and exp > 0 and yen >= 0

func reward() -> String:
	return "%s EXP  ·  %d Yên  ·  %s" % [ExpFormat.compact(exp), yen, Chests.title(Chests.id_for(min_level))]
