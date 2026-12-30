extends RefCounted
# Gojo or Sukuna on the finished limbs of the wearer. Joints, timing and proportions stay with the class,
# so every blow, skill, reaction and ride is one whole painting.
const Body := preload("res://characters/figure/body.gd")
const Atlas := preload("res://characters/figure/part_atlas.gd")
const Classes := preload("res://characters/character_classes.gd")
const FOLDER := "res://characters/figure/forms/"
const TEACHER := "outfit_gojo"
const KING := "outfit_sukuna"
const COMPATIBLE := {
	TEACHER: [Classes.YUJI, Classes.MEGUMI],
	KING: [Classes.YUJI, Classes.MEGUMI]
}
# Neck and ground in the original painting. Its size beside the class pictures, whole and for the head alone:
# both stay within 6% of each other. Sukuna stands as tall as the class, Gojo a little taller.
const ART := {
	TEACHER: {"name": "gojo", "neck": Vector2(217, 324), "ground": Vector2(235, 923), "figure": 1.74, "size": 1.68},
	KING: {"name": "sukuna", "neck": Vector2(236, 173), "ground": Vector2(255, 516), "figure": 2.70, "size": 2.55}}
# Yuji's jackets stop short under a hood. He borrows Megumi's, which are closed up to the neck.
# Their runs share one joint template. Megumi's rounded back fits under the sleeve when the hood lifts.
# The cross turns the back to us as no move of Megumi does. Its own jacket stays, with a shade under the hood.
const JACKETS := {"run": "run", "guard": "guard", "jab": "punch", "upper": "power", "power": "power", "kick": "kick", "stand": "stand"}
const SHADE := Vector2(6, 26)
# Bending a painted limb too far tears its folds. Yuji then shows the limb of the picture closest to the pose.
const REDRAWN := ["guard", "kick"]
const UPRIGHT := 0.28 # Radians taken from the lean of a run.
const NECK_UP := Vector2(-38, -30) # The head comes back over the chest and out of the shoulders.
# Gojo runs in pictures painted over the run of each class, in the same boxes as the class's own pieces.
# Head and high collar come from there too. HOOD is how the collar stands in the picture, as in runner_skins.gd.
const RUN_HOOD := 0.19
# The pictures have a smaller head than the class and the standing figure. The collar grows along to hold the neck.
const RUN_HEAD := 1.25
const RUN_COLLAR := 1.10
const KEEP := 0.30 # The limb shown stays until another is closer by this much, in radians.
const GUARD_GIRTH := 1.12 # Yuji holds the lead shoulder further out than Megumi.
# Shoulder and sleeve of the original where it is torn.
const TEAR := [Vector2(174, 225), Vector2(148, 271)]

var id: String
var art: Dictionary
var sheet: Atlas
var parts := {}
var resting := false
var jacket := {} # Joints of the borrowed jacket.
var limbs := {} # Picture set each limb is taken from.
var _pictures := {} # Picture sets of the wearer to choose from.
var _bare := {} # Texture and tint of the wearer, to give back.

static func supports(outfit: String, class_id: StringName) -> bool:
	return not COMPATIBLE.has(outfit) or class_id in COMPATIBLE[outfit]

static func owner_class(atlas: Atlas, head: String) -> StringName:
	for key: StringName in Classes.PROFILES:
		var folder: String = Classes.PROFILES[key].get_base_dir()
		if atlas.resource_path.get_base_dir() == folder or head == folder.get_file() + "_head":
			return key
	return &""

func _init(identifier: String) -> void:
	id = identifier
	art = ART[id]
	sheet = load(FOLDER + art.name + ".tres")

func fit(source) -> void:
	var who: String = Classes.PROFILES[owner_class(source.atlas, source.set_data.art.head)].get_base_dir().get_file()
	var suit: Texture2D = load(FOLDER + "%s_%s.png" % [art.name, "stand" if source.set_data.art.head.begins_with(who) else who])
	for key: String in source.parts:
		var piece: MeshInstance2D = source.parts[key]
		_bare[key] = [piece.texture, piece.self_modulate]
		if key != "head": piece.texture = suit
	# Both runners wear the same closed jacket. Yuji's raised hood would
	# float behind its shoulder, so both use the collar painted with the head.
	var running: bool = source.set_data.art.torso == "run_torso"
	if running and id == TEACHER:
		_add_run(source, who, "collar", RUN_COLLAR)
		_add_run(source, who, "head", RUN_HEAD)
	else:
		if running or id != KING or who != "yuji": _add(source, source.parts.get("hood", source.parts.head), "collar")
		_add(source, source.parts.head, "head")
	if id == KING and not running: _add(source, source.parts.arm1, "tear")
	if who == "yuji" and not (running and id == TEACHER):
		# Standing, his red hood is painted on the jacket itself, so Sukuna keeps it.
		if JACKETS.has(source.set_data.id) and not (id == KING and source.set_data.id == "stand"): _borrow(source, JACKETS[source.set_data.id])
		elif parts.has("tear") and source.parts.has("hood"): _shade(source)
		if source.set_data.id in REDRAWN: _pictures = load("res://characters/yuji/skins.gd").all
	_add(source, source.parts.torso, "figure")
	parts.figure.material.set_shader_parameter("joint", art.ground)
	parts.figure.material.set_shader_parameter("size", art.figure)
	_show(source, false)

func _add(source, parent: MeshInstance2D, key: String) -> void:
	var layer: MeshInstance2D = source.get_script().make_layer(sheet, key)
	layer.name = "Form_" + key
	layer.material.set_shader_parameter("size", art.size)
	parent.add_child(layer)
	parts[key] = layer

func _add_run(source, who: String, key: String, growth: float) -> void:
	var layer: MeshInstance2D = source.get_script().make_layer(load(FOLDER + "gojo_run.tres"), who + "_" + key)
	layer.name = "Form_" + key
	layer.material.set_shader_parameter("size", source.set_data.scale * growth)
	source.parts.get("hood" if key == "collar" else "head").add_child(layer)
	parts[key] = layer

func _borrow(source, move: String) -> void:
	# Loaded here: these scripts build their skins from the pieces that carry this form.
	if move == "stand": jacket = load("res://characters/figure/stand.gd").of("megumi")
	else: jacket = load("res://characters/megumi/moves.gd").new().of(move)
	var layer: MeshInstance2D = source.get_script().make_layer(load(FOLDER + art.name + "_jackets.tres"), move)
	layer.name = "Form_jacket"
	var axis: Vector2 = (jacket.neck - jacket.origin).normalized()
	for key: String in ["axis_a", "axis_b"]: layer.material.set_shader_parameter(key, axis)
	layer.material.set_shader_parameter("joint", jacket.origin)
	layer.material.set_shader_parameter("size", jacket.scale)
	layer.material.set_shader_parameter("girth", jacket.torso_girth * (GUARD_GIRTH if source.set_data.id == "guard" else 1.0))
	source.parts.torso.add_child(layer)
	parts.jacket = layer

# The hood's own shape in ink, a little lower, closes the slit above the shoulder.
func _shade(source) -> void:
	var layer: MeshInstance2D = source.get_script().make_layer(source.atlas, source.set_data.art.hood)
	layer.name = "Form_shade"
	layer.texture = source.parts.hood.texture
	layer.self_modulate = Color(0.16, 0.10, 0.20)
	layer.material.set_shader_parameter("size", source.set_data.head_size)
	source.parts.torso.add_child(layer) # Over the jacket, under the arm and the hood.
	parts.shade = layer

func clear(source) -> void:
	for key: String in limbs: _draw_limb(source, key, source.set_data)
	limbs.clear()
	for key: String in _bare:
		source.parts[key].texture = _bare[key][0]
		source.parts[key].self_modulate = _bare[key][1]
	for piece: MeshInstance2D in parts.values(): piece.free()
	parts.clear()

# At rest the original painting stands whole. Any movement shows the limbs.
func _show(source, standing: bool) -> void:
	resting = standing
	var covered := parts.has("jacket")
	for key: String in source.parts:
		var hidden: bool = standing or key == "head" or (key == "hood" and parts.has("collar")) or (key == "torso" and covered)
		source.parts[key].self_modulate.a = 0.0 if hidden else _bare[key][1].a
	for key: String in parts: parts[key].visible = standing == (key == "figure")

# Gojo keeps the run of the class to the last joint. Sukuna runs upright. Only his back, arms and collar straighten:
# hips and feet stay on the stride. The share grows with the lean, so nothing jumps when the run starts or ends,
# and a pose that already stands upright is left as it is.
func posture(d: Dictionary, pose: Body) -> Body:
	if d.art.torso != "run_torso" or id == TEACHER: return pose
	var tall := Body.new()
	tall.copy(pose)
	var share := smoothstep(0.18, 0.33, pose.lean)
	var turn := UPRIGHT * share
	tall.shift(Vector2.ZERO, -turn)
	tall.collar += NECK_UP * share
	# Rotate each sleeve as a whole with the back. Arm angles run from down
	# towards the front, the opposite sign to the turn of the torso.
	for side in 2:
		tall.upper[side] += turn
		tall.lower[side] += turn
	return tall

func follow(source, pose: Body) -> void:
	var standing := _is_rest(source, pose)
	if standing != resting: _show(source, standing)
	if standing:
		var breath := 1.0 + 0.38 * (pose.head + 0.008 * sin(0.5))
		parts.figure.material.set_shader_parameter("stretch", Vector2.ONE * breath)
		return
	var d: Dictionary = source.set_data
	var head: Vector2 = source.head_at(d, pose)
	if id == TEACHER and d.art.torso == "run_torso":
		# Both turn on the points of the class: the collar on its hood, the head on its chin.
		_place("collar", d.collar, pose.collar, pose.hood - RUN_HOOD)
		_place("head", run_neck(d), head, pose.head)
		return
	_place("head", art.neck, head, pose.head)
	if parts.has("tear"): _place("tear", TEAR[0], pose.shoulder[1], source.down(TEAR[1] - TEAR[0]) - pose.upper[1])
	if parts.has("jacket"):
		_place("jacket", jacket.origin, pose.hips, pose.lean - jacket.lean)
		parts.jacket.material.set_shader_parameter("stretch", Vector2.ONE * jacket.spine * pose.spine)
	if parts.has("shade"): _place("shade", d.hood_at, pose.collar + SHADE, pose.hood - d.hood)
	if _pictures: _redraw(source, pose)
	if parts.has("collar"):
		# The collar and the head keep the distance they have in the original.
		var gap: Vector2 = ((d.chin - d.hood_at) * d.head_size).rotated(-d.hood)
		_place("collar", art.neck - gap / art.size, pose.collar, pose.hood)

# Where the class holds the head in the run picture.
static func run_neck(d: Dictionary) -> Vector2:
	return d.collar + ((d.chin - d.hood_at) * d.head_size / d.scale).rotated(RUN_HOOD - d.hood)

func _place(key: String, joint: Vector2, at: Vector2, turn: float) -> void:
	var material: ShaderMaterial = parts[key].material
	material.set_shader_parameter("joint", joint)
	material.set_shader_parameter("at", at)
	material.set_shader_parameter("turn", Vector2(turn, 0))

# A planted kick also uses the stand painting. Switch to the limbs as soon as
# a foot rises or an arm leaves the small breathing arc.
func _is_rest(source, pose: Body) -> bool:
	var d: Dictionary = source.set_data
	if d.id != "stand" or not d.has("ground") or absf(pose.lean) > 0.015: return false
	for i in 2:
		var axis: Vector2 = d.elbow[i] - d.shoulder[i]
		if absf(pose.upper[i] - atan2(axis.x, axis.y)) > 0.095: return false
		if absf(source.feet[i].y) > 1.0: return false
	return true

const JOINTS := {"arm": ["shoulder", "elbow", "wrist"], "leg": ["hip", "knee", "ankle"]}

func _redraw(source, pose: Body) -> void:
	var own: Dictionary = source.set_data
	for side in 2:
		for kind: String in JOINTS:
			var key := kind + str(side)
			var at: Array[Vector2] = []
			if kind == "arm": at = [pose.shoulder[side], source.elbow(pose, side), Vector2.ZERO]
			else: at = [pose.hip[side], source.parts[key].material.get_shader_parameter("at"), source.parts["shoe" + str(side)].material.get_shader_parameter("at")]
			if kind == "arm":
				var reach: float = own.elbow[side].distance_to(own.wrist[side]) * own.arm[side] * own.scale
				at[2] = at[1] + Vector2(sin(pose.lower[side]), cos(pose.lower[side])) * reach
			var current: String = limbs.get(key, own.id)
			var best := current
			var least := _strain(_pictures[current], kind, side, at) - KEEP
			for id: String in _pictures:
				# The trousers of the run end above the ankle: its shoe carries the sock.
				if id == "run" and kind == "leg": continue
				var strain := _strain(_pictures[id], kind, side, at)
				if strain < least:
					least = strain
					best = id
			if best != current:
				limbs[key] = best
				_draw_limb(source, key, _pictures[best])
			if limbs.has(key): _bend(source, _pictures[limbs[key]], kind, side, at)

# How far the painted limb would have to turn and bend to reach these joints.
static func _strain(d: Dictionary, kind: String, side: int, at: Array[Vector2]) -> float:
	var turns := _turns(d, kind, side, at)
	return absf(turns.x) * 0.5 + absf(turns.y)

static func _turns(d: Dictionary, kind: String, side: int, at: Array[Vector2]) -> Vector2:
	var names: Array = JOINTS[kind]
	var root: Vector2 = d[names[0]][side]
	var joint: Vector2 = d[names[1]][side]
	var end: Vector2 = d[names[2]][side]
	var first := wrapf((at[1] - at[0]).angle() - (joint - root).angle(), -PI, PI)
	var second := wrapf((at[2] - at[1]).angle() - (end - joint).angle(), -PI, PI)
	return Vector2(first, wrapf(second - first, -PI, PI))

# Puts the painting of this set on the limb. The wearer's own set gives everything back.
func _draw_limb(source, key: String, d: Dictionary) -> void:
	var kind := key.left(3)
	var side := int(key.right(1))
	var names: Array = JOINTS[kind]
	source.parts[key].mesh = _mesh_of(source, d, d.art[kind][side], source.ALL, d.get("web", []) if kind == "leg" else [])
	source._bone(key, d[names[0]][side], d[names[1]][side], d[names[2]][side], d[kind][side], d.arm_soft[side] if kind == "arm" else d.leg_soft, d[kind + "_girth"][side])
	if kind == "arm":
		if side == 1 and source.parts.has("forearm"): source.parts.forearm.mesh = _mesh_of(source, d, d.art.arm[1], d.front, [])
		source._give(key, {"end": d.wrist[side], "cuff": d.cuff[side], "hand_axis": d.hand[side].normalized(), "cut": d.cut, "palm": d.palm[side], "size": d.scale})
	else:
		source._give(key, {"size": d.scale, "root": d.hip[side], "root_blend": Vector2(d.pelvis.x, minf(d.pelvis.y, d.hip[side].distance_to(d.knee[side]) * 0.6))})

static func _mesh_of(source, d: Dictionary, picture: String, area: Rect2, web: Array) -> Mesh:
	var layer: MeshInstance2D = source.get_script().make_layer(source.atlas, picture, area, web, d.get("web_ink", Vector2.ZERO))
	var mesh := layer.mesh
	layer.free()
	return mesh

# The same joints as the class: each bone is stretched to the length it has in this pose.
func _bend(source, d: Dictionary, kind: String, side: int, at: Array[Vector2]) -> void:
	var names: Array = JOINTS[kind]
	var joint: Vector2 = d[names[1]][side]
	var lengths: Vector2 = Vector2(at[0].distance_to(at[1]) / joint.distance_to(d[names[0]][side]), at[1].distance_to(at[2]) / joint.distance_to(d[names[2]][side])) / d.scale
	var values := {"at": at[1], "turn": _turns(d, kind, side, at), "stretch": lengths}
	if kind == "arm": values.hand = Vector2(d.fist[side], source.parts["arm" + str(side)].material.get_shader_parameter("hand").y)
	else: values.root_at = at[0]
	source._give(kind + str(side), values)
