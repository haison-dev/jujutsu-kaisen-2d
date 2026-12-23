extends Resource

@export var id: String
@export var title: String
@export var boss: bool
@export var goal: int
@export var exp: int
@export var yen: int

func valid() -> bool:
	return not id.is_empty() and not title.is_empty() and goal > 0 and exp >= 0 and yen >= 0

func reward() -> String:
	return "%d EXP  ·  %d Yên" % [exp, yen]
