extends "res://characters/figure/fight_moves.gd"
enum { PUNCH_HIT, KNEE_HIT, KICK_HIT, DOGS, TOAD, NUE, CHARGE, RITUAL, DOMAIN, RABBITS, ELEPHANT }
const GUARD := {"origin": Vector2(530, 770), "neck": Vector2(590, 440), "lean": 0.105, "hood": 0.19,
	"shoulder": [Vector2(712, 522), Vector2(420, 465)], "elbow": [Vector2(745, 665), Vector2(248, 525)], "wrist": [Vector2(868, 607), Vector2(262, 652)], "arm_soft": [60.0, 62.0],
	"hand": [Vector2(0.45, -0.89), Vector2(0.2, 0.98)], "palm": [Vector3(905, 540, 130), Vector3(280, 715, 110)],
	"hip": [Vector2(605, 770), Vector2(450, 770)], "knee": [Vector2(858, 895), Vector2(325, 952)], "ankle": [Vector2(870, 1125), Vector2(182, 1125)],
	"ball": [Vector2(1010, 1270), Vector2(160, 1270)], "front": Rect2(0, 520, 9999, 9999), "collar": Vector2(600, 440), "chin": Vector2(700, 405), "ground": 1290.0,
	"head_size": 1.03, "arm_girth": [0.92, 0.88], "fist": [0.92, 0.95], "shoe_size": [1.12, 1.16]}

const PUNCH := {"origin": Vector2(600, 690), "neck": Vector2(655, 370), "lean": 0.095, "hood": 0.19, "scale": 1.22,
	"shoulder": [Vector2(805, 418), Vector2(505, 440)], "elbow": [Vector2(975, 398), Vector2(490, 560)], "wrist": [Vector2(1158, 376), Vector2(620, 470)], "arm_soft": [60.0, 50.0], "arm": [0.80, 0.86],
	"hand": [Vector2(1, 0), Vector2(0.5, -0.87)], "palm": [Vector3(1215, 375, 110), Vector3(655, 415, 80)],
	"hip": [Vector2(680, 695), Vector2(530, 695)], "knee": [Vector2(790, 830), Vector2(495, 840)], "ankle": [Vector2(775, 1005), Vector2(392, 985)],
	"ball": [Vector2(885, 1118), Vector2(392, 1118)], "sole": [0.0, 0.7], "toe": [0.0, 0.7], "front": Rect2(585, 340, 9999, 9999), "collar": Vector2(650, 378), "chin": Vector2(720, 343), "ground": 1137.0,
	"head_size": 1.26}

const KICK := {"origin": Vector2(385, 605), "neck": Vector2(270, 345), "lean": -0.49, "hood": 0.19, "scale": 1.15,
	"shoulder": [Vector2(365, 415), Vector2(205, 410)], "elbow": [Vector2(500, 465), Vector2(110, 500)], "wrist": [Vector2(480, 370), Vector2(180, 640)], "arm_soft": [45.0, 55.0],
	"hand": [Vector2(-0.4, -0.92), Vector2(0.6, 0.8)], "palm": [Vector3(450, 318, 80), Vector3(235, 675, 80)],
	"hip": [Vector2(405, 625), Vector2(395, 595)], "knee": [Vector2(352, 850), Vector2(735, 532)], "ankle": [Vector2(290, 1088), Vector2(1015, 505)],
	"ball": [Vector2(380, 1200), Vector2(1150, 400)], "sole": [0.0, -1.57], "front": Rect2(0, 400, 9999, 9999), "collar": Vector2(262, 340), "chin": Vector2(306, 309), "ground": 1221.0,
	"head_size": 1.36, "shoe_size": [1.12, 1.04]}

const SEAL := {"origin": Vector2(555, 750), "neck": Vector2(580, 400), "lean": 0.0, "hood": 0.19, "scale": 1.08, "bend": [1, -1],
	"shoulder": [Vector2(675, 505), Vector2(455, 455)], "elbow": [Vector2(735, 610), Vector2(615, 595)], "wrist": [Vector2(845, 525), Vector2(780, 495)], "arm_soft": [45.0, 55.0], "arm": [0.88, 0.94],
	"hand": [Vector2(1, -0.4), Vector2(0.92, -0.39)], "palm": [Vector3(840, 505, 10), Vector3(785, 493, 999)],
	"hip": [Vector2(650, 750), Vector2(465, 750)], "knee": [Vector2(930, 860), Vector2(255, 850)], "ankle": [Vector2(962, 1070), Vector2(212, 1070)],
	"ball": [Vector2(1080, 1200), Vector2(130, 1200)], "front": Rect2(560, 0, 9999, 9999), "collar": Vector2(562, 407), "chin": Vector2(651, 371), "ground": 1219.0,
	"head_size": 1.11, "shoe_size": [1.10, 1.17]}

const POWER := {"origin": Vector2(545, 815), "neck": Vector2(590, 440), "lean": 0.045, "hood": 0.19,
	"shoulder": [Vector2(728, 548), Vector2(365, 510)], "elbow": [Vector2(840, 650), Vector2(235, 610)], "wrist": [Vector2(905, 765), Vector2(158, 728)], "arm_soft": [55.0, 60.0],
	"hand": [Vector2(0.6, 0.8), Vector2(0.1, 0.99)], "palm": [Vector3(950, 812, 90), Vector3(165, 812, 90)],
	"hip": [Vector2(625, 815), Vector2(485, 815)], "knee": [Vector2(855, 985), Vector2(352, 1005)], "ankle": [Vector2(850, 1215), Vector2(172, 1215)],
	"ball": [Vector2(980, 1370), Vector2(95, 1370)], "front": Rect2(0, 620, 9999, 9999), "collar": Vector2(557, 446), "chin": Vector2(610, 403), "ground": 1390.0,
	"head_size": 1.06, "shoe_size": [1.06, 1.17]}

func _init() -> void:
	who = "megumi"
	rows = {"guard": GUARD, "punch": PUNCH, "kick": KICK, "seal": SEAL, "power": POWER}
	actions = [{"name": "đấm", "time": 0.40, "impact": 0.18}, {"name": "lên gối", "time": 0.40, "impact": 0.18, "kick": 1}, {"name": "đá", "time": 0.40, "impact": 0.18, "kick": 1},
		{"name": "ấn Ngọc Khuyển", "time": 0.40, "impact": 0.18}, {"name": "ấn Cóc", "time": 0.40, "impact": 0.18}, {"name": "ấn Nue", "time": 0.82, "impact": 0.60},
		{"name": "vận lực", "time": 0.40, "impact": 0.18}, {"name": "ấn Ma Hư La", "time": 0.40, "impact": 0.18},
		{"name": "ấn Ám Ế Đình Viên", "time": 1.20, "impact": 1.20}, {"name": "ấn Thoát Thố", "time": 0.70, "impact": 0.30},
		{"name": "ấn Mãn Tượng", "time": 1.05, "impact": 0.60}]

# The near leg folded under a raised knee, standing on the far foot.
func _folded(offset: Vector2, bend: float, foot: Vector2) -> Body:
	var pose := on("kick", 0, offset, bend)
	pose.ankle[1] = pose.hip[1] + foot
	pose.pitch[1] = 0.55
	pose.head -= 0.08
	pose.hood -= 0.09
	pose.wrist[1] = -0.15
	return pose

# After a knee or a kick the foot comes down beside the standing one before it steps back.
func _lower(course: Array) -> Array:
	var from: float = course[-2][0]
	var end: float = course[-1][0]
	var pose := painted("guard")
	pose.shift(Vector2(96, 22), 0.08)
	pose.ankle[1] = pose.hip[1] + Vector2(40, 355)
	pose.pitch[1] = 0.25
	pose.bounce = -0.68
	arm(pose, 1, -1.05, 0.68)
	course.insert(-1, [lerpf(from, end, 0.39), pose, "guard", "", 0.46])
	course[-1] = [end, idle(0.0), "guard", ""]
	return course

# Both hands meet, held low or high by the angles of the arms.
func _sign(offset: Vector2, bend: float, raise: float) -> Body:
	var pose := on("seal", 0, offset, bend)
	for side in 2:
		pose.upper[side] += raise
		pose.lower[side] += raise * 0.6
	pose.bounce = -1.2
	pose.head = -0.32 * raise + 0.55 * bend
	pose.hood += 0.20 * bend
	return pose

func _turn(action: int) -> Body:
	var draw := wind(Vector2(-15, 37), 0.06, Vector2(0.28, 2.12), Vector2(-0.65, 1.34))
	draw.ankle[0].x -= 44
	draw.ankle[1].x += 38
	draw.head = 0.085
	draw.shoulder[0] += Vector2(-17, 9)
	draw.shoulder[1] += Vector2(11, -8)
	match action:
		PUNCH_HIT:
			draw.shift(Vector2(-10, 0), -0.15)
			arm(draw, 0, -0.24, 1.96)
			arm(draw, 1, -1.18, 0.60)
		KNEE_HIT, KICK_HIT:
			draw.shift(Vector2(40, 0), 0.035)
			draw.ankle[0].x += 44
			draw.ankle[1] += Vector2(52, -32)
			arm(draw, 1, -1.08, 0.32)
		TOAD, ELEPHANT:
			draw.shift(Vector2(-6, -11), -0.08)
			draw.head -= 0.13
			arm(draw, 0, 0.68, 2.41)
		RITUAL, DOMAIN:
			draw.shift(Vector2(12, 35), 0.08)
			arm(draw, 1, -0.65, 0.96)
	return draw

func _release(rest: Body, action: int, draw: Body, seal: Body, push: Vector2) -> Array:
	return blow(rest, action, "seal", draw, seal, {"follow": push, "hold": 0.04, "swap": 0.54, "back": 0.27})

func keys(action: int, rest: Body) -> Array:
	var row := actions[action]
	var draw := _turn(action)
	match action:
		PUNCH_HIT:
			var punch := on("punch", 1)
			punch.head = -0.065
			punch.bounce = -1.3
			punch.wrist[1] = 0.09
			return blow(rest, action, "punch", draw, punch, {"follow": Vector2(20, 7), "swap": 0.41})
		KNEE_HIT:
			var knee := _folded(Vector2(46, -6), 0.42, Vector2(150, 235))
			return _lower(blow(rest, action, "kick", draw, knee, {"load": 0.45, "swap": 0.60, "follow": Vector2(5, -9)}))
		KICK_HIT:
			var fold := _folded(Vector2(18, 8), 0.16, Vector2(170, 180))
			var kick := on("kick", 0)
			kick.wrist[1] = -0.08
			kick.head = -0.06
			var course := blow(rest, action, "kick", draw, kick, {"load": 0.35, "follow": Vector2(8, 6)})
			course.insert(2, [row.impact * 0.68, fold, "kick", "", 0.85])
			return _lower(course)
		DOGS:
			return _release(rest, action, draw, _sign(Vector2.ZERO, 0.0, 0.0), Vector2(16, 5))
		TOAD:
			return _release(rest, action, draw, _sign(Vector2(8, 46), 0.08, -0.16), Vector2(6, 13))
		NUE:
			var low := _sign(Vector2(-6, 26), 0.065, -0.17)
			return [[0.0, rest, "guard", ""], [0.12, draw, "guard", "out"],
				[0.24, low, "seal", "out", 0.60], [0.44, then(low, Vector2(-8, 24), 0.05), "seal", ""],
				[row.impact, _sign(Vector2(10, -10), -0.04, 0.24), "seal", "in"],
				[0.66, _sign(Vector2(12, -14), -0.11, 0.38), "seal", "out"],
				[row.time, idle(0.0), "guard", "", 0.27]]
		RITUAL:
			var ritual := _sign(Vector2(12, 6), 0.05, 0.12)
			return blow(rest, action, "seal", draw, ritual, {"load": 0.10 / row.impact, "follow": Vector2(9, 5), "hold": 0.04, "swap": 0.54, "back": 0.27})
		DOMAIN:
			var clasp := _sign(Vector2(-15, 48), 0.16, 0.06)
			clasp.head = 0.24
			return [[0.0, rest, "guard", ""], [0.10, draw, "guard", "out"],
				[0.18, clasp, "seal", "", 0.54], [0.98, then(clasp, Vector2(0, 6)), "seal", ""],
				[row.time, idle(0.0), "guard", "", 0.38]]
		RABBITS:
			var gather := _sign(Vector2(-7, 12), -0.07, 0.16)
			_foot(gather, "seal", 1, ball(painted("guard"), "guard", 1).x)
			var open := then(gather, Vector2(20, 34), 0.14)
			open.head += 0.14
			for side in 2:
				open.upper[side] -= 0.23
				open.lower[side] -= 0.15
			return [[0.0, rest, "guard", ""], [0.09, draw, "guard", "out"],
				[0.20, gather, "seal", "", 0.42], [row.impact, open, "seal", "in"],
				[0.35, then(open, Vector2(8, 6)), "seal", "out"],
				[0.45, then(gather, Vector2(11, -8)), "seal", ""],
				[row.time, idle(0.0), "guard", "", 0.32]]
		ELEPHANT:
			var lift := _sign(Vector2(-12, 0), -0.06, 0.39)
			var drop := _sign(Vector2(27, 65), 0.23, -0.51)
			drop.head = 0.16
			var brace := then(drop, Vector2(8, 16), 0.03)
			brace.hood += 0.10
			return [[0.0, rest, "guard", ""], [0.10, draw, "guard", "out"],
				[0.18, lift, "seal", "", 0.54], [0.40, settle(then(lift, Vector2(-8, -8)), "seal"), "seal", ""],
				[row.impact, drop, "seal", "in"], [0.67, brace, "seal", "out"],
				[0.79, then(drop, Vector2(-16, -21), -0.11), "seal", ""],
				[row.time, idle(0.0), "guard", "", 0.32]]
	return surge(rest, action, "power", draw, on("power", 0))
