extends "res://characters/yuji/part_profile.gd"

const PARTS := [&"head", &"torso", &"hips", &"upper_arm", &"forearm", &"fist", &"far_fist", &"thigh", &"shin", &"shoe"]

@export var texture: Texture2D
@export var far_fist_texture: Texture2D
@export var thigh_length := 44.0
@export var shin_length := 43.0
@export var upper_arm_length := 31.0
@export var forearm_length := 27.0
@export var hip_width := 20.0
@export var shoulder_width := 31.0
@export var spine_length := 51.0
@export var stride := 204.0
@export_range(0.2, 0.45) var contact := 0.32

func sole_depth() -> float:
	var rect := regions[&"shoe"]
	return (rect.end.y - pivots[&"shoe"].y) * sizes[&"shoe"].y / rect.size.y

func toe_tip() -> Vector2:
	var rect := regions[&"shoe"]
	return (Vector2(rect.end) - pivots[&"shoe"]) * sizes[&"shoe"] / Vector2(rect.size)

func sole_lift(angle: float) -> float:
	var edge := toe_tip().x - (0.0 if angle > 0 else sizes[&"shoe"].x)
	return maxf(0.0, edge * sin(angle) + sole_depth() * (cos(angle) - 1.0))

func texture_for(part: StringName) -> Texture2D:
	return far_fist_texture if part == &"far_fist" else texture

func validation_error() -> String:
	for part in PARTS:
		var source := texture_for(part)
		if not source:
			return "Missing rig texture: %s." % part
		var bounds := Rect2i(Vector2i.ZERO, source.get_size())
		var error := part_validation_error(part, bounds)
		if not error.is_empty():
			return error
	for length in [thigh_length, shin_length, upper_arm_length, forearm_length, hip_width,
			shoulder_width, spine_length, stride]:
		if not is_finite(length) or length <= 0:
			return "Bone lengths and stride must be positive."
	if not is_finite(contact) or contact < 0.2 or contact > 0.45 or stride * contact >= 2.0 * (thigh_length + shin_length):
		return "Invalid foot contact interval."
	return ""
