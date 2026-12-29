extends Resource

# One solo run. It borrows the ground of a region that the player already knows.
const ExpFormat := preload("res://world/progression/exp_format.gd")
const Chests := preload("res://world/equipment/chests.gd")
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
# Paid with the rest of the reward to every player in the run.
@export var points: int
# While the boss lives, the first wave returns each time it is cleared. It gains this share of its own
# health every time, up to the limit. Zero keeps it down.
@export var health_growth: float
@export var health_limit := 1.0
# Wave zero comes first. The last wave holds the boss.
@export var fight: Definition

func valid() -> bool:
	if title.is_empty() or boss.is_empty() or levels.x < 1 or levels.y < levels.x or area <= 0 or haven <= 0: return false
	if not is_finite(seconds) or seconds <= 0.0 or exp <= 0 or yen < 0 or stones < 0 or shards < 0 or points < 0: return false
	if not is_finite(health_growth) or health_growth < 0.0 or not is_finite(health_limit) or health_limit < 1.0: return false
	return fight != null and fight.validation_error().is_empty() and fight.single_wave

# Health of the first wave after this many returns, as a multiple of its own.
func health_factor(returns: int) -> float:
	return minf(1.0 + health_growth * returns, health_limit)

func reward() -> String:
	return "%s EXP  ·  %d Yên  ·  %d Đá cường hóa  ·  %d Mảnh nguyền  ·  %s" % [ExpFormat.compact(exp), yen, stones, shards, Chests.title(Chests.id_for(levels.x))]
