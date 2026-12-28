extends RefCounted

# Player attacks never swing at empty air. Pick a victim, walk into reach first,
# then stay on the victim through the wind-up so the blow lands.
const Hero := preload("res://characters/yuji/yuji.gd")
const Profile := preload("res://world/combat/combat_profile.gd")
const Targeting := preload("res://world/combat/campus_targeting.gd")
const RANGE := int(Hero.BLINK_RANGE)
# A target can still walk a little between the key press and the blink.
const BLINK_MARGIN := 40.0
const BUFF_SLOT := 4

var pending := -1
var victim := -1
var blocked := false
var _profile: Profile
var _projection: Vector2

func _init(profile: Profile, projection: Vector2) -> void:
	_profile = profile
	_projection = projection

func clear() -> void:
	pending = -1
	victim = -1
	blocked = false

# A lock wins. Then whoever is already in front, then the nearest living target.
func choose(slot: int, targets: Array, origin: Vector2, facing: float, focus: Targeting) -> int:
	if _alive(targets, focus.index): return focus.index
	if slot != 1:
		for i in targets.size():
			if _alive(targets, i) and (targets[i].position.x - origin.x) * facing > 0.0 and in_reach(slot, origin, targets[i].position):
				return i
	return focus.nearest(targets, origin, {}, origin, RANGE)

# Whether a skill has to find someone before it can start.
func needs_target(slot: int) -> bool:
	return slot != BUFF_SLOT

func in_reach(slot: int, origin: Vector2, target: Vector2) -> bool:
	var gap := target - origin
	if slot == 1: return (gap / _projection).length() <= RANGE - BLINK_MARGIN
	return absf(gap.x) <= _profile.melee_center.x + _profile.melee_half_extent.x and absf(gap.y) <= _profile.melee_half_extent.y

# Stand on the nearer side. Swap sides when the map edge leaves no room.
func landing(origin: Vector2, target: Vector2, bounds: Callable) -> Vector2:
	var side := 1.0 if target.x >= origin.x else -1.0
	var point: Vector2 = bounds.call(target - Vector2(side * Hero.STRIKE_GAP, 0))
	return point if absf(point.x - target.x) >= 85.0 else bounds.call(target + Vector2(side * Hero.STRIKE_GAP, 0))

# Close any gap the victim opened during the wind-up, arriving exactly at impact.
func follow(hero: Hero, targets: Array, focus: Targeting, bounds: Callable) -> void:
	hero.spared = focus.spared()
	if hero.action < 0 or hero.action in [3, Hero.BOOST] or not hero.awaits_blow(): return
	var left := hero.impact_time() - hero.elapsed
	if left + hero.action_step <= 0.0: return
	if not _alive(targets, victim): victim = focus.nearest(targets, hero.position, {}, hero.position, RANGE)
	if victim < 0 or in_reach(0, hero.position, targets[victim].position): return
	var share := 1.0 if left <= 0.0 else hero.action_step / (left + hero.action_step)
	hero.position = hero.position.lerp(landing(hero.position, targets[victim].position, bounds), share)

static func _alive(targets: Array, index: int) -> bool:
	return index >= 0 and index < targets.size() and targets[index].hp > 0
