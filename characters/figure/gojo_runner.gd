extends Node2D
# Shows Gojo running. Each limb has several paintings and shows the one made for its moment of the stride.
const Run := preload("res://characters/figure/gojo_run.gd")
const Body := preload("res://characters/figure/body.gd")
const LEG_SOFT := 46.0
const ARM_SOFT := 34.0
const SOCK := Vector2(8, 40)
var feet: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO] # Tips of the boots as shown.
var short := 0.0 # How far a foot stayed behind because the leg was too short.
var pose: Body
var parts := {}
var shown := {} # Painting shown by every limb.
var _pieces: GDScript

func _init(sheet: Resource) -> void:
	_pieces = load("res://characters/figure/pieces.gd")
	name = "gojo_run"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for id: String in Run.FAR_ARM: _limb(sheet, "far_" + id, "run_far_" + id, Run.FAR_ARM[id], ["shoulder", "elbow", "wrist"], ARM_SOFT)
	for side in 2:
		for id: String in Run.LEGS:
			_part(sheet, "boot_%s%d" % [id, side], "run_boot_" + id)
			var row: Dictionary = Run.LEGS[id]
			_give("boot_%s%d" % [id, side], {"joint": row.ankle, "along": (row.knee - row.ankle).normalized(), "blend": SOCK, "size": Run.SCALE})
		for id: String in Run.LEGS: _limb(sheet, "leg_%s%d" % [id, side], "run_leg_" + id, Run.LEGS[id], ["hip", "knee", "ankle"], LEG_SOFT)
	_part(sheet, "torso", "run_torso")
	_give("torso", {"joint": Run.HIP, "size": Run.SCALE})
	_part(sheet, "head", "run_head")
	_give("head", {"joint": Run.NECK, "size": Run.SCALE, "sway_line": Vector4(0, 330, 0, 200)})
	for id: String in Run.ARMS: _limb(sheet, id, "run_" + id, Run.ARMS[id], ["shoulder", "elbow", "wrist"], ARM_SOFT)

func _part(sheet: Resource, key: String, picture: String) -> void:
	parts[key] = _pieces.make_layer(sheet, picture)
	parts[key].name = key
	add_child(parts[key])

func _give(key: String, values: Dictionary) -> void:
	for name_of: String in values: parts[key].material.set_shader_parameter(name_of, values[name_of])

func _limb(sheet: Resource, key: String, picture: String, row: Dictionary, names: Array, soft: float) -> void:
	_part(sheet, key, picture)
	var a: Vector2 = (row[names[1]] - row[names[0]]).normalized(); var b: Vector2 = (row[names[2]] - row[names[1]]).normalized()
	_give(key, {"joint": row[names[1]], "axis_a": a, "axis_b": b, "along": (a + b).normalized(), "blend": Vector2(-soft, soft), "size": Run.SCALE})

# Lays a painted limb over the joints of the pose. The width of the cloth never changes.
func _bend(key: String, row: Dictionary, names: Array, root: Vector2, joint: Vector2, end: Vector2) -> void:
	var a: Vector2 = row[names[1]] - row[names[0]]; var b: Vector2 = row[names[2]] - row[names[1]]
	var first := wrapf((joint - root).angle() - a.angle(), -PI, PI)
	var second := wrapf((end - joint).angle() - b.angle(), -PI, PI)
	_give(key, {"at": joint, "turn": Vector2(first, wrapf(second - first, -PI, PI)),
		"stretch": Vector2(root.distance_to(joint) / a.length(), joint.distance_to(end) / b.length()) / Run.SCALE})

func show_pose(next: Body) -> void:
	pose = next
	_give("torso", {"at": pose.hips, "turn": Vector2(pose.lean, 0), "sway": Vector2.ZERO})
	_give("head", {"at": pose.collar, "turn": Vector2(pose.lean + pose.head, 0), "sway": Vector2(-3, 5) * pose.bounce})
	for side in 2:
		_leg(side)
		_arm(side)

func _pick(limb: String, keys: Array, chosen: String) -> void:
	if shown.get(limb) == chosen: return
	shown[limb] = chosen
	for key: String in keys: parts[key].visible = key == chosen

func _arm(side: int) -> void:
	var joint := pose.shoulder[side] + _down(pose.upper[side]) * Run.ARM_BONES.x * Run.SCALE
	var fore := _down(pose.lower[side]) * Run.SCALE
	var names := ["shoulder", "elbow", "wrist"]
	if side == 1:
		var id := Run.arm_at(pose.upper[1])
		_pick("arm1", Run.ARMS.keys(), id)
		_bend(id, Run.ARMS[id], names, pose.shoulder[1], joint, joint + fore * Run.ARM_BONES.y)
		return
	var id := Run.far_arm_at(pose.upper[0])
	_pick("arm0", ["far_front", "far_back"], "far_" + id)
	# Seen at a slant, the far forearm is as short as painted.
	var end: Vector2 = joint + fore * Run.FAR_ARM[id].elbow.distance_to(Run.FAR_ARM[id].wrist)
	_bend("far_" + id, Run.FAR_ARM[id], names, pose.shoulder[0], joint, end)

static func _down(angle: float) -> Vector2:
	return Vector2(sin(angle), cos(angle))

# Two bones from the hip to the ankle, knee forward.
func _leg(side: int) -> void:
	var a := Run.BONES.x * Run.SCALE; var b := Run.BONES.y * Run.SCALE
	var root := pose.hip[side]
	var gap := pose.ankle[side] - root
	var span := clampf(gap.length(), absf(a - b) + 1.0, a + b - 0.5)
	short = maxf(short, gap.length() - span)
	var open := acos(clampf((a * a + span * span - b * b) / (2.0 * a * span), -1.0, 1.0))
	var knee := root + gap.normalized().rotated(-open) * a
	var foot := root + gap.normalized() * span
	feet[side] = foot + (Run.BALL * Run.SCALE + Run.Stride.TIP).rotated(pose.pitch[side])
	var t := fposmod(pose.phase + 0.5 * side, 1.0)
	var id := Run.leg_at(t); var boot := Run.leg_at(t, "boot")
	var end := str(side)
	_pick("leg" + end, Run.LEGS.keys().map(func(key: String): return "leg_" + key + end), "leg_" + id + end)
	_pick("boot" + end, Run.LEGS.keys().map(func(key: String): return "boot_" + key + end), "boot_" + boot + end)
	var row: Dictionary = Run.LEGS[id]
	_bend("leg_" + id + end, row, ["hip", "knee", "ankle"], root, knee, foot)
	row = Run.LEGS[boot]
	var tilt: float = pose.pitch[side] - row.sole
	var shin := wrapf((foot - knee).angle() - (row.ankle - row.knee).angle(), -PI, PI)
	_give("boot_" + boot + end, {"at": foot, "turn": Vector2(tilt, wrapf(shin - tilt, -PI, PI))})
