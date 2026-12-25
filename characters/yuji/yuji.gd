extends Node2D

var heading := Vector2.RIGHT
const ATLAS := preload("res://characters/yuji/animation_atlas.tres")
const Locomotion := preload("res://characters/yuji/locomotion.gd")
const ComboPose := preload("res://characters/yuji/combo_pose.gd")
const ReactionPose := preload("res://characters/yuji/reaction_pose.gd")
const RespawnEffect := preload("res://characters/yuji/respawn_effect.gd")
const SkillFX := preload("res://characters/yuji/skill_fx.gd")
var respawn: RespawnEffect
var reaction := ReactionPose.new()
const COMBO_LENGTH := 3
var rig: Locomotion
# Same jab and knuckles as the first Space attack, with the flash just beyond them.
const CONTACT := Vector2(116,-114)
const TIMES := [0.31,0.36,0.44,0.72,0.58,0.65,0.72]
const SCARLET := Color("ff222e")
const HOT := Color("ff9886")
var _fx_points := PackedVector2Array()
var _fx_colors := PackedColorArray()
var _fx_indices := PackedInt32Array()
var action := -1
var combo := 0
var elapsed := 0.0
var action_step := 0.0
var attack_speed := 1.0
var buff_seconds := 60.0
var cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var buff := 0.0
var clock := 0.0
var step := 0.0
var frame := 0
const ECHO_DELAY := 0.17
var connected := false

static func animation_validation_error() -> String:
	var error := ATLAS.validation_error(16)
	if not error.is_empty():
		return error
	for id in [&"jab_arm", &"jab_upper", &"jab_lower"]:
		if not ATLAS.part_rects.has(id):
			return "Missing jab sprite part: %s." % id
	if not ATLAS.pivots.has(&"jab_elbow"):
		return "Missing jab elbow pivot."
	if not Rect2(ATLAS.part_rects[&"jab_arm"]).has_point(ATLAS.pivots[&"jab_elbow"]):
		return "The jab elbow pivot must be inside the arm sprite part."
	error = Locomotion.GuardSkin.validation_error()
	if error.is_empty():
		error = Locomotion.PROFILE.validation_error()
	return error if not error.is_empty() else Locomotion.StrideSkin.PROFILE.validation_error()

func impact_time() -> float:
	return TIMES[action]*0.4

func begin_respawn(await_choice := false) -> void:
	if not rig:
		return
	if not respawn:
		respawn = RespawnEffect.new(rig)
		add_child(respawn)
	respawn.start(rig, await_choice)
	queue_redraw()

func stop_respawn() -> void:
	if respawn and respawn.visible:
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
		rig.paint(rig.painting.GUARD)
		queue_redraw()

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

func pose(dt: float, distance: float, moving: bool, projected_axis := Vector2.RIGHT) -> void:
	if action >= 0:
		reaction.clear()
	clock += dt
	action_step = dt * attack_speed if action >= 0 and action < COMBO_LENGTH else dt
	elapsed += action_step
	buff = move_toward(buff, 0, dt)
	for slot in range(1, cooldowns.size()):
		cooldowns[slot] = move_toward(cooldowns[slot], 0, dt)
	if action>=0 and elapsed>=TIMES[action]:
		action = -1
		elapsed = 0
	if rig:
		rig.position = Vector2.ZERO
		if action >= COMBO_LENGTH:
			pose_skill(dt)
		elif action >= 0:
			ComboPose.apply(rig, action, clock, dt, elapsed, impact_time(), TIMES[action])
			paint_combo()
		else:
			if moving:
				rig.run(distance / absf(scale.x), projected_axis)
			else:
				rig.idle(clock, dt, reaction.kind == ReactionPose.Kind.NONE)
			reaction.apply(rig, dt, signf(scale.x))
			if moving:
				stop_respawn()
			elif respawn and respawn.visible:
				respawn.advance(rig, dt)
	if action<0:
		# Retain legacy frame IDs for fallback and callers that inspect movement.
		step = fmod(step+distance/40,4) if moving else 0.0
		frame = 4+int(step) if moving else 0
	else:
		var t: float = elapsed/TIMES[action]
		if action==6 and t>=0.4 and elapsed-dt<TIMES[action]*0.4: buff = buff_seconds
		frame = [2,3,9,8,3,10,11][action]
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

func pose_skill(dt: float) -> void:
	if action == 6:
		rig.idle(clock, dt, false)
		var charge := smoothstep(0.0, 0.28, elapsed) * (1.0 - smoothstep(0.4, TIMES[action], elapsed))
		rig.blend_arm(rig.arms[0], -0.75, -0.55, charge)
		rig.blend_arm(rig.arms[1], 0.68, -0.42, charge)
		rig.head.rotation -= 0.18 * charge
		var charged: bool = elapsed >= 0.16 and elapsed < TIMES[action] * 0.86
		rig.paint(rig.painting.POWER if charged else rig.painting.GUARD)
		return
	var impact := CUT_IMPACT if action == 3 else impact_time()
	var punch := 0 if action == 5 else 1
	ComboPose.apply(rig, punch, clock, dt, elapsed, impact, TIMES[action])
	if action == 3 and elapsed >= VANISH and elapsed < CUT_IMPACT:
		rig.position = (blink_from - position) / scale * (1.0 - smoothstep(VANISH, CUT_IMPACT, elapsed))
	if action != 5:
		var drive := smoothstep(impact * 0.6, impact, elapsed) * (1.0 - smoothstep(impact + 0.06, impact + 0.25, elapsed))
		rig.position.x += 14.0 * drive
	match action:
		3: rig.paint(rush_frame())
		4:
			var held := elapsed >= impact * 0.88 and elapsed < impact + 0.17
			rig.paint(rig.painting.CROSS if held else rig.painting.GUARD)
		5: paint_strike(rig.painting.JAB, 22.0)

func paint_combo() -> void:
	var art := rig.painting
	if action < 2:
		paint_strike(art.JAB if action == 0 else art.CROSS, 22.0 if action == 0 else 6.0)
		return
	# Rise through impact and finish the uppercut above the head.
	var t: float = elapsed / TIMES[action]
	if t < 0.12 or t >= 0.72:
		rig.paint(art.GUARD if t < 0.88 else art.STANCE)
	elif t < 0.34:
		rig.paint(art.DIP)
	elif t < 0.48 or t >= 0.63:
		rig.paint(art.HOOK, Vector2(14, 0))
	else:
		rig.paint(art.FINISH, Vector2(14, 0))

# Gather in guard, step into the drawing, hold through contact, then settle.
func paint_strike(id: int, reach: float) -> void:
	var t: float = elapsed / TIMES[action]
	if t >= 0.30 and t < 0.68:
		var shift := lerpf(reach - 8.0, reach, smoothstep(0.30, 0.40, t))
		rig.paint(id, Vector2(shift, 0))
	elif t < 0.86:
		rig.paint(rig.painting.GUARD, Vector2(-5.0 * smoothstep(0.0, 0.2, t) if t < 0.30 else 0.0, 0))
	else:
		rig.paint(rig.painting.STANCE)

func fist_position() -> Vector2:
	return to_local(rig.painting.mark(0)) if rig else CONTACT

func afterimage(offset: Vector2, tint: Color) -> void:
	if not rig or not rig.painting.visible: return
	var art := rig.painting
	var pose_transform := global_transform.affine_inverse() * art.global_transform
	pose_transform.origin += offset
	draw_set_transform_matrix(pose_transform)
	draw_texture_rect_region(art.texture, art.get_rect(), art.region_rect, tint)
	draw_set_transform(Vector2.ZERO)

static func idle_offset(seconds: float) -> float:
	return roundf(1.5 * sin(seconds * 4))

func _draw() -> void:
	var offset := rig.position if rig else Vector2.ZERO
	draw_set_transform(offset, 0, Vector2(1, 0.18))
	draw_circle(Vector2.ZERO, 76, Color("100c2e75"))
	draw_set_transform(Vector2.ZERO)
	if respawn and respawn.visible:
		return
	if not rig:
		var id := frame
		if action == 2: id = 14
		if action == 5: id = 2
		if action == 6: id = 12
		draw_texture_rect_region(ATLAS.texture, ATLAS.frame_destination(id, Vector2.ZERO), ATLAS.frame_rects[id])
	if buff > 0 and not vanished():
		aura(clock)
	match action:
		3:
			draw_rush_punch(offset)
		4:
			var age := elapsed - impact_time()
			if age < 0:
				wind_up(elapsed / impact_time(), false, fist_position())
			else:
				if age < 0.08:
					for i in range(3, 0, -1):
						afterimage(Vector2.LEFT * i * 15, Color(SCARLET, (0.08 - age) * (3.0 - i * 0.6)))
				draw_double_hit(age)
		5:
			if elapsed < impact_time():
				wind_up(elapsed / impact_time(), true, fist_position())
			elif connected:
				draw_black_flash(elapsed - impact_time())

func aura(time: float) -> void:
	SkillFX.ignition(self, buff_seconds - buff)
	glow(Vector2(0, -96), Vector2(130, 157), Color(SkillFX.BLUE, 0.38 + 0.08 * sin(time * 5.4)))
	glow(Vector2(0, -7), Vector2(112, 21), Color(SkillFX.ICE, 0.43))
	for i in 10:
		var u := fposmod(time * (0.85 + 0.16 * sin(i * 4.7)) + i * 0.618, 1.0)
		var side := 1 if i % 2 == 0 else -1
		var from := Vector2(side * (69 + 31 * u + 17 * sin(i + u * 6)), -u * 223)
		queue_streak(from, from + Vector2(side * 5, -14), 3.2, Color(SkillFX.ICE, sin(PI * u)))
	draw_streaks()

var freeze_fx := 0.0
var halo := GradientTexture2D.new()

func _ready() -> void:
	var error := Locomotion.PROFILE.validation_error()
	if error.is_empty():
		rig = Locomotion.new()
		add_child(rig)
	else:
		push_warning("Using legacy locomotion: " + error)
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
	if trail > 0.0 and travel.length_squared() > 400.0:
		for i in range(3, 0, -1):
			afterimage((travel - offset) * (i * 0.26), Color(0.25, 0.78, 1.0, trail * (0.48 - i * 0.1)))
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
