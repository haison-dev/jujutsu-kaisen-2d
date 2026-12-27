extends RefCounted
# Joints of the run pictures of the other characters. Every limb is brought to the lengths of Yuji's run, the approved master,
# so all of them share his stride. Entries list the far side first, then the near side.
const Pieces := preload("res://characters/figure/pieces.gd")
const Master := preload("res://characters/yuji/skins.gd")
const COMMON := {"hood": 0.19, "art": {"torso": "run_torso", "arm": ["run_far_arm", "run_arm"], "leg": ["run_leg", "run_leg"], "shoe": ["run_foot", "run_foot"], "hood": "run_hood", "head": "run_head"}}
# Painted over Yuji's run: every joint is his, moved with the picture.
const MEGUMI := {"id": "megumi", "zoom": 1.0085, "move": Vector2(14.5, 25.5), "collar": Vector2(700, 372), "chin": Vector2(815, 352), "head_size": 1.09,
	"web_ink": Vector2(619, 792)}
const NOBARA := {"id": "nobara", "origin": Vector2(590, 700), "neck": Vector2(752, 345), "lean": 0.43, "spine": 0.93,
	"shoulder": [Vector2(868, 455), Vector2(625, 345)], "elbow": [Vector2(972, 548), Vector2(405, 335)], "wrist": [Vector2(1062, 462), Vector2(328, 505)],
	"cuff": [Vector2(1066, 457), Vector2(327, 508)], "hand": [Vector2(0.72, -0.69), Vector2(-0.25, 0.97)], "palm": [Vector3(1064, 433, 999), Vector3(327, 508, 999)],
	"arm": [0.865, 0.70], "arm_girth": [0.90, 0.90], "fist": [0.98, 0.98], "arm_soft": [50.0, 55.0],
	"hip": [Vector2(590, 700), Vector2(590, 700)], "knee": [Vector2(908, 708), Vector2(908, 708)], "ankle": [Vector2(1017, 1018), Vector2(1017, 1018)],
	"ball": [Vector2(1130, 1100), Vector2(1130, 1100)], "sole": [-0.37, -0.37], "shoe_size": [1.1, 1.1], "leg": [0.76, 0.76], "leg_girth": [0.95, 0.95], "leg_soft": 75.0, "shoe_over": true,
	"collar": Vector2(775, 350), "chin": Vector2(850, 330), "head_size": 1.15, "front": Rect2(0, 0, 500, 9999),
	"web": [], "far_arm": Color(0.86, 0.80, 0.84), "far_leg": Color(0.74, 0.72, 0.80),
	"skirt": {"waist": Vector2(620, 625), "size": 0.92, "front": Vector2(690, 640), "thighs": Vector2(0.02, 2.6)}}
const PANDA := {"id": "panda", "scale": 0.84, "origin": Vector2(620, 780), "neck": Vector2(745, 330), "lean": 0.30, "spine": 0.95,
	"shoulder": [Vector2(905, 500), Vector2(590, 318)], "elbow": [Vector2(1000, 580), Vector2(330, 362)], "wrist": [Vector2(1080, 525), Vector2(275, 480)],
	"cuff": [Vector2(1080, 525), Vector2(275, 480)], "hand": [Vector2(0.50, -0.87), Vector2(-0.1, 1.0)], "palm": [Vector3(1080, 525, 999), Vector3(275, 480, 999)],
	"arm": [1.15, 0.85], "arm_girth": [0.88, 0.86], "fist": [0.85, 0.85], "arm_soft": [55.0, 90.0],
	"hip": [Vector2(620, 780), Vector2(620, 780)], "knee": [Vector2(880, 800), Vector2(880, 800)], "ankle": [Vector2(948, 1025), Vector2(948, 1025)],
	"ball": [Vector2(1105, 1105), Vector2(1105, 1105)], "sole": [-0.38, -0.38], "shoe_size": [1.13, 1.13], "leg": [1.13, 1.13], "leg_girth": [1.13, 1.13], "leg_soft": 110.0, "sock": Vector2(-75, 40), "shoe_over": true,
	"collar": Vector2(775, 345), "chin": Vector2(800, 350), "head_size": 1.12, "front": Rect2(0, 0, 440, 9999), "near_leg_over": true, "toe_soft": 0.3, "bend_axis": Vector2(-0.65, -0.76),
	"web": [Vector2(712, 890), Vector2(765, 860), Vector2(775, 910), Vector2(752, 940)], "web_ink": Vector2(700, 860), "far_arm": Color(0.80, 0.78, 0.84), "far_leg": Color(0.76, 0.74, 0.82)}
const POINTS := ["origin", "neck", "collar", "shoulder", "elbow", "wrist", "cuff", "hip", "knee", "ankle", "ball", "web", "web_ink"]

static func of(id: String) -> Dictionary:
	var row: Dictionary = {"megumi": MEGUMI, "nobara": NOBARA, "panda": PANDA}[id]
	var d := Master.of("run").duplicate(true)
	if row.has("zoom"):
		for key: String in POINTS:
			if d[key] is Array: for i in d[key].size(): d[key][i] = d[key][i] * row.zoom + row.move
			else: d[key] = d[key] * row.zoom + row.move
		d.scale = 1.0 / row.zoom
		d.front.position = d.front.position * row.zoom + row.move
	d.merge(COMMON, true)
	d.merge(row, true)
	d.hood_at = d.collar
	return d

# Yuji's running pose on the joints of another character: the shoulders ride on this trunk with his swing,
# and the ankle is set so that the ball of this foot lands where his does.
static func fit(d: Dictionary, pose: RefCounted) -> void:
	var master := Master.of("run")
	pose.collar = Pieces.trunk(d, pose, d.collar)
	for side in 2:
		pose.shoulder[side] += Pieces.trunk(d, pose, d.shoulder[side]) - Pieces.trunk(master, pose, master.shoulder[side])
		var his: Vector2 = ((master.ball[side] - master.ankle[side]) * master.shoe_size[side]).rotated(pose.pitch[side] - master.sole[side])
		var own: Vector2 = ((d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale).rotated(pose.pitch[side] - d.sole[side])
		pose.ankle[side] += his - own
	# Straight up or down the map a foot can land below the reach of this leg. The hips sink as in Yuji's run.
	var drop := 0.0
	for side in 2:
		var full: float = (d.hip[side].distance_to(d.knee[side]) + d.knee[side].distance_to(d.ankle[side])) * d.leg[side] * d.scale - 0.6
		var gap: Vector2 = pose.ankle[side] - pose.hip[side]
		if gap.length() > full: drop = maxf(drop, gap.y - sqrt(maxf(0.0, full * full - gap.x * gap.x)))
	if drop > 0.0: pose.shift(Vector2(0, drop))
