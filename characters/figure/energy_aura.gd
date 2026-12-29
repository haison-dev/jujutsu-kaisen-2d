extends Sprite2D

const Classes := preload("res://characters/character_classes.gd")
const FLOW_RATE := 1.5
const STYLES := {Classes.YUJI: 0, Classes.MEGUMI: 1, Classes.NOBARA: 2, Classes.PANDA: 3}
# Outer glow, luminous centre. The same pair lights the character's silhouette.
const PALETTES := {
	Classes.YUJI: [Color("1454ef"), Color("4ae6ff")],
	Classes.MEGUMI: [Color("006c71"), Color("3bffd1")],
	Classes.NOBARA: [Color("c80b51"), Color("ff6499")],
	Classes.PANDA: [Color("f48608"), Color("ffea35")],
}

var flow := ShaderMaterial.new()
var front := Sprite2D.new()
var wrap := ShaderMaterial.new()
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
	# Only the lower part of the flame crosses in front of the fighter.
	front.texture = texture
	front.texture_filter = texture_filter
	front.region_enabled = true
	var cell := texture.get_size() / Vector2(hframes, vframes)
	front.region_rect = Rect2(0, cell.y * .5, cell.x, cell.y * .5)
	front.offset = offset + Vector2.DOWN * cell.y * .25
	front.z_index = 1
	wrap.shader = flow.shader
	wrap.set_shader_parameter("foreground", true)
	front.material = wrap
	add_child(front)
	palette(who)
	hide()

func palette(who: StringName) -> void:
	edge = PALETTES[who][0]
	light = PALETTES[who][1]
	for layer: ShaderMaterial in [flow, wrap]:
		layer.set_shader_parameter("style_id", STYLES[who])
		layer.set_shader_parameter("edge", edge)
		layer.set_shader_parameter("light_color", light)

# Both the painted cels and the travelling highlights pause with combat.
func sync(age: float, left: float, rim: ShaderMaterial) -> void:
	visible = left > 0
	if not visible: return
	var burst := 1.0 - smoothstep(0.10, 0.68, age)
	scale = Vector2(.65 + .12 * burst, .69 + .035 * burst)
	self_modulate.a = smoothstep(0.0, .36, left)
	front.self_modulate.a = self_modulate.a
	# Speed up only the moving light. The burst and fade follow the skill timer.
	var seconds := age * FLOW_RATE
	flow.set_shader_parameter("seconds", seconds)
	wrap.set_shader_parameter("seconds", seconds)
	rim.set_shader_parameter("rim_base", Color(edge, self_modulate.a))
	rim.set_shader_parameter("rim_light", light.lerp(Color.WHITE, .32))
	rim.set_shader_parameter("seconds", seconds)
	rim.set_shader_parameter("burst", burst)
