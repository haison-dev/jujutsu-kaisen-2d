extends RefCounted

# Coordinates are projected onto the same plane as movement.
const Effects := preload("res://characters/enemies/enemy_fx.gd")
const RULES := preload("res://world/zones/eishu/finger_bearer/finger_bearer.tres")
var FAN_RANGE: float = RULES.fan_range
var FAN_WIDTH: float = RULES.fan_half_width
var NOVA_RADIUS: float = RULES.nova_radius
var HOLD: float = RULES.hold_seconds
const CORE := Color("fff193")
enum Skill { FAN, NOVA, BOLT }
# Charge follows the cupped hands or the leading fist, relative to the feet.
const FAN_FOCUS := [Vector2(-112,-152), Vector2(-62,-168), Vector2(-19,-125), Vector2(-16,-172),
	Vector2(-29,-188), Vector2(33,-224), Vector2(43,-243), Vector2(33,-224),
	Vector2(-29,-188), Vector2(-102,-194), Vector2(-119,-181)]
const NOVA_FOCUS := [Vector2(-109,-112), Vector2(-85,-171), Vector2(-82,-184), Vector2(-98,-233),
	Vector2(-80,-287), Vector2(-2,-313), Vector2(-80,-287), Vector2(-107,-208),
	Vector2(-64,-106), Vector2(-23,-42)]
var skill := Skill.FAN
var aim := Vector2.LEFT
var bolt_target := Vector2.ZERO
var elapsed := 0.0
var active := false
var hit := false
var cooldown := 0.45
var held := 0.0
# Blows from shikigami keep the pressure up while Megumi stands farther back.
const PRESSURE_SECONDS := 1.5
var pressure := 0.0
var empowered := false

func charge() -> float:
	return RULES.nova_charge if skill == Skill.NOVA else RULES.fan_charge

func duration() -> float:
	return RULES.nova_travel if skill == Skill.NOVA else RULES.fan_travel

func lanes() -> int:
	return 2 if empowered else 1

func ray(i: int) -> Vector2:
	return aim.rotated(0.39*i)

func advance(dt: float, gap: Vector2, actor, can_target := true) -> int:
	var distance := gap.length()
	pressure = maxf(0.0, pressure - dt)
	if (distance <= RULES.hold_radius or pressure > 0.0) and (held > 0 or actor.hp < actor.max_hp):
		held = minf(HOLD, held + dt)
	cooldown = maxf(0,cooldown-dt)
	if not active and cooldown <= 0 and can_target and distance < (225 if skill == Skill.NOVA else 395) and actor.windup <= 0 and actor.attack_time <= 0:
		aim = gap.normalized() if distance > 1 else Vector2.LEFT
		actor.facing = 1 if aim.x <= 0 else -1
		active = true
		empowered = held >= HOLD * 0.5
		hit = false
		elapsed = 0.0
	if not active: return 0
	if skill == Skill.BOLT and elapsed < charge() and can_target:
		bolt_target = gap.limit_length(FAN_RANGE)
		if absf(gap.x) > 1: actor.facing = 1 if gap.x < 0 else -1
	var previous := maxf(elapsed - charge(), 0.0)
	elapsed += dt
	if elapsed < charge(): return 0
	var t := clampf((elapsed-charge())/duration(),0,1)
	var t0 := previous/duration()
	var damage := 0
	if not hit:
		if skill == Skill.FAN:
			for i in range(-lanes(), lanes()+1):
				var v := ray(i) * FAN_RANGE
				if Geometry2D.get_closest_point_to_segment(gap, v*t0, v*t).distance_to(gap) <= FAN_WIDTH:
					damage = RULES.fan_damage
					break
		elif skill == Skill.NOVA and distance <= NOVA_RADIUS and distance >= t0*NOVA_RADIUS-14 and distance <= t*NOVA_RADIUS+14:
			damage = RULES.nova_damage
		elif skill == Skill.BOLT and t >= 1 and can_target and distance <= FAN_RANGE and gap.distance_to(bolt_target) <= FAN_WIDTH:
			damage = RULES.fan_damage
		hit = damage > 0
	if t >= 1:
		active = false
		match skill:
			Skill.FAN: skill = Skill.NOVA
			Skill.NOVA: skill = Skill.BOLT
			Skill.BOLT: skill = Skill.FAN
		cooldown = RULES.empowered_cooldown if empowered else RULES.cooldown
		actor.cooldown = 0.48
	return damage

func shard_points(i: int, t: float) -> PackedVector2Array:
	var v := Vector2.from_angle(i*TAU/16.0)
	var width := v.orthogonal() * 5.0
	var shard := v * maxf(1,t*NOVA_RADIUS)
	var height := 4.0 + sin(t * PI) * (6.0 + 9.0 * absf(sin(i * 4.4)))
	return PackedVector2Array([shard-width,shard+v*height,shard+width])

func aim_end(lane: int, projection: Vector2) -> Vector2:
	return (bolt_target if skill == Skill.BOLT else ray(lane) * FAN_RANGE) * projection

func ground(fx: Node2D, projection: Vector2) -> void:
	if not active: return
	if skill != Skill.NOVA:
		if elapsed >= charge(): return
		var spread := lanes() if skill == Skill.FAN else 0
		for lane in range(-spread, spread + 1):
			Effects.draw_aim(fx, Vector2.ZERO, aim_end(lane, projection), elapsed / charge())
		return
	if elapsed < charge(): return
	fx.draw_set_transform(Vector2.ZERO, 0, projection)
	var r := NOVA_RADIUS
	var t := (elapsed - charge()) / duration()
	Effects.wave(fx, maxf(1, t * r), t)
	for i in 16:
		fx.draw_colored_polygon(shard_points(i, t), Color(CORE, 0.6 * sin(t * PI)))
	fx.draw_set_transform(Vector2.ZERO)
	Effects.impact(fx, Vector2(0, -32), t, r * 0.35)

func bolts(node: Node2D, projection: Vector2, facing: int) -> void:
	if not active or skill == Skill.NOVA or elapsed < charge(): return
	var t := (elapsed-charge())/duration()
	var palm := Vector2(-171.0*facing,-191)
	if t < 0.36:
		Effects.impact(node, palm, t / 0.36, 48.0)
	if skill == Skill.BOLT:
		var pos := bolt_position(palm, bolt_target * projection / FAN_RANGE, t)
		Effects.orb(node, pos, elapsed, 25.0)
		return
	var fade := 1.0 - smoothstep(0.82, 1.0, t)
	for i in range(-lanes(), lanes() + 1):
		var pos := bolt_position(palm, ray(i) * projection, t)
		Effects.orb(node, pos, elapsed + i * 0.08, 25.0, fade)

func bolt_position(palm: Vector2, direction: Vector2, progress: float) -> Vector2:
	var center := direction * FAN_RANGE * progress - Vector2(0, 88)
	# Ease out the palm offset without reversing the bolt on release.
	var weight := pow(maxf(0.0, 1.0 - progress / 0.84), 2)
	return center + (palm + Vector2(0, 88)) * weight

func charge_origin(t: float) -> Vector2:
	var points := NOVA_FOCUS if skill == Skill.NOVA else FAN_FOCUS
	var cursor := clampf(t * points.size() - 0.5, 0.0, points.size() - 1.0)
	var i := int(cursor)
	return points[i].lerp(points[mini(i + 1, points.size() - 1)], smoothstep(0.0, 1.0, cursor - i))

func hand(node: Node2D) -> void:
	if not active or elapsed >= charge(): return
	var t := elapsed/charge()
	var at := charge_origin(t)
	var radius := 9.0 + 25.0 * smoothstep(0.0, 1.0, t)
	Effects.orb(node, at, elapsed, radius, smoothstep(0.0, 0.1, t))
