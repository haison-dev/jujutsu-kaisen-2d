extends RefCounted
# One cycle per stride, including short approaches and the trip home.
const Run := preload("res://characters/yuji/run_pose.gd")
const Moves := preload("res://characters/yuji/moves.gd")
const RUN_SCALE := 0.18
const RUN_STRIDE := Run.STRIDE * RUN_SCALE
var runner := Run.new()
var run_pose: Moves.Body
var run_weight := 0.0
var planted := -1
var phase := 0.0
var weight := 0.0
var swing := 0.0
var feet: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _previous := Vector2.ZERO

func reset(position: Vector2, _side: float, stance: float) -> void:
	_previous = position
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
	var distance := (step / projection).length()
	step.x *= side
	if distance > 0.0001 and distance < profile.stride:
		_run(dt, step, distance)
	else:
		planted = -1
		run_weight = move_toward(run_weight, 0.0, dt * 10.0)
		weight = run_weight

func _run(dt: float, step: Vector2, distance: float) -> void:
	if run_weight == 0.0:
		phase = 0.0
	run_weight = move_toward(run_weight, 1.0, dt * 10.0)
	weight = run_weight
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
