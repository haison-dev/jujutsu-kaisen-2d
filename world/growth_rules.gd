extends Resource

const MAX_POINTS_PER_LEVEL := 1000
const MAX_SKILL_LEVEL := 10
const MAX_LEVEL := 80
const LEVEL_RANGE := 10
const BONUS_PER_LEVEL := 5

@export_group("Experience")
@export var exp_steps: PackedInt64Array
@export var mob_exp: int
@export var mob_exp_per_level: int
@export var boss_exp_multiplier: int
@export var training_exp: int
@export var forest_exp: int

@export_group("Base stats")
@export var starting_hp: int
@export var hp_per_level: int
@export var hp_per_armor: int
@export var starting_ce: int

@export_group("Potential")
@export var points_per_level: int
@export var attack_per_strength: int
@export var hp_per_vitality: int
@export var speed_per_agility: int
@export var ce_per_spirit: int

@export_group("Skill points")
@export var skill_point_levels: PackedInt32Array
@export var skill_point_awards: PackedInt32Array
@export var skill_upgrade_costs: Dictionary[String, PackedInt32Array]

# Entry zero is the cost of reaching level 2.
func required_exp(level: int) -> int:
	if level < 1 or level >= MAX_LEVEL: return 0
	return exp_steps[level - 1]

func skill_points_for_level(level: int) -> int:
	for i in range(skill_point_levels.size() - 1, -1, -1):
		if level >= skill_point_levels[i]: return skill_point_awards[i]
	return 0

func skill_points_through_level(level: int) -> int:
	var total := 0
	for i in skill_point_levels.size():
		var first := skill_point_levels[i]
		if first > level: break
		var end := level + 1
		if i + 1 < skill_point_levels.size():
			end = mini(end, skill_point_levels[i + 1])
		total += (end - first) * skill_point_awards[i]
	return total

func skill_upgrade_cost(id: String, rank: int) -> int:
	if rank < 1 or rank >= MAX_SKILL_LEVEL or not skill_upgrade_costs.has(id): return 0
	return skill_upgrade_costs[id][rank - 1]

func enemy_exp(enemy_level: int, boss: bool) -> int:
	if enemy_level < 1: return 0
	var base := mob_exp + (enemy_level - 1) * mob_exp_per_level
	return base * boss_exp_multiplier if boss else base

func damage_exp_cents(character_level: int, enemy_level: int, boss: bool, max_hp: int, hp: int, damage: int) -> int:
	var gap := enemy_level - character_level
	if absi(gap) > LEVEL_RANGE or max_hp <= 0: return 0
	var budget := enemy_exp(enemy_level, boss) * (100 + maxi(0, gap) * BONUS_PER_LEVEL)
	var lost := max_hp - clampi(hp, 0, max_hp)
	var dealt := clampi(damage, 0, lost)
	# Subtract cumulative shares so splitting one hit never loses rounding remainders.
	var remainder := budget % max_hp
	@warning_ignore("integer_division")
	return (budget / max_hp) * dealt + remainder * lost / max_hp - remainder * (lost - dealt) / max_hp

func validation_error(required_skills: Array = []) -> String:
	if exp_steps.size() != MAX_LEVEL - 1:
		return "Expected one EXP threshold for each level before the cap."
	var previous := 0
	for cost in exp_steps:
		if cost <= previous:
			return "EXP thresholds must be positive and increasing."
		previous = cost
	if points_per_level < 1 or points_per_level > MAX_POINTS_PER_LEVEL:
		return "Invalid potential reward."
	if skill_point_levels.is_empty() or skill_point_levels.size() != skill_point_awards.size() or skill_point_levels[0] != 2:
		return "Invalid skill point reward tiers."
	var previous_level := 1
	for i in skill_point_levels.size():
		if skill_point_levels[i] <= previous_level or skill_point_awards[i] < 1 or skill_point_awards[i] > MAX_POINTS_PER_LEVEL:
			return "Invalid skill point reward tier."
		previous_level = skill_point_levels[i]
	if skill_upgrade_costs.is_empty() or not skill_upgrade_costs.has_all(required_skills):
		return "Missing skill upgrade costs."
	for id in skill_upgrade_costs:
		var costs: PackedInt32Array = skill_upgrade_costs[id]
		if id.is_empty() or costs.size() != MAX_SKILL_LEVEL - 1:
			return "Expected one cost per upgrade for skill: %s." % id
		var previous_skill_cost := 0
		for cost in costs:
			if cost <= previous_skill_cost:
				return "Skill upgrade costs must be positive and strictly increasing: %s." % id
			previous_skill_cost = cost
	for key in ["mob_exp", "mob_exp_per_level", "boss_exp_multiplier",
			"starting_hp", "hp_per_level", "hp_per_armor", "starting_ce",
			"attack_per_strength", "hp_per_vitality", "speed_per_agility", "ce_per_spirit"]:
		if get(key) < 1 or get(key) > 1000000:
			return "Invalid growth parameter: " + key
	if training_exp <= 0 or forest_exp <= 0:
		return "Quest EXP rewards must be positive."
	return ""
