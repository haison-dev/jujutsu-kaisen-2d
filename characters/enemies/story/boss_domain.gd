extends RefCounted

# The special phase of a boss. It opens once per fight and its circle never moves.
# The drawing layer only reads phase, phase_progress, center, radius and pulse_age.
enum Phase { IDLE, WINDUP, ACTIVE, RECOVERY }

const HP_SHARE := 0.5
# Sukuna and Mahito expand a domain. Todo, Toji and Hanami have special phases made for this game.
# seconds: warning, cuts, recovery. beats: seconds after the warning, at least 0.55 apart, because
# a hit protects the player that long. curse: share of the damage that counts as cursed energy.
# around_player: the circle opens under the player instead of the boss.
# blink: the boss swaps to the other side of the circle when the warning ends.
const RULES := {
	&"sukuna": {"seconds": [1.5, 4.0, 0.9], "radius": 420.0, "beats": [0.0, 0.8, 1.6, 2.4, 3.2], "damage": 12, "curse": 1.0},
	&"todo": {"seconds": [1.1, 0.8, 1.2], "radius": 200.0, "beats": [0.4], "damage": 24, "curse": 0.0, "around_player": true, "blink": true},
	&"toji": {"seconds": [1.0, 1.4, 0.9], "radius": 270.0, "beats": [0.0, 0.8], "damage": 18, "curse": 0.0},
	&"hanami": {"seconds": [1.3, 3.2, 1.0], "radius": 360.0, "beats": [0.0, 0.9, 1.8, 2.7], "damage": 12, "curse": 1.0},
	&"mahito": {"seconds": [1.0, 1.0, 0.9], "radius": 250.0, "beats": [0.0, 0.6], "damage": 17, "curse": 1.0},
}

var rules: Dictionary
var phase := Phase.IDLE
var center := Vector2.ZERO
var radius: float
# Seconds since the last cut. INF until the first one.
var pulse_age := INF
var spent := false
var running: bool:
	get: return phase != Phase.IDLE
var phase_progress: float:
	get: return clampf(_elapsed / _length(), 0.0, 1.0) if running else 0.0

var _elapsed := 0.0
var _beat := 0

func _init(who: StringName) -> void:
	rules = RULES[who]
	radius = rules.radius

func reset() -> void:
	cancel()
	spent = false

# Ends this phase but does not allow a second one in the same fight.
func cancel() -> void:
	phase = Phase.IDLE
	pulse_age = INF
	_elapsed = 0.0
	_beat = 0

func ready(hp: int, max_hp: int) -> bool:
	return not spent and not running and hp > 0 and hp <= max_hp * HP_SHARE

func open(boss: Vector2, player: Vector2) -> void:
	cancel()
	spent = true
	center = player if rules.get("around_player", false) else boss
	phase = Phase.WINDUP

func contains(point: Vector2, projection: Vector2) -> bool:
	return ((point - center) / projection).length() <= radius

# Returns how many cuts landed during this step. Leftover time carries into the next phase.
func advance(dt: float) -> int:
	var cuts := 0
	while running and dt > 0.0:
		var cutting: bool = phase == Phase.ACTIVE and _beat < rules.beats.size()
		var stop: float = rules.beats[_beat] if cutting else _length()
		var step := minf(dt, stop - _elapsed)
		_elapsed += step
		pulse_age += step
		dt -= step
		if _elapsed < stop: continue
		if cutting:
			cuts += 1
			pulse_age = 0.0
			_beat += 1
		else:
			_finish_phase()
	return cuts

func _length() -> float:
	return rules.seconds[phase - 1]

func _finish_phase() -> void:
	_elapsed = 0.0
	match phase:
		Phase.WINDUP: phase = Phase.ACTIVE
		Phase.ACTIVE: phase = Phase.RECOVERY
		_: cancel()
