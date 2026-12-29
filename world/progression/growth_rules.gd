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

@export_group("Skill mastery")
# Uses in combat for each level. The numbers follow how often Auto lands each skill in an hour.
@export var mastery_steps: Dictionary[String, PackedInt32Array]
# Shares that every level of the basic attack adds after the first.
@export var basic_damage_per_level: float
@export var basic_speed_per_level: float

# Entry zero is the cost of reaching level 2.
func required_exp(level: int) -> int:
	if level < 1 or level >= MAX_LEVEL: return 0
	return exp_steps[level - 1]

# Zero for a skill that is unknown, not learned yet or already at the top level.
func mastery_needed(id: String, rank: int) -> int:
	if rank < 1 or rank >= MAX_SKILL_LEVEL or not mastery_steps.has(id): return 0
	return mastery_steps[id][rank - 1]

func basic_damage(rank: int) -> float:
	return 1.0 + basic_damage_per_level * (rank - 1)

func basic_speed(rank: int) -> float:
	return 1.0 + basic_speed_per_level * (rank - 1)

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
	if mastery_steps.is_empty() or not mastery_steps.has_all(required_skills):
		return "Missing skill mastery."
	for id in mastery_steps:
		var steps: PackedInt32Array = mastery_steps[id]
		if id.is_empty() or steps.size() != MAX_SKILL_LEVEL - 1:
			return "Expected one mastery goal per level for skill: %s." % id
		var previous_goal := 0
		for goal in steps:
			if goal <= previous_goal:
				return "Skill mastery must be positive and strictly increasing: %s." % id
			previous_goal = goal
	for share: float in [basic_damage_per_level, basic_speed_per_level]:
		if not is_finite(share) or share <= 0.0 or share > 0.2: return "Invalid growth of the basic attack."
	for key in ["mob_exp", "mob_exp_per_level", "boss_exp_multiplier",
			"starting_hp", "hp_per_level", "hp_per_armor", "starting_ce",
			"attack_per_strength", "hp_per_vitality", "speed_per_agility", "ce_per_spirit"]:
		if get(key) < 1 or get(key) > 1000000:
			return "Invalid growth parameter: " + key
	if training_exp <= 0 or forest_exp <= 0:
		return "Quest EXP rewards must be positive."
	return ""
