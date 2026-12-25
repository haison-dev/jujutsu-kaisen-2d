extends Node2D

const Rig := preload("res://characters/yuji/locomotion.gd")
const Combo := preload("res://characters/yuji/combo_pose.gd")
const HEAD := preload("res://characters/megumi/head.png")
const SIGNS := preload("res://characters/megumi/hand_seals.png")
# Wrist contacts relative to the shoulder midpoint, far arm first.
const WRISTS := [
	[Vector2(38,18),Vector2(33,9)],
	[Vector2(41,26),Vector2(17,26)],
	[Vector2(40,16),Vector2(34,16)],
	[Vector2(39,18),Vector2(28,13)],
	[Vector2(45,19),Vector2(16,19)],
]
const UNIFORM := preload("res://characters/megumi/uniform.gdshader")
const CHINS := [Vector2(178,93),Vector2(171,98),Vector2(170,100),Vector2(167,93),
	Vector2(178,94),Vector2(172,98),Vector2(166,102),Vector2(174,96)]
const GUARD_CHIN := Vector2(240,151)
const FOOT := Vector2(192,290)
const SCALE := preload("res://world/campus_movement.gd").HERO_SCALE
const Reaction := preload("res://characters/yuji/reaction_pose.gd")
var reaction := Reaction.new()
var rig := Rig.new(Rig.Appearance.SHEET)
var running_head := Sprite2D.new()
var running_cloth := ShaderMaterial.new()
var hands: Array[Sprite2D] = []
var fists: Array[Sprite2D] = []
var last_step := -1
var combo := -1
var last_hit := -INF

func _init() -> void:
	position = FOOT
	scale = Vector2.ONE*SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(rig)
	var collar := ShaderMaterial.new()
	collar.shader = UNIFORM
	collar.set_shader_parameter("waist",rig.PROFILE.pivots[&"torso"])
	var shoes := ShaderMaterial.new()
	shoes.shader = UNIFORM
	shoes.set_shader_parameter("boot_line",0.0)
	rig.spine.get_node("Skin").material = collar
	for leg in rig.legs:
		leg.end.get_node("Skin").material = shoes
		leg.collar.material = shoes
	# The stride and idle paintings have different source scales.
	var upper := ShaderMaterial.new()
	upper.shader = UNIFORM
	upper.set_shader_parameter("chin",GUARD_CHIN)
	upper.set_shader_parameter("unit",1.0/rig.guard.scale.x)
	rig.guard.upper.material = upper
	rig.guard.shoes.material = shoes
	var idle_head := Sprite2D.new()
	rig.guard.upper.add_child(idle_head)
	fit_head(idle_head,GUARD_CHIN,1.0/rig.guard.scale.x)
	running_cloth.shader = UNIFORM
	running_cloth.set_shader_parameter("boot_line",130.0)
	rig.run_cycle.material = running_cloth
	rig.run_cycle.add_child(running_head)
	fit_head(running_head,CHINS[0],1.0)
	fit_head(rig.base_head,Vector2(4,8),1.0)
	for i in 2:
		var wrist := rig.arms[i].end
		fists.append(wrist.get_node("Skin"))
		var hand := Sprite2D.new()
		hand.texture = SIGNS
		hand.region_enabled = true
		hand.region_rect = Rect2(0,64*i,64,64)
		hand.z_index = 10+i
		hand.hide()
		wrist.add_child(hand)
		hands.append(hand)

func fit_head(sprite: Sprite2D, chin: Vector2, factor: float) -> void:
	sprite.texture = HEAD
	sprite.region_enabled = false
	sprite.centered = false
	sprite.offset = -HEAD.get_size()*Vector2(0.55,0.92)
	sprite.scale = Vector2.ONE*(80.0*factor/HEAD.get_width())
	sprite.position = chin

func reset() -> void:
	reaction.clear()
	combo = -1
	last_hit = -INF
	rig.idle(0)

func strike(clock: float) -> void:
	combo = (combo+1)%3 if clock-last_hit <= 0.85 else 0
	last_hit = clock

func sample(dt: float, clock: float, delta: Vector2, facing: float, slot: int, age: float, impact: float) -> void:
	if slot >= 0:
		reaction.clear()
	if slot == 0:
		Combo.apply(rig,maxi(combo,0),clock,dt,age,impact,impact+0.22)
	elif slot > 0:
		seal(slot,clock,age,impact)
	elif not delta.is_zero_approx():
		var distance := (delta/Vector2(1,0.7071)).length()
		rig.run(distance/SCALE,delta*Vector2(facing,1)/distance)
		var step := rig.run_cycle.frame
		if step != last_step:
			last_step = step
			running_head.position = CHINS[step]
			running_cloth.set_shader_parameter("chin",CHINS[step]+Vector2(step*rig.run_cycle.get_rect().size.x,0))
	else:
		rig.idle(clock,dt,reaction.kind == Reaction.Kind.NONE)
	if slot < 0:
		reaction.apply(rig,dt,facing)
	else:
		align_rear_leg()
	var sign_pose := slot > 0 and age >= 0.045 and age < impact+0.15
	for i in 2:
		hands[i].visible = sign_pose
		fists[i].visible = not sign_pose and not rig.stride_skin.active

func align_rear_leg() -> void:
	# Keep the rear thigh under the belt during punches and seals.
	# Preserve the ankle and heel angle so the planted toe stays fixed.
	var leg := rig.legs[1]
	var tilt := leg.upper.rotation + leg.lower.rotation + leg.end.rotation
	var gap := leg.ankle-rig.hips.position-leg.upper.position
	var reach := rig.PROFILE.thigh_length+rig.PROFILE.shin_length-0.1
	var room := sqrt(maxf(0.0,reach*reach-gap.y*gap.y))+gap.x
	leg.upper.position.x += clampf(room,0.0,10.0)
	rig.pose_leg(leg,leg.ankle,tilt)

func seal(slot: int, clock: float, age: float, impact: float) -> void:
	# Hold the feet at the shared guard contacts while the torso shifts.
	rig.idle(clock,0,false)
	var hold := 1.0-smoothstep(impact+0.025,impact+0.22,age)
	var prepare := smoothstep(0,0.09,age)*hold
	var reach := smoothstep(0.075,impact,age)*hold
	var low := slot == 2
	var high := slot == 3
	rig.hips.position.y += 5*prepare+(23 if low else 0)*reach
	rig.spine.rotation += (0.52 if low else (-0.30 if high else 0.10))*reach
	rig.head.rotation -= (0.38 if low else (-0.16 if high else 0.06))*reach
	for i in 2:
		var leg := rig.legs[i]
		rig.pose_leg(leg,leg.ankle,0.0)
		var arm := rig.arms[i]
		var side := 1.0 if i == 0 else -1.0
		rig.blend_arm(arm,-0.48+0.46*side,-2.33-0.46*side,prepare)
		pose_wrist(i,slot,reach)
		var frame := roundi(3*reach)
		hands[i].region_rect = Rect2(64*frame,64*(2*(slot-1)+i),64,64)

func pose_wrist(i: int, slot: int, weight: float) -> void:
	var arm := rig.arms[i]
	var shoulder := Vector2(arm.upper.position.x,0).rotated(rig.spine.rotation)
	var offset: Vector2 = WRISTS[slot-1][i]-shoulder
	var upper := rig.PROFILE.upper_arm_length
	var lower := rig.PROFILE.forearm_length
	var distance := clampf(offset.length(),absf(upper-lower)+0.01,upper+lower)
	var direction := offset.angle()-PI/2
	var bend := acos(clampf((distance*distance-upper*upper-lower*lower)/(2*upper*lower),-1,1))
	var angle := direction+atan2(lower*sin(bend),upper+lower*cos(bend))
	rig.blend_arm(arm,angle,angle-bend,weight)
	arm.end.rotation = -(rig.spine.rotation+arm.upper.rotation+arm.lower.rotation)
