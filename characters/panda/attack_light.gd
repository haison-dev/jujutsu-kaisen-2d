extends "res://characters/panda/impact.gd"

const Arts := preload("res://characters/panda/arts.gd")
const Light := preload("res://characters/panda/core_light.gd")
const RUSH := 3
const COLORS := [ICE, Color("ff7830"), SUN]

var game: CampusGame
var flash := Light.new()
var front := preload("res://characters/panda/impact.gd").new()
var id := -1
var core := 0
var heat := 0.0
var phase := 0.0
var axis := Vector2.RIGHT

func attach(stage: CampusGame) -> void:
	game = stage
	# The flames rise behind the actor. Only short accents cross the silhouette.
	z_index = -3
	add_child(flash)
	add_child(front)
	front.z_index = 2
	front.draw.connect(_front)
	game.arts.stopped.connect(clear)
	game.combat.skill_ended.connect(_finish)
	clear()

func _finish(slot: int) -> void:
	if id == slot + 2: clear()

func clear() -> void:
	id = -1
	heat = 0.0
	flash.hide()
	hide()

func _process(_dt: float) -> void:
	var arts := game.arts
	if game.revival.waiting or arts.action != RUSH:
		if visible: clear()
		return
	show()
	id = arts.action
	phase = arts.elapsed
	position = game.hero.position
	axis = arts.shot_direction
	heat = smoothstep(0.0, 0.11, phase) * (1.0 - smoothstep(arts.duration() - 0.18, arts.duration(), phase))
	var size := Vector2(1.06, 1.02)
	var offset := Vector2.ZERO
	core = 0
	if id == RUSH:
		var drive := smoothstep(Arts.RUSH_FROM, arts.impact_time(), phase)
		offset = -axis * (42.0 + drive * 53.0)
		size.x += 0.18 * drive
	var opacity := heat * (0.66 if game.hero.buff > 0.0 else 0.92)
	flash.ignite(core, offset, phase, size, opacity)
	queue_redraw()
	front.queue_redraw()

func _draw() -> void:
	if not visible or heat < 0.02: return
	if id == RUSH: _wake()

func _wake() -> void:
	var side := axis.orthogonal()
	var travel := smoothstep(Arts.RUSH_FROM, game.arts.impact_time(), phase)
	for i in 7:
		var lift := float(i - 3) * 24.0
		var span := (98.0 + 44.0 * sin(phase * 34.0 + i * 6.81)) * (1.0 + 0.9 * travel)
		var end := Vector2.UP * 88 + side * lift + axis * 27.0
		var start := end - axis * span + side * lift * 0.64
		streak(start, end, lift * -0.32, 11, SUN if i % 3 == 0 else ICE, heat)
	if not game.arts.connected: return
	var pulse := clampf((phase - game.arts.impact_time()) / 0.23, 0.0, 1.0)
	var size := Vector2(101, 154) * (0.55 + 0.9 * sqrt(pulse))
	var at := Vector2.UP * 93 - axis * 37.0
	crescent(at, size, axis.angle() + PI, 3.26, 28, SUN, 1.0 - pulse)
	crescent(at, size * 1.14, axis.angle() + PI, 2.6, 9, ICE, 1.0 - pulse)

func _front() -> void:
	if not visible or heat < 0.02: return
	var side := game.arts.facing
	for i in 5:
		var u := fposmod(phase * 3.4 + i * 0.38, 1.0)
		var from := Vector2(side * (34.0 - u * 140.0), -18.0 - i * 31.0)
		var tip := from + Vector2(-side * 46.0, (i - 2) * 13.0)
		front.streak(from, tip, side * 5, 4.2, SUN, sin(PI * u) * heat * 0.79)
