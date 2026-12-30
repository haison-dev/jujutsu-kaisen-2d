extends "res://characters/figure/energy_aura.gd"

# A second set of the painted flames. Never change the material or rim of the active buff.
const COLORS := [Color("67f9ff"), Color("ff9756"), Color("fff073")]
const EDGES := [Color("1558bf"), Color("dc2311"), Color("ed750a")]
var core := -1

func _init() -> void:
	super(Classes.PANDA)
	front.z_index = 0
	show_behind_parent = true

func ignite(index: int, at: Vector2, age: float, size: Vector2, opacity: float) -> void:
	visible = opacity > 0.01
	if not visible: return
	position = at
	scale = size
	if index != core:
		core = index
		for layer in [flow, wrap]:
			layer.set_shader_parameter("edge", EDGES[index])
			layer.set_shader_parameter("light_color", COLORS[index])
	self_modulate.a = opacity
	front.self_modulate.a = opacity
	flow.set_shader_parameter("seconds", age * 2.6)
	wrap.set_shader_parameter("seconds", age * 2.6)
