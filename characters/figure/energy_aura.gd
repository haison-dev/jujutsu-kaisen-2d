extends Sprite2D

const Classes := preload("res://characters/character_classes.gd")
# Outer glow, luminous centre. The same pair lights the character's silhouette.
const PALETTES := {
	Classes.YUJI: [Color("1454ef"), Color("4ae6ff")],
	Classes.MEGUMI: [Color("006c71"), Color("3bffd1")],
	Classes.NOBARA: [Color("c80b51"), Color("ff6499")],
	Classes.PANDA: [Color("f48608"), Color("ffea35")],
}

var flow := ShaderMaterial.new()
var edge: Color
var light: Color

func _init(who := Classes.YUJI) -> void:
	texture = preload("res://characters/figure/energy_aura.png")
	texture_filter = TEXTURE_FILTER_LINEAR
	hframes = 4
	vframes = 2
	offset = Vector2(0, -167)
	flow.shader = preload("res://characters/figure/energy_aura.gdshader")
	material = flow
	palette(who)
	hide()

func palette(who: StringName) -> void:
	edge = PALETTES[who][0]
	light = PALETTES[who][1]
	flow.set_shader_parameter("edge", edge)
	flow.set_shader_parameter("light_color", light)

# Both the painted cels and the travelling highlights pause with combat.
func sync(age: float, left: float, rim: ShaderMaterial) -> void:
	visible = left > 0
	if not visible: return
	var burst := 1.0 - smoothstep(0.10, 0.68, age)
	scale = Vector2(.65 + .12 * burst, .69 + .035 * burst)
	self_modulate.a = smoothstep(0.0, .36, left)
	flow.set_shader_parameter("seconds", age)
	rim.set_shader_parameter("rim_base", Color(edge, self_modulate.a))
	rim.set_shader_parameter("rim_light", light.lerp(Color.WHITE, .32))
	rim.set_shader_parameter("seconds", age)
	rim.set_shader_parameter("burst", burst)
