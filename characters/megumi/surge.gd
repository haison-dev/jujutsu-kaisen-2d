extends "res://characters/figure/energy_aura.gd"

# Use the eight painted aura cels on the summon itself, independently of the player's active buff.
const WATER := Color("00bbde")
const CREST := Color("c7ffff")
const MIST := Color("1affc9")
var trail := PackedVector2Array()

func _init() -> void:
	super(Classes.MEGUMI)
	show_behind_parent = true
	trail.resize(20)

func colors(dark: Color, bright: Color) -> void:
	edge = dark
	light = bright
	for layer in [flow, wrap]:
		layer.set_shader_parameter("edge", dark)
		layer.set_shader_parameter("light_color", bright)

func pulse(at: Vector2, age: float, span: Vector2, opacity: float) -> void:
	visible = opacity > 0.01
	if not visible: return
	position = at
	scale = span
	self_modulate.a = opacity
	front.self_modulate.a = opacity
	flow.set_shader_parameter("seconds", age * 2.65)
	wrap.set_shader_parameter("seconds", age * 2.65)

# Three overlapping contours keep a white centre inside the water even on a bright background.
func ribbon(canvas: Node2D, a: Vector2, b: Vector2, c: Vector2, end: Vector2, thickness: float, alpha: float) -> void:
	if thickness < 0.6 or alpha <= 0.01: return
	for i in trail.size():
		trail[i] = a.bezier_interpolate(b, c, end, float(i) / (trail.size() - 1))
	canvas.draw_polyline(trail, Color(edge, alpha * 0.32), thickness * 2.2, true)
	canvas.draw_polyline(trail, Color(WATER, alpha * 0.9), thickness, true)
	canvas.draw_polyline(trail, Color(CREST, alpha), thickness * 0.32, true)

func ring(canvas: Node2D, at: Vector2, extent: Vector2, phase: float, alpha: float, width: float) -> void:
	if alpha <= 0.01 or extent.x < 1.0: return
	for i in 6:
		var start := TAU * i / 6.0 + phase
		for j in trail.size():
			var angle := start + 0.92 * j / (trail.size() - 1)
			trail[j] = at + Vector2.from_angle(angle) * extent
		canvas.draw_polyline(trail, Color(edge, 0.45 * alpha), width * 2.2, true)
		canvas.draw_polyline(trail, Color(MIST, 0.9 * alpha), width, true)
		canvas.draw_polyline(trail, Color(CREST, alpha), width * 0.31, true)
