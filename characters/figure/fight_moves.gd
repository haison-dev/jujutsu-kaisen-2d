extends RefCounted
# Fighting motion shared by Megumi, Nobara and Panda, built the way Yuji's moves are: a picture set gives the painted pose,
# a key moves it to where the blow needs it. Each character extends this with its picture sets and its keys.
const Body := preload("res://characters/figure/body.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const Master := preload("res://characters/yuji/skins.gd")
const RunSkins := preload("res://characters/figure/runner_skins.gd")
const RunMoves := preload("res://characters/yuji/moves.gd")
const Stride := preload("res://characters/yuji/run_pose.gd")
# A foot that travels further than this between two keys is lifted, so it steps and never slides.
const STEP := 24.0
const STEP_HEIGHT := 46.0

var who := ""
# Name, length and moment of the blow of every action, in the order of the class that fights.
var actions: Array[Dictionary] = []
# Joints of the picture sets by name. "run" comes from the approved run.
var rows := {}
# Seconds of one idle cycle, depth of a breath, how far the guard rises and how far the weight goes forward.
var calm := {"cycle": 4.8, "breath": 7.0, "guard": 1.0, "press": 9.0}
var _sets := {}
var _stride := Stride.new()

func of(id: String) -> Dictionary:
	if not _sets.has(id): _sets[id] = RunSkins.of(who) if id == "run" else _full(id)
	return _sets[id]

func _full(id: String) -> Dictionary:
	var d: Dictionary = Master.COMMON.duplicate(true)
	d.merge(rows[id], true)
	d.id = id
	if not d.has("hood_at") or rows[id].has("collar"): d.hood_at = d.collar
	if not d.has("cuff"): d.cuff = d.wrist
	if not d.has("art"):
		d.art = {"torso": id + "_torso", "arm": [id + "_far_arm", id + "_arm"], "leg": [id + "_far_leg", id + "_leg"],
			"shoe": [id + "_far_shoe", id + "_shoe"], "hood": id + "_hood", "head": id + "_head"}
		if d.has("skirt"): d.art.skirt = id + "_skirt"
	_match(d, rows[id])
	return d

# Brings trunk and limbs to the lengths of the run, the approved picture, unless the row says otherwise.
func _match(d: Dictionary, row: Dictionary) -> void:
	var master := of("run")
	if not row.has("spine"): d.spine = _trunk(master) * master.spine * master.scale / (_trunk(d) * d.scale)
	for key: Array in [["arm", "shoulder", "elbow", "wrist"], ["leg", "hip", "knee", "ankle"]]:
		if row.has(key[0]): continue
		d[key[0]] = [1.0, 1.0]
		for i in 2: d[key[0]][i] = _bone(master, key, i) * master[key[0]][i] * master.scale / (_bone(d, key, i) * d.scale)

static func _bone(d: Dictionary, key: Array, side: int) -> float:
	return d[key[1]][side].distance_to(d[key[2]][side]) + d[key[2]][side].distance_to(d[key[3]][side])

static func _trunk(d: Dictionary) -> float:
	return ((d.shoulder[0] + d.shoulder[1] - d.hip[0] - d.hip[1]) / 2.0).dot((d.neck - d.origin).normalized())

func painted(id: String) -> Body:
	var d := of(id)
	var pose := Body.new()
	var o: Vector2 = d.origin; var s: float = d.scale
	pose.hips = Vector2(0, (o.y - d.ground) * s)
	pose.lean = d.lean
	pose.collar = Pieces.trunk(d, pose, d.collar)
	pose.hood = d.hood
	for i in 2:
		pose.shoulder[i] = Pieces.trunk(d, pose, d.shoulder[i])
		pose.upper[i] = Pieces.down(d.elbow[i] - d.shoulder[i])
		# A folded forearm may point past straight up. It must not turn the long way round to the next pose.
		pose.lower[i] = pose.upper[i] - 1.2 + fposmod(Pieces.down(d.wrist[i] - d.elbow[i]) - pose.upper[i] + 1.2, TAU)
		pose.hip[i] = pose.hips + (d.hip[i] - o) * s
		pose.ankle[i] = Vector2(d.ankle[i].x - o.x, d.ankle[i].y - d.ground) * s
		pose.pitch[i] = d.sole[i]
		pose.toe[i] = d.toe[i]
	if d.has("rise"): pose.shift(Vector2(0, -d.rise))
	for i in 2:
		pose.upper[i] += d.get("upper", [0.0, 0.0])[i]
		pose.lower[i] += d.get("lower", [0.0, 0.0])[i]
	land(pose, id)
	return pose

# Legs as long as in the run may be too short for a wide painted stance. The hips then sink until both soles stand.
func land(pose: Body, id: String) -> void:
	var d := of(id)
	var drop := 0.0
	for i in 2:
		var bent: float = d.leg[i] * d.scale
		var length := _bone(d, ["", "hip", "knee", "ankle"], i) * bent * 0.985
		var gap := pose.ankle[i] - pose.hip[i]
		if _raised(d, i):
			pose.ankle[i] = pose.hip[i] + gap.limit_length(length)
			continue
		if gap.length() <= length: continue
		# A stance too wide for the legs closes a little instead of pressing the body into the ground.
		gap.x = clampf(gap.x, -length * d.get("wide", 0.74), length * d.get("wide", 0.74))
		pose.ankle[i].x = pose.hip[i].x + gap.x
		drop = maxf(drop, gap.y - sqrt(length * length - gap.x * gap.x))
	if drop > 0.0: pose.shift(Vector2(0, drop))

# A painted pose with the hips moved and the balls of both feet on their own places on the ground.
func stance(id: String, offset: Vector2, far_ball: float, near_ball: float) -> Body:
	var pose := painted(id)
	pose.shift(offset)
	_foot(pose, id, 0, far_ball)
	_foot(pose, id, 1, near_ball)
	return pose

# A painted pose set down as a whole, so that one foot stands where it stands in the guard and only the other steps.
# step carries the whole body with both feet further forward.
func on(id: String, side: int, offset := Vector2.ZERO, bend := 0.0, step := 0.0) -> Body:
	var pose := painted(id)
	var far := ball(painted("guard"), "guard", side).x - ball(pose, id, side).x
	pose.shift(Vector2(far + step, 0) + offset, bend)
	for i in 2: pose.ankle[i].x += far + step
	return settle(pose, id)

# Lowers the hips until both standing legs reach their feet.
func settle(pose: Body, id: String) -> Body:
	var d := of(id)
	var drop := 0.0
	for i in 2:
		var length: float = _bone(d, ["", "hip", "knee", "ankle"], i) * d.leg[i] * d.scale * 0.995
		var gap := pose.ankle[i] - pose.hip[i]
		if _raised(d, i):
			pose.ankle[i] = pose.hip[i] + gap.limit_length(length)
			continue
		if gap.length() > length: drop = maxf(drop, gap.y - sqrt(maxf(0.0, length * length - gap.x * gap.x)))
	if drop > 0.0: pose.shift(Vector2(0, drop))
	return pose

static func _raised(d: Dictionary, side: int) -> bool:
	return d.ground - d.ball[side].y > 200.0

func press(from: Body, id: String, offset: Vector2, bend := 0.0) -> Body:
	return settle(then(from, offset, bend), id)

func _foot(pose: Body, id: String, side: int, x: float) -> void:
	pose.ankle[side].x += x - ball(pose, id, side).x

func ball(pose: Body, id: String, side: int) -> Vector2:
	var d := of(id)
	return pose.ankle[side] + ((d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale).rotated(pose.pitch[side] - d.sole[side])

static func then(from: Body, offset: Vector2, bend := 0.0) -> Body:
	var pose := Body.new()
	pose.copy(from)
	pose.shift(offset, bend)
	return pose

static func arm(pose: Body, side: int, upper: float, lower: float, reach := Vector2.ZERO, wrist := 0.0) -> void:
	pose.upper[side] = upper
	pose.lower[side] = lower
	pose.shoulder[side] += reach
	pose.wrist[side] = wrist

func run(phase: float, axis := Vector2.RIGHT) -> Body:
	var pose := RunMoves.run(phase, _stride, axis)
	RunSkins.fit(of("run"), pose)
	return pose

func planted(phase: float, side: int) -> bool:
	return _stride.planted(phase, side)

func idle(seconds: float) -> Body:
	var length: float = calm.cycle
	var t := fposmod(seconds, length) / length * 4.8
	var beat := t * TAU / 2.4
	var breath := 0.5 - 0.5 * cos(beat)
	var late := 0.5 * (cos(0.55) - cos(beat - 0.55))
	var block: float = (smoothstep(0.42, 1.18, t) - smoothstep(1.53, 2.29, t)) * calm.guard
	var press := smoothstep(2.50, 3.18, t) - smoothstep(3.68, 4.54, t)
	var pose := painted("guard")
	pose.shift(Vector2(calm.press * press, calm.breath * (1.0 - breath) + 5.0 * press), 0.045 * press - 0.025 * block)
	pose.spine = 1.0 + 0.022 * breath
	pose.collar.y -= calm.breath * breath
	pose.head = 0.035 * press - 0.03 * block + 0.018 * late
	pose.bounce = 0.7 * sin(beat - 0.8)
	for i in 2: pose.shoulder[i].y -= 6.0 * late
	pose.upper[0] += 0.05 * late + 0.10 * block - 0.05 * press
	pose.lower[0] += 0.05 * late + 0.14 * block - 0.10 * press
	pose.upper[1] += -0.05 * late + 0.08 * block + 0.08 * press
	pose.lower[1] += 0.07 * late + 0.12 * block + 0.05 * press
	return pose

# A key is [time, pose, picture set, easing, swap], as in Yuji's moves. Feet that change place step over the ground.
static func sample(keys: Array, t: float) -> Array:
	var i := 1
	while i < keys.size() - 1 and t > keys[i][0]: i += 1
	var a: Array = keys[i - 1]; var b: Array = keys[i]
	var u := clampf((t - a[0]) / maxf(b[0] - a[0], 0.0001), 0.0, 1.0)
	match b[3]:
		"out": u = 1.0 - pow(1.0 - u, 3.0)
		"in": u = u * u
		_: u = smoothstep(0.0, 1.0, u)
	var pose := Body.new()
	pose.copy(a[1])
	pose.mix(b[1], u)
	for side in 2:
		var far := absf(b[1].ankle[side].x - a[1].ankle[side].x)
		if far > STEP: pose.ankle[side].y -= STEP_HEIGHT * smoothstep(STEP, 200.0, far) * sin(PI * u)
	return [pose, b[2] if b.size() < 5 or u >= b[4] else a[2]]

# The common course of a blow: gather, strike, follow through, hold, return to the guard.
func blow(rest: Body, action: int, id: String, gather: Body, strike: Body, more := {}) -> Array:
	var d: float = actions[action].time; var hit: float = actions[action].get("release", actions[action].impact)
	var follow := press(strike, id, more.get("follow", Vector2(12, 3)), 0.02)
	follow.bounce = 1.2
	var held: float = minf(hit + 0.05 + more.get("hold", 0.0), d - 0.10)
	return [[0.0, rest, "guard", ""], [hit * more.get("load", 0.5), gather, more.get("from", "guard"), "out"], [hit, strike, id, "in", more.get("swap", 0.30)],
		[minf(hit + 0.05, held), follow, id, "out"], [held + 0.02, press(strike, id, Vector2(4, 4)), id, ""], [d, idle(0.0), "guard", "", more.get("back", 0.42)]]

# Gathers inwards, then throws the body open and trembles with the energy.
func surge(rest: Body, action: int, id: String, gather: Body, burst: Body) -> Array:
	var d: float = actions[action].time; var hit: float = actions[action].impact
	burst.bounce = 2.4
	var low := then(burst, Vector2(0, 9))
	low.bounce = 1.2
	var course := [[0.0, rest, "guard", ""], [hit * 0.55, gather, "guard", "out"], [hit, burst, id, "out", 0.30]]
	var tail := (d - hit) * 0.55
	for i in 4: course.append([hit + tail * (i + 1) / 4.0, low if i % 2 == 0 else burst, id, ""])
	course.append([d, idle(0.0), "guard", "", 0.42])
	return course

# The guard drawn together before a blow. force makes it deeper.
func wind(offset: Vector2, bend: float, far := Vector2.INF, near := Vector2.INF) -> Body:
	var pose := painted("guard")
	pose.shift(offset, bend)
	pose.bounce = 1.0
	if far.is_finite(): arm(pose, 0, far.x, far.y, Vector2(-14, 0))
	if near.is_finite(): arm(pose, 1, near.x, near.y, Vector2(-12, 0))
	return pose

# Overridden by each character.
func keys(_action: int, _rest: Body) -> Array:
	return []
