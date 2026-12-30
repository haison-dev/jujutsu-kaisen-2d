extends "res://characters/panda/impact.gd"

const Arts := preload("res://characters/panda/arts.gd")
const Light := preload("res://characters/panda/core_light.gd")
const RUSH := 3
const SLAM := 4
const PALM := 5
const CINDER := Color("ff7830")
const COLORS := [ICE, CINDER, SUN]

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
	prepare_stroke(CINDER, Color("a41321"))
	# The flames rise behind the actor. Only short accents cross the silhouette.
	z_index = -4
	add_child(flash)
	add_child(front)
	front.z_index = 3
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
	var left := game.combat.lasting_left(5)
	var guard := left > 0.0 and (arts.action < RUSH or arts.action == Arts.BOOST)
	if game.revival.waiting or (not guard and arts.action not in [RUSH, SLAM, PALM, Arts.GUARD, Arts.HORN, Arts.QUAKE, Arts.CORES]):
		if visible: clear()
		return
	show()
	id = Arts.GUARD if guard else arts.action
	phase = game.clock if guard else arts.elapsed
	position = game.hero.position
	axis = arts.shot_direction
	if guard:
		heat = (0.42 + 0.10 * sin(phase * TAU * 2.0 / 1.35)) * smoothstep(0.0, 0.31, left)
	else:
		heat = smoothstep(0.0, 0.11, phase) * (1.0 - smoothstep(arts.duration() - 0.18, arts.duration(), phase))
		if id == Arts.GUARD and left > 0.0: heat = maxf(heat, 0.48)
	var size := Vector2(1.06, 1.02)
	var offset := Vector2.ZERO
	core = 0
	if id in [RUSH, Arts.HORN]:
		var drive := smoothstep(Arts.HORN_FROM if id == Arts.HORN else Arts.RUSH_FROM, arts.impact_time(), phase)
		offset = -axis * (42.0 + drive * 53.0)
		size.x += 0.18 * drive
		if id == Arts.HORN:
			core = 2
			offset -= axis * 39.0
			size.y = 1.08
	elif id == SLAM:
		core = 1
		var raised := smoothstep(0.0, 0.24, phase)
		var drop := smoothstep(0.24, arts.impact_time(), phase)
		size = Vector2(0.88 + drop * 0.34, 1.01 + raised * (1.0 - drop) * 0.19)
		offset = Vector2(-game.arts.facing * 19.0, 0.0)
	elif id == PALM:
		core = 1
		var extend := smoothstep(0.24, arts.impact_time(), phase)
		offset = -axis * (31.0 + 51.0 * extend)
		size = Vector2(0.89 + 0.17 * extend, 1.1)
	elif id == Arts.GUARD:
		size = Vector2(0.79, 1.03)
		phase = game.clock
	elif id == Arts.QUAKE:
		core = 2
		var beats: Array = arts.moves[id].beats
		var lift := smoothstep(0.0, 0.27, phase) * (1.0 - smoothstep(0.27, beats[0], phase))
		var recoil := 0.0
		if arts.beat > 0: recoil = 1.0 - smoothstep(0.0, 0.25, phase - beats[arts.beat - 1])
		size = Vector2(1.04 + 0.31 * recoil, 1.01 + 0.17 * lift)
		offset = Vector2(-arts.facing * 17.0, -37.0 * lift)
	elif id == Arts.CORES:
		var beats: Array = arts.moves[id].beats
		for i in 2:
			if phase >= lerpf(beats[i], beats[i + 1], 0.45): core += 1
		var focus := smoothstep(beats[core] - 0.21, beats[core], phase)
		var release := smoothstep(beats[core], beats[core] + 0.21, phase)
		size = Vector2(0.98 + focus * 0.19, 1.03 + core * 0.04 + 0.08 * (focus - release))
		offset = Vector2(-arts.facing * (42.0 - 28.0 * release), 0.0)
	var opacity := heat * (0.66 if game.hero.buff > 0.0 else 0.92)
	flash.ignite(core, offset, phase, size, opacity)
	queue_redraw()
	front.queue_redraw()

func _draw() -> void:
	if not visible or heat < 0.02: return
	if id == RUSH: _wake()
	elif id == Arts.HORN: _charge()
	elif id == Arts.QUAKE: _tremor()
	elif id == Arts.CORES: _converge()
	elif id == SLAM: _pound()
	elif id == PALM: _press()
	elif id == Arts.GUARD: _ward()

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

func _pound() -> void:
	var down := smoothstep(0.21, game.arts.impact_time(), phase)
	var fade := 1.0 - smoothstep(0.34, 0.57, phase)
	for i in 8:
		var side := 1.0 if i % 2 == 0 else -1.0
		var x := (78 + 13 * i) * side
		var lift := 0.52 + 0.48 * sin(i * 3.11 + phase * 19.0)
		var foot := Vector2(x, -8 - 15 * lift)
		var high := Vector2(x * 1.19, -209.0 - 108.0 * lift)
		var tip := high.lerp(foot, down)
		var tail := foot.lerp(high, down)
		streak(tail, tip, 28.0 * side, 12 + lift * 9, SUN if i % 3 == 0 else CINDER, fade * heat)
	if not game.arts.connected: return
	var t := clampf((phase - game.arts.impact_time()) / 0.29, 0.0, 1.0)
	for i in 10:
		var ray := Vector2.from_angle(i * TAU / 10 + 0.34)
		var root := ray * game.PROJECT * 37.0
		var air := 4.0 * t * (1.0 - t)
		var tip := root + ray * game.PROJECT * (165.0 * t) + Vector2.UP * (69 + 8 * i) * air
		var trail := root.lerp(tip, t * t)
		streak(trail, tip, 14.0 * ray.x, 14.0 * (1.0 - t), SUN, (1.0 - t) * heat)
		draw_set_transform(tip, phase * 13.0 + i)
		draw_rect(Rect2(-4, -8, 8, 16), Color(CINDER, (1.0 - t) * heat))
		draw_set_transform(Vector2.ZERO)

func _press() -> void:
	var center := Vector2.UP * 109
	var drive := smoothstep(0.19, game.arts.impact_time(), phase)
	for i in 5:
		var angle := i * TAU / 5.0 + phase * 6.0
		var hub := center - axis * 71.0
		var orbit := Vector2(132, 147) * (1.19 - drive * 0.36)
		var point := hub + Vector2.from_angle(angle) * orbit
		crescent(hub, orbit, angle, 1.12, 18, CINDER, heat)
		if drive > 0.03:
			var end := center + axis * 91.0
			var tip := point.lerp(end, drive)
			streak(point, tip, 19 * sin(angle), 11, SUN, heat * drive)

func _ward() -> void:
	var center := Vector2.UP * 88.0
	for i in 6:
		var angle := i * TAU / 6 + phase * 1.8
		var size := Vector2(135, 149) * (0.96 + 0.06 * sin(phase * 8.0 - i))
		crescent(center, size, angle, 0.85, 13, ICE, heat)
		crescent(center, size * 1.05, angle + 0.10, 0.62, 5.0, SUN, heat)

func _charge() -> void:
	var start := Vector2.UP * 86.0 - axis * 58.0
	var drive := smoothstep(Arts.HORN_FROM, game.arts.impact_time(), phase)
	var tip := start + axis * 136.0
	var tail := start - axis * (65.0 + 172.0 * drive)
	var normal := axis.orthogonal()
	for i in 6:
		var side := float(i % 2 * 2 - 1)
		var spread := side * (32 + 14 * i)
		var shape := spread * (1.0 - drive * 0.69)
		streak(tail + normal * spread, tip + normal * shape, spread * -0.43, 16, SUN, heat)
		var end := tip + normal * shape
		streak(end - axis * 39, end, 3.0 * side, 6.0, CINDER, heat)
	var sweep := Vector2(66, 134) * (0.67 + drive * 0.42)
	crescent(start, sweep, axis.angle(), 3.59, 22.0, SUN, heat)

func _tremor() -> void:
	var arts := game.arts
	var beats: Array = arts.moves[id].beats
	if arts.beat == 0:
		var drop := smoothstep(0.26, beats[0], phase)
		var rise := smoothstep(0.0, 0.22, phase)
		for i in 8:
			var side := 1.0 if i % 2 == 0 else -1.0
			var root := Vector2((88.0 + 15.0 * i) * side, -21.0)
			var high := root + Vector2(26 * side, -228 - 97 * sin(4.13 * i))
			var tip := root.lerp(high, rise * (1.0 - drop))
			streak(root.lerp(high, drop), tip, side * 30.0, 17.0, SUN if i < 4 else CINDER, heat)
		return
	var second := arts.beat == 2
	var age := clampf((phase - beats[arts.beat - 1]) / 0.34, 0.0, 1.0)
	var reach: float = Arts.QUAKE_RINGS[arts.beat - 1]
	var radius := lerpf(Arts.QUAKE_RINGS[0] if second else 32.0, reach, sqrt(age))
	for i in 14:
		var ray := Vector2.from_angle((i + 0.25 * arts.beat) * TAU / 14.0)
		var root := ray * game.PROJECT * radius
		var hop := sin(PI * age) * (69 + 81 * absf(ray.x)) * (1.0 if second else 0.77)
		var tip := root + Vector2(ray.x * 21, -hop)
		streak(root, tip, -11 * ray.x, 17, SUN if second else CINDER, heat * (1.0 - age))
		draw_set_transform(tip, i + 9.0 * age)
		draw_rect(Rect2(-4, -9, 8, 18), Color(SUN, heat * (1.0 - age)))
		draw_set_transform(Vector2.ZERO)

func _converge() -> void:
	var facing := game.arts.facing
	var angle := phase * 5.6 * facing
	var center := Vector2(-28.0 * facing, -123.0)
	var times: Array = game.arts.moves[id].beats
	var focus := smoothstep(times[core] - 0.17, times[core], phase)
	var release := smoothstep(times[core], times[core] + 0.18, phase)
	var size := Vector2(158, 169) * (1.0 - 0.15 * focus + 0.27 * release)
	for i in 3:
		var arc := angle + i * TAU / 3
		var tint: Color = COLORS[i]
		var point := center + Vector2.from_angle(arc) * size
		crescent(center, size, arc, 1.81, 22 if i == core else 12, tint, heat)
		glow(point, Vector2.ONE * 41, tint, 0.75 * heat)
		if focus > 0.0 and release < 1.0:
			var target := Vector2(facing * 78, -78)
			streak(point, point.lerp(target, focus), 14.0 * facing, 18, tint, heat * (1.0 - release))

func _front() -> void:
	if not visible or heat < 0.02: return
	if id == Arts.CORES:
		for i in 6:
			var u := fposmod(phase * 3.4 + i * 0.31, 1.0)
			var side := 1.0 - 2.0 * (i % 2)
			var at := Vector2(side * (96 + u * 83), -23 - u * (83 + 13 * i))
			front.streak(at, at + Vector2(27 * side, -45), 11 * side, 6, COLORS[core], heat * sin(PI * u))
		return
	if id == Arts.QUAKE:
		for i in 6:
			var side := 1.0 - 2.0 * (i % 2)
			var u := fposmod(phase * 3.7 + i * 0.39, 1.0)
			var at := Vector2(side * (81.0 + i * 16.0 + u * 32.0), -16 - 132.0 * u)
			front.streak(at, at + Vector2(7.0 * side, -30), side * 5, 6, SUN, heat * sin(PI * u))
		return
	if id == Arts.HORN:
		for i in 6:
			var u := fposmod(phase * 3.4 + i * 0.31, 1.0)
			var from := Vector2.UP * 87 + axis.orthogonal() * (i - 2.5) * 24.0 - axis * (164.0 * u)
			front.streak(from, from - axis * 58.0, sin(i * 3.5) * 7.0, 5, SUN, sin(PI * u) * heat)
		return
	if id == Arts.GUARD:
		for i in 2:
			var side := 1.0 - 2.0 * i
			var at := Vector2(side * 45, -70)
			front.crescent(at, Vector2(63, 73), i * PI + 0.16 * sin(phase * 9.3), 2.09, 8, SUN, heat)
		return
	if id == PALM:
		for i in 4:
			var u := fposmod(phase * 3.0 + i * 0.43, 1.0)
			var at := Vector2.UP * (27.0 + 49.0 * i) + axis * (221.0 * u - 129.0)
			front.streak(at, at + axis * 37, 5.0, 4, SUN, sin(u * PI) * heat)
		return
	if id == SLAM:
		for i in 6:
			var side := 1.0 if i % 2 == 0 else -1.0
			var u := fposmod(phase * 4.1 + i * 0.37, 1.0)
			var at := Vector2(side * (91 + i * 11), -35 - u * 134)
			front.streak(at, at + Vector2(7 * side, 43), side * 6, 5, SUN, heat * sin(PI * u))
		return
	var side := game.arts.facing
	for i in 5:
		var u := fposmod(phase * 3.4 + i * 0.38, 1.0)
		var from := Vector2(side * (34.0 - u * 140.0), -18.0 - i * 31.0)
		var tip := from + Vector2(-side * 46.0, (i - 2) * 13.0)
		front.streak(from, tip, side * 5, 4.2, SUN, sin(PI * u) * heat * 0.79)
