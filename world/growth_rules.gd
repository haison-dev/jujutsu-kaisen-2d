extends Resource

const MAX_POINTS_PER_LEVEL := 1000
const LEVEL_RANGE := 10
const BONUS_PER_LEVEL := 5

@export_group("Experience")
@export var exp_steps: PackedInt32Array
@export var extra_exp_per_level: int
@export var mob_exp: int
@export var boss_exp: int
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

# Entry zero is the cost of reaching level 2. Continue beyond the authored table.
func required_exp(level: int) -> int:
	if level <= exp_steps.size():
		return exp_steps[level - 1]
	return exp_steps[-1] + (level - exp_steps.size()) * extra_exp_per_level

func damage_exp_cents(gap: int, boss: bool, max_hp: int, hp: int, damage: int) -> int:
	if absi(gap) > LEVEL_RANGE: return 0
	var budget := (boss_exp if boss else mob_exp) * (100 + maxi(0, gap) * BONUS_PER_LEVEL)
	var lost := max_hp - hp
	# Subtract cumulative shares so splitting one hit never loses rounding remainders.
	@warning_ignore("integer_division")
	return budget * lost / max_hp - budget * (lost - damage) / max_hp

func validation_error() -> String:
	if exp_steps.is_empty():
		return "Missing EXP thresholds."
	var previous := 0
	for cost in exp_steps:
		if cost <= previous:
			return "EXP thresholds must be positive and increasing."
		previous = cost
	if boss_exp < mob_exp:
		return "Boss EXP must be at least mob EXP."
	if points_per_level < 1 or points_per_level > MAX_POINTS_PER_LEVEL:
		return "Invalid potential reward."
	for key in ["extra_exp_per_level", "mob_exp", "boss_exp", "training_exp", "forest_exp",
			"starting_hp", "hp_per_level", "hp_per_armor", "starting_ce",
			"attack_per_strength", "hp_per_vitality", "speed_per_agility", "ce_per_spirit"]:
		if get(key) < 1 or get(key) > 1000000:
			return "Invalid growth parameter: " + key
	return ""
