extends Node2D
# One trial fighter on screen: idle, run, blow and the ways between them, as in characters/yuji/figure.gd.
const Body := preload("res://characters/figure/body.gd")
const Runner := preload("res://characters/figure/runner_pieces.gd")
const Stand := preload("res://characters/figure/stand.gd")
const Moves := preload("res://characters/figure/fight_moves.gd")
const SETTLE := 0.13
const SETTLE_DISTANCE := 50.0
const UNIT := 196.0 / 1330.0

var moves: Moves
var parts: Resource
var pose := Body.new()
var look := ""
var phase := 0.0
var run_weight := 0.0
var axis := Vector2.RIGHT
var action := -1
var _sets := {}
var _keys: Array = []
var _clock := 0.0
var _rest_from := 0.0

func _init(course: Moves, sheet: Resource) -> void:
	moves = course
	parts = sheet
	idle(0.0)

func display(next: Body, id: String) -> void:
	pose = next
	if id != look:
		if look: _sets[look].hide()
		if not _sets.has(id):
			_sets[id] = Stand.skin(moves.who) if id == "stand" else moves.create_skin(id, parts)
			add_child(_sets[id])
		_sets[id].show()
		look = id
	if _sets[id].form: pose = _sets[id].form.posture(_sets[id].set_data, pose)
	_sets[id].show_pose(pose)

func idle(seconds: float, dt := 0.0) -> void:
	_clock = seconds
	action = -1
	run_weight = maxf(0.0, run_weight - dt / SETTLE) if dt > 0.0 else 0.0
	_travel()

func run(distance: float, direction := Vector2.RIGHT) -> void:
	if run_weight == 0.0: phase = 0.0
	action = -1
	axis = direction
	run_weight = minf(1.0, run_weight + distance / SETTLE_DISTANCE)
	phase = fposmod(phase + distance / (moves.Stride.STRIDE * UNIT), 1.0)
	_travel()

func _travel() -> void:
	var next := Stand.pose(moves.who, _clock - _rest_from)
	if run_weight > 0.0: next.mix(moves.run(phase, axis), smoothstep(0.0, 1.0, run_weight))
	display(next, "run" if run_weight > 0.5 else "stand")

func attack(id: int) -> void:
	var rest := Body.new()
	rest.copy(pose)
	action = id
	run_weight = 0.0
	_keys = moves.keys(id, rest)
	Stand.connect_keys(_keys, look, moves.who)

func strike(elapsed: float) -> void:
	var shot := Moves.sample(_keys, elapsed)
	display(shot[0], shot[1])

func rest(seconds: float) -> void:
	_rest_from = seconds
	idle(seconds)

func skin() -> Runner:
	return _sets[look]

func short() -> float:
	var worst := 0.0
	for set_node: Runner in _sets.values(): worst = maxf(worst, set_node.short)
	return worst
