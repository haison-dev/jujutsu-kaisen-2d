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
			RUSH: floor_fx.rush(hit.from, hit.at, maxf(0.0, 1.0 - 3 * t))
			SLAM: floor_fx.fracture(hit.at, t, hit.radius, game.PROJECT)
			CORE: floor_fx.ring(hit.at, Vector2(1, 0.4) * (56 + sqrt(t) * 158), SUN, 1.0 - t, 12)
	if game.hero.buff > 0:
		for i in 12:
			var life := fposmod(game.clock * 1.45 + i * 0.38, 1.0)
			var foot := hero + Vector2((1 if i % 2 else -1) * (49 + i * 5), 0)
			var tip := foot + Vector2(15 * sin(i + life * 5), -life * (155 + i * 6))
			var alpha := sin(life * PI)
			floor_fx.draw_line(tip + Vector2.DOWN * 18, tip, Color(EMBER, alpha), 5, true)
			floor_fx.draw_line(tip + Vector2.DOWN * 10, tip, Color(HOT, alpha), 2, true)

func _draw() -> void:
	if game.revival.waiting: return
	if armor > 0 or guard_flash > 0: _plates()
	var a := game.arts
	if a.action >= 0 and a.elapsed < a.impact_time():
		var charge := a.elapsed / a.impact_time()
		if a.action == RUSH:
			var p := game.hero.position + Vector2(a.facing * 57, -88)
			draw_arc(p, 70, -1.2 if a.facing > 0 else PI - 1.2, 1.2 if a.facing > 0 else PI + 1.2, 28, Color(ICE, charge), charge * 14 + 1, true)
		else:
			var tint := ICE if a.action < RUSH else SUN
			for side in 2:
				if a.action not in [SLAM, CORE] and side != int(a.action != 1): continue
				flare(motion.fist(side), game.clock * 7, (18 if a.action < RUSH else 45) * charge, tint, charge)
	for hit in hits:
		var t := _age(hit)
		if hit.id < RUSH:
			swing(hit.points[0] + CHEST, hit.axis, hit.id, t)
		elif hit.id == CORE:
			ring(hit.at + Vector2.UP * (40 + 164 * t), Vector2(1, 0.35) * (104 - 55 * t), EMBER, 1.0 - t, 9)
		elif hit.id == SLAM:
			flare(hit.at, -PI * 0.5, 88, SUN, maxf(0, 1 - t * 3))
		elif hit.id == RUSH:
			ring(hit.points[0] + CHEST, Vector2(0.46, 1) * (45 + 90 * sqrt(t)), ICE, 1.0 - t, 10)
		elif hit.id in [PALM, ECHO]:
			pierce(hit.points[0] + CHEST, hit.axis, t, hit.id == ECHO)
		for point in hit.points:
			var reach := 36.0 if hit.id < 2 else 64.0
			var tint := ICE if hit.id <= RUSH else SUN
			flare(point + CHEST, hit.axis.angle() + 0.33 * hit.id, reach * (0.75 + t), tint, pow(1.0 - t, 2.0))

func _plates() -> void:
	var anchor := game.hero.position + Vector2.UP * 42
	var amount := clampf(float(armor) / maxf(1.0, game.max_life * Arts.SLAM_SHIELD), 0.0, 1.0)
	var alpha := minf(1.0, 0.24 * float(armor > 0) + 0.46 * amount + guard_flash)
	for i in 7:
		var angle := PI * (i + 0.5) / 7
		var outward := Vector2(cos(angle), sin(angle) * 0.45)
		var mid := anchor + outward * (99 + 9 * guard_flash)
		var edge := Vector2(-sin(angle), cos(angle) * 0.45) * 19
		var top := Vector2.UP * (26 + 19 * guard_flash)
		var plate := PackedVector2Array([mid - edge + top, mid + top * 1.3, mid + edge + top, mid + edge, mid - top * 0.45, mid - edge])
		draw_colored_polygon(plate, Color(INK, 0.52 * alpha))
		plate.append(plate[0])
		draw_polyline(plate, Color(SUN, alpha), 3, true)
		draw_line(mid - edge + top, mid + top * 1.3, Color(HOT, alpha), 2, true)
