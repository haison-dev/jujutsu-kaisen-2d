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
	SkillFX.ignition(self,buff_seconds-buff)
	var pulse := 0.5 + 0.5*sin(time*5.4)
	glow(Vector2(0,-89),Vector2(123,139),Color(SkillFX.BLUE,0.48+0.13*pulse))
	glow(Vector2(0,-6),Vector2(95,22),Color(SkillFX.ICE,0.44))
	for i in 16:
		var u := fposmod(time*(0.78+0.18*sin(i*4.7))+i*0.618,1.0)
		var side := 1 if i%2==0 else -1
		var x := side*(53+21*sin(i*2.7)+u*12+8*sin(i+u*7))
		var p := Vector2(x,-u*(162+29*cos(i*9.2)))
		var tip := p+Vector2(side*4*sin(i+u*6),-8-5*cos(i))
		var fade := 0.66*sin(PI*u)
		streak(p,tip,4*fade,Color(SkillFX.BLUE,fade))
		streak(p.lerp(tip,0.38),tip,2*fade,Color(SkillFX.ICE,fade))

const NIGHT := Color("10040a")
const CRIMSON := Color("e00025")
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

func streak(a: Vector2,b: Vector2,width: float,c: Color) -> void:
	if width<0.25 or a.distance_squared_to(b)<1: return
	var side := (b-a).normalized().orthogonal()*width
	var mid := a.lerp(b,0.36)
	draw_colored_polygon([a,mid+side,b,mid-side],c)

func queue_streak(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	if width < 0.25 or a.distance_squared_to(b) < 1: return
	var normal := (b - a).normalized().orthogonal() * width
	var middle := a.lerp(b, 0.36)
	_queue_fx_quad(a, middle + normal, b, middle - normal, color)

func _queue_fx_quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	var index := _fx_points.size()
	_fx_points.append_array([a, b, c, d])
	_fx_colors.append_array([color, color, color, color])
	_fx_indices.append_array([index, index + 1, index + 2, index, index + 2, index + 3])

func draw_streaks() -> void:
	if _fx_points.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _fx_indices, _fx_points, _fx_colors)
	_fx_points.clear()
	_fx_colors.clear()
	_fx_indices.clear()

# A broken pressure front, with the brightest point on its leading edge.
func wave(at: Vector2,radii: Vector2,angle: float,width: float,c: Color) -> void:
	if c.a<0.02: return
	for j in 40:
		var a := -2.64+j*0.132
		var b := a+0.14
		var v := (Vector2.from_angle(a)*radii).rotated(angle)
		var w := (Vector2.from_angle(b)*radii).rotated(angle)
		var taper := pow(sin(PI*(j+0.5)/40.0),0.72)
		draw_line(at+v,at+w,c,maxf(1,width*taper),true)
		if c.r>0.6 and j%9<=5:
			draw_line(at+v*1.1,at+w*1.1,Color(HOT,c.a*0.85),2,true)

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

func wind_up(t: float,black: bool,fist:=Vector2(41,-111)) -> void:
	var color := CRIMSON if black else SkillFX.ICE
	if black: SkillFX.compression(self,fist,t)
	glow(fist,Vector2(70,64)*t,Color(color,0.65*t))
	for i in 11:
		var v := Vector2.from_angle(i*2.4+t*1.7)
		var p := fist+v*(15+100*(1-t))
		streak(p+v*42,p,4*t,Color(color,t))
	if t>0.45:
		wave(fist,Vector2(42,29)*(1.5-t),t*6,4,Color(color,t))

func draw_double_hit(age: float) -> void:
	var p := Vector2(125,-113)
	var first := age/ECHO_DELAY
	if first<1:
		var force := 1-first
		glow(p,Vector2(109,87),Color("bb0022",force))
		for j in 12:
			var v := Vector2.from_angle(j*TAU/12+0.18)
			streak(p+v*first*58,p+v*(92+24*sin(j*4.1)),13*force,Color("ff524a",force))
		sparks(p,first,104,Color("ff1838"),16,0.4)
		glint(p,68*force)
		# The second pulse catches up with the physical punch.
		SkillFX.echo(self,p,first)
		return
	var t := (age-ECHO_DELAY)/(TIMES[4]-impact_time()-ECHO_DELAY)
	if t>=1: return
	var fade := 1-smoothstep(0.22,1,t)
	var burst := 1-pow(1-t,3)
	glow(p,Vector2(216,151),Color("092565",0.72*fade))
	for i in 11:
		var v := Vector2.from_angle(sin(i*2.4)*0.81)
		v.x *= 1.1+0.5*sin(i*7.8)
		var tip := p+v*(74+burst*87+25*cos(i*5.7))
		var base := p+v*burst*45
		streak(base,tip,16*fade,Color(NIGHT,fade))
		streak(base,tip,8*fade,Color(SkillFX.BLUE,fade))
		streak(base,tip,3*fade,Color(SkillFX.ICE,fade))
	for j in 2:
		var at := p+Vector2(burst*(69+j*87),0)
		var radius := Vector2(48,136)*(0.36+burst)*(1-j*0.28)
		wave(at,radius,-0.2,15,Color(NIGHT,fade))
		wave(at,radius,-0.2,9,Color(SkillFX.BLUE,fade))
		wave(at,radius,-0.2,3,Color(SkillFX.ICE,fade))
	sparks(p,t,182,SkillFX.ICE,28,0.6)
	glow(p,Vector2(110,90),Color(SkillFX.ICE,fade))
	glint(p,78*fade)

func draw_black_flash(age: float) -> void:
	var t := (age+freeze_fx)/(TIMES[5]-impact_time()+freeze_fx)
	if t>=1: return
	var p := CONTACT
	var fade := 1-smoothstep(0.24,0.95,t)
	var burst := 1-pow(1-t,4)
	var ink := Color("0c0314",fade)
	var red := Color(CRIMSON,fade)
	glow(p,Vector2(192,202),Color("380019",0.88*fade))
	glow(p,Vector2(168,146),Color(CRIMSON,0.64*fade))
	SkillFX.shock(self,p,t)
	for j in 3:
		var radius := Vector2(150,134)*(0.46+burst*0.90+j*0.09)
		var front := p+Vector2(radius.x*0.87,0)
		for k in 12:
			var a := j*TAU/3+t*1.8+k*0.115
			var b := a+0.13
			var width := 11*sin(PI*(k+0.5)/12)
			draw_line(front+Vector2.from_angle(a)*radius,front+Vector2.from_angle(b)*radius,ink,width,true)
	for i in 8:
		var v := Vector2.from_angle(i*TAU/8-0.26+0.11*sin(i*4.3))
		v.x += 0.24
		var side := v.orthogonal()
		var span := (185+61*sin(i*3.7))*(0.86+burst*0.56)
		if v.x<0: span *= 0.32
		var bolt := PackedVector2Array([p])
		for j in range(1,9):
			var kink := (0.44 if v.x<0 else 1.0)*(18+9*cos(i*11.4))*sin(j*2.48+i*7+t*11)
			bolt.append(p+v*span*j/8.0+side*kink)
		var fork := PackedVector2Array([bolt[4],bolt[4]+side*32,bolt[4]+side*43+v*44,bolt[4]+side*71+v*48])
		for edge in [true,false]:
			var color := red if edge else ink
			for j in 8:
				var weight := (1.0-j/9.0)*(24 if edge else 12)
				draw_line(bolt[j],bolt[j+1],color,weight,true)
				draw_circle(bolt[j],weight*0.48,color)
			if v.x>=0: draw_polyline(fork,color,7 if edge else 4,true)
			streak(p,bolt[3],(19 if edge else 13)*fade,color)
			streak(bolt[7],bolt[8]+v*44,(8 if edge else 5)*fade,color)
	sparks(p,t,215,CRIMSON,34,0.4)
	sparks(p,t,174,NIGHT,24,0.24)
	streak(p-Vector2(74,0),p+Vector2(298,0),12*fade,red)
	draw_circle(p,30*fade,red)
	draw_circle(p,24*fade,ink)
	if t<0.56:
		var focus := 1-t/0.56
		glow(p,Vector2(140,100),Color(CRIMSON,focus))
		streak(p-Vector2(105,0),p+Vector2(232,0),5*focus,Color("ffe8db",focus))
		glint(p,110*focus)
		draw_circle(p,15*focus,Color("fff5ed"))

func glint(at: Vector2, radius: float) -> void:
	for i in 2:
		var axis := Vector2.from_angle(i*PI/2)*radius*(1.0 if i else 0.55)
		var edge := axis.orthogonal()*0.11
		draw_colored_polygon([at-axis,at-edge,at+axis,at+edge],HOT)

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
