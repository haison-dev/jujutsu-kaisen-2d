extends RefCounted

# Atlas coordinates double as UVs. Cut along the painted silhouette where
# a rectangular crop would pick up pixels from a neighbouring limb.
const PROFILE := preload("res://characters/yuji/stride_profile.tres")

static func _line_cloth(bone: Node2D, part: StringName, layer: int) -> void:
	match part:
		&"torso":
			_lining(bone, 4, [-9,-57,-25,-49,-34,-34,-32,-24,-21,-6,0,-8,0,-52])
		&"hips":
			_lining(bone, 3, [-19,-5,14,-7,22,1,18,14,5,21,-15,17,-21,8])
		&"upper_arm":
			_lining(bone, layer, [-6,-7,4,-7,9,-3,10,28,6,34,-9,33,-11,1])
		&"forearm", &"far_forearm":
			_lining(bone, layer, [-8,-5,8,-5,10,21,7,32,-7,32,-10,22])
		&"thigh", &"far_thigh":
			_lining(bone, layer, [-12,-2,-4,-10,10,-8,14,8,12,43,-12,43,-15,14])
		&"shin", &"far_shin":
			_lining(bone, layer, [-11,-5,12,-4,11,21,9,42,-9,42,-12,19])

static func attach(bone: Node2D, part: StringName, layer: int, far: bool) -> void:
	_line_cloth(bone, part, layer)
	var rect := Rect2(PROFILE.regions[part])
	var pivot := PROFILE.pivots[part]
	var skin: Node2D
	if PROFILE.outlines.has(part):
		var patch := Polygon2D.new()
		patch.texture = PROFILE.atlas.texture
		patch.uv = PROFILE.outlines[part]
		var local := PackedVector2Array()
		for point in patch.uv:
			local.append(point - pivot)
		patch.polygon = local
		skin = patch
	else:
		var sprite := Sprite2D.new()
		sprite.texture = PROFILE.atlas.texture
		sprite.region_enabled = true
		sprite.region_rect = rect
		sprite.region_filter_clip_enabled = true
		sprite.centered = false
		sprite.offset = rect.position - pivot
		skin = sprite
	skin.name = "Skin"
	skin.rotation = PROFILE.corrections.get(part, 0.0)
	skin.scale = PROFILE.sizes[part] / rect.size
	skin.z_index = layer
	if far:
		skin.self_modulate = Color("edeaf2")
	bone.add_child(skin)

# Continue the hidden fabric under the near sleeve and behind the hip.
static func _lining(bone: Node2D, layer: int, points: PackedFloat32Array) -> void:
	var fill := Polygon2D.new()
	var vertices := PackedVector2Array()
	for index in range(0, points.size(), 2):
		vertices.append(Vector2(points[index], points[index + 1]))
	fill.polygon = vertices
	fill.color = Color("0b0912")
	fill.z_index = layer
	bone.add_child(fill)


# Attach the run artwork alongside the combat sprites once. The idle painting
# and the detached head used by the spirit never inherit these layers.
var active := false
var replacements: Dictionary[Sprite2D, Node2D] = {}

func bind(rig) -> void:
	for bone: Bone2D in rig.find_children("*", "Bone2D", true, false):
		var part := StringName(bone.name)
		if part in [&"shoe", &"far_shoe"]:
			continue
		var far := part.begins_with("far_")
		if not PROFILE.regions.has(part):
			part = StringName(part.trim_prefix("far_"))
		var original := bone.get_node("Skin") as Sprite2D
		var layer := Node2D.new()
		layer.name = "Stride"
		layer.hide()
		bone.add_child(layer)
		bone.move_child(layer, original.get_index() + 1)
		attach(layer, part, original.z_index, far)
		replacements[original] = layer

func set_active(running: bool, rig) -> void:
	if active == running:
		return
	active = running
	for original in replacements:
		original.visible = not running
		replacements[original].visible = running
	for limb in rig.legs + rig.arms:
		limb.cloth.set_running(running)
	for leg in rig.legs:
		set_boot(leg.end.get_node("Skin"), leg.collar, running, leg == rig.legs[0])

static func set_boot(shoe: Sprite2D, collar: Sprite2D, running: bool, far: bool) -> void:
	var part := &"far_shoe" if running and far else &"shoe"
	var rect := Rect2(PROFILE.regions[part] if running else PROFILE.RIG.regions[part])
	var pivot := PROFILE.pivots[part] if running else PROFILE.RIG.pivots[part]
	var size := PROFILE.sizes[part] if running else PROFILE.RIG.sizes[part]
	var split := pivot.y - rect.position.y
	for piece in [shoe, collar]:
		piece.texture = PROFILE.atlas.texture if running else PROFILE.RIG.texture
		piece.scale = size / rect.size
		if far:
			piece.self_modulate = Color("edeaf2") if running else Color("dbd7e0")
	var width: float = PROFILE.rear_cuff_width if running and not far else rect.size.x
	collar.region_rect = Rect2(rect.position, Vector2(width, split))
	collar.offset = rect.position - pivot
	shoe.region_rect = Rect2(rect.position + Vector2.DOWN * split, rect.size - Vector2.DOWN * split)
	shoe.offset = Vector2(collar.offset.x, 0)
