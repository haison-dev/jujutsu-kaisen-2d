extends Resource

const Classes := preload("res://characters/character_classes.gd")
const ATTRIBUTES := ["strength", "vitality", "agility", "spirit"]

@export var base: Dictionary[String, float]
@export var classes: Dictionary[String, Dictionary]
@export var limits: Dictionary[String, float]
@export var potential: Dictionary[String, Dictionary]
@export var milestones: Dictionary[String, Dictionary]
@export var suggestions: Dictionary[String, Dictionary]
@export var enemy_stats: Dictionary[String, Dictionary]
# Boss health at these boss levels, with straight lines between them. The player's level never counts.
@export var boss_health_levels: PackedInt32Array
@export var boss_health_values: PackedInt32Array
# Encounter files give boss health as a multiple of this many points per point of rating.
# That multiple is the difficulty of the fight. The weight, as an exponent, softens it and keeps the order.
@export var boss_health_unit: float
@export var boss_difficulty_weight: float
# Bosses last much longer than their blows were made for, most of all the first ones. They hit at the
# first share up to the first level and at the second share from the second level.
@export var boss_powers: Vector2
@export var boss_power_levels: Vector2i
# Special bosses by spawn id.
@export var special_boss_health: Dictionary[StringName, int]
@export var curse_weights: PackedFloat32Array
@export var soft_caps: Vector2i
@export var soft_cap_weights: Vector3
@export var second_build_level: int
@export var free_reset_level: int
@export var reset_yen: Vector2i
@export var branch_level: int
@export var branches: Dictionary[String, Dictionary]

func effective_points(points: int) -> float:
	return mini(points, soft_caps.x) * soft_cap_weights.x \
		+ clampi(points - soft_caps.x, 0, soft_caps.y - soft_caps.x) * soft_cap_weights.y \
		+ maxi(0, points - soft_caps.y) * soft_cap_weights.z

func point_weight(points: int) -> float:
	return effective_points(points + 1) - effective_points(points)

func rating(level: int) -> float:
	return lerpf(base["first_rating"], base["last_rating"], clampf(float(level - 1) / base["rating_levels"], 0.0, 1.0))

# authored is the health written in the encounter. Zero means an ordinary boss of this level.
func boss_health(level: int, authored := 0, id := &"") -> int:
	if special_boss_health.has(id): return special_boss_health[id]
	var last := boss_health_levels.size() - 1
	var health := float(boss_health_values[0 if level < boss_health_levels[0] else last])
	for i in last:
		var from := boss_health_levels[i]
		var to := boss_health_levels[i + 1]
		if level < from or level > to: continue
		health = lerpf(boss_health_values[i], boss_health_values[i + 1], float(level - from) / (to - from))
		break
	if authored > 0: health *= pow(maxf(1.0, authored / (boss_health_unit * rating(level))), boss_difficulty_weight)
	return snappedi(roundi(health), 1000)

func boss_power(level: int) -> float:
	return lerpf(boss_powers.x, boss_powers.y, clampf(inverse_lerp(boss_power_levels.x, boss_power_levels.y, level), 0.0, 1.0))

# Attack ratings stay small, so gear and guards keep their weight. These turn them into the points on screen.
# Each class has its own pair because their basic attacks start from different numbers.
func damage_scale(profession: String, level: int) -> float:
	return _grow(classes[profession]["damage_first"], classes[profession]["damage_last"], level)

# Regular enemies keep the number of blows they need. Posts and quest objects have no level and stay on the old scale.
func mob_health_scale(level: int) -> float:
	return _grow(base["mob_health_first"], base["mob_health_last"], level)

func _grow(first: float, last: float, level: int) -> float:
	return first * pow(last / first, clampf(float(level - 1) / base["rating_levels"], 0.0, 1.0))

func guard_fraction(guard: float, attacker_level: int, penetration := 0.0) -> float:
	return clampf(guard / rating(attacker_level) * base["even_guard"] * (1.0 - penetration), 0.0, limits["guard"])

func recovery_cost(level: int) -> int:
	return 0 if level <= free_reset_level else reset_yen.x + reset_yen.y * level

func suggested_points(profession: String, preset: String, budget: int, assigned: Dictionary) -> Dictionary[String, int]:
	var result: Dictionary[String, int] = {}
	var options: Dictionary = suggestions.get(profession, {})
	if not options.has(preset): return result
	var goal: Array = options[preset]
	var spent := 0
	for count: int in assigned.values(): spent += count
	var total := float(goal.reduce(func(sum: int, value: int) -> int: return sum + value, 0))
	for point in range(spent, budget):
		var best := -INF
		var selected := ""
		for i in ATTRIBUTES.size():
			var id: String = ATTRIBUTES[i]
			var gap: float = float(goal[i]) / total * (point + 1) - assigned.get(id, 0) - result.get(id, 0)
			if gap > best:
				selected = id
				best = gap
		result[selected] = result.get(selected, 0) + 1
	return result

func validation_error() -> String:
	if soft_caps.x < 1 or soft_caps.y <= soft_caps.x or soft_cap_weights.x <= 0.0 \
		or soft_cap_weights.y <= 0.0 or soft_cap_weights.z <= 0.0 or soft_cap_weights.y > soft_cap_weights.x \
		or soft_cap_weights.z > soft_cap_weights.y or free_reset_level < 1 or second_build_level <= free_reset_level \
		or reset_yen.x < 0 or reset_yen.y < 0 or branch_level < 2 or branch_level > 10:
		return "Invalid potential tiers or build availability."
	if not base.has_all(["first_rating", "last_rating", "rating_levels", "even_guard", "energy_regen", "regen_interval", "mob_health_first", "mob_health_last"]) \
		or base["first_rating"] <= 0.0 or base["last_rating"] < base["first_rating"] or base["rating_levels"] <= 0.0 \
		or base["energy_regen"] <= 0.0 or base["regen_interval"] <= 0.0 \
		or base["mob_health_first"] <= 0.0 or base["mob_health_last"] < base["mob_health_first"] or curse_weights.size() != 11:
		return "Invalid combat base stats."
	if not classes.has_all(Classes.PROFILES.keys()) or not potential.has_all(ATTRIBUTES):
		return "Missing class or attribute data."
	for profession: String in classes:
		var rules := classes[profession]
		if rules.get("damage_first", 0.0) <= 0.0 or rules.get("damage_last", 0.0) <= 0.0:
			return "Invalid damage scale for %s." % profession
	if boss_health_levels.is_empty() or boss_health_levels.size() != boss_health_values.size() \
		or boss_powers.x <= 0.0 or boss_powers.y < boss_powers.x or boss_power_levels.y <= boss_power_levels.x \
		or boss_health_unit <= 0.0 or boss_difficulty_weight < 0.0 or boss_difficulty_weight > 1.0 or boss_health_values[0] < 1000 \
		or special_boss_health.values().any(func(health: int) -> bool: return health < 1):
		return "Invalid boss health."
	for i in range(1, boss_health_levels.size()):
		if boss_health_levels[i] <= boss_health_levels[i - 1] or boss_health_values[i] < boss_health_values[i - 1]:
			return "Boss health must rise with level."
	for weight in curse_weights:
		if weight < 0.0 or weight > 1.0: return "Invalid damage split."
	return ""
