extends Skeleton2D

const STRIDE := 162.0
const STANCE := 0.32
var phase := 0.0
var clock := 0.0
var gait := 0.0


const Arts = preload("res://characters/arts.gd")
var arts := Arts.new()
var crouch := 0.0
var advance := 0.0

func _ready() -> void:
	add_child(arts)
	arts.setup(self)

func pose(dt: float, distance: float, moving: bool) -> void:
	clock += dt
	gait = move_toward(gait,1.0 if moving else 0.0,dt*10.0)
	phase = fposmod(phase+distance/STRIDE,1.0)
	var breath := sin(clock*2.8)
	# Opposite shoulders follow the support foot, with a delayed elbow.
	var beat := cos((phase+0.065)*TAU)
	var lag := cos((phase+0.01)*TAU)
	var bounce := cos((phase-0.15)*TAU*2)
	$Hips.position.y = -80.45+breath*0.1+gait*(7.75+3.6*bounce)
	$Hips/Body.rotation = -0.044+0.012*breath+gait*(0.54+0.035*bounce)
	$Hips/Body.position.y = -15.0+1.75*breath
	$Hips/Body/Neck.rotation = -0.22*$Hips/Body.rotation
	$Hips/Body/Neck/Head.rotation = -0.48*$Hips/Body.rotation+0.018*cos(clock*2.8)

	$Hips/Blade.rotation = -0.015+0.018*breath+gait*(0.81+0.065*bounce)
	# Both shoulders stay in the torso's bind pose throughout the stride.
	$Hips/Body/NearArm.rotation = lerpf(0.20+0.014*breath,-0.04+beat*0.78,gait)
	$Hips/Body/FarArm.rotation = lerpf(-0.159-0.014*breath,-0.04-beat*0.78,gait)
	$Hips/Body/NearArm.bend = lerpf(-0.21,-1.12+0.54*lag,gait)
	$Hips/Body/FarArm.bend = lerpf(0.055,-1.12-0.54*lag,gait)

	arts.animate_pose(dt)
	$Hips/Body/NearArm.deform()
	$Hips/Body/FarArm.deform()
	$Hips.position.x = advance
	$Hips.position.y += crouch
	leg($Hips/NearLeg,phase,-1)
	leg($Hips/FarLeg,fposmod(phase+0.5,1.0),1)


const Limb = preload("res://characters/koharu/limb.gd")

func leg(limb: Limb,t: float,side: float) -> void:

	var lift := 0.0
	var x := STRIDE*(STANCE*0.5-t)
	var pitch := 0.0
	if t>STANCE:
		var swing := (t-STANCE)/(1.0-STANCE)
		# Pull the heel under the sash, then extend the shin before landing.
		lift = 45.0*pow(sin(pow(swing,0.61)*PI),2)
		x += STRIDE*smoothstep(0.23,0.96,swing)
		pitch = 1.37*sin(PI*pow(swing,0.57))**2-0.21*sin(PI*swing)
	var far := side>0
	var depth := (4.0 if far else 0.0)*(1-gait)
	limb.position.y = -depth
	var idle_x := 7.0 if far else -7.0
	var target := Vector2(lerpf(idle_x,x-side*9,gait)+side*crouch*(2.65 if far else 0.65)-advance,-21.0-depth-lift*gait-$Hips.position.y-limb.position.y)
	var a: float = Limb.PIVOT
	var b: float = limb.length-a
	var extent := sqrt(maxf(0.0,(a+b-0.01)**2-target.y**2))
	target.x = clampf(target.x,-extent,extent)
	var r := clampf(target.length(),absf(a-b)+0.01,a+b-0.01)
	var knee := acos(clampf((r*r-a*a-b*b)/(2*a*b),-1,1))
	limb.rotation = target.angle()-PI/2-atan2(b*sin(knee),a+b*cos(knee))
	limb.bend = knee
	var ankle := -limb.rotation-knee+pitch*gait+(0.09 if not far else -0.04)*(1-gait)
	limb.pitch = clampf(ankle,-0.72,0.78)

	limb.deform()

func _draw() -> void:
	draw_set_transform(Vector2(0,-4),0,Vector2(1,0.37))
	draw_circle(Vector2.ZERO,34,Color("11213965"),true,-1,true)
	draw_circle(Vector2.ZERO,25,Color("11213942"),true,-1,true)
