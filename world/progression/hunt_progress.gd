extends RefCounted

signal experience_gained(amount: float, levels: int)

const Quest := preload("res://world/story/hunt_quest.gd")
const Target := preload("res://world/combat/combat_target.gd")
const Tutorial := preload("res://world/progression/campus_tutorial.gd")
const Lessons := preload("res://world/progression/campus_lessons.gd")
const Classes := preload("res://characters/character_classes.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Chests := preload("res://world/equipment/chests.gd")
const CombatProfile := preload("res://world/combat/combat_profile.gd")
const TRAINING := {Classes.MEGUMI: [&"toad", &"nue"], Classes.NOBARA: [&"nail_volley", &"hairpin"], Classes.PANDA: [&"panda_rush", &"ground_slam"]}
const GROWTH := preload("res://world/progression/growth.tres")
const BUILDS := preload("res://world/progression/build_rules.tres")
const ATTRIBUTES := BUILDS.ATTRIBUTES
const CHARM := "bamboo_charm_fragment"
const CHARM_COUNT := 2
const BASE_SLOTS := 32
const EXTRA_SLOTS := 8
const MAX_UPGRADES := 0x7fffffff

var profile: CombatProfile
var tutorial := Tutorial.new()
var lesson_step: int:
	get: return 4 if forest_complete else tutorial.progress
var lessons: Lessons
var tools := preload("res://world/equipment/curse_tools.gd").new()
var gear: Gear
var collection := preload("res://world/ui/inventory/campus_collection.gd").new()
var level := 1
var armor := 0
var exp := 0
var exp_cents := 0
var earned_points := 0
var allocated: Dictionary[String, int] = {}
var active_build := 0
var reserve_points: Dictionary[String, int] = {}
var skill_branches: Dictionary[String, String] = {}
var reserve_branches: Dictionary[String, String] = {}
var yen := 0
var bag_upgrades := 0
var inventory: Dictionary[String, int] = {}
var forest_complete := false
var story := preload("res://world/story/main_story.gd").new()
var quests := preload("res://world/story/shrine_quests.gd").new()
var s05 := preload("res://world/story/s05/progress.gd").new()
var sukuna := preload("res://world/story/sukuna_hunt.gd").new()
var dungeon_log := preload("res://world/dungeons/dungeon_log.gd").new()
var domain := preload("res://world/progression/player_domain.gd").new()
var activity_log := preload("res://world/activities/activity_log.gd").new()
var wardrobe := preload("res://world/progression/wardrobe.gd").new()

func _init(class_id := Classes.YUJI) -> void:
	profile = Classes.profile(class_id)
	lessons = Lessons.new(class_id)
	gear = Gear.new(class_id)
	if TRAINING.has(class_id): tutorial.skills.assign(TRAINING[class_id])

func training_skill() -> String:
	return String(tutorial.skill())

var current_exp: float:
	get: return exp + exp_cents / 100.0

var exp_required: int:
	get: return GROWTH.required_exp(level)

var at_level_cap: bool:
	get: return level >= GROWTH.MAX_LEVEL

var free_points: int:
	get: return earned_points - spent(allocated)

var speed_bonus: int:
	get: return roundi(stat("move_speed") * 450.0)

var bag_capacity: int:
	get: return BASE_SLOTS + EXTRA_SLOTS * bag_upgrades

# Equipped items stay in the bag. Each stack uses one slot regardless of quantity.
var used_slots: int:
	get: return gear.owned.size() + inventory.size()

var max_life: int:
	get:
		var base_hp := GROWTH.starting_hp + GROWTH.hp_per_level * (level - 1)
		return roundi((base_hp * class_stat("hp") + GROWTH.hp_per_armor * armor + gear.main_bonus("hp")) * (1.0 + modifier("hp")))

var max_energy: int:
	get: return roundi(GROWTH.starting_ce + gear.main_bonus("ce") + modifier("ce"))

# From rating to points of damage at this level.
var damage_scale: float:
	get: return BUILDS.damage_scale(String(gear.class_id), level)

func class_stat(id: String, fallback := 1.0) -> float:
	return BUILDS.classes[String(gear.class_id)].get(id, fallback)

func modifier(id: String) -> float:
	var total := gear.affix_bonus(id) + gear.GEMS.bonus(id, gear.equipped, gear.sockets)
	for key: String in allocated:
		var count := allocated[key]
		var per_point: float = BUILDS.potential[key].get(id, 0.0)
		if id == "physical_attack" and key == "vitality": per_point += class_stat("vitality_attack", 0.0)
		if not is_zero_approx(per_point): total += per_point * BUILDS.effective_points(count)
		var milestones: Dictionary = BUILDS.milestones[key]
		for threshold: int in milestones:
			if count >= threshold: total += float(milestones[threshold].get(id, 0.0))
	return total

func stat(id: String) -> float:
	var value := modifier(id)
	match id:
		"physical_attack", "curse_attack":
			return (BUILDS.rating(level) * class_stat("attack") + tools.bonus("attack") + gear.main_bonus(id)) * (1.0 + value)
		"physical_guard", "curse_guard":
			return (BUILDS.rating(level) * class_stat("guard") + tools.bonus("defense") + gear.main_bonus(id)) * (1.0 + value)
		"energy_regen":
			return BUILDS.base[id] * (1.0 + value)
		"attack_speed", "dodge":
			value += BUILDS.base[id] * class_stat(id)
		"crit", "crit_damage":
			value += BUILDS.base[id] + class_stat(id, 0.0)
	var limited := minf(value, BUILDS.limits.get(id, INF))
	# Only basic attacks use this speed. Their level counts on top of the limit, so it is never wasted.
	return limited * lessons.basic_speed() if id == "attack_speed" else limited

func can_add_stack(id: String) -> bool:
	return inventory.has(id) or used_slots < bag_capacity

func combat_bonus(stat: String) -> int:
	return gear.bonus(stat) + tools.bonus(stat)

static func spent(points: Dictionary) -> int:
	var count := 0
	for value in points.values():
		count += value
	return count

static func valid_points(points: Dictionary, budget: int) -> bool:
	for key in points:
		if not key is String or key not in ATTRIBUTES:
			return false
		var value = points[key]
		if not value is int or value < 0 or value > budget:
			return false
		budget -= value
	return true

func allocate(points: Dictionary, persist: Callable) -> Error:
	if not valid_points(points, free_points) or spent(points) == 0:
		return ERR_INVALID_PARAMETER
	var previous := allocated.duplicate()
	for key in points:
		allocated[key] = allocated.get(key, 0) + points[key]
	var result: Error = persist.call()
	if result != OK:
		allocated = previous
	return result

func reset_potential(persist: Callable) -> Error:
	if allocated.is_empty() and skill_branches.is_empty(): return ERR_UNAVAILABLE
	var cost := BUILDS.recovery_cost(level)
	if yen < cost: return ERR_UNAVAILABLE
	var previous := allocated
	var previous_branches := skill_branches
	allocated = {}
	skill_branches = {}
	yen -= cost
	var result: Error = persist.call()
	if result != OK:
		allocated = previous
		skill_branches = previous_branches
		yen += cost
	return result

func switch_potential(index: int, persist: Callable) -> Error:
	if index not in [0, 1] or index == active_build or level < BUILDS.second_build_level:
		return ERR_UNAVAILABLE
	var previous := allocated
	var previous_branches := skill_branches
	var previous_index := active_build
	allocated = reserve_points
	reserve_points = previous
	skill_branches = reserve_branches
	reserve_branches = previous_branches
	active_build = index
	var result: Error = persist.call()
	if result != OK:
		reserve_points = allocated
		allocated = previous
		reserve_branches = skill_branches
		skill_branches = previous_branches
		active_build = previous_index
	return result

func potential_snapshot() -> Dictionary:
	var builds := [allocated, reserve_points] if active_build == 0 else [reserve_points, allocated]
	var choices := [skill_branches, reserve_branches] if active_build == 0 else [reserve_branches, skill_branches]
	return {"earned": earned_points, "active": active_build, "builds": builds, "choices": choices}

func restore_potential(data: Variant, legacy: bool) -> bool:
	if not data is Dictionary or not data.get("earned") is int:
		return false
	var count: int = data.earned
	if count < level - 1 or count > (level - 1) * GROWTH.MAX_POINTS_PER_LEVEL:
		return false
	if legacy:
		if not data.get("allocated") is Dictionary or not valid_points(data.allocated, count): return false
	else:
		var index = data.get("active")
		var sets = data.get("builds")
		if not index is int or index not in [0, 1] or not sets is Array or sets.size() != 2:
			return false
		for points in sets:
			if not points is Dictionary or not valid_points(points, count): return false
		var choices = data.get("choices", [{}, {}])
		if not choices is Array or choices.size() != 2: return false
		for selection in choices:
			if not _valid_branches(selection): return false
		if level < BUILDS.second_build_level and (index != 0 or not sets[1].is_empty() or not choices[1].is_empty()): return false
		active_build = index
		allocated.assign(sets[index])
		reserve_points.assign(sets[1 - index])
		skill_branches.assign(choices[index])
		reserve_branches.assign(choices[1 - index])
	earned_points = count
	return true

func branch_options(id: String) -> Dictionary:
	return BUILDS.branches.get(String(gear.class_id), {}).get(id, {})

func branch(id: String) -> Dictionary:
	return branch_options(id).get(skill_branches.get(id, ""), {})

func _valid_branches(data: Variant) -> bool:
	if not data is Dictionary: return false
	for id in data:
		if not id is String or not data[id] is String or not branch_options(id).has(data[id]) \
			or lessons.level_for(id) < BUILDS.branch_level or not lessons.is_unlocked(lesson_step, id, level): return false
	return true

func choose_branch(id: String, choice: String, persist: Callable) -> Error:
	if skill_branches.has(id) or not _valid_branches({id: choice}): return ERR_UNAVAILABLE
	skill_branches[id] = choice
	var result: Error = persist.call()
	if result != OK: skill_branches.erase(id)
	return result

func record_hit(in_campus: bool, skill: StringName) -> bool:
	var before := tutorial.progress
	tutorial.record_hit(in_campus, skill)
	if tutorial.progress == before:
		return false
	if tutorial.progress == Tutorial.Progress.COMPLETE:
		_gain_exp(GROWTH.training_exp)
	return true

func try_clear_forest(remaining: int) -> bool:
	if forest_complete or tutorial.progress != Tutorial.Progress.COMPLETE or remaining != 0:
		return false
	forest_complete = true
	_gain_exp(GROWTH.forest_exp)
	inventory[CHARM] = inventory.get(CHARM, 0) + CHARM_COUNT
	return true

# Commit quest status and payout together before announcing a level-up.
func interact_quest(quest: Quest, persist: Callable) -> Error:
	if not quests.available(quest, forest_complete, story):
		return ERR_UNAVAILABLE
	if not quests.accepted(quest):
		quests.counts[quest.id] = 0
		var result: Error = persist.call()
		if result != OK: quests.counts.erase(quest.id)
		return result
	if not quests.ready(quest):
		return ERR_UNAVAILABLE
	var count := quests.counts[quest.id]
	quests.counts[quest.id] = quests.PAID
	var result := _reward(quest.exp, quest.yen, persist)
	if result != OK: quests.counts[quest.id] = count
	return result

func interact_story(persist: Callable) -> Error:
	if tutorial.progress != Tutorial.Progress.COMPLETE: return ERR_UNAVAILABLE
	var previous := story.snapshot()
	var inquiry := s05.snapshot()
	var mission := story.current
	var result := OK
	if story.step == story.Step.REPORT:
		if mission.id == s05.mission.id: s05.step = s05.Step.COMPLETE
		story.report()
		result = _reward_with_chest(mission.exp, mission.yen, mission.min_level, persist)
	elif story.step == story.Step.OFFER and level >= mission.min_level:
		if mission.id == s05.mission.id: s05.step = s05.Step.INVESTIGATE
		story.step = story.Step.SEARCH
		result = persist.call()
	else:
		return ERR_UNAVAILABLE
	if result != OK:
		story.restore(previous, true)
		s05.restore(inquiry, true)
	return result

func s05_available() -> bool:
	return story.completed(story.JOGO)

# S05 keeps finer steps than other chapters. The story step always follows them.
func sync_s05() -> bool:
	var goal := story.index_of(s05.mission.id)
	if story.chapter != goal: return s05.step == (s05.Step.OFFER if story.chapter < goal else s05.Step.COMPLETE)
	match s05.step:
		s05.Step.OFFER: story.step = story.Step.OFFER
		s05.Step.INVESTIGATE: story.step = story.Step.SEARCH
		s05.Step.SEWER, s05.Step.STAIRS: story.step = story.Step.BOSS
		s05.Step.REPORT: story.step = story.Step.REPORT
		s05.Step.COMPLETE: story.report()
	return true

func dungeon_runs_left(band: int) -> int:
	return dungeon_log.runs_left(band)

func start_dungeon(band: int, persist: Callable) -> Error:
	var previous := dungeon_log.snapshot()
	if not dungeon_log.use(band): return ERR_UNAVAILABLE
	var result: Error = persist.call()
	if result != OK: dungeon_log.restore(previous)
	return result

func finish_dungeon(amount: int, money: int, items: Dictionary[String, int], persist: Callable, domain_shards := 0) -> Error:
	var stock := inventory.duplicate()
	var gained := domain.payout(self, domain_shards)
	domain.shards += gained
	for id in items: inventory[id] = inventory.get(id, 0) + items[id]
	var result := _reward(amount, money, persist)
	if result != OK:
		inventory = stock
		domain.shards -= gained
	return result

# A full bag still takes the chest, like every other reward.
func _reward_with_chest(amount: int, money: int, at_level: int, persist: Callable) -> Error:
	var chest := Chests.id_for(at_level)
	inventory[chest] = inventory.get(chest, 0) + 1
	var result := _reward(amount, money, persist)
	if result != OK:
		inventory[chest] -= 1
		if inventory[chest] == 0: inventory.erase(chest)
	return result

func _reward(amount: int, money: int, persist: Callable) -> Error:
	var before := level
	var previous_exp := exp
	var previous_exp_cents := exp_cents
	var previous_points := earned_points
	yen += money
	var gained := _apply_experience(amount, 0)
	var result: Error = persist.call()
	if result != OK:
		level = before
		exp = previous_exp
		exp_cents = previous_exp_cents
		earned_points = previous_points
		yen -= money
	elif gained > 0:
		experience_gained.emit(gained, level - before)
	return result

func record_damage(target: Target, damage: int) -> bool:
	if at_level_cap: return false
	var gain := GROWTH.damage_exp_cents(level, target.level, target.boss, target.max_hp, target.hp, damage)
	if gain <= 0: return false
	_gain_exp(0, gain)
	return true

func _gain_exp(amount: int, cents := 0) -> void:
	var before := level
	var gained := _apply_experience(amount, cents)
	if gained > 0:
		experience_gained.emit(gained, level - before)

func _apply_experience(amount: int, cents: int) -> float:
	if at_level_cap: return 0.0
	var total_cents := exp_cents + cents
	var remainder := total_cents % 100
	exp_cents = remainder
	@warning_ignore("integer_division")
	var excess := restore_exp(exp + amount + total_cents / 100)
	var gained := amount - excess + cents / 100.0
	return gained - remainder / 100.0 if at_level_cap else gained

func restore_exp(amount: int) -> int:
	exp = amount
	while not at_level_cap:
		var goal := exp_required
		if exp < goal: return 0
		exp -= goal
		level += 1
		earned_points += GROWTH.points_per_level
	var excess := exp
	exp = 0
	exp_cents = 0
	return excess
