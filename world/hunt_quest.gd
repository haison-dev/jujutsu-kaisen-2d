extends Resource

const ExpFormat := preload("res://world/exp_format.gd")

@export var id: String
@export var title: String
@export var boss: bool
@export var goal: int
@export var exp: int
@export var yen: int

func valid() -> bool:
	return not id.is_empty() and not title.is_empty() and goal > 0 and exp >= 0 and yen >= 0

func reward() -> String:
	return "%s EXP  ·  %d Yên" % [ExpFormat.compact(exp), yen]
