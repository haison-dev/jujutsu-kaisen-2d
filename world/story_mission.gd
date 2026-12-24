extends Resource

const ExpFormat := preload("res://world/exp_format.gd")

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

func valid() -> bool:
	for lines in [briefing, encounter, turning_point, aftermath]:
		if lines.size() != 2 or "" in lines: return false
	for value in [id, title, enemy, boss, search, objective, finish]:
		if value.is_empty(): return false
	return mob_hp > 0 and boss_hp > 1 and exp > 0 and yen >= 0

func reward() -> String:
	return "%s EXP  ·  %d Yên" % [ExpFormat.compact(exp), yen]
