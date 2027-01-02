extends Sprite2D

# Full drawings are keyed to the same attack clock as the contact rig.
enum Pose { GUARD, WIND, PUNCH, LIFT, KICK, FOLD, DASH, DRIVE, SKILL, RUN }
const CELL := Vector2(512, 384)
const FLOOR := Vector2(228, 372)
const ZOOM := 1.4
var _id: StringName

func _init(id: StringName) -> void:
	_id = id
	texture = load("res://characters/enemies/story/layers/%s_combat.png" % id)
	hframes = 3
	vframes = texture.get_height() / int(CELL.y)
	centered = false
	offset = -FLOOR
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	scale = Vector2.ONE / ZOOM
	hide()

func sprint(phase: float, axis: Vector2, stride: float) -> void:
	var beat := fposmod(phase, 0.5)
	var key := 0 if beat < 0.14 else (1 if beat < 0.30 else 2)
	frame = Pose.RUN + key + (3 if phase >= 0.5 else 0)
	if key < 2:
		position = axis * stride * (key / 6.0 - beat)
	else:
		var flight := (beat - 0.30) / 0.20
		position = Vector2(lerpf(-10, 10, flight), -12.0 * sin(PI * flight))
	show()

func fight(phase: float, kick: bool, blink: float, special: bool, time: float) -> void:
	position = Vector2.ZERO
	if blink >= 0.0:
		if blink < 0.38: frame = Pose.GUARD
		elif blink < 1.76: frame = Pose.DASH
		elif blink < 2.44: frame = Pose.DRIVE
		else: frame = Pose.GUARD
		if frame == Pose.DASH: position.x = -12.0 + 18.0 * smoothstep(1.0, 1.76, blink)
	elif special:
		if phase < 0.25 or phase > 1.68: frame = Pose.GUARD
		elif phase < 0.74: frame = Pose.WIND
		elif _id == &"todo" and phase >= 1.0: frame = Pose.DRIVE
		else: frame = Pose.SKILL
	elif kick:
		if phase < 0.18 or phase > 1.76: frame = Pose.GUARD
		elif phase < 0.79: frame = Pose.LIFT
		elif phase < 1.33: frame = Pose.KICK
		else: frame = Pose.FOLD
	elif phase < 0.17 or phase > 1.72:
		frame = Pose.GUARD
	elif phase < 0.78 or phase >= 1.38:
		frame = Pose.WIND
	else:
		frame = Pose.PUNCH
	if frame == Pose.GUARD: position.x = sin(time * 5.0) * 1.5
	show()
