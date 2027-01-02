extends RefCounted
# Positions in the original left-facing sheets, at half size. Each arm is
# shoulder, elbow and wrist. The shoulder identifies the source cell.
const BASE := preload("res://characters/yuji/skins.gd")
# Shoulder, elbow and wrist in the local crop, followed by its packing scale.
const INNER_ARM := {
	&"todo": [Vector2(175, 163), Vector2(297, 386), Vector2(526, 289), 0.52, Rect2i(0, 0, 768, 512)],
	&"toji": [Vector2(183, 154), Vector2(290, 390), Vector2(521, 287), 0.46, Rect2i(768, 0, 768, 512)],
	&"hanami": [Vector2(177, 161), Vector2(302, 389), Vector2(531, 290), 0.48, Rect2i(0, 512, 768, 512)],
	&"mahito": [Vector2(163, 149), Vector2(277, 402), Vector2(529, 285), 0.41, Rect2i(768, 512, 768, 512)]
}
const SHAPES := {
	&"sukuna": {
		"head_size": 0.96, "spine": 1.02, "leg_extension": 2.0,
		"root": [131, 157, 257], "neck": [133, 86], "sockets": [103, 118, 163, 114],
		"stand": [655, 109, 678, 120, 669, 144], "rest_wrist": 0.13, "rest_near_wrist": -0.25,
		"far": [102, 126, 89, 139, 78, 117], "near": [413, 112, 437, 126, 437, 146],
		"cast": [341, 378, 313, 365, 282, 361], "leg": [116, 174, 104, 200, 105, 225, 85, 255],
		"stance": [14, 31, 7], "stride": 160.0, "lift": 21.0, "sway": 0.36},
	&"todo": {
		"head_size": 0.88, "spine": 1.06, "leg_extension": 9.0,
		"root": [124, 154, 254], "neck": [128, 91], "sockets": [95, 125, 153, 104],
		"stand": [661, 101, 693, 116, 693, 141], "rest_wrist": 0.22,
		"far": [91, 126, 73, 141, 62, 117], "near": [405, 93, 439, 119, 444, 147],
		"cast": [325, 362, 296, 361, 263, 360], "leg": [111, 174, 92, 202, 96, 231, 74, 253],
		"stance": [15, 37, 6], "stride": 178.0, "lift": 24.0, "sway": 0.46},
	&"toji": {
		"head_size": 0.84, "spine": 1.08, "leg_extension": 11.0,
		"root": [135, 154, 251], "neck": [127, 91], "sockets": [101, 129, 165, 120],
		"stand": [592, 392, 574, 417, 559, 435], "rest_wrist": -0.42,
		"far": [103, 132, 94, 140, 86, 129], "near": [423, 112, 443, 132, 445, 154],
		"cast": [332, 375, 312, 375, 299, 371], "leg": [119, 175, 103, 204, 104, 229, 82, 249],
		"stance": [15, 34, 6], "stride": 172.0, "lift": 25.0, "sway": 0.39},
	&"hanami": {
		"head_size": 0.94, "spine": 1.02, "leg_extension": 5.0,
		"root": [123, 144, 246], "neck": [119, 79], "sockets": [90, 116, 163, 101],
		"stand": [686, 96, 697, 113, 694, 129], "rest_wrist": 0.07,
		"far": [88, 116, 72, 129, 58, 109], "near": [164, 101, 186, 130, 182, 157],
		"cast": [338, 355, 312, 357, 283, 355], "leg": [101, 170, 83, 196, 82, 222, 57, 244],
		"stance": [19, 40, 6], "stride": 184.0, "lift": 21.0, "sway": 0.34},
	&"mahito": {
		"head_size": 0.82, "spine": 1.07, "leg_extension": 14.0,
		"root": [128, 165, 250], "neck": [128, 96], "sockets": [96, 135, 157, 113],
		"far": [348, 136, 345, 141, 341, 133], "near": [158, 112, 163, 143, 161, 165],
		"cast": [338, 385, 316, 383, 288, 383], "leg": [115, 177, 114, 204, 114, 230, 100, 248],
		"stance": [10, 20, 3], "stride": 136.0, "lift": 19.0, "sway": 0.51}
}

static func point(row: Array, i := 0, origin := 256, top := 0) -> Vector2:
	return Vector2(origin - row[i], row[i + 1] - top) * 4.0

static func _arm_point(row: Array, i: int) -> Vector2:
	var left := floori(row[0] / 256.0) * 256
	var top := floori(row[1] / 256.0) * 256
	return point(row, i, left + 256, top)

static func build(id: StringName, pose: String) -> Dictionary:
	var r: Dictionary = SHAPES[id]
	var d: Dictionary = BASE.COMMON.duplicate(true)
	var key := String(id) + "_"
	d.id = key + pose
	var far := "cast" if pose == "release" else "far"
	if pose == "stand": far = "stand"
	d.scale = 0.25
	d.head_size = d.scale * r.head_size
	d.spine = r.spine
	d.origin = point(r.root)
	d.neck = point(r.neck)
	d.chin = d.neck
	d.hood_at = d.neck
	d.floor_y = r.root[2] * 4.0
	d.art = {"head": key + "head", "torso": key + "body", "arm": [key + far, key + "near"],
		"leg": [key + "leg", key + "leg"], "shoe": [key + "shoe", key + "shoe"]}
	d.far_leg = Color(0.78, 0.76, 0.82)
	d.far_arm = Color(0.95, 0.93, 0.96)
	d.shoe_over = false
	d.pelvis = Vector2(-30, 49)
	d.leg_soft = 65.0
	d.sock = Vector2(10, 62)
	d.arm_soft = [37.0, 45.0]
	var arm: Array = r.get(far, r.near)
	for i in 3:
		d[["shoulder", "elbow", "wrist"][i]] = [_arm_point(arm, i * 2), _arm_point(r.near, i * 2)]
	d.hand = [d.wrist[0] - d.elbow[0], d.wrist[1] - d.elbow[1]]
	d.cuff = d.wrist
	d.palm = [Vector3(d.wrist[0].x, d.wrist[0].y, 125), Vector3(d.wrist[1].x, d.wrist[1].y, 95)]
	# Keep the whole fist and Toji's blade rigid across the wrist turn.
	if pose == "stand" or (id == &"toji" and pose == "guard"): d.palm[0].z = 310.0
	for i in 4:
		var p := point(r.leg, i * 2)
		d[["hip", "knee", "ankle", "ball"][i]] = [p, p]
	# A little reserve lets the supporting knee straighten without pulling its toe off the ground.
	var leg: float = d.hip[0].distance_to(d.knee[0]) + d.knee[0].distance_to(d.ankle[0])
	d.leg = [1.0, 1.0]
	d.leg_length = r.leg[5] - r.leg[1] + r.stance[2] + r.leg_extension
	var factor: float = d.leg_length / (leg * d.scale)
	d.leg.fill(factor)
	return d

static func run(scale: float) -> Dictionary:
	var d := BASE.of("run").duplicate(true)
	d.art.leg[0] = "run_far_leg"
	d.art.shoe[0] = "run_far_foot"
	d.scale = scale
	d.head_size = scale * 1.08
	return d

static func sprint(id: StringName, scale: float) -> Dictionary:
	var d := build(id, "stand")
	d.id = String(id) + "_run"
	var arm: Array = INNER_ARM[id]
	d.art.arm[0] = String(id) + "_run_far"
	for i in 3:
		d[["shoulder", "elbow", "wrist"][i]][0] = arm[i] * arm[3]
	d.palm[0] = Vector3(d.wrist[0].x, d.wrist[0].y, 480)
	d.hand[0] = d.wrist[0] - d.elbow[0]
	d.spine *= 1.05
	d.arm_soft = [38.0, 54.0]
	d.arm_girth[0] = 1.22 if id in [&"todo", &"hanami"] else 1.08
	d.fist[0] = 1.12 if id in [&"todo", &"hanami"] else 1.04
	var length: float = BASE.RUN.hip[0].distance_to(BASE.RUN.knee[0]) + BASE.RUN.knee[0].distance_to(BASE.RUN.ankle[0])
	d.leg.fill(length * BASE.RUN.leg[0] * scale * d.leg[0] / d.leg_length)
	d.leg_soft = 85.0
	d.pelvis = Vector2.ZERO
	if id == &"toji":
		# Bind the top of the trousers to the belt, keeping the same stride length.
		var hip: Vector2 = d.hip[0] + Vector2(8, -48)
		var span: float = hip.distance_to(d.knee[0]) + d.knee[0].distance_to(d.ankle[0])
		d.hip.fill(hip)
		d.leg.fill(length * BASE.RUN.leg[0] * scale / (span * d.scale))
	d.far_leg = Color(0.74, 0.70, 0.82)
	d.far_arm = Color(0.84, 0.8, 0.86)
	return d
