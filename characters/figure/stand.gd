extends RefCounted
# The standing paintings have different foot headings from the side-on fighting poses.
const Body := preload("res://characters/figure/body.gd")
const Runner := preload("res://characters/figure/runner_pieces.gd")
const Master := preload("res://characters/yuji/skins.gd")
const Runs := preload("res://characters/figure/runner_skins.gd")
const Atlas := preload("res://characters/figure/part_atlas.gd")
const CYCLE := 1.5
const YUJI_CYCLE := 1.35
const PANDA_SCALE := 1.132
# Hip travel, reserve at the top, screen fractions of the far and near knee swings.
const BENDS := {
	"yuji": Vector4(5.4, 7.0, 0.44, 0.0), "megumi": Vector4(5.1, 6.5, 0.49, 0.015),
	"nobara": Vector4(4.5, 4.0, 0.56, -0.02), "panda": Vector4(5.2, 6.7, 0.46, 0.055)}
const DATA := {
	"yuji": {
		"origin": Vector2(547, 778), "collar": Vector2(549, 382), "ground": 1380.0,
		"shoulder": [Vector2(679, 501), Vector2(383, 517)], "elbow": [Vector2(713, 673), Vector2(340, 681)],
		"wrist": [Vector2(742, 820), Vector2(332, 819)], "hip": [Vector2(618, 777), Vector2(467, 777)],
		"knee": [Vector2(637, 1012), Vector2(451, 1002)], "ankle": [Vector2(628, 1218), Vector2(409, 1220)],
		"ball": [Vector2(765, 1380), Vector2(409, 1397)], "scale": 1.04, "head_size": 1.113,
		"shoe_size": [1.095, 1.095], "fist": [1.155, 1.125],
		# The foreshortened far sleeve comes into full view during the standing kick.
		"torso_girth": 1.075, "arm_girth": [1.35, 1.12], "leg_girth": [1.055, 1.055]},
	"megumi": {
		"origin": Vector2(493, 848), "collar": Vector2(490, 413), "ground": 1532.0,
		"shoulder": [Vector2(617, 541), Vector2(336, 545)], "elbow": [Vector2(646, 747), Vector2(300, 738)],
		"wrist": [Vector2(683, 909), Vector2(280, 915)], "hip": [Vector2(575, 858), Vector2(430, 858)],
		"knee": [Vector2(588, 1107), Vector2(394, 1099)], "ankle": [Vector2(561, 1365), Vector2(342, 1365)],
		"ball": [Vector2(696, 1532), Vector2(344, 1547)], "scale": 0.965, "head_size": 1.045,
		"shoe_size": [1.18, 1.21], "fist": [1.16, 1.14]},
	"nobara": {
		"origin": Vector2(546, 667), "collar": Vector2(550, 320), "ground": 1379.0,
		"shoulder": [Vector2(655, 423), Vector2(414, 429)], "elbow": [Vector2(707, 606), Vector2(366, 605)],
		"wrist": [Vector2(763, 770), Vector2(310, 778)], "hip": [Vector2(619, 730), Vector2(466, 730)],
		"knee": [Vector2(629, 1025), Vector2(428, 1020)], "ankle": [Vector2(636, 1269), Vector2(409, 1267)],
		"ball": [Vector2(752, 1379), Vector2(407, 1394)], "scale": 1.022, "head_size": 1.245,
		"shoe_size": [1.122, 1.13], "fist": [1.08, 1.04],
		"skirt": {"waist": Vector2(550, 683), "size": 1.0, "front": Vector2(700, 686), "thighs": Vector2(1.52, 1.72)}},
	"panda": {
		"origin": Vector2(491, 920), "collar": Vector2(493, 409), "ground": 1549.0,
		"shoulder": [Vector2(681, 526), Vector2(298, 495)], "elbow": [Vector2(780, 715), Vector2(164, 729)],
		"wrist": [Vector2(818, 962), Vector2(151, 966)], "hip": [Vector2(597, 946), Vector2(375, 946)],
		"knee": [Vector2(617, 1173), Vector2(337, 1173)], "ankle": [Vector2(605, 1440), Vector2(311, 1451)],
		"ball": [Vector2(762, 1549), Vector2(323, 1563)], "scale": 0.966, "head_size": 0.984,
		"shoe_size": [1.015, 1.015], "fist": [0.97, 0.965], "arm_girth": [1.015, 0.985]}
}

static var parts: Atlas = load("res://characters/figure/stand_parts.tres")
static var _sets := {}

static func skin(who: String) -> Runner:
	return Runner.new(of(who), parts)

static func of(who: String) -> Dictionary:
	if not _sets.has(who): _sets[who] = _prepare(who)
	return _sets[who]

static func _leg_length(joints: Dictionary, i: int) -> float:
	return joints.hip[i].distance_to(joints.knee[i]) + joints.knee[i].distance_to(joints.ankle[i])

static func _trunk_length(joints: Dictionary) -> float:
	var axis: Vector2 = (joints.neck - joints.origin).normalized()
	return ((joints.shoulder[0] + joints.shoulder[1] - joints.hip[0] - joints.hip[1]) * 0.5).dot(axis) * joints.scale

static func _prepare(who: String) -> Dictionary:
	var d := Master.COMMON.duplicate(true)
	d.merge(DATA[who].duplicate(true), true)
	Master.fit_widths(d, who)
	d.id = "stand"
	d.hood_at = d.collar
	d.chin = d.collar
	d.neck = d.collar
	d.arm_soft = [75.0, 75.0]
	d.leg_soft = 125.0
	d.cuff = d.wrist
	d.hand = [Vector2.DOWN, Vector2.DOWN]
	d.palm = [Vector3(d.wrist[0].x, d.wrist[0].y + 50, 245), Vector3(d.wrist[1].x, d.wrist[1].y + 50, 245)]
	d.cut = 32.0
	var run := Master.of("run") if who == "yuji" else Runs.of(who)
	d.spine = _trunk_length(run) * run.spine / _trunk_length(d)
	var bends: Vector4 = BENDS[who]
	d.heading = Vector2(bends.z, bends.w)
	for side in 2:
		d.leg[side] = _leg_length(run, side) * run.leg[side] * run.scale / (_leg_length(d, side) * d.scale)
		d.arm[side] = 0.91 if who == "panda" else 0.98
	if who == "panda":
		d.shoe_over = false
		d.sock = Vector2(-45, 85)
		d.spine *= 1.047
		for side in 2: d.leg[side] *= 1.036
	d.art = {"arm": [who + "_arm0", who + "_arm1"], "leg": [who + "_leg0", who + "_leg1"],
		"shoe": [who + "_shoe0", who + "_shoe1"], "head": who + "_head", "torso": who + "_torso"}
	if d.has("skirt"): d.art.skirt = who + "_skirt"
	return d

static func pose(who: String, seconds: float) -> Body:
	var d := of(who)
	var result := Body.new()
	var phase := TAU * seconds / (YUJI_CYCLE if who == "yuji" else CYCLE)
	var bends: Vector4 = BENDS[who]
	var drop := bends.y + bends.x * (0.5 + 0.5 * cos(2.0 * phase))
	var swing := 0.041 * sin(phase + 0.5)
	result.hips.y = -INF
	for i in 2:
		result.hip[i] = (d.hip[i] - d.origin) * d.scale
		result.ankle[i] = Vector2((d.ankle[i].x - d.origin.x) * d.scale, (d.ankle[i].y - d.ball[i].y) * d.scale * d.shoe_size[i])
		var full: float = _leg_length(d, i) * d.leg[i] * d.scale - 0.8
		var width := result.ankle[i].x - result.hip[i].x
		result.hip[i].y = result.ankle[i].y - sqrt(full * full - width * width) + drop
		result.hips.y = maxf(result.hips.y, result.hip[i].y - (d.hip[i].y - d.origin.y) * d.scale)
	result.lean = 0.008 * sin(phase - 0.34)
	result.collar = Runner.trunk(d, result, d.collar)
	if who == "nobara": result.collar += Vector2(-3, 15)
	if who == "panda": result.collar.y -= 10
	result.head = 0.008 * sin(phase * 2.0 - 0.5)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		result.shoulder[i] = Runner.trunk(d, result, d.shoulder[i])
		if i == 0: result.shoulder[i].x -= 5.0
		result.upper[i] = Runner.down(d.elbow[i] - d.shoulder[i]) + side * swing
		result.lower[i] = Runner.down(d.wrist[i] - d.elbow[i]) + side * 1.2 * swing
		if who == "panda": result.upper[i] += side * 0.028
		result.wrist[i] = -side * 0.016 * sin(phase - 0.15)
	return result

# Keep the actual first frame, all hit keys and the total duration. Pass through
# the guard on the way out, then finish exactly at the start of the idle loop.
static func connect_keys(keys: Array, look: String, who: String) -> void:
	keys[0][2] = look
	if keys[1].size() == 4: keys[1].append(0.36)
	var last: Array = keys.back()
	if last[2] != "guard": return
	var end: float = last[0]
	last[0] = lerpf(keys[-2][0], end, 0.58)
	keys.append([end, pose(who, 0.0), "stand", "", 0.54])
