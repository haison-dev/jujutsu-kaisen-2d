extends Node2D

const Body := preload("res://characters/figure/body.gd")
const Domain := preload("res://characters/enemies/story/boss_domain.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const Skins := preload("res://characters/enemies/story/layers/skins.gd")
const Stride := preload("res://characters/enemies/story/layers/stride.gd")
const SHEET := preload("res://characters/enemies/story/layers/parts.tres")

var gait := Stride.new()
var pose := Body.new()
var guard: Pieces
var release: Pieces
var active: Pieces
var profile: Dictionary
var who: StringName
var size: float
var time := 0.0
var cast_phase := -1.0

func _init(id: StringName, factor: float) -> void:
	who = id
	size = factor * 2.0
	profile = Skins.SHAPES[who]
	guard = Pieces.new(Skins.build(id, false), SHEET)
	release = Pieces.new(Skins.build(id, true), SHEET)
	add_child(guard)
	add_child(release)
	active = guard
	release.hide()

func reset(at: Vector2, facing: int) -> void:
	time = 0.0
	gait.reset(at, -facing, profile.stance[1])
	sample(-facing, -1.0, false, 0.0)

func advance(dt: float, enemy, on_screen: bool) -> void:
	time += dt
	var side: float = -enemy.facing
	gait.advance(dt, enemy.position, enemy.field.projection, side, size, profile)
	if not on_screen: return
	var domain: Domain = enemy.boss_domain
	if domain and domain.running:
		sample(side, _domain_pose(domain), true, 0.0)
		return
	var special: bool = enemy.charging > 0.0 or enemy.recovery > 0.0
	var distance: float = (enemy.mark.x - enemy.position.x) * side if special else 0.0
	sample(side, enemy.attack_phase(), special, distance)

func _domain_pose(domain: Domain) -> float:
	if domain.phase == Domain.Phase.WINDUP: return 0.92 * domain.phase_progress
	if domain.phase == Domain.Phase.ACTIVE:
		if is_inf(domain.pulse_age): return 0.92
		return 1.0 + 0.56 * smoothstep(0.0, 0.36, domain.pulse_age)
	return lerpf(1.56, 2.0, domain.phase_progress)

# The old combat clock is authoritative. Both kinds of hit connect at phase 1.
func sample(side: float, phase: float, special: bool, distance: float) -> void:
	cast_phase = phase if special else -1.0
	scale = Vector2(side, 1.0) * size
	var next := release if special and phase >= 0.88 and phase < 1.53 else guard
	if next != active:
		active.hide()
		active = next
		active.show()
	var d := active.set_data
	var breath := sin(time * (2.25 if who == &"hanami" else 3.1))
	var swing := gait.swing
	var weight := gait.weight
	var wind := smoothstep(0.0, 0.68, phase) * (1.0 - smoothstep(0.75, 1.0, phase))
	var hit := smoothstep(0.76, 1.0, phase) * (1.0 - smoothstep(1.13, 1.93, phase))
	var drive := 1.0 if special else 0.65
	var body_x := 0.0 if special else 39.0 * hit
	if special and who in [&"todo", &"toji"]:
		body_x = clampf(distance / size - 175.0, 0.0, 89.0) * hit
	position = Vector2(body_x * size * side, 0)
	var forward := 18.0 if who != &"hanami" else 12.0
	var drop := 1.6 * breath + weight * (4.0 + 3.0 * absf(swing))
	drop += (wind * 11.0 + hit * 8.0) * drive
	pose.hips = Vector2((forward * hit - 9.0 * wind) * drive, (d.origin.y - d.floor_y) * d.scale + drop)
	pose.lean = 0.015 * breath + weight * 0.12 + drive * (0.29 * hit - 0.12 * wind)
	pose.head = 0.015 * sin(time * 3.1 - 0.42) + pose.lean * 0.34
	pose.bounce = breath * 0.14 + swing * 0.25
	pose.spine = 1.0 + 0.018 * breath
	_legs(d, wind, hit * drive)
	pose.collar = Pieces.trunk(d, pose, d.neck)
	_arms(d, swing, breath, wind, hit, special, phase)
	active.short = 0.0
	active.show_pose(pose)

func _legs(d: Dictionary, wind: float, hit: float) -> void:
	var half: float = lerpf(profile.stance[0], 7.0, gait.weight)
	var height: float = profile.leg[1] - profile.root[1]
	var ankle_y: float = (profile.leg[5] - profile.root[2])
	var length: float = profile.leg[5] - profile.leg[1] + profile.stance[2] - Pieces.KNEE_RESERVE
	var lower := 0.0
	for i in 2:
		var sign_x := 1.0 if i == 0 else -1.0
		pose.hip[i] = pose.hips + Vector2(half * sign_x, height)
		pose.ankle[i] = gait.feet[i] + Vector2(0, ankle_y)
		pose.pitch[i] = 0.0
		if i == 0:
			pose.ankle[i] += Vector2(16 * hit, -9 * wind - 8 * sin(hit * PI))
		else:
			pose.ankle[i] += Vector2(10 * hit, -7 * hit)
			pose.pitch[i] = 0.21 * hit
		if gait.planted >= 0 and i != gait.planted:
			pose.pitch[i] += 0.29 * sin(gait.phase * TAU) * gait.weight
		var gap := pose.ankle[i] - pose.hip[i]
		lower = maxf(lower, gap.y - sqrt(maxf(0.0, length * length - gap.x * gap.x)))
	if lower > 0:
		pose.hips.y += lower
		for i in 2: pose.hip[i].y += lower

func _arms(d: Dictionary, swing: float, breath: float, wind: float, hit: float, special: bool, phase: float) -> void:
	for i in 2:
		var counter := -1.0 if i == 0 else 1.0
		var socket := Skins.point(profile.sockets, i * 2)
		pose.shoulder[i] = Pieces.trunk(d, pose, socket)
		var arc: float = profile.sway
		if i == 0:
			# The high guard travels just ahead of the chin while the torso leans.
			arc *= 0.28
			pose.shoulder[i].x += 5.0 * gait.weight
		var beat: float = counter * (swing * arc + breath * 0.034)
		pose.upper[i] = Pieces.down(d.elbow[i] - d.shoulder[i]) + beat
		pose.lower[i] = Pieces.down(d.wrist[i] - d.elbow[i]) + beat * 0.76 + 0.045 * sin(time * 3.1 - 0.6)
		pose.wrist[i] = 0.0
	active.set_arm_length(1, 1.0 if special else 1.0 + 0.20 * hit)
	if not special:
		# The near arm closes into a short hook. The far hand stays on guard.
		pose.shoulder[1] += Vector2(17, 7) * hit
		pose.upper[1] = lerpf(pose.upper[1] - 0.54 * wind, 1.32, hit)
		pose.lower[1] = lerpf(pose.lower[1] + 0.85 * wind, 1.73, hit)
		pose.upper[0] -= 1.32 * hit
		pose.lower[0] += 0.09 * hit
		return
	pose.upper[1] += 0.64 * wind - 0.53 * hit
	pose.lower[1] += 1.44 * wind + 0.32 * hit
	pose.upper[0] += 0.44 * wind
	pose.head -= 0.10 * wind
	if active == guard and phase > 1.0:
		pose.upper[0] += 0.42 * hit
		pose.lower[0] -= 0.50 * hit
	pose.lower[0] -= 0.27 * wind
	if active == release:
		var arc := 0.15 - 0.52 * smoothstep(1.0, 1.48, phase)
		match who:
			&"hanami": arc = 0.24 - 0.90 * smoothstep(0.88, 1.06, phase)
			&"toji": arc = 0.42 - 0.80 * smoothstep(0.88, 1.15, phase)
			&"todo": arc = -0.08
			&"mahito": arc = 0.25
		pose.shoulder[0].x -= (7.0 if who in [&"toji", &"mahito"] else 0.0) * hit
		pose.upper[0] = 1.50 + arc - 1.54 * (1.0 - hit)
		pose.lower[0] = 1.65 + arc + (1.0 - hit) * 0.78
		pose.wrist[0] = -0.18 * hit
