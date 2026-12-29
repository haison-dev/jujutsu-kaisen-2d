extends RefCounted
# Joints of the run pictures of the other characters. Every limb is brought to the lengths of Yuji's run, the approved master,
# so all of them share his stride. Entries list the far side first, then the near side.
const Pieces := preload("res://characters/figure/pieces.gd")
const Master := preload("res://characters/yuji/skins.gd")
const COMMON := {"hood": 0.19, "art": {"torso": "run_torso", "arm": ["run_far_arm", "run_arm"], "leg": ["run_leg", "run_leg"], "shoe": ["run_foot", "run_foot"], "hood": "run_hood", "head": "run_head"}}
# Painted over Yuji's run: every joint is his, moved with the picture.
const MEGUMI := preload("res://characters/megumi/run_skin.gd").JOINTS
const NOBARA := preload("res://characters/nobara/run_skin.gd").JOINTS
const PANDA := preload("res://characters/panda/run_skin.gd").JOINTS
const POINTS := ["origin", "neck", "collar", "shoulder", "elbow", "wrist", "cuff", "hip", "knee", "ankle", "ball", "web", "web_ink"]

static func of(id: String) -> Dictionary:
	var row: Dictionary = {"megumi": MEGUMI, "nobara": NOBARA, "panda": PANDA}[id]
	# Share the joint template before Yuji's costume widths are applied.
	var d := Master.COMMON.duplicate(true)
	d.merge(Master.RUN.duplicate(true), true)
	if row.has("zoom"):
		for key: String in POINTS:
			if d[key] is Array: for i in d[key].size(): d[key][i] = d[key][i] * row.zoom + row.move
			else: d[key] = d[key] * row.zoom + row.move
		d.scale = 1.0 / row.zoom
		d.front.position = d.front.position * row.zoom + row.move
	d.merge(COMMON, true)
	d.merge(row, true)
	d.hood_at = d.collar
	Master.fit_widths(d, id)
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
