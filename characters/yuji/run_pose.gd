extends RefCounted
# One run cycle in the pixels of the run picture. x is forward, y is down, the ground is y = 0.
# Every angle is a screen rotation away from the drawn pose, so 0 keeps the picture as painted.
const RUN := preload("res://characters/yuji/skins.gd").RUN
const HIP: Vector2 = RUN.hip[1]
const KNEE: Vector2 = RUN.knee[1]
const ANKLE: Vector2 = RUN.ankle[1]
const BALL: Vector2 = RUN.ball[1]
const SHOULDER: Vector2 = RUN.shoulder[1]
const ELBOW: Vector2 = RUN.elbow[1]
const WRIST: Vector2 = RUN.wrist[1]
const FAR_SHOULDER: Vector2 = RUN.shoulder[0]
const FAR_ELBOW: Vector2 = RUN.elbow[0]
const FAR_WRIST: Vector2 = RUN.wrist[0]
const NECK: Vector2 = RUN.neck
const SOLE: float = RUN.sole[1]
const LEG: float = RUN.leg[1]
const TRUNK: float = RUN.spine
const SHOE: float = RUN.shoe_size[1]
# Share of the cycle each foot stays on the ground, side-on and at full depth.
const STANCE := 0.30
const DEPTH_STANCE := 0.145
const DIAGONAL := 1.0 / sqrt(2.0)
const LAND_X := 185.0
const LEAVE_X := -255.0
const STRIDE := (LAND_X - LEAVE_X) / STANCE
const HEIGHT := -540.0
# Swing time, ankle x, ankle height, foot pitch (toe down is positive).
const SWING := [
	[0.15, -468.0, 330.0, 1.25], [0.33, -372.0, 452.0, 1.45], [0.52, -90.0, 440.0, 0.95],
	[0.70, 215.0, 345.0, 0.18], [0.86, 352.0, 222.0, -0.30]]
const YUJI_ARC := [
	[0.15, -468.0, 330.0, 1.25], [0.32, -450.0, 390.0, 1.34], [0.47, -332.0, 324.0, 1.04],
	[0.59, -87.0, 309.0, 0.57], [0.72, 210.0, 301.0, 0.12], [0.86, 352.0, 222.0, -0.30]]

enum Gait { YUJI, SHARED }
var _gait: Gait
var _steps: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]

var hips := Vector2.ZERO
var torso := 0.0
var head := 0.0
var bounce := 0.0
# Index 0 is the far side, 1 the near side.
var thigh := [0.0, 0.0]
var shin := [0.0, 0.0]
var foot := [0.0, 0.0]
var toe := [0.0, 0.0]
var hip := [Vector2.ZERO, Vector2.ZERO]
var knee := [Vector2.ZERO, Vector2.ZERO]
var ankle := [Vector2.ZERO, Vector2.ZERO]
var shoulder := [Vector2.ZERO, Vector2.ZERO]
var upper := [0.0, 0.0]
var lower := [0.0, 0.0]
var up := [0.0, 0.0]
var low := [0.0, 0.0]
var reach := 0.0
# Travel per unit of ground distance, x forward and y down the screen.
var axis := Vector2.RIGHT
var swing_axis := Vector2.RIGHT
var contact := STANCE

func _init(gait: Gait = Gait.YUJI) -> void:
	_gait = gait

func solve(phase: float, direction := Vector2.RIGHT) -> void:
	axis = direction
	# Keep the diagonal silhouette on steeper paths, including the map's vertical projection.
	swing_axis = axis
	if absf(axis.x) < DIAGONAL and not is_zero_approx(axis.y):
		swing_axis = Vector2(DIAGONAL, axis.y * DIAGONAL / sqrt(1.0 - axis.x * axis.x))
	contact = lerpf(STANCE, DEPTH_STANCE, minf(1.0, absf(swing_axis.y) / 0.707))
	var beat := TAU * 2.0 * (phase - contact * 0.5)
	hips = Vector2(5.0 * sin(beat), HEIGHT + 24.0 * cos(beat - 0.3))
	# Going up or down the map a foot can land below the reach of the leg. Lower the hips, never stretch it.
	var full := (HIP.distance_to(KNEE) + KNEE.distance_to(ANKLE)) * LEG * 0.985
	for side in 2:
		var step := _foot(fposmod(phase + 0.5 * side, 1.0))
		_steps[side] = step
		hips.y = maxf(hips.y, step.y - sqrt(maxf(0.0, full * full - pow(step.x - hips.x, 2.0))))
	bounce = sin(beat - 0.3)
	torso = -0.13 + 0.035 * cos(beat - 0.8)
	head = -0.02 + 0.03 * cos(beat - 1.6)
	reach = 0.0
	for side in 2:
		var t := fposmod(phase + 0.5 * side, 1.0)
		var forward := -cos(TAU * (t - 0.02)) # -1 when this foot is in front.
		hip[side] = hips + Vector2(-16.0 * forward + (8.0 if side == 0 else -8.0), 0)
		var step := _steps[side]
		_leg(side, Vector2(step.x, step.y))
		foot[side] = step.z - SOLE
		toe[side] = _toe(t, step.z)
		_arm(side, t)

# The arm mirrors the leg of its own side. The forearm trails the elbow a little.
func _arm(side: int, t: float) -> void:
	var drive := -cos(TAU * (t - 0.02))
	var trail := -cos(TAU * (t - 0.075))
	var root := SHOULDER if side == 1 else FAR_SHOULDER
	var joint := ELBOW if side == 1 else FAR_ELBOW
	var end := WRIST if side == 1 else FAR_WRIST
	var slide := 26.0 * (drive + 1.0) if side == 1 else 115.0 * (drive - 1.0)
	shoulder[side] = trunk(root) + Vector2(slide, 5.0 * drive)
	# Forward angles from straight down.
	up[side] = -0.50 + 0.88 * drive
	low[side] = up[side] + 1.40 + 0.04 * trail
	upper[side] = down(joint - root) - up[side]
	lower[side] = down(end - joint) - low[side]

func _leg(side: int, goal: Vector2) -> void:
	var a := HIP.distance_to(KNEE) * LEG
	var b := KNEE.distance_to(ANKLE) * LEG
	var gap: Vector2 = goal - hip[side]
	reach = maxf(reach, gap.length() / (a + b))
	var d := minf(gap.length(), a + b - 1.0)
	var bend := acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0))
	knee[side] = hip[side] + gap.normalized().rotated(-bend) * a
	ankle[side] = hip[side] + gap.normalized() * d
	thigh[side] = wrapf((knee[side] - hip[side]).angle() - (KNEE - HIP).angle(), -PI, PI)
	shin[side] = wrapf((ankle[side] - knee[side]).angle() - (ANKLE - KNEE).angle(), -PI, PI)

# Where a point of the drawn jacket goes: shorter along the spine, then leaning.
func trunk(p: Vector2) -> Vector2:
	return hips + squash(p - HIP, NECK - HIP, TRUNK).rotated(torso)

static func squash(v: Vector2, axis: Vector2, k: float) -> Vector2:
	var n := axis.normalized()
	return v + n * v.dot(n) * (k - 1.0)

static func down(v: Vector2) -> float:
	return atan2(v.x, v.y)

# The toes stay flat while the heel peels off, then straighten in the air.
func _toe(t: float, pitch: float) -> float:
	if t <= contact: return maxf(pitch, 0.0)
	return _planted(contact).z * (1.0 - smoothstep(0.0, 0.16, t - contact))

func _foot(t: float) -> Vector3:
	if t <= contact: return _planted(t)
	var s := (t - contact) / (1.0 - contact)
	# Keep the original push-off, then let Yuji's heel trail lower behind the hip.
	if _gait == Gait.SHARED or s <= 0.15: return _swing(s, SWING)
	var step := _swing(s, YUJI_ARC)
	if s >= 0.28: return step
	return _swing(s, SWING).lerp(step, smoothstep(0.15, 0.28, s))

func _swing(s: float, arc: Array) -> Vector3:
	var swing := lerpf(1.0, swing_axis.x, 0.75)
	var ahead := LAND_X * contact / STANCE; var behind := LEAVE_X * contact / STANCE
	var times: Array[float] = [0.0]
	var keys: Array[Vector3] = [_planted(contact)]
	for key: Array in arc:
		times.append(key[0])
		var along: float = key[1] * 0.78
		keys.append(Vector3(along * swing, swing_axis.y * clampf(along, behind, ahead) - 149.0 * SHOE - (key[2] - 149.0) * 0.78, key[3]))
	times.append(1.0)
	keys.append(_planted(0.0))
	var i := 0
	while s > times[i + 1]: i += 1
	var width := times[i + 1] - times[i]
	var u := (s - times[i]) / width
	var a := _slope(times, keys, i) * width
	var b := _slope(times, keys, i + 1) * width
	return keys[i] * (2*u*u*u - 3*u*u + 1) + a * (u*u*u - 2*u*u + u) + keys[i + 1] * (3*u*u - 2*u*u*u) + b * (u*u*u - u*u)

# Matches the planted foot at both ends so that nothing snaps.
func _slope(times: Array[float], keys: Array[Vector3], j: int) -> Vector3:
	var h := 0.0005
	if j == 0: return (_planted(contact) - _planted(contact - h)) / h * (1.0 - contact)
	if j == times.size() - 1: return (_planted(h) - _planted(0.0)) / h * (1.0 - contact)
	var a := times[j] - times[j - 1]
	var b := times[j + 1] - times[j]
	return ((keys[j] - keys[j - 1]) / a * b + (keys[j + 1] - keys[j]) / b * a) / (a + b)

func planted(phase: float, side: int) -> bool:
	return fposmod(phase + 0.5 * side, 1.0) <= contact

# The ball of the foot travels back at exactly the ground speed.
func _planted(t: float) -> Vector3:
	var u := t / contact
	var pitch := 0.92 * pow(maxf(0.0, (u - 0.42) / 0.58), 1.8) - 0.16 * pow(maxf(0.0, 1.0 - u / 0.22), 2.0)
	var flat := (ANKLE - BALL).rotated(-SOLE) * SHOE
	# Lands on the heel edge: lift the ball while the toe is still up.
	# Match the diagonal at mid-stance, then follow the actual ground velocity during contact.
	var middle := (LAND_X + LEAVE_X) * 0.5 * contact / STANCE
	var ball := swing_axis * middle + axis * STRIDE * (contact * 0.5 - t) - flat
	ball.y += -149.0 * SHOE + minf(pitch, 0.0) * 150.0
	return Vector3(ball.x + flat.rotated(pitch).x, ball.y + flat.rotated(pitch).y, pitch)
