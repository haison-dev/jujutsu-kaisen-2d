extends Node2D
# Shows a pose with the pieces of one source picture.
const Body := preload("res://characters/figure/body.gd")
const Atlas := preload("res://characters/figure/part_atlas.gd")
const Form := preload("res://characters/figure/form.gd")
const LIMB := preload("res://characters/figure/limb.gdshader")
const CELL := 18.0
const KNEE_RESERVE := 0.5 # Keep the knee just short of a fully straight leg.
static var meshes := {}
var set_data: Dictionary
var atlas: Atlas
var feet: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO] # Balls of the feet as shown.
var parts := {}
var form: Form
var _last_pose: Body
var short := 0.0 # How far a foot stayed behind because the leg was too short.

func _enter_tree() -> void:
	var ancestor := get_parent()
	while ancestor and not ancestor.has_meta(&"outfit"): ancestor = ancestor.get_parent()
	if ancestor: wear(ancestor.get_meta(&"outfit"))

func wear(garment: Texture2D) -> void:
	var id := garment.resource_path.get_file().get_basename() if garment else ""
	if Form.COMPATIBLE.has(id) and not Form.supports(id, Form.owner_class(atlas, set_data.art.head)):
		garment = null
		id = ""
	if form:
		if form.id == id: return
		form.clear(self)
		form = null
	if id == Form.TEACHER or id == Form.KING:
		form = Form.new(id)
		form.fit(self)
		if _last_pose: form.follow(self, _last_pose)
		garment = null
	var d := set_data
	var spine: float = d.origin.distance_to(d.neck)
	var chest := 0.45 if d.id == "stand" else 0.385
	_give("torso", {"garment": garment, "seam": Vector2(chest, spine) if garment else Vector2.ZERO})
	for side in 2:
		var elbow_at_rest: Vector2 = d.elbow[side]
		var lengths := Vector2(elbow_at_rest.distance_to(d.shoulder[side]), elbow_at_rest.distance_to(d.wrist[side]))
		_give("arm" + str(side), {"garment": garment, "seam": lengths if garment else Vector2.ZERO})

func _init(data: Dictionary, sheet: Atlas) -> void:
	set_data = data
	atlas = sheet
	name = data.id
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var art: Dictionary = data.art
	_part("arm0", art.arm[0], data.far_arm)
	for side in 2:
		var tint: Color = data.far_leg if side == 0 else Color.WHITE
		for id: String in (["leg", "shoe"] if data.shoe_over else ["shoe", "leg"]): _part(id + str(side), art[id][side], tint)
	_part("torso", art.torso)
	_part("arm1", art.arm[1])
	if art.has("hood"): _part("hood", art.hood)
	_part("head", art.head)
	# The forearm passes in front of the hood, the shoulder stays under it.
	if data.has("front"):
		_part("forearm", art.arm[1], Color.WHITE, data.front)
		parts.forearm.material = parts.arm1.material
	for side in 2:
		_bone("arm" + str(side), data.shoulder[side], data.elbow[side], data.wrist[side], data.arm[side], data.arm_soft[side], data.arm_girth[side])
		_bone("leg" + str(side), data.hip[side], data.knee[side], data.ankle[side], data.leg[side], data.leg_soft, data.leg_girth[side])
		_give("arm" + str(side), {"end": data.wrist[side], "cuff": data.cuff[side], "hand_axis": data.hand[side].normalized(), "cut": data.cut, "palm": data.palm[side], "size": data.scale})
		_give("leg" + str(side), {"size": data.scale, "root": data.hip[side], "root_blend": Vector2(data.pelvis.x, minf(data.pelvis.y, data.hip[side].distance_to(data.knee[side]) * 0.6))})
		# A shoe painted on tiptoe already has flat toes. The others bend across the sole.
		var sole := Vector2.from_angle(data.sole[side])
		var toes := Vector2(0.55, 0.83) if data.toe[side] else sole - Vector2(sole.y, -sole.x) * 0.7
		_give("shoe" + str(side), {"joint": data.ankle[side], "along": (data.knee[side] - data.ankle[side]).normalized(), "blend": data.sock,
			"size": data.shoe_size[side] * data.scale, "ball": data.ball[side], "toe_axis": toes})
	var axis: Vector2 = (data.neck - data.origin).normalized()
	_give("torso", {"joint": data.origin, "axis_a": axis, "axis_b": axis, "size": data.scale,
		"girth": data.get("torso_girth", 1.0), "sway_line": Vector4(data.origin.x, 0, data.origin.x - 140, 0)})
	if parts.has("hood"): _give("hood", {"joint": data.hood_at, "size": data.head_size, "sway_line": Vector4(data.hood_at.x - 20, 0, data.hood_at.x - 160, 0)})
	_give("head", {"joint": data.chin, "size": data.head_size, "sway_line": Vector4(0, data.chin.y - 165, 0, data.chin.y - 375)})

const ALL := Rect2(0, 0, 9999, 9999)
func _part(id: String, picture: String, tint := Color.WHITE, area := ALL) -> void:
	var web: Array = set_data.get("web", []) if id.begins_with("leg") else []
	var node := make_layer(atlas, picture, area, web, set_data.get("web_ink", Vector2.ZERO))
	node.self_modulate = tint
	parts[id] = node
	add_child(node)

static func make_layer(sheet: Atlas, picture: String, area := ALL, web: Array = [], ink := Vector2.ZERO) -> MeshInstance2D:
	var node := MeshInstance2D.new()
	var key := sheet.resource_path + picture + str(area)
	if not meshes.has(key): meshes[key] = _mesh(sheet, picture, area, web, ink)
	node.mesh = meshes[key]
	node.texture = sheet.texture
	node.material = ShaderMaterial.new()
	node.material.shader = LIMB
	# The shader moves the piece, so the engine must not skip it by the size of its mesh.
	RenderingServer.canvas_item_set_custom_rect(node.get_canvas_item(), true, Rect2(-2500, -2500, 5000, 5000))
	return node

static func _mesh(sheet: Atlas, picture: String, area: Rect2, web: Array, ink: Vector2) -> ArrayMesh:
	var box := Rect2(sheet.boxes[picture])
	var points := PackedVector2Array(); var uvs := PackedVector2Array(); var index := PackedInt32Array()
	# A dark patch behind the knee closes the gap when the calf folds up.
	for p: Vector2 in web: points.append(p); uvs.append(sheet.uv(picture, ink))
	if web: index.append_array([0, 1, 2, 0, 2, 3])
	var first := points.size()
	var cols := ceili(box.size.x / CELL); var rows := ceili(box.size.y / CELL)
	for y in rows + 1:
		for x in cols + 1:
			var p := (box.position + Vector2(x, y) * CELL).min(box.end)
			points.append(p); uvs.append(sheet.uv(picture, p))
	for y in rows:
		for x in cols:
			var i := first + y * (cols + 1) + x
			if area.has_point(points[i]): index.append_array([i, i + 1, i + cols + 2, i, i + cols + 2, i + cols + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _give(id: String, values: Dictionary) -> void:
	for key: String in values: parts[id].material.set_shader_parameter(key, values[key])

func _bone(id: String, root: Vector2, joint: Vector2, end: Vector2, length: float, soft: float, girth: float) -> void:
	var a := (joint - root).normalized(); var b := (end - joint).normalized()
	_give(id, {"joint": joint, "axis_a": a, "axis_b": b, "along": (a + b).normalized(), "blend": Vector2(-soft, soft), "stretch": Vector2(length, length), "girth": girth})

static func down(v: Vector2) -> float:
	return atan2(v.x, v.y)

# Turns a point of the drawn jacket into the pose.
static func trunk(data: Dictionary, pose: Body, p: Vector2) -> Vector2:
	var axis: Vector2 = (data.neck - data.origin).normalized()
	var v: Vector2 = p - data.origin
	v += axis * v.dot(axis) * (data.spine * pose.spine - 1.0)
	return pose.hips + (v * data.scale).rotated(pose.lean - data.lean)

# Match the projected length of an arm turning from the camera towards the target.
func set_arm_length(side: int, length: float) -> void:
	if set_data.arm[side] == length: return
	set_data.arm[side] = length
	_give("arm" + str(side), {"stretch": Vector2.ONE * length})

func elbow(pose: Body, side: int) -> Vector2:
	return elbow_at(set_data, pose, side)

static func elbow_at(d: Dictionary, pose: Body, side: int) -> Vector2:
	return pose.shoulder[side] + _down(pose.upper[side]) * d.shoulder[side].distance_to(d.elbow[side]) * d.arm[side] * d.scale

func fist(pose: Body, side: int) -> Vector2:
	return fist_at(set_data, pose, side)

static func fist_at(d: Dictionary, pose: Body, side: int) -> Vector2:
	var s: float = d.arm[side] * d.scale
	return elbow_at(d, pose, side) + _down(pose.lower[side]) * (d.elbow[side].distance_to(d.wrist[side]) * s + 75.0 * d.fist[side] * d.scale)

static func _down(angle: float) -> Vector2:
	return Vector2(sin(angle), cos(angle))

static func head_at(d: Dictionary, pose: Body) -> Vector2:
	return pose.collar + ((d.chin - d.hood_at) * d.head_size).rotated(pose.hood - d.hood)

func show_pose(pose: Body) -> void:
	_last_pose = pose
	var d := set_data
	for side in 2:
		var n := str(side)
		var root: Vector2 = d.shoulder[side]; var joint: Vector2 = d.elbow[side]; var end: Vector2 = d.wrist[side]
		var a: float = down(joint - root) - pose.upper[side]
		var b: float = down(end - joint) - pose.lower[side]
		_give("arm" + n, {"at": pose.shoulder[side] + (joint - root).rotated(a) * d.arm[side] * d.scale, "turn": Vector2(a, wrapf(b - a, -PI, PI)), "hand": Vector2(d.fist[side], pose.wrist[side])})
		_leg(side, pose)
	_give("torso", {"at": pose.hips, "turn": Vector2(pose.lean - d.lean, 0), "stretch": Vector2.ONE * d.spine * pose.spine, "sway": Vector2(0, 5) * pose.bounce})
	if parts.has("hood"): _give("hood", {"at": pose.collar, "turn": Vector2(pose.hood - d.hood, 0), "sway": Vector2(0, 8) * pose.bounce})
	_give("head", {"at": head_at(d, pose), "turn": Vector2(pose.head, 0), "sway": Vector2(-3, 5) * pose.bounce})
	if form: form.follow(self, pose)

# Two bones from the hip to the ankle, knee forward.
func _leg(side: int, pose: Body) -> void:
	var d := set_data
	var root: Vector2 = d.hip[side]; var joint: Vector2 = d.knee[side]; var end: Vector2 = d.ankle[side]
	var s: float = d.leg[side] * d.scale
	var a := root.distance_to(joint) * s; var b := joint.distance_to(end) * s
	var goal: Vector2 = pose.ankle[side]
	var tilt: float = pose.pitch[side] - d.sole[side]
	# Halfway between two foot angles the ball would sink into the ground.
	if d.has("ground"):
		var ball: float = goal.y + ((d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale).rotated(tilt).y
		var limit: float = (d.ball[side].y - d.ground) * d.scale / d.get("display_scale", 1.0)
		# In the three-quarter view the two painted soles are at different depths.
		if d.id == "stand": limit = 0.0
		goal.y -= maxf(0.0, ball - limit)
	var gap: Vector2 = goal - pose.hip[side]
	var span := clampf(gap.length(), absf(a - b) + 1.0, a + b - KNEE_RESERVE)
	short = maxf(short, gap.length() - span)
	var bend := acos(clampf((a * a + span * span - b * b) / (2.0 * a * span), -1.0, 1.0))
	var knee: Vector2 = pose.hip[side] + gap.normalized().rotated(-bend) * a
	var foot: Vector2 = pose.hip[side] + gap.normalized() * span
	if d.has("heading"):
		# Rotate the plane of flexion around the hip-ankle axis toward the toes.
		# Only the projection of each bone changes. Width and sole stay fixed.
		var center := pose.hip[side] + (knee - pose.hip[side]).project(gap)
		knee = center + (knee - center) * d.heading[side]
		var projected := Vector2(knee.distance_to(pose.hip[side]) / a, foot.distance_to(knee) / b)
		_give("leg" + str(side), {"stretch": projected * d.leg[side]})
	var thigh := wrapf((knee - pose.hip[side]).angle() - (joint - root).angle(), -PI, PI)
	var shin := wrapf((foot - knee).angle() - (end - joint).angle(), -PI, PI)
	_give("leg" + str(side), {"at": knee, "root_at": pose.hip[side], "turn": Vector2(thigh, wrapf(shin - thigh, -PI, PI))})
	feet[side] = foot + ((d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale).rotated(tilt)
	_give("shoe" + str(side), {"at": foot, "turn": Vector2(tilt, wrapf(shin - tilt, -PI, PI)), "toe": pose.toe[side] - d.toe[side]})
