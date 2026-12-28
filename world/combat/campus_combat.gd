extends RefCounted

# Emitted once per blow that also reached someone next to its victim.
signal splash(origin: Vector2, radius: float)

const Hero := preload("res://characters/yuji/yuji.gd")

const Lessons := preload("res://world/progression/campus_lessons.gd")
const Profile := preload("res://world/combat/combat_profile.gd")
const Target := preload("res://world/combat/combat_target.gd")
const Progress := preload("res://world/progression/hunt_progress.gd")
const BUILDS := Progress.BUILDS
# Blows that also reach those next to the victim: how far on the ground, how many, and their share.
const SPREADS: Dictionary[String, Dictionary] = {
	"black_flash": {"radius": 145.0, "limit": 3, "share": 0.35},
	"drumming_beat": {"radius": 145.0, "limit": 3, "share": 0.35},
	"resonance": {"radius": 135.0, "limit": 2, "share": 0.25},
	"divine_dogs": {"radius": 105.0, "limit": 1, "share": 0.20},
}

var profile: Profile
# The skill in the last slot strengthens the others while it lasts.
var boost_skill: String:
	get: return String(profile.skill_slots[4])
var rng := RandomNumberGenerator.new()
var chain := 0
var chain_left := 0.0
var rush := 0.0
var critical_lock := 0.0
var shield := 0
var shield_recovery := 0.0
var regen_left := 0.0
var engaged := 0.0
var black_flash_crit_left := 0.0
# True only while neighbors take their share of a blow.
var splashing := false
var _regen_fraction := 0.0
var _leech_fraction := 0.0


func _init(combat_profile: Profile) -> void:
	profile = combat_profile
	regen_left = BUILDS.base["regen_interval"]

func tick(dt: float, progress: Progress, buffed := false) -> int:
	chain_left = maxf(0.0, chain_left - dt)
	if chain_left == 0.0: chain = 0
	rush = maxf(0.0, rush - dt)
	critical_lock = maxf(0.0, critical_lock - dt)
	shield_recovery = maxf(0.0, shield_recovery - dt)
	engaged = maxf(0.0, engaged - dt)
	black_flash_crit_left = maxf(0.0, black_flash_crit_left - dt)
	regen_left -= dt
	if regen_left > 0.0: return 0
	regen_left += BUILDS.base["regen_interval"]
	var extra: float = progress.branch(boost_skill).get("regen", 0.0) if buffed else 0.0
	var amount := minf(BUILDS.limits["regen"], progress.stat("regen") + extra) * progress.max_life + _regen_fraction
	var whole := floori(amount)
	_regen_fraction = amount - whole
	return whole

# Only called for enemies with a level.
func leech(damage: int, progress: Progress, area: bool) -> int:
	var rate := progress.stat("leech")
	if area: rate *= BUILDS.base["aoe_leech"]
	# Player health does not grow with the damage scale, so healing must not either.
	var amount := damage / progress.damage_scale * rate + _leech_fraction
	var whole := floori(amount)
	_leech_fraction = amount - whole
	return whole

func reset_chain() -> void:
	chain = 0
	chain_left = 0.0

func energy_cost(slot: int, progress: Progress) -> int:
	return profile.energy_cost(slot, progress.lessons.level_for(profile.skill_slots[slot]))

func cooldown_duration(slot: int, progress: Progress, rank := 0) -> float:
	var level := progress.lessons.level_for(profile.skill_slots[slot]) if rank == 0 else rank
	return profile.cooldown_for(slot, level) * (1.0 - progress.stat("cooldown"))

func begin_cooldown(slot: int, progress: Progress) -> float:
	var chance := progress.stat("skip_cooldown")
	return 0.0 if chance > 0.0 and rng.randf() < chance else cooldown_duration(slot, progress)

func reduce_cooldowns(cooldowns: Array[float], slots: Array, progress: Progress) -> void:
	var amount := progress.stat("crit_cooldown")
	if critical_lock > 0.0 or amount <= 0.0: return
	critical_lock = progress.stat("crit_lock")
	for slot: int in slots: cooldowns[slot] = maxf(0.0, cooldowns[slot] - amount)

# What a skill does at one level, for the skill panel.
func strength(slot: int, rank: int) -> String:
	var id := String(profile.skill_slots[slot])
	var power := Lessons.power_at(id, rank)
	if id == boost_skill: return "+%d%%" % (roundi((profile.buff_multiplier - 1.0) * 100) + power)
	var damage: int = profile.action_damage[slot + 2]
	if Lessons.SPIRIT_LESSONS.has(id): return String.num(damage * (1.0 + power / 100.0), 1).trim_suffix(".0").replace(".", ",")
	return "%d + %d" % [damage + power, profile.echo_damage + power] if id == "double_hit" else str(damage + power)

func incoming(amount: int, level: int, curse_weight: float, progress: Progress, buffed := false) -> int:
	var physical := BUILDS.guard_fraction(progress.stat("physical_guard"), level)
	var curse := BUILDS.guard_fraction(progress.stat("curse_guard"), level)
	var extra: float = progress.branch(boost_skill).get("defense", 0.0) if buffed else 0.0
	var reduction := minf(progress.stat("reduction") + extra, BUILDS.limits["reduction"])
	return maxi(1, roundi(amount * (1.0 - lerpf(physical, curse, curse_weight)) * (1.0 - reduction)))

func absorb(amount: int) -> int:
	var blocked := mini(amount, shield)
	shield -= blocked
	return amount - blocked

func try_shield(life: int, progress: Progress) -> void:
	if shield_recovery > 0.0 or life <= 0 or life >= progress.stat("shield_hp") * progress.max_life: return
	shield = roundi(progress.stat("shield") * progress.max_life)
	shield_recovery = progress.stat("shield_cooldown")


# The chosen victim is always hit. Without one, fall back to the reach in front.
# Returns the action that dealt damage, or -1. The scene handles tutorial progress and hit pause.
func resolve_hit(arts: Hero, targets: Array, hero_position: Vector2, facing: float, attack_bonus := 0, lessons: Lessons = null, progress: Progress = null, victim := -1) -> int:
	var action: int = arts.action
	if action < 0 or action >= profile.action_damage.size():
		return -1
	if action == 3:
		return _resolve_slash(arts, targets, attack_bonus, lessons, progress, victim)
	if arts.connected:
		return -1
	var age: float = arts.elapsed - arts.impact_time()
	if age < 0 or age > maxf(profile.melee_hit_window, arts.action_step):
		return -1
	var index := victim if victim >= 0 and victim < targets.size() and targets[victim].hp > 0 else -1
	for i in targets.size():
		if index >= 0 and index == victim: break
		if targets[i].hp <= 0: continue
		var gap: Vector2 = targets[i].position - hero_position
		var local_gap := Vector2(gap.x * facing, gap.y) - profile.melee_center
		if absf(local_gap.x) <= profile.melee_half_extent.x and absf(local_gap.y) <= profile.melee_half_extent.y:
			if index < 0: index = i
			if targets[i].selected:
				index = i
				break
	if index < 0: return -1
	arts.connected = true
	return action if _strike(arts, targets[index], targets, attack_bonus, lessons, progress) else -1

func _resolve_slash(arts: Hero, targets: Array, attack_bonus: int, lessons: Lessons, progress: Progress, victim: int) -> int:
	if arts.cut_resolved or arts.elapsed < arts.CUT_IMPACT: return -1
	arts.cut_resolved = true
	var primary: Target = targets[arts.cut_primary] if arts.cut_primary >= 0 and arts.cut_primary < targets.size() else null
	var affected: Array[Target] = []
	for target: Target in targets:
		if target.hp > 0 and arts.cut_contains(target.position): affected.append(target)
	if affected.is_empty() and victim >= 0 and victim < targets.size() and targets[victim].hp > 0: affected.append(targets[victim])
	var chain_at_impact := chain
	for target in affected:
		if not is_instance_valid(target) or target.hp <= 0: continue
		var multiplier := 1.0 + arts.cut_primary_bonus if target == primary else 1.0
		if _strike(arts, target, targets, attack_bonus, lessons, progress, multiplier, chain_at_impact):
			arts.connected = true
			if arts.cut_offsets.size() < arts.CUT_LIMIT: arts.cut_offsets.append(target.position - arts.position)
	return 3 if arts.connected else -1

func _strike(arts: Hero, target: Target, targets: Array, attack_bonus: int, lessons: Lessons, progress: Progress, multiplier := 1.0, chain_at_impact := -1) -> bool:
	if progress != null:
		return _resolve_build_hit(arts, target, targets, progress, multiplier, chain_at_impact)
	var action := arts.action
	var buff_multiplier := profile.buff_multiplier if arts.buff > 0 else 1.0
	if lessons != null:
		if action >= 3:
			attack_bonus += lessons.power(profile.skill_slots[action - 2])
		if arts.buff > 0:
			buff_multiplier += lessons.power("energy_buff") / 100.0
	var damage := roundi((profile.action_damage[action] + attack_bonus) * multiplier * buff_multiplier)
	var critical := rng.randf() < profile.critical_chance
	target.strike(damage, critical)
	if action == 4 and target.hp > 0:
		target.echo_critical = rng.randf() < profile.critical_chance
		target.echo_timer = arts.ECHO_DELAY
		target.echo_damage = roundi((profile.echo_damage + attack_bonus) * buff_multiplier)
	return true

func _resolve_build_hit(arts: Hero, target: Target, targets: Array, progress: Progress, multiplier := 1.0, chain_at_impact := -1) -> bool:
	var action := arts.action
	var black_flash := progress.branch("black_flash")
	var bonus_crit: float = black_flash.get("crit", 0.0) if black_flash_crit_left > 0.0 else 0.0
	var crit_chance := minf(progress.stat("crit") + bonus_crit, BUILDS.limits["crit"])
	var critical := rng.randf() < crit_chance
	var skill_bonus := progress.lessons.power(profile.skill_slots[action - 2]) if action >= 3 else 0
	if arts.buff > 0: multiplier *= boost(progress)
	if target.level > 0:
		engaged = progress.class_stat("chain_window", 2.0)
		var hit_chain := chain if chain_at_impact < 0 else chain_at_impact
		multiplier *= 1.0 + minf(hit_chain * progress.class_stat("chain_bonus", 0.0), progress.class_stat("chain_cap", 0.0))
		if action == Hero.COMBO_LENGTH - 1: multiplier *= 1.0 + progress.stat("combo_finisher")
	# Bonuses against a weakened victim stay with that victim.
	var shared_multiplier := multiplier
	if target.level > 0:
		if target.hp < target.max_hp * progress.stat("execute_hp"): multiplier *= 1.0 + progress.stat("execute")
		if action == 5 and target.hp < target.max_hp * float(black_flash.get("threshold", 0.0)):
			multiplier *= 1.0 + float(black_flash.get("execute", 0.0))
	var split: float = BUILDS.curse_weights[action]
	if action < Hero.COMBO_LENGTH: split = progress.class_stat("basic_curse", 0.0)
	var damage := outgoing(profile.action_damage[action] + skill_bonus, split, multiplier, target, progress)
	var critical_damage := progress.stat("crit_damage")
	var chance := progress.stat("extra_hit_chance") if target.level > 0 else 0.0
	var bonus_hit := chance > 0.0 and rng.randf() < chance
	if action == 3 and bonus_hit:
		damage += maxi(1, roundi(damage * progress.stat("extra_hit_damage")))
	var near: Array[Target] = []
	if action == 5: near = neighbors("black_flash", target, targets)
	target.strike(damage, critical, critical_damage)
	if target.level > 0:
		if action == 5: black_flash_crit_left = black_flash.get("seconds", 0.0)
		_register_hit(progress)
		if action != 3 and target.hp > 0 and bonus_hit:
			target.take_hit(maxi(1, roundi(damage * progress.stat("extra_hit_damage") * (critical_damage if critical else 1.0))))
	if action == 4 and target.hp > 0:
		var echo := progress.branch("double_hit")
		target.echo_critical = rng.randf() < crit_chance
		target.echo_timer = Hero.ECHO_DELAY
		target.echo_damage = outgoing(profile.echo_damage + skill_bonus, 1.0, multiplier * (1.0 + float(echo.get("echo_bonus", 0.0))), target, progress)
		target.echo_multiplier = critical_damage
		target.echo_slow = echo.get("slow", 0.0)
		target.echo_slow_duration = echo.get("seconds", 0.0)
		target.echo_control = progress.stat("control") if target.echo_slow > 0.0 else 0.0
	if action == 5: spread("black_flash", target, near, profile.action_damage[action] + skill_bonus, split, shared_multiplier, progress)
	return true

# How much stronger every blow is while the last skill is on.
func boost(progress: Progress) -> float:
	var aura := progress.branch(boost_skill)
	var bonus := profile.buff_multiplier - 1.0 + progress.lessons.power(boost_skill) / 100.0
	return 1.0 + bonus * float(aura.get("offense_scale", 1.0)) + float(aura.get("damage", 0.0))

# One blow by a spirit or by a class with its own moves. The caller has already picked the victim and the multiplier.
func land(target: Target, amount: float, curse_weight: float, multiplier: float, progress: Progress, pierce := 0.0) -> void:
	var enemy := target.level > 0
	if enemy:
		engaged = progress.class_stat("chain_window", 2.0)
		if target.hp < target.max_hp * progress.stat("execute_hp"): multiplier *= 1.0 + progress.stat("execute")
	var critical := rng.randf() < progress.stat("crit")
	var critical_damage := progress.stat("crit_damage")
	var chance := progress.stat("extra_hit_chance") if enemy else 0.0
	var bonus_hit := chance > 0.0 and rng.randf() < chance
	var damage := outgoing(amount, curse_weight, multiplier, target, progress, pierce)
	target.strike(damage, critical, critical_damage)
	if not enemy: return
	_register_hit(progress)
	if bonus_hit and target.hp > 0:
		target.take_hit(maxi(1, roundi(damage * progress.stat("extra_hit_damage") * (critical_damage if critical else 1.0))))

# Living targets close enough to share a blow, nearest first. Pick them before the blow lands,
# because a kill can bring new enemies onto the field.
func neighbors(skill: String, primary: Target, targets: Array, struck: Array[Target] = []) -> Array[Target]:
	var rules := SPREADS[skill]
	var distances: Dictionary[Target, float] = {}
	for target: Target in targets:
		if target == primary or target.hp <= 0 or target in struck: continue
		var distance := ((target.position - primary.position) / CampusGame.PROJECT).length()
		if distance <= rules.radius: distances[target] = distance
	var found: Array[Target] = []
	found.assign(distances.keys())
	found.sort_custom(func(a: Target, b: Target) -> bool: return distances[a] < distances[b])
	return found.slice(0, rules.limit)

# The neighbors take their share against their own guard. It never crits, chains, triggers other effects or spreads again.
func spread(skill: String, primary: Target, near: Array[Target], amount: float, curse_weight: float, multiplier: float, progress: Progress, pierce := 0.0) -> void:
	var reached := near.filter(func(target: Target) -> bool: return target.hp > 0)
	if reached.is_empty(): return
	var rules := SPREADS[skill]
	splash.emit(primary.position, rules.radius)
	splashing = true
	for target: Target in reached:
		target.take_hit(outgoing(amount, curse_weight, multiplier * rules.share, target, progress, pierce))
	splashing = false

func _register_hit(progress: Progress) -> void:
	chain += 1
	chain_left = progress.class_stat("chain_window", 2.0)
	var threshold := int(progress.stat("rush_hits"))
	if threshold > 0 and chain % threshold == 0: rush = progress.stat("rush_duration")

func outgoing(amount: float, curse_weight: float, multiplier: float, target: Target, progress: Progress, pierce := 0.0) -> int:
	var base := BUILDS.base["first_rating"]
	var penetration := minf(progress.stat("penetration") + pierce, BUILDS.limits["penetration"])
	var physical := progress.stat("physical_attack") / base * (1.0 - BUILDS.guard_fraction(target.guards.x, progress.level, penetration))
	var curse := progress.stat("curse_attack") / base * (1.0 - BUILDS.guard_fraction(target.guards.y, progress.level, penetration))
	var type_bonus := progress.stat("boss_damage" if target.boss else "mob_damage") if target.level > 0 else 0.0
	var scale := progress.damage_scale if target.level > 0 else 1.0
	return maxi(1, roundi(amount * lerpf(physical, curse, curse_weight) * multiplier * (1.0 + type_bonus) * progress.class_stat("pve") * scale))
