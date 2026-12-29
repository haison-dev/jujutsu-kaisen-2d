extends Node2D
# Yuji on screen: standing, running, striking and being hit. One world unit is 1 / UNIT picture pixels.
const Body := preload("res://characters/figure/body.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const Runner := preload("res://characters/figure/runner_pieces.gd")
const Atlas := preload("res://characters/figure/part_atlas.gd")
const Skins := preload("res://characters/yuji/skins.gd")
const Moves := preload("res://characters/yuji/moves.gd")
const Stand := preload("res://characters/figure/stand.gd")
const Stride := preload("res://characters/yuji/run_pose.gd")
# Loaded at run time: a preload would build the resource before its script is compiled.
static var parts: Atlas = load("res://characters/yuji/parts.tres")
const HEIGHT := 196.0
const UNIT := HEIGHT / 1330.0
const CYCLE := Stand.CYCLE
const STRIDE := Stride.STRIDE * UNIT
# Seconds and distance to change between standing and running.
const SETTLE := 0.13
const SETTLE_DISTANCE := 50.0
const GHOSTS := 3

var pose := Body.new()
var look := ""
var phase := 0.0
var run_weight := 0.0
var axis := Vector2.RIGHT
var action := -1
var _striking_side := 0
var _stride := Stride.new()
var _sets := {}
var _canvas := Node2D.new()
var _ghosts: Array[CanvasGroup] = []
var _keys: Array = []
var _clock := 0.0
var _rest_from := 0.0

static func validation_error() -> String:
	return parts.validation_error(Skins.parts())

func _init() -> void:
	name = "Figure"
	_canvas.scale = Vector2.ONE * UNIT
	add_child(_canvas)
	idle(0.0)

func display(next: Body, id: String) -> void:
	pose = next
	if id != look:
		if look: _sets[look].hide()
		if not _sets.has(id):
			match id:
				"stand": _sets[id] = Stand.skin("yuji")
				"flurry", "smash", "black_chain":
					# The back arm turns broadside on the two crosses. Keep the idle atlas unchanged.
					var crouch := Stand.of("yuji").duplicate(true)
					if id == "smash": crouch.heading = Vector2(0.93, -0.49)
					if id == "black_chain": crouch.heading = Vector2(0.74, -0.25)
					_sets[id] = Runner.new(crouch, Stand.parts)
				"kick": _sets[id] = Runner.new(Skins.of(id), parts)
				_: _sets[id] = Pieces.new(Skins.of(id), parts)
			_canvas.add_child(_sets[id])
		_sets[id].show()
		look = id
	if id == "flurry" or id == "black_chain":
		_sets[id].set_arm_length(1, lerpf(0.98, 1.18, smoothstep(0.6, 1.48, pose.upper[1])))
	_sets[id].show_pose(pose)

# Without dt the figure stands at once. With dt it settles out of the run.
func idle(seconds: float, dt := 0.0) -> void:
	_clock = seconds
	action = -1
	run_weight = maxf(0.0, run_weight - dt / SETTLE) if dt > 0.0 else 0.0
	_travel()

# distance is measured on the ground, direction is the screen travel per unit of it.
func run(distance: float, direction: Vector2) -> void:
	if run_weight == 0.0: phase = 0.0
	action = -1
	axis = direction
	run_weight = minf(1.0, run_weight + distance / SETTLE_DISTANCE)
	phase = fposmod(phase + distance / STRIDE, 1.0)
	_travel()

func _travel() -> void:
	var next := Stand.pose("yuji", _clock - _rest_from)
	if run_weight > 0.0:
		var blend := smoothstep(0.0, 1.0, run_weight)
		next.mix(Moves.run(phase, _stride, axis), blend)
		if blend < 1.0: Moves.align_collar(next, "run", blend, run_weight <= 0.5)
	display(next, "run" if run_weight > 0.5 else "stand")

# Starts from the pose on screen, so an attack never snaps.
func attack(id: int, duration: float, impact: float) -> void:
	var rest := Body.new()
	rest.copy(pose)
	action = id
	_striking_side = Moves.SIDES[id]
	run_weight = 0.0
	_keys = Moves.keys_for(id, rest, duration, impact)
	Stand.connect_keys(_keys, look, "yuji")
	clear_trails()

func strike(elapsed: float) -> void:
	if action == Moves.FLURRY or action == Moves.FLASH_CHAIN:
		_striking_side = Moves.strike_index(action, elapsed) % 2
	var shot := Moves.sample(_keys, elapsed)
	display(shot[0], shot[1])

# Every action ends in the first moment of the idle cycle.
func rest(seconds: float) -> void:
	_rest_from = seconds
	idle(seconds)

# 0: striking fist, 1: guarding fist, 2: striking elbow. Global positions.
func mark(index: int) -> Vector2:
	var side := _striking_side if action >= 0 else 0
	var skin: Pieces = _sets[look]
	if index == 2: return _canvas.to_global(skin.elbow(pose, side))
	return _canvas.to_global(skin.fist(pose, side if index == 0 else 1 - side))

func foot(side: int) -> Vector2:
	return _canvas.to_global(_sets[look].feet[side])

func planted(side: int) -> bool:
	return run_weight == 0.0 or (run_weight == 1.0 and _stride.planted(phase, side))

# Where the head joins the collar.
func neck() -> Vector2:
	var d: Dictionary = _sets[look].set_data
	return _canvas.to_global(Pieces.head_at(d, pose))

func clear_trails() -> void:
	for ghost in _ghosts: ghost.hide()

# A tinted copy of the current pose, shifted in world units.
func show_trail(index: int, shift: Vector2, tint: Color) -> void:
	while _ghosts.size() < GHOSTS:
		var ghost := CanvasGroup.new()
		ghost.add_child(Pieces.new(Skins.of("cross"), parts))
		ghost.scale = _canvas.scale
		ghost.hide()
		add_child(ghost)
		move_child(ghost, 0)
		_ghosts.append(ghost)
	var copy := _ghosts[index - 1]
	copy.position = shift
	copy.self_modulate = tint
	copy.get_child(0).show_pose(pose)
	copy.show()
