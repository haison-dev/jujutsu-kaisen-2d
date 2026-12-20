extends Node2D

const TIMES := [0.37,0.44,0.47,0.42,0.53,0.64,0.72]
const DRAGON := preload("res://characters/dragon.png")
var rig: Skeleton2D
const Limb = preload("res://characters/koharu/limb.gd")
var arm: Limb
var sword := Node2D.new()
var blade := Sprite2D.new()
var handle := Sprite2D.new()
var aura := Sprite2D.new()
var action := -1
var combo := 0
var next := -1
var timeout := 0.0
var guard := 0.0
var melee := false
var elapsed := 0.0
var buff := 0.0
var dust: Array[Vector3] = []
var last_foot := 0

func setup(actor: Skeleton2D) -> void:
	rig = actor
	arm = rig.get_node("Hips/Body/NearArm")
	arm.grip.add_child(sword)
	sword.z_index = 13
	blade.texture = preload("res://characters/steel.svg")
	blade.centered = false
	blade.offset = Vector2(0,-156)
	blade.position = Vector2(21,0)
	blade.scale = Vector2(0.082,0.10)
	sword.add_child(blade)
	handle.texture = preload("res://characters/koharu/katana_grip.svg")
	handle.centered = false
	handle.offset = Vector2(-300,-160)
	handle.scale = Vector2(0.096,0.096)
	sword.add_child(handle)
	sword.visible = false
	z_index = 14
	var field := GradientTexture2D.new()
	field.width = 218
	field.height = 266
	field.gradient = Gradient.new()
	aura.texture = field
	aura.position = Vector2(0,-93)
	aura.z_index = 0
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://characters/aura.gdshader")
	aura.material = shader
	rig.add_child(aura)
	aura.visible = false

func cast(slot: int) -> void:
	if action>=0:
		if elapsed>0.08: next = slot
		return
	melee = slot==0
	if melee:
		action = combo
		combo = (combo+1)%3
	else:
		action = slot+2
		combo = 0
	elapsed = 0.0
	timeout = 0.84

func dash_step(dt: float) -> float:
	return 340.0*(smoothstep(0.10,0.22,elapsed+dt)-smoothstep(0.10,0.22,elapsed))

func animate_pose(dt: float) -> void:

	buff = maxf(0,buff-dt)
	timeout -= dt
	if timeout<=0: combo = 0
	var foot := int(rig.phase*2)
	if rig.gait>0.45 and foot!=last_foot:
		for i in 5:
			dust.append(Vector3(rig.position.x-rig.scale.x*(14+randf()*18),rig.position.y-randf()*6,randf()*0.06))
	last_foot = foot
	for i in range(dust.size()-1,-1,-1):
		dust[i].z += dt
		if dust[i].z>0.31: dust.remove_at(i)
	rig.crouch = 0.0
	rig.advance = 0.0
	if action>=0:
		elapsed += dt
		if elapsed>=TIMES[action]:
			action = -1
			if next>=0:
				cast(next)
				next = -1
	var guarding: bool = melee and (action>=0 or (timeout>0.23 and rig.gait<0.1))
	guard = move_toward(guard,1.0 if guarding else 0.0,dt*14.0)
	if guard>0:
		arm.rotation = lerpf(arm.rotation,-0.69,guard)
		arm.bend = lerpf(arm.bend,-1.19,guard)
		sword.rotation = -0.87-arm.rotation-arm.bend-arm.get_parent().rotation
		blade.scale.x = 0.082
		rig.crouch = 5*guard
	if action>=0: perform(elapsed/TIMES[action],dt)
	sword.visible = guard>0.42 or action>=0 and action!=6 and elapsed>0.045 and elapsed<TIMES[action]-0.058
	# Keep the wrapped handle behind the hand, within the wrist's range.
	sword.rotation = clampf(wrapf(sword.rotation,-PI,PI),-1.0,0.94)
	arm.wrist = clampf(sword.rotation*0.48,-0.36,0.41) if sword.visible else 0.0
	arm.layer = 14 if sword.visible else 11

	aura.visible = buff>0
	if buff>0:
		aura.material.set_shader_parameter("power",minf(1,buff)*minf(1,(60-buff)*7))
	queue_redraw()

func perform(t: float,dt: float) -> void:
	var load_up := smoothstep(0,0.25,t)
	var cut := smoothstep(0.25,0.53,t)
	var settle := 1.0-smoothstep(0.63,1,t)
	var weight := load_up*settle

	var body: Bone2D = rig.get_node("Hips/Body")
	var head: Bone2D = body.get_node("Neck/Head")
	var far: Bone2D = body.get_node("FarArm")

	if action==6:
		var release := smoothstep(0.32,0.54,t)
		rig.crouch = weight*14*(1-release)
		body.rotation += weight*(0.32-0.45*release)
		head.rotation -= weight*0.23
		arm.rotation += weight*(-0.53+1.58*release)
		far.rotation -= weight*(-0.53+1.58*release)
		arm.bend -= weight*1.56*(1-release)

		if t>=0.4 and (elapsed-dt)/TIMES[action]<0.4: buff = 60.0
		return
	var intent := Vector3(-1.68,-1.32,-2.33)
	var finish := Vector3(-0.61,-0.12,0.42)
	var push := 10.0
	match action:
		1,5:
			intent = Vector3(0.61,-1.79,-2.14)
			finish = Vector3(-1.38,-0.18,-0.51)
			push = 17.0
		2,4:
			intent = Vector3(0.42,-2.0,-0.13)
			finish = Vector3(-0.98,-0.07,-0.06)
			push = 19.0
		3:
			intent = Vector3(0.76,-1.25,-1.43)
			finish = Vector3(-1.05,-0.51,0.32)
			push = 19.0
	var angles := intent.lerp(finish,cut)
	rig.crouch = lerpf(rig.crouch,6+5*cut,weight)
	rig.advance = lerpf(-6,push,cut)*weight
	body.rotation += weight*lerpf(-0.15,0.4,cut)
	head.rotation -= 0.7*weight*lerpf(-0.15,0.4,cut)

	far.rotation += weight*lerpf(-0.45,1.05,cut)
	arm.rotation = lerpf(arm.rotation,angles.x-body.rotation,weight)
	arm.bend = lerpf(arm.bend,angles.y,weight)
	sword.rotation = (lerpf(-0.87,angles.z,weight) if melee else angles.z)-arm.rotation-arm.bend-body.rotation
	blade.scale.x = 0.082*(maxf(0.24,absf(cos(cut*PI))) if action in [1,5] else 1.0)

func draw_bolt(path: PackedVector2Array, tint: Color, width: float) -> void:
	var strip := PackedVector2Array()
	var colors := PackedColorArray()
	strip.resize(path.size()*2)
	colors.resize(strip.size())
	for i in path.size():
		var u := float(i)/(path.size()-1)
		var taper := pow(maxf(0.001,sin(u*PI)),0.72)
		var offset := Vector2.DOWN*width*taper*0.5
		strip[i] = path[i]+offset
		strip[-1-i] = path[i]-offset
		colors[i] = Color(tint,tint.a*taper)
		colors[-1-i] = colors[i]
	draw_polygon(strip,colors)

func _draw() -> void:
	for mote in dust:
		var t := mote.z/0.31
		draw_circle(to_local(Vector2(mote.x,mote.y))-Vector2(0,t*21),3+6*t,Color(1,1,1,(1-t)*0.8),true,-1,true)
	if action<0: return
	var t: float = elapsed/TIMES[action]
	var release := smoothstep(0.20,0.4,t)
	var fade := 1.0-smoothstep(0.59,1,t)
	if action==4 and release>0:
		var width := 895.0*release
		var tip: float = 80+730*t
		draw_texture_rect(DRAGON,Rect2(tip-width,-247,width,302),false,Color(Color.WHITE,fade))
	if action==3:
		for i in 13:
			var x := (i*59%83)*1.0
			var p := Vector2(47-x,-28-i*9.0)
			var tail := p-Vector2((170+i*17)*release,0)
			var col := Color("2c5de3") if i%2 else Color("22ccee")
			if release>0: draw_colored_polygon(PackedVector2Array([p,tail+Vector2(45,3),tail,tail-Vector2(-55,3)]),Color(col,fade*release*0.56))
			draw_line(p,tail,Color(0.91,1,1,fade*release),1.3,true)
	if action==5 and release>0.01:
		var center := Vector2(15,-93)
		var power := release*fade
		for j in 3:
			var bolt := PackedVector2Array()
			for i in 49:
				var u := i/48.0
				var x := (u-0.5)*610*release
				var bend := (17*j*sin(9*u-14*t+j)+sin(i*43+j*31+t*23)*8)*sin(PI*u)
				bolt.append(center+Vector2(x,x*0.34+bend))
			var k := power/(1.0+j)
			draw_bolt(bolt,Color(0.31,0.08,0.96,0.32*k),40*k)
			draw_bolt(bolt,Color(0.13,0.28,1,0.76*k),21*k)
			draw_bolt(bolt,Color(0.14,0.94,1,power),9*k)
			draw_bolt(bolt,Color(1,1,1,power),3*k)
		for i in 64:
			var d := Vector2.from_angle(i*2.4+0.3*t)
			var p := center+d*(45+115*absf(sin(23*i)))*t*1.8
			var n := d.orthogonal()*(1+i%5)*power
			var tip := d*(8+i%19)*release
			draw_colored_polygon(PackedVector2Array([p-tip,p+n,p+tip,p-n]),Color(0.35,0.86,1,power))
			draw_line(p-tip,p+tip,Color(1,1,1,power),1.5,true)
	if action==6:
		var radius := 154.0*release
		if radius<=1: return
		draw_set_transform(Vector2(0,-28),0,Vector2(1,0.32))
		for i in 48:
			var theta := t*4+i*2.4
			var origin := Vector2.from_angle(theta)*radius*(0.78+0.42*sin(17*i))
			origin.y -= 220*sin(t*PI)*sin(i*58)
			var d := Vector2.from_angle(theta+1.2)*release
			var n := d.orthogonal()*3
			draw_colored_polygon(PackedVector2Array([origin-14*d,origin+n,origin+6*d,origin-n]),Color(0.58,0.95,1,fade))
		for j in 14:
			var start := t*TAU*1.4+j*2.4
			var trail := PackedVector2Array()
			for i in 24:
				var u := i/23.0
				trail.append(Vector2.from_angle(start+u*1.5)*radius*(0.64+0.023*j+0.16*u+0.04*sin(11*u+3*j+t*19)))
			draw_polyline(trail,Color(0.01,0.24,0.89,0.54*fade),12,true)
			draw_polyline(trail,Color(0.17,0.93,1,0.88*fade),6,true)
			draw_polyline(trail,Color(1,1,1,fade),2,true)
