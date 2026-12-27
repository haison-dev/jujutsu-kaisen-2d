extends Node2D
# Preview only. Travel owns the stride. The cast clock can change the upper body without restarting either foot.
const Fighter := preload("res://tools/figure/fighter.gd")
const Runner := preload("res://tools/figure/runner_pieces.gd")
const Body := preload("res://characters/figure/body.gd")
const Course := preload("res://tools/figure/nobara/moves.gd")
const Atlas := preload("res://characters/figure/part_atlas.gd")
const PATH := "res://tools/figure/nobara/art/parts"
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
static var _sheet: Atlas

func attach(stage: CampusGame) -> void:
	game = stage
	if stage.is_node_ready(): _setup()
	else: stage.ready.connect(_setup, CONNECT_ONE_SHOT)

func _setup() -> void:
	if not _sheet:
		var image := Image.load_from_file(PATH + ".png")
		image.generate_mipmaps()
		var texture := ImageTexture.create_from_image(image)
		texture.take_over_path(PATH + ".png")
		_sheet = load(PATH + ".tres")
	game.hero.add_child(self)
	game.hero.rig.hide()
	legs = Runner.new(course.of("run"), _sheet)
	for key: String in legs.parts: legs.parts[key].visible = key in LOWER
	add_child(legs)
	fighter = Fighter.new(course, _sheet)
	add_child(fighter)
	game.arts.started.connect(_begin)
	game.arts.stopped.connect(_stop)
	_update()

func _begin(index: int) -> void:
	fighter.idle(game.clock)
	fighter.attack(index)
	face = game.arts.facing

func _stop() -> void:
	previous = Vector2.INF
	fighter.rest(game.clock)

func _process(_delta: float) -> void:
	if game.clock != last_clock or game.map_index != area or game.revival.waiting: _update()

func _update() -> void:
	var hero := game.hero
	hero.rig.hide()
	visible = not game.revival.waiting and not (hero.respawn and hero.respawn.visible)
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
	var distance := (delta / game.PROJECT).length()
	if distance > 0.001:
		var along := delta.x * face
		stride = -1.0 if along < -0.001 else 1.0
		direction = Vector2(along, delta.y) * stride / distance
		phase = fposmod(phase + stride * distance / (course.Stride.STRIDE * Fighter.UNIT * absf(hero.scale.x)), 1.0)
		moving = minf(1.0, moving + distance / Fighter.SETTLE_DISTANCE)
	else:
		moving = move_toward(moving, 0.0, dt / Fighter.SETTLE)
	_pose(action)

func _pose(action: int) -> void:
	var upper := course.idle(game.clock)
	var look := "guard"
	if action >= 0 and not fighter._keys.is_empty():
		var shot := course.sample(fighter._keys, game.arts.elapsed)
		upper = shot[0]
		look = shot[1]
		if game.arts.feet_free(): _aim(upper, game.arts.elapsed)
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
