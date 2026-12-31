extends "res://characters/figure/runner_pieces.gd"
# The near knee and shoe pass in front of the frame. The far pair pass behind.
const Stand := preload("res://characters/figure/stand.gd")
const Carriage := preload("res://characters/mounts/carriage.gd")
const HoundLegs := preload("res://characters/mounts/hound_legs.gd")
const UNIT := preload("res://characters/figure/fighter.gd").UNIT
const WHO := {&"brawler": "yuji", &"summoner": "megumi", &"caster": "nobara", &"guardian": "panda"}
var vehicle := Carriage.new()
var body := Body.new()
var targets: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var handles: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var width := 1.0
var gallop: HoundLegs
var _character: String

func _init(id: StringName) -> void:
	var who: String = WHO[id]
	_character = who
	var data := Stand.of(who).duplicate(true)
	# Feet now meet a pedal, a footpeg, or swing freely below the saddle.
	data.erase("ground")
	data.heading = Vector2(0.8, 0.96)
	super(data, Stand.parts)
	width = Stand.PANDA_SCALE if who == "panda" else 1.0
	scale = Vector2.ONE * UNIT * width
	add_child(vehicle)
	move_child(vehicle, mini(parts.shoe1.get_index(), parts.leg1.get_index()))

func mount(id: String) -> void:
	vehicle.change(id)
	vehicle.scale = Vector2.ONE * float(Carriage.FRAME[id][3]) / UNIT
	vehicle.position = -vehicle.seat * vehicle.scale
	if vehicle.hound and not gallop:
		gallop = HoundLegs.new(_character)
		add_child(gallop)
		move_child(gallop, vehicle.get_index())
		gallop.attach(vehicle)
		gallop.dress(form)
	if gallop: gallop.set_legs(vehicle.hound != null, parts)

func wear(garment: Texture2D) -> void:
	super(garment)
	if gallop: gallop.dress(form)

func sample(seconds: float, lift: float) -> void:
	var d := set_data
	var v := vehicle
	var phase := TAU * seconds / Stand.CYCLE
	var pulse := sin(phase * 2.0)
	if v.hound:
		_sample_hound(v.hound.frame, pulse)
		return
	body.spine = 1.0
	var crouch := 0.17 if v.id == "motorbike" else 0.0
	body.hips = Vector2(-4.0, -60.0 + 5.0 * pulse - lift * 30.0)
	if v.id == "bicycle": body.hips += Vector2(7.0 * sin(v.crank), -7.0 * cos(2.0 * v.crank))
	body.lean = 0.245 + 0.08 * v.effort + crouch + 0.012 * pulse + lift * 0.09
	body.collar = trunk(d, body, d.collar)
	body.head = body.lean * 0.18 - sin(phase * 2.0 - 0.5) * 0.022
	body.bounce = pulse
	for side in 2:
		var sign_side := 1.0 if side == 0 else -1.0
		body.hip[side] = body.hips + Vector2(30.0 * sign_side, 10)
		_reach(side, Vector2(10, -4) * sign_side, 0.5)
		var target := Vector2(3.0 + sign_side * 13.0, 105.0)
		var tilt := 0.09
		match v.id:
			"bicycle":
				target = v.pedal(side) - v.seat
				tilt = 0.12 * sin(v.crank) * sign_side
			"motorbike": target = Vector2(17.0 + sign_side * 6, 83.0)
			_:
				target.y = 65.0 / float(Carriage.FRAME[v.id][3])
				target.x += 5.0 * sin(v.phase + sign_side * 0.55) - v.effort * 16.0
				tilt = 0.15 + 0.07 * sin(v.phase - 0.5)
		targets[side] = target * vehicle.scale
		body.pitch[side] = d.sole[side] + tilt
		var shoe: Vector2 = (d.ball[side] - d.ankle[side]) * d.shoe_size[side] * d.scale
		body.ankle[side] = targets[side] - shoe.rotated(tilt)
	show_pose(body)

func _sample_hound(index: int, breath: float) -> void:
	var spring: float = Carriage.Hound.SPRING[index]
	var lag := Carriage.Hound.lag(index)
	if index == Carriage.Hound.REST:
		spring = 0.14 * breath
		lag = spring
	body.hips = Vector2(-6, -46)
	body.lean = 0.355 + 0.059 * spring
	body.spine = 1.0 - 0.016 * spring
	body.collar = trunk(set_data, body, set_data.collar)
	body.head = 0.015 + 0.043 * lag - 0.010 * spring
	body.bounce = lag
	for side in 2:
		var direction := 1.0 if side == 0 else -1.0
		body.hip[side] = body.hips + Vector2(29.0 * direction, 8)
		_reach(side, Vector2(17, -4) * direction, 0.48)
	show_pose(body)

func _leg(side: int, pose: Body) -> void:
	if not vehicle.hound:
		super(side, pose)
		return
	targets[side] = gallop.place_foot(side, pose, vehicle.hound.frame)
	feet[side] = gallop.feet[side]
	if parts.has("skirt"):
		# The hem follows the visible thigh instead of the hidden standing knee.
		var key := "leg" + str(side)
		_give(key, {"at": gallop.parts[key].material.get_shader_parameter("at")})

func _reach(side: int, offset: Vector2, width_ratio: float) -> void:
	var upper := trunk(set_data, body, set_data.shoulder[side])
	upper.x = lerpf((body.hips.x + body.collar.x) * 0.5, upper.x, width_ratio)
	body.shoulder[side] = upper
	handles[side] = vehicle.transform * (vehicle.grip + offset)
	_grasp(side)

func _grasp(side: int) -> void:
	var d := set_data
	var a: float = d.shoulder[side].distance_to(d.elbow[side]) * d.arm[side] * d.scale
	var b: float = (d.elbow[side].distance_to(d.wrist[side]) * d.arm[side] + 75.0 * d.fist[side]) * d.scale
	var gap := handles[side] - body.shoulder[side]
	var span := clampf(gap.length(), absf(a - b) + 1.0, a + b - 1.0)
	var bend := acos(clampf((a * a + span * span - b * b) / (2.0 * a * span), -1.0, 1.0))
	var hinge := gap.normalized().rotated(bend) * a
	body.upper[side] = down(hinge)
	body.lower[side] = down(gap - hinge)
