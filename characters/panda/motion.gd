extends Node2D

const Fighter := preload("res://characters/figure/fighter.gd")
const Moves := preload("res://characters/panda/moves.gd")
const SHEET := preload("res://characters/panda/parts.tres")
const UNIT := Fighter.UNIT * Fighter.Stand.PANDA_SCALE

var game: CampusGame
var fighter := Fighter.new(Moves.new(), SHEET)
var previous := Vector2.INF
var last_time := -1.0
var seal_time := -1.0

func attach(stage: CampusGame) -> void:
	game = stage
	if stage.is_node_ready(): _setup()
	else: stage.ready.connect(_setup, CONNECT_ONE_SHOT)

func _setup() -> void:
	game.hero.add_child(self)
	add_child(fighter)
	game.hero.class_fighter = fighter
	game.arts.started.connect(fighter.attack)
	game.arts.stopped.connect(reset)
	update_pose()

func reset() -> void:
	previous = Vector2.INF
	seal_time = -1.0
	fighter.rest(game.clock)

func seal(progress: float) -> void:
	if progress < 0.0:
		seal_time = -1.0
		if fighter.action == Moves.DOMAIN: fighter.rest(game.clock)
		return
	if fighter.action != Moves.DOMAIN: fighter.attack(Moves.DOMAIN)
	seal_time = progress * fighter.moves.actions[Moves.DOMAIN].time
	fighter.strike(seal_time)

func _process(_delta: float) -> void:
	if game.clock != last_time or game.revival.waiting: update_pose()

func update_pose() -> void:
	var hero := game.hero
	hero.rig.hide()
	visible = not game.revival.waiting and not (hero.is_respawning() and hero.respawn.spirit.visible)
	var dt := clampf(game.clock - last_time, 0.0, Fighter.SETTLE)
	last_time = game.clock
	var delta := hero.position - previous
	previous = hero.position
	if not visible: return
	scale = Vector2.ONE * UNIT
	if seal_time >= 0.0: return
	if game.arts.action >= 0:
		fighter.strike(game.arts.elapsed)
		return
	if fighter.action >= 0: fighter.rest(game.clock)
	if not delta.is_finite() or delta.length() > 130.0:
		fighter.idle(game.clock)
	elif delta.length_squared() < 0.0001:
		fighter.idle(game.clock, dt)
	else:
		var distance := (delta / game.PROJECT).length()
		var axis := Vector2(delta.x * signf(hero.scale.x), delta.y) / distance
		fighter.run(distance / (absf(hero.scale.x) * Fighter.Stand.PANDA_SCALE), axis)

func fist(side: int) -> Vector2:
	var hand := fighter.skin().fist(fighter.pose, side)
	return game.hero.position + hand * UNIT * game.hero.scale

func shoulder(side: int) -> Vector2:
	return game.hero.position + fighter.pose.shoulder[side] * UNIT * game.hero.scale

func wrist(side: int) -> Vector2:
	var skin := fighter.skin()
	var forward := skin.elbow(fighter.pose, side).direction_to(skin.fist(fighter.pose, side))
	var cuff: float = 75.0 * skin.set_data.fist[side] * skin.set_data.scale
	return fist(side) - forward * cuff * UNIT * game.hero.scale
