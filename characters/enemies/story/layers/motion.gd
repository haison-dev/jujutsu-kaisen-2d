extends Node2D

const Body := preload("res://characters/figure/body.gd")
const Domain := preload("res://characters/enemies/story/boss_domain.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const Skins := preload("res://characters/enemies/story/layers/skins.gd")
const Stride := preload("res://characters/enemies/story/layers/stride.gd")
const Combat := preload("res://characters/enemies/story/layers/combat.gd")
const SHEET := preload("res://characters/enemies/story/layers/parts.tres")
const REST_SHEET := preload("res://characters/enemies/story/layers/rest.png")
const REST_CELL := Vector2(448, 640)
const REST_FEET := Vector2(224, 616)
# Cell index and standing height before the boss-specific scale.
const REST := {
	&"sukuna": Vector2i(0, 253), &"todo": Vector2i(1, 256), &"toji": Vector2i(2, 252),
	&"hanami": Vector2i(3, 243), &"mahito": Vector2i(4, 248)
}

var gait := Stride.new()
var pose := Body.new()
var stand: Pieces
var guard: Pieces
var release: Pieces
var active: Pieces
var runner: Pieces
var combat: Combat
var _guard_left := 0.0
var _guard_weight := 0.0
var idle := Sprite2D.new()
var profile: Dictionary
var who: StringName
var size: float
var time := 0.0
var _stand_arm: Vector2
var _guard_arm: Vector2
var _cast_arm: Vector2
var _clap_arm: Vector2
var _punch: Vector2
var _kick: Vector2

func _init(id: StringName, factor: float) -> void:
	who = id
	if who == &"sukuna":
		runner = Pieces.new(Skins.run(Stride.RUN_SCALE), load("res://characters/enemies/story/layers/run_sukuna.tres"))
	else:
		runner = Pieces.new(Skins.sprint(id, Stride.RUN_SCALE), SHEET)
	add_child(runner)
	runner.hide()
	size = factor * 2.0
	profile = Skins.SHAPES[who]
	stand = Pieces.new(Skins.build(id, "stand"), SHEET)
	combat = Combat.new(who, runner, SHEET)
	guard = combat.guard
	release = combat.release
	_stand_arm = _arm_lengths(stand.set_data)
	_guard_arm = _arm_lengths(guard.set_data)
	_cast_arm = _arm_lengths(release.set_data)
	if combat.clap: _clap_arm = _arm_lengths(combat.clap.set_data)
	add_child(stand)
	add_child(combat)
	active = stand
	var rest: Vector2i = REST[id]
	var frame := AtlasTexture.new()
	frame.atlas = REST_SHEET
	frame.region = Rect2(Vector2(rest.x * REST_CELL.x, 0), REST_CELL)
	frame.filter_clip = true
	idle.texture = frame
	idle.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	idle.centered = false
	idle.offset = -REST_FEET
	idle.scale = Vector2.ONE * (rest.y / 600.0)
	add_child(idle)
	# Measure once in an unmoving stance, independent of visibility and draw order.
	gait.reset(Vector2.ZERO, 1, profile.stance[1])
	sample(1.0, 1.0, false, 0.0)
	_punch = contact(false)
	sample(1.0, 1.0, false, 0.0, true)
	_kick = contact(true)
	sample(1.0, -1.0, false, 0.0)

func contact(is_kicking: bool) -> Vector2:
	return transform * (active.feet[1] if is_kicking else active.fist(pose, 1))

func contact_reach(is_kicking: bool) -> float:
	return _kick.x if is_kicking else _punch.x

func contact_height(is_kicking: bool) -> float:
	return _kick.y if is_kicking else _punch.y

func seal_center() -> Vector2:
	return transform * active.fist(pose, 0).lerp(active.fist(pose, 1), 0.5)

func cast_tip() -> Vector2:
	if active != release or combat.tip == Vector2.ZERO:
		return transform * active.fist(pose, 0)
	var d := active.set_data
	var forearm: Vector2 = d.wrist[0] - d.elbow[0]
	var turn := Pieces.down(forearm) - pose.lower[0]
	var wrist: Vector2 = active.elbow(pose, 0) + forearm.rotated(turn) * d.arm[0] * d.scale
	var edge: Vector2 = combat.tip - d.wrist[0]
	return transform * (wrist + edge.rotated(turn + pose.wrist[0]) * d.fist[0] * d.scale)

func _arm_lengths(d: Dictionary) -> Vector2:
	var elbow: Vector2 = d.elbow[0]
	return Vector2(elbow.distance_to(d.shoulder[0]), elbow.distance_to(d.wrist[0])) * d.scale

func reset(at: Vector2, facing: int) -> void:
	time = 0.0
	_guard_left = 0.0
	_guard_weight = 0.0
	gait.reset(at, -facing, profile.stance[1])
	sample(-facing, -1.0, false, 0.0)

func advance(dt: float, enemy, on_screen: bool) -> void:
	time += dt
	var side: float = -enemy.facing
	gait.advance(dt, enemy.position, enemy.field.projection, side, size, profile)
	if not on_screen: return
	scale = Vector2(side, 1.0) * size
	var domain: Domain = enemy.boss_domain
	if domain and domain.running:
		_fight(_domain_pose(domain), false, -1.0, true, who == &"sukuna" and domain.phase == Domain.Phase.WINDUP)
		return
	var special: bool = enemy.charging > 0.0 or enemy.recovery > 0.0
	var phase: float = enemy.attack_phase()
	_guard_left = maxf(0.0, _guard_left - dt)
	if phase >= 0.0 or (_guard_left > 0.0 and not enemy.moving):
		_fight(phase, enemy.is_kicking, enemy.blink_phase() if enemy.is_blinking else -1.0, special)
	else:
		_guard_weight = 0.0
		sample(side, -1.0, false, 0.0)

func _fight(phase: float, kick: bool, blink: float, special: bool, sealing := false) -> void:
	if phase >= 0.0:
		# Raise the hands once on entry. Chained attacks keep the preceding guard.
		var rise := smoothstep(0.0, 0.28 if special else 0.48, maxf(phase, blink))
		_guard_weight = maxf(_guard_weight, rise)
		_guard_left = 0.65
	else:
		_guard_weight = smoothstep(0.0, 0.24, _guard_left) if _guard_left > 0.0 else 1.0
	_pose(phase, kick, blink, special, _guard_weight, true, sealing)

func _domain_pose(domain: Domain) -> float:
	var beats: Array = domain.rules.beats
	var charge: float = domain.rules.seconds[0]
	var duration: float = domain.rules.seconds[1]
	if domain.phase == Domain.Phase.WINDUP:
		return domain.phase_progress * charge / (charge + beats[0])
	if domain.phase == Domain.Phase.RECOVERY:
		return lerpf(1.56, 2.0, smoothstep(0.0, 1.0, domain.phase_progress))
	var elapsed := domain.phase_progress * duration
	if is_inf(domain.pulse_age): return (charge + elapsed) / (charge + beats[0])
	# Ease back into contact on the next beat instead of snapping from recovery to a new cut.
	var next := beats.bsearch(elapsed, false)
	if next < beats.size():
		var interval: float = beats[next] - beats[next - 1]
		return 1.0 + 0.24 * (1.0 - cos(TAU * domain.pulse_age / interval))
	return 1.0 + 0.56 * smoothstep(0.0, duration - beats[-1], domain.pulse_age)

func _select(next: Pieces) -> void:
	if active == next: return
	active.hide()
	active = next
	active.show()

# The combat clock puts every contact at phase 1, regardless of frame rate.
func sample(side: float, phase: float, special: bool, _distance: float, is_kicking := false, is_chaining := false) -> void:
	scale = Vector2(side, 1.0) * size
	var ready := smoothstep(0.0, 0.64, phase) * (1.0 - smoothstep(1.42 if special else 1.04, 2.0, phase))
	if is_chaining: ready = 1.0
	_pose(phase, is_kicking, -1.0, special, ready, is_chaining)

func _pose(phase: float, is_kicking: bool, blink: float, special: bool, ready: float, fighting: bool, sealing := false) -> void:
	active.show()
	var run := smoothstep(0.0, 1.0, gait.run_weight) * (1.0 - smoothstep(0.0, 0.32, phase))
	if run > 0.0 and who != &"sukuna":
		_fit_run(gait.run_pose, runner.set_data)
	if run == 1.0:
		position = Vector2.ZERO
		combat.hide()
		idle.hide()
		_select(runner)
		pose.copy(gait.run_pose)
		active.short = 0.0
		active.show_pose(pose)
		return
	combat.fight(phase, is_kicking, blink, special)
	var hit := combat.hit
	var wind := combat.wind
	var lift := combat.lift
	ready = maxf(ready, gait.weight)
	var next := release if special and hit >= 0.5 else guard
	# Open the casting hand only once the wrist has risen above the elbow.
	if next == guard and (ready < 0.76 or (not special and phase >= 0.0)): next = combat.fists
	if special and combat.clap and wind > 0.40: next = combat.clap
	if not fighting and (phase < 0.0 or ready < 0.5 or (who == &"sukuna" and not special)): next = stand
	_select(next)
	var d := active.set_data
	var breath := sin(time * (2.25 if who == &"hanami" else 3.1))
	var swing := gait.swing
	var weight := gait.weight
	var drive := 1.0 if special else 0.65
	var body_x := 0.0 if special else 29.0 * hit
	if is_kicking:
		body_x = (minf(profile.stance[1], 33.0) - 4.0) * lift + 6.0 * hit
	position = Vector2(body_x * scale.x, 0)
	var forward := 18.0 if who != &"hanami" else 12.0
	var drop := 1.6 * breath + weight * (4.0 + 3.0 * absf(swing))
	pose.gait = 0.0
	pose.hood = 0.0
	pose.toe.fill(0.0)
	drop += (wind * 11.0 + hit * 8.0) * drive + combat.dash * 17.0
	pose.hips = Vector2((forward * hit - 9.0 * wind) * drive, (d.origin.y - d.floor_y) * d.scale - profile.leg_extension + drop)
	pose.lean = 0.015 * breath + weight * 0.12 + drive * (0.29 * hit - 0.12 * wind) + combat.dash * 0.80
	if is_kicking:
		pose.lean -= 0.10 * lift + 0.40 * hit
		pose.hips.y -= 7.0 * lift
	elif not special:
		pose.lean += 0.12 * hit
	pose.head = 0.015 * sin(time * 3.1 - 0.42) + pose.lean * 0.34
	pose.bounce = breath * 0.14 + swing * 0.25
	pose.spine = 1.0 + 0.018 * breath
	_legs(d, wind, hit, body_x, lift)
	pose.collar = Pieces.trunk(d, pose, d.neck)
	_arms(d, breath, special, phase, ready, is_kicking)
	if sealing: combat.join_hands(active, pose, phase)
	if run > 0.0:
		pose.mix(gait.run_pose, run)
		# The running hood is separate, the combat collar is painted on the jacket.
		var offset := Pieces.head_at(runner.set_data, pose) - pose.collar
		pose.collar += offset * (run if run < 0.5 else run - 1.0)
		if run >= 0.5: _select(runner)
	combat.visible = active != stand and active != runner
	active.short = 0.0
	active.show_pose(pose)
	# The rig still tracks anchors for effects and pins under the idle drawing.
	idle.visible = not fighting and (phase < 0.0 or phase >= 2.0) and gait.is_settled(profile.stance[1])
	stand.visible = active == stand and not idle.visible
	if idle.visible: idle.scale.y = idle.scale.x * (1.0 - 0.004 * breath)

# Transfer the same stride to each drawing without moving the planted toes.
func _fit_run(body: Body, d: Dictionary) -> void:
	const Source := Stride.Run
	var ball := (Source.BALL - Source.ANKLE) * Source.SHOE * Stride.RUN_SCALE
	body.lean = gait.runner.torso + 0.73
	body.head = gait.runner.head + 0.14
	body.collar = Pieces.trunk(d, body, d.neck) + Vector2(4, 0)
	for i in 2:
		var drive := -cos(TAU * (body.phase + i * 0.5 - 0.02))
		body.shoulder[i] = Pieces.trunk(d, body, Skins.point(profile.sockets, 2 * i))
		body.shoulder[i] = body.shoulder[i].lerp(gait.runner.shoulder[i] * Stride.RUN_SCALE, 0.72)
		if i == 1 and who in [&"toji", &"hanami"]:
			var seam := Vector2(393, 445) if who == &"toji" else Vector2(395, 397)
			body.shoulder[i] = Pieces.trunk(d, body, seam) + Vector2(3.0 * drive, 0)
		body.upper[i] = gait.runner.up[i] + 0.12
		body.lower[i] = gait.runner.low[i] + 0.30 + 0.08 * drive
		if who == &"todo" and i == 1:
			# Lead with the elbow so the rising fist clears the chin.
			var reach := smoothstep(0.12, 0.92, drive)
			body.shoulder[i] += Vector2(13, 4) * reach
			body.upper[i] += 0.48 * reach
			body.lower[i] -= 0.24 * reach
		if who == &"toji" and i == 0:
			# Carry the knife above the far knee as the hand swings back.
			var cycle := fposmod(body.phase - 0.60, 1.0)
			var tuck := smoothstep(0.0, 0.24, cycle) * (1.0 - smoothstep(0.40, 0.59, cycle))
			body.lower[i] += 0.72 * tuck
			body.wrist[i] = -0.93 * smoothstep(0.15, 0.35, cycle) * (1.0 - smoothstep(0.48, 0.68, cycle))
		if who == &"hanami" and i == 1: body.lower[i] -= 0.23 + 0.12 * (drive + 1.0)
		var sole: Vector2 = (d.ball[i] - d.ankle[i]) * d.scale
		body.ankle[i] = gait.runner.ankle[i] * Stride.RUN_SCALE + ball.rotated(body.pitch[i] - Source.SOLE) - sole.rotated(body.pitch[i])

func _legs(d: Dictionary, wind: float, hit: float, advance_x: float, lift: float) -> void:
	var half := lerpf(profile.stance[0], -10.0, lift)
	var height: float = profile.leg[1] - profile.root[1]
	var ankle_y: float = (profile.leg[5] - profile.root[2])
	var length: float = d.leg_length - Pieces.KNEE_RESERVE
	var lower := 0.0
	for i in 2:
		var sign_x := 1.0 if i == 0 else -1.0
		# Turn the hips with the stride so a trailing leg never drags the torso down.
		var hip_x := lerpf(half * sign_x, gait.feet[i].x * 0.28, gait.weight)
		pose.hip[i] = pose.hips + Vector2(hip_x, height)
		pose.ankle[i] = gait.feet[i] + Vector2(0, ankle_y)
		pose.pitch[i] = 0.0
		if lift > 0.0:
			if i == 0:
				pose.ankle[i].x -= advance_x
			else:
				var chamber := Vector2(0.28, 0.38) * length
				var strike := Vector2.from_angle(-0.33) * length
				pose.ankle[i] = pose.ankle[i].lerp(pose.hip[i] + chamber.lerp(strike, hit), lift)
				pose.pitch[i] = -0.38 * lift - 0.75 * hit
		elif i == 0:
			pose.ankle[i] += Vector2(16 * hit, -9 * wind - 8 * sin(hit * PI))
		else:
			# Drive the rear heel up around the toe, which stays rooted through the punch.
			pose.pitch[i] = 0.32 * hit
			var sole: Vector2 = (d.ball[i] - d.ankle[i]) * d.scale
			pose.ankle[i] += sole - sole.rotated(pose.pitch[i]) - Vector2(advance_x, 0.0)
		if gait.planted >= 0 and i != gait.planted:
			pose.pitch[i] += 0.29 * sin(gait.phase * TAU) * gait.weight
		var gap := pose.ankle[i] - pose.hip[i]
		lower = maxf(lower, gap.y - sqrt(maxf(0.0, length * length - gap.x * gap.x)))
	if lower > 0:
		pose.hips.y += lower
		for i in 2: pose.hip[i].y += lower

func _arms(d: Dictionary, breath: float, special: bool, phase: float, ready: float, is_kicking: bool) -> void:
	for i in 2:
		var socket := Skins.point(profile.sockets, i * 2)
		if i == 0: socket.y = lerpf((profile.sockets[3] + 4) * 4.0, socket.y, ready)
		pose.shoulder[i] = Pieces.trunk(d, pose, socket)
	pose.wrist[0] = profile.get("rest_wrist", 0.0) if active == stand else 0.0
	pose.wrist[1] = profile.get("rest_near_wrist", 0.0) * (1.0 - smoothstep(0.0, 0.5, ready))
	combat.arms(pose, ready, breath, phase, special, is_kicking)
	var extension := 1.0 if special or is_kicking else 1.0 + 0.20 * combat.hit
	active.set_arm_length(1, 1.43 if active == combat.clap else extension)
	if who == &"sukuna" and not special and phase >= 0.0:
		active.set_arm_length(0, 1.0)
	else:
		_match_arm(ready, combat.hit if special else 0.0)

func _match_arm(ready: float, hit: float) -> void:
	# Match the forearm first, then hide the small upper-arm difference under the torso.
	# This keeps both the elbow and the wrist on one path as the drawing changes.
	var lengths := _stand_arm.lerp(_guard_arm, ready).lerp(_cast_arm, hit)
	var painted := _cast_arm if active == release else (_guard_arm if active == guard else _stand_arm)
	if active == combat.clap: painted = _clap_arm
	var stretch := lengths.y / painted.y
	active.set_arm_length(0, stretch)
	pose.shoulder[0] += Vector2.DOWN.rotated(-pose.upper[0]) * (lengths.x - painted.x * stretch)
