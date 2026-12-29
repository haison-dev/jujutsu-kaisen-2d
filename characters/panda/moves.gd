extends "res://characters/figure/fight_moves.gd"
const DOMAIN := 11
const Stand := preload("res://characters/figure/stand.gd")
const GUARD := {"origin": Vector2(545, 830), "neck": Vector2(600, 340), "lean": 0.14, "hood": 0.19,
	"shoulder": [Vector2(800, 520), Vector2(430, 400)], "elbow": [Vector2(865, 665), Vector2(195, 460)], "wrist": [Vector2(960, 595), Vector2(222, 632)], "arm_soft": [55.0, 80.0],
	"hand": [Vector2(0.45, -0.89), Vector2(0.55, 0.83)], "palm": [Vector3(960, 595, 999), Vector3(222, 632, 999)],
	"hip": [Vector2(640, 830), Vector2(430, 830)], "knee": [Vector2(870, 930), Vector2(318, 985)], "ankle": [Vector2(870, 1130), Vector2(162, 1130)],
	"ball": [Vector2(1010, 1232), Vector2(150, 1240)], "sock": Vector2(-75, 40), "front": Rect2(0, 0, 330, 9999), "collar": Vector2(640, 330), "chin": Vector2(665, 335), "ground": 1258.0,
	"scale": 1.06, "head_size": 1.04, "arm_girth": [0.82, 0.80], "fist": [0.78, 0.80], "rise": 40.0, "toe_soft": 1.0, "bend_axis": Vector2(0, -1)}

const PUNCH := {"origin": Vector2(560, 790), "neck": Vector2(680, 290), "hood": 0.19, "lean": 0.26, "scale": 1.12,
	"shoulder": [Vector2(850, 440), Vector2(630, 415)], "elbow": [Vector2(935, 495), Vector2(860, 435)], "wrist": [Vector2(985, 370), Vector2(1070, 428)], "arm_soft": [50.0, 80.0], "arm": [0.80, 0.80],
	"cuff": [Vector2(985, 360), Vector2(1072, 428)], "hand": [Vector2(0, -1), Vector2(1, 0)], "palm": [Vector3(985, 360, 999), Vector3(1072, 428, 999)],
	"hip": [Vector2(640, 790), Vector2(475, 785)], "knee": [Vector2(930, 800), Vector2(300, 930)], "ankle": [Vector2(985, 1005), Vector2(135, 1005)],
	"ball": [Vector2(1110, 1100), Vector2(115, 1100)], "sole": [0.0, 0.8], "toe": [0.0, 0.8], "sock": Vector2(-75, 40), "front": Rect2(0, 0, 9999, 9999), "collar": Vector2(695, 285), "chin": Vector2(716, 285), "ground": 1118.0, "shoe_size": [1.0, 1.08],
	"head_size": 1.34, "arm_girth": [0.80, 0.74], "fist": [0.70, 0.66]}

const RUSH := {"origin": Vector2(690, 640), "neck": Vector2(1180, 250), "lean": 0.93, "hood": 0.19, "scale": 1.0, "spine": 0.80,
	"shoulder": [Vector2(875, 165), Vector2(1110, 350)], "elbow": [Vector2(690, 185), Vector2(925, 580)], "wrist": [Vector2(545, 195), Vector2(1100, 580)], "arm_soft": [60.0, 75.0], "arm": [0.85, 0.72],
	"cuff": [Vector2(545, 195), Vector2(1085, 580)], "hand": [Vector2(-1, 0.25), Vector2(0.97, 0.24)], "palm": [Vector3(545, 195, 999), Vector3(1085, 580, 999)],
	"hip": [Vector2(860, 680), Vector2(570, 660)], "knee": [Vector2(1285, 680), Vector2(335, 765)], "ankle": [Vector2(1070, 860), Vector2(130, 850)], "leg": [0.82, 1.0], "wide": 0.95, "toe_soft": 1.0, "bend_axis": Vector2(0, -1),
	"ball": [Vector2(1200, 935), Vector2(150, 935)], "sole": [0.0, 0.0], "sock": Vector2(-75, 40), "front": Rect2(0, 455, 9999, 9999), "collar": Vector2(1205, 300), "chin": Vector2(1250, 330), "ground": 951.0, "fist": [0.84, 0.88], "shoe_size": [1.05, 1.16],
	"head_size": 1.19}

const SLAM := {"origin": Vector2(400, 620), "neck": Vector2(950, 290), "lean": 1.06, "hood": 0.19, "scale": 0.90, "spine": 0.78,
	"shoulder": [Vector2(1140, 505), Vector2(820, 340)], "elbow": [Vector2(1235, 660), Vector2(940, 640)], "wrist": [Vector2(1308, 800), Vector2(1040, 825)], "arm_soft": [70.0, 80.0], "arm": [0.80, 0.88],
	"cuff": [Vector2(1300, 785), Vector2(1030, 805)], "hand": [Vector2(0.35, 0.94), Vector2(0.4, 0.92)], "palm": [Vector3(1300, 785, 999), Vector3(1030, 805, 999)],
	"hip": [Vector2(560, 680), Vector2(300, 600)], "knee": [Vector2(800, 740), Vector2(470, 740)], "ankle": [Vector2(715, 890), Vector2(185, 890)], "leg": [1.1, 0.93],
	"ball": [Vector2(850, 960), Vector2(200, 975)], "sock": Vector2(-75, 40), "front": Rect2(0, 0, 9999, 9999), "collar": Vector2(985, 330), "chin": Vector2(1020, 330), "ground": 988.0, "fist": [0.90, 0.90], "shoe_size": [1.12, 1.06], "toe_soft": 1.0, "bend_axis": Vector2(0, -1),
	"head_size": 0.90}

const POWER := {"origin": Vector2(545, 880), "neck": Vector2(590, 340), "lean": 0.11, "hood": 0.19,
	"shoulder": [Vector2(780, 510), Vector2(400, 440)], "elbow": [Vector2(885, 620), Vector2(185, 580)], "wrist": [Vector2(925, 735), Vector2(145, 695)], "arm_soft": [55.0, 80.0],
	"cuff": [Vector2(915, 725), Vector2(145, 685)], "hand": [Vector2(0.4, 0.92), Vector2(0.15, 0.99)], "palm": [Vector3(915, 725, 999), Vector3(145, 685, 999)],
	"hip": [Vector2(630, 880), Vector2(430, 880)], "knee": [Vector2(870, 1010), Vector2(310, 1060)], "ankle": [Vector2(850, 1260), Vector2(160, 1255)],
	"ball": [Vector2(980, 1345), Vector2(150, 1350)], "sock": Vector2(-75, 40), "front": Rect2(0, 0, 330, 9999), "collar": Vector2(580, 345), "chin": Vector2(605, 345), "ground": 1368.0, "shoe_size": [1.0, 1.05], "toe_soft": 1.0, "bend_axis": Vector2(0, -1),
	"head_size": 1.10, "arm_girth": [0.82, 0.80], "fist": [0.78, 0.80]}

func _init() -> void:
	who = "panda"
	rows = {"guard": GUARD, "punch": PUNCH, "rush": RUSH, "slam": SLAM, "power": POWER}
	# The same picture with the whole near arm in front of the head, for blows from above.
	rows.lift = POWER.duplicate()
	rows.lift.merge({"front": Rect2(0, 0, 450, 9999), "art": {"torso": "power_torso", "arm": ["power_far_arm", "power_arm"], "leg": ["power_far_leg", "power_leg"],
		"shoe": ["power_far_shoe", "power_shoe"], "hood": "power_hood", "head": "power_head"}}, true)
	bob = 17.0
	actions = [{"name": "đấm thẳng", "time": 0.40, "impact": 0.16}, {"name": "móc tay trước", "time": 0.44, "impact": 0.18}, {"name": "đấm nặng", "time": 0.56, "impact": 0.24},
		{"name": "lao húc", "time": 0.70, "impact": 0.30}, {"name": "đập đất", "time": 0.74, "impact": 0.34, "air": true, "fists": true}, {"name": "xuyên giáp", "time": 0.88, "impact": 0.42},
		{"name": "vận lực", "time": 0.80, "impact": 0.32},
		{"name": "thủ thế", "time": 0.70, "impact": 0.28},
		{"name": "húc sừng", "time": 0.82, "impact": 0.34},
		{"name": "địa chấn", "time": 1.20, "impact": 0.42, "beats": [0.42, 0.82], "air": true, "fists": true},
		{"name": "tam lõi hợp kích", "time": 1.60, "impact": 0.34, "beats": [0.34, 0.74, 1.18]},
		{"name": "ấn Tam Hồn Đồng Tâm", "time": 1.20, "impact": 1.20}]

func create_skin(id: String, sheet: Pieces.Atlas) -> Runner:
	if id != "block": return super(id, sheet)
	# Cross the far arm over the chest but under the near arm. The idle rig stays untouched.
	var block := Stand.skin(who)
	block.move_child(block.parts.arm0, block.parts.torso.get_index())
	return block

func _seal(rest: Body) -> Array:
	var kneel := then(Stand.pose(who, 0.0), Vector2(10, 76), 0.07)
	kneel.ankle[0].x += 104
	kneel.head = 0.16
	arm(kneel, 0, -0.37, -2.43, Vector2(25, 0))
	arm(kneel, 1, 0.35, 2.31, Vector2(16, -12))
	var raised := then(kneel, Vector2(-7, -15), -0.05)
	raised.head = 0.03
	var open := then(raised, Vector2(7, -17), -0.07)
	arm(open, 0, 1.32, 1.96)
	arm(open, 1, -1.08, -1.19)
	return [[0.0, rest, "stand", ""], [0.18, kneel, "block", "", 0.51],
		[0.62, raised, "block", ""], [0.98, then(kneel, Vector2(0, 11)), "block", ""],
		[1.08, open, "block", "out"], [actions[DOMAIN].time, Stand.pose(who, 0.0), "stand", "", 0.43]]

func _block(rest: Body, row: Dictionary) -> Array:
	var upright := Stand.pose(who, 0.0)
	var crossed := then(upright, Vector2(14, 58), 0.04)
	crossed.ankle[0].x += 102
	crossed.head = 0.10
	arm(crossed, 0, -0.85, -2.62, Vector2(36, 6))
	arm(crossed, 1, 0.42, 2.16, Vector2(15, 0))
	var spread := then(crossed, Vector2(-12, -20), -0.07)
	arm(spread, 0, 0.77, 1.62)
	arm(spread, 1, -0.96, -1.38)
	var release := then(crossed, Vector2(-6, -17))
	arm(release, 0, 0.54, 0.82)
	arm(release, 1, -0.68, 0.21)
	return [[0.0, rest, "stand", ""], [0.18, spread, "stand", ""],
		[row.impact, crossed, "block", "in", 0.55], [0.33, then(crossed, Vector2(0, 13)), "block", "out"],
		[0.49, crossed, "block", ""], [0.60, release, "stand", "", 0.35], [row.time, upright, "stand", ""]]

static func crest_frame(joints: Dictionary, pose: Body) -> Transform2D:
	var chin := Pieces.head_at(joints, pose)
	return Transform2D(pose.head, chin).scaled_local(Vector2.ONE * joints.head_size).translated_local(-joints.chin)

func _horn_contact() -> Body:
	var rush := _fit(on("rush", 1, Vector2.ZERO, 0.0, 40.0), "rush")
	# Keep the long horns at the landing gap, with the hind leg driving from behind.
	rush.shift(Vector2(-334, 0), -0.04)
	for side in 2: rush.ankle[side].x -= 334
	rush.head = 0.14
	arm(rush, 0, -1.20, -1.41)
	arm(rush, 1, -0.91, -0.25, Vector2(-35, 12))
	return settle(rush, "rush")

func _charge(rest: Body, row: Dictionary) -> Array:
	var upright := Stand.pose(who, 0.0)
	var brace := then(upright, Vector2(-15, 114), 0.31)
	brace.ankle[0].x += 92
	arm(brace, 0, 0.19, 1.40)
	arm(brace, 1, -1.11, -0.34)
	var thrust := _horn_contact()
	var leap := then(thrust, Vector2(-42, -81), -0.08)
	leap.head = 0.31
	for side in 2: leap.ankle[side].y -= 105
	var rebound := press(thrust, "rush", Vector2(-18, -15), -0.08)
	rebound.head = -0.01
	var recover := then(upright, Vector2(-40, 103), 0.21)
	recover.ankle[1].x -= 128
	arm(recover, 1, -0.69, 0.21)
	return [[0.0, rest, "stand", ""], [0.12, brace, "stand", ""],
		[0.23, leap, "rush", "out", 0.37], [row.impact, thrust, "rush", "in"],
		[0.39, press(thrust, "rush", Vector2(8, 13)), "rush", "out"], [0.54, rebound, "rush", ""],
		[0.70, recover, "stand", "", 0.63], [row.time, upright, "stand", ""]]

func _quake(rest: Body, row: Dictionary) -> Array:
	var upright := Stand.pose(who, 0.0)
	var squat := then(upright, Vector2(-12, 137), 0.26)
	arm(squat, 0, 0.35, 1.05)
	arm(squat, 1, -1.07, -0.27)
	var leap := _fit(_overhead(Vector2(10, 0), 0.0), "lift")
	leap.shift(Vector2(-24, -265))
	leap.ankle[0] += Vector2(-63, -281)
	leap.ankle[1] += Vector2(62, -330)
	arm(leap, 0, 2.47, 2.64)
	arm(leap, 1, 3.27, 3.14)
	var drop := then(leap, Vector2(28, 28), 0.19)
	drop.head = 0.15
	arm(drop, 0, 2.04, 2.24)
	arm(drop, 1, 2.63, 2.74)
	var impact := _fit(on("slam", 1), "slam")
	impact.head = 0.13
	var heave := then(impact, Vector2(-20, -16), -0.05)
	heave.head = -0.08
	# The shock returns through the shoulders. Both hands remain on the ground.
	for side in 2: heave.shoulder[side] = impact.shoulder[side]
	var rise := then(upright, Vector2(12, 116), 0.36)
	arm(rise, 0, 0.18, 0.62)
	arm(rise, 1, -0.29, 0.36)
	return [[0.0, rest, "stand", ""], [0.10, squat, "stand", ""], [0.24, leap, "lift", "out", 0.34],
		[0.30, drop, "lift", ""], [row.impact, impact, "slam", "in", 0.44],
		[0.47, then(impact, Vector2(0, 5)), "slam", "out"], [0.72, impact, "slam", ""],
		[row.beats[1], heave, "slam", "in"], [0.92, impact, "slam", ""],
		[1.07, rise, "stand", "", 0.57], [row.time, upright, "stand", ""]]

func _triple(rest: Body, row: Dictionary) -> Array:
	var upright := Stand.pose(who, 0.0)
	var coil := then(upright, Vector2(-40, 101), -0.10)
	coil.ankle[0].x += 146
	arm(coil, 0, 0.68, 2.16)
	arm(coil, 1, -1.25, 0.03)
	var punch := _fit(on("punch", 1, Vector2(42, 16), 0.06), "punch")
	arm(punch, 1, 1.48, 1.36, Vector2(12, -6))
	punch.head = -0.06
	var open := _fit(wind(Vector2(-20, 42), -0.08, Vector2(-0.28, 1.72), Vector2(0.06, 1.59)), "guard")
	var palm := _fit(on("power", 1, Vector2(89, 18), 0.21), "power")
	arm(palm, 0, 1.49, 1.67, Vector2(14, 0), 0.22)
	arm(palm, 1, -1.12, -0.48)
	palm.head = 0.03
	var load := _fit(wind(Vector2(-32, 72), 0.38, Vector2(-0.03, 1.06), Vector2(-1.36, -0.71)), "guard")
	load.head = 0.33
	var horn := _horn_contact()
	arm(horn, 1, -1.04, -0.72)
	var push := press(horn, "rush", Vector2(22, -12), -0.08)
	push.head = -0.15
	var recover := then(upright, Vector2(-22, 92), 0.17)
	arm(recover, 0, -0.48, -1.55)
	arm(recover, 1, 0.45, 1.68)
	return [[0.0, rest, "stand", ""], [0.24, coil, "stand", ""],
		[row.beats[0], punch, "punch", "in", 0.30], [0.41, press(punch, "punch", Vector2(8, 6)), "punch", "out"],
		[0.64, open, "guard", "", 0.52], [row.beats[1], palm, "power", "in", 0.28],
		[0.81, press(palm, "power", Vector2(8, 8)), "power", "out"], [1.06, load, "guard", "", 0.54],
		[row.beats[2], horn, "rush", "in", 0.28], [1.29, push, "rush", "out"],
		[1.45, recover, "block", "", 0.63], [row.time, upright, "stand", "", 0.58]]

# Both arms over the head before they come down.
func _overhead(offset: Vector2, hop: float) -> Body:
	var pose := on("lift", 1, offset, -0.10)
	arm(pose, 0, 2.55, 2.75, Vector2(-30, -20))
	arm(pose, 1, 2.75, 2.95, Vector2(20, -50))
	pose.head = -0.10
	for i in 2: pose.ankle[i].y -= hop
	return pose

func _full(id: String) -> Dictionary:
	var row := super(id)
	row.display_scale = Stand.PANDA_SCALE
	row.heading = Vector2(1.0, 0.38) if id in ["punch", "rush", "power", "guard"] else Vector2(1.0, 1.0)
	return row

func keys(action: int, rest: Body) -> Array:
	match action:
		7: return _block(rest, actions[action])
		8: return _charge(rest, actions[action])
		9: return _quake(rest, actions[action])
		10: return _triple(rest, actions[action])
		DOMAIN: return _seal(rest)
	var course := _painted_keys(action, rest)
	for index in range(1, course.size() - 1):
		var key: Array = course[index]
		key[1] = _fit(key[1], key[2])
	return course

# Counter the larger display scale at the two fists and soles. Move the trunk
# with the average shoulder displacement to retain the original contacts.
func _fit(start: Body, id: String) -> Body:
	var adjusted := then(start, Vector2.ZERO)
	var d := of(id)
	var ratio := 1.0 / Stand.PANDA_SCALE - 1.0
	var shift := Vector2.ZERO
	for i in 2:
		var reach := Pieces.fist_at(d, start, i) * ratio
		adjusted.shoulder[i] += reach
		adjusted.ankle[i] += ball(start, id, i) * ratio
		shift += reach * 0.5
	adjusted.hips += shift
	adjusted.collar += shift
	for i in 2: adjusted.hip[i] += shift
	return adjusted

func _painted_keys(action: int, rest: Body) -> Array:
	var row := actions[action]
	var back := wind(Vector2(-22, 24), -0.10, Vector2(0.55, 2.10), Vector2(-1.60, -0.12)) # The near fist drawn back.
	match action:
		0: return blow(rest, action, "punch", back, on("punch", 1), {"load": 0.5, "swap": 0.18})
		1:
			var hook := on("power", 1, Vector2(70, 20), 0.18, 20.0)
			arm(hook, 0, 1.45, 1.58, Vector2(4, 0))
			arm(hook, 1, -1.05, -0.35)
			return blow(rest, action, "power", wind(Vector2(-18, 30), -0.10, Vector2(-0.45, 1.55)), hook, {"load": 0.5, "swap": 0.18})
		2: return blow(rest, action, "punch", wind(Vector2(-40, 40), -0.18, Vector2(0.75, 2.15), Vector2(-1.75, -0.25)), on("punch", 1, Vector2(0, 8), 0.05, 34.0), {"load": 0.6, "swap": 0.18, "hold": 0.08, "follow": Vector2(18, 5)})
		3:
			var charge := on("rush", 1, Vector2(0, 0), 0.0, 40.0)
			return [[0.0, rest, "guard", ""], [0.10, wind(Vector2(-20, 70), 0.22, Vector2(0.30, 1.90), Vector2(-1.25, 0.22)), "guard", "out"], [0.18, on("rush", 1, Vector2(-10, 10), 0.0, 40.0), "rush", "in", 0.12],
				[row.impact, charge, "rush", ""], [0.36, press(charge, "rush", Vector2(16, 12), 0.03), "rush", "out"], [0.46, press(charge, "rush", Vector2(6, 5)), "rush", ""], [row.time, idle(0.0), "guard", "", 0.50]]
		4:
			var down := on("slam", 1)
			return [[0.0, rest, "guard", ""], [0.09, wind(Vector2(-6, 60), 0.12, Vector2(0.2, 1.6), Vector2(-1.10, 0.38)), "guard", "out"], [0.22, _overhead(Vector2(6, -46), 40.0), "lift", "out", 0.30],
				[row.impact, down, "slam", "in", 0.32], [0.38, then(down, Vector2(2, 5)), "slam", "out"], [0.52, down, "slam", ""], [row.time, idle(0.0), "guard", "", 0.42]]
		5: return blow(rest, action, "punch", wind(Vector2(-52, 58), -0.20, Vector2(0.95, 1.90), Vector2(-1.85, -0.32)), on("punch", 1, Vector2(0, 14), 0.06, 56.0), {"load": 0.72, "swap": 0.18, "hold": 0.16, "follow": Vector2(20, 6)})
	return surge(rest, action, "power", wind(Vector2(0, 56), 0.12, Vector2(0.20, 2.10), Vector2(-1.15, 0.30)), on("power", 0))
