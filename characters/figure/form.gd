extends RefCounted

# A second set of painted pieces follows the existing skeleton. Collision, contact
# points, travel, and the pose clock stay on the original fighter.
const Body := preload("res://characters/figure/body.gd")
const Atlas := preload("res://characters/figure/part_atlas.gd")
const Boss := preload("res://characters/enemies/story/layers/skins.gd")
const TEACHER := "outfit_gojo"
const KING := "outfit_sukuna"
const ARMS := ["arm0", "arm1"]
const LEGS := ["leg0", "leg1"]
const SHOES := ["shoe0", "shoe1"]

var id: String
var sheet: Atlas
var data: Dictionary
var parts := {}
var _colors := {}
var _order: Array[Node] = []
var _hands := false

func _init(identifier: String) -> void:
	id = identifier
	if id == KING:
		sheet = load("res://characters/figure/sukuna_parts.tres")
		data = Boss.build(&"sukuna", false)
		data.scale = 1.23
		data.head_size = 1.26
		data.origin.y -= 27
		data.torso_girth = 1.11
		data.chin.y -= 10.0
		data.fist = [0.94, 0.94]
		data.arm_soft = [68.0, 68.0]
		data.sock = Vector2(10, 62)
		# The boss points with one hand. His other sleeve ends in a closed fist,
		# which fits the playable stances and does not protrude beyond a held tool.
		data.art.arm[0] = data.art.arm[1]
		for key in ["shoulder", "elbow", "wrist", "cuff", "hand", "palm"]:
			data[key][0] = data[key][1]
		for i in 2:
			data.palm[i].z = 185.0
			data.hand[i] = Vector2(-0.11, 1)
		data.cuff = [Vector2(300, 563), Vector2(300, 563)]
	else:
		sheet = load("res://characters/figure/gojo_parts.tres")
		data = _teacher()

static func _teacher() -> Dictionary:
	var d := Boss.BASE.COMMON.duplicate(true)
	d.id = "gojo"
	d.scale = 1.65
	d.head_size = 1.68
	d.origin = Vector2(239, 532)
	d.torso_girth = 1.15
	d.neck = Vector2(219, 322)
	d.chin = d.neck - Vector2(0, 10)
	d.shoulder = [Vector2(168, 285), Vector2(168, 285)]
	d.elbow = [Vector2(146, 369), Vector2(146, 369)]
	d.wrist = [Vector2(139, 459), Vector2(139, 459)]
	d.hand = [Vector2(-0.06, 1), Vector2(-0.06, 1)]
	d.palm = [Vector3(139, 482, 96), Vector3(139, 482, 96)]
	d.cuff = d.wrist
	d.arm_soft = [33.0, 33.0]
	d.arm_girth = [1.32, 1.38]
	d.fist = [1.45, 1.42]
	d.hip = [Vector2(291, 574), Vector2(291, 574)]
	d.knee = [Vector2(298, 679), Vector2(298, 679)]
	d.ankle = [Vector2(303, 790), Vector2(303, 790)]
	d.ball = [Vector2(368, 861), Vector2(368, 861)]
	d.leg_soft = 41.0
	d.pelvis = Vector2(-12, 45)
	d.sock = Vector2(-8, 22)
	d.far_leg = Color(0.78, 0.76, 0.86)
	d.far_arm = Color(0.94, 0.93, 0.97)
	d.art = {"head": "gojo_head", "torso": "gojo_body", "arm": ["gojo_far", "gojo_near"],
		"leg": ["gojo_leg", "gojo_leg"], "shoe": ["gojo_shoe", "gojo_shoe"]}
	return d

# Parenting each mesh to its own source lets the riding layer and the independent
# running legs of a moving caster continue to control their draw order.
func fit(source, donor) -> void:
	parts = donor.parts
	_hands = source.set_data.art.head == "nobara_head" or source.atlas.resource_path == "res://characters/nobara/parts.tres"
	if source.atlas.resource_path == "res://characters/megumi/parts.tres":
		_hands = source.set_data.id == "seal"
	_order = source.get_children()
	for side in 2:
		var shoe: Node = source.parts[SHOES[side]]
		var leg: Node = source.parts[LEGS[side]]
		if shoe.get_index() > leg.get_index(): source.move_child(shoe, leg.get_index())
	if source.set_data.get("near_leg_over", false):
		source.move_child(source.parts.torso, source.parts.arm1.get_index() - 1)
	for key: String in source.parts:
		var original: MeshInstance2D = source.parts[key]
		_colors[key] = original.self_modulate
		if _hands and key in ARMS:
			original.material.set_shader_parameter("grip", 1.0)
			# Retain just the prop and hand, not the extra foreground pass
			# of the old forearm. Tuck the white cuff under the new sleeve.
			var side := ARMS.find(key)
			var d: Dictionary = source.set_data
			var overlap := 14 if d.id == "stand" else 22
			if d.id == "strike" and side == 1: overlap = 3
			var seam: Vector2 = d.wrist[side] - d.hand[side].normalized() * overlap
			original.material.set_shader_parameter("cuff", seam)
			if d.id == "strike" and side == 0:
				# The painted fingers turn around the palm. Include the wrist
				# as well when separating them from the old sleeve.
				var palm: Vector3 = d.palm[side]
				palm.z = Vector2(palm.x, palm.y).distance_to(seam) + 22
				original.material.set_shader_parameter("palm", palm)
			parts[key].material.set_shader_parameter("grip", -1.0)
		else:
			original.self_modulate.a = 0
		if parts.has(key):
			donor.remove_child(parts[key])
			original.add_child(parts[key])
	donor.free()

func clear(source) -> void:
	for key: String in _colors:
		var original: MeshInstance2D = source.parts[key]
		original.self_modulate = _colors[key]
		if _hands and key in ARMS:
			original.material.set_shader_parameter("grip", 0.0)
			original.material.set_shader_parameter("cuff", source.set_data.cuff[ARMS.find(key)])
			original.material.set_shader_parameter("palm", source.set_data.palm[ARMS.find(key)])
	for piece: MeshInstance2D in parts.values(): piece.free()
	for i in _order.size(): source.move_child(_order[i], i)
	parts.clear()

func follow(source, pose: Body) -> void:
	var axis: Vector2 = data.neck - data.origin
	var spine := pose.collar - pose.hips
	var torso: ShaderMaterial = parts.torso.material
	torso.set_shader_parameter("at", pose.hips)
	torso.set_shader_parameter("turn", Vector2(axis.angle_to(spine), 0))
	torso.set_shader_parameter("stretch", Vector2.ONE * spine.length() / (axis.length() * data.scale))
	var head: ShaderMaterial = parts.head.material
	head.set_shader_parameter("at", pose.collar)
	head.set_shader_parameter("turn", Vector2(pose.head, 0))
	head.set_shader_parameter("sway", Vector2(-3, 5) * pose.bounce)
	for side in 2:
		_follow_arm(source, pose, side)
		_follow_leg(source, pose, side)

func _follow_arm(source, pose: Body, side: int) -> void:
	var elbow: Vector2 = source.elbow(pose, side)
	var d: Dictionary = source.set_data
	var length: float = d.elbow[side].distance_to(d.wrist[side]) * d.arm[side] * d.scale
	if _hands and id == KING:
		length += (data.wrist[side] - data.cuff[side]).length() * data.scale
		if d.id == "stand": length += 17.0
	if _hands and d.id == "strike" and side == 1:
		length += 22.0 if id == TEACHER else 37.0
	var wrist := elbow + Vector2(sin(pose.lower[side]), cos(pose.lower[side])) * length
	var arm: ShaderMaterial = parts[ARMS[side]].material
	# A broad chest (especially Panda) has wider sockets than either uniform.
	# Bring only the start of the sleeve to the shoulder seam, keeping the hand.
	var seam := pose.hips.lerp(pose.collar, 0.72)
	var shoulder := seam + (pose.shoulder[side] - seam).limit_length(128)
	if id == KING:
		var up := pose.hips.direction_to(pose.collar)
		shoulder -= up * maxf(0, (shoulder - seam).dot(up) + 14)
	_bend(arm, data.elbow[side] - data.shoulder[side], data.wrist[side] - data.elbow[side],
		shoulder, elbow, wrist)
	arm.set_shader_parameter("hand", Vector2(data.fist[side], pose.wrist[side]))

func _follow_leg(source, pose: Body, side: int) -> void:
	var knee: Vector2 = source.parts[LEGS[side]].material.get_shader_parameter("at")
	var sole: Vector2 = (data.ball[side] - data.ankle[side]) * data.scale
	var ankle: Vector2 = source.feet[side] - sole.rotated(pose.pitch[side])
	var leg: ShaderMaterial = parts[LEGS[side]].material
	var hip := pose.hips + (pose.hip[side] - pose.hips).limit_length(68)
	hip.y = clampf(hip.y, pose.hips.y - 18.0, pose.hips.y + 10.0)
	var shin := _bend(leg, data.knee[side] - data.hip[side], data.ankle[side] - data.knee[side],
		hip, knee, ankle)
	leg.set_shader_parameter("root_at", hip)
	var shoe: ShaderMaterial = parts[SHOES[side]].material
	shoe.set_shader_parameter("at", ankle)
	shoe.set_shader_parameter("turn", Vector2(pose.pitch[side], wrapf(shin - pose.pitch[side], -PI, PI)))
	shoe.set_shader_parameter("toe", pose.toe[side])

func _bend(material: ShaderMaterial, upper: Vector2, lower: Vector2,
		root: Vector2, joint: Vector2, end: Vector2) -> float:
	var a := upper.angle_to(joint - root)
	var b := lower.angle_to(end - joint)
	var lengths := Vector2(root.distance_to(joint) / upper.length(), joint.distance_to(end) / lower.length())
	material.set_shader_parameter("at", joint)
	material.set_shader_parameter("stretch", lengths / data.scale)
	material.set_shader_parameter("turn", Vector2(a, wrapf(b - a, -PI, PI)))
	return b
