extends Node2D

# The later skills, slots 5–8. The second signal comes at the end of the move or when something interrupts it.
signal skill_begun(hero: Node2D)
signal skill_over(slot: int)

var heading := Vector2.RIGHT
const Figure := preload("res://characters/yuji/figure.gd")
const Profile := preload("res://world/combat/combat_profile.gd")
const Fighter := preload("res://characters/figure/fighter.gd")
const ReactionPose := preload("res://characters/yuji/reaction_pose.gd")
const RespawnEffect := preload("res://characters/yuji/respawn_effect.gd")
const SkillFX := preload("res://characters/yuji/skill_fx.gd")
var respawn: RespawnEffect
var reaction := ReactionPose.new()
const COMBO_LENGTH := 3
var rig: Figure
var class_fighter: Fighter
var flames := preload("res://characters/figure/energy_aura.gd").new()
# Just beyond the knuckles of the first Space attack.
const CONTACT := Vector2(116,-114)
const TIMES := [0.31,0.36,0.44,0.72,0.58,0.65,0.72,0.60,1.00,0.84,1.75]
const BOOST := 6
const KICK := 7
const FISTS := 8
const QUAKE := 9
const FLASHES := 10
# Moment of every blow of the later skills.
const BEATS: Dictionary[int, Array] = {KICK: [0.24], FISTS: [0.12, 0.26, 0.40, 0.54, 0.76], QUAKE: [0.34], FLASHES: [0.26, 0.60, 0.94, 1.32]}
# Poses of older actions that stand in for each blow until these skills have their own.
const LOOKS: Dictionary[int, Array] = {FISTS: [0, 1, 0, 1, 2], QUAKE: [4], FLASHES: [5, 4, 5, 4]}
# The next pose starts this long after a blow.
const FOLLOW_THROUGH := 0.05
const KICK_RADIUS := 215.0
const QUAKE_RADIUS := 260.0
const RADII: Dictionary[int, float] = {KICK: KICK_RADIUS, QUAKE: QUAKE_RADIUS}
const LIMITS: Dictionary[int, int] = {KICK: 5, QUAKE: 6}
const KICK_SLOW := 0.30
const KICK_SLOW_SECONDS := 2.0
# He turns away from blows for the length of the kick.
const KICK_DODGE := 0.30
const SCARLET := Color("ff222e")
const HOT := Color("ff9886")
var _fx_points := PackedVector2Array()
var _fx_colors := PackedColorArray()
var _fx_indices := PackedInt32Array()
var action := -1:
	set(value):
		var over := action if action > BOOST and value != action else -1
		action = value
		if over >= 0: skill_over.emit(over - 2)
# Blows of a later skill already dealt, and where the pose of the next one started.
var beat := 0
var _look_beat := 0
var _look_from := 0.0
# The optional world boss while Auto must leave it alone.
var spared: Node2D
var combo := 0
var elapsed := 0.0
var action_step := 0.0
var attack_speed := 1.0
var buff_seconds := Profile.BOOST_SECONDS
var cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var buff := 0.0
var clock := 0.0
var step := 0.0
var frame := 0
const ECHO_DELAY := 0.17
var connected := false

static func animation_validation_error() -> String:
	return Figure.validation_error()

# The next blow, or the last one once all have been dealt.
func impact_time() -> float:
	if action > BOOST: return BEATS[action][mini(beat, BEATS[action].size() - 1)]
	return TIMES[action]*0.4

func awaits_blow() -> bool:
	return beat < BEATS[action].size() if action > BOOST else not connected

# The rush lands sooner than the other blows, right after the blink.
func _strike_time() -> float:
	return CUT_IMPACT if action == 3 else impact_time()

func is_respawning() -> bool:
	return respawn != null and respawn.visible

func begin_respawn(await_choice := false) -> void:
	if not rig:
		return
	if not respawn:
		respawn = RespawnEffect.new(class_fighter)
		add_child(respawn)
	respawn.start(rig, await_choice)
	queue_redraw()

func stop_respawn() -> void:
	if is_respawning():
		respawn.finish(rig)
		queue_redraw()

func cooldown(slot: int) -> float:
	return cooldowns[slot]

func cast(slot: int) -> void:
	stop_respawn()
	reaction.clear()
	connected = false
	freeze_fx = 0
	if elapsed>0.48: combo = 0
	action = -1
	beat = 0
	_look_beat = 0
	_look_from = 0.0
	action = combo if slot==0 else slot+2
	combo = (combo+1)%COMBO_LENGTH if slot==0 else 0
	elapsed = 0
	action_step = 0.0
	if slot == 1:
		cut_center = position + Vector2(signf(scale.x) * STRIKE_GAP, 0.0)
		cut_primary = -1
		cut_resolved = false
		cut_offsets.clear()
	if rig:
		rig.position = Vector2.ZERO
		rig.show()
		if LOOKS.has(action): _show_look()
		else: rig.attack(action, TIMES[action], _strike_time())
		queue_redraw()
	if action > BOOST: skill_begun.emit(self)

func _show_look() -> void:
	var hit: float = BEATS[action][_look_beat] - _look_from
	# Every pose keeps room for its follow-through. The next blow cuts it short.
	rig.attack(LOOKS[action][_look_beat], maxf(hit + 0.4, TIMES[action] - _look_from), hit)

func _strike_look() -> void:
	var beats := BEATS[action]
	if _look_beat < beats.size() - 1 and elapsed >= beats[_look_beat] + FOLLOW_THROUGH:
		_look_from = beats[_look_beat] + FOLLOW_THROUGH
		_look_beat += 1
		_show_look()
	rig.strike(elapsed - _look_from)

const VANISH := 0.08
const RETURN_AT := 0.60
const CUT_IMPACT := VANISH + 0.055
const RUSH_CONTACT := Vector2(130, -113)
const RUSH_BURST := 0.34
const SLASH_RADIUS := 255.0
const CUT_LIMIT := 4
var cut_offsets: Array[Vector2] = []
var cut_center := Vector2.ZERO
var cut_projection := Vector2.ONE
var cut_radius := SLASH_RADIUS
var cut_primary := -1
var cut_primary_bonus := 0.0
var cut_resolved := false

const BLINK_RANGE := 560.0
const STRIKE_GAP := 130.0
var blink_from := Vector2.ZERO

func blink_to_nearest(targets: Dictionary, projection: Vector2, bounds: Callable, look: float, preferred := -1) -> Vector2:
	blink_from = position
	var nearest := -1
	var best := BLINK_RANGE
	for id in targets:
		var delta: Vector2 = (targets[id]-position)/projection
		if id == preferred and delta.length() <= BLINK_RANGE:
			nearest = id
			break
		if delta.length()<=best:
			best = delta.length()
			nearest = id
	var facing := Vector2(look,0)
	if nearest>=0:
		var target: Vector2 = targets[nearest]
		if not is_equal_approx(target.x,position.x):
			facing.x = signf(target.x-position.x)
		var landing: Vector2 = bounds.call(target-facing*STRIKE_GAP)
		if absf(landing.x-target.x)<85:
			facing.x *= -1
			landing = bounds.call(target-facing*STRIKE_GAP)
		position = landing
	cut_projection = projection
	cut_primary = nearest
	cut_center = targets[nearest] if nearest >= 0 else position + facing * STRIKE_GAP
	return facing

func camera_focus() -> Vector2:
	if vanished():
		return blink_from.lerp(position,smoothstep(VANISH,VANISH+0.145,elapsed))
	return position

func cut_contains(at: Vector2) -> bool:
	return ((at - cut_center) / cut_projection).length_squared() <= cut_radius * cut_radius

func vanished() -> bool:
	return action==3 and elapsed>=VANISH and elapsed<RETURN_AT

func pose(dt: float, distance: float, moving: bool, projected_axis := Vector2.RIGHT, casting_boost := false) -> void:
	if action >= 0:
		reaction.clear()
	clock += dt
	action_step = dt * attack_speed if action >= 0 and action < COMBO_LENGTH else dt
	elapsed += action_step
	# The frame that ends the aura can also contain the first part of recovery.
	var charging := buff <= 0.0 and (action == BOOST or casting_boost)
	var recovery_step := 0.0 if charging else maxf(0.0, dt - buff)
	buff = move_toward(buff, 0, dt)
	for slot in range(1, cooldowns.size()):
		cooldowns[slot] = move_toward(cooldowns[slot], 0, recovery_step if slot == Profile.BOOST_SLOT else dt)
	if action>=0 and elapsed>=TIMES[action]:
		action = -1
		elapsed = 0
		if rig: rig.rest(clock)
	if rig:
		rig.position = Vector2.ZERO
		rig.clear_trails()
		if action >= 0:
			if LOOKS.has(action): _strike_look()
			else: rig.strike(elapsed)
			lunge()
		else:
			if moving:
				rig.run(distance / absf(scale.x), projected_axis)
			else:
				rig.idle(clock, dt)
			reaction.apply(rig, dt, signf(scale.x))
			if moving:
				stop_respawn()
			elif is_respawning():
				respawn.advance(rig, dt)
	if action<0:
		# Retain the phase IDs for callers that inspect movement.
		step = fmod(step+distance/40,4) if moving else 0.0
		frame = 4+int(step) if moving else 0
	else:
		var t: float = elapsed/TIMES[action]
		if action==BOOST and t>=0.4 and elapsed-dt<TIMES[action]*0.4: buff = buff_seconds
		frame = [2,3,9,8,3,10,11,9,3,3,10][action]
		if t<0.3 or t>0.82: frame = 1
		if action == 3:
			frame = rush_frame()
		if action==4: frame = 3 if t>=0.37 and t<0.68 else 1
		if action==5: frame = punch_frame(t)
	queue_redraw()

func punch_frame(t: float) -> int:
	if t<0.10: return 0
	if t<0.24: return 1
	if t<0.32: return 2
	if t<0.40: return 3
	if t<0.56: return 4
	if t<0.71: return 5
	if t<0.86: return 1
	return 0

# The rush crosses the blink distance. The heavy blows throw the whole body a little further.
func lunge() -> void:
	if action not in [3, 4]: return
	if action == 3 and elapsed >= VANISH and elapsed < CUT_IMPACT:
		rig.position = (blink_from - position) / scale * (1.0 - smoothstep(VANISH, CUT_IMPACT, elapsed))
	var impact := _strike_time()
	rig.position.x += 14.0 * smoothstep(impact * 0.6, impact, elapsed) * (1.0 - smoothstep(impact + 0.06, impact + 0.25, elapsed))

func fist_position() -> Vector2:
	return to_local(rig.mark(0)) if rig else CONTACT

func _draw() -> void:
	var offset := rig.position if rig else Vector2.ZERO
	draw_set_transform(offset, 0, Vector2(1, 0.18))
	draw_circle(Vector2.ZERO, 76, Color("100c2e75"))
	draw_set_transform(Vector2.ZERO)
	if is_respawning():
		return
	if flames.visible:
		aura(buff_seconds - buff)
	match action:
		3:
			draw_rush_punch(offset)
		4:
			var age := elapsed - impact_time()
			if age < 0:
				wind_up(elapsed / impact_time(), false, fist_position())
			else:
				if rig and age < 0.08:
					for i in range(3, 0, -1):
						rig.show_trail(i, Vector2.LEFT * i * 15, Color(SCARLET, (0.08 - age) * (3.0 - i * 0.6)))
				draw_double_hit(age)
		5:
			if elapsed < impact_time():
				wind_up(elapsed / impact_time(), true, fist_position())
			elif connected:
				draw_black_flash(elapsed - impact_time())

func aura(time: float) -> void:
	var fade := flames.self_modulate.a
	glow(Vector2(0, -6), Vector2(117, 21), Color(flames.light, fade * .58))
	for i in 10:
		var u := fposmod(time * (0.85 + 0.16 * sin(i * 4.7)) + i * 0.618, 1.0)
		var side := 1 if i % 2 == 0 else -1
		var from := Vector2(side * (69 + 31 * u + 17 * sin(i + u * 6)), -u * 223)
		queue_streak(from, from + Vector2(side * 5, -14), 3.2, Color(flames.light, fade * sin(PI * u)))
	draw_streaks()

var freeze_fx := 0.0
var halo := GradientTexture2D.new()

func _ready() -> void:
	var error := animation_validation_error()
	assert(error.is_empty(), error)
	add_child(flames)
	rig = Figure.new()
	add_child(rig)
	halo.width = 128
	halo.height = 128
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5,0.5)
	halo.fill_to = Vector2(1,0.5)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0,0.28,0.62,1])
	halo.gradient.colors = PackedColorArray([Color.WHITE,Color("ffffffaa"),Color("ffffff39"),Color("ffffff00")])

func glow(p: Vector2,size: Vector2,c: Color) -> void:
	draw_texture_rect(halo,Rect2(p-size,size*2),false,c)

func queue_streak(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	if width < 0.25 or a.distance_squared_to(b) < 1: return
	var normal := (b - a).normalized().orthogonal() * width
	var middle := a.lerp(b, 0.36)
	_queue_fx_quad(a, middle + normal, b, middle - normal, color)

func _queue_fx_quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	var index := _fx_points.size()
	_fx_points.append(a)
	_fx_points.append(b)
	_fx_points.append(c)
	_fx_points.append(d)
	_fx_colors.append(color)
	_fx_colors.append(color)
	_fx_colors.append(color)
	_fx_colors.append(color)
	# All streaks use the same two triangles. Grow the index buffer only on a new peak.
	if index / 4 * 6 == _fx_indices.size():
		_fx_indices.append_array([index, index + 1, index + 2, index, index + 2, index + 3])

func draw_streaks() -> void:
	if _fx_points.is_empty(): return
	var count := _fx_points.size() / 4 * 6
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _fx_indices.slice(0, count), _fx_points, _fx_colors)
	_fx_points.clear()
	_fx_colors.clear()

func sparks(at: Vector2,t: float,reach: float,c: Color,count: int,bias:=0.0) -> void:
	if t<0 or t>=1: return
	for i in count:
		var u := minf(1,t*(1.0+0.45*sin(i*17.4)))
		var v := Vector2.from_angle(i*2.4+0.6)
		v.x += bias
		var span := reach*(0.69+0.31*cos(i*4.3))
		var pos := at+v*span*(1-pow(1-u,3))+Vector2(0,50*u*u)
		var tail := pos-v*(12+span*0.24)*(1-u)
		queue_streak(tail, pos, 4 * (1 - u), Color(c, 1 - u))
		if i % 3 == 0:
			var pixel := pos.round()
			_queue_fx_quad(pixel, pixel + Vector2(0, 4), pixel + Vector2(4, 4), pixel + Vector2(4, 0), Color(HOT, 1 - u))
	draw_streaks()

func wind_up(t: float, black: bool, fist := Vector2(41, -111)) -> void:
	if black:
		SkillFX.compression(self, fist, t)
	else:
		SkillFX.echo(self, fist, t)

func draw_double_hit(age: float) -> void:
	if not connected: return
	var point := Vector2(125, -113)
	if age < ECHO_DELAY:
		var phase := age / ECHO_DELAY
		var strength := 1.0 - phase
		glow(point, Vector2(98, 79), Color("ff642a", strength))
		sparks(point, phase, 120, Color("ff8040"), 18, 0.34)
		glint(point, 82 * strength)
		SkillFX.echo(self, point, phase)
	else:
		var remaining: float = TIMES[action] - impact_time() - ECHO_DELAY
		SkillFX.release_echo(self, point, (age - ECHO_DELAY) / remaining)

func _flash_phase(age: float) -> float:
	return (age + freeze_fx) / (TIMES[action] - impact_time() + freeze_fx)

func draw_black_flash(age: float) -> void:
	SkillFX.shock(self, CONTACT, _flash_phase(age))

func glint(at: Vector2, radius: float) -> void:
	for i in 2:
		var axis := Vector2.from_angle(i*PI/2)*radius*(1.0 if i else 0.55)
		var edge := axis.orthogonal()*0.11
		_queue_fx_quad(at - axis, at - edge, at + axis, at + edge, HOT)
	draw_streaks()

func rush_frame() -> int:
	if elapsed < VANISH: return 1
	if elapsed < CUT_IMPACT: return 2
	if elapsed < CUT_IMPACT + 0.16: return 3
	if elapsed < CUT_IMPACT + 0.23: return 2
	if elapsed < RETURN_AT: return 1
	return 0

func draw_rush_punch(offset: Vector2) -> void:
	var age := elapsed - CUT_IMPACT
	if elapsed < VANISH:
		wind_up(elapsed / VANISH, false, fist_position())
		return
	var travel := (blink_from - position) / scale
	var trail := 1.0 - smoothstep(0.0, 0.14, age)
	if rig and trail > 0.0 and travel.length_squared() > 400.0:
		for i in range(3, 0, -1):
			rig.show_trail(i, (travel - offset) * (i * 0.26), Color(0.25, 0.78, 1.0, trail * (0.48 - i * 0.1)))
		SkillFX.rush_trail(self, offset, travel, trail)
	if age < 0.0:
		glow(fist_position(), Vector2(49, 38), Color(SkillFX.ICE, 0.6))
		return
	if not connected or age >= RUSH_BURST: return
	var phase := age / RUSH_BURST
	SkillFX.punch_impact(self, RUSH_CONTACT, phase)
	for hit in cut_offsets:
		var target := hit / scale + Vector2(0, -96)
		sparks(target, phase, 94, SkillFX.ICE, 12, 0.42)
