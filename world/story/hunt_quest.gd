extends Resource

const ExpFormat := preload("res://world/progression/exp_format.gd")

@export var id: String
@export var title: String
@export var boss: bool
@export var goal: int
@export var exp: int
@export var yen: int
# Hunts only: the board that offers it, the farms that count and the chapter that must be over.
@export var board: int
@export var areas: PackedInt32Array
@export var opens_after: String

func valid() -> bool:
	return not id.is_empty() and not title.is_empty() and goal > 0 and exp >= 0 and yen >= 0

func reward() -> String:
	return "%s EXP  ·  %d Yên" % [ExpFormat.compact(exp), yen]
