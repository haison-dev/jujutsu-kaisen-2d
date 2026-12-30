extends "res://characters/figure/form_layers.gd"

const Body := preload("res://characters/figure/body.gd")

const Classes := preload("res://characters/character_classes.gd")
const COMPATIBLE := {
	TEACHER: [Classes.YUJI, Classes.MEGUMI],
	KING: [Classes.YUJI, Classes.MEGUMI]
}

static func supports(outfit: String, class_id: StringName) -> bool:
	return not COMPATIBLE.has(outfit) or class_id in COMPATIBLE[outfit]

static func owner_class(atlas: Atlas, head: String) -> StringName:
	for key: StringName in Classes.PROFILES:
		var folder: String = Classes.PROFILES[key].get_base_dir()
		if atlas.resource_path.get_base_dir() == folder or head == folder.get_file() + "_head":
			return key
	return &""

func follow(source, pose: Body) -> void:
	if _is_rest(source, pose):
		_stand(pose)
		return
	set_mode(false)
	var axis: Vector2 = data.chin - data.origin
	var spine := pose.collar - pose.hips
	var scale_y: float = spine.length() / (axis.length() * data.scale)
	var tilt := axis.angle_to(spine)
	for key in ["torso", "hem", "neck", "collar"]:
		transform(key, data.origin, pose.hips, Vector2(tilt, 0), axis.normalized(), Vector2.ONE * scale_y)
	transform("hip", data.origin, pose.hips, Vector2(tilt * 0.23, 0), axis.normalized(), Vector2.ONE * 0.9, 0.70)
	var tuck := maxf(0, tilt - pose.head) * 42
	transform("head", data.chin, pose.collar + Vector2(0, tuck), Vector2(pose.head, 0))
	for side in 2:
		var socket: Vector2 = data.shoulder[side] - data.origin
		socket += socket.project(axis) * (scale_y - 1.0)
		var shoulder: Vector2 = pose.hips + (socket * data.scale).rotated(tilt)
		_arm(source, pose, side, shoulder.lerp(pose.shoulder[side], 0.44))
		_leg(source, pose, side)

# A planted kick also uses the stand painting. Switch to articulated limbs as
# soon as a foot rises or an arm leaves the small breathing arc.
func _is_rest(source, pose: Body) -> bool:
	var d: Dictionary = source.set_data
	if d.id != "stand" or not d.has("ground") or absf(pose.lean) > 0.015: return false
	for i in 2:
		var axis: Vector2 = d.elbow[i] - d.shoulder[i]
		if absf(pose.upper[i] - atan2(axis.x, axis.y)) > 0.095: return false
		if absf(source.feet[i].y) > 1.0: return false
	return true

# All sixteen visible cuts use the same source-space registration. The heels
# stay planted while one shallow breath follows the original standing cycle.
func _stand(pose: Body) -> void:
	set_mode(true)
	var ground := Vector2(data.origin.x, maxf(data.ball[0].y, data.ball[1].y))
	var breath := 1.0 + 0.38 * (pose.head + 0.008 * sin(0.5))
	for key: String in data.order:
		transform(key, ground, Vector2.ZERO, Vector2.ZERO, Vector2.UP, Vector2.ONE * breath)

func _arm(source, pose: Body, i: int, shoulder: Vector2) -> void:
	var d: Dictionary = source.set_data
	var elbow: Vector2 = source.elbow(pose, i)
	var length: float = d.elbow[i].distance_to(d.wrist[i]) * d.arm[i] * d.scale
	var along := Vector2(sin(pose.lower[i]), cos(pose.lower[i]))
	var wrist := elbow + along * length
	var n := str(i)
	var from := 1 if id == TEACHER else i
	_segment("upper" + n, data.shoulder[from], data.elbow[from], shoulder, elbow)
	_segment("lower" + n, data.elbow[from], data.wrist[from], elbow, wrist)
	if parts.has("pad_elbow" + n):
		transform("pad_elbow" + n, data.elbow[from], elbow, Vector2.ZERO)
	var spin: float = data.axis[i].angle_to(along) + pose.wrist[i]
	transform("fist" + n, data.fist[i], wrist, Vector2(spin, 0))

func _segment(key: String, start: Vector2, end: Vector2, a: Vector2, b: Vector2) -> void:
	var axis := end - start
	var ratio: float = a.distance_to(b) / (axis.length() * data.scale)
	transform(key, start, a, Vector2(axis.angle_to(b - a), 0), axis.normalized(), Vector2.ONE * ratio)

func _leg(source, pose: Body, i: int) -> void:
	var n := str(i)
	var knee: Vector2 = source.parts["leg" + n].material.get_shader_parameter("at")
	var mirror := -1.0 if data.ball[i].x < data.ankle[i].x else 1.0
	var sole: Vector2 = (data.ball[i] - data.ankle[i]) * data.scale
	sole.x *= mirror
	var ankle: Vector2 = source.feet[i] - sole.rotated(pose.pitch[i])
	var hip := pose.hips + (pose.hip[i] - pose.hips).limit_length(70)
	var thigh: Vector2 = data.knee[i] - data.hip[i]
	var shin: Vector2 = data.ankle[i] - data.knee[i]
	var a := thigh.angle_to(knee - hip)
	var b := shin.angle_to(ankle - knee)
	var stretch := Vector2(hip.distance_to(knee) / thigh.length(), knee.distance_to(ankle) / shin.length())
	var first := thigh.normalized()
	var second := shin.normalized()
	transform("leg" + n, data.knee[i], knee, Vector2(a, wrapf(b - a, -PI, PI)),
		first, stretch / data.scale, 1.0, second)
	var leg: ShaderMaterial = parts["leg" + n].material
	leg.set_shader_parameter("along", (first + second).normalized())
	leg.set_shader_parameter("blend", Vector2(-0.38, 0.38) * minf(thigh.length(), shin.length()))
	transform("shoe" + n, data.ankle[i], ankle, Vector2(pose.pitch[i], 0), Vector2.UP, Vector2.ONE, mirror)
