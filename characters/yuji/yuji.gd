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
const JAB_SHIFT := Vector2(14,0)
const CONTACT := Vector2(116,-114)
const TIMES := [0.31,0.36,0.44,0.72,0.58,0.65,0.72]
const SCARLET := Color("ff222e")
const HOT := Color("ff9886")
const BLADE_SEGMENTS := 40
const BLADE_WIDTHS := [31.0, 23.0, 12.0, 3.0]
const BLADE_OFFSETS := [0.0, -2.0, -10.0, -16.0]
static var _blade_triangles := _build_blade_triangles()
var _blade_points := PackedVector2Array()
var _fx_color := PackedColorArray([Color.WHITE])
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
	var error := ATLAS.validation_error(12)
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
		rig.visible = action < COMBO_LENGTH
		if not rig.visible:
			rig.idle(clock)
		queue_redraw()

const VANISH := 0.08
const RETURN_AT := 0.60
const CUT_IMPACT := VANISH + 0.055
const SLASH_RADIUS := 255.0
const CUT_LIMIT := 4
const CUT_STEP := 0.056
const CUT_LIFE := RETURN_AT-VANISH-(CUT_LIMIT-1)*CUT_STEP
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
		if not respawn or not respawn.visible:
			rig.visible = action < COMBO_LENGTH
		if action >= 0 and action < COMBO_LENGTH:
			ComboPose.apply(rig, action, clock, dt, elapsed, impact_time(), TIMES[action])
		elif action < 0:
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
		if action==3: frame = 1 if elapsed<VANISH else 0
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

func draw_punch(t: float) -> void:
	# Use the original guard, idle and jab artwork for both facing directions.
	var drive := smoothstep(0.24,0.40,t)
	var recover := smoothstep(0.55,0.73,t)
	var shift := Vector2(roundf(lerpf(-5,JAB_SHIFT.x,drive)*(1-recover)),0)
	if connected and elapsed>=impact_time():
		draw_black_flash(elapsed-impact_time())
	match frame:
		0:
			if t<0.4: wind_up(t/0.4,true,Vector2(41,-91))
			sprite(0,Vector2.ZERO,Color.WHITE)
		1,2:
			shift.x *= smoothstep(0.10,0.24,t) if frame==1 else 1.0
			if t<0.4: wind_up(t/0.4,true,Vector2(54,-95)+shift)
			sprite(1,shift.round(),Color.WHITE)
		3,5:
			# Draw the forearm behind the chin, pivoting from the sleeve into extension.
			var bend := lerpf(0.66,0.0,drive) if frame==3 else lerpf(0.15,0.78,recover)
			var pivot: Vector2 = ATLAS.pivots[&"jab_elbow"]
			var foot: Vector2 = ATLAS.foot_anchors[2]
			var size := ATLAS.frame_scale(2)
			var elbow := (pivot-foot)*size+shift
			if t<0.4: wind_up(t/0.4,true,elbow+Vector2(28,0).rotated(bend))
			draw_set_transform(elbow.round(),bend)
			var arm := Rect2(ATLAS.part_rects[&"jab_arm"])
			draw_texture_rect_region(ATLAS.texture,Rect2((arm.position-pivot)*size,arm.size*size),arm)
			draw_set_transform(Vector2.ZERO)
			# Only exclude the extended sleeve. Keep the full width below the belt.
			var upper := Rect2(ATLAS.part_rects[&"jab_upper"])
			var lower := Rect2(ATLAS.part_rects[&"jab_lower"])
			var origin := ((upper.position-foot)*size).round()+shift
			draw_texture_rect_region(ATLAS.texture,Rect2(origin,upper.size*size),upper)
			origin.x += (lower.position.x-upper.position.x)*size
			origin.y += (lower.position.y-upper.position.y)*size
			draw_texture_rect_region(ATLAS.texture,Rect2(origin,lower.size*size),lower)
		4:
			sprite(2,JAB_SHIFT,Color.WHITE)

func sprite(id: int, offset: Vector2, tint: Color) -> void:
	var src := Rect2(ATLAS.frame_rects[id])
	var size := ATLAS.frame_scale(id)
	var origin: Vector2 = (src.position-ATLAS.foot_anchors[id])*size
	draw_texture_rect_region(ATLAS.texture,Rect2(origin.round()+offset,src.size*size),src,tint)

static func idle_offset(seconds: float) -> float:
	return roundf(1.5 * sin(seconds * 4))

func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.18))
	draw_circle(Vector2.ZERO,76,Color("100c2e75"))
	draw_set_transform(Vector2.ZERO)
	if respawn and respawn.visible:
		return
	var t: float = elapsed/TIMES[action] if action>=0 else 0.0
	if buff>0 and not vanished():
		aura(clock)
	if action==3:
		draw_flash_cut()
		return
	if rig and rig.visible:
		return
	if action==5:
		draw_punch(t)
		return
	var offset := Vector2.ZERO
	if frame==0: offset.y = idle_offset(clock)
	if frame in [2,3,10]: offset.x = 14
	if action==4:
		var wind := smoothstep(0,0.34,t)
		var drive := smoothstep(0.34,0.41,t)
		offset.x = roundf((-13*wind+30*drive)*(1-smoothstep(0.48,0.80,t)))
		if t<0.39: wind_up(t/0.39,false)
		if t>0.39 and t<0.54:
			var tint := SCARLET
			for j in range(1,4):
				sprite(frame,offset-Vector2(j*15,0),Color(tint,(0.54-t)*(1.55-j*0.31)))
	sprite(frame,offset,Color.WHITE)
	if action==4:
		var age := elapsed-impact_time()
		if age>=0: draw_double_hit(age)
		return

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
	_blade_points.resize(BLADE_SEGMENTS * 2)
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

# The crescent has a fixed triangle layout. Only the vertex positions move.
static func _build_blade_triangles() -> PackedInt32Array:
	var indices := PackedInt32Array([0, 1, BLADE_SEGMENTS * 2 - 1])
	for i in range(1, BLADE_SEGMENTS - 1):
		var opposite := BLADE_SEGMENTS * 2 - i
		indices.append_array([i, i + 1, opposite, i + 1, opposite - 1, opposite])
	indices.append_array([BLADE_SEGMENTS - 1, BLADE_SEGMENTS, BLADE_SEGMENTS + 1])
	return indices

# Sweep a tapered crescent along a curved path, then peel the tail away.
func blade_sweep(at: Vector2, angle: float, reach: float, bend: float, u: float) -> void:
	if u<=0.01 or u>=0.99: return
	var head := smoothstep(0,0.36,u)
	var tail := smoothstep(0.43,1,u)
	var fade := 1-smoothstep(0.45,0.83,u)
	if fade<=0.01: return
	var dir := Vector2.from_angle(angle)
	var side := dir.orthogonal()
	var path := PackedVector2Array()
	for i in BLADE_SEGMENTS + 1:
		var t := lerpf(tail,head,float(i)/BLADE_SEGMENTS)*2-1
		path.append(at+dir*t*reach+side*bend*t*t)
	for j in range(2,39,3):
		var size := sin(PI*j/40.0)
		var lift := side*size*(27+14*sin(j*7+u*4))
		var tip := path[j]+lift*1.4
		queue_streak(path[j-2]+lift*0.48,tip+dir*(53+42*sin(j*2.8)),8*size*fade,Color(NIGHT,fade))
		queue_streak(tip,tip-dir*89,3*fade,Color(SCARLET,fade))
	draw_streaks()
	glow(path[20],Vector2(236,110),Color(CRIMSON,0.39*fade))
	var colors := [NIGHT, CRIMSON, SCARLET, Color("ffe4cc")]
	_blade_points[0] = path[0]
	_blade_points[BLADE_SEGMENTS] = path[BLADE_SEGMENTS]
	for layer in BLADE_WIDTHS.size():
		var outer: Vector2 = side * (BLADE_OFFSETS[layer] + BLADE_WIDTHS[layer]) * fade
		var inner: Vector2 = side * (BLADE_OFFSETS[layer] - BLADE_WIDTHS[layer]) * fade
		for k in range(1, BLADE_SEGMENTS):
			var taper := sin(PI*k/BLADE_SEGMENTS)*(1+0.11*sin(k*2.5+layer+u*6))
			_blade_points[k] = path[k] + outer * taper
			_blade_points[BLADE_SEGMENTS * 2 - k] = path[k] + inner * taper
		_fx_color[0] = Color(colors[layer], fade)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _blade_triangles, _blade_points, _fx_color)
	for i in [-1,1]:
		var echo := PackedVector2Array()
		for j in range(4,38):
			echo.append(path[j]+side*i*(40+u*52)*fade*sin(j*PI/40.0))
		draw_polyline(echo,Color(SCARLET,fade*0.72),2,true)
	if head<1:
		glow(path[40],Vector2(75,58),Color(SCARLET,0.76))
		glint(path[40],44)

func draw_speed_wake(center: Vector2, phase: float) -> void:
	var start := (blink_from-position)/scale
	var fade := 1-smoothstep(0.08,0.46,phase)
	if fade<=0: return
	if start.length()>20:
		for i in range(1,5):
			sprite(8,start*i/5.0,Color(1,0.07,0.08,fade*(0.64-i*0.10)))
	else:
		start = Vector2(-247,0)
	for i in 7:
		var offset := Vector2(0,(i-3)*29)
		var a := center+start*(0.8+0.33*sin(i*3.6))+offset
		var b := center+Vector2(175,0)+offset*0.23
		var line := PackedVector2Array()
		for j in 17:
			var v := j/16.0
			line.append(a.lerp(b,v)+Vector2(0,sin(PI*v)*(16*sin(i*4.5+j*2.4+phase*22)+offset.y*0.4)))
		draw_polyline(line,Color(NIGHT,fade),9,true)
		draw_polyline(line,Color(SCARLET,fade),5,true)
		streak(a,line[11],6*fade,Color(HOT,fade))

func draw_flash_cut() -> void:
	var center := Vector2(0,-88)
	if not vanished():
		var strength := elapsed/VANISH if elapsed<VANISH else 1.0-(elapsed-RETURN_AT)/(TIMES[3]-RETURN_AT)
		sprite(frame,Vector2.ZERO,Color.WHITE)
		glow(center,Vector2(95,156),Color(SCARLET,strength*0.76))
		wave(Vector2.ZERO,Vector2(145,35)*(1.25-strength*0.7),0,5,Color(SCARLET,strength))
		for j in range(4,0,-1):
			draw_circle(center,(22+j*14)*strength,Color(SCARLET,0.13*strength))
		if strength>0.01:
			glint(center,134*strength)
			streak(center-Vector2(225,0),center+Vector2(225,0),12*strength,Color(SCARLET,strength))
		return
	var phase := (elapsed-VANISH)/(RETURN_AT-VANISH)
	var focus := center + (cut_center - position) / scale
	glow(focus,Vector2(345,236),Color("41000f",0.68*sin(PI*phase)))
	SkillFX.tunnel(self,focus,phase)
	draw_speed_wake(center,phase)
	for i in cut_offsets.size():
		var age := elapsed-VANISH-i*CUT_STEP
		if age<=0 or age>=CUT_LIFE: continue
		var target := center+cut_offsets[i]/scale
		sparks(target,age/CUT_LIFE,186,SCARLET,19)
		if i>0: blade_sweep(target,0.65 if i%2 else -0.65,148,48,age/CUT_LIFE)
	blade_sweep(focus,-0.56,352,86,phase/0.71)
	blade_sweep(focus,PI+0.48,338,-84,(phase-0.17)/0.69)
	blade_sweep(focus,-0.11,395,-69,(phase-0.47)/0.53)
	if phase>0.35:
		var burst := (phase-0.35)/0.65
		glow(focus,Vector2(234,164),Color(CRIMSON,0.8*(1-burst)))
		sparks(focus,burst,316,SCARLET,41)
		sparks(focus,burst,245,NIGHT,22)
		if burst<0.6:
			var light := sin(PI*burst/0.6)
			glint(focus,119*light)
			streak(focus-Vector2(145,0),focus+Vector2(216,0),6*light,Color("fff0dc",light))
