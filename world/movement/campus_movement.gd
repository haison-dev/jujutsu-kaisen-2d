extends RefCounted

const Gate := preload("res://world/zones/gate.gd")
const Zone := preload("res://world/zones/zone.gd")
const Hero := preload("res://characters/yuji/yuji.gd")

const SPEED := 450.0
const HERO_SCALE := 0.98

var destination := Vector2.INF
var direction := Vector2.RIGHT
var facing := 1.0
# Ground covered on screen per second in the last step. Zero while standing.
var velocity := Vector2.ZERO

var _projection: Vector2
var _yard: Rect2
var _growth := 1.0
# The last step toward a goal was stopped short by someone's body.
var blocked := false
# Look for a way around when blocked. Fights keep their own rules for bodies in the way.
var detours := false
const DETOUR_DELAY := 0.1
var _detour: Array[Vector2] = []
var _detour_goal := Vector2.INF
var _detour_wait := 0.0
var _zone: Zone
const Ground := preload("res://world/movement/ground_collision.gd")
var ground: Ground

func _init(projection: Vector2, yard: Rect2, npcs: Array[Vector2]) -> void:
	_projection = projection
	_yard = yard
	ground = Ground.new(projection,yard)
	ground.fixed = npcs

func enter(zone: Zone) -> void:
	_zone = zone
	_yard = zone.yard
	_growth = zone.growth
	ground.bounds = _yard

func input_axis() -> Vector2:
	var x := int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var y := int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	return Vector2(x, y).normalized()

func constrain(point: Vector2) -> Vector2:
	var bounded := point.clamp(_yard.position, _yard.end)
	# Keep the lower corners clear of waterside rocks, shrubs and lanterns.
	var edge := minf(bounded.x-_yard.position.x, _yard.end.x-bounded.x)/_growth
	bounded.y = minf(bounded.y, _yard.end.y-136*_growth*(1-smoothstep(90,580,edge)))
	return bounded

func _can_stand(point: Vector2) -> bool:
	var allowed := constrain(point)
	if _zone: allowed = _zone.constrain(allowed)
	return allowed.is_equal_approx(point)

func face_npc(hero: Hero, at: Vector2) -> void:
	facing = 1.0 if hero.position.x < at.x else -1.0
	direction = Vector2(facing, 0)
	hero.scale.x = facing*HERO_SCALE

func arrive(hero: Hero, gate: Gate) -> void:
	direction = gate.at.direction_to(gate.arrival)
	if is_zero_approx(direction.x):
		facing = -1 if gate.arrival.x > _yard.get_center().x else 1
	else:
		facing = signf(direction.x)
	hero.position = gate.arrival
	destination = Vector2.INF
	hero.heading = Vector2(direction.x * facing, direction.y)
	hero.scale = Vector2(facing, 1)*HERO_SCALE

func advance(dt: float, hero: Hero, old: Vector2, axis: Vector2, in_campus: bool, live_targets: Callable, preferred := -1, speed_bonus := 0, look := 0.0) -> void:
	var goal := destination if axis == Vector2.ZERO else Vector2.INF
	var stride := (SPEED + speed_bonus) * dt
	_detour_wait = maxf(0.0, _detour_wait - dt)
	if not detours or goal != _detour_goal: _detour.clear()
	_detour_goal = goal
	var aim := goal if _detour.is_empty() else _detour[0]
	if hero.action==3 and hero.elapsed<hero.VANISH and hero.elapsed+dt>=hero.VANISH:
		direction = hero.blink_to_nearest(live_targets.call(), _projection, constrain, facing, preferred)
	elif hero.action<0:
		if axis!=Vector2.ZERO:
			direction = axis
			hero.position += axis*_projection*stride
		elif destination.is_finite():
			var gap := (aim-old)/_projection
			if not gap.is_zero_approx():
				direction = gap.normalized()
			hero.position += gap.limit_length(stride)*_projection
			if gap.length() <= stride:
				hero.position = aim
	hero.position = constrain(hero.position)
	if hero.action < 0 and hero.position != old:
		hero.position = constrain(ground.move(old,hero.position,in_campus,aim))
	if look != 0.0:
		facing = look
	elif absf(direction.x)>0.01:
		facing = signf(direction.x)
	hero.scale = Vector2(facing, 1)*HERO_SCALE
	hero.heading = Vector2(direction.x*facing, direction.y)
	var travel: float = ((hero.position-old)/_projection).length()
	velocity = (hero.position-old)/dt if hero.action < 0 and dt > 0.0 else Vector2.ZERO
	blocked = goal.is_finite() and hero.action < 0 and travel < stride * 0.1 and not hero.position.is_equal_approx(aim)
	if not _detour.is_empty() and hero.position.is_equal_approx(aim): _detour.pop_front()
	# Bodies keep moving, so a detour is only good for a moment.
	if detours and _detour_wait <= 0.0 and (blocked or not _detour.is_empty()):
		_detour_wait = DETOUR_DELAY
		_detour = ground.find_detour(hero.position, goal, in_campus, _can_stand)
	if goal.is_finite() and (hero.position.is_equal_approx(goal) or (hero.position.is_equal_approx(old) and _detour.is_empty())):
		destination = Vector2.INF
	var axis_local: Vector2 = (hero.position - old) * Vector2(facing, 1) / travel if travel > 0 else Vector2.ZERO
	hero.pose(dt, travel, travel>0 and hero.action<0, axis_local)
