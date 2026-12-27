extends Resource

# One solo run. It borrows the ground of a region that the player already knows.
const ExpFormat := preload("res://world/progression/exp_format.gd")
const Definition := preload("res://world/encounters/encounter_definition.gd")

@export var title: String
@export var boss: String
@export var levels: Vector2i
@export var area: int
# The safe zone that has to be open.
@export var haven: int
@export var seconds: float
@export var exp: int
@export var yen: int
@export var stones: int
@export var shards: int
# Wave zero comes first. The last wave holds the boss.
@export var fight: Definition

func valid() -> bool:
	if title.is_empty() or boss.is_empty() or levels.x < 1 or levels.y < levels.x or area <= 0 or haven <= 0: return false
	if not is_finite(seconds) or seconds <= 0.0 or exp <= 0 or yen < 0 or stones < 0 or shards < 0: return false
	return fight != null and fight.validation_error().is_empty() and fight.single_wave

func reward() -> String:
	return "%s EXP  ·  %d Yên  ·  %d Đá cường hóa  ·  %d Mảnh nguyền" % [ExpFormat.compact(exp), yen, stones, shards]
