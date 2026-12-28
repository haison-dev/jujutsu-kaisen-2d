extends "res://world/combat/class_arts.gd"

const Curse := preload("res://characters/enemies/forest_curse.gd")
# Straw Doll Technique. Nails stay in a target until Hairpin blows them up.
const VOLLEY_RADIUS := 230.0
const VOLLEY_TARGETS := 5
const BLAST_RADIUS := 150.0
const DETONATION_RANGE := 760.0
# The share of a blast that reaches someone standing next to the nails.
const SPLASH := 0.5
const NAIL_BLAST := 0.45
const NAIL_RESONANCE := 0.25
const PIERCE := 0.15
# Auto backs off from anyone this close, then has to fight for a moment before doing it again.
const CROWDED := 190.0
const STEP_BACK := 330.0
const STEP_SECONDS := 0.7
const STEP_REST := 2.0
var _step_until := 0.0
var _step_after := 0.0

func _init() -> void:
	kites = true
	moves = [
		{"time": 0.36, "release": 0.10, "impact": 0.17},
		{"time": 0.36, "release": 0.10, "impact": 0.17},
		{"time": 0.48, "release": 0.16, "impact": 0.23},
		{"time": 0.58, "release": 0.20, "impact": 0.28},
		{"time": 0.66, "impact": 0.30},
		{"time": 0.90, "impact": 0.46},
		{"time": 0.72, "impact": 0.29},
	]
	reach = [520.0, 520.0, 520.0, 520.0, 520.0]

func _strike(target: Target) -> void:
	match action:
		2:
			_hit(target)
			target.pin()
		3: _volley(target)
		4: _hairpin(target)
		5: _resonance(target)
		_: _hit(target)

func _volley(primary: Target) -> void:
	var branch := _branch()
	var radius := VOLLEY_RADIUS * (1.0 + float(branch.get("radius_bonus", 0.0)))
	var crowd := _around(primary.position, radius).slice(0, VOLLEY_TARGETS + int(branch.get("targets", 0)))
	for target in crowd:
		_hit(target, 1.0 + float(branch.get("primary_bonus", 0.0)) if target == primary else 1.0)
		if is_instance_valid(target): target.pin(2 if target == primary else 1)

# Everyone with a nail blows up. Those standing close take part of the strongest blast.
func _hairpin(primary: Target) -> void:
	var branch := _branch()
	var per_nail := NAIL_BLAST + float(branch.get("nail_bonus", 0.0))
	primary.pin()
	var shares: Dictionary[Target, float] = {}
	var nailed := _around(stage.hero.position, DETONATION_RANGE).filter(func(target: Target) -> bool: return target.nails > 0)
	for target: Target in nailed:
		var close := _around(target.position, BLAST_RADIUS)
		var linked := close.filter(func(other: Target) -> bool: return other != target and other.nails > 0).size()
		shares[target] = 1.0 + per_nail * (target.nails - 1) + float(branch.get("chain", 0.0)) * linked
		for other in close:
			if other.nails == 0: shares[other] = maxf(shares.get(other, 0.0), shares[target] * SPLASH)
	for target: Target in shares:
		if not is_instance_valid(target): continue
		target.nails = 0
		_hit(target, shares[target])

# One nail through the doll. The nails already in the target carry it deeper and the shock reaches those close by.
func _resonance(primary: Target) -> void:
	var branch := _branch()
	var power := 1.0 + NAIL_RESONANCE * primary.nails
	var linked := _around(stage.hero.position, DETONATION_RANGE).filter(func(target: Target) -> bool: return target != primary and target.nails > 0)
	var struck: Array[Target] = []
	if branch.has("echo"): struck = linked
	var near := stage.combat.neighbors("resonance", primary, stage.targets, struck)
	# Bonuses against a weakened victim stay with that victim.
	var shared_power := power
	if primary.hp < primary.max_hp * float(branch.get("threshold", 0.0)): power *= 1.0 + float(branch.get("execute", 0.0))
	_hit(primary, power, PIERCE)
	for target in struck: _hit(target, power * float(branch.echo), PIERCE)
	stage.combat.spread("resonance", primary, near, _base(), _curse_weight(), shared_power * _boost(primary), stage.progress, PIERCE)

func clear() -> void:
	super()
	_step_until = 0.0
	_step_after = 0.0

func evade() -> bool:
	if _leave_slam(): return true
	if stage.clock < _step_until and stage.destination.is_finite(): return true
	if stage.clock < _step_after: return false
	var close := _around(stage.hero.position, CROWDED).filter(func(target: Target) -> bool: return target.level > 0)
	if close.is_empty(): return false
	var away := Vector2.ZERO
	for target: Target in close: away += ((stage.hero.position - target.position) / stage.PROJECT).normalized()
	if away.is_zero_approx(): away = Vector2(-facing, 0)
	if not _walk_away(stage.hero.position, away.normalized(), STEP_BACK, CROWDED * 0.7): return false
	_step_until = stage.clock + STEP_SECONDS
	_step_after = _step_until + STEP_REST
	return true

# The circle a boss is about to strike.
func _leave_slam() -> bool:
	for target: Target in stage.targets:
		if not target.boss or target.hp <= 0 or not target is Curse or target.charging <= 0.0: continue
		var offset: Vector2 = (stage.hero.position - target.mark) / stage.PROJECT
		var edge: float = target.SLAM_RADIUS + 20.0
		if offset.length() >= edge: continue
		var away := offset.normalized() if offset.length() > 1.0 else Vector2(-facing, 0)
		if _walk_away(target.mark, away, edge + 20.0, 0.0): return true
	return false

# Try straight back first, then more and more to the side.
func _walk_away(from: Vector2, away: Vector2, distance: float, least: float) -> bool:
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9]:
		var goal := from + away.rotated(turn) * distance * stage.PROJECT
		if not stage.constrain(goal).is_equal_approx(goal) or not stage.auto_combat.contains(goal): continue
		if ((goal - stage.hero.position) / stage.PROJECT).length() < least: continue
		stage.destination = goal
		return true
	return false

func worth(slot: int, mob: Target) -> bool:
	match slot:
		2: return mob.nails >= 2 or _around(mob.position, VOLLEY_RADIUS).filter(func(target: Target) -> bool: return target.nails > 0).size() > 1
		3: return mob.boss or mob.nails > 0 or mob.level == 0
	return true
