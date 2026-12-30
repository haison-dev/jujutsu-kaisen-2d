extends Node2D

const Fighter := preload("res://characters/figure/fighter.gd")
const Moves := preload("res://characters/megumi/moves.gd")
const Stand := preload("res://characters/figure/stand.gd")
const SHEET := preload("res://characters/megumi/parts.tres")
const HEAD := preload("res://characters/megumi/head.png")
const FOOT := Vector2(192, 290)
const SCALE := preload("res://world/movement/campus_movement.gd").HERO_SCALE
const STRIDE := Moves.Stride.STRIDE * Fighter.UNIT

# Never changes movement, combat clocks or hit immunity.
class Reaction:
	const DURATIONS := [0.30, 0.46]
	var age := INF
	var duration := 0.0
	var from_front := true
	var _source_x := 0.0

	func hit(source_x: float, heavy: bool) -> void:
		_source_x = source_x
		duration = DURATIONS[int(heavy)]
		age = 0.0

	func active() -> bool:
		return age < duration

	func clear() -> void:
		age = INF

	func advance(dt: float, facing: float) -> void:
		if active():
			age += dt
			from_front = _source_x * facing >= 0

var reaction := Reaction.new()
var fighter := Fighter.new(Moves.new(), SHEET)
var combo := -1
var last_hit := -INF
var seal_start := 0.0

func _init() -> void:
	position = FOOT
	scale = Vector2.ONE * SCALE
	fighter.scale = Vector2.ONE * Fighter.UNIT
	add_child(fighter)

func reset() -> void:
	reaction.clear()
	combo = -1
	last_hit = -INF
	fighter.phase = 0.0
	fighter.rest(0.0)

func breathe(clock: float) -> void:
	fighter.idle(clock)

# The three combo poses come first. Skill IDs here are internal actions, not HUD slots.
func begin_cast(slot: int, clock: float) -> void:
	reaction.clear()
	if slot + 2 == Moves.DOMAIN: seal_start = clock
	if slot == 0:
		combo = (combo + 1) % 3 if clock - last_hit <= 0.85 else 0
		last_hit = clock
	fighter.attack(combo if slot == 0 else slot + 2)

# Close the visible gap to the front of a distant target, leaving combat positions untouched.
const CONTACT_DISTANCE := [105.0, 167.0, 167.0]
func step_in(age: float, gap: float) -> float:
	if combo < 0: return 0.0
	var impact: float = fighter.moves.actions[combo].impact
	var end: float = fighter.moves.actions[combo].time
	var reach := clampf(gap - CONTACT_DISTANCE[combo], 0.0, 68.0)
	return reach * smoothstep(0.03, impact, age) * (1.0 - smoothstep(impact + 0.04, end, age))

# The near leg lifts for both the knee and the kick. Follow the standing ankle
# as the weight transfers, including the frames where the artwork switches.
func support_offset() -> float:
	if fighter.action not in [1, 2]: return 0.0
	var ankles := fighter.pose.ankle
	var unit := Fighter.UNIT * SCALE
	var lift := (ankles[0].y - ankles[1].y) * unit
	return ankles[0].x * unit * smoothstep(2.0, 30.0, lift)

func sample(dt: float, clock: float, delta: Vector2, facing: float, slot: int, age: float) -> void:
	if slot >= 0:
		reaction.clear()
		# The older ritual clock pauses at the clasp. This pose has a full 1.2 s track.
		fighter.strike(clock - seal_start if fighter.action == Moves.DOMAIN else age)
		return
	if fighter.action >= 0: fighter.rest(clock)
	reaction.advance(dt, facing)
	if not delta.is_zero_approx():
		var distance := delta.length()
		fighter.run(distance / SCALE, Vector2(delta.x * facing, delta.y) / distance)
	elif reaction.active():
		var weight := 1.0 - smoothstep(0.2, 1.0, reaction.age / reaction.duration)
		recoil(weight, reaction.from_front)
	else:
		fighter.idle(clock, dt)

func recoil(weight: float, from_front: bool) -> void:
	var side := -1.0 if from_front else 1.0
	var pose := Stand.pose("megumi", 0.0)
	pose.shift(Vector2(side * 44, 32) * weight, side * 0.17 * weight)
	pose.head += side * 0.14 * weight
	pose.upper[0] -= 0.42 * weight
	pose.lower[1] += 0.75 * weight
	fighter.display(pose, "stand")
