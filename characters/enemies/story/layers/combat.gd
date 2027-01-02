extends Sprite2D

# Full drawings are keyed to the same attack clock as the contact rig.
enum Pose { GUARD, WIND, PUNCH, LIFT, KICK, FOLD, DASH, DRIVE, SKILL }
const CELL := Vector2(512, 384)
const FLOOR := Vector2(228, 372)
const ZOOM := 1.4
# Rear sole offsets for guard, wind and dash, relative to the planted foot at impact.
const PLANT := {
	&"sukuna": Vector3(6.9, 1.9, -16.7), &"todo": Vector3(5.4, 16.9, -7.1),
	&"toji": Vector3(4.0, 22.6, 5.4), &"hanami": Vector3(-4.9, 10.8, -3.5),
	&"mahito": Vector3(4.0, 14.0, -11.0)
}
# Crown measured from FLOOR in each painted pose, before the foot correction.
const CROWN_X := {
	&"sukuna": [-2, 19, 3, -50, -61, -22, 71, 16, -11],
	&"todo": [0, 13, 2, -48, -55, -19, 63, 18, -14],
	&"toji": [9, 29, 10, -26, -36, -25, 66, 21, 69],
	&"hanami": [-4, 26, -9, -30, -36, -24, 44, 8, 36],
	&"mahito": [12, 23, -3, -33, -23, -19, 51, -2, 12]
}
const HEIGHT := [238, 220, 229, 245, 231, 240, 183, 192, 238]
var _id: StringName
var _origins: PackedFloat32Array
var _crowns: PackedVector2Array

func _init(id: StringName) -> void:
	_id = id
	var plant: Vector3 = PLANT[id]
	_origins = PackedFloat32Array([plant.x, plant.y, 29, 0, 0, 0, plant.z, 29, 0])
	for i in HEIGHT.size():
		_crowns.append(Vector2(CROWN_X[id][i], -HEIGHT[i]))
	if id == &"hanami": _crowns[Pose.SKILL].y = -186
	if id in [&"mahito", &"toji"]: _crowns[Pose.SKILL].y = -196
	texture = load("res://characters/enemies/story/layers/%s_combat.png" % id)
	hframes = 3
	vframes = texture.get_height() / int(CELL.y)
	centered = false
	offset = -FLOOR
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	scale = Vector2.ONE / ZOOM
	hide()

func fight(phase: float, kick: bool, blink: float, special: bool, time: float, kick_x: float) -> void:
	show()
	# Todo teleports to his target on the clap. The blink punch still steps into contact.
	_origins[Pose.DRIVE] = 0.0 if special else 29.0
	if blink >= 0.0:
		if blink < 0.36:
			_move(Pose.GUARD, Pose.WIND, blink / 0.36, Vector2(-7, 3))
		elif blink < 1.0:
			_move(Pose.WIND, Pose.DASH, (blink - 0.36) / 0.64, Vector2(-8, 4))
		elif blink < 2.0:
			_move(Pose.DASH, Pose.DRIVE, (blink - 1.0) ** 2, Vector2(10, 4))
		else:
			_recover(Pose.DRIVE, blink - 2.0)
	elif phase < 0.0:
		_place(Pose.GUARD, Vector2(1.5 * sin(time * 5.0), 1.1 * cos(time * 5.0)))
	elif special:
		if phase < 0.50:
			_move(Pose.GUARD, Pose.WIND, phase * 2.0, Vector2(-10, 5))
		elif phase < 1.0:
			_move(Pose.WIND, Pose.SKILL, (phase - 0.50) * 2.0, Vector2(-8, 4))
		else:
			_recover(Pose.DRIVE if _id == &"todo" else Pose.SKILL, phase - 1.0)
	elif kick:
		_origins[Pose.LIFT] = kick_x
		_origins[Pose.KICK] = kick_x
		_origins[Pose.FOLD] = kick_x
		if phase < 0.42:
			_move(Pose.GUARD, Pose.LIFT, phase / 0.42, Vector2(5, 7))
		elif phase < 1.0:
			_move(Pose.LIFT, Pose.KICK, (phase - 0.42) / 0.58, Vector2(7, -3))
		elif phase < 1.60:
			_move(Pose.KICK, Pose.FOLD, (phase - 1.0) / 0.60, Vector2(-6, 3))
		else:
			_move(Pose.FOLD, Pose.GUARD, (phase - 1.60) / 0.40, Vector2(3, 6))
	elif phase < 0.44:
		_move(Pose.GUARD, Pose.WIND, phase / 0.44, Vector2(-10, 2))
	elif phase < 1.0:
		_move(Pose.WIND, Pose.PUNCH, (phase - 0.44) / 0.56, Vector2(-8, 3))
	else:
		_recover(Pose.PUNCH, phase - 1.0)

func _recover(strike: Pose, progress: float) -> void:
	if progress < 0.60:
		_move(strike, Pose.WIND, progress / 0.60, Vector2(8, 3))
	else:
		_move(Pose.WIND, Pose.GUARD, (progress - 0.60) / 0.40, Vector2(-4, 3))

func _move(start: Pose, finish: Pose, progress: float, arc: Vector2) -> void:
	var weight := smoothstep(0.0, 1.0, progress)
	var travel := _crowns[finish] - _crowns[start]
	travel.x += _origins[finish] - _origins[start]
	# Change drawings at peak speed. Keep deep crouches within the painted proportions.
	travel = travel.clamp(Vector2(-34, -20), Vector2(34, 20))
	var displacement := arc * (4.0 * weight * (1.0 - weight))
	if weight < 0.5:
		_place(start, displacement + travel * weight)
	else:
		_place(finish, displacement - travel * (1.0 - weight))

func _place(key: Pose, displacement: Vector2) -> void:
	frame = key
	# Only the vertical basis changes, keeping the entire sole line fixed.
	var vertical := Vector2.DOWN + displacement / _crowns[key].y
	transform = Transform2D(Vector2.RIGHT / ZOOM, vertical / ZOOM, Vector2(_origins[key], 0))
