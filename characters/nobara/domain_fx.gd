extends "res://characters/nobara/crystals.gd"

const Motion := preload("res://characters/nobara/motion.gd")
const Crystals := preload("res://characters/nobara/crystals.gd")
const Domain := preload("res://world/combat/class_domain.gd")
const ICON := preload("res://characters/nobara/domain_icon.png")
const DOLLS := 12
const CHEST := Vector2(0, -88)
const DUSK := Color("25203c")

var motion: Motion
var source: Domain
var surface := Crystals.new()
var front := Crystals.new()
var sealing := false
var at: Vector2
var extent: Vector2
var age := 0.0
var pulse := 0.0
var beat := -1
var strength := 0.0
var anchors := PackedVector2Array()
var dolls := PackedVector2Array()
var points: Array[Vector2] = []
var area := -1

func attach(actor: Motion) -> void:
	motion = actor
	source = actor.game.skills.class_domain
	# Share Ground's depth. Arts follows Ground and precedes the enemies' warning nodes.
	z_index = -4
	surface.show_behind_parent = true
	front.z_index = 4
	surface.draw.connect(_floor)
	front.draw.connect(_front)
	add_child(surface)
	add_child(front)
	source.domain_started.connect(_begin)
	source.domain_opened.connect(_open)
	source.domain_struck.connect(_strike)
	source.domain_ended.connect(_end)
	_end()

func _begin(center: Vector2, radius: float) -> void:
	at = center
	extent = motion.game.PROJECT * radius
	area = motion.game.map_index
	sealing = true
	show()
	tick()

func _open(center: Vector2, radius: float) -> void:
	if not visible or not sealing: return
	at = center
	extent = motion.game.PROJECT * radius
	sealing = false
	motion.seal(-1.0)
	anchors.resize(DOLLS)
	dolls.resize(DOLLS)
	for i in DOLLS:
		var rim := Vector2.from_angle((i + 0.5) * TAU / DOLLS) * extent * 0.93
		anchors[i] = at + rim + Vector2.UP * (101.0 if rim.y < 0.0 else 54.0)
	surface.show()
	surface.queue_redraw()
	tick()

func _strike(index: int, center: Vector2, radius: float, targets: Array[Vector2]) -> void:
	if not visible or sealing: return
	at = center
	extent = motion.game.PROJECT * radius
	points.assign(targets)
	beat = index
	strength = 0.60 + 0.36 * mini(beat, 2)
	tick()

func _end() -> void:
	if sealing: motion.seal(-1.0)
	sealing = false
	hide()
	surface.hide()
	points.clear()
	dolls.clear()
	anchors.clear()
	beat = -1
	pulse = 0.0
	age = 0.0
	strength = 0.0

func tick() -> void:
	if not visible: return
	if area != motion.game.map_index or motion.game.revival.waiting:
		_end()
		return
	if sealing:
		motion.seal(source.seal)
	else:
		age = maxf(0.0, source.DURATION - source.left)
		pulse = age if beat < 0 else source.pulse_age
		surface.modulate.a = _opacity()
		var shake := 12.0 * sin(pulse * 53.0) * exp(-pulse * 7.4)
		for i in DOLLS:
			var sway := 6.0 * sin(age * 2.8 + i * 1.64)
			dolls[i] = anchors[i] + Vector2(sway + shake, 0.52 * sway - shake)
	front.queue_redraw()
	queue_redraw()

func _opacity() -> float:
	return smoothstep(0.0, 0.15, age) * smoothstep(0.0, 0.40, source.left)

# Static floor and embedded steel stay under the boss's telegraph. Only their opacity changes.
func _floor() -> void:
	surface.draw_set_transform(at, 0.0, motion.game.PROJECT)
	surface.halo(ZERO, extent.x * 1.27, INK, 0.83)
	surface.draw_circle(ZERO, extent.x, Color(DUSK, 0.52), true, -1, true)
	surface.draw_set_transform(at, 0.0)
	for i in 83:
		var offset := Vector2.from_angle(2.39996 * i) * sqrt((i + 1.0) / 86.0) * extent
		var cap := offset + Vector2(sin(5.7 * i) * 8, -19 - i * 17 % 28)
		surface.spike(cap, offset, 4.2, Color("0f1224bd"))
		surface.draw_line(cap, offset, Color("9fbcde96"), 1.7, true)
		surface.draw_line(cap + Vector2.LEFT * 5, cap + Vector2.RIGHT * 5, Color("c2c8e6bb"), 3.1, true)

func _draw() -> void:
	if not visible: return
	if sealing:
		_seal()
		return
	var u := clampf(pulse / 0.78, 0.0, 1.0)
	var light := 1.0 - u
	var tint := PINK if beat < 0 else ICE
	draw_set_transform(at, 0.0, motion.game.PROJECT)
	bands(extent.x / 1.09, 0.54 * age, tint, _opacity() * (0.32 + light * 0.64))
	if u < 1:
		bands(extent.x * (0.91 - 0.70 * light ** 5), -u * 2.1, tint, light)
		halo(ZERO, extent.x, PLUM if beat < 0 else BLUE, 0.58 * light)
		crown(at, u, 493 if beat < 0 else 364, PLUM if beat < 0 else BLUE, tint)
	_hanging_dolls(u, tint)
	if beat >= 0 and u < 1:
		for point in points:
			var target := point + CHEST
			braid(_nearest_doll(target), target, u, BLUE, ICE, strength)
			thorns(target, u, BLUE, ICE)

func _seal() -> void:
	var t := source.seal
	var lift := smoothstep(0, 0.15, t)
	var center := motion.seal_center()
	draw_set_transform(at, 0.0, motion.game.PROJECT)
	bands(119 + 177 * t * t, 6.5 * t, PINK, lift)
	bands(106 + 95 * t, -5.8 * t, GOLD, lift * 0.81)
	crown(at, 0.64 * t, 446, PINK, GOLD)
	draw_set_transform(center, 0.0)
	halo(ZERO, 217, PLUM, 0.68 * lift)
	for i in DOLLS:
		var ray := Vector2.from_angle((i + 0.5) * TAU / DOLLS + 2.8 * t)
		var tip := ray * (334 - 289 * t) * Vector2(1, 0.68)
		shard(tip, tip + ray * (114 + i % 2 * 62), lift * 13, PLUM, PINK, lift)
		nail(tip, -ray, 1.4, GOLD if i % 2 else ICE, lift)
		glint(tip, 28 * lift, PINK, lift, i + t)

func _hanging_dolls(u: float, tint: Color) -> void:
	var alpha := _opacity()
	var flash := 1.0 - smoothstep(0.0, 0.78, u)
	for i in DOLLS:
		var anchor := anchors[i]
		var tip := dolls[i]
		var high := anchor.y < at.y
		var size := 1.08 if high else 0.78
		draw_set_transform(tip, 0.0)
		var suspension := anchor - tip + Vector2.UP * (125 if high else 84)
		draw_line(suspension, Vector2.UP * 29, Color(GOLD, alpha * 0.58), 2.1, true)
		halo(ZERO, 98, tint, flash * 0.91)
		if flash > 0.01:
			var flare := suspension * (1.18 if high else 1.43)
			shard(ZERO, flare, 13 * flash, PLUM, tint, flash)
			glint(flare, 43 * flash, tint, flash, u + i)
		draw_set_transform(tip, (tip.x - anchor.x) * -0.022, Vector2.ONE * size)
		effigy(alpha * (0.73 + 0.27 * flash))
		if flash > 0.01: glint(ZERO, 32 * flash, tint, flash, u * TAU)

func _nearest_doll(target: Vector2) -> Vector2:
	var chosen := dolls[0]
	for doll in dolls:
		if doll.distance_squared_to(target) < chosen.distance_squared_to(target): chosen = doll
	return chosen

func _front() -> void:
	if not visible: return
	if sealing:
		var t := source.seal
		var alpha := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.82, 1.0, t))
		front.draw_set_transform(motion.seal_center(), 0.0)
		front.glint(ZERO, 22 + 8 * sin(t * 26), PINK, alpha, t * 5.0)
		return
	if pulse >= 0.53: return
	var u := pulse / 0.53
	var fade := 1.0 - u
	if beat < 0:
		front.draw_set_transform(at, 0)
		front.debris(u, 30, 266, PINK, 1.0)
		return
	for point in points:
		front.draw_set_transform(point + CHEST, 0.0)
		var depth := 51 * (1.0 - fade ** 8)
		var tip := Vector2.DOWN * depth
		front.shard(tip, Vector2.UP * (292 * fade), 10 * fade, BLUE, ICE, 0.81 * fade)
		front.nail(tip, Vector2.DOWN, 1.0 + strength * 0.55, ICE, fade)
		front.glint(ZERO, (37 + 14 * strength) * fade, ICE, fade, u * PI)
