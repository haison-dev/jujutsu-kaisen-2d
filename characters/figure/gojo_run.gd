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
const HEIGHT := -524.0 # Of the hips: the trailing leg is nearly straight when it pushes off.
const BOB := 9.0
const PEAK := 0.45 # Of the cycle, in the air after the far foot has left.
const REACH := 0.99 # Of the full leg.
const BEATS := 36 # Samples of half a cycle. The other half repeats them with the feet swapped.
const SOFT := 6 # Samples over which the hips sink before a far step.
const LEAD := 0.90 # Of the cycle: the arm is furthest back when its own foot reaches furthest ahead.
const SWING := Vector2(-1.37, 0.37) # Upper arm of the class at both ends.

static var _heights := {} # Height of the hips through half a cycle, by heading.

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
	out.hips.y = lerpf(HEIGHT, _height(d, pose.phase, pose.axis), pose.gait)
	for side in 2:
		steps[side] = _step(d, own, pose, side)
		out.hip[side].x = pose.hip[side].x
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

# Up or down the map a foot can land below the reach of the leg. The hips sink for it, the leg never stretches.
# They sink ahead of the step and rise after it, so that he is never pulled down at once.
static func _height(d: Dictionary, phase: float, axis: Vector2) -> float:
	var key := axis.snapped(Vector2.ONE * 0.02)
	if not _heights.has(key):
		var needed := PackedFloat32Array()
		var full: float = (d.hip[0].distance_to(d.knee[0]) + d.knee[0].distance_to(d.ankle[0])) * d.leg[0] * d.scale * REACH
		for i in BEATS:
			var at := 0.5 * i / BEATS
			var low := HEIGHT - BOB * cos(TAU * 2.0 * (at - PEAK))
			for side in 2:
				var step := Stride.foot(fposmod(at + 0.5 * side, 1.0), key)
				var ankle := _ankle(d, side, step)
				low = maxf(low, ankle.y - sqrt(maxf(0.0, full * full - ankle.x * ankle.x)))
			needed.append(low)
		var smooth := PackedFloat32Array()
		for i in BEATS:
			var sum := 0.0
			for j in range(-SOFT, SOFT + 1):
				var most := -INF
				for k in range(-SOFT, SOFT + 1): most = maxf(most, needed[posmod(i + j + k, BEATS)])
				sum += most
			smooth.append(sum / (SOFT * 2 + 1))
		_heights[key] = smooth
	var beat := fposmod(phase * 2.0, 1.0) * BEATS
	var table: PackedFloat32Array = _heights[key]
	return lerpf(table[int(beat) % BEATS], table[(int(beat) + 1) % BEATS], fposmod(beat, 1.0))

static func _ankle(d: Dictionary, side: int, step: Vector3) -> Vector2:
	return Vector2(step.x, step.y) - ((d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale).rotated(step.z - d.sole[side])

# Ankle and pitch. While he sets off or stops, the ball of his boot comes from where the class has its own.
static func _step(d: Dictionary, own: Dictionary, pose: Body, side: int) -> Vector3:
	var ball: Vector2 = pose.ankle[side] + ((own.ball[side] - own.ankle[side]) * own.shoe_size[side] * own.scale).rotated(pose.pitch[side] - own.sole[side])
	var from := Vector3(ball.x, ball.y, pose.pitch[side])
	var step := from.lerp(Stride.foot(fposmod(pose.phase + 0.5 * side, 1.0), pose.axis), pose.gait)
	var ankle := _ankle(d, side, step)
	return Vector3(ankle.x, ankle.y, step.z)
