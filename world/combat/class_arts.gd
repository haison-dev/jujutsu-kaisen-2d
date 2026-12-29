extends Node2D

# The fights of Nobara and Panda. The stage keeps one of these for the whole session.
# Cooldowns and the boost stay on the hero, so the skill bar reads every class the same way.
# Actions are numbered like those of Yuji: 0–2 basic combo, 3–5 the skills, 6 the boost, 7–10 the later skills.
# The first three signals carry the action whose pose is shown and are for the motion of the body.
# Slots 5–8 report their blows through the combat rules instead.
signal started(action: int)
signal released(action: int)
signal landed(action: int)
signal stopped

const Target := preload("res://world/combat/combat_target.gd")
const Movement := preload("res://world/movement/campus_movement.gd")
const Classes := preload("res://characters/character_classes.gd")
const COMBO := 3
const BOOST := 6
const BOOST_SLOT := 4
const COMBO_REST := 0.48
# A press during a throw starts the next one. After the last throw the body keeps
# facing the target for a moment, so tapping slowly does not make it flip.
const PRESS_BUFFER := 0.2
const LOOK_HOLD := 0.12
# Stopping to turn around must not become a chase.
const TURN_PAUSE := 0.25
# How much closer someone else has to be before a running fighter leaves the last victim.
const SWITCH_MARGIN := 120.0
const THROW_SECONDS := 0.22

var stage: CampusGame
var action := -1
var elapsed := 0.0
# Feet of the chosen target, updated until the blow.
var aim := Vector2.ZERO
# Feet of everyone hit by the current action.
var points: Array[Vector2] = []
var leap_from := Vector2.ZERO
var connected := false
# Blows of the current action already dealt.
var beat := 0
var facing: float:
	get: return stage.movement.facing
# Basic attacks do not stop the feet of this class.
var kites := false
# From the feet of the fighter to the feet of the target, on screen.
var shot_direction: Vector2:
	get:
		var way := stage.hero.position.direction_to(aim)
		return Vector2(facing, 0) if way.is_zero_approx() else way
# One row per action: whole length, moment of the blow or of every blow, and moment a nail leaves the hand.
# Later skills also name the older action that lends its pose, the radius, whether it is around the fighter and whether
# it heals like an area.
var moves: Array[Dictionary] = []
# How far each slot reaches. Zero means a blow by hand and a negative number a skill that needs nobody.
var reach: Array[float] = []
var _victim := -1
var _combo := 0
var _combo_until := 0.0
var _resolved := false
var _pressed_until := -1.0
var _look_until := -1.0
var _turning_until := -1.0
var _held_from_run := false

static func create(class_id: StringName) -> Node2D:
	match class_id:
		Classes.NOBARA: return load("res://characters/nobara/arts.gd").new()
		Classes.PANDA: return load("res://characters/panda/arts.gd").new()
	return null

func duration() -> float:
	return moves[action].time

# The next blow, or the last one once all have been dealt.
func impact_time() -> float:
	var beats: Array = moves[action].get("beats", [])
	return moves[action].impact if beats.is_empty() else beats[mini(beat, beats.size() - 1)]

func _beat_count() -> int:
	return maxi(1, moves[action].get("beats", []).size())

func release_time() -> float:
	return moves[action].get("release", impact_time())

func clear() -> void:
	var interrupted := action >= 0
	action = -1
	elapsed = 0.0
	_victim = -1
	_combo = 0
	_resolved = false
	beat = 0
	connected = false
	points.clear()
	stage.combat.cancel_skills()
	forget_press()
	_look_until = -1.0
	_turning_until = -1.0
	_held_from_run = false
	if interrupted: stopped.emit()

func press() -> void:
	_pressed_until = stage.clock + PRESS_BUFFER

func is_pressed() -> bool:
	return stage.clock < _pressed_until

func forget_press() -> void:
	_pressed_until = -1.0

func feet_free() -> bool:
	return kites and action >= 0 and action < COMBO

# Which way the body must face while the feet run. Zero lets the feet decide.
func look() -> float:
	return facing if feet_free() or stage.clock < _look_until else 0.0

func track_run(running: bool, held: bool) -> void:
	if running:
		_turning_until = stage.clock + TURN_PAUSE
		_held_from_run = held
	elif not held:
		_held_from_run = false

# Attack only what is already in reach. A new press after stopping may walk up to a target.
func stays_put() -> bool:
	return _held_from_run or stage.clock < _turning_until

# The selected target, else the last victim or someone clearly closer.
func pick_in_reach() -> int:
	var origin := stage.hero.position
	var focus := stage.auto_combat.focus
	if _can_reach(focus.index): return focus.index
	var nearest := focus.nearest(stage.targets, origin)
	if not _can_reach(nearest): return -1
	if not _can_reach(_victim): return nearest
	var lead := sqrt(_distance(stage.targets[_victim], origin)) - sqrt(_distance(stage.targets[nearest], origin))
	return nearest if lead > SWITCH_MARGIN else _victim

func _can_reach(index: int) -> bool:
	return _alive(index) and stage.strike.in_reach(0, stage.hero.position, stage.targets[index].position)

func cast(slot: int) -> void:
	if stage.clock > _combo_until: _combo = 0
	forget_press()
	_look_until = -1.0
	action = _combo if slot == 0 else slot + 2
	_combo = (_combo + 1) % COMBO if slot == 0 else 0
	elapsed = 0.0
	_resolved = false
	beat = 0
	connected = false
	points.clear()
	_victim = stage.strike.victim if stage.strike.needs_target(slot) else -1
	leap_from = stage.hero.position
	aim = stage.targets[_victim].position if _victim >= 0 else stage.hero.position
	_face()
	stage.hero.stop_respawn()
	started.emit(moves[action].get("look", action))
	if action > BOOST: stage.combat.begin_skill(slot, _center(), _radius())

# The stage moves and poses a fighter whose feet are running.
func advance(dt: float, running := false) -> void:
	var before := elapsed
	elapsed += dt * stage.progress.stat("attack_speed") if action < COMBO else dt
	if not _resolved and stage.strike.needs_target(_slot()):
		if not _alive(_victim): _victim = pick_in_reach() if feet_free() else stage.auto_combat.focus.nearest(stage.targets, stage.hero.position, {}, stage.hero.position, stage.Strike.RANGE)
		if _victim >= 0: aim = stage.targets[_victim].position
		_move(before)
		stage.hero.position = stage.constrain(stage.hero.position)
		_face()
	elif _resolved:
		_recover(before)
	if moves[action].has("release") and before < release_time() and elapsed >= release_time(): released.emit(action)
	if not running: stage.hero.pose(dt, 0.0, false, Vector2.RIGHT, action == BOOST)

# The blow itself. Returns the action that hit something, or -1.
func resolve() -> int:
	if action < 0: return -1
	var current := action
	var hit := false
	while action == current and not _resolved and elapsed >= impact_time():
		var had_landed := connected
		_deal()
		hit = hit or (connected and not had_landed)
	# A last blow can end the encounter and load the zone again.
	if action >= 0 and elapsed >= duration():
		if not connected and action != BOOST: stage.combat.reset_chain()
		_combo_until = stage.clock + COMBO_REST
		if feet_free() and stage.movement.velocity != Vector2.ZERO: _look_until = stage.clock + LOOK_HOLD
		action = -1
		elapsed = 0.0
		if current > BOOST and stage.combat.lasting_left(current - 2) <= 0.0: stage.combat.end_skill(current - 2)
	return current if hit else -1

func _deal() -> void:
	var current := action
	var blow := beat
	var at := _center()
	var radius := _radius()
	points.clear()
	_resolved = blow + 1 >= _beat_count()
	if action == BOOST: stage.hero.buff = stage.hero.buff_seconds
	elif _victim >= 0: _strike(stage.targets[_victim])
	elif not stage.strike.needs_target(_slot()): _strike(null)
	if current <= BOOST: landed.emit(current)
	else: stage.combat.skill_struck.emit(current - 2, blow, at, radius, points.duplicate())
	if action == current: beat = blow + 1

# Where a later skill lands and how far it reaches there.
func _center() -> Vector2:
	return stage.hero.position if moves[action].get("around", false) else aim

func _radius() -> float:
	var radius: Variant = moves[action].get("radius", 0.0)
	return (radius[mini(beat, radius.size() - 1)] if radius is Array else radius) * (1.0 + float(_branch().get("radius_bonus", 0.0)))

# Everyone inside the area of a later skill, nearest first.
func _crowd(limit := 0) -> Array[Target]:
	return stage.combat.around(_center(), _radius(), stage.targets, limit, stage.auto_combat.focus.spared())

func _count_around(at: Vector2, radius: float) -> int:
	return stage.combat.around(at, radius, stage.targets, 0, stage.auto_combat.focus.spared()).size()

func automate() -> void:
	if evade(): return
	var auto := stage.auto_combat
	var pickup := stage.auto_pickup()
	if pickup.is_finite():
		auto.collecting = true
		stage.destination = pickup
		return
	if auto.collecting:
		auto.collecting = false
		stage.destination = Vector2.INF
	if auto.target < 0: return
	var mob: Target = stage.targets[auto.target]
	for slot in auto.rotation:
		if _ready_for(slot, mob):
			stage.cast(slot, true)
			return
	stage.destination = stage.strike.landing(stage.hero.position, mob.position, stage.constrain)

func _ready_for(slot: int, mob: Target) -> bool:
	if slot > 0:
		if not stage.progress.lessons.is_learned(stage.combat.profile.skill_slots[slot]) or stage.hero.cooldown(slot) > 0.0: return false
		if stage.energy < stage.combat.profile.auto_cost(slot, stage.progress.lessons, stage.hero.cooldown(BOOST_SLOT), _saves_for_finale(mob)): return false
	return stage.strike.in_reach(0 if slot == BOOST_SLOT else slot, stage.hero.position, mob.position) and worth(slot, mob)

func _saves_for_finale(mob: Target) -> bool:
	var finale := stage.combat.profile.FINALE
	return stage.progress.lessons.is_learned(stage.combat.profile.skill_slots[finale]) and stage.hero.cooldown(finale) <= 0.0 and worth(finale, mob)

# Classes that fight from afar step out of danger before Auto picks an attack.
func evade() -> bool:
	return false

# Whether Auto should spend a skill now.
func worth(_slot: int, _mob: Target) -> bool:
	return true

# Close the gap a victim opened during the wind-up, arriving exactly at the blow.
func _move(before: float) -> void:
	if _victim < 0 or reach[_slot()] > 0.0 or stage.strike.in_reach(0, stage.hero.position, aim): return
	_glide(before, 0.0, stage.strike.landing(stage.hero.position, aim, stage.constrain))

# After the last blow.
func _recover(_before: float) -> void:
	pass

func _glide(before: float, from: float, goal: Vector2) -> void:
	if elapsed <= from: return
	var left := impact_time() - maxf(before, from)
	var share := 1.0 if elapsed >= impact_time() or left <= 0.0 else (elapsed - maxf(before, from)) / left
	stage.hero.position = stage.hero.position.lerp(goal, share)

func _strike(_target: Target) -> void:
	pass

func _slot() -> int:
	return 0 if action < COMBO else action - 2

func _alive(index: int) -> bool:
	return index >= 0 and index < stage.targets.size() and stage.targets[index].hp > 0

func _face() -> void:
	if action != BOOST and not is_equal_approx(aim.x, stage.hero.position.x):
		stage.direction = Vector2(signf(aim.x - stage.hero.position.x), 0.0)
		stage.movement.facing = stage.direction.x
	stage.hero.scale = Vector2(facing, 1) * Movement.HERO_SCALE

func _branch() -> Dictionary:
	return stage.progress.branch(String(stage.combat.profile.skill_slots[_slot()]))

# Living targets around a point, nearest first.
func _around(at: Vector2, radius: float) -> Array[Target]:
	var found: Array[Target] = []
	for target: Target in stage.targets:
		if target.hp > 0 and ((target.position - at) / stage.PROJECT).length() <= radius: found.append(target)
	found.sort_custom(func(a: Target, b: Target) -> bool: return _distance(a, at) < _distance(b, at))
	return found

func _distance(target: Target, at: Vector2) -> float:
	return ((target.position - at) / stage.PROJECT).length_squared()

func _hit(target: Target, multiplier := 1.0, pierce := 0.0) -> void:
	if not is_instance_valid(target) or target.hp <= 0: return
	var progress := stage.progress
	points.append(target.position)
	connected = true
	stage.combat.land(target, _base(), _curse_weight(), multiplier * _boost(target), progress, pierce, action < COMBO)
	if is_instance_valid(target): target.press()

func _base() -> int:
	var profile := stage.combat.profile
	return profile.action_damage[action] + (stage.progress.lessons.power(profile.skill_slots[action - 2]) if action >= COMBO else 0)

func _curse_weight() -> float:
	return stage.progress.class_stat("basic_curse", 0.0) if action < COMBO else stage.progress.class_stat("skill_curse", 0.0)

func _boost(target: Target) -> float:
	var result := stage.combat.boost(stage.progress) if stage.hero.buff > 0.0 else 1.0
	if action == COMBO - 1 and target.level > 0: result *= 1.0 + stage.progress.stat("combo_finisher")
	return result

func is_area() -> bool:
	return action in [3, 4] or (action > BOOST and moves[action].get("area", false))

# Throws a target away from a point, or towards it with a negative distance. It stops at the edge of the zone.
func _throw(target: Target, from: Vector2, distance: float) -> void:
	var gap := (target.position - from) / stage.PROJECT
	var way := Vector2(facing, 0) if gap.is_zero_approx() else gap.normalized()
	target.shove(stage.constrain(target.position + way * distance * stage.PROJECT), THROW_SECONDS)
