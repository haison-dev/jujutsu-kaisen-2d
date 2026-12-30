extends Node2D

const Elephant := preload("res://characters/megumi/elephant_pose.gd")
const Surge := preload("res://characters/megumi/surge.gd")
const Shadow := preload("res://characters/megumi/shadow_fx.gd")
const SLOT := 6
var game: CampusGame
var animal := Elephant.new()
var gate := preload("res://characters/megumi/shadow_gate.gd").new()
var origin := Vector2.ZERO
var tide := Surge.new()
var ink := Shadow.new()
var foam := Node2D.new()
var water := Node2D.new()
var facing := 1.0
var radius := 0.0
var struck := INF
var points: Array[Vector2] = []

func attach(stage: CampusGame) -> void:
	game = stage
	game.megumi.add_child(self)
	z_index = -1
	# Paint the large silhouette above the domain and below the boss warnings.
	stage.add_child(water)
	stage.move_child(water, stage.domain_fx.get_index() + 1)
	water.z_index = -2
	water.add_child(tide)
	water.draw.connect(_back)
	tree_exiting.connect(_remove_water)
	add_child(foam)
	foam.z_index = 2
	foam.draw.connect(_spray)
	game.combat.skill_started.connect(_begin)
	game.combat.skill_struck.connect(_land)
	game.combat.skill_ended.connect(_end)
	_end(SLOT)

func _remove_water() -> void:
	if is_instance_valid(water):
		water.hide()
		water.queue_free()

func _begin(slot: int, at: Vector2, reach: float) -> void:
	if slot != SLOT: return
	position = at
	radius = reach
	facing = game.megumi.facing
	origin = at - Vector2(facing * 338, 0)
	set_process(true)
	show()
	water.show()
	_sync()

func _land(slot: int, _beat: int, at: Vector2, reach: float, places: Array[Vector2]) -> void:
	if slot != SLOT or not visible: return
	position = at
	radius = reach
	points = places.duplicate()
	struck = game.megumi.elapsed
	_sync()

func _end(slot: int) -> void:
	if slot != SLOT: return
	hide()
	water.hide()
	tide.hide()
	set_process(false)
	struck = INF
	points.clear()

func _process(_dt: float) -> void:
	_sync()

func _sync() -> void:
	var age := game.megumi.cast_age
	var hit := game.megumi.elapsed - struck
	if hit < 0.0: position = game.megumi.aim
	animal.sample(age, hit, facing)
	if age < 0.54 or gate.opening > 0.0:
		gate.sample(origin - position, facing, Vector2(117, 284), (age - 0.05) / 0.48)
	var crest := 1.0 - smoothstep(0.0, 0.25, maxf(0.0, hit))
	tide.pulse(entry_offset() + Vector2.UP * animal.height, age, Vector2(1.02 + 0.42 * crest, 1.12), animal.alpha)
	water.position = position
	water.queue_redraw()
	foam.queue_redraw()

func entry_offset() -> Vector2:
	return gate.passage(Vector2.ZERO, 242.0) if gate.crossing < 1.0 else Vector2.ZERO

func _back() -> void:
	var age := game.megumi.cast_age
	var hit := game.megumi.elapsed - struck
	if hit < 0.0:
		var swell := smoothstep(0.12, 0.52, age)
		ink.emerge(water, Vector2.ZERO, swell * 0.84, radius * 0.46)
		tide.ring(water, Vector2.ZERO, game.PROJECT * radius * (0.12 + 0.84 * swell), -age * 3, swell, 7)
		for i in 12:
			var ray := Vector2.from_angle(i * TAU / 12 + age * 2.0)
			var start := ray * game.PROJECT * radius * 0.75
			var dest := start - Vector2(0, 170 + 63 * sin(i * 4.2))
			ink.sweep(water, dest, start, ray.x * 47, 10, Color(Surge.MIST, swell * 0.85))
	else:
		var wave := smoothstep(0.0, 0.22, hit)
		var fade := 1.0 - smoothstep(0.16, 0.43, hit)
		tide.ring(water, Vector2.ZERO, game.PROJECT * radius * (0.17 + 0.83 * wave), hit * 3.0, fade, 14)
		tide.ring(water, Vector2.ZERO, game.PROJECT * radius * wave * 0.77, -hit * 4.0, fade, 5)
		_breakers(wave, fade)
	if gate.opening > 0.0: gate.behind(water)
	if gate.crossing < 1.0:
		var offset := Transform2D(0.0, entry_offset())
		for id: StringName in Elephant.ORDER:
			var box := Rect2(Elephant.ART.boxes[id])
			var dst := Rect2(box.position * Elephant.ART.zoom, box.size * Elephant.ART.zoom)
			gate.layer(water, Elephant.ART.texture, dst, Elephant.ART.region(id), offset * animal.layers[id])
	elif animal.alpha > 0.0:
		animal.draw(water)
	if gate.opening > 0.0: gate.in_front(water)
	if age > 0.39: _jet(age, hit)

func _jet(age: float, hit: float) -> void:
	var start := animal.tip
	var left := 1.0 - smoothstep(0.13, 0.33, maxf(hit, 0.0))
	var spray := smoothstep(0.39, 0.6, age)
	var end := start.lerp(Vector2(radius * 0.92 * facing, 0), spray)
	var bend := Vector2(40 * facing, -142) * spray
	tide.ribbon(water, start, start + bend, end + Vector2(35 * facing, -170) * spray, end, 30 * spray, left)
	for i in 3:
		var offset := Vector2(facing * (12 + 7 * i), -45) * sin(age * 38 + i * 1.8) * spray
		tide.ribbon(water, start, start + bend + offset, end + bend - offset, end + offset * 0.45, 5.0, left)

func _breakers(wave: float, fade: float) -> void:
	for i in 14:
		var ray := Vector2.from_angle((i + 0.5) * TAU / 14)
		var end := ray * radius * game.PROJECT * (0.28 + 0.72 * wave)
		var crest := end - Vector2(0, (110 + 56 * sin(i * 4.1)) * sin(wave * PI))
		var curve := Vector2(ray.x * 66, -31)
		tide.ribbon(water, end * 0.47, crest - curve, crest + curve, end, 13 * fade, fade)
		ink.sweep(water, end, crest, 21 * ray.x, 19, Color(Surge.MIST, fade))

func _spray() -> void:
	var hit := game.megumi.elapsed - struck
	if hit < 0.0: return
	for at in points:
		ink.burst(foam, at - position, hit / 0.23, 58, Surge.CREST, 10)
	for i in 22:
		var ray := Vector2.from_angle(i * 2.4)
		var t := clampf(hit / (0.29 + 0.06 * sin(i)), 0.0, 1.0)
		var high := 4 * t * (1.0 - t)
		var edge := ray * radius * game.PROJECT * (0.31 + 0.68 * t)
		var drop := edge - Vector2(0, (80 + 54 * cos(i * 3.8)) * high)
		foam.draw_circle(drop, (4 + i % 4) * high, Color(Surge.WATER, high))
		foam.draw_circle(drop - Vector2(1, 1), 3 * high, Color(Surge.CREST, high))
