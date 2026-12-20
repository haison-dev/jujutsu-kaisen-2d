extends Node2D

const TIMES := [0.37,0.44,0.47,0.42,0.53,0.64,0.72]
const DRAGON := preload("res://characters/fx/water_dragon.png")
const SHEETS := [
	preload("res://characters/fx/dash.png"),
	preload("res://characters/fx/tide.png"),
	preload("res://characters/fx/storm.png"),
	preload("res://characters/fx/bloom.png"),
]
const TILE := Vector2(336, 152)
var tide_material := ShaderMaterial.new()
var fx_frame := -1
var fx_action := -1
var aura_time := 0.0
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
	tide_material.shader = preload("res://characters/fx/sakura.gdshader")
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
	# Draw the spell behind the fighter, keeping the sword arm readable.
	z_index = -1
	texture_filter = TEXTURE_FILTER_NEAREST
	aura.texture = preload("res://characters/fx/aura.png")
	aura.hframes = 4
	aura.vframes = 4
	aura.position = Vector2(0, -96)
	aura.scale = Vector2.ONE * 2
	aura.texture_filter = TEXTURE_FILTER_NEAREST
	aura.z_index = -2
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
	var had_dust := not dust.is_empty()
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

	aura.visible = buff > 0
	if aura.visible:
		aura_time = fmod(aura_time + dt, 1.0)
		aura.frame = int(aura_time * 16)
		aura.modulate.a = minf(1, buff) * minf(1, (60 - buff) * 4)
	else:
		aura_time = 0.0

	# Cache the canvas commands between sprite frames and during idle.
	var frame := -1
	if action >= 3:
		var t: float = elapsed / TIMES[action]
		var start := 0.26 if action == 6 else 0.15
		if t >= start:
			frame = mini(15, int(16 * (t - start) / (1.0 - start)))
	if frame != fx_frame or action != fx_action or not dust.is_empty() or had_dust:
		fx_frame = frame
		if fx_action != action:
			material = tide_material if action == 4 else null
		fx_action = action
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

func _draw() -> void:
	for mote in dust:
		var age := mote.z / 0.31
		var p := to_local(Vector2(mote.x, mote.y)) - Vector2(0, age * 21)
		var size := Vector2(8, 5) * (1.0 - age)
		draw_rect(Rect2(p.round(), size), Color(0.84, 0.94, 1, 0.9))
	if fx_frame < 0:
		return

	var t := fx_frame / 15.0
	var source := Rect2(Vector2(fx_frame % 4, floori(fx_frame / 4.0)) * TILE, TILE)
	var opacity := 1.0 - smoothstep(0.68, 1.05, t)
	var center := Vector2(0, -96)
	if fx_action == 3:
		center.x = 28 + 98 * t
	elif fx_action == 4:
		center.x = lerpf(-98, 355, t)
		center.y += sin(TAU * t) * 12
	var tint := Color(Color.WHITE, opacity)
	var span := TILE
	if fx_action == 4:
		span.x = 155.0 + 96.0 * t
	draw_texture_rect_region(SHEETS[fx_action - 3], Rect2(center - span, span * 2), source, tint)
	if fx_action == 4:
		var size := Vector2(324, 132) * (0.72 + 0.28 * smoothstep(0, 0.25, t))
		var nose := center + Vector2(268, -8)
		draw_texture_rect(DRAGON, Rect2(nose - size * Vector2(1, 0.5), size), false, tint)
