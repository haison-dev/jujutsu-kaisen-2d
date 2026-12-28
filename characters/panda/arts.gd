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

func _init() -> void:
	moves = [
		{"time": 0.40, "impact": 0.16},
		{"time": 0.44, "impact": 0.18},
		{"time": 0.56, "impact": 0.24},
		{"time": 0.70, "impact": 0.30},
		{"time": 0.74, "impact": 0.34},
		{"time": 0.88, "impact": 0.42},
		{"time": 0.80, "impact": 0.32},
	]
	reach = [0.0, 480.0, 190.0, 0.0, 480.0]

func _move(before: float) -> void:
	if action != 3:
		super(before)
	elif _victim >= 0:
		_glide(before, RUSH_FROM, stage.strike.landing(leap_from, aim, stage.constrain))

func _strike(target: Target) -> void:
	match action:
		3: _rush(target)
		4: _slam()
		5: _palm(target)
		_: _hit(target)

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
	stage.combat.shield = maxi(stage.combat.shield, roundi(shield * stage.progress.max_life))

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
	return true
