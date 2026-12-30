extends "res://characters/panda/impact.gd"

# Tam Hồn Đồng Tâm. Only the four domain signals place the floor and strike markers.
const Motion := preload("res://characters/panda/motion.gd")
const Domain := preload("res://world/combat/class_domain.gd")
const Trio := preload("res://characters/panda/domain_trio.gd")
const Light := preload("res://characters/panda/core_light.gd")
const FLASH := Color("ff7439")
const TINT := [ICE, FLASH, SUN]
const ICON := preload("res://characters/panda/domain_icon.png")

var game: CampusGame
var motion: Motion
var source: Domain
var floor_panel := ColorRect.new()
var wood := ShaderMaterial.new()
var trio := Trio.new()
var shine := Light.new()
var sparks := preload("res://characters/panda/impact.gd").new()
var extent := Vector2.ZERO
var points: Array[Vector2] = []
var beat := -1
var age := 0.0
var pulse := 0.0
var seal := 0.0
var sealing := false

func attach(stage: CampusGame, actor: Motion) -> void:
	game = stage
	motion = actor
	# Share Ground’s layer. Arts follows the map and precedes each boss warning.
	z_index = -4
	prepare_stroke(FLASH, Color("a01130"))
	wood.shader = preload("res://characters/panda/workshop.gdshader")
	floor_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	floor_panel.material = wood
	floor_panel.show_behind_parent = true
	add_child(floor_panel)
	add_child(trio)
	add_child(shine)
	add_child(sparks)
	sparks.z_index = 3
	sparks.draw.connect(_foreground)
	_end()
	source = stage.skills.class_domain
	source.domain_started.connect(_begin)
	source.domain_opened.connect(_open)
	source.domain_struck.connect(_strike)
	source.domain_ended.connect(_end)

func _begin(at: Vector2, radius: float) -> void:
	position = at
	extent = game.PROJECT * radius
	floor_panel.position = -extent * 1.06
	floor_panel.size = extent * 2.12
	sealing = true
	beat = -1
	age = 0.0
	pulse = 0.0
	points.clear()
	show()
	set_process(true)
	_process(0.0)

func _open(at: Vector2, radius: float) -> void:
	if not visible or not sealing: return
	position = at
	extent = game.PROJECT * radius
	sealing = false
	motion.seal(-1.0)
	trio.build(extent)
	trio.show()
	floor_panel.show()
	_process(0.0)

func _strike(index: int, at: Vector2, radius: float, targets: Array[Vector2]) -> void:
	if not visible or sealing: return
	position = at
	extent = game.PROJECT * radius
	beat = index
	points = targets.duplicate()
	_process(0.0)

func _end() -> void:
	set_process(false)
	hide()
	if sealing: motion.seal(-1.0)
	sealing = false
	beat = -1
	age = 0.0
	points.clear()
	shine.hide()
	floor_panel.hide()
	trio.hide()

func _process(_delta: float) -> void:
	if not visible: return
	if sealing:
		seal = source.seal
		motion.seal(seal)
		var build := smoothstep(0.0, 0.72, seal)
		shine.ignite(2, Vector2.ZERO, seal * 1.20, Vector2(0.87, 1.05) + Vector2(0.3, 0.28) * build, smoothstep(0.0, 0.18, seal))
	else:
		var left := source.left
		age = maxf(0.0, source.DURATION - left)
		pulse = age if beat < 0 else source.pulse_age
		var fade := smoothstep(0.0, 0.38, left)
		trio.sample(age, beat, pulse)
		trio.modulate.a = fade * smoothstep(0.0, 0.22, age)
		floor_panel.modulate.a = fade
		wood.set_shader_parameter("age", age)
		wood.set_shader_parameter("opening", age)
		wood.set_shader_parameter("pulse", pulse)
		wood.set_shader_parameter("strength", 1.48 if beat == 5 else 1.0)
		wood.set_shader_parameter("color", SUN if beat < 0 else TINT[beat % 3])
		var burst := 1.0 - smoothstep(0.10, 0.64, age)
		shine.ignite(2, Vector2.ZERO, age, Vector2(1.8, 1.55), burst)
	queue_redraw()
	sparks.queue_redraw()

func _draw() -> void:
	if not visible: return
	if sealing:
		_draw_seal()
		return
	_lanterns()
	var last := beat == 5
	var t := clampf(pulse / (0.81 if last else 0.57), 0.0, 1.0)
	if t >= 1.0: return
	var tint: Color = SUN if beat < 0 else TINT[beat % 3]
	var expand := 1.0 - pow(1.0 - t, 3.0)
	var size := extent * lerpf(0.14, 1.0, expand)
	var heat := 1.0 - smoothstep(0.32, 1.0, t)
	for i in 9:
		var angle := TAU * i / 9.0 + 1.03 * expand
		crescent(Vector2.ZERO, size, angle, 0.61, (23 if last else 15) * heat, tint, heat)
		var ray := Vector2.from_angle(angle)
		var far := ray * size
		var close := ray * size * 0.13
		var inward := beat in [2, 5]
		streak(far if inward else close, close if inward else far, 28.0 * sin(i + t * 4), 16, tint, heat)
		if last or beat == -1:
			var lift := Vector2(50 * ray.x, -220 - 123 * sin(i * 2.4))
			streak(far + lift * t, far + lift * expand, -38 * ray.x, 20, tint, heat)
	if beat < 0: return
	match beat % 3:
		0:
			var hero := game.hero.position - position
			if (hero / game.PROJECT).length() <= extent.x and game.combat.shield > 0:
				glow(hero - Vector2(0, 104), Vector2(177, 208), ICE, heat * 0.5)
				for side in [-1, 1]:
					crescent(hero - Vector2(0, 104), Vector2(124, 148), side * PI * 0.5 - 1.4, 2.8, 17, ICE, heat)
		1:
			fracture(Vector2.ZERO, t, extent.x, game.PROJECT)
		2:
			for i in 3: crescent(Vector2.ZERO, extent * (1.0 - t * 0.69), i * TAU / 3 + t * 2.7, 1.88, 18, SUN, heat)

func _draw_seal() -> void:
	var reach := 1.0 - smoothstep(0.0, 0.81, seal)
	for i in 3:
		var angle := i * TAU / 3.0 + 4.0 * seal
		var center := Vector2(0, -113) + Vector2.from_angle(angle) * (96 + 190 * reach)
		glow(center, Vector2.ONE * 57, TINT[i], 0.8)
		crescent(center, Vector2.ONE * 33, angle, 5.2, 12, TINT[i], 0.9)
		streak(center, Vector2(0, -112), 70 * reach, 13, TINT[i], 0.86)

func _lanterns() -> void:
	var weight := trio.modulate.a
	for i in 7:
		var angle := 3.39 + i * 0.44
		var base := Vector2.from_angle(angle) * extent * 0.97
		var sway := sin(age * TAU / 1.35 + i)
		var lamp := base - Vector2(sway * 8, 147 + 25 * cos(i * 4.0))
		draw_line(base - Vector2(0, 278), lamp, Color("b87b4b", weight * 0.52), 3, true)
		glow(lamp, Vector2(54, 79) * (1.0 + 0.08 * sway), SUN, weight * 0.48)
		draw_set_transform(lamp, sway * 0.08, Vector2(0.77, 1.0))
		draw_circle(Vector2.ZERO, 23.0, Color("ed8d46", weight * 0.82))
		draw_circle(Vector2.ZERO, 15.0, Color("ffe6ad", weight * 0.8))
		draw_rect(Rect2(-11, -26, 22, 6), Color("502a3e", weight))
		draw_rect(Rect2(-11, 20, 22, 6), Color("502a3e", weight))
		draw_set_transform(Vector2.ZERO)

func _foreground() -> void:
	if not visible: return
	if sealing:
		for i in 2:
			var hand := motion.wrist(i) - position
			sparks.crescent(hand, Vector2.ONE * 25.0, seal * TAU * 1.6 + i * PI, 4.3, 9, SUN, 0.84)
		return
	if beat < 0 or pulse >= 0.36: return
	var t := pulse / 0.36
	var tint: Color = TINT[beat % 3]
	for point in points:
		var contact := point - position + Vector2(0, -48)
		sparks.flare(contact, beat * 1.93, 65 if beat == 5 else 44, tint, t)
		if beat % 3 == 1: sparks.streak(contact - Vector2(28, 188), contact, 16, 17, tint, 1.0 - t)
