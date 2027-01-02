extends Node2D

const Body := preload("res://characters/figure/body.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const Skins := preload("res://characters/enemies/story/layers/skins.gd")
const ARM_KEYS := ["shoulder", "elbow", "wrist", "hand", "palm", "arm_soft", "arm_girth", "fist"]

# The marker identifies the beat for hit effects. The meshes move continuously across it.
enum Pose { GUARD, WIND, PUNCH, LIFT, KICK, FOLD, DASH, DRIVE, SKILL }
var frame := Pose.GUARD
var guard: Pieces
var fists: Pieces
var release: Pieces
var clap: Pieces
var tip := Vector2.ZERO
var wind := 0.0
var hit := 0.0
var lift := 0.0
var dash := 0.0
var _id: StringName

func _init(id: StringName, runner: Pieces, sheet: Pieces.Atlas) -> void:
	_id = id
	# Reuse the closed inner fist from the run. Sukuna's casting hand points up.
	var drawing := Skins.build(id, "stand")
	drawing.id = String(id) + "_combat"
	if id != &"sukuna":
		var sleeve := runner.set_data
		drawing.art.arm[0] = sleeve.art.arm[0]
		for key: String in ARM_KEYS:
			drawing[key][0] = sleeve[key][0]
	fists = Pieces.new(drawing, sheet)
	guard = fists
	if id == &"sukuna":
		guard = Pieces.new(Skins.build(id, "guard"), sheet)
		add_child(fists)
		fists.hide()
	var cast := Skins.build(id, "release")
	if id in [&"toji", &"mahito"]: cast.palm[0].z = 600.0
	release = Pieces.new(cast, sheet)
	match id:
		&"mahito": _bind_blade()
		&"toji": tip = Vector2(1188, 456)
		&"todo":
			var palms := Skins.build(id, "guard")
			palms.palm[0].z = 245.0
			palms.cut = 24.0
			palms.art.arm[1] = palms.art.arm[0]
			for key: String in ARM_KEYS: palms[key][1] = palms[key][0]
			clap = Pieces.new(palms, sheet)
			add_child(clap)
			clap.hide()
	add_child(guard)
	add_child(release)
	guard.hide()
	release.hide()
	hide()

func _bind_blade() -> void:
	# Map the transformed forearm from the painted strike onto the same elbow and wrist.
	var blade := Pieces.Atlas.new()
	blade.texture = preload("res://characters/enemies/story/layers/mahito_combat.png")
	blade.zoom = 1.0 / 3.0
	var elbow := Vector2i(1386, 975)
	var origin := Vector2i(1338, 914)
	var joint := Vector2i(release.set_data.elbow[0])
	blade.boxes[&"mahito_blade"] = Rect2i(joint + (origin - elbow) * 3, Vector2i(194, 122) * 3)
	blade.spots[&"mahito_blade"] = origin
	tip = Vector2(joint + (Vector2i(1523, 1018) - elbow) * 3)
	var layer := Pieces.make_layer(blade, "mahito_blade")
	release.parts.arm0.mesh = layer.mesh
	release.parts.arm0.texture = layer.texture
	layer.free()

func fight(phase: float, kick: bool, blink: float, special: bool) -> void:
	wind = smoothstep(0.0, 0.47, phase) * (1.0 - smoothstep(0.47, 1.0, phase))
	hit = smoothstep(0.41, 1.0, phase) * (1.0 - smoothstep(1.05, 1.86, phase))
	lift = 0.0
	dash = 0.0
	frame = Pose.GUARD
	if blink >= 0.0:
		dash = smoothstep(0.0, 1.0, blink) * (1.0 - smoothstep(1.06, 1.95, blink))
		hit = smoothstep(0.22, 1.0, phase) * (1.0 - smoothstep(1.05, 1.86, phase))
		wind = dash
		if blink < 1.6: frame = Pose.DASH
		elif hit > 0.34: frame = Pose.DRIVE
	elif special:
		wind = smoothstep(0.0, 0.68, phase) * (1.0 - smoothstep(0.75, 1.0, phase))
		hit = smoothstep(0.75, 1.0, phase) * (1.0 - smoothstep(1.04, 2.0, phase))
		if wind > 0.14: frame = Pose.WIND
		if hit >= 0.5: frame = Pose.DRIVE if _id == &"todo" and phase >= 1.0 else Pose.SKILL
	elif kick:
		lift = smoothstep(0.0, 0.71, phase) * (1.0 - smoothstep(1.36, 2.0, phase))
		hit = smoothstep(0.68, 1.0, phase) * (1.0 - smoothstep(1.05, 1.58, phase))
		if lift > 0.1: frame = Pose.LIFT if phase < 1.0 else Pose.FOLD
		if hit >= 0.5: frame = Pose.KICK
	elif hit >= 0.5:
		frame = Pose.PUNCH
	elif wind > 0.1:
		frame = Pose.WIND

func arms(pose: Body, ready: float, beat: float, phase: float, special: bool, kick: bool) -> void:
	# Rotate from the shoulder first. The wrist unfolds late and recovers ahead of the elbow.
	pose.upper[0] = lerpf(0.27, 0.52 + 0.085 * beat, ready)
	pose.lower[0] = lerpf(0.28, 2.63 - 0.084 * beat, ready)
	pose.upper[1] = lerpf(-0.29, 0.24 - 0.075 * beat, ready)
	pose.lower[1] = lerpf(0.04, 2.36 + 0.11 * beat, ready)
	if _id == &"sukuna" and (special or phase < 0.0):
		_dismantle(pose, ready, phase)
	elif special:
		_cast(pose, phase)
	elif kick:
		pose.upper[0] += 0.36 * lift - 0.26 * hit
		pose.lower[0] += 0.18 * lift - 0.21 * hit
		pose.upper[1] -= 0.13 * lift + 0.84 * hit
		pose.lower[1] += 0.15 * lift - 1.36 * hit
	else:
		pose.shoulder[1] += Vector2(18, 5) * hit
		pose.upper[1] = lerpf(pose.upper[1] - 0.96 * wind - 0.46 * dash, 1.42, hit)
		pose.lower[1] = lerpf(pose.lower[1] - 1.08 * wind - 1.92 * dash, 1.72, hit)
		pose.upper[0] -= 1.26 * hit + 1.58 * dash
		pose.lower[0] -= 0.78 * hit + 3.17 * dash
		if _id == &"toji": pose.wrist[0] += 1.28 * dash

func _dismantle(pose: Body, ready: float, phase: float) -> void:
	var reach := 1.80 - 0.52 * smoothstep(1.0, 1.48, phase)
	pose.head -= 0.10 * wind
	pose.shoulder[0].x -= 6.0 * ready
	pose.upper[0] = lerpf(0.27, lerpf(0.78 + 0.12 * wind, reach + 0.29, hit), ready)
	pose.lower[0] = lerpf(0.28, lerpf(2.68 - 0.12 * wind, reach, hit), ready)
	pose.upper[1] = lerpf(-0.29, -0.10 - 0.20 * wind, ready)
	pose.lower[1] = lerpf(0.04, 1.78 + 0.15 * wind - 0.50 * hit, ready)
	pose.wrist[1] = lerpf(pose.wrist[1], -0.12, ready)

func join_hands(rig: Pieces, pose: Body, phase: float) -> void:
	var close := smoothstep(0.20, 0.58, phase) * (1.0 - smoothstep(0.78, 0.97, phase))
	if close <= 0.0: return
	# Follow the raised hand as the torso tilts, then open into the first cut.
	pose.shoulder[1] += Vector2(20, 4) * close
	rig.set_arm_length(1, 1.0 + 0.34 * close)
	var d := rig.set_data
	var target := rig.fist(pose, 0) + Vector2(-7, 3) - pose.shoulder[1]
	var upper: float = d.shoulder[1].distance_to(d.elbow[1]) * d.arm[1] * d.scale
	var lower: float = (d.elbow[1].distance_to(d.wrist[1]) * d.arm[1] + 75.0 * d.fist[1]) * d.scale
	var fold := acos(clampf((upper * upper + target.length_squared() - lower * lower) / (2.0 * upper * target.length()), -1.0, 1.0))
	var angle := Pieces.down(target) - fold
	var elbow := Vector2.DOWN.rotated(-angle) * upper
	pose.upper[1] = lerpf(pose.upper[1], angle, close)
	pose.lower[1] = lerpf(pose.lower[1], Pieces.down(target - elbow), close)
	pose.wrist[1] -= 0.22 * close

func _cast(pose: Body, phase: float) -> void:
	var arc := 0.15 - 0.52 * smoothstep(1.0, 1.48, phase)
	pose.upper[1] -= 0.68 * wind + 0.83 * hit
	pose.lower[1] -= 0.32 * wind + 1.42 * hit
	pose.head -= 0.10 * wind
	match _id:
		&"hanami":
			arc = 0.24 - 0.90 * smoothstep(0.88, 1.06, phase)
			pose.upper[1] += 0.83 * wind + 1.76 * hit
			pose.lower[1] -= 0.65 * hit
		&"toji":
			arc = 0.42 - 0.80 * smoothstep(0.88, 1.15, phase)
		&"todo":
			arc = -0.08
			pose.upper[1] = lerpf(pose.upper[1], 1.10, wind)
			pose.lower[1] = lerpf(pose.lower[1], 1.97, wind)
			pose.wrist[1] -= 0.56 * wind
			pose.shoulder[1] += Vector2(9, 6) * wind
			pose.upper[0] -= 0.64 * wind
			pose.lower[0] += 0.58 * wind
		&"mahito":
			arc = 0.25 - 0.68 * smoothstep(1.0, 1.42, phase)
	pose.shoulder[0].x -= (7.0 if _id in [&"toji", &"mahito"] else 0.0) * hit
	pose.upper[0] = lerpf(pose.upper[0] + 0.44 * wind, 1.50 + arc, hit)
	pose.lower[0] = lerpf(pose.lower[0] - 0.27 * wind, 1.65 + arc, hit)
	pose.wrist[0] -= 0.18 * hit
