extends Node2D

# The rush stays at the casting spot. A faint pair circles the player's feet while dodge lasts.
const SHEET := preload("res://characters/megumi/rabbits.png")
const Shadow := preload("res://characters/megumi/shadow_fx.gd")
const SLOT := 5
const COUNT := 16
const RUSH := 0.46
const FEET := Vector2(96, 147)
const CELL := Vector2(192, 160)
var game: CampusGame
var front := Node2D.new()
var ink := Shadow.new()
var origin := Vector2.ZERO
var radius := 0.0
var facing := 1.0
var struck := INF
var targets: Array[Vector2] = []

func attach(stage: CampusGame) -> void:
	game = stage
	show_behind_parent = true
	game.megumi.add_child(self)
	front.show_behind_parent = false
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
	struck = INF
	targets.clear()
	queue_redraw()
	front.queue_redraw()

func _process(_dt: float) -> void:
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
			for i in 6:
				var angle := TAU * i / 6.0 + wave * 0.52
				draw_arc(Vector2.ZERO, lerpf(43, radius, wave), angle, angle + 0.81, 14, Color(Shadow.BLUE, 0.68 * (1.0 - wave)), 4, true)
		draw_set_transform(Vector2.ZERO)
		if age >= 0.0:
			for point in targets: ink.burst(self, point, age / 0.18, 34, Shadow.ICE, 7)
	_layer(self, false, age)

func _foreground() -> void:
	if is_processing(): _layer(front, true, game.megumi.elapsed - struck)

func _layer(canvas: Node2D, foreground: bool, age: float) -> void:
	if age < 0.0: return
	if age < RUSH:
		for i in COUNT:
			if (i < COUNT / 2) != foreground: continue
			var hare := leap(i, age, radius, facing, game.PROJECT)
			var ground: Vector2 = origin + hare.feet
			canvas.draw_set_transform(ground, 0, Vector2(1, 0.25))
			canvas.draw_circle(Vector2.ZERO, 19, Color(Shadow.INK, 0.55 * hare.alpha))
			canvas.draw_set_transform(Vector2.ZERO)
			_rabbit(canvas, origin + hare.at, hare.face, hare.frame, hare.size, hare.alpha)
	else:
		var alpha := 0.65 * smoothstep(RUSH, RUSH + 0.1, age) * smoothstep(0.0, 0.22, game.combat.lasting_left(SLOT))
		for i in 2:
			var phase := (age - RUSH) / 1.35
			var ray := Vector2.from_angle(TAU * phase + i * PI)
			if (ray.y > 0.0) != foreground: continue
			var hop := fposmod(phase * 4.0, 1.0)
			var feet := game.hero.position + ray * Vector2(64 * facing, 18)
			_rabbit(canvas, feet - Vector2(0, sin(hop * PI) * 13), facing if ray.y < 0 else -facing, frame(hop), 0.19, alpha)
