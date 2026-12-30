extends Node2D

# The rush stays at the casting spot. A faint pair circles the player's feet while dodge lasts.
const SHEET := preload("res://characters/megumi/rabbits.png")
const Shadow := preload("res://characters/megumi/shadow_fx.gd")
const Surge := preload("res://characters/megumi/surge.gd")
const SLOT := 5
const COUNT := 16
const RUSH := 0.46
const FEET := Vector2(96, 147)
const CELL := Vector2(192, 160)
var game: CampusGame
var front := Node2D.new()
var flash := Surge.new()
var ink := Shadow.new()
const Gate := preload("res://characters/megumi/shadow_gate.gd")
var right := Gate.new()
var left := Gate.new()
var origin := Vector2.ZERO
var radius := 0.0
var facing := 1.0
var struck := INF
var targets: Array[Vector2] = []

func attach(stage: CampusGame) -> void:
	game = stage
	z_index = -1
	game.megumi.add_child(self)
	add_child(flash)
	game.megumi.add_child(front)
	front.draw.connect(_foreground)
	game.combat.skill_started.connect(_begin)
	game.combat.skill_struck.connect(_release)
	game.combat.skill_ended.connect(_stop)
	set_process(false)

func _begin(slot: int, at: Vector2, reach: float) -> void:
	if slot != SLOT: return
	facing = game.megumi.facing
	origin = at
	radius = reach
	set_process(true)

func _release(slot: int, _beat: int, at: Vector2, reach: float, points: Array[Vector2]) -> void:
	if slot != SLOT or not is_processing(): return
	origin = at
	radius = reach
	targets = points.duplicate()
	struck = game.megumi.elapsed

func _stop(slot: int) -> void:
	if slot != SLOT: return
	set_process(false)
	flash.hide()
	struck = INF
	targets.clear()
	queue_redraw()
	front.queue_redraw()

func _process(_dt: float) -> void:
	var age := game.megumi.elapsed - struck
	var heat := smoothstep(0.01, 0.17, game.megumi.cast_age) if age < 0.0 else 1.0 - smoothstep(0.1, RUSH, age)
	var rise := game.megumi.cast_age if age < 0.0 else 0.30 + age
	flash.pulse(origin, rise, Vector2(0.86 + smoothstep(0, 0.29, age) * 0.64, 1.03), heat)
	if rise <= 0.56 or right.opening > 0:
		var progress := (rise - 0.26) / 0.29
		right.sample(origin + Vector2(51, 12), 1, Vector2(23, 64), progress)
		left.sample(origin + Vector2(-51, 12), -1, Vector2(23, 64), progress)
	queue_redraw()
	front.queue_redraw()

static func frame(hop: float) -> int:
	if hop < 0.06 or hop > 0.93: return 0
	if hop < 0.32: return 1
	if hop < 0.66: return 2
	return 3

# A leg-length spring out of the pool, followed by staggered landings at its rim.
static func leap(i: int, elapsed: float, reach: float, direction: float, projection: Vector2) -> Dictionary:
	var hop := clampf((elapsed - (i % 3) * 0.035) / (RUSH - 0.07), 0.0, 1.0)
	var air := 4.0 * hop * (1.0 - hop)
	var ray := Vector2.from_angle((i + 0.27) * TAU / COUNT) * Vector2(direction, 1)
	var trail := ray * reach * projection
	var feet := trail * lerpf(0.09, 0.98 - (i % 2) * 0.18, hop)
	return {"feet": feet, "at": feet - Vector2(0, air * (48 + (i % 4) * 10)),
		"face": signf(ray.x), "frame": frame(hop), "size": 0.29 + (i % 3) * 0.03,
		"alpha": smoothstep(0.0, 0.12, hop) * (1.0 - smoothstep(0.88, 1.0, hop))}

func _rabbit(canvas: Node2D, at: Vector2, face: float, index: int, size: float, opacity: float) -> void:
	if opacity < 0.01: return
	canvas.draw_set_transform(at, 0, Vector2(face, 1) * size)
	canvas.draw_texture_rect_region(SHEET, Rect2(-FEET, CELL), Rect2(Vector2(index * CELL.x, 0), CELL), Color(Color.WHITE, opacity))
	canvas.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if not is_processing(): return
	var age := game.megumi.elapsed - struck
	if age < RUSH:
		var open := smoothstep(0.13, 0.26, game.megumi.cast_age) if age < 0 else 1.0 - smoothstep(0.0, 0.26, age)
		draw_set_transform(origin, 0, game.PROJECT)
		draw_circle(Vector2.ZERO, 84 * open, Color(Shadow.INK, 0.84 * open))
		if age >= 0.0:
			var wave := smoothstep(0.0, 0.3, age)
			flash.ring(self, Vector2.ZERO, Vector2.ONE * lerpf(43, radius, wave), wave * 0.52, 1.0 - smoothstep(0.2, RUSH, age), 8)
		draw_set_transform(Vector2.ZERO)
		if age >= 0.0:
			for point in targets: ink.burst(self, point, age / 0.18, 34, Shadow.ICE, 7)
	left.behind(self)
	right.behind(self)
	_layer(self, false, age)

func _foreground() -> void:
	if not is_processing(): return
	_layer(front, true, game.megumi.elapsed - struck)
	left.in_front(front)
	right.in_front(front)

func _layer(canvas: Node2D, foreground: bool, age: float) -> void:
	if age < 0.0: return
	if age < RUSH:
		for i in COUNT:
			if (i < COUNT / 2) != foreground: continue
			var hare := leap(i, age, radius, facing, game.PROJECT)
			var ground: Vector2 = origin + hare.feet
			var gate := right if hare.face > 0 else left
			var at: Vector2 = origin + hare.at
			if age < 0.32:
				# Move the first bound out through the shared opening, then split into the original rays.
				var offset := maxf(0.0, 104.0 - absf(at.x - origin.x))
				var push := offset * (1.0 - smoothstep(0.16, 0.32, age)) * signf(hare.face)
				at.x += push
				ground.x += push
				if gate.crossing < 1.0:
					var reach := 21.0 + 9.0 * (i % 3)
					var through := gate.passage(at, reach)
					var region := Rect2(Vector2(hare.frame * CELL.x, 0), CELL)
					gate.through(canvas, SHEET, Rect2(-FEET, CELL), region, through, hare.size)
					continue
			var fur := at - Vector2(0, 17)
			var tail: Vector2 = fur.lerp(origin, 0.48)
			ink.sweep(canvas, tail, fur, 14 * hare.face, 10, Color(Surge.MIST, 0.82 * hare.alpha))
			ink.sweep(canvas, tail, fur, 14 * hare.face, 3, Color(Surge.CREST, hare.alpha))
			canvas.draw_set_transform(ground, 0, Vector2(1, 0.25))
			canvas.draw_circle(Vector2.ZERO, 19, Color(Shadow.INK, 0.55 * hare.alpha))
			canvas.draw_set_transform(Vector2.ZERO)
			_rabbit(canvas, at, hare.face, hare.frame, hare.size, hare.alpha)
	else:
		var alpha := 0.65 * smoothstep(RUSH, RUSH + 0.1, age) * smoothstep(0.0, 0.22, game.combat.lasting_left(SLOT))
		for i in 2:
			var phase := (age - RUSH) / 1.35
			var ray := Vector2.from_angle(TAU * phase + i * PI)
			if (ray.y > 0.0) != foreground: continue
			var hop := fposmod(phase * 4.0, 1.0)
			var feet := game.hero.position + ray * Vector2(64 * facing, 18)
			_rabbit(canvas, feet - Vector2(0, sin(hop * PI) * 13), facing if ray.y < 0 else -facing, frame(hop), 0.19, alpha)
