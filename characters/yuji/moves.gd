extends RefCounted
# Every action of the character as poses over time. Names of picture sets are chosen per key.
const Body := preload("res://characters/figure/body.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const Skins := preload("res://characters/yuji/skins.gd")
const Stand := preload("res://characters/figure/stand.gd")
# Actions in the order of yuji.gd, which owns their length and hit moment.
enum { JAB, CROSS, UPPERCUT, RUSH, DOUBLE, FLASH, POWER, SWEEP, FLURRY, SMASH, FLASH_CHAIN }
# The arm that strikes: 0 is the far one, 1 the near one.
const SIDES: Array[int] = [0, 1, 0, 1, 1, 0, 0, 1, 0, 0, 0]

# The pose exactly as painted.
static func painted(id: String) -> Body:
	var data := Skins.of(id)
	var pose := Body.new()
	var o: Vector2 = data.origin
	var s: float = data.scale
	pose.hips = Vector2(0, (o.y - data.ground) * s)
	pose.lean = data.lean
	pose.collar = Pieces.trunk(data, pose, data.collar)
	pose.hood = data.hood
	for i in 2:
		pose.shoulder[i] = Pieces.trunk(data, pose, data.shoulder[i])
		pose.upper[i] = Pieces.down(data.elbow[i] - data.shoulder[i])
		pose.lower[i] = Pieces.down(data.wrist[i] - data.elbow[i])
		pose.hip[i] = pose.hips + (data.hip[i] - o) * s
		pose.ankle[i] = Vector2(data.ankle[i].x - o.x, data.ankle[i].y - data.ground) * s
		pose.pitch[i] = data.sole[i]
		pose.toe[i] = data.toe[i]
	return pose

# A painted pose moved to where the fight needs it. The feet get their own places on the ground.
static func stance(id: String, offset: Vector2, far_foot: float, near_foot: float) -> Body:
	var pose := painted(id)
	pose.shift(offset)
	pose.ankle[0].x = far_foot
	pose.ankle[1].x = near_foot
	return pose

static func then(from: Body, offset: Vector2, bend := 0.0) -> Body:
	var pose := Body.new()
	pose.copy(from)
	pose.shift(offset, bend)
	return pose

const IDLE_CYCLE := 1.5
const BOB := 14.0

# How far a guard has sunk after this many seconds, from 0 to 1. It bobs twice per cycle.
static func sink(seconds: float) -> float:
	return 0.5 + 0.5 * cos(seconds * TAU * 2.0 / IDLE_CYCLE)

# The intermediate guard used between a strike and the full standing pose.
static func idle(seconds: float) -> Body:
	var pose := painted("guard")
	pose.shift(Vector2(0.0, BOB * sink(seconds)))
	return pose

static func run(phase: float, stride: RefCounted, axis := Vector2.RIGHT) -> Body:
	stride.solve(phase, axis)
	var pose := Body.new()
	pose.hips = stride.hips
	pose.lean = stride.torso + Skins.of("run").lean
	pose.collar = Pieces.trunk(Skins.of("run"), pose, Skins.RUN.collar)
	pose.hood = stride.torso + 0.19
	pose.head = stride.head
	pose.bounce = stride.bounce
	for i in 2:
		pose.shoulder[i] = stride.shoulder[i]
		pose.upper[i] = stride.up[i]
		pose.lower[i] = stride.low[i]
		pose.hip[i] = stride.hip[i]
		pose.ankle[i] = stride.ankle[i]
		pose.pitch[i] = stride.foot[i] + Skins.RUN.sole[i]
		pose.toe[i] = stride.toe[i]
	return pose

# The idle painting includes the hood in its jacket. The combat head rotates
# around the chin, offset from the separate hood. Transfer that offset gradually.
static func align_collar(pose: Body, other: String, weight: float, standing: bool) -> void:
	var offset := Pieces.head_at(Skins.of(other), pose) - pose.collar
	pose.collar += offset * (weight if standing else weight - 1.0)

# A key is [time, pose, picture set, easing, swap]. The new set shows once the eased step passes swap.
static func sample(keys: Array, t: float) -> Array:
	var i := 1
	while i < keys.size() - 1 and t > keys[i][0]: i += 1
	var a: Array = keys[i - 1]; var b: Array = keys[i]
	var u := clampf((t - a[0]) / maxf(0.0001, b[0] - a[0]), 0.0, 1.0)
	match b[3]:
		"out": u = 1.0 - pow(1.0 - u, 3.0)
		"in": u = u * u
		_: u = smoothstep(0.0, 1.0, u)
	var pose := Body.new()
	pose.copy(a[1])
	pose.mix(b[1], u)
	# A change of stance is a step. Leave the planted ankle in place.
	for side in 2:
		var travel := absf(b[1].ankle[side].x - a[1].ankle[side].x)
		if travel > 24.0:
			pose.ankle[side].y -= 46.0 * smoothstep(24.0, 200.0, travel) * sin(PI * u)
	var look: String = b[2] if b.size() < 5 or u >= b[4] else a[2]
	if a[2] == "stand" and b[2] != "stand":
		align_collar(pose, b[2], u, look == "stand")
	elif b[2] == "stand" and a[2] != "stand":
		align_collar(pose, a[2], 1.0 - u, look == "stand")
	return [pose, look]

static func _arm(pose: Body, side: int, upper: float, lower: float, reach := Vector2.ZERO, wrist := 0.0) -> void:
	pose.upper[side] = upper
	pose.lower[side] = lower
	pose.shoulder[side] += reach
	pose.wrist[side] = wrist

# Turn the shoulders against the punching arm before the hips drive through.
static func _chamber(side: int, force: float) -> Body:
	var pose := painted("guard")
	var direction := 1.0 if side == 0 else -1.0
	pose.shift(Vector2(-20, 30) * force, -0.065 * force)
	pose.head = 0.055 * force
	pose.hood -= 0.11 * force
	pose.bounce = 1.1 * force
	pose.ankle[0].x -= 54
	pose.ankle[1].x += 42
	pose.shoulder[side] += Vector2(-28, 16) * force
	pose.shoulder[1 - side] += Vector2(18, -8) * force
	pose.collar.x += 14.0 * direction
	_arm(pose, 0, -0.21 * force if side == 0 else 0.52, 2.12)
	_arm(pose, 1, -1.02 if side == 0 else -1.48, 0.30 if side == 0 else 0.52)
	return pose

static func _straight(side: int) -> Body:
	if side == 0:
		return stance("jab", Vector2(118, 26), 395, -295)
	var pose := stance("cross", Vector2(262, 0), 586, -206)
	_arm(pose, 0, 1.30, 2.95)
	return pose

# Carry the striking shoulder beyond contact, then take up the weight over the front foot.
static func _follow(strike: Body, side: int, force: float) -> Body:
	var pose := then(strike, Vector2(10, 6) * force, 0.025 * force)
	pose.bounce = 1.2
	pose.head -= 0.05
	pose.shoulder[side] += Vector2(8, -4) * force
	pose.lower[side] -= 0.055 * force
	pose.wrist[side] += 0.075 * force
	return pose

static func jab(rest: Body, d: float, hit: float, force: float, hold: float) -> Array:
	var load_up := _chamber(0, force)
	var strike := _straight(0)
	if force > 1.0:
		strike.head = -0.095
		strike.hood -= 0.15
		strike.wrist[1] = 0.17
	strike.bounce = -1.4
	var release := then(strike, Vector2(-14, 5), -0.035)
	release.lower[0] += 0.27
	release.upper[0] -= 0.32
	return [[0.0, rest, "guard", ""], [hit * 0.48, load_up, "guard", ""],
		[hit, strike, "jab", "in", 0.38], [hit + 0.036, _follow(strike, 0, force), "jab", "out"],
		[hit + 0.072 + hold, release, "jab", ""], [d, idle(0.0), "guard", "", 0.42]]

# Rear straight with the near arm and a lunge.
static func cross(rest: Body, d: float, hit: float, action: int) -> Array:
	var load_at := 0.08 if action == RUSH else hit * (0.45 if action == CROSS else 0.60)
	var force := 1.0 if action == CROSS else 1.4
	var load_up := _chamber(1, force)
	var strike := _straight(1)
	if action == RUSH:
		load_up.shift(Vector2(22, 40), 0.18)
		load_up.head -= 0.13
		strike.head = -0.11
		strike.hood -= 0.18
		strike.wrist[0] = -0.09
	elif action == DOUBLE:
		strike.head = 0.055
		strike.wrist[1] = 0.12
	strike.bounce = -1.6
	var release_at := hit + (0.408 if action == RUSH else 0.078)
	var release := then(strike, Vector2(-8, 3), -0.025)
	if action == DOUBLE:
		# Hold the contact pose until the delayed energy lands.
		release_at = hit + 0.17
		release = then(strike, Vector2(4, 3))
	else:
		release.shoulder[1].x -= 12
		release.lower[1] += 0.09
	return [[0.0, rest, "guard", ""], [load_at, load_up, "guard", ""],
		[hit, strike, "cross", "in", 0.36], [hit + 0.045, _follow(strike, 1, force), "cross", "out"],
		[release_at, release, "cross", ""], [d, idle(0.0), "guard", "", 0.42]]

# Dips, meets the target on the way up and finishes above the head.
static func uppercut(rest: Body, d: float, hit: float) -> Array:
	var dip := painted("guard")
	dip.shift(Vector2(-10, 98), 0.25)
	dip.ankle[0].x -= 28
	dip.ankle[1].x += 64
	dip.head = -0.10
	_arm(dip, 0, -0.42, 1.26, Vector2(-32, 16))
	_arm(dip, 1, -1.10, 0.10)
	dip.bounce = -1.4
	var meet := stance("upper", Vector2(170, 22), 390, -212)
	_arm(meet, 0, 1.30, 2.42, Vector2(-6, 14))
	var top := stance("upper", Vector2(186, 0), 390, -208)
	top.head = -0.115
	top.hood -= 0.08
	top.bounce = 1.6
	var catch := then(top, Vector2(-18, 26), -0.05)
	catch.upper[0] -= 0.48
	catch.lower[0] -= 0.08
	return [[0.0, rest, "guard", ""], [hit * 0.52, dip, "guard", ""],
		[hit, meet, "upper", "in", 0.32], [hit + 0.064, top, "upper", "out"],
		[hit + 0.126, catch, "upper", ""], [d, idle(0.0), "guard", "", 0.45]]

# Gathers inwards, then throws both arms open and trembles with the energy.
static func power(rest: Body, d: float) -> Array:
	var gather := painted("guard")
	gather.shift(Vector2(0, 61), 0.16)
	gather.head = 0.15
	_arm(gather, 0, -0.16, 2.48, Vector2(-16, 12))
	_arm(gather, 1, -0.70, 1.27, Vector2(12, 8))
	gather.bounce = -1.5
	var burst := stance("power", Vector2(0, 0), 318, -345)
	burst.head = -0.10
	burst.bounce = 2.6
	var low := then(burst, Vector2(0, 15), 0.035)
	low.head += 0.05
	low.upper[0] -= 0.10
	low.upper[1] += 0.11
	low.bounce = 1.4
	var first := then(burst, Vector2(0, 9))
	first.bounce = 1.4
	var keys := [[0.0, rest, "guard", ""], [d * 0.24, gather, "guard", ""],
		[d * 0.34, burst, "power", "out", 0.36], [d * 0.43, first, "power", ""]]
	for i in 3: keys.append([d * (0.52 + 0.09 * i), burst if i % 2 == 0 else low, "power", ""])
	keys.append([d, idle(0.0), "guard", "", 0.42])
	return keys

# Pivot over the planted foot and lead with the heel. Keep the hip-to-ankle
# span just below the standing rig's 472 px limit through contact.
static func _sweep(rest: Body, d: float, hit: float) -> Array:
	var ready := Stand.pose("yuji", 0.0)
	var wind := then(ready, Vector2(-63, 60), 0.16)
	_arm(wind, 0, 0.64, 2.20, Vector2(6, -7), -0.28)
	_arm(wind, 1, 0.08, 2.10, Vector2(-5, 0), -0.05)
	var knee := then(ready, Vector2(-36, 6), -0.18)
	# Tuck the far thigh under the jacket as the pelvis turns side-on.
	knee.hip[0] += Vector2(-54, -56)
	knee.ankle[0] = knee.hip[0] + Vector2(198, -57)
	knee.pitch[0] = -0.38
	_arm(knee, 0, 1.70, 1.90, Vector2(30, -44), -0.31)
	_arm(knee, 1, 0.37, 2.47, Vector2(14, -13), -0.09)
	var strike := then(ready, Vector2(57, 12), -0.42)
	strike.hip[0] += Vector2(-74, -71)
	strike.ankle[0] = strike.hip[0] + Vector2(405, -241)
	strike.pitch[0] = -1.67
	strike.head = -0.045
	# Keep the lead elbow clear of the thigh and align the fist with the forearm.
	_arm(strike, 0, 1.62, 2.37, Vector2(-61, -43), -0.33)
	_arm(strike, 1, -1.02, 1.34, Vector2(25, 11), 0.03)
	var follow := then(strike, Vector2(16, 4), -0.02)
	follow.ankle[0] = follow.hip[0] + Vector2(412, -229)
	follow.pitch[0] = -1.65
	_arm(follow, 0, 1.60, 2.45, Vector2(-4, 0), -0.33)
	_arm(follow, 1, -1.12, 1.28, Vector2(6, 3), 0.06)
	var fold := then(knee, Vector2(39, 6), -0.045)
	fold.ankle[0] = fold.hip[0] + Vector2(218, 28)
	fold.pitch[0] = -0.43
	_arm(fold, 0, 1.65, 2.20, Vector2(-42, -4), -0.31)
	_arm(fold, 1, -0.04, 2.15, Vector2(-18, 23), -0.05)
	var settle := then(ready, Vector2(-28, 30), 0.07)
	_arm(settle, 0, 0.53, 1.99, Vector2(6, 0), -0.21)
	_arm(settle, 1, -0.16, 1.55, Vector2(-8, 2), -0.05)
	return [[0.0, rest, "stand", ""], [0.08, wind, "stand", ""], [0.16, knee, "stand", ""],
		[hit, strike, "stand", ""], [0.28, follow, "stand", ""], [0.37, fold, "stand", ""],
		[0.51, settle, "stand", ""], [d, ready, "stand", ""]]

static func _smash(rest: Body, d: float, hit: float) -> Array:
	var chamber := _chamber(1, 1.0)
	chamber.shift(Vector2(-18, -32), -0.15)
	_arm(chamber, 1, -2.06, -2.95)
	var plant := stance("power", Vector2(86, 163), 252, -277)
	plant.shift(Vector2.ZERO, 0.92)
	plant.head = 0.57
	plant.hood = 0.65
	_arm(plant, 0, 0.52, 0.28, Vector2(39, 22))
	_arm(plant, 1, -0.92, -0.25)
	plant.bounce = -1.6
	var recoil_pose := then(plant, Vector2(-18, -33), -0.08)
	recoil_pose.head -= 0.07
	recoil_pose.lower[0] += 0.21
	recoil_pose.bounce = 1.25
	return [[0.0, rest, "guard", ""], [0.24, chamber, "guard", ""],
		[hit, plant, "power", "in", 0.46], [lerpf(hit, d, 0.28), recoil_pose, "power", "out"],
		[d, idle(0.0), "guard", "", 0.43]]

# Each beat is a separate shoulder drive. Return through the opposite chamber
# so the off hand is already coming forward while the previous fist recoils.
const FLURRY_BEATS := [Vector2(0.07, 0.12), Vector2(0.21, 0.26), Vector2(0.35, 0.40), Vector2(0.49, 0.54), Vector2(0.68, 0.76)]
const FLASH_BEATS := [Vector2(0.19, 0.26), Vector2(0.52, 0.60), Vector2(0.86, 0.94), Vector2(1.22, 1.32)]

static func _chain(rest: Body, d: float, heavy: bool) -> Array:
	var beats := FLASH_BEATS if heavy else FLURRY_BEATS
	var force := 1.42 if heavy else 0.88
	var keys := [[0.0, rest, "guard", ""]]
	for beat in beats.size():
		var side := beat % 2
		var timing: Vector2 = beats[beat]
		var chamber := _chamber(side, force)
		if beat > 0:
			chamber.shift(Vector2(58 if beat == beats.size() - 1 else 88, 4), 0.05)
			chamber.ankle[0].x = 414
			chamber.ankle[1].x = -250
		keys.append([timing.x, chamber, "guard", "", 0.40])
		var look := "jab" if side == 0 else "cross"
		var strike := _straight(side)
		strike.head = -0.04 if side == 0 else 0.03
		strike.bounce = -force
		keys.append([float(timing.y), strike, look, "in", 0.36])
		keys.append([timing.y + (0.064 if heavy else 0.028), _follow(strike, side, force), look, "out"])
	keys.append([d, idle(0.0), "guard", "", 0.42])
	return keys

# How a hit throws the body back, then how it braces. side is 1 when the blow comes from the front.
static func recoil(from: Body, force: float, side: float) -> Body:
	var pose := then(from, Vector2(-26 * side, 18) * force, -0.20 * side * force)
	pose.head = -0.16 * side * force
	pose.bounce = 1.8
	_arm(pose, 0, 0.62, 2.45, Vector2(-12, 0))
	_arm(pose, 1, -0.95, 0.35)
	return pose

static func brace(from: Body, force: float) -> Body:
	var pose := then(from, Vector2(-10, 40) * force, 0.10 * force)
	pose.head = 0.08 * force
	pose.bounce = -1.2
	_arm(pose, 0, 0.45, 2.30)
	_arm(pose, 1, -1.10, 0.20)
	return pose

static func keys_for(action: int, rest: Body, d: float, hit: float) -> Array:
	match action:
		JAB: return jab(rest, d, hit, 1.0, 0.0)
		CROSS, RUSH, DOUBLE: return cross(rest, d, hit, action)
		UPPERCUT: return uppercut(rest, d, hit)
		FLASH: return jab(rest, d, hit, 1.7, 0.10)
		SWEEP: return _sweep(rest, d, hit)
		FLURRY: return _chain(rest, d, false)
		SMASH: return _smash(rest, d, hit)
		FLASH_CHAIN: return _chain(rest, d, true)
	return power(rest, d)
