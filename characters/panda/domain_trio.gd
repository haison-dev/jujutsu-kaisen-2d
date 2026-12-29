extends "res://characters/panda/impact.gd"

const Motion := preload("res://characters/panda/motion.gd")
const Light := preload("res://characters/panda/core_light.gd")
const Fighter := Motion.Fighter
const RIM := [Vector2(-0.76, 0.38), Vector2(0, -0.85), Vector2(0.76, 0.38)]
const ACTIONS := [7, 9, 8]
const CONTACT := [0.28, 0.42, 0.34]
const SCALE := [1.19, 1.38, 1.14]
var forms: Array[Fighter] = []
var horn := preload("res://characters/panda/impact.gd").new()
var fire := Light.new()
var poses := [-1.0, -1.0, -1.0]
var current := -1
var heat := 0.0

func _init() -> void:
	add_child(fire)
	add_child(horn)
	horn.draw.connect(_frill)

func build(extent: Vector2) -> void:
	if forms.is_empty():
		for i in 3:
			var body := Fighter.new(Motion.Moves.new(), Motion.SHEET)
			body.attack(ACTIONS[i])
			forms.append(body)
			add_child(body)
		move_child(horn, -1)
	for i in 3:
		var figure := forms[i]
		figure.position = RIM[i] * extent
		figure.scale = Vector2(-1 if i == 2 else 1, 1) * Motion.UNIT * SCALE[i]

func sample(age: float, beat: int, since: float) -> void:
	current = beat % 3 if beat >= 0 else -1
	heat = 1.0 - smoothstep(0.08, 0.61, since) if current >= 0 else 0.0
	for i in forms.size():
		var figure := forms[i]
		var power := heat if i == current else 0.0
		var bow := 0.017 * sin(age * 2.0 * TAU / 1.35 + i * 2.0)
		figure.scale.y = Motion.UNIT * SCALE[i] * (1.0 + bow)
		var tint: Color = Light.COLORS[i]
		figure.modulate = Color("321c36a6").lerp(tint, power * 0.88)
		var follow := 0.12 * smoothstep(0.0, 0.16, since) * power
		var stage := lerpf(CONTACT[i] * 0.72, CONTACT[i], power) + follow
		if not is_equal_approx(poses[i], stage):
			figure.strike(stage)
			poses[i] = stage
	if current >= 0:
		var boost := 1.0 if beat != 5 else 1.35
		fire.ignite(current, forms[current].position, since, Vector2(1.15, 1.43) * boost, heat)
	else:
		fire.hide()
	horn.queue_redraw()

func _frill() -> void:
	if forms.is_empty() or forms[2].look != "rush": return
	var body := forms[2]
	var crest := body.transform * Motion.Moves.crest_frame(body.skin().set_data, body.pose)
	horn.draw_set_transform_matrix(crest)
	horn.modulate.a = 0.54 + 0.46 * heat if current == 2 else 0.54
	horn.draw_frill(0.8)
	horn.draw_horns(1.0)
	horn.draw_set_transform(Vector2.ZERO)
