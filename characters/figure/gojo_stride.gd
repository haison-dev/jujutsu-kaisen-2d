extends RefCounted
# How the feet of Gojo travel. He covers the ground at the pace of the class, but stays on each foot longer and pushes
# off with a stretched leg, as in his picture. x is forward, y is down, the ground is y = 0.
const PACE := 440.0 / 0.30 # Ground covered by one cycle: STRIDE of run_pose.gd, which loads the pieces and cannot be read here.
const STANCE := 0.40 # Share of the cycle on the ground, side-on and at full depth.
const DEPTH_STANCE := 0.09
const MIDDLE := -30.0 # The planted foot is behind him for longer than ahead.
const TIP := Vector2(40, 12) # From the ball to the tip of the boot, which stays put while the heel comes up.
const FOLD := 0.3
const LIFT := Vector3(1.0, 0.0, 0.4)
const FLOOR := -12.0 # Height of the ball inside a planted boot.
# Swing time, ball x, ball height, pitch (toe down is positive).
const SWING := [[0.167, -525.0, 162.0, 1.36], [0.352, -374.0, 131.0, 1.10], [0.537, 3.0, 82.0, 0.45], [0.768, 430.0, 145.0, -0.25]]

static func contact_of(axis: Vector2) -> float:
	return lerpf(STANCE, DEPTH_STANCE, minf(1.0, absf(_swing_axis(axis).y) / 0.707))

# Ball of the foot and its pitch, a share t of the cycle after it landed.
static func foot(t: float, axis: Vector2) -> Vector3:
	var contact := contact_of(axis)
	return _planted(t, contact, axis) if t <= contact else _swing(t, contact, axis)

# As in run_pose.gd: steep paths keep the silhouette of the diagonal.
static func _swing_axis(axis: Vector2) -> Vector2:
	var most := sqrt(0.5)
	if absf(axis.x) >= most or is_zero_approx(axis.y): return axis
	return Vector2(most, axis.y * most / sqrt(1.0 - axis.x * axis.x))

static func _planted(t: float, contact: float, axis: Vector2) -> Vector3:
	var u := t / contact
	var pitch := 1.0 * pow(maxf(0.0, (u - 0.45) / 0.55), 1.6) - 0.10 * pow(maxf(0.0, 1.0 - u / 0.22), 2.0)
	var ball := _swing_axis(axis) * MIDDLE * contact / STANCE + axis * PACE * (contact * 0.5 - t)
	ball += TIP - TIP.rotated(maxf(pitch, 0.0))
	return Vector3(ball.x, ball.y + FLOOR + minf(pitch, 0.0) * 110.0, pitch)

static func _swing(t: float, contact: float, axis: Vector2) -> Vector3:
	var way := _swing_axis(axis)
	var times: Array[float] = [contact]
	var keys: Array[Vector3] = [_planted(contact, contact, axis)]
	var reach := PACE * contact * 0.5
	for key: Array in SWING:
		times.append(lerpf(contact, 1.0, key[0]))
		# Down the screen from him a foot in the air folds up instead of reaching for the ground.
		var depth: float = way.y * clampf(key[1], -reach, reach)
		if depth > 0.0: depth *= FOLD
		keys.append(Vector3(key[1] * lerpf(1.0, way.x, 0.75), depth + FLOOR - key[2], key[3]))
	times.append(1.0)
	keys.append(_planted(0.0, contact, axis))
	var i := 0
	while i < SWING.size() and t > times[i + 1]: i += 1
	var width := times[i + 1] - times[i]
	var u := (t - times[i]) / width
	var a := _slope(times, keys, i, contact, axis) * width
	var b := _slope(times, keys, i + 1, contact, axis) * width
	return keys[i] * (2*u*u*u - 3*u*u + 1) + a * (u*u*u - 2*u*u + u) + keys[i + 1] * (3*u*u - 2*u*u*u) + b * (u*u*u - u*u)

# Matches the planted foot at both ends so that nothing snaps. It leaves the ground at once, without sinking on.
static func _slope(times: Array[float], keys: Array[Vector3], j: int, contact: float, axis: Vector2) -> Vector3:
	var h := 0.0005
	if j == 0: return (_planted(contact, contact, axis) - _planted(contact - h, contact, axis)) / h * LIFT
	if j == times.size() - 1: return (_planted(h, contact, axis) - _planted(0.0, contact, axis)) / h
	var a := times[j] - times[j - 1]; var b := times[j + 1] - times[j]
	return ((keys[j] - keys[j - 1]) / a * b + (keys[j + 1] - keys[j]) / b * a) / (a + b)
