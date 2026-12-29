extends Node2D
# Travel owns the stride. The cast clock changes the upper body without restarting either foot.
const Fighter := preload("res://characters/figure/fighter.gd")
const Runner := preload("res://characters/figure/runner_pieces.gd")
const Body := preload("res://characters/figure/body.gd")
const Course := preload("res://characters/nobara/moves.gd")
const SHEET := preload("res://characters/nobara/parts.tres")
const LOWER := ["leg0", "shoe0", "leg1", "shoe1", "skirt"]
var game: CampusGame
var course := Course.new()
var fighter: Fighter
var legs: Runner
var previous := Vector2.INF
var direction := Vector2.RIGHT
var face := 1.0
var phase := 0.0
var moving := 0.0
var last_clock := -1.0
var area := -1
var stride := 1.0

func attach(stage: CampusGame) -> void:
	game = stage
	if stage.is_node_ready(): _setup()
	else: stage.ready.connect(_setup, CONNECT_ONE_SHOT)

func _setup() -> void:
	game.hero.add_child(self)
	game.hero.rig.hide()
	legs = Runner.new(course.of("run"), SHEET)
	for key: String in legs.parts: legs.parts[key].visible = key in LOWER
	add_child(legs)
	fighter = Fighter.new(course, SHEET)
	add_child(fighter)
	game.hero.class_fighter = fighter
	game.arts.started.connect(_begin)
	game.arts.stopped.connect(_stop)
	_update()

func _begin(index: int) -> void:
	fighter.attack(index)
	face = game.arts.facing

func _stop() -> void:
	previous = Vector2.INF
	fighter.rest(game.clock)

func seal(progress: float) -> void:
	if progress < 0.0:
		if fighter.action == Course.DOMAIN: _stop()
		return
	if fighter.action != Course.DOMAIN:
		moving = 0.0
		legs.hide()
		fighter.attack(Course.DOMAIN)
	fighter.strike(progress * course.actions[Course.DOMAIN].time)
	for key: String in LOWER: fighter.skin().parts[key].visible = true

func seal_center() -> Vector2:
	var skin := fighter.skin()
	var center := skin.fist(fighter.pose, 0).lerp(skin.fist(fighter.pose, 1), 0.5)
	return game.hero.position + center * Fighter.UNIT * Vector2(face, 1) * absf(game.hero.scale.x)

func _process(_delta: float) -> void:
	if game.clock != last_clock or game.map_index != area or game.revival.waiting: _update()

func _update() -> void:
	var hero := game.hero
	hero.rig.hide()
	visible = not game.revival.waiting and not (hero.is_respawning() and hero.respawn.spirit.visible)
	var dt := clampf(game.clock - last_clock, 0.0, 0.12)
	last_clock = game.clock
	if not visible or area != game.map_index or not previous.is_finite() or hero.position.distance_to(previous) > 130.0:
		previous = hero.position
		moving = 0.0
		phase = 0.0
		area = game.map_index
	if not visible: return
	var delta := hero.position - previous
	previous = hero.position
	var action := game.arts.action
	face = game.arts.facing
	# The sprite's parent may be walking away from the target.
	scale = Fighter.UNIT * Vector2(face * signf(hero.scale.x), 1)
	if fighter.action == Course.DOMAIN and game.skills.class_domain.is_sealing: return
	var distance := (delta / game.PROJECT).length()
	# The hammer lunge moves the hero too, but its feet follow the leap keys.
	if action >= 0 and not game.arts.feet_free():
		moving = 0.0
	elif distance > 0.001:
		var along := delta.x * face
		stride = -1.0 if along < -0.001 else 1.0
		direction = Vector2(along, delta.y) * stride / distance
		phase = fposmod(phase + stride * distance / (course.Stride.STRIDE * Fighter.UNIT * absf(hero.scale.x)), 1.0)
		moving = minf(1.0, moving + distance / Fighter.SETTLE_DISTANCE)
	else:
		moving = move_toward(moving, 0.0, dt / Fighter.SETTLE)
	_pose(action)

func _pose(action: int) -> void:
	var upper: Body
	var look := "stand"
	if action >= 0 and not fighter._keys.is_empty():
		var shot := course.sample(fighter._keys, game.arts.elapsed)
		upper = shot[0]
		look = shot[1]
		if action in [game.arts.SHOCK, game.arts.FOREST] and game.arts.elapsed >= course.actions[action].launch and game.arts.elapsed <= game.arts.impact_time():
			# The guard and the squat have different soles. Keep the heel-side foot planted through the change.
			course._foot(upper, look, 1, course.ball(fighter._keys[2][1], "guard", 1).x)
		if action == game.arts.FLASH: _jump(upper, game.arts.elapsed)
		if game.arts.feet_free(): _aim(upper, game.arts.elapsed)
	else:
		if fighter.action >= 0: fighter.rest(game.clock)
		upper = Fighter.Stand.pose(course.who, game.clock - fighter._rest_from)
	var weight := smoothstep(0.0, 1.0, moving)
	var split := weight > 0.0 and (action >= 0 or game.arts.look() != 0.0)
	if weight > 0.0:
		var run := course.run(phase, direction)
		if split:
			# Keep the waist attached to the running skirt even at maximum reach.
			run.mix(upper, 1.0 - weight)
			upper.shift(run.hips - upper.hips)
			upper.bounce = run.bounce
			legs.show_pose(run)
		else:
			upper.mix(run, weight)
			if weight >= 0.5: look = "run"
	legs.visible = split
	fighter.display(upper, look)
	for key: String in LOWER: fighter.skin().parts[key].visible = not split

# Follow close targets with the head and swing the hammer towards the projectile's line.
func _aim(upper: Body, t: float) -> float:
	var throw := game.arts.release_time()
	var direction_to_target := game.arts.shot_direction
	var tilt := atan2(direction_to_target.y, absf(direction_to_target.x))
	var weight := smoothstep(throw*0.25, throw, t) * (1.0 - smoothstep(game.arts.impact_time(), game.arts.duration(), t))
	var angle := clampf(tilt * 0.46, -0.53, 0.48) * weight
	upper.upper[1] -= angle
	upper.lower[1] -= angle
	upper.head += angle * 0.36
	return angle

func doll() -> Vector2:
	var hand := fighter.skin().fist(fighter.pose, 0)
	return game.hero.position + (hand + Vector2(30, -55)) * Fighter.UNIT * Vector2(face, 1) * absf(game.hero.scale.x)

# One airborne arc on approach and another on retreat. The controller supplies all horizontal motion.
func _jump(pose: Body, seconds: float) -> void:
	var row := course.actions[game.arts.FLASH]
	var outbound: bool = seconds <= row.impact
	var u := inverse_lerp(game.arts.FLASH_FROM, row.impact, seconds) if outbound else inverse_lerp(row.impact, row.time, seconds)
	if u <= 0.0 or u >= 1.0: return
	var rise := Vector2.UP * 4.0 * u * (1.0 - u) * (117.0 if outbound else 168.0)
	pose.shift(rise)
	for side in 2: pose.ankle[side] += rise

# The striking face of the hammer, measured on the source paintings. Follow the wrist through the swing.
func hammer_head(seconds: float) -> Vector2:
	var shot := course.sample(fighter._keys, seconds)
	if game.arts.action == game.arts.FLASH: _jump(shot[0], seconds)
	var tip := Vector2(88, 776) if shot[1] == "guard" else Vector2(1167, 880)
	if shot[1] == "doll": tip = Vector2(1038, 370)
	return _wrist_mark(shot, 1, tip)

func doll_nail(seconds: float) -> Vector2:
	return _wrist_mark(course.sample(fighter._keys, seconds), 0, Vector2(1044, 380))

func _wrist_mark(shot: Array, side: int, tip: Vector2) -> Vector2:
	var pose: Body = shot[0]
	var row := course.of(shot[1])
	var bone: Vector2 = row.wrist[side] - row.elbow[side]
	var angle := Runner.down(bone) - pose.lower[side]
	var wrist: Vector2 = Runner.elbow_at(row, pose, side) + bone.rotated(angle) * row.arm[side] * row.scale
	var end: Vector2 = wrist + (tip - row.wrist[side]).rotated(angle + pose.wrist[side]) * row.fist[side] * row.scale
	return end * Fighter.UNIT * absf(game.hero.scale.x)

func hammer() -> Vector2:
	# The release event comes before the frame is painted. Sample the instant of contact, not the previous wrist.
	var shot := course.sample(fighter._keys, game.arts.release_time())
	var pose: Body = shot[0]
	var angle := 0.0
	if game.arts.feet_free():
		angle = _aim(pose, game.arts.release_time())
		if moving > 0.0: pose.shift(legs_pose_hips() - pose.hips)
	fighter.display(pose, shot[1])
	var hand := fighter.skin().fist(pose, 1)
	var offset := Vector2(45, -132 if game.arts.action < 3 else 20).rotated(angle)
	return game.hero.position + (hand + offset) * Fighter.UNIT * Vector2(game.arts.facing,1) * absf(game.hero.scale.x)

func legs_pose_hips() -> Vector2:
	return fighter.pose.hips.lerp(course.run(phase,direction).hips,smoothstep(0.0,1.0,moving))
