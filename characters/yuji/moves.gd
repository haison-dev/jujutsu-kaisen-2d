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
const STANDING_LOOKS := ["stand", "flurry", "smash", "black_chain"]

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
	if a[2] == "stand" and b[2] not in STANDING_LOOKS:
		align_collar(pose, b[2], u, look == "stand")
	elif b[2] == "stand" and a[2] not in STANDING_LOOKS:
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

# The two drawings have different ankle positions above the planted sole.
static func _kick_hit(ready: Body) -> Body:
	var stand := Stand.of("yuji")
	var kick := Skins.of("kick")
	var strike := painted("kick")
	var reach := Vector2.ZERO
	for side in 2:
		var knee: Vector2 = kick.knee[side]
		reach[side] = (knee.distance_to(kick.hip[side]) + knee.distance_to(kick.ankle[side])) * kick.scale * kick.leg[side]
	var plant: Vector2 = ready.ankle[0] + (stand.ball[0] - stand.ankle[0]) * stand.shoe_size[0] * stand.scale
	var ankle: Vector2 = plant - (kick.ball[0] - kick.ankle[0]) * kick.shoe_size[0] * kick.scale
	# Sink just enough to keep a slight bend in the supporting knee.
	var gap := strike.ankle[0] - strike.hip[0]
	var span := reach.x * 0.985
	var drop := maxf(0.0, gap.y - sqrt(maxf(0.0, span * span - gap.x * gap.x)))
	strike.shift(ankle - strike.ankle[0] + Vector2.DOWN * drop)
	strike.ankle[0] = ankle
	strike.ankle[1] = strike.hip[1] + Vector2.RIGHT.rotated(-0.321) * (reach.y - 2.25)
	strike.head = -0.06
	strike.wrist[1] = -0.08
	# The guarding forearm points past vertical. Turn up to the chin on the short arc.
	strike.lower[0] = strike.upper[0] + wrapf(strike.lower[0] - strike.upper[0], -PI, PI)
	return strike

# Match the jacket and support foot on both sides of the instant the painting changes.
static func _kick_turn(standing: Body, strike: Body) -> Body:
	var turn := then(standing, Vector2.ZERO)
	var d := Skins.of("kick")
	turn.lean = 0.085
	turn.collar = Pieces.trunk(d, turn, d.collar)
	turn.hood = strike.hood + (turn.lean - strike.lean) * 0.7
	for side in 2:
		turn.shoulder[side] = Pieces.trunk(d, turn, d.shoulder[side])
		turn.hip[side] = turn.hips + (d.hip[side] - d.origin) * d.scale
	turn.ankle[0] = strike.ankle[0]
	turn.pitch[0] = strike.pitch[0]
	turn.ankle[1] += Vector2(-18, -25)
	turn.pitch[1] += 0.36
	return turn

static func _sweep(rest: Body, d: float, hit: float) -> Array:
	var ready := Stand.pose("yuji", 0.0)
	var strike := _kick_hit(ready)
	var draw := then(ready, Vector2(42, 36), 0.075)
	draw.ankle[1] += Vector2(50, -42)
	draw.pitch[1] = 0.17
	_arm(draw, 0, 0.46, 2.55, Vector2(-9, -10), -0.07)
	_arm(draw, 1, -0.86, 0.86, Vector2(4, -2))
	var knee := then(strike, Vector2(18, 8), 0.16)
	knee.ankle[1] = knee.hip[1] + Vector2(170, 180)
	knee.pitch[1] = 0.55
	knee.head -= 0.02
	knee.hood -= 0.09
	knee.wrist[1] -= 0.07
	knee.upper[1] += 0.18
	knee.lower[1] += 0.26
	var follow := then(strike, Vector2(8, 6), 0.02)
	follow.ankle[1] = follow.hip[1] + (strike.ankle[1] - strike.hip[1]).rotated(0.02)
	follow.pitch[1] += 0.02
	follow.bounce = 1.2
	follow.upper[1] -= 0.06
	var tuck := then(knee, Vector2(-9, 12), 0.04)
	tuck.ankle[1] = tuck.hip[1] + Vector2(182, 168)
	tuck.pitch[1] = 0.33
	tuck.lower[1] += 0.14
	var lower := then(ready, Vector2(42, 30), 0.07)
	lower.ankle[1] = lower.hip[1] + Vector2(40, 355)
	lower.pitch[1] = 0.25
	lower.bounce = -0.68
	_arm(lower, 0, 0.46, 2.44)
	_arm(lower, 1, -0.87, 0.75)
	return [[0.0, rest, "stand", ""], [0.084, draw, "stand", ""],
		[0.084, _kick_turn(draw, strike), "kick", ""],
		[0.16, knee, "kick", ""], [hit, strike, "kick", "in"],
		[0.29, follow, "kick", "out"], [0.385, tuck, "kick", ""],
		[0.47, _kick_turn(lower, strike), "kick", ""],
		[0.47, lower, "stand", ""], [d, ready, "stand", ""]]

# Turn from the high guard through the shoulder, then bend both knees until
# the knuckles touch the floor. The ankle targets never leave the ground.
static func _smash(rest: Body, d: float, hit: float) -> Array:
	var stand := Stand.pose("yuji", 0.0)
	var draw := then(stand, Vector2(-40, 56), 0.13)
	_arm(draw, 0, 0.54, 2.10)
	_arm(draw, 1, -0.68, 1.37)
	var raised := then(stand, Vector2(-44, 11), -0.22)
	_arm(raised, 0, 2.12, 3.24, Vector2(35, -8), 0.11)
	_arm(raised, 1, 0.36, 2.16)
	raised.head = 0.12
	var swing := then(stand, Vector2(24, 87), 0.33)
	_arm(swing, 0, 1.53, 1.79, Vector2(32, 5))
	_arm(swing, 1, -0.95, 0.55)
	swing.head = 0.29
	var plant := then(stand, Vector2(68, 0), 1.15)
	_arm(plant, 0, 0.30, 0.44, Vector2(27, 18), -0.06)
	_arm(plant, 1, -1.94, -1.11, Vector2(-33, 6), 0.13)
	var fist := Pieces.fist_at(Stand.of("yuji"), plant, 0)
	plant.shift(Vector2(0, -51 - fist.y))
	plant.head = 0.66
	plant.bounce = -1.25
	var lift := then(plant, Vector2(-12, -45), -0.07)
	lift.head -= 0.09
	lift.lower[0] += 0.13
	lift.upper[1] += 0.14
	lift.bounce = 0.94
	var settle := then(stand, Vector2(19, 88), 0.29)
	_arm(settle, 0, 0.43, 1.42)
	_arm(settle, 1, -0.47, 0.47)
	return [[0.0, rest, "stand", ""], [0.10, draw, "smash", "", 0.50],
		[0.24, raised, "smash", ""], [0.30, swing, "smash", "in"],
		[hit, plant, "smash", ""], [hit + 0.043, plant, "smash", ""],
		[0.48, lift, "smash", "out"], [0.67, settle, "smash", ""],
		[d, stand, "stand", "", 0.74]]

# Each beat is a separate shoulder drive. Return through the opposite chamber
# so the off hand is already coming forward while the previous fist recoils.
const FLURRY_BEATS := [Vector2(0.07, 0.12), Vector2(0.21, 0.26), Vector2(0.35, 0.40), Vector2(0.49, 0.54), Vector2(0.68, 0.76)]
const FLASH_BEATS := [Vector2(0.19, 0.26), Vector2(0.52, 0.60), Vector2(0.86, 0.94), Vector2(1.22, 1.32)]

static func strike_index(action: int, elapsed: float) -> int:
	var beats := FLASH_BEATS if action == FLASH_CHAIN else FLURRY_BEATS
	var follow := 0.102 if action == FLASH_CHAIN else 0.04
	for i in beats.size() - 1:
		if elapsed < beats[i].y + follow: return i
	return beats.size() - 1

# Both feet stay in the standing painting. The shoulder on the near side rolls
# across the chest as the far elbow withdraws. The second pair aims lower.
static func _flurry(rest: Body, duration: float) -> Array:
	var stand := Stand.pose("yuji", 0.0)
	var keys := [[0.0, rest, "stand", ""]]
	for i in FLURRY_BEATS.size():
		var timing: Vector2 = FLURRY_BEATS[i]
		var side := i % 2
		var final := i == FLURRY_BEATS.size() - 1
		var lower := i == 2 or i == 3
		var turn := then(stand, Vector2(-22 if final else 16, 89 if final else 49), -0.07 if final else 0.10)
		turn.bounce = 0.8
		turn.head = 0.05
		_arm(turn, 0, 0.16 if side == 0 else 0.47, 2.45, Vector2(-42, 14) if side == 0 else Vector2.ZERO)
		_arm(turn, 1, 0.42 if side == 0 else -0.53, 2.33 if side == 0 else 1.83)
		var drive := Vector2(106 if final else 86, 81 if lower else 49)
		var strike := then(stand, drive, 0.34 if side == 0 else 0.46)
		strike.bounce = -1.23
		strike.head = -0.086 if final else -0.03
		var line := 1.48 if lower else 1.67
		if side == 0:
			_arm(strike, 0, line - 0.06, line + 0.04, Vector2(19, -17), 0.04)
			_arm(strike, 1, -0.21, 2.11, Vector2(0, -17), -0.14)
			if final:
				_arm(turn, 0, -0.38, 1.85)
				_arm(strike, 0, 1.32, 2.08, Vector2(6, 8), -0.13)
				strike.head -= 0.04
		else:
			_arm(strike, 0, 0.05, 2.64, Vector2(-30, 11), -0.12)
			_arm(strike, 1, line - 0.10, line + 0.08, Vector2(166, 20), 0.06)
		var follow := then(strike, Vector2(9, 2), 0.014)
		follow.wrist[side] -= 0.08
		if final:
			follow.lower[side] += 0.16
			follow.upper[side] += 0.08
		follow.bounce = 1.0
		keys.append([timing.x, turn, "flurry", "", 0.4])
		keys.append([timing.y, strike, "flurry", "in"])
		keys.append([timing.y + (0.055 if final else 0.032), follow, "flurry", "out"])
	var cover := then(stand, Vector2(19, 45), 0.085)
	_arm(cover, 0, 0.64, 2.42)
	_arm(cover, 1, 0.32, 2.23)
	keys.append([0.90, cover, "flurry", ""])
	keys.append([duration, stand, "stand", "", 0.79])
	return keys

# Four deliberate weight transfers: low body blow, overhand, rising hook and full cross.
static func _chain(rest: Body, duration: float) -> Array:
	var stand := Stand.pose("yuji", 0.0)
	var keys := [[0.0, rest, "stand", ""]]
	for i in FLASH_BEATS.size():
		var timing: Vector2 = FLASH_BEATS[i]
		var side := i % 2
		var load: Vector2 = [Vector2(-33, 93), Vector2(5, 41), Vector2(-22, 154), Vector2(-65, 76)][i]
		var thrust: Vector2 = [Vector2(93, 120), Vector2(110, 93), Vector2(97, 31), Vector2(143, 84)][i]
		var wind := then(stand, load, [0.13, -0.09, 0.39, -0.19][i])
		var hit := then(stand, thrust, [0.40, 0.48, 0.22, 0.57][i])
		wind.head = 0.03 if i != 2 else 0.17
		wind.bounce = 1.2
		hit.head = -0.09 if i == 2 else 0.045
		hit.bounce = -1.75
		if side == 0:
			_arm(wind, 0, -0.52, 1.67, Vector2(-42, 16))
			_arm(wind, 1, 0.72, 2.31, Vector2(64, -6))
			_arm(hit, 0, 1.42 if i == 0 else 1.36, 1.51 if i == 0 else 2.21, Vector2(25, 9), -0.10)
			_arm(hit, 1, -0.92, 1.32, Vector2(0, 10))
		else:
			_arm(wind, 0, 0.81, 2.26)
			_arm(wind, 1, -1.10 if i == 1 else -1.42, 1.08, Vector2(0, 12))
			_arm(hit, 0, -0.26, 2.24, Vector2(-63, 16))
			_arm(hit, 1, 1.52, 1.24 if i == 1 else 1.58, Vector2(178, 36), 0.05)
		var through := then(hit, Vector2(11, 3), 0.018)
		through.lower[side] += 0.13 if i == 2 else -0.044
		through.wrist[side] += 0.06
		through.bounce = 1.03
		keys.append([timing.x, wind, "black_chain", "", 0.34])
		keys.append([timing.y, hit, "black_chain", "in"])
		keys.append([timing.y + (0.116 if i == 3 else 0.061), through, "black_chain", "out"])
	var tuck := then(stand, Vector2(42, 111), 0.28)
	_arm(tuck, 0, 0.46, 1.81)
	_arm(tuck, 1, 0.41, 1.27)
	keys.append([1.57, tuck, "black_chain", ""])
	keys.append([duration, stand, "stand", "", 0.80])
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
		FLURRY: return _flurry(rest, d)
		SMASH: return _smash(rest, d, hit)
		FLASH_CHAIN: return _chain(rest, d)
	return power(rest, d)
