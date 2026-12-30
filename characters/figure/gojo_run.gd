extends RefCounted
# Gojo's own run. The class sets the stride, but head, back, arms and legs keep the build of his standing figure.
# Points are pixels of source/gojo_run.png, the far side first. The picture shows the near arm at the back of its swing
# and the far arm at the front, so every arm goes from one to the other.
const Body := preload("res://characters/figure/body.gd")
const SCALE := 1.74 # As ART.figure in form.gd: the head is as large as when he stands.
const HIP := Vector2(605, 757)
const SHOULDER := [Vector2(712, 562), Vector2(583, 565)]
const LEAN := 0.155 # Of the painted back.
const BACK := Vector2(-0.95, 0.60) # Upper arm behind him, and how far the elbow is bent there.
const FRONT := Vector2(0.45, 1.40)
const SWING := Vector2(-1.37, 0.37) # Upper arm of the class at both ends.

static func data(common: Dictionary) -> Dictionary:
	var d := common.duplicate(true)
	d.merge({
		"id": "gojo_run", "scale": SCALE, "head_size": SCALE, "lean": LEAN, "hood": 0.0, "spine": 1.0, "torso_girth": 1.0,
		"origin": HIP, "neck": Vector2(655, 525), "collar": Vector2(655, 535), "hood_at": Vector2(655, 535), "chin": Vector2(668, 490),
		"shoulder": SHOULDER, "elbow": [Vector2(757, 632), Vector2(505, 622)], "wrist": [Vector2(812, 597), Vector2(473, 697)],
		"cuff": [Vector2(812, 597), Vector2(473, 697)], "hand": [Vector2(0.25, -0.97), Vector2(-0.05, 1.0)],
		"palm": [Vector3(812, 597, 999), Vector3(473, 697, 999)], "arm": [1.12, 1.0], "arm_soft": [34.0, 40.0], "arm_girth": [1.0, 1.0],
		"fist": [1.0, 1.0], "cut": 8.0,
		"hip": [HIP, HIP], "knee": [Vector2(752, 762), Vector2(752, 762)], "ankle": [Vector2(806, 884), Vector2(806, 884)],
		"ball": [Vector2(866, 936), Vector2(866, 936)], "leg": [0.97, 0.97], "leg_soft": 52.0, "leg_girth": [1.0, 1.0], "pelvis": Vector2.ZERO,
		"shoe_size": [1.0, 1.0], "sole": [-0.49, -0.49], "sock": Vector2(18, 50), "shoe_over": false, "front": Rect2(0, 640, 9999, 9999),
		"web": [Vector2(690, 775), Vector2(735, 775), Vector2(757, 805), Vector2(775, 850)], "web_ink": Vector2(660, 785),
		"far_arm": Color(0.86, 0.79, 0.88), "far_leg": Color(0.76, 0.71, 0.84),
		"art": {"torso": "run_torso", "arm": ["run_far_arm", "run_arm"], "leg": ["run_leg", "run_leg"], "shoe": ["run_foot", "run_foot"], "hood": "run_hood", "head": "run_head"}
	}, true)
	return d

# own is the set of the class, pose its pose.
static func pose_of(d: Dictionary, own: Dictionary, pose: Body, pieces: GDScript) -> Body:
	var out := Body.new()
	out.copy(pose)
	out.lean = LEAN + (pose.lean - 0.36) * 0.6
	out.collar = pieces.trunk(d, out, d.collar)
	out.hood = (out.lean - LEAN) * 0.8
	out.head = out.hood * 0.5
	for side in 2:
		var share := clampf((pose.upper[side] - SWING.x) / (SWING.y - SWING.x), -0.1, 1.1)
		out.upper[side] = lerpf(BACK.x, FRONT.x, share)
		out.lower[side] = out.upper[side] + lerpf(BACK.y, FRONT.y, share)
		var roll := Vector2((share * share - 1.0) * 115.0, (1.0 - share) * 18.0) if side == 0 else share * Vector2(28, 10)
		out.shoulder[side] = pieces.trunk(d, out, d.shoulder[side]) + roll
		# The ball of his boot lands where the one of the class does.
		var his: Vector2 = ((own.ball[side] - own.ankle[side]) * own.shoe_size[side] * own.scale).rotated(pose.pitch[side] - own.sole[side])
		var ball: Vector2 = ((d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale).rotated(pose.pitch[side] - d.sole[side])
		out.ankle[side] = pose.ankle[side] + his - ball
	return out
