extends "res://characters/panda/impact.gd"

const Motion := preload("res://characters/panda/motion.gd")
const Arts := preload("res://characters/panda/arts.gd")
const Target := preload("res://world/combat/combat_target.gd")
const RUSH := 3
const SLAM := 4
const PALM := 5
const CORE := 6
const ECHO := 7
const CHEST := Vector2(0, -88)
const LIFE := [0.22, 0.24, 0.32, 0.36, 0.64, 0.38, 0.72, 0.27]

var game: CampusGame
var motion := Motion.new()
var floor_fx := preload("res://characters/panda/impact.gd").new()
var emblem := Sprite2D.new()
var hits: Array[Dictionary] = []
var pending: Target
var area := -1
var armor := 0
var guard_flash := 0.0

func attach(stage: CampusGame) -> void:
	game = stage
	area = game.map_index
	z_index = 2
	game.arts.add_child(self)
	motion.attach(game)
	floor_fx.z_index = -3
	add_child(floor_fx)
	floor_fx.draw.connect(_ground)
	emblem.texture = preload("res://characters/panda/skills.png")
	emblem.hframes = 3
	emblem.vframes = 2
	emblem.frame = 5
	emblem.material = ShaderMaterial.new()
	emblem.material.shader = preload("res://characters/panda/core.gdshader")
	emblem.hide()
	floor_fx.add_child(emblem)
	game.arts.landed.connect(_land)
	game.arts.stopped.connect(reset)

func reset() -> void:
	hits.clear()
	emblem.hide()
	_cancel_echo()
	armor = 0
	guard_flash = 0.0
	area = game.map_index
	motion.reset()
	queue_redraw()
	floor_fx.queue_redraw()

func _cancel_echo() -> void:
	if is_instance_valid(pending) and pending.echo_landed.is_connected(_echo):
		pending.echo_landed.disconnect(_echo)
	pending = null

func _echo() -> void:
	var at := pending.position
	pending = null
	_record(ECHO, at, [at])

func _record(id: int, at: Vector2, points: Array) -> void:
	var axis := game.hero.position.direction_to(points[0]) if points else Vector2.ZERO
	if axis.is_zero_approx(): axis = Vector2(game.arts.facing, 0)
	var radius := Arts.SLAM_RADIUS
	if id == SLAM:
		radius *= 1.0 + float(game.progress.branch("ground_slam").get("radius_bonus", 0.0))
	hits.append({"id":id, "at":at, "start":game.clock, "axis":axis, "points":points.duplicate(),
		"radius":radius, "from":game.arts.leap_from})

func _land(id: int) -> void:
	var arts := game.arts
	if id != CORE and not arts.connected: return
	_record(id, game.hero.position, arts.points)
	if id == PALM:
		_cancel_echo()
		for target in game.targets:
			if target.echo_timer > 0 and target.position.is_equal_approx(arts.points[0]):
				pending = target
				pending.echo_landed.connect(_echo, CONNECT_ONE_SHOT)
				break

func _process(dt: float) -> void:
	if area != game.map_index or game.revival.waiting:
		reset()
		return
	if is_instance_valid(pending) and (pending.hp <= 0 or pending.echo_timer <= 0): _cancel_echo()
	for i in range(hits.size() - 1, -1, -1):
		if _age(hits[i]) >= 1.0: hits.remove_at(i)
	guard_flash = maxf(0.0, guard_flash - dt * 5)
	if game.combat.shield != armor:
		armor = game.combat.shield
		guard_flash = 1.0
	emblem.hide()
	for hit in hits:
		if hit.id != CORE: continue
		var t := _age(hit)
		emblem.visible = game.hero.buff > 0
		emblem.position = hit.at + Vector2(-game.arts.facing * 76, -178 - 64 * t)
		emblem.scale = Vector2.ONE * (0.36 + 0.24 * sqrt(t))
		emblem.modulate.a = 1.0 - smoothstep(0.4, 1.0, t)
	floor_fx.queue_redraw()
	queue_redraw()

func _age(hit: Dictionary) -> float:
	return clampf((game.clock - hit.start) / LIFE[hit.id], 0, 1)

func _ground() -> void:
	var hero := game.hero.position
	var a := game.arts
	if a.action == RUSH and a.elapsed >= Arts.RUSH_FROM and a.elapsed < a.impact_time():
		floor_fx.rush(a.leap_from, hero, 1.0)
	for hit in hits:
		var t := _age(hit)
		match hit.id:
			RUSH: floor_fx.rush(hit.from, hit.at, maxf(0.0, 1.0 - 1.85 * t))
			SLAM: floor_fx.fracture(hit.at, t, hit.radius, game.PROJECT)
			CORE:
				for i in 3:
					floor_fx.crescent(hit.at, Vector2(1, .4) * (68 + sqrt(t) * 140), i * TAU / 3 + 2 * t, 2.28, 20 * (1 - t), SUN, 1 - t)
	if game.hero.buff > 0:
		floor_fx.glow(hero + CHEST, Vector2(135, 161), SUN, .26 + .08 * sin(game.clock * 7))
		for i in 10:
			var u := fposmod(game.clock * (1.14 + .13 * (i % 3)) + i * .38, 1.0)
			var side := -1 if i % 2 else 1
			var foot := hero + Vector2(side * (60 + 28 * sin(i * 4.2)), -12)
			var tip := foot + Vector2(side * (31 + 23 * sin(i + u * 6)), -u * (173 + i * 7))
			floor_fx.streak(foot.lerp(tip, u), tip, side * 9 * sin(u * PI), 13 * sin(u * PI), SUN, sin(u * PI))

func _draw() -> void:
	if game.revival.waiting: return
	if armor > 0 or guard_flash > 0: _guard()
	var a := game.arts
	if a.action >= 0 and a.elapsed < a.impact_time():
		var charge := a.elapsed / a.impact_time()
		if a.action == RUSH:
			var p := game.hero.position + Vector2(a.facing * 42, -88)
			var angle := 0.0 if a.facing > 0 else PI
			crescent(p, Vector2(58, 80), angle, 2.7, charge * 19, ICE, charge)
			crescent(p, Vector2(72, 93), angle - .35, 1.7, charge * 6, ICE, charge)
		else:
			var tint := ICE if a.action < RUSH else SUN
			for side in 2:
				if a.action not in [SLAM, CORE] and side != int(a.action != 1): continue
				var hand := motion.fist(side)
				var radius := (14 if a.action < RUSH else 29) * (1.4 - charge * .6)
				glow(hand, Vector2.ONE * radius * 2, tint, charge * .56)
				for i in 2:
					crescent(hand, Vector2.ONE * radius, charge * 4 + PI * i, 3.1, radius * .53, tint, charge)
	for hit in hits:
		var t := _age(hit)
		if hit.id < RUSH:
			swing(hit.points[0] + CHEST, hit.axis, hit.id, t)
		elif hit.id == CORE:
			crescent(hit.at + Vector2.UP * (23 + 120 * t), Vector2(1, .35) * (117 - 46 * t), 1.5 - 1.8 * t, 3.2, 12, SUN, 1 - t)
		elif hit.id == SLAM:
			flare(hit.at, -PI * 0.5, 56, SUN, minf(1, t * 2.7))
		elif hit.id == RUSH:
			var size := Vector2(0.53, 1) * (42 + 94 * sqrt(t))
			var center: Vector2 = hit.points[0] + CHEST + hit.axis * 28
			crescent(center, size, hit.axis.angle(), 3.9, 19 * (1 - t), ICE, 1 - t)
			crescent(center, size * 1.26, hit.axis.angle() + 0.37, 2.8, 7, ICE, 1 - t)
		elif hit.id in [PALM, ECHO]:
			pierce(hit.points[0] + CHEST, hit.axis, t, hit.id == ECHO)
		for point in hit.points:
			var reach := 22.0 if hit.id < 2 else 37.0
			var tint := ICE if hit.id <= RUSH else SUN
			flare(point + CHEST + hit.axis * 9, hit.axis.angle() + 0.33 * hit.id, reach, tint, t)

func _guard() -> void:
	var anchor := game.hero.position + Vector2.UP * 24
	var amount := clampf(float(armor) / maxf(1.0, game.max_life * Arts.SLAM_SHIELD), 0.0, 1.0)
	var alpha := minf(1.0, 0.24 * float(armor > 0) + 0.46 * amount + guard_flash)
	var size := Vector2(102, 40) * (1 + guard_flash * .23)
	crescent(anchor, size, PI * .5, 3.5, 9 + guard_flash * 11, SUN, alpha)
	for i in 2:
		var angle := .45 + i * 2.24 + .3 * sin(game.clock * 4)
		crescent(anchor + Vector2.UP * 8, size * 1.06, angle, 1.47, 6, SUN, alpha)
