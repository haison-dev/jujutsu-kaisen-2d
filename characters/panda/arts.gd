extends "res://world/combat/class_arts.gd"

# Panda fights up close. The rush opens, the slam holds the crowd and the palm breaks armour.
const RUSH_FROM := 0.12
const RUSH_RADIUS := 150.0
const RUSH_STUN := 0.8
const SLAM_RADIUS := 230.0
const SLAM_SLOW := 0.30
const SLAM_SECONDS := 2.0
const SLAM_SHIELD := 0.08
const PIERCE := 0.20
const ECHO_DELAY := 0.20
const GUARD := 7
const HORN := 8
const QUAKE := 9
const CORES := 10
const GUARD_RADIUS := 420.0
const GUARD_SECONDS := 4.0
const GUARD_REDUCTION := 0.20
# Those he calls over stop this far from him.
const GUARD_GAP := 130.0
const HORN_FROM := 0.12
const HORN_WIDTH := 95.0
# The charge carries on a little behind the target.
const HORN_PAST := 90.0
const HORN_STUN := 1.0
const QUAKE_RINGS := [240.0, 340.0]
const CORES_RADIUS := 230.0
const CORES_SHIELD := 0.10
const CROWD := 8

func _init() -> void:
	moves = [
		{"time": 0.40, "impact": 0.16},
		{"time": 0.44, "impact": 0.18},
		{"time": 0.56, "impact": 0.24},
		{"time": 0.70, "impact": 0.30},
		{"time": 0.74, "impact": 0.34},
		{"time": 0.88, "impact": 0.42},
		{"time": 0.80, "impact": 0.32},
		{"time": 0.70, "impact": 0.28, "look": 6, "radius": GUARD_RADIUS, "around": true},
		{"time": 0.82, "impact": 0.34, "look": 3, "area": true},
		{"time": 1.20, "impact": 0.42, "beats": [0.42, 0.82], "look": 4, "radius": QUAKE_RINGS, "around": true, "area": true},
		{"time": 1.60, "impact": 0.34, "beats": [0.34, 0.74, 1.18], "look": 4, "radius": CORES_RADIUS, "around": true, "area": true},
	]
	reach = [0.0, 480.0, 190.0, 0.0, 480.0, -1.0, 480.0, 190.0, 190.0]

func _move(before: float) -> void:
	if action not in [3, HORN]:
		super(before)
	elif _victim >= 0:
		_glide(before, RUSH_FROM if action == 3 else HORN_FROM, stage.strike.landing(leap_from, aim, stage.constrain))

func _strike(target: Target) -> void:
	match action:
		3: _rush(target)
		4: _slam()
		5: _palm(target)
		GUARD: _guard()
		HORN: _charge()
		QUAKE: _shake()
		CORES: _join_cores()
		_: _hit(target)

func _guard() -> void:
	var branch := _branch()
	_raise_shield(stage.progress.lessons.value("guard_stance") / 100.0 * float(branch.get("shield_scale", 1.0)))
	stage.combat.last(GUARD - 2, GUARD_SECONDS, "reduction", GUARD_REDUCTION)
	for target in _crowd():
		points.append(target.position)
		var gap := ((target.position - stage.hero.position) / stage.PROJECT).length()
		if gap > GUARD_GAP: _throw(target, stage.hero.position, GUARD_GAP - gap)
		if branch.has("slow"): target.apply_control(target.ControlKind.SLOW, branch.seconds, stage.progress.stat("control"), branch.slow)
	# Practising takes an opponent.
	connected = not points.is_empty()

func _raise_shield(share: float) -> void:
	stage.combat.shield = maxi(stage.combat.shield, roundi(share * stage.progress.max_life))

# Everyone along the way, from where the charge began to just behind the target.
func _charge() -> void:
	var branch := _branch()
	var from := leap_from / stage.PROJECT
	var way := aim / stage.PROJECT - from
	var to := from + way + (Vector2(facing, 0) if way.is_zero_approx() else way.normalized()) * HORN_PAST
	var width := HORN_WIDTH * (1.0 + float(branch.get("width_bonus", 0.0)))
	var spared := stage.auto_combat.focus.spared()
	for target: Target in stage.targets.duplicate():
		if not is_instance_valid(target) or target.hp <= 0 or target == spared: continue
		var at := target.position / stage.PROJECT
		if at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to)) > width: continue
		_hit(target)
		if is_instance_valid(target): target.apply_control(target.ControlKind.STUN, HORN_STUN * float(branch.get("stun_scale", 1.0)), stage.progress.stat("control"))

func _shake() -> void:
	var power := 1.0 + float(_branch().get("finisher", 0.0)) if _resolved else 1.0
	for target in _crowd(CROWD): _hit(target, power)

func _join_cores() -> void:
	var branch := _branch()
	var power := 1.0 + float(branch.get("finisher", 0.0)) if _resolved else 1.0
	for target in _crowd(CROWD): _hit(target, power)
	if _resolved and connected: _raise_shield(CORES_SHIELD * float(branch.get("shield_scale", 1.0)))

func _rush(primary: Target) -> void:
	var branch := _branch()
	var stun := RUSH_STUN * float(branch.get("stun_scale", 1.0))
	for target in _around(primary.position, RUSH_RADIUS * (1.0 + float(branch.get("radius_bonus", 0.0)))):
		_hit(target)
		if is_instance_valid(target): target.apply_control(target.ControlKind.STUN, stun, stage.progress.stat("control"))

func _slam() -> void:
	var branch := _branch()
	for target in _around(stage.hero.position, SLAM_RADIUS * (1.0 + float(branch.get("radius_bonus", 0.0)))):
		_hit(target)
		if is_instance_valid(target): target.apply_control(target.ControlKind.SLOW, SLAM_SECONDS, stage.progress.stat("control"), SLAM_SLOW)
	if not connected: return
	var shield := SLAM_SHIELD * float(branch.get("shield_scale", 1.0))
	_raise_shield(shield)

# The force passes through a guard and into those close by. One branch sends it through twice.
func _palm(target: Target) -> void:
	var branch := _branch()
	var power := 1.0 + float(branch.get("primary_bonus", 0.0))
	var pierce := PIERCE + float(branch.get("pierce", 0.0))
	var near := stage.combat.neighbors("drumming_beat", target, stage.targets)
	_hit(target, power, pierce)
	if branch.has("echo") and target.hp > 0: _echo(target, branch)
	stage.combat.spread("drumming_beat", target, near, _base(), _curse_weight(), power * _boost(target), stage.progress, pierce)

func _echo(target: Target, branch: Dictionary) -> void:
	var progress := stage.progress
	target.echo_critical = stage.combat.rng.randf() < progress.stat("crit")
	target.echo_timer = ECHO_DELAY
	target.echo_damage = stage.combat.outgoing(_base(), _curse_weight(), float(branch.echo) * _boost(target), target, progress, PIERCE)
	target.echo_multiplier = progress.stat("crit_damage")
	target.echo_slow = branch.get("slow", 0.0)
	target.echo_slow_duration = branch.get("seconds", 0.0)
	target.echo_control = progress.stat("control") if target.echo_slow > 0.0 else 0.0

# The rush is for closing in or for a crowd. Standing next to one enemy, fists cost nothing.
func worth(slot: int, mob: Target) -> bool:
	match slot:
		1: return mob.boss or mob.level == 0 or not stage.strike.in_reach(0, stage.hero.position, mob.position) or _around(mob.position, RUSH_RADIUS).size() > 1
		2: return mob.boss or mob.level == 0 or _around(stage.hero.position, SLAM_RADIUS).size() > 1 or stage.life * 2 < stage.max_life
		5: return stage.combat.engaged > 0.0 and stage.combat.shield * 20 < stage.max_life and stage.life * 10 < stage.max_life * 6
		6: return mob.boss or not stage.strike.in_reach(0, stage.hero.position, mob.position) or _count_around(mob.position, HORN_WIDTH) >= 2
		7: return _count_around(stage.hero.position, QUAKE_RINGS[0]) >= 3
		8: return mob.boss or _count_around(stage.hero.position, CORES_RADIUS) >= 3
	return true
