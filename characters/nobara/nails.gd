extends Node2D
# Cosmetic effects read combat events and world positions. Only the combat controller applies damage.
const CYAN := Color("38e9ff")
const DARK := Color("20142d")
const CHEST := Vector2(0,-88)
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
		for i in actor.nails:
			var pos: Vector2 = actor.position + Vector2((i-(actor.nails-1)*0.5)*13,-143)
			_nail(pos,Vector2(0.34,0.94),0.63)
	if shot and game.arts.action >= 0: _flight()
	for hit in impacts:
		var t: float = (game.clock-hit.time)/0.46
		if t > 0.0 and t < 1.0: _burst(hit.p,t,hit.index)
