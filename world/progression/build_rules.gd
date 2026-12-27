extends Resource

const ATTRIBUTES := ["strength", "vitality", "agility", "spirit"]

@export var base: Dictionary[String, float]
@export var classes: Dictionary[String, Dictionary]
@export var limits: Dictionary[String, float]
@export var potential: Dictionary[String, Dictionary]
@export var milestones: Dictionary[String, Dictionary]
@export var suggestions: Dictionary[String, Dictionary]
@export var enemy_stats: Dictionary[String, Dictionary]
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
	if not base.has_all(["first_rating", "last_rating", "rating_levels", "even_guard", "energy_regen", "regen_interval"]) \
		or base["first_rating"] <= 0.0 or base["last_rating"] < base["first_rating"] or base["rating_levels"] <= 0.0 \
		or base["energy_regen"] <= 0.0 or base["regen_interval"] <= 0.0 or curse_weights.size() != 7:
		return "Invalid combat base stats."
	if not classes.has_all(["brawler", "summoner", "caster", "guardian"]) or not potential.has_all(ATTRIBUTES):
		return "Missing class or attribute data."
	for weight in curse_weights:
		if weight < 0.0 or weight > 1.0: return "Invalid damage split."
	return ""
