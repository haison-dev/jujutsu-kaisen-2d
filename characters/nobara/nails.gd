extends Node2D
# Cosmetic effects read combat events and world positions. Only the combat controller applies damage.
const CYAN := Color("38e9ff")
const DARK := Color("20142d")
const CHEST := Vector2(0,-88)
const Pin := preload("res://characters/nobara/pin_anchor.gd")
var game: CampusGame
const NobaraMotion := preload("res://characters/nobara/motion.gd")
var motion: NobaraMotion
const NobaraFX := preload("res://characters/nobara/fx.gd")
var spells: NobaraFX
var techniques := preload("res://characters/nobara/techniques.gd").new()
var domain := preload("res://characters/nobara/domain_fx.gd").new()
var impacts: Array[Dictionary] = []
var origin := Vector2.ZERO
var shot := false
var area := -1

func attach(stage: CampusGame) -> void:
	game = stage
	area = game.map_index
	game.arts.released.connect(_release)
	game.arts.landed.connect(_impact)
	game.arts.stopped.connect(reset)
	z_index = 2
	game.arts.add_child(self)
	motion = NobaraMotion.new()
	motion.attach(stage)
	spells = NobaraFX.new()
	spells.motion = motion
	game.arts.started.connect(spells.prepare)
	add_child(spells)
	add_child(techniques)
	techniques.attach(motion)
	add_child(domain)
	domain.attach(motion)

func reset() -> void:
	if spells: spells.clear()
	techniques.clear()
	impacts.clear()
	shot = false
	area = game.map_index

func _process(_dt: float) -> void:
	if area != game.map_index or game.revival.waiting: reset()
	while impacts and game.clock - impacts.front().time > 0.46: impacts.pop_front()
	if spells: spells.tick()
	techniques.tick()
	domain.tick()
	queue_redraw()

func _release(index: int) -> void:
	origin = motion.hammer()
	if spells and index == NobaraFX.VOLLEY:
		spells.launch = origin
		return
	shot = true

func _impact(index: int) -> void:
	shot = false
	if spells and index >= NobaraFX.VOLLEY:
		spells.land(index)
		return
	var arts := game.arts
	for point in arts.points:
		impacts.append({"time":game.clock, "p":point + CHEST, "index":index})

func _nail(p: Vector2, dir: Vector2, scale_factor: float) -> void:
	var d := dir * scale_factor
	var normal := d.orthogonal()
	var cap := p - 28*d
	draw_line(cap - d*42,p,Color("36ceff70"),6.0*scale_factor,true)
	draw_colored_polygon([cap+normal*4,p+d*6,cap-normal*4],DARK)
	draw_line(cap,p,Color.WHITE,3.0*scale_factor,true)
	draw_line(cap-normal*6,cap+normal*6,DARK,6.0*scale_factor,true)
	draw_line(cap-normal*6,cap+normal*6,CYAN,3.0*scale_factor,true)

func _flight() -> void:
	var arts := game.arts
	var progress := clampf((arts.elapsed-arts.release_time()) / maxf(0.001,arts.impact_time()-arts.release_time()),0,1)
	var point := arts.aim + CHEST
	var dir := origin.direction_to(point)
	if dir.is_zero_approx(): return
	_nail(origin.lerp(point,progress),dir,1.25)

# The point is buried. Only the tapered shank and the bevels of the head catch light.
const SOCKET := [Vector2(-8, 0), Vector2(-1, -3), Vector2(8, 0), Vector2(1, 3)]
const SHAFT := [Vector2(-4.6, -27), Vector2(4.6, -27), Vector2(2.7, 0), Vector2(-2.7, 0)]
const STEEL := [Vector2(-3.2, -25), Vector2(2.8, -25), Vector2(1.3, -1), Vector2(-1.7, -1)]
const EDGE := [Vector2(-3, -22), Vector2(0.5, -24), Vector2(-0.3, -4), Vector2(-1.8, -2)]
const RIM := [
	Vector2(-10, -32), Vector2(-6, -35), Vector2(6, -35), Vector2(10, -32),
	Vector2(10, -27), Vector2(6, -24), Vector2(-6, -24), Vector2(-10, -27)
]
const LIP := [
	Vector2(-8.4, -31), Vector2(8.4, -31), Vector2(8.4, -28),
	Vector2(5.5, -26), Vector2(-5.5, -26), Vector2(-8.4, -28)
]
const FACE := [
	Vector2(-8, -31), Vector2(-5, -33.5), Vector2(5, -33.5),
	Vector2(8, -31), Vector2(5, -29.6), Vector2(-5, -29.6)
]
const GLINT := [Vector2(-8, 1), Vector2(-2, -1), Vector2(6, 0), Vector2(1, 1.5)]

func _embedded(pin: Transform2D) -> void:
	draw_set_transform(pin.origin, pin.y.angle() - PI / 2, Vector2(signf(pin.determinant()), 1))
	draw_colored_polygon(SOCKET, Color("110d25"))
	draw_colored_polygon(SHAFT, DARK)
	draw_colored_polygon(STEEL, Color("63839e"))
	draw_colored_polygon(EDGE, Color("e4fbff"))
	draw_line(Vector2(2.8, -18), Vector2(1.8, -4), Color("63dcff"), 1.0, true)
	draw_colored_polygon(RIM, DARK)
	draw_colored_polygon(LIP, Color("536582"))
	draw_line(Vector2(-5, -29), Vector2(-5, -26), Color("bdd2df"), 3.0, true)
	draw_colored_polygon(FACE, Color("b0cce1"))
	draw_line(Vector2(-6, -32), Vector2(4, -32.8), Color.WHITE, 1.55, true)
	draw_circle(Vector2.ZERO, 7.5, Color("0dbdee38"))
	draw_circle(Vector2.ZERO, 4.0, Color("31e3ffa9"))
	draw_colored_polygon(GLINT, Color("e1ffff"))
	draw_line(Vector2(-1, 3), Vector2(0, -3), Color.WHITE, 1.4, true)

func _burst(p: Vector2, t: float, index: int) -> void:
	var fade := 1.0-t
	var bloom := 1.0-fade*fade*fade
	var tint := Color(CYAN, fade)
	# Keep tiny fading triangles near the local origin to avoid cancellation at large map coordinates.
	draw_set_transform(p, 0.0)
	for i in 12:
		var axis := Vector2.from_angle(TAU*i/12 + index*0.38)
		var end := axis * (44.0 + (i*43)%71) * 0.45 * bloom
		var root := end * t
		var width := axis.orthogonal() * (3.15*fade)
		if (end - root).length_squared() < 0.25 or width.length_squared() < 0.01: continue
		draw_colored_polygon([root+width,end,root-width],tint)
		draw_line(root,end,Color(Color.WHITE,fade),1.8,true)
	draw_set_transform(Vector2.ZERO, 0.0)

func _draw() -> void:
	if game.hero.is_respawning(): return
	for actor in game.targets:
		if actor.hp <= 0 or actor.nails == 0: continue
		if actor is Pin.Trial and actor.kind == Pin.Trial.Kind.EMBER_INSECT and actor.pose == 1: continue
		var base := Pin.mount(actor)
		for i in actor.nails:
			_embedded(Pin.pin(base, i, actor.nails))
		draw_set_transform(Vector2.ZERO, 0.0)
	if shot and game.arts.action >= 0: _flight()
	for hit in impacts:
		var t: float = (game.clock-hit.time)/0.46
		if t > 0.0 and t < 1.0: _burst(hit.p,t,hit.index)
