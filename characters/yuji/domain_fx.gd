extends Node2D

# Sân Ga Ký Ức is a game title. The platform never moves once the cast starts.
const Source := preload("res://world/combat/class_domain.gd")
const Hero := preload("res://characters/yuji/yuji.gd")
const Sign := preload("res://characters/yuji/hand_seal.gd")
const Flash := preload("res://characters/yuji/station_flash.gd")
const STATION := preload("res://characters/yuji/station.png")
const FONT := preload("res://world/ui/art/FiraSansCondensed-Bold.ttf")

var hero: Hero
var source: Source
var front := Node2D.new()
var light := preload("res://characters/figure/energy_aura.gd").new()
var extent := Vector2.ZERO
var points: Array[Vector2] = []
var beat := -1
var age := 0.0
var pulse := 0.0
var sealing := false

func attach(stage: CampusGame) -> void:
	hero = stage.hero
	source = stage.skills.class_domain
	z_index = -2
	texture_filter = TEXTURE_FILTER_LINEAR
	add_child(light)
	light.front.hide()
	front.z_index = 3
	add_child(front)
	front.draw.connect(_front)
	_end()
	stage.add_child(self)
	stage.move_child(self, stage.get_node("Ground").get_index() + 1)
	source.domain_started.connect(_start)
	source.domain_opened.connect(_open)
	source.domain_struck.connect(_strike)
	source.domain_ended.connect(_end)

func _start(at: Vector2, radius: float) -> void:
	position = at
	extent = CampusGame.PROJECT * radius
	sealing = true
	beat = -1
	points.clear()
	pulse = 0.0
	modulate.a = 1.0
	show()
	set_process(true)
	_process(0.0)

func _rest() -> void:
	if sealing and not hero.is_respawning() and hero.action < 0:
		hero.rig.idle(hero.clock)
	sealing = false

func _open(_at: Vector2, _radius: float) -> void:
	_rest()
	_process(0.0)

func _strike(index: int, _at: Vector2, _radius: float, targets: Array[Vector2]) -> void:
	beat = index
	points.assign(targets)
	_process(0.0)

func _end() -> void:
	_rest()
	set_process(false)
	hide()
	light.hide()
	points.clear()
	extent = Vector2.ZERO
	beat = -1
	age = 0.0
	pulse = 0.0

func _process(_dt: float) -> void:
	if not visible: return
	if sealing:
		age = source.seal * source.SEAL
		var power := smoothstep(0.0, source.SEAL, age)
		light.scale = Vector2(0.85 + power * 0.20, 1.08 + power * 0.18)
		light.self_modulate.a = 0.74 + power * 0.26
	else:
		age = source.DURATION - source.left
		pulse = age if beat < 0 else source.pulse_age
		modulate.a = smoothstep(0.0, 0.39, source.left)
		light.scale = Vector2(1.02, 1.18) + Vector2(1.1, 0.26) * smoothstep(0.0, 0.60, age)
		light.self_modulate.a = 1.0 - smoothstep(0.04, 0.56, age)
	light.visible = light.self_modulate.a > 0.01
	if light.visible: light.flow.set_shader_parameter("seconds", age * 2.15)
	queue_redraw()
	front.queue_redraw()

func _palm() -> Vector2:
	return hero.rig.mark(0).lerp(hero.rig.mark(1), 0.5) - position

func _draw() -> void:
	if not visible: return
	if sealing:
		Flash.gather(self, hero.halo, _palm(), age)
		return
	var alpha := smoothstep(0.0, 0.32, age)
	draw_set_transform(Vector2.ZERO, 0.0, extent / Vector2(420, 297))
	draw_texture(STATION, -STATION.get_size() * 0.5, Color(Color.WHITE, alpha))
	draw_string(FONT, Vector2(-162, -219), "KITAKAMI", HORIZONTAL_ALIGNMENT_CENTER, 165, 23, Color("444b5a", alpha))
	draw_set_transform(Vector2.ZERO)
	for i in 23:
		var u := fposmod(i * 0.618 + age * 0.36, 1.0)
		var a := i * 2.4 + 0.1 * sin(age + i)
		var at := Vector2.from_angle(a) * extent * (0.91 + 0.05 * sin(i * 1.96))
		at += Vector2(sin(u * TAU) * 15, -82 * u)
		draw_line(at, at + Vector2(3, -7), Color(Flash.PEACH, sin(u * PI)), 2.3)
	Flash.wave(self, hero.halo, extent, beat, pulse)
	for point in points:
		if beat == 5: Flash.finish(self, hero.halo, point - position, pulse)
		else: Flash.soul(self, hero.halo, point - position, beat, pulse)

func _front() -> void:
	if sealing:
		Sign.sign_at(front, _palm(), signf(hero.scale.x), age)
		return
	for point in points: Flash.hit(front, point - position, beat, pulse)
