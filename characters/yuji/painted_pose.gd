extends Polygon2D

const ActionSkin := preload("res://characters/yuji/action_skin.gd")
enum { STANCE, GUARD, JAB, CROSS, RUN, POWER = 12, DIP, HOOK, FINISH }
const RUN_FRAMES := 8

var pose := STANCE
var _is_rear_strike := false
var _front_elbow: Bone2D
var _rear_elbow: Bone2D
var _front: Bone2D
var _rear: Bone2D
var _stance_faces: Array[PackedInt32Array]
var _run_faces: Array[PackedInt32Array]
var _is_striding := false
var _trails: Array[Polygon2D] = []

func _init() -> void:
	name = "ActionSkin"
	hide()

func bind(rig: Skeleton2D, bones: Array[Bone2D]) -> void:
	_front_elbow = bones[7]
	_rear_elbow = bones[4]
	_front = bones[8]
	_rear = bones[5]
	_run_faces = ActionSkin.new().bind(self, rig, bones)
	_stance_faces.assign(polygons)

func display(id: int, is_striding: bool) -> void:
	if is_striding != _is_striding:
		_is_striding = is_striding
		polygons = _run_faces if is_striding else _stance_faces
		for copy in _trails:
			copy.polygons = polygons
	pose = id
	show()

# The leading knuckles, the guarding hand and the active elbow drive the aura.
func mark(index: int) -> Vector2:
	var hand := _rear if _is_rear_strike else _front
	if index == 1:
		hand = _front if _is_rear_strike else _rear
	if index == 2:
		return _rear_elbow.global_position if _is_rear_strike else _front_elbow.global_position
	return hand.to_global(Vector2(12, 0))

func clear_trails() -> void:
	for copy in _trails:
		copy.hide()

func prepare_attack(action: int) -> void:
	_is_rear_strike = action in [1, 3, 4]
	clear_trails()
	if action not in [3, 4] or not _trails.is_empty():
		return
	# Only the rush and double hit need afterimages. Reuse the three meshes.
	for layer in 3:
		var copy := Polygon2D.new()
		copy.hide()
		copy.texture = texture
		copy.texture_filter = texture_filter
		copy.polygon = polygon
		copy.uv = uv
		copy.polygons = polygons
		copy.vertex_colors = vertex_colors
		copy.show_behind_parent = true
		copy.material = ShaderMaterial.new()
		copy.material.shader = preload("res://characters/yuji/action_trail.gdshader")
		add_child(copy)
		copy.skeleton = copy.get_path_to(get_node(skeleton))
		for i in get_bone_count():
			copy.add_bone(get_bone_path(i), get_bone_weights(i))
		_trails.append(copy)

func show_trail(index: int, shift: Vector2, tint: Color) -> void:
	var ghost := _trails[index - 1]
	ghost.self_modulate = tint
	ghost.material.set_shader_parameter("shift", shift)
	ghost.show()
