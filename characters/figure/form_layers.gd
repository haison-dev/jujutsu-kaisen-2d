extends RefCounted
# The original rig owns the timing and the anchors. Attach each cut to its
# matching visibility group: a mounted rider and a moving caster split the legs.
const Atlas := preload("res://characters/figure/part_atlas.gd")
const TEACHER := "outfit_gojo"
const KING := "outfit_sukuna"
const PARENT := {
	"upper0": "arm0", "lower0": "arm0", "hand0": "arm0", "fist0": "arm0",
	"upper1": "arm1", "lower1": "arm1", "hand1": "arm1", "fist1": "arm1",
	"neck": "torso", "collar": "torso", "hem": "torso", "hip": "shoe0"
}
var id: String
var sheet: Atlas
var data: Dictionary
var parts := {}
var resting := false
var _colors := {}
var _order: Array[Node] = []

func _init(identifier: String) -> void:
	id = identifier
	if id == KING:
		sheet = load("res://characters/figure/sukuna_parts.tres")
		data = preload("res://characters/figure/sukuna_form.gd").setup()
	else:
		sheet = load("res://characters/figure/gojo_parts.tres")
		data = preload("res://characters/figure/gojo_form.gd").setup()

func fit(source) -> void:
	_order = source.get_children()
	for side in 2:
		var shoe: Node = source.parts["shoe" + str(side)]
		var leg: Node = source.parts["leg" + str(side)]
		if shoe.get_index() > leg.get_index(): source.move_child(shoe, leg.get_index())
	if source.set_data.get("near_leg_over", false):
		source.move_child(source.parts.torso, source.parts.arm1.get_index() - 1)
	for key: String in source.parts:
		var original: MeshInstance2D = source.parts[key]
		_colors[key] = original.self_modulate
		original.self_modulate.a = 0
	for key: String in data.order:
		var parent: MeshInstance2D = source.parts[PARENT.get(key, key)]
		var pad := "pad_" + key
		if sheet.boxes.has(pad):
			var under := parent
			if key.begins_with("leg"): under = source.parts["shoe" + key.right(1)]
			_add(source, under, pad)
			under.move_child(parts[pad], 0)
		_add(source, parent, key)
		if key == "hip": parent.move_child(parts[key], 1)
		if parts.has(pad): parts[pad].material = parts[key].material
		if sheet.boxes.has("move_" + key):
			_add(source, parent, "move_" + key)
			parts["move_" + key].material = parts[key].material
			if key == "hip": parent.move_child(parts.move_hip, 2)
		if key.begins_with("lower") and sheet.boxes.has("pad_elbow" + key.right(1)):
			var pivot := "pad_elbow" + key.right(1)
			_add(source, parent, pivot)
			parent.move_child(parts[pivot], 0)
		if key.begins_with("hand"):
			_add(source, parent, "fist" + key.right(1))

func _add(source, parent: MeshInstance2D, key: String) -> void:
	var layer: MeshInstance2D = source.get_script().make_layer(sheet, key)
	layer.name = "Form_" + key
	layer.material.set_shader_parameter("size", data.scale)
	parent.add_child(layer)
	parts[key] = layer

func clear(source) -> void:
	for key: String in _colors: source.parts[key].self_modulate = _colors[key]
	for piece: MeshInstance2D in parts.values(): piece.free()
	for i in _order.size(): source.move_child(_order[i], i)
	parts.clear()

func set_mode(standing: bool) -> void:
	resting = standing
	for key: String in parts:
		if key.begins_with("pad_") or key.begins_with("fist") or key.begins_with("move_"):
			parts[key].visible = not standing
		elif key.begins_with("hand") or parts.has("move_" + key):
			parts[key].visible = standing

func transform(key: String, point: Vector2, at: Vector2, turn: Vector2, axis := Vector2.DOWN,
		stretch := Vector2.ONE, width := 1.0, lower := Vector2.ZERO) -> void:
	var material: ShaderMaterial = parts[key].material
	if lower == Vector2.ZERO: lower = axis
	material.set_shader_parameter("joint", point)
	material.set_shader_parameter("at", at)
	material.set_shader_parameter("axis_a", axis)
	material.set_shader_parameter("axis_b", lower)
	material.set_shader_parameter("turn", turn)
	material.set_shader_parameter("stretch", stretch)
	material.set_shader_parameter("girth", width)
