extends Resource

const Growth := preload("res://world/progression/growth_rules.gd")
const Lessons := preload("res://world/progression/campus_lessons.gd")
const SKILL_COUNT := 8
const BOOST_SLOT := 4
const BOOST_ACTION := BOOST_SLOT + 2
# Slot 4 recovers only after its full active period.
const BOOST_SECONDS := 60.0
const BOOST_MIN_RECOVERY := 50.0
# The strongest skill. A class that fills this slot by its own rules has none.
const FINALE := SKILL_COUNT
# Auto saves energy for the boost once it is this close to returning.
const BOOST_RESERVE_SECONDS := 10.0

@export var class_id: StringName
@export var class_name_vi: String
@export var compatible_characters: Array[StringName] = []

# Slot 0 is the basic attack, 1–4 the first skills and 5–8 those that open later. A class may leave the last slots
# to skills with rules of their own. Actions 0–2 are the basic combo, and slot n is action n + 2.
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
	if skill_slots.size() < 5 or skill_slots.size() > SKILL_COUNT + 1 or energy_costs.size() != skill_slots.size():
		return "Expected five to nine input slots with one energy cost each."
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
	var damaging := action_damage.slice(0, BOOST_ACTION)
	if damaging.size() != BOOST_ACTION or damaging.any(func(damage: int): return damage <= 0):
		return "Expected positive damage for each of the six damaging actions."
	var later := action_damage.slice(BOOST_ACTION)
	if later.size() != (skill_slots.size() - BOOST_SLOT if skill_slots.size() > BOOST_SLOT + 1 else 0) \
		or later.any(func(damage: int): return damage < 0) or (not later.is_empty() and later[0] != 0):
		return "Expected no damage for the boost and one entry for every later skill."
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


# Energy that Auto wants to have before it uses a skill. Slots 5–8 leave enough for the boost before it returns.
# Once the character knows any of them, energy runs short, so the first skills also wait for a boost that is ready
# and all but the boost wait for the strongest skill.
func auto_cost(slot: int, lessons: Lessons, boost_left: float, saves_for_finale: bool) -> int:
	if slot == 0: return 0
	var cost := energy_cost(slot, lessons.level_for(skill_slots[slot]))
	var boost := skill_slots[BOOST_SLOT]
	var waits := boost_left <= BOOST_RESERVE_SECONDS if slot > BOOST_SLOT else boost_left <= 0.0 and slot != BOOST_SLOT and _knows_later_skill(lessons)
	if waits and lessons.is_learned(boost): cost += energy_cost(BOOST_SLOT, lessons.level_for(boost))
	if saves_for_finale and slot not in [BOOST_SLOT, FINALE]: cost += energy_cost(FINALE, lessons.level_for(skill_slots[FINALE]))
	return cost


func _knows_later_skill(lessons: Lessons) -> bool:
	return skill_slots.slice(BOOST_SLOT + 1).any(func(id: StringName) -> bool: return lessons.is_learned(id))

func rotation_slots() -> Array[int]:
	var slots: Array[int] = []
	for id in auto_rotation:
		slots.append(skill_slots.find(id))
	return slots
