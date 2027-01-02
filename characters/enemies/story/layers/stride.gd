extends RefCounted
# Alternate a planted foot and a swinging foot. Distances are measured in the
# drawing's units, before mirroring. A turn never moves the planted ankle.
const Run := preload("res://characters/yuji/run_pose.gd")
const Moves := preload("res://characters/yuji/moves.gd")
const RUN_SCALE := 0.18
const RUN_STRIDE := Run.STRIDE * RUN_SCALE
var runner: Run
var run_pose: Moves.Body
var run_weight := 0.0
var planted := -1
var phase := 0.0
var weight := 0.0
var swing := 0.0
var feet: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _from := Vector2.ZERO
var _previous := Vector2.ZERO
var _side := 1.0

func reset(position: Vector2, side: float, stance: float) -> void:
	_previous = position
	_side = side
	feet[0] = Vector2(stance, 0)
	feet[1] = Vector2(-stance, 0)
	planted = -1
	phase = 0.0
	weight = 0.0
	swing = 0.0
	run_weight = 0.0
	run_pose = null

func is_settled(stance: float) -> bool:
	return run_weight == 0.0 and weight == 0.0 and feet[0] == Vector2(stance, 0) and feet[1] == Vector2(-stance, 0)

func advance(dt: float, position: Vector2, projection: Vector2, side: float, size: float, profile: Dictionary) -> void:
	var step := (position - _previous) / size
	_previous = position
	var stance: float = profile.stance[1]
	var distance := (step / projection).length()
	step.x *= side
	if runner and distance < profile.stride and distance * size > 260.0 * dt:
		_side = side
		_run(dt, step, distance)
		return
	if _side != side:
		feet.reverse()
		for i in 2: feet[i].x *= -1
		_side = side
		planted = -1
	if distance < 0.0001 or distance > profile.stride or run_weight > 0.0:
		var settle_speed := 900.0 if run_weight > 0.0 else 510.0
		run_weight = move_toward(run_weight, 0.0, dt * 10.0)
		planted = -1
		weight = move_toward(weight, 0.0, dt * 8.0)
		swing = move_toward(swing, 0.0, dt * 8.0)
		for i in 2:
			feet[i] = feet[i].move_toward(Vector2(stance if i == 0 else -stance, 0), dt * settle_speed)
		return
	if planted < 0:
		planted = 0 if feet[0].dot(step) >= feet[1].dot(step) else 1
		phase = 0.0
		_from = feet[1 - planted]
	weight = move_toward(weight, 1.0, minf(distance / 15.0, dt * 10.0))
	var span: float = profile.stride * 0.5
	var direction := step / distance
	while distance > 0.0001:
		var travel := minf(distance, span * (1.0 - phase))
		distance -= travel
		phase = minf(1.0, phase + travel / span)
		feet[planted] -= direction * travel
		var lifted := 1 - planted
		var landing := direction * span * 0.5
		landing.x += (1.0 - absf(direction.x)) * (18 if lifted == 0 else -18)
		# The sole leaves and rejoins the floor at ground speed.
		var arc := phase * (1.0 - phase)
		feet[lifted] = _from.lerp(landing, smoothstep(0.0, 1.0, phase))
		feet[lifted] -= direction * span * arc * (1.0 - 2.0 * phase)
		feet[lifted].y -= 16.0 * arc * arc * profile.lift
		if phase >= 0.99999:
			_from = feet[planted]
			planted = lifted
			phase = 0.0
	var target := (1.0 if planted == 0 else -1.0) * cos(phase * PI) * weight
	swing = move_toward(swing, target, dt * 18.0)

func _run(dt: float, step: Vector2, distance: float) -> void:
	if run_weight == 0.0:
		phase = 0.0
	run_weight = move_toward(run_weight, 1.0, dt * 10.0)
	weight = maxf(weight, run_weight)
	phase = fposmod(phase + distance / RUN_STRIDE, 1.0)
	# Keep the combat anchors and the running drawing in the same local units.
	run_pose = Moves.run(phase, runner, step / distance)
	run_pose.hips *= RUN_SCALE
	run_pose.collar *= RUN_SCALE
	run_pose.bounce *= RUN_SCALE
	planted = -1
	for i in 2:
		run_pose.shoulder[i] *= RUN_SCALE
		run_pose.hip[i] *= RUN_SCALE
		run_pose.ankle[i] *= RUN_SCALE
		if runner.planted(phase, i): planted = i
