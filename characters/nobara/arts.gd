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
const SHOCK := 7
const FLASH := 8
const FOREST := 9
const LINKED := 10
const SHOCK_RADIUS := 210.0
const SHOCK_TARGETS := 5
const SHOCK_PUSH := 120.0
# The hammer needs a run-up, and she jumps back once it has landed.
const FLASH_FROM := 0.12
# Nails planted in the ground: one blow at once and one every second after that.
const FOREST_RADIUS := 230.0
const FOREST_SECONDS := 5.0
const FOREST_BLOWS := 5
const FOREST_SLOW := 0.25
const FOREST_SLOW_SECONDS := 1.2
# Hairpin treats everyone standing in the field as if they carried this many more nails.
const FOREST_NAILS := 2
const LINKED_PIERCE := 0.30
# Auto backs off from anyone this close, then has to fight for a moment before doing it again.
const CROWDED := 190.0
const STEP_BACK := 330.0
const STEP_SECONDS := 0.7
const STEP_REST := 2.0
# The field on the ground, for the effects.
var forest_at := Vector2.ZERO
var forest_radius := 0.0
var _forest_beat := 0
var _forest_from := 0.0
var _forest_power := 1.0
var _growing := false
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
		{"time": 0.70, "impact": 0.30, "look": 4, "radius": SHOCK_RADIUS, "around": true, "area": true},
		{"time": 0.95, "impact": 0.46, "look": 5},
		{"time": 0.80, "impact": 0.36, "look": 4, "radius": FOREST_RADIUS, "area": true},
		{"time": 1.10, "impact": 0.50, "look": 5, "area": true},
	]
	reach = [520.0, 520.0, 520.0, 520.0, 520.0, 190.0, 520.0, 520.0, 520.0]

func resolve() -> int:
	_grow_forest()
	return super()

func is_area() -> bool:
	return _growing or super()

func _move(before: float) -> void:
	if action != FLASH: super(before)
	elif _victim >= 0: _glide(before, FLASH_FROM, _beside(aim, leap_from))

func _recover(before: float) -> void:
	if action != FLASH: return
	var left := duration() - before
	stage.hero.position = stage.hero.position.lerp(leap_from, 1.0 if left <= 0.0 else clampf((elapsed - before) / left, 0.0, 1.0))

func _beside(at: Vector2, from: Vector2) -> Vector2:
	return stage.constrain(at - Vector2((1.0 if at.x >= from.x else -1.0) * stage.hero.STRIKE_GAP, 0))

func _strike(target: Target) -> void:
	match action:
		2:
			_hit(target)
			target.pin()
		3: _volley(target)
		4: _hairpin(target)
		5: _resonance(target)
		SHOCK: _shock()
		FLASH: _hammer(target)
		FOREST: _plant()
		LINKED: _link(target)
		_: _hit(target)

func _shock() -> void:
	var branch := _branch()
	for target in _crowd(SHOCK_TARGETS):
		_hit(target)
		if not is_instance_valid(target) or target.hp <= 0: continue
		target.pin(1 + int(branch.get("nails", 0)))
		_throw(target, stage.hero.position, SHOCK_PUSH * float(branch.get("push_scale", 1.0)))
		if branch.has("slow"): target.apply_control(target.ControlKind.SLOW, branch.seconds, stage.progress.stat("control"), branch.slow)

# The nails already in the target stay for Hairpin.
func _hammer(target: Target) -> void:
	var branch := _branch()
	var power := 1.0 + float(branch.get("nail_bonus", 0.0)) * target.nails
	if target.hp < target.max_hp * float(branch.get("threshold", 0.0)): power *= 1.0 + float(branch.get("execute", 0.0))
	_hit(target, power)

func _plant() -> void:
	forest_at = aim
	forest_radius = _radius()
	_forest_from = stage.clock
	_forest_beat = 0
	stage.combat.last(FOREST - 2, FOREST_SECONDS)
	_grow_forest()
	connected = not points.is_empty()

func has_forest() -> bool:
	return stage.combat.lasting_left(FOREST - 2) > 0.0

func _grow_forest() -> void:
	while has_forest() and _forest_beat < FOREST_BLOWS and stage.clock >= _forest_from + _forest_beat * FOREST_SECONDS / FOREST_BLOWS:
		var blow := _forest_beat
		_forest_beat += 1
		var struck: Array[Vector2] = []
		_growing = true
		for target in _in_forest():
			if not is_instance_valid(target) or target.hp <= 0: continue
			struck.append(target.position)
			var amount := stage.combat.profile.action_damage[FOREST] + stage.progress.lessons.power("nail_forest")
			var boosted := stage.combat.boost(stage.progress) if stage.hero.buff > 0.0 else 1.0
			stage.combat.land(target, amount, stage.progress.class_stat("skill_curse", 0.0), boosted, stage.progress)
			if is_instance_valid(target): target.apply_control(target.ControlKind.SLOW, FOREST_SLOW_SECONDS, stage.progress.stat("control"), FOREST_SLOW)
		_growing = false
		if action == FOREST and blow == 0: points.assign(struck)
		else: stage.combat.skill_struck.emit(FOREST - 2, blow, forest_at, forest_radius, struck)

func _in_forest() -> Array[Target]:
	return stage.combat.around(forest_at, forest_radius, stage.targets, 0, stage.auto_combat.focus.spared())

# Everyone with a nail feels the doll at once, through their guard.
func _link(primary: Target) -> void:
	var branch := _branch()
	primary.pin()
	var per_nail := NAIL_RESONANCE + float(branch.get("nail_bonus", 0.0))
	for target: Target in _nailed():
		_hit(target, 1.0 + per_nail * target.nails, LINKED_PIERCE + float(branch.get("pierce", 0.0)))

func _nailed() -> Array:
	var spared := stage.auto_combat.focus.spared()
	return _around(stage.hero.position, DETONATION_RANGE).filter(func(target: Target) -> bool: return target.nails > 0 and target != spared)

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
	if has_forest():
		for target in _in_forest(): target.pin(FOREST_NAILS + int(stage.progress.branch("nail_forest").get("nails", 0)))
		stage.combat.end_skill(FOREST - 2)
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
	# The hammer throws a crowd back, which is better than leaving.
	var chosen := stage.auto_combat.target
	if _alive(chosen) and _ready_for(SHOCK - 2, stage.targets[chosen]): return false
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
		5: return _count_around(stage.hero.position, SHOCK_RADIUS) >= 2
		# Resonance does more for its energy, so the hammer only takes what is left over.
		6: return stage.energy >= stage.combat.energy_cost(6, stage.progress) + stage.combat.energy_cost(3, stage.progress)
		7: return _count_around(mob.position, FOREST_RADIUS) >= 2
		8: return mob.nails > 0 if mob.boss else _nailed().size() >= 2
	return true
