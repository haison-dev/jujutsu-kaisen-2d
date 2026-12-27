extends Node2D
# Cosmetic effects read combat events and world positions. Only the combat controller applies damage.
const CYAN := Color("38e9ff")
const GOLD := Color("ffb12a")
const DARK := Color("20142d")
const CHEST := Vector2(0,-88)
var game: CampusGame
const NobaraMotion := preload("res://characters/nobara/motion.gd")
var motion: NobaraMotion
const NobaraFX := preload("res://characters/nobara/fx.gd")
var spells: NobaraFX
var caster := false
var impacts: Array[Dictionary] = []
var origin := Vector2.ZERO
var shot := false
var area := -1

func attach(stage: CampusGame) -> void:
	game = stage
	caster = game.class_id == game.Classes.NOBARA
	area = game.map_index
	game.arts.released.connect(_release)
	game.arts.landed.connect(_impact)
	game.arts.stopped.connect(reset)
	z_index = 2
	game.arts.add_child(self)
	if caster:
		motion = NobaraMotion.new()
		motion.attach(stage)
		spells = NobaraFX.new()
		spells.motion = motion
		game.arts.started.connect(spells.prepare)
		add_child(spells)

func reset() -> void:
	if spells: spells.clear()
	impacts.clear()
	shot = false
	area = game.map_index

func _process(_dt: float) -> void:
	if area != game.map_index or game.revival.waiting: reset()
	while impacts and game.clock - impacts.front().time > 0.46: impacts.pop_front()
	if spells: spells.tick()
	queue_redraw()

func _release(index: int) -> void:
	origin = motion.hammer() if motion else game.hero.position + Vector2(game.arts.facing*93,-115)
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
	if index == arts.BOOST:
		impacts.append({"time":game.clock,"p":game.hero.position,"index":index})
		return
	if not arts.connected: return
	if not caster and index in [3,4]:
		impacts.append({"time":game.clock,"p":game.hero.position,"index":index})
	else:
		for p in arts.points:
			impacts.append({"time":game.clock,"p":p + CHEST,"index":index})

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

func _wave(p: Vector2, radius: float, tint: Color, squash: float) -> void:
	draw_set_transform(p, 0.0, Vector2(1.0,squash))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 52, Color(tint, tint.a*0.23), 17,true)
	draw_arc(Vector2.ZERO, radius, 0, TAU, 52, tint, 4,true)
	draw_set_transform(Vector2.ZERO, 0.0)

func _burst(p: Vector2, t: float, index: int) -> void:
	var fade := 1.0-t
	var bloom := 1.0-fade*fade*fade
	var tint := Color(GOLD if index >= 4 else CYAN, fade)
	if index == 6 or (index in [3,4] and not caster):
		_wave(p, 35+bloom*(115 if index == 6 else 175), tint, 0.34)
		if index == 6:
			_wave(p+Vector2.UP*bloom*180,78*fade+18,tint,0.34)
			return
	elif index == 5:
		_wave(p, 84*bloom,tint,1)
		if not caster and t > 0.44: _wave(p, (t-0.44)*180,Color(GOLD,fade),1)
	var power := 0.45 if index < 3 else 1.0
	# Keep tiny fading triangles near the local origin to avoid cancellation at large map coordinates.
	draw_set_transform(p, 0.0)
	for i in 12:
		var axis := Vector2.from_angle(TAU*i/12 + index*0.38)
		var end := axis * (44.0 + (i*43)%71) * power * bloom
		var root := end * t
		var width := axis.orthogonal() * (7*power*fade)
		if not caster and index in [3,4]:
			root.y *= 0.42
			end.y *= 0.42
		if (end - root).length_squared() < 0.25 or width.length_squared() < 0.01: continue
		draw_colored_polygon([root+width,end,root-width],tint)
		draw_line(root,end,Color(Color.WHITE,fade),1.8,true)
	draw_set_transform(Vector2.ZERO, 0.0)

func _draw() -> void:
	if game.revival.waiting: return
	if caster:
		for actor in game.targets:
			if actor.hp <= 0 or actor.nails == 0: continue
			for i in actor.nails:
				var pos: Vector2 = actor.position + Vector2((i-(actor.nails-1)*0.5)*13,-143)
				_nail(pos,Vector2(0.34,0.94),0.63)
		if shot and game.arts.action >= 0: _flight()
	elif game.arts.action == 3 and game.arts.elapsed < game.arts.impact_time():
		var arts := game.arts
		for i in 4:
			var shift := Vector2(0,-48-i*24)
			draw_line(arts.leap_from+shift,game.hero.position+shift,Color(CYAN,0.48-i*0.07),5,true)
	for hit in impacts:
		var t: float = (game.clock-hit.time)/0.46
		if t > 0.0 and t < 1.0: _burst(hit.p,t,hit.index)
