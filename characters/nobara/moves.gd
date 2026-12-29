extends "res://characters/figure/fight_moves.gd"
const Stand := preload("res://characters/figure/stand.gd")
const DOMAIN := 11
const GUARD := {"origin": Vector2(555, 740), "neck": Vector2(605, 420), "lean": 0.08, "hood": 0.19,
	"shoulder": [Vector2(716, 510), Vector2(470, 425)], "elbow": [Vector2(752, 650), Vector2(245, 480)], "wrist": [Vector2(862, 608), Vector2(247, 625)], "arm_soft": [55.0, 60.0],
	"hand": [Vector2(0.45, -0.89), Vector2(-0.3, 0.95)], "palm": [Vector3(895, 530, 130), Vector3(247, 625, 999)],
	"hip": [Vector2(620, 760), Vector2(470, 760)], "knee": [Vector2(880, 905), Vector2(318, 965)], "ankle": [Vector2(915, 1165), Vector2(155, 1160)],
	"ball": [Vector2(1040, 1258), Vector2(155, 1262)], "front": Rect2(0, 520, 9999, 9999), "collar": Vector2(625, 425), "chin": Vector2(690, 385), "ground": 1280.0,
	"head_size": 1.02, "arm_girth": [0.90, 0.88], "fist": [0.86, 0.96], "shoe_size": [1.06, 1.12],
	"skirt": {"waist": Vector2(555, 700), "size": 1.0, "front": Vector2(700, 712), "thighs": Vector2(0.51, 2.45)}}

const STRIKE := {"origin": Vector2(620, 610), "neck": Vector2(735, 310), "hood": 0.19, "lean": 0.29, "scale": 1.2,
	"shoulder": [Vector2(638, 350), Vector2(705, 368)], "elbow": [Vector2(425, 390), Vector2(905, 382)], "wrist": [Vector2(438, 322), Vector2(1128, 394)], "arm_soft": [45.0, 60.0], "arm": [0.85, 0.72],
	"cuff": [Vector2(438, 322), Vector2(1145, 396)], "hand": [Vector2(0.35, -0.94), Vector2(1, 0)], "palm": [Vector3(490, 228, 86), Vector3(1145, 396, 999)],
	"hip": [Vector2(650, 620), Vector2(590, 620)], "knee": [Vector2(935, 660), Vector2(395, 762)], "ankle": [Vector2(1032, 900), Vector2(148, 868)],
	"ball": [Vector2(1150, 985), Vector2(150, 985)], "sole": [0.0, 0.85], "toe": [0.0, 0.85], "front": Rect2(800, 0, 9999, 9999), "collar": Vector2(735, 318), "chin": Vector2(795, 295), "ground": 1001.0,
	"head_size": 1.21, "skirt": {"waist": Vector2(620, 580), "size": 1.0, "front": Vector2(740, 590), "thighs": Vector2(0.14, 2.51)}}

const VOLLEY := {"origin": Vector2(530, 675), "neck": Vector2(650, 380), "lean": 0.31, "hood": 0.19, "scale": 1.16,
	"shoulder": [Vector2(590, 385), Vector2(665, 450)], "elbow": [Vector2(420, 368), Vector2(825, 565)], "wrist": [Vector2(248, 356), Vector2(950, 660)], "arm_soft": [50.0, 55.0], "arm": [0.80, 0.80],
	"cuff": [Vector2(244, 356), Vector2(958, 668)], "hand": [Vector2(-1, -0.05), Vector2(0.8, 0.6)], "palm": [Vector3(244, 356, 999), Vector3(958, 668, 999)],
	"hip": [Vector2(560, 685), Vector2(500, 685)], "knee": [Vector2(850, 745), Vector2(262, 905)], "ankle": [Vector2(938, 1050), Vector2(102, 1048)],
	"ball": [Vector2(1055, 1125), Vector2(100, 1130)], "front": Rect2(700, 0, 9999, 9999), "collar": Vector2(712, 425), "chin": Vector2(785, 415), "ground": 1146.0,
	"head_size": 1.16, "shoe_size": [1.0, 1.13], "skirt": {"waist": Vector2(530, 650), "size": 1.0, "front": Vector2(640, 660), "thighs": Vector2(0.2, 2.4)}}

const DOLL := {"origin": Vector2(540, 680), "neck": Vector2(560, 330), "lean": -0.02, "hood": 0.19, "scale": 1.1,
	"shoulder": [Vector2(690, 480), Vector2(465, 385)], "elbow": [Vector2(748, 560), Vector2(590, 425)], "wrist": [Vector2(925, 580), Vector2(765, 362)], "arm_soft": [45.0, 50.0], "arm": [0.95, 0.80],
	"cuff": [Vector2(935, 582), Vector2(785, 356)], "hand": [Vector2(1, 0.05), Vector2(1, -0.2)], "palm": [Vector3(935, 582, 999), Vector3(785, 356, 999)],
	"hip": [Vector2(590, 690), Vector2(490, 690)], "knee": [Vector2(890, 855), Vector2(312, 905)], "ankle": [Vector2(1018, 1100), Vector2(122, 1095)],
	"ball": [Vector2(1120, 1185), Vector2(130, 1190)], "front": Rect2(550, 0, 9999, 9999), "collar": Vector2(577, 352), "chin": Vector2(642, 338), "ground": 1209.0,
	"head_size": 1.16, "shoe_size": [1.07, 1.10], "skirt": {"waist": Vector2(540, 650), "size": 1.0, "front": Vector2(670, 668), "thighs": Vector2(0.5, 2.27)}}

const POWER := {"origin": Vector2(560, 770), "neck": Vector2(575, 420), "lean": -0.03, "hood": 0.19, "bend": [1, -1],
	"shoulder": [Vector2(722, 485), Vector2(425, 465)], "elbow": [Vector2(815, 610), Vector2(280, 585)], "wrist": [Vector2(895, 715), Vector2(203, 690)], "arm_soft": [55.0, 60.0],
	"cuff": [Vector2(895, 720), Vector2(203, 700)], "hand": [Vector2(0.55, 0.83), Vector2(-0.1, 0.99)], "palm": [Vector3(930, 785, 90), Vector3(203, 700, 999)],
	"hip": [Vector2(620, 790), Vector2(500, 790)], "knee": [Vector2(875, 985), Vector2(265, 985)], "ankle": [Vector2(885, 1255), Vector2(168, 1250)],
	"ball": [Vector2(1000, 1355), Vector2(90, 1360)], "front": Rect2(0, 620, 9999, 9999), "collar": Vector2(560, 415), "chin": Vector2(625, 375), "ground": 1383.0,
	"head_size": 1.02, "shoe_size": [1.07, 1.12], "skirt": {"waist": Vector2(565, 735), "size": 1.0, "front": Vector2(690, 750), "thighs": Vector2(0.65, 2.45)}}

func _init() -> void:
	who = "nobara"
	rows = {"guard": GUARD, "strike": STRIKE, "volley": VOLLEY, "doll": DOLL, "power": POWER}
	# In the deep squat the leading knee bends towards the viewer, under the hem.
	var slam := of("volley").duplicate()
	slam.id = "slam"
	slam.heading = Vector2(0.20, 1.0)
	_sets.slam = slam
	actions = [{"name": "gõ đinh", "time": 0.36, "release": 0.10, "impact": 0.17}, {"name": "gõ đinh thấp", "time": 0.36, "release": 0.10, "impact": 0.17},
		{"name": "đóng đinh mạnh", "time": 0.48, "release": 0.16, "impact": 0.23}, {"name": "loạt đinh", "time": 0.58, "release": 0.20, "impact": 0.28},
		{"name": "Kanzashi", "time": 0.66, "impact": 0.30}, {"name": "Cộng Hưởng", "time": 0.90, "impact": 0.46}, {"name": "vận lực", "time": 0.72, "impact": 0.29},
		{"name": "Búa Chấn", "time": 0.70, "launch": 0.20, "impact": 0.30},
		{"name": "Hắc Thiểm · Búa", "time": 0.95, "launch": 0.36, "impact": 0.46},
		{"name": "Rừng Đinh", "time": 0.80, "launch": 0.26, "impact": 0.36},
		{"name": "Cộng Hưởng Liên Kết", "time": 1.10, "launch": 0.38, "impact": 0.50},
		{"name": "Vạn Đinh Cộng Hưởng", "time": 1.20, "impact": 1.20}]

func create_skin(id: String, sheet: Pieces.Atlas) -> Runner:
	if id != "seal": return super(id, sheet)
	var joined := Stand.skin(who)
	joined.move_child(joined.parts.arm0, joined.parts.torso.get_index())
	return joined

# The two fists meet over the heart, rise together, then pull the binding apart.
func _seal(rest: Body) -> Array:
	var closed := then(Stand.pose(who, 0.0), Vector2(10, 57), 0.07)
	closed.ankle[0].x += 115
	closed.head = 0.13
	arm(closed, 0, 0.48, -2.25, Vector2(46, 7), -0.38)
	arm(closed, 1, -0.04, 2.15, Vector2(14, -7), 0.35)
	var raised := then(closed, Vector2(-8, -31), -0.045)
	raised.head = 0.015
	var spread := then(raised, Vector2(0, -12), -0.085)
	arm(spread, 0, 1.08, -4.46)
	arm(spread, 1, -0.97, -1.08)
	var recover := then(spread, Vector2.ZERO)
	recover.lower[0] += TAU
	return [[0.0, rest, "stand", ""], [0.18, closed, "seal", "out", 0.42],
		[0.63, raised, "seal", ""], [0.98, then(closed, Vector2(4, 13)), "seal", ""],
		[1.095, spread, "seal", "out"], [1.095, recover, "seal", ""],
		[actions[DOMAIN].time, Stand.pose(who, 0.0), "stand", "", 0.57]]

# The empty hand held up in front to set off the nails, the hammer kept low behind.
func _snap(offset: Vector2, bend: float, raise: float) -> Body:
	var pose := on("volley", 1, offset, bend)
	arm(pose, 0, 1.30 + raise, 1.45 + raise, Vector2(40, 20))
	arm(pose, 1, -0.95, -0.70)
	return pose

# The doll held out in front, the hammer raised behind the head. turn is a whole turn: the arm goes up behind and comes down in front.
func _hammer_up(offset: Vector2, turn := 0.0) -> Body:
	var pose := on("doll", 1, offset, -0.05)
	arm(pose, 1, -2.75 + turn, -3.35 + turn)
	return pose

func keys(action: int, rest: Body) -> Array:
	if action == DOMAIN: return _seal(rest)
	if action >= 7: return _skill_keys(action, rest)
	var sequence := _attack(action, rest)
	var windup: float = sequence[1][0]
	sequence[1][3] = ""
	sequence[1].append(0.12)
	if action in [2, 3]: _lift_hammer(sequence, 1)
	sequence.insert(1, [windup * 0.46, _turn(action), "stand", ""])
	return _return_to_stand(sequence)

# Keep the weight on the rear leg while the lead foot steps out and the
# shoulders turn. The hammer trails the elbow, the empty hand sets the aim.
func _turn(action: int) -> Body:
	var pose := Stand.pose(who, 0.0)
	var heavy := action in [2, 3, 5, 8, 9, 10]
	pose.shift(Vector2(-8, 19), -0.03)
	pose.ankle[0].x += 22
	pose.head = 0.04
	arm(pose, 0, 0.68, 1.85, Vector2(-10, 4), -0.18)
	arm(pose, 1, -1.07, -0.76, Vector2(7, -8), 0.16)
	if heavy: arm(pose, 1, -0.96, -1.84, Vector2(8, -12), 0.12)
	if action == 4: arm(pose, 0, 0.27, 2.12, Vector2(-8, 8))
	if action == 6: arm(pose, 1, -0.58, 0.31)
	return pose

func _return_to_stand(sequence: Array) -> Array:
	var end: float = sequence.back()[0]
	var recover := Stand.pose(who, 0.0)
	recover.shift(Vector2(5, 15), 0.035)
	recover.head = 0.035
	recover.ankle[0].x += 24
	arm(recover, 0, 0.43, 0.90, Vector2(-6, 3))
	arm(recover, 1, -0.61, -0.22, Vector2(6, 2), -0.06)
	sequence[-1] = [lerpf(sequence[-2][0], end, 0.69), recover, "stand", "", 0.91]
	sequence.append([end, Stand.pose(who, 0.0), "stand", ""])
	return sequence

# Unwrap the arm angles at the apex so the head of the hammer clears the face.
func _lift_hammer(sequence: Array, index: int) -> void:
	var apex: Array = sequence[index]
	var over := then(apex[1], Vector2.ZERO)
	over.upper[1] += TAU
	over.lower[1] += TAU
	sequence.insert(index + 1, [apex[0], over, apex[2], ""])

func _attack(action: int, rest: Body) -> Array:
	var row := actions[action]
	var back := wind(Vector2(-20, 24), -0.08, Vector2(0.55, 1.75), Vector2(-1.75, -0.75)) # Hammer swung back, the nail held out in front.
	match action:
		0: return blow(rest, action, "strike", back, on("strike", 1), {"load": 0.5, "hold": 0.03})
		1: return blow(rest, action, "strike", wind(Vector2(-10, 44), 0.02, Vector2(0.45, 1.65), Vector2(-1.95, -1.10)), on("strike", 1, Vector2(16, 26), 0.07), {"load": 0.5, "hold": 0.03})
		2: return blow(rest, action, "strike", wind(Vector2(-34, 34), -0.14, Vector2(0.65, 1.75), Vector2(-2.15, -2.78)), on("strike", 1, Vector2(26, 8), 0.05), {"load": 0.6, "hold": 0.08})
		3: return blow(rest, action, "volley", wind(Vector2(-30, 10), -0.14, Vector2(0.65, 1.85), Vector2(-2.45, -2.30)), on("volley", 1), {"load": 0.55, "hold": 0.10, "follow": Vector2(16, 5)})
		4: return blow(rest, action, "volley", wind(Vector2(-14, 30), 0.0, Vector2(0.15, 2.10), Vector2(-1.30, -0.30)), _snap(Vector2(-6, 0), -0.18, 0.12), {"load": 0.5, "hold": 0.10, "follow": Vector2(4, 4)})
		5:
			return [[0.0, rest, "guard", ""], [0.10, wind(Vector2(-8, 30), 0.05, Vector2(0.10, 1.70)), "guard", "out"], [0.27, _hammer_up(Vector2(-4, 0)), "doll", "out", 0.35],
				[0.36, _hammer_up(Vector2(-10, -4)), "doll", ""], [0.36, _hammer_up(Vector2(-10, -4), TAU), "doll", ""], [row.impact, _nail_doll(), "doll", "in"], [0.51, on("doll", 1, Vector2(9, 24), 0.08), "doll", "out"],
				[0.66, on("doll", 1, Vector2(4, 12), 0.03), "doll", ""], [row.time, idle(0.0), "guard", "", 0.42]]
	return surge(rest, action, "power", wind(Vector2(0, 46), 0.10, Vector2(0.12, 2.20), Vector2(-0.95, 0.20)), on("power", 0))

func _nail_doll() -> Body:
	var contact := on("doll", 1, Vector2(6, 14), 0.05)
	contact.wrist[0] = -0.22
	contact.wrist[1] = 0.07
	return contact

# Only animate the jump. The controller owns the approach, retreat and nail field.
func _leap(pose: Body, height: float) -> Body:
	pose.shift(Vector2.UP * height)
	pose.ankle[0] += Vector2(-36, -height - 12)
	pose.ankle[1] += Vector2(54, -height - 30)
	return pose

func _skill_keys(action: int, rest: Body) -> Array:
	var row := actions[action]
	var slot := action - 2
	var load_time: float = 0.12 if slot == 6 else row.launch * 0.45
	var sequence := [[0.0, rest, "stand", ""], [load_time, _turn(action), "stand", ""]]
	var id := "volley"
	var gather: Body
	var strike: Body
	match slot:
		5:
			id = "slam"
			gather = wind(Vector2(-16, 12), -0.10, Vector2(0.46, 1.94), Vector2(-2.34, -2.86))
			strike = on(id, 1, Vector2(57, 117), 0.24)
			arm(strike, 1, 0.88, 0.86, Vector2.ZERO, 0.29)
		6:
			gather = _leap(wind(Vector2(-28, 8), -0.14, Vector2(0.55, 1.96), Vector2(-2.35, -3.10)), 64)
			strike = on(id, 1, Vector2(14, 4), 0.07, 41)
			arm(strike, 1, 1.54, 1.48, Vector2.ZERO, -0.09)
		7:
			gather = wind(Vector2(-18, 46), -0.16, Vector2(1.02, 2.14), Vector2(-1.6, -1.60))
			strike = on(id, 1)
			arm(strike, 1, 1.54, 2.00, Vector2(3, -2), 0.21)
		8:
			id = "doll"
			gather = _hammer_up(Vector2(-44, -12))
			gather.head = -0.09
			arm(gather, 1, -2.42, -3.05, Vector2(-19, -8), -0.18)
			strike = _nail_doll()
			strike.shift(Vector2(44, 56))
			strike.head = 0.11
			# Match the hammer face with the nail projecting from the straw.
			strike.shoulder[1] += Vector2(3, -22)
	var wind_id := "doll" if slot == 8 else "guard"
	sequence.append([row.launch, gather, wind_id, "", 0.12])
	if slot in [5, 6, 8]: _lift_hammer(sequence, 2)
	sequence.append([row.impact, strike, id, "in", 0.32])
	var follow := press(strike, id, Vector2(16, 9), 0.05)
	if slot == 7: arm(follow, 1, 1.28, 0.82)
	if slot == 5: follow = then(strike, Vector2(0, -4))
	if slot == 6: follow = _leap(follow, 82)
	sequence.append([lerpf(row.impact, row.time, 0.32), follow, id, "out"])
	sequence.append([row.time, rest, "stand", ""])
	return _return_to_stand(sequence)
