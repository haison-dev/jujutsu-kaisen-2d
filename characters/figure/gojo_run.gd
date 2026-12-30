extends RefCounted
# Gojo's own run. The class sets the stride, but head, back, arms and legs keep the build of his standing figure.
# Points are pixels of source/gojo_run.png, the far side first. The picture shows the near arm at the back of its swing
# and the far arm at the front, so every arm goes from one to the other.
const Body := preload("res://characters/figure/body.gd")
const Stride := preload("res://characters/figure/gojo_stride.gd")
const SCALE := 1.74 # As ART.figure in form.gd: the head is as large as when he stands.
const HIP := Vector2(605, 757)
const SHOULDER := [Vector2(712, 562), Vector2(583, 565)]
const BUILD := 1.17 # The painted run is slimmer than his standing figure. Back, sleeves and trousers are widened, never lengthened.
const LEAN := 0.155 # Of the painted back.
const BACK := Vector2(-0.95, 0.60) # Upper arm behind him, and how far the elbow is bent there.
const FRONT := Vector2(0.45, 1.40)
const HIPS := Vector2(-490, 0.65) # Their height, lower than those of the class so that his knees bend as painted, and their share of its bob.
const CLASS_HIPS := -540.0
const REACH := 0.995 # Of the full leg.
const LEAD := 0.90 # Of the cycle: the arm is furthest back when its own foot reaches furthest ahead.
const SWING := Vector2(-1.37, 0.37) # Upper arm of the class at both ends.

static func data(common: Dictionary) -> Dictionary:
	var d := common.duplicate(true)
	d.merge({
		"id": "gojo_run", "scale": SCALE, "head_size": SCALE, "lean": LEAN, "hood": 0.0, "spine": 1.0, "torso_girth": BUILD,
		"origin": HIP, "neck": Vector2(655, 525), "collar": Vector2(655, 535), "hood_at": Vector2(655, 535), "chin": Vector2(668, 490),
		"shoulder": SHOULDER, "elbow": [Vector2(757, 632), Vector2(505, 622)], "wrist": [Vector2(812, 597), Vector2(473, 697)],
		"cuff": [Vector2(812, 597), Vector2(473, 697)], "hand": [Vector2(0.25, -0.97), Vector2(-0.05, 1.0)],
		"palm": [Vector3(812, 597, 999), Vector3(473, 697, 999)], "arm": [1.12, 1.0], "arm_soft": [34.0, 40.0], "arm_girth": [BUILD, BUILD],
		"fist": [1.08, 1.08], "cut": 8.0,
		"hip": [HIP, HIP], "knee": [Vector2(752, 762), Vector2(752, 762)], "ankle": [Vector2(806, 884), Vector2(806, 884)],
		"ball": [Vector2(866, 936), Vector2(866, 936)], "leg": [0.97, 0.97], "leg_soft": 52.0, "leg_girth": [1.24, 1.24], "pelvis": Vector2.ZERO,
		"shoe_size": [1.10, 1.10], "sole": [-0.49, -0.49], "sock": Vector2(18, 50), "shoe_over": false, "front": Rect2(0, 640, 9999, 9999),
		"long": [HIP, Vector2(512, 841), Vector2(422, 922)],
		"heel": {"ball": Vector2(359, 970), "sole": 1.29},
		"web": [Vector2(690, 775), Vector2(735, 775), Vector2(757, 805), Vector2(775, 850)], "web_ink": Vector2(660, 785),
		"far_arm": Color(0.86, 0.79, 0.88), "far_leg": Color(0.88, 0.84, 0.92),
		"art": {"torso": "run_torso", "arm": ["run_far_arm", "run_arm"], "leg": ["run_leg", "run_leg"], "shoe": ["run_foot", "run_foot"], "hood": "run_hood", "head": "run_head", "long": "run_long", "seat": "run_seat", "heel": "run_heel"}
	}, true)
	return d

# own is the set of the class, pose its pose.
static func pose_of(d: Dictionary, own: Dictionary, pose: Body, pieces: GDScript) -> Body:
	var out := Body.new()
	out.copy(pose)
	out.lean = LEAN + (pose.lean - 0.36) * 0.6
	var steps: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	out.hips.y = HIPS.x + (pose.hips.y - CLASS_HIPS) * HIPS.y
	for side in 2:
		steps[side] = _step(d, own, pose, side)
		out.hip[side].x = pose.hip[side].x
		# Up or down the map a foot can land below the reach of the leg. The hips sink, the leg never stretches.
		var full: float = (d.hip[side].distance_to(d.knee[side]) + d.knee[side].distance_to(d.ankle[side])) * d.leg[side] * d.scale * REACH
		out.hips.y = maxf(out.hips.y, steps[side].y - sqrt(maxf(0.0, full * full - pow(steps[side].x - out.hip[side].x, 2.0))))
	for side in 2: out.hip[side].y = out.hips.y
	out.collar = pieces.trunk(d, out, d.collar)
	out.hood = (out.lean - LEAN) * 0.8
	out.head = out.hood * 0.5
	for side in 2:
		var t := fposmod(pose.phase + 0.5 * side, 1.0)
		var share := clampf((pose.upper[side] - SWING.x) / (SWING.y - SWING.x), -0.1, 1.1)
		share = lerpf(share, 0.5 - 0.5 * cos(TAU * (t - LEAD)), pose.gait)
		out.upper[side] = lerpf(BACK.x, FRONT.x, share)
		out.lower[side] = out.upper[side] + lerpf(BACK.y, FRONT.y, share)
		var roll := Vector2((share * share - 1.0) * 115.0, (1.0 - share) * 18.0) if side == 0 else share * Vector2(28, 10)
		out.shoulder[side] = pieces.trunk(d, out, _wide(d, d.shoulder[side])) + roll
		out.ankle[side] = Vector2(steps[side].x, steps[side].y)
		out.pitch[side] = steps[side].z
		out.toe[side] = lerpf(pose.toe[side], Stride.toe(t, pose.axis), pose.gait)
	return out

# Where a point of the picture sits on the widened back.
static func _wide(d: Dictionary, p: Vector2) -> Vector2:
	var axis: Vector2 = (d.neck - d.origin).normalized()
	var v: Vector2 = p - d.origin
	return d.origin + v * BUILD - axis * v.dot(axis) * (BUILD - 1.0)

# Ankle and pitch. While he sets off or stops, the ball of his boot comes from where the class has its own.
static func _step(d: Dictionary, own: Dictionary, pose: Body, side: int) -> Vector3:
	var ball: Vector2 = pose.ankle[side] + ((own.ball[side] - own.ankle[side]) * own.shoe_size[side] * own.scale).rotated(pose.pitch[side] - own.sole[side])
	var from := Vector3(ball.x, ball.y, pose.pitch[side])
	var step := from.lerp(Stride.foot(fposmod(pose.phase + 0.5 * side, 1.0), pose.axis), pose.gait)
	var ankle: Vector2 = Vector2(step.x, step.y) - ((d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale).rotated(step.z - d.sole[side])
	return Vector3(ankle.x, ankle.y, step.z)
