extends "res://world/combat/campus_strike.gd"

# Victims and footing for the classes whose skills each have their own reach.
const MELEE_BOX := Vector2(188, 55)
# Thrown attacks are used from a little inside their limit, so a step back does not waste them.
const STAND := 0.85
var _reach: Array[float] = []

# One reach per slot. Zero means a blow by hand and a negative number a skill that needs nobody.
func _init(profile: Profile, projection: Vector2, reach: Array[float]) -> void:
	super(profile, projection)
	_reach = reach

func choose(slot: int, targets: Array, origin: Vector2, facing: float, focus: Targeting) -> int:
	if _alive(targets, focus.index): return focus.index
	var ahead := -1
	var best := INF
	for i in targets.size():
		if not _alive(targets, i): continue
		var gap: Vector2 = targets[i].position - origin
		if gap.x * facing <= 0.0 or not in_reach(slot, origin, targets[i].position): continue
		var distance := (gap / _projection).length_squared()
		if distance < best:
			best = distance
			ahead = i
	return ahead if ahead >= 0 else focus.nearest(targets, origin, {}, origin, RANGE)

func needs_target(slot: int) -> bool:
	return super(slot) and _reach[slot] >= 0.0

func in_reach(slot: int, origin: Vector2, target: Vector2) -> bool:
	var gap := target - origin
	if _reach[slot] > 0.0: return (gap / _projection).length() <= _reach[slot]
	return absf(gap.x) <= MELEE_BOX.x and absf(gap.y) <= MELEE_BOX.y

# Where to stand for the attack that is waiting, or for a basic one.
func landing(origin: Vector2, target: Vector2, bounds: Callable) -> Vector2:
	var reach := _reach[maxi(0, pending)]
	if reach <= 0.0: return super(origin, target, bounds)
	var gap := (origin - target) / _projection
	if gap.is_zero_approx(): gap = Vector2.LEFT
	return bounds.call(target + gap.limit_length(reach * STAND) * _projection)
