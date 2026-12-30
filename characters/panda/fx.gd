extends "res://characters/panda/impact.gd"

const Motion := preload("res://characters/panda/motion.gd")
const Arts := preload("res://characters/panda/arts.gd")
const Target := preload("res://world/combat/combat_target.gd")
const RUSH := 3
const SLAM := 4
const PALM := 5
const CORE := 6
const ECHO := 11
const CHEST := Vector2(0, -88)
const LIFE := {0: 0.22, 1: 0.24, 2: 0.32, RUSH: 0.36, SLAM: 0.64, PALM: 0.38, CORE: 0.72,
	Arts.GUARD: 0.48, Arts.HORN: 0.36, Arts.QUAKE: 0.58, Arts.CORES: 0.42, ECHO: 0.27}
const CORE_LOAD := [0.24, 0.64, 1.06]

var game: CampusGame
var motion := Motion.new()
var attack_light := preload("res://characters/panda/attack_light.gd").new()
var domain := preload("res://characters/panda/domain_fx.gd").new()
var floor_fx := preload("res://characters/panda/impact.gd").new()
var emblem := Sprite2D.new()
var core_shadows: Array[Sprite2D] = []
var hits: Array[Dictionary] = []
var starts: Dictionary[int, Vector2] = {}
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
	add_child(attack_light)
	attack_light.attach(game)
	add_child(domain)
	domain.attach(game, motion)
	floor_fx.z_index = -4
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
	for frame in [2, 5]:
		var shadow := emblem.duplicate() as Sprite2D
		shadow.frame = frame
		core_shadows.append(shadow)
		floor_fx.add_child(shadow)
	game.arts.landed.connect(_land)
	game.arts.stopped.connect(reset)
	game.combat.skill_started.connect(_start_skill)
	game.combat.skill_struck.connect(_strike_skill)
	game.combat.skill_ended.connect(_end_skill)

func reset() -> void:
	starts.clear()
	hits.clear()
	emblem.hide()
	for shadow in core_shadows: shadow.hide()
	_cancel_echo()
	armor = 0
	guard_flash = 0.0
	area = game.map_index
	motion.reset()
	queue_redraw()
	floor_fx.queue_redraw()

func _start_skill(slot: int, _at: Vector2, _radius: float) -> void:
	var id := slot + 2
	if id >= Arts.GUARD and id <= Arts.CORES: starts[id] = game.hero.position

func _strike_skill(slot: int, beat: int, at: Vector2, radius: float, points: Array[Vector2]) -> void:
	var id := slot + 2
	if not starts.has(id): return
	var hit := {"id": id, "beat": beat, "at": at, "radius": radius, "points": points.duplicate(),
		"from": starts[id], "stop": game.hero.position, "axis": game.arts.shot_direction, "start": game.clock}
	if id == Arts.QUAKE and beat == 1:
		for first in hits:
			if first.id == Arts.QUAKE: hit.inner = first.radius
	elif id == Arts.CORES:
		hit.shielded = beat == 2 and game.arts.connected and game.combat.shield > 0
	hits.append(hit)

func _end_skill(slot: int) -> void:
	var id := slot + 2
	if not starts.erase(id): return
	if id == Arts.CORES:
		for shadow in core_shadows: shadow.hide()
	for i in range(hits.size() - 1, -1, -1):
		if hits[i].id == id: hits.remove_at(i)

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
	if starts.has(Arts.CORES) and game.arts.action == Arts.CORES: _move_shadows()
	for hit in hits:
		if hit.id != CORE: continue
		var t := _age(hit)
		emblem.visible = game.hero.buff > 0
		emblem.position = hit.at + Vector2(-game.arts.facing * 76, -178 - 64 * t)
		emblem.scale = Vector2.ONE * (0.36 + 0.24 * sqrt(t))
		emblem.modulate.a = 1.0 - smoothstep(0.4, 1.0, t)
	floor_fx.queue_redraw()
	queue_redraw()

func _move_shadows() -> void:
	var a := game.arts
	var times: Array = a.moves[Arts.CORES].beats
	for i in core_shadows.size():
		var shadow := core_shadows[i]
		var attack := smoothstep(CORE_LOAD[i] - 0.14, times[i], a.elapsed)
		var fade := smoothstep(times[i], times[i] + 0.48, a.elapsed)
		shadow.visible = attack > 0.0 and fade < 1.0
		if not shadow.visible: continue
		var travel := -128.0 + 82.0 * attack + 98.0 * fade
		shadow.position = game.hero.position + Vector2(a.facing * travel, -139.0 - 46.0 * attack - 35.0 * i)
		shadow.scale = Vector2(a.facing, 1) * (0.30 + 0.21 * attack + 0.09 * fade)
		shadow.modulate.a = attack * (1.0 - fade) * 0.84

func _age(hit: Dictionary) -> float:
	return clampf((game.clock - hit.start) / LIFE[hit.id], 0, 1)

func _ground() -> void:
	var hero := game.hero.position
	var a := game.arts
	_draw_crest(true)
	if a.action == RUSH and a.elapsed >= Arts.RUSH_FROM and a.elapsed < a.impact_time():
		floor_fx.rush(a.leap_from, hero, 1.0)
	if starts.has(Arts.HORN) and a.action == Arts.HORN and a.elapsed < a.impact_time():
		floor_fx.rush(starts[Arts.HORN], hero, smoothstep(Arts.HORN_FROM, 0.19, a.elapsed), SUN)
	for hit in hits:
		var t := _age(hit)
		match hit.id:
			RUSH: floor_fx.rush(hit.from, hit.at, maxf(0.0, 1.0 - 1.85 * t))
			SLAM: floor_fx.fracture(hit.at, t, hit.radius, game.PROJECT)
			Arts.GUARD: floor_fx.draw_pull(hit.at, t, hit.radius, game.PROJECT, hit.points, Arts.GUARD_GAP)
			Arts.HORN: floor_fx.rush(hit.from, hit.stop, 1.0 - t, SUN)
			Arts.QUAKE:
				if hit.beat == 0: floor_fx.fracture(hit.at, t, hit.radius, game.PROJECT)
				else: floor_fx.aftershock(hit.at, minf(1.0, t * 1.65), hit.get("inner", 0.0), hit.radius, game.PROJECT)
			Arts.CORES:
				if hit.beat == 0:
					floor_fx.swing(hit.at + Vector2(95 * signf(hit.axis.x), -78), hit.axis, 2, t)
				var reach: Vector2 = game.PROJECT * hit.radius * (1.0 - pow(1.0 - t, 5.0))
				for i in 3:
					floor_fx.crescent(hit.at, reach, i * TAU / 3 + hit.beat + t, 2.3, 10 + 5 * hit.beat, ICE if hit.beat == 0 else SUN, 1.0 - t)
			CORE:
				for i in 3:
					floor_fx.crescent(hit.at, Vector2(1, .4) * (68 + sqrt(t) * 140), i * TAU / 3 + 2 * t, 2.28, 20 * (1 - t), SUN, 1 - t)

func _draw() -> void:
	if game.hero.is_respawning(): return
	if armor > 0 or guard_flash > 0: _guard()
	var a := game.arts
	if starts.has(Arts.GUARD): _draw_brace()
	_draw_crest(false)
	if a.action == Arts.CORES and starts.has(Arts.CORES): _draw_combo()
	if a.action == Arts.QUAKE and starts.has(Arts.QUAKE):
		var charge := smoothstep(0.10, 0.30, a.elapsed) * (1.0 - smoothstep(0.42, 0.53, a.elapsed))
		for side in 2:
			var hand := motion.fist(side)
			glow(hand, Vector2.ONE * 46, SUN, charge * 0.65)
			crescent(hand, Vector2.ONE * 25, a.elapsed * 16 + side * PI, 4.3, 11, SUN, charge)
	if a.action >= 0 and a.action <= CORE and a.elapsed < a.impact_time():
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
		if hit.id == Arts.GUARD: continue
		if hit.id == Arts.CORES:
			_strike_core(hit, t)
		elif hit.id == Arts.QUAKE and hit.beat == 0 and t < 0.26:
			for side in 2: flare(motion.fist(side) + Vector2.DOWN * 11, -1.3 + side, 26, SUN, t / 0.26)
		elif hit.id == Arts.HORN and not hit.points.is_empty() and motion.fighter.look == "rush":
			glow(crest_transform() * (HORN_ROOTS[1] + HORN_AXES[1]), Vector2.ONE * 33, SUN, 1.0 - smoothstep(0.0, 0.32, t))
		elif hit.id < RUSH:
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
			var tint := ICE if hit.id <= RUSH or (hit.id == Arts.CORES and hit.beat == 0) else SUN
			var center: Vector2 = point + CHEST
			if hit.id <= CORE or hit.id == ECHO: center += hit.axis * 9
			flare(center, hit.axis.angle() + 0.33 * hit.id, reach, tint, t)

func crest_transform() -> Transform2D:
	var body := Transform2D(0.0, game.hero.position).scaled_local(game.hero.scale * Motion.UNIT)
	return body * Motion.Moves.crest_frame(motion.fighter.skin().set_data, motion.fighter.pose)

func _draw_crest(behind: bool) -> void:
	var a := game.arts
	if motion.fighter.look != "rush" or not starts.has(a.action): return
	var weight := 0.0
	if a.action == Arts.HORN: weight = crest_weight(a.elapsed, Arts.HORN_FROM, a.impact_time(), 0.59)
	elif a.action == Arts.CORES: weight = crest_weight(a.elapsed, CORE_LOAD[2], a.moves[Arts.CORES].beats[2], 1.38)
	if weight < 0.03: return
	var crest := crest_transform()
	if behind:
		floor_fx.draw_set_transform_matrix(crest)
		floor_fx.draw_frill(weight)
		floor_fx.draw_set_transform_matrix(crest.translated_local(Vector2(-574, -540) * weight))
		floor_fx.draw_horn_shadow(weight)
		floor_fx.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		draw_set_transform_matrix(crest)
		draw_horns(weight)
		draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_combo() -> void:
	var a := game.arts
	if a.beat >= 2: return
	var charge := smoothstep(CORE_LOAD[a.beat] - 0.12, a.impact_time(), a.elapsed)
	var tint := ICE if a.beat == 0 else SUN
	var hand := motion.fist(1 - a.beat)
	glow(hand, Vector2.ONE * 45, tint, charge * 0.58)
	streak(motion.shoulder(1 - a.beat), hand, 12 * a.facing, 15, tint, charge)
	crescent(hand, Vector2.ONE * 25, a.elapsed * 14, 4.3, 13, tint, charge)

func _strike_core(hit: Dictionary, t: float) -> void:
	var facing := signf(hit.axis.x)
	match hit.beat:
		0:
			var fist: Vector2 = hit.at + Vector2(95 * facing, -78)
			streak(fist, fist + hit.axis * (53.0 + 62.0 * t), 12 * facing, 9, ICE, 1.0 - t)
		1: pierce(hit.at + Vector2(95 * facing, -97) + hit.axis * 40, hit.axis, t, true)
		2:
			if not hit.shielded: return
			var chest := motion.shoulder(0).lerp(motion.shoulder(1), 0.5) + Vector2.DOWN * 18
			var pull := smoothstep(0.0, 0.68, t)
			for i in 3:
				var angle := i * TAU / 3 + t
				var point: Vector2 = hit.at + game.PROJECT * hit.radius * Vector2.from_angle(angle)
				streak(point.lerp(chest, t * t), point.lerp(chest, pull), 32 * (1.0 - t), 13, SUN, 1.0 - t)
			glow(chest, Vector2.ONE * 58, SUN, sin(PI * t) * 0.72)
			crescent(chest, Vector2.ONE * (76 - 42 * pull), PI - t * TAU, 5.6, 10, SUN, sin(PI * t))

func _draw_brace() -> void:
	var left := game.combat.lasting_left(Arts.GUARD - 2)
	var active := left > 0.0
	var weight := smoothstep(0.0, 0.24, left) if active else smoothstep(0.04, 0.28, game.arts.elapsed)
	for side in 2:
		var wave := game.clock * TAU * 1.6 + side * PI
		var wrist := motion.wrist(side)
		var shoulder := motion.shoulder(side)
		var edge := (1.0 - side * 2.0) * game.arts.facing
		var angle := 0.0 if edge > 0 else PI
		glow(wrist, Vector2.ONE * 36, SUN, weight * 0.45)
		crescent(wrist, Vector2.ONE * (18 + 2 * sin(wave)), wave, 4.1, 6, SUN, weight)
		crescent(shoulder, Vector2(27, 29), angle - edge * (0.64 + 0.25 * sin(wave)), 2.1, 7, SUN, weight * 0.85)

func _guard() -> void:
	var anchor := game.hero.position + Vector2.UP * 24
	var amount := clampf(float(armor) / maxf(1.0, game.max_life * Arts.SLAM_SHIELD), 0.0, 1.0)
	var alpha := minf(1.0, 0.24 * float(armor > 0) + 0.46 * amount + guard_flash)
	var size := Vector2(102, 40) * (1 + guard_flash * .23)
	crescent(anchor, size, PI * .5, 3.5, 9 + guard_flash * 11, SUN, alpha)
	for i in 2:
		var angle := .45 + i * 2.24 + .3 * sin(game.clock * 4)
		crescent(anchor + Vector2.UP * 8, size * 1.06, angle, 1.47, 6, SUN, alpha)
