extends RefCounted
# Gojo's own run, painted at four moments and cut into limbs by source/cut_gojo_run.gd. Points are pixels of those paintings.
# A leg passes through seven of them in one cycle: three on the ground, painted on the far side, then four in the air.
const Body := preload("res://characters/figure/body.gd")
const Stride := preload("res://characters/figure/gojo_stride.gd")
const SCALE := 1.74 # As ART.figure in form.gd: the head is as large as when he stands.
# from is the share of the cycle, counted from the landing, at which a painting takes over.
const LEGS := {
	"fa": {"from": 0.93, "hip": Vector2(627, 706), "knee": Vector2(750, 785), "ankle": Vector2(742, 918), "sole": -0.05},
	"fb": {"from": 0.055, "hip": Vector2(627, 712), "knee": Vector2(738, 795), "ankle": Vector2(662, 923), "sole": 0.0},
	"fd": {"from": 0.15, "boot": 0.30, "hip": Vector2(627, 695), "knee": Vector2(570, 807), "ankle": Vector2(440, 901), "sole": 0.99},
	"na": {"from": 0.45, "hip": Vector2(627, 706), "knee": Vector2(561, 828), "ankle": Vector2(417, 844), "sole": 1.36},
	"nb": {"from": 0.555, "hip": Vector2(627, 712), "knee": Vector2(619, 848), "ankle": Vector2(476, 841), "sole": 1.10},
	"nc": {"from": 0.667, "hip": Vector2(627, 706), "knee": Vector2(737, 781), "ankle": Vector2(610, 854), "sole": 0.45},
	"nd": {"from": 0.79, "hip": Vector2(627, 695), "knee": Vector2(761, 723), "ankle": Vector2(775, 861), "sole": -0.25}}
const ORDER := ["fb", "fd", "na", "nb", "nc", "nd", "fa"]
const BONES := Vector2(137, 146) # Thigh and shin. The paintings differ by a few pixels.
const BALL := Vector2(75, 110) # From the ankle to the ball of the foot, on a level sole.
const ARMS := {
	"arm_a": {"shoulder": Vector2(638, 518), "elbow": Vector2(668, 605), "wrist": Vector2(774, 578)},
	"arm_c": {"shoulder": Vector2(649, 509), "elbow": Vector2(619, 611), "wrist": Vector2(713, 622)},
	"arm_d": {"shoulder": Vector2(644, 508), "elbow": Vector2(546, 551), "wrist": Vector2(582, 636)}}
const FAR_ARM := {
	"front": {"shoulder": Vector2(705, 532), "elbow": Vector2(738, 625), "wrist": Vector2(808, 610)},
	"back": {"shoulder": Vector2(650, 545), "elbow": Vector2(578, 606), "wrist": Vector2(572, 648)}}
const ARM_BONES := Vector2(100, 99)
# Upper arm and forearm through the cycle, forward from straight down. It starts with the fist under the chin.
const BEATS := [0.0, 0.111, 0.222, 0.361, 0.5, 0.611, 0.722, 0.861]
const UPPER := [0.332, 0.258, -0.286, -1.157, -1.10, -0.75, -0.25, 0.20]
const LOWER := [1.82, 1.73, 1.454, 0.40, 0.30, 0.70, 1.30, 1.72]
# The body comes from the painting of the push-off.
const HIP := Vector2(627, 695)
const NECK := Vector2(745, 455)
const SHOULDER := Vector2(17, -188) # From the hip.
const FAR_SHOULDER := [Vector2(23, -152), Vector2(78, -163)] # With the arm behind him and in front.
const ROCK := 0.025
const HEIGHT := -584.0 # Of the hips.
const BOB := 13.0
const PEAK := 0.38 # Of the cycle, as the far foot leaves the ground.
const REACH := 0.99 # Of the full leg.
const SAMPLES := 36 # Of half a cycle. The other half repeats them with the feet swapped.
const SOFT := 6 # Samples over which the hips sink before a far step.
static var _heights := {} # Height of the hips through half a cycle, by heading.

# own is the set of the class, pose its pose. The feet start from where the class has them while he sets off or stops.
static func pose_of(own: Dictionary, pose: Body) -> Body:
	var out := Body.new()
	out.copy(pose)
	out.hips = Vector2(0.0, lerpf(HEIGHT, _height(pose.phase, pose.axis), pose.gait))
	out.lean = ROCK * cos(TAU * 2.0 * (pose.phase - 0.05))
	out.head = -0.6 * out.lean
	for side in 2:
		var t := fposmod(pose.phase + 0.5 * side, 1.0)
		var ball: Vector2 = pose.ankle[side] + ((own.ball[side] - own.ankle[side]) * own.shoe_size[side] * own.scale).rotated(pose.pitch[side] - own.sole[side])
		var step := Vector3(ball.x, ball.y, pose.pitch[side]).lerp(Stride.foot(t, pose.axis), pose.gait)
		out.hip[side] = out.hips
		out.ankle[side] = ankle_of(step)
		out.pitch[side] = step.z
		# An arm swings with the leg of the other side.
		var beat := fposmod(t + 0.5, 1.0)
		out.upper[side] = track(UPPER, beat)
		out.lower[side] = track(LOWER, beat)
		var share := clampf((out.upper[side] + 1.1) / 1.43, 0.0, 1.0)
		var root: Vector2 = SHOULDER if side == 1 else FAR_SHOULDER[0].lerp(FAR_SHOULDER[1], share)
		out.shoulder[side] = out.hips + (root * SCALE).rotated(out.lean)
	out.collar = out.hips + ((NECK - HIP) * SCALE).rotated(out.lean)
	return out

static func ankle_of(step: Vector3) -> Vector2:
	return Vector2(step.x, step.y) - (BALL * SCALE).rotated(step.z)

# Which painting shows a leg, or the boot under it, at a share t of its cycle.
static func leg_at(t: float, part := "from") -> String:
	var found := "fa"
	for id: String in ORDER: if t >= LEGS[id].get(part, LEGS[id].from): found = id
	return found

static func arm_at(upper: float) -> String:
	return "arm_a" if upper > 0.0 else ("arm_c" if upper > -0.7 else "arm_d")

static func far_arm_at(upper: float) -> String:
	return "front" if upper > -0.6 else "back"

# A smooth closed curve through the values at BEATS.
static func track(values: Array, t: float) -> float:
	var n := BEATS.size()
	var i := 0
	while i < n - 1 and t >= BEATS[i + 1]: i += 1
	var width := _gap(i)
	var u: float = (t - BEATS[i]) / width
	var a := _slope(values, i) * width
	var b := _slope(values, i + 1) * width
	return values[i] * (2*u*u*u - 3*u*u + 1) + a * (u*u*u - 2*u*u + u) + values[(i + 1) % n] * (3*u*u - 2*u*u*u) + b * (u*u*u - u*u)

static func _gap(i: int) -> float:
	return fposmod(BEATS[posmod(i + 1, BEATS.size())] - BEATS[posmod(i, BEATS.size())], 1.0)

static func _slope(values: Array, i: int) -> float:
	var n := values.size()
	var a := _gap(i - 1); var b := _gap(i)
	return ((values[posmod(i, n)] - values[posmod(i - 1, n)]) / a * b + (values[posmod(i + 1, n)] - values[posmod(i, n)]) / b * a) / (a + b)

# Up or down the map a foot can land below the reach of the leg. The hips sink for it, the leg never stretches.
# They sink ahead of the step and rise after it, so that he is never pulled down at once.
static func _height(phase: float, axis: Vector2) -> float:
	var key := axis.snapped(Vector2.ONE * 0.02)
	if not _heights.has(key):
		var needed := PackedFloat32Array()
		var full := (BONES.x + BONES.y) * SCALE * REACH
		for i in SAMPLES:
			var at := 0.5 * i / SAMPLES
			var low := HEIGHT - BOB * cos(TAU * 2.0 * (at - PEAK))
			for side in 2:
				var ankle := ankle_of(Stride.foot(fposmod(at + 0.5 * side, 1.0), key))
				low = maxf(low, ankle.y - sqrt(maxf(0.0, full * full - ankle.x * ankle.x)))
			needed.append(low)
		var smooth := PackedFloat32Array()
		for i in SAMPLES:
			var sum := 0.0
			for j in range(-SOFT, SOFT + 1):
				var most := -INF
				for k in range(-SOFT, SOFT + 1): most = maxf(most, needed[posmod(i + j + k, SAMPLES)])
				sum += most
			smooth.append(sum / (SOFT * 2 + 1))
		_heights[key] = smooth
	var beat := fposmod(phase * 2.0, 1.0) * SAMPLES
	var table: PackedFloat32Array = _heights[key]
	return lerpf(table[int(beat) % SAMPLES], table[(int(beat) + 1) % SAMPLES], fposmod(beat, 1.0))
