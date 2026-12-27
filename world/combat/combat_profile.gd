extends Resource

const Growth := preload("res://world/progression/growth_rules.gd")

@export var class_id: StringName
@export var class_name_vi: String
@export var compatible_characters: Array[StringName] = []

# Slot order matches Space and keys 1–4. Action order matches the player animation.
@export var skill_slots: Array[StringName] = []
@export var energy_costs: Dictionary[StringName, int] = {}
@export var cooldowns: Array[float] = []
@export var auto_rotation: Array[StringName] = []
@export var action_damage: Array[int] = []
@export_range(0.0, 1.0) var critical_chance := 0.0
@export var echo_damage: int
@export var buff_multiplier: float = 1.0
@export var melee_center: Vector2
@export var melee_half_extent: Vector2
@export var melee_hit_window: float
@export var rank_energy_step: int
@export var rank_cooldown_step: float
@export var slash_radius: float = 255.0


func validation_error() -> String:
	if skill_slots.size() != 5 or energy_costs.size() != skill_slots.size():
		return "Expected one energy cost for each of the five input slots."
	if cooldowns.size() != skill_slots.size() or cooldowns[0] != 0:
		return "Expected one cooldown per slot and a free basic attack."
	for i in range(1, cooldowns.size()):
		if not is_finite(cooldowns[i]) or cooldowns[i] <= 0:
			return "Invalid cooldown for slot %d." % i
	var seen: Array[StringName] = []
	for id in skill_slots:
		if id.is_empty() or id in seen or not energy_costs.has(id) or energy_costs[id] < 0:
			return "Skill IDs must be unique and nonempty, with nonnegative costs: %s." % id
		seen.append(id)
	if energy_costs[skill_slots[0]] != 0 or skill_slots[0] not in auto_rotation:
		return "Auto combat must include the free basic attack."
	for id in auto_rotation:
		if id not in skill_slots:
			return "Auto combat references an unknown skill ID: %s." % id
	if action_damage.size() != 6 or action_damage.any(func(damage: int): return damage <= 0):
		return "Expected positive damage for each of the six damaging actions."
	if not is_finite(critical_chance) or critical_chance < 0 or critical_chance > 1:
		return "Invalid critical chance."
	if echo_damage <= 0 or not is_finite(buff_multiplier) or buff_multiplier < 1.0:
		return "Invalid echo damage or buff multiplier."
	if not melee_center.is_finite() or not melee_half_extent.is_finite():
		return "Melee hit geometry must be finite."
	if melee_half_extent.x <= 0 or melee_half_extent.y <= 0:
		return "Melee hit geometry must have positive half extents."
	if not is_finite(melee_hit_window) or melee_hit_window <= 0:
		return "Melee hit window must be finite and positive."
	if rank_energy_step < 0 or not is_finite(rank_cooldown_step) or rank_cooldown_step < 0.0 \
		or rank_cooldown_step * (Growth.MAX_SKILL_LEVEL - 1) >= 1.0:
		return "Invalid skill rank effects on energy and cooldown."
	if not is_finite(slash_radius) or slash_radius <= 0.0:
		return "Invalid Flash Cut area radius."
	return ""


func energy_cost(slot: int, rank := 1) -> int:
	var base := energy_costs[skill_slots[slot]]
	return base + rank_energy_step * (clampi(rank, 1, Growth.MAX_SKILL_LEVEL) - 1) if slot > 0 else base

func cooldown_for(slot: int, rank := 1) -> float:
	return cooldowns[slot] * (1.0 - rank_cooldown_step * (clampi(rank, 1, Growth.MAX_SKILL_LEVEL) - 1))


func rotation_slots() -> Array[int]:
	var slots: Array[int] = []
	for id in auto_rotation:
		slots.append(skill_slots.find(id))
	return slots
