extends RefCounted
# Every action of the character as poses over time. Names of picture sets are chosen per key.
const Body := preload("res://characters/figure/body.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const Skins := preload("res://characters/yuji/skins.gd")
# Actions in the order of yuji.gd, which owns their length and hit moment.
enum { JAB, CROSS, UPPERCUT, RUSH, DOUBLE, FLASH, POWER }
# The arm that strikes: 0 is the far one, 1 the near one.
const SIDES: Array[int] = [0, 1, 0, 1, 1, 0, 0]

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

const IDLE_CYCLE := 3.0

# All four guards use the same 4.8 seconds of authored poses.
static func idle_time(seconds: float) -> float:
	return fposmod(seconds, IDLE_CYCLE) * (4.8 / IDLE_CYCLE)

# Breathes twice, raises the guard once and settles the weight forward once per cycle.
static func idle(seconds: float) -> Body:
	var t := idle_time(seconds)
	var beat := t * TAU / 2.4
	var breath := 0.5 - 0.5 * cos(beat)
	var late := 0.5 - 0.5 * cos(beat - 0.55)
	var block := smoothstep(0.42, 1.18, t) - smoothstep(1.53, 2.29, t)
	var press := smoothstep(2.50, 3.18, t) - smoothstep(3.68, 4.54, t)
	var pose := painted("guard")
	pose.shift(Vector2(9.0 * press, 7.0 * (1.0 - breath) + 5.0 * press), 0.045 * press - 0.025 * block)
	pose.spine = 1.0 + 0.022 * breath
	pose.collar.y -= 7.0 * breath
	pose.head = 0.035 * press - 0.03 * block + 0.018 * (late - 0.5)
	pose.bounce = 0.7 * sin(beat - 0.8)
	for i in 2: pose.shoulder[i].y -= 6.0 * late
	pose.upper[0] += 0.05 * late + 0.13 * block - 0.05 * press
	pose.lower[0] += 0.05 * late + 0.20 * block - 0.10 * press
	pose.wrist[0] = 0.05 * (late - breath)
	pose.upper[1] += -0.05 * late + 0.10 * block + 0.08 * press
	pose.lower[1] += 0.07 * late + 0.16 * block + 0.05 * press
	pose.wrist[1] = -0.06 * (late - breath)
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

# A key is [time, pose, picture set, easing, swap]. The new set shows once the eased step passes swap.
static func sample(keys: Array, t: float) -> Array:
	var i := 1
	while i < keys.size() - 1 and t > keys[i][0]: i += 1
	var a: Array = keys[i - 1]; var b: Array = keys[i]
	var u := clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	match b[3]:
		"out": u = 1.0 - pow(1.0 - u, 3.0)
		"in": u = u * u
		_: u = smoothstep(0.0, 1.0, u)
	var pose := Body.new()
	pose.copy(a[1])
	pose.mix(b[1], u)
	return [pose, b[2] if b.size() < 5 or u >= b[4] else a[2]]

static func _arm(pose: Body, side: int, upper: float, lower: float, reach := Vector2.ZERO, wrist := 0.0) -> void:
	pose.upper[side] = upper
	pose.lower[side] = lower
	pose.shoulder[side] += reach
	pose.wrist[side] = wrist

# Lead straight with the far arm. force makes the wind-up deeper.
static func jab(rest: Body, d: float, hit: float, force: float, hold: float) -> Array:
	var load_up := painted("guard")
	load_up.shift(Vector2(-10 * force, 26 + 8 * force), -0.06 * force)
	_arm(load_up, 0, -0.10 * force, 2.10, Vector2(-24, 0) * force)
	_arm(load_up, 1, -1.05, 0.15)
	load_up.bounce = 1.0
	var strike := stance("jab", Vector2(118, 26), 395, -295)
	strike.bounce = -1.4
	var follow := then(strike, Vector2(12, 3), 0.02)
	follow.bounce = 1.2
	return [[0.0, rest, "guard", ""], [hit * 0.45, load_up, "guard", "out"], [hit, strike, "jab", "in", 0.30], [hit + 0.05, follow, "jab", "out"],
		[hit + 0.05 + hold, then(strike, Vector2(4, 4)), "jab", ""], [d, idle(0.0), "guard", "", 0.42]]

# Rear straight with the near arm and a lunge.
static func cross(rest: Body, d: float, hit: float, load_at: float, hold: float) -> Array:
	var load_up := painted("guard")
	load_up.shift(Vector2(-24, 20), -0.08)
	_arm(load_up, 0, 0.42, 2.05)
	_arm(load_up, 1, -1.62, 0.30, Vector2(-16, 0))
	load_up.bounce = 1.0
	var strike := stance("cross", Vector2(262, 0), 586, -206)
	_arm(strike, 0, 1.30, 2.95) # The guarding hand stays by the face, so the punch reads.
	strike.bounce = -1.6
	var follow := then(strike, Vector2(14, 4), 0.02)
	follow.bounce = 1.4
	return [[0.0, rest, "guard", ""], [load_at, load_up, "guard", "out"], [hit, strike, "cross", "in", 0.25], [hit + 0.05, follow, "cross", "out"],
		[hit + 0.05 + hold, then(strike, Vector2(4, 3)), "cross", ""], [d, idle(0.0), "guard", "", 0.42]]

# Dips, meets the target on the way up and finishes above the head.
static func uppercut(rest: Body, d: float, hit: float) -> Array:
	var dip := painted("guard")
	dip.shift(Vector2(12, 78), 0.20)
	dip.head = -0.10
	_arm(dip, 0, -0.30, 1.35, Vector2(-26, 6))
	_arm(dip, 1, -1.10, 0.10)
	dip.bounce = -1.4
	var meet := stance("upper", Vector2(170, 22), 390, -212)
	_arm(meet, 0, 1.30, 2.42, Vector2(-6, 14))
	var top := stance("upper", Vector2(186, 0), 390, -208)
	top.bounce = 1.6
	return [[0.0, rest, "guard", ""], [hit * 0.52, dip, "guard", "out"], [hit, meet, "upper", "in", 0.30], [hit + 0.06, top, "upper", "out"],
		[hit + 0.12, then(top, Vector2(3, 3), -0.01), "upper", ""], [d, idle(0.0), "guard", "", 0.45]]

# Gathers inwards, then throws both arms open and trembles with the energy.
static func power(rest: Body, d: float) -> Array:
	var gather := painted("guard")
	gather.shift(Vector2(0, 46), 0.10)
	gather.head = 0.10
	_arm(gather, 0, 0.12, 2.30, Vector2(-14, 4))
	_arm(gather, 1, -0.95, 0.45, Vector2(8, 4))
	gather.bounce = -1.5
	var burst := stance("power", Vector2(0, 0), 318, -345)
	burst.head = -0.10
	burst.bounce = 2.6
	var low := then(burst, Vector2(0, 9))
	low.bounce = 1.4
	var keys := [[0.0, rest, "guard", ""], [d * 0.20, gather, "guard", "out"], [d * 0.34, burst, "power", "out", 0.30]]
	for i in 4: keys.append([d * (0.34 + 0.09 * (i + 1)), low if i % 2 == 0 else burst, "power", ""])
	keys.append([d, idle(0.0), "guard", "", 0.42])
	return keys

# How a hit throws the body back, then how it braces. side is 1 when the blow comes from the front.
static func recoil(force: float, side: float) -> Body:
	var pose := painted("guard")
	pose.shift(Vector2(-26 * side, 14) * force, -0.20 * side * force)
	pose.head = -0.16 * side * force
	pose.bounce = 1.8
	_arm(pose, 0, 0.62, 2.45, Vector2(-12, 0))
	_arm(pose, 1, -0.95, 0.35)
	return pose

static func brace(force: float) -> Body:
	var pose := painted("guard")
	pose.shift(Vector2(-10, 40) * force, 0.10 * force)
	pose.head = 0.08 * force
	pose.bounce = -1.2
	_arm(pose, 0, 0.45, 2.30)
	_arm(pose, 1, -1.10, 0.20)
	return pose

static func keys_for(action: int, rest: Body, d: float, hit: float) -> Array:
	match action:
		JAB: return jab(rest, d, hit, 1.0, 0.0)
		CROSS: return cross(rest, d, hit, hit * 0.45, 0.0)
		UPPERCUT: return uppercut(rest, d, hit)
		RUSH: return cross(rest, d, hit, hit * 0.60, 0.33)
		DOUBLE: return cross(rest, d, hit, hit * 0.60, 0.12)
		FLASH: return jab(rest, d, hit, 1.7, 0.10)
	return power(rest, d)
