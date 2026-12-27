extends "res://characters/enemies/forest_curse.gd"

# Circles the target, stops to aim, then dives in a straight line. Stepping aside avoids it.
const MISSION := preload("res://world/zones/theatre/s05.tres")
enum Flight { ORBIT, AIM, DIVE, REST }
const ORBIT_RADIUS := 235.0
const ORBIT_SPEED := 190.0
const AIM_SECONDS := 0.75
const DIVE_SPEED := 760.0
const DIVE_LENGTH := 400.0
const DIVE_WIDTH := 62.0
const REST_SECONDS := 0.9
const DAMAGE := 9
const SIGHT := 480.0
const LEASH := 615.0
var flight := Flight.ORBIT
var dive_from := Vector2.ZERO
var dive_to := Vector2.ZERO
var _rest_left := 0.0
var _has_hit := false

func setup(point: Vector2, _species: int) -> void:
	super(point, Spawn.Kind.HOPPING_CURSE)
	title = MISSION.enemy
	max_hp = MISSION.mob_hp
	hp = max_hp

func reset() -> void:
	super()
	flight = Flight.ORBIT
	_rest_left = 0.0
	_has_hit = false

func pursue(dt: float) -> int:
	if hp <= 0: return 0
	moving = false
	hit_curse_weight = 0.0
	if stun_left > 0.0:
		# Being stunned breaks the attack.
		if flight != Flight.ORBIT: _rest()
		return 0
	cooldown = maxf(0.0, cooldown - dt)
	match flight:
		Flight.AIM: _aim(dt)
		Flight.DIVE: return _dive(dt)
		Flight.REST:
			_rest_left -= dt
			if _rest_left <= 0.0: flight = Flight.ORBIT
		Flight.ORBIT: _orbit(dt)
	return 0

func _orbit(dt: float) -> void:
	var prey := get_target_position()
	var offset := (position - prey) / field.projection
	if not prey.is_finite() or offset.length() > SIGHT or (prey - home).length() > LEASH:
		patrol(dt)
		return
	returning = true
	patrol_wait = 0.0
	if absf(offset.x) > 1: facing = 1 if offset.x > 0 else -1
	if cooldown <= 0.0 and offset.length() <= DIVE_LENGTH - DIVE_WIDTH:
		flight = Flight.AIM
		# Megumi's targeting leaves an enemy alone while windup is running.
		windup = AIM_SECONDS
		var heading := -offset.normalized() if not offset.is_zero_approx() else Vector2(-facing, 0)
		dive_from = position
		dive_to = field.constrain(position + heading * DIVE_LENGTH * field.projection)
		return
	var goal := prey + offset.rotated(0.5 * patrol_side).normalized() * ORBIT_RADIUS * field.projection
	_walk_to(dt, field.constrain(goal), ORBIT_SPEED)

func _aim(dt: float) -> void:
	windup = maxf(0.0, windup - dt)
	if windup > 0.0: return
	flight = Flight.DIVE
	dive_from = position
	_has_hit = false

func _dive(dt: float) -> int:
	var before := position
	var travel := (dive_to - position) / field.projection
	var step := DIVE_SPEED * move_factor() * dt
	moving = step > 0.0
	position += travel.limit_length(step) * field.projection
	var inflicted := 0
	if not _has_hit:
		var prey := get_target_position()
		if prey.is_finite() and _crossed(before, prey):
			_has_hit = true
			var damage := roundi(DAMAGE * power)
			if _targets_summon: summon_target.take_hit(damage)
			else: inflicted = damage
	if step <= 0.0 or travel.length() <= step: _rest()
	return inflicted

func _crossed(before: Vector2, prey: Vector2) -> bool:
	var at := prey / field.projection
	return Geometry2D.get_closest_point_to_segment(at, before / field.projection, position / field.projection).distance_to(at) <= DIVE_WIDTH

func _rest() -> void:
	flight = Flight.REST
	windup = 0.0
	_rest_left = REST_SECONDS
	cooldown = TIMING.curse_attack_cooldown

func attack_phase() -> float:
	match flight:
		Flight.AIM: return 1.0 - windup / AIM_SECONDS
		Flight.DIVE: return 1.0 + 0.49 * ((position - dive_from) / field.projection).length() / DIVE_LENGTH
	return -1.0

func attack_drive() -> float:
	match flight:
		Flight.AIM: return -0.5 * (1.0 - windup / AIM_SECONDS)
		Flight.DIVE: return 1.0
	return 0.0

# The base patrol also stands still during its own attack timers.
func patrol(dt: float) -> void:
	if flight == Flight.ORBIT: super(dt)
