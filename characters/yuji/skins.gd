extends RefCounted
# Joints measured on each source picture. Every entry lists the far side first, then the near side.
# spine, arm, leg, fist, shoe_size and the girths bring each picture to the proportions of the run, the approved master; measure.gd compares them.
# lean, hood, sole and toe say how the part stands in the drawing, so that sets agree with each other.
const RUN := {
	"id": "run", "shoe_size": [1.1, 1.1], "origin": Vector2(520, 705), "neck": Vector2(745, 350), "lean": 0.49, "spine": 0.88,
	"shoulder": [Vector2(838, 440), Vector2(556, 362)], "elbow": [Vector2(935, 545), Vector2(400, 350)],
	"wrist": [Vector2(1030, 455), Vector2(342, 520)], "arm": [0.84, 0.84], "arm_soft": [55.0, 62.0], "fist": [1.20, 1.20],
	"cuff": [Vector2(1024, 461), Vector2(345, 512)], "hand": [Vector2(0.73, -0.69), Vector2(-0.32, 0.95)], "palm": [Vector3(1024, 461, 999), Vector3(345, 512, 999)], "cut": 14.0,
	"hip": [Vector2(520, 705), Vector2(520, 705)], "knee": [Vector2(840, 705), Vector2(840, 705)],
	"ankle": [Vector2(960, 1000), Vector2(960, 1000)], "leg": [0.74, 0.74], "leg_soft": 115.0, "pelvis": Vector2.ZERO,
	"ball": [Vector2(1078, 1093), Vector2(1078, 1093)], "sole": [-0.435, -0.435], "sock": Vector2(55, 140),
	"shoe_over": false, "front": Rect2(0, 400, 9999, 9999), "collar": Vector2(645, 368),
	"art": {"torso": "run_torso", "arm": ["run_far_arm", "run_arm"], "leg": ["run_leg", "run_leg"], "shoe": ["run_foot", "run_foot"], "hood": "hood", "head": "head"},
	"web": [Vector2(690, 770), Vector2(752, 775), Vector2(785, 810), Vector2(812, 868)], "web_ink": Vector2(600, 760),
	"far_arm": Color(0.86, 0.79, 0.84), "far_leg": Color(0.74, 0.70, 0.82)}
const GUARD := {
	"id": "guard", "arm": [0.92, 0.86], "shoe_size": [1.0, 1.08], "arm_girth": [1.0, 0.92], "fist": [0.88, 0.88], "spine": 1.13, "origin": Vector2(547, 752), "neck": Vector2(560, 440),
	"shoulder": [Vector2(725, 505), Vector2(415, 465)], "elbow": [Vector2(768, 655), Vector2(252, 505)],
	"wrist": [Vector2(875, 617), Vector2(247, 666)], "arm_soft": [60.0, 62.0],
	"hand": [Vector2(0.86, -0.51), Vector2(0.396, 0.918)], "palm": [Vector3(905, 520, 130), Vector3(262, 715, 110)],
	"hip": [Vector2(625, 760), Vector2(470, 745)], "knee": [Vector2(820, 900), Vector2(356, 950)],
	"ankle": [Vector2(890, 1130), Vector2(195, 1120)], "ball": [Vector2(1040, 1290), Vector2(205, 1290)],
	"front": Rect2(0, 520, 9999, 9999), "collar": HOOD, "ground": 1298.0,
	"art": {"torso": "guard_torso", "arm": ["guard_far_arm", "guard_arm"], "leg": ["guard_far_leg", "guard_leg"], "shoe": ["guard_far_shoe", "guard_shoe"], "hood": "hood", "head": "head"}}
const CROSS := {
	"id": "cross", "arm_girth": [1.0, 0.92], "leg_girth": [0.95, 1.06], "shoe_size": [1.05, 1.10], "leg": [1.01, 0.99], "fist": [1.06, 0.76], "arm": [0.95, 0.69], "spine": 1.03, "scale": 0.95, "head_size": 0.93, "origin": Vector2(735, 815), "neck": Vector2(830, 480), "lean": 0.27, "hood": 0.08,
	"shoulder": [Vector2(900, 560), Vector2(760, 545)], "elbow": [Vector2(1080, 575), Vector2(1020, 590)],
	"wrist": [Vector2(1123, 484), Vector2(1318, 525)], "arm_soft": [50.0, 70.0],
	"hand": [Vector2(0.09, -0.996), Vector2(0.98, -0.2)], "palm": [Vector3(1130, 400, 120), Vector3(1415, 520, 125)],
	"hip": [Vector2(830, 830), Vector2(650, 850)], "knee": [Vector2(1060, 920), Vector2(448, 1000)],
	"ankle": [Vector2(1143, 1150), Vector2(225, 1115)], "ball": [Vector2(1270, 1285), Vector2(150, 1290)],
	"sole": [0.0, 1.05], "toe": [0.0, 1.05], "sock": Vector2(10, 60), "shoe_over": false,
	"front": Rect2(1030, 0, 9999, 9999), "collar": Vector2(695, 472), "chin": Vector2(834, 409), "ground": 1309.0, "art": "cross"}
const JAB := {
	"id": "jab", "leg_girth": [1.06, 1.03], "shoe_size": [1.08, 1.15], "fist": [0.97, 0.97], "arm": [0.76, 0.80], "spine": 0.93, "head_size": 1.04, "origin": Vector2(690, 795), "neck": Vector2(720, 460), "lean": 0.08,
	"shoulder": [Vector2(880, 478), Vector2(590, 485)], "elbow": [Vector2(1100, 455), Vector2(560, 655)],
	"wrist": [Vector2(1335, 422), Vector2(732, 540)], "arm_soft": [70.0, 55.0], "leg": [1.21, 1.27],
	"hand": [Vector2(1, -0.03), Vector2(0.60, -0.80)], "palm": [Vector3(1405, 430, 100), Vector3(765, 482, 92)],
	"hip": [Vector2(770, 810), Vector2(610, 800)], "knee": [Vector2(905, 920), Vector2(570, 965)],
	"ankle": [Vector2(890, 1135), Vector2(445, 1115)], "ball": [Vector2(1010, 1280), Vector2(412, 1285)],
	"sole": [0.0, 0.96], "toe": [0.0, 0.96], "sock": Vector2(10, 60), "shoe_over": false,
	"front": Rect2(668, 400, 9999, 9999), "collar": Vector2(659, 439), "chin": Vector2(784, 381), "ground": 1303.0, "art": "jab"}
const UPPER := {
	"id": "upper", "band": [Rect2(0, 0, 9999, 9999), Rect2(300, 608, 78, 110)], "leg_girth": [0.97, 1.12], "arm_girth": [1.26, 1.0], "shoe_size": [1.04, 1.18], "leg": [1.13, 0.98], "fist": [0.98, 0.98], "arm": [0.82, 0.95], "spine": 1.05, "head_size": 1.043, "origin": Vector2(555, 755), "neck": Vector2(530, 440), "lean": -0.10,
	"shoulder": [Vector2(668, 480), Vector2(355, 485)], "elbow": [Vector2(826, 480), Vector2(240, 635)],
	"wrist": [Vector2(922, 258), Vector2(347, 645)], "arm_soft": [60.0, 45.0],
	"hand": [Vector2(0.36, -0.93), Vector2(0.99, -0.1)], "palm": [Vector3(940, 190, 105), Vector3(405, 632, 78)],
	"hip": [Vector2(620, 765), Vector2(500, 770)], "knee": [Vector2(750, 890), Vector2(320, 978)],
	"ankle": [Vector2(757, 1125), Vector2(162, 1110)], "ball": [Vector2(870, 1285), Vector2(85, 1285)],
	"sole": [0.0, 1.3], "toe": [0.0, 1.3], "sock": Vector2(10, 60), "shoe_over": false,
	"front": Rect2(0, 560, 9999, 9999), "collar": Vector2(394, 423), "chin": Vector2(518, 367), "ground": 1304.0, "art": "upper"}
const POWER := {
	"id": "power", "leg_soft": 140.0, "leg_girth": [1.0, 1.07], "arm_girth": [1.20, 1.20], "shoe_size": [1.06, 1.15], "fist": [0.96, 0.95], "arm": [1.02, 0.95], "spine": 1.00, "head_size": 1.045, "origin": Vector2(510, 765), "neck": Vector2(500, 440),
	"shoulder": [Vector2(690, 500), Vector2(325, 475)], "elbow": [Vector2(785, 595), Vector2(195, 580)],
	"wrist": [Vector2(850, 697), Vector2(127, 695)], "arm_soft": [55.0, 60.0], "leg": [1.07, 1.10],
	"hand": [Vector2(0.55, 0.83), Vector2(0.15, 0.99)], "palm": [Vector3(888, 752, 100), Vector3(143, 765, 96)],
	"hip": [Vector2(585, 790), Vector2(430, 790)], "knee": [Vector2(765, 905), Vector2(285, 990)],
	"ankle": [Vector2(800, 1130), Vector2(165, 1125)], "ball": [Vector2(900, 1280), Vector2(125, 1285)],
	"front": Rect2(0, 560, 9999, 9999), "collar": Vector2(411, 427), "chin": Vector2(535, 369), "ground": 1302.0, "art": "power"}
# Side view. The near shoe is painted off the ground. Match limb lengths to RUN.
const KICK := {
	"id": "kick", "art": "kick", "origin": Vector2(385, 605), "neck": Vector2(270, 345), "lean": -0.49, "hood": 0.19, "scale": 1.15,
	"spine": 1.1842661, "head_size": 1.28, "collar": Vector2(273, 358), "chin": Vector2(325, 319), "front": Rect2(0, 400, 9999, 9999),
	"shoulder": [Vector2(365, 415), Vector2(205, 410)], "elbow": [Vector2(488, 477), Vector2(110, 500)], "wrist": [Vector2(480, 370), Vector2(180, 640)],
	"arm": [0.81619103, 0.85420093], "arm_soft": [45.0, 55.0], "arm_girth": [1.0, 0.96], "fist": [1.17, 1.0],
	"hand": [Vector2(-0.4, -0.92), Vector2(0.6, 0.8)], "palm": [Vector3(450, 318, 80), Vector3(235, 675, 80)],
	"hip": [Vector2(405, 625), Vector2(395, 595)], "knee": [Vector2(350, 856), Vector2(703, 534)], "ankle": [Vector2(290, 1088), Vector2(1015, 505)],
	"leg": [0.86114378, 0.65491081], "leg_girth": [1.14, 1.07], "shoe_size": [1.17, 1.05],
	"ball": [Vector2(384, 1221), Vector2(1145, 400)], "sole": [0.0, -1.57], "ground": 1221.0}
const COMMON := {
	"band": [Rect2(0, 0, 9999, 9999), Rect2(0, 0, 9999, 9999)], # Where the red cuff may go.
	"scale": 1.0, "head_size": 1.0, "lean": 0.0, "hood": 0.0, "spine": 1.0, "arm": [1.0, 1.0], "fist": [1.0, 1.0], "cut": 8.0, "leg": [1.0, 1.0], "arm_girth": [1.0, 1.0], "leg_girth": [1.0, 1.0], "leg_soft": 90.0, "pelvis": Vector2(-20, 130),
	"sole": [0.0, 0.0], "toe": [0.0, 0.0], "shoe_size": [1.0, 1.0], "sock": Vector2(400, 500), "shoe_over": true, "chin": CHIN, "hood_at": HOOD,
	"far_arm": Color.WHITE, "far_leg": Color.WHITE}
# Guard and run share the head and the hood of the guard picture.
const HOOD := Vector2(500, 456)
const CHIN := Vector2(630, 395)
const SETS: Array[StringName] = [&"guard", &"run", &"jab", &"cross", &"upper", &"power", &"kick"]
static var all := {}

const WIDTHS := {
	"yuji": {"torso": 1.055, "arms": 1.09, "legs": 1.045},
	"megumi": {"torso": 1.07, "arms": 1.10, "legs": 1.05}}

# Scale across each bone once, keeping the original joints and reach.
static func fit_widths(d: Dictionary, who: String) -> void:
	if not WIDTHS.has(who) or d.has("torso_girth"): return
	var width: Dictionary = WIDTHS[who]
	d.torso_girth = width.torso
	d.arm_girth = [d.arm_girth[0] * width.arms, d.arm_girth[1] * width.arms]
	d.leg_girth = [d.leg_girth[0] * width.legs, d.leg_girth[1] * width.legs]

static func of(id: String) -> Dictionary:
	if all.is_empty():
		for data: Dictionary in [GUARD, RUN, JAB, CROSS, UPPER, POWER, KICK]:
			var full := COMMON.duplicate()
			full.merge(data, true)
			if data.has("chin"): full.hood_at = data.collar
			if not data.has("cuff"): full.cuff = data.wrist
			if data.art is String:
				var a: String = data.art
				full.art = {"torso": a + "_torso", "arm": [a + "_far_arm", a + "_arm"], "leg": [a + "_far_leg", a + "_leg"], "shoe": [a + "_far_shoe", a + "_shoe"], "hood": a + "_hood", "head": a + "_head"}
			fit_widths(full, "yuji")
			all[data.id] = full
	return all[id]

# Every piece the sets need from the atlas.
static func parts() -> Array:
	var found := {}
	for id in SETS:
		for part: Variant in of(id).art.values():
			for piece: String in (part if part is Array else [part]): found[StringName(piece)] = true
	return found.keys()
