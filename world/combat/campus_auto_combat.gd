extends RefCounted

const Hero := preload("res://characters/yuji/yuji.gd")

const Profile := preload("res://world/combat/combat_profile.gd")
const Lessons := preload("res://world/progression/campus_lessons.gd")
const Movement := preload("res://world/movement/campus_movement.gd")
const Targeting := preload("res://world/combat/campus_targeting.gd")

var enabled := false
var anchor := Vector2.ZERO
var options := preload("res://world/settings/game_settings.gd").DEFAULTS

func contains(point: Vector2) -> bool:
	return not enabled or options.radius == 0 or focus.in_range(point, anchor, options.radius)

func limit_position(point: Vector2) -> Vector2:
	if contains(point): return point
	return anchor + ((point - anchor) / _projection).limit_length(options.radius) * _projection
var collecting := false
var focus: Targeting
var target: int:
	get: return focus.index if enabled else -1
var rotation: Array[int] = []

var _step := 0
var _projection: Vector2
var _profile: Profile

func _init(profile: Profile, projection: Vector2) -> void:
	_profile = profile
	_projection = projection
	focus = Targeting.new(projection)

func nearest_target(targets: Array, origin: Vector2, defeated := {}) -> int:
	# Do not let an early respawn trap Auto at the first pair of spawns.
	var radius: int = options.radius if enabled else 0
	var next := focus.nearest(targets, origin, defeated, anchor, radius)
	return focus.nearest(targets, origin, {}, anchor, radius) if next < 0 and not defeated.is_empty() else next

func select_target(index: int, targets: Array, by_player := false) -> void:
	if index != focus.index:
		_step = 0
	focus.select(index, targets, by_player)

func stop(targets: Array, clear_lock := false) -> bool:
	var pursuing := target >= 0 or collecting
	collecting = false
	enabled = false
	focus.manual_only = null
	if clear_lock or not focus.manual:
		select_target(-1, targets)
	return pursuing

func start(targets: Array, origin: Vector2, defeated := {}, manual_only: Node2D = null) -> void:
	focus.manual_only = manual_only
	anchor = origin
	enabled = true
	_step = 0
	if not focus.manual or targets[focus.index].hp <= 0 or not contains(targets[focus.index].position):
		select_target(nearest_target(targets, origin, defeated), targets)

# Divert only movement. The selected enemy and rotation survive the detour.
func advance(hero: Hero, movement: Movement, targets: Array, energy: float, cast: Callable, point: Vector2, lessons: Lessons = null) -> void:
	if point.is_finite():
		collecting = true
		movement.destination = point
		return
	if collecting:
		movement.destination = Vector2.INF
		collecting = false
	if target < 0: return

	var target_position: Vector2 = targets[target].position
	var gap: Vector2 = target_position-hero.position
	var side := 1 if gap.x>=0 else -1
	var aligned := absf(gap.y)<51 and absf(absf(gap.x)-hero.STRIKE_GAP)<60
	if not aligned and (not _can_cast(hero, 1, energy, lessons) or (gap/_projection).length()>hero.BLINK_RANGE):
		movement.destination = target_position-Vector2(side*hero.STRIKE_GAP,0)
		return
	movement.direction = Vector2(side,0)
	if not aligned:
		cast.call(1,true)
		_step = 1 if rotation[0]==1 else 0
		return
	for i in rotation.size():
		var slot := rotation[_step]
		_step = (_step+1)%rotation.size()
		if _can_cast(hero, slot, energy, lessons) and _is_worth(hero, slot, targets):
			cast.call(slot,true)
			return

# Skills around the fighter are for a crowd. One enemy costs less energy with the others.
func _is_worth(hero: Hero, slot: int, targets: Array) -> bool:
	match slot + 2:
		hero.KICK: return _crowd(targets, hero.position, hero.KICK_RADIUS) >= 2
		hero.QUAKE: return _crowd(targets, targets[target].position, hero.QUAKE_RADIUS) >= 2
	return true

func _crowd(targets: Array, at: Vector2, radius: float) -> int:
	var count := 0
	for other: Node2D in targets:
		if other.hp > 0 and other != focus.spared() and ((other.position - at) / _projection).length() <= radius: count += 1
	return count

func _saves_for_finale(hero: Hero, lessons: Lessons) -> bool:
	return lessons.is_learned(_profile.skill_slots[Profile.FINALE]) and hero.cooldown(Profile.FINALE) <= 0.0

func _can_cast(hero: Hero, slot: int, energy: float, lessons: Lessons) -> bool:
	var rank := lessons.level_for(_profile.skill_slots[slot]) if lessons != null else 1
	if slot > 0 and lessons != null and not lessons.is_learned(_profile.skill_slots[slot]): return false
	var cost := _profile.energy_cost(slot, rank)
	if lessons != null: cost = _profile.auto_cost(slot, lessons, hero.cooldown(Profile.BOOST_SLOT), _saves_for_finale(hero, lessons))
	return hero.cooldown(slot) <= 0 and energy >= cost
