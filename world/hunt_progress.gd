extends RefCounted

signal experience_gained(amount: float, levels: int)

const Quest := preload("res://world/hunt_quest.gd")
const Target := preload("res://world/combat_target.gd")
const Tutorial := preload("res://world/campus_tutorial.gd")
const CLASS_PROFILE := preload("res://world/campus_combat.tres")
const CHARACTER_ID := &"yuji"
const GROWTH := preload("res://world/growth.tres")
const ATTRIBUTES := ["strength", "vitality", "agility", "spirit"]
const CHARM := "bamboo_charm_fragment"
const CHARM_COUNT := 2
const BASE_SLOTS := 32
const EXTRA_SLOTS := 8
const MAX_UPGRADES := 0x7fffffff

var tutorial := Tutorial.new()
var lesson_step: int:
	get: return 4 if forest_complete else tutorial.progress
var lessons := preload("res://world/campus_lessons.gd").new()
var tools := preload("res://world/curse_tools.gd").new()
var gear := preload("res://world/hunt_equipment.gd").new(CLASS_PROFILE.class_id)
var collection := preload("res://world/campus_collection.gd").new()
var level := 1
var armor := 0
var exp := 0
var exp_cents := 0
var earned_points := 0
var allocated: Dictionary[String, int] = {}
var yen := 0
var bag_upgrades := 0
var inventory: Dictionary[String, int] = {}
var forest_complete := false
var story := preload("res://world/main_story.gd").new()
var quests := preload("res://world/shrine_quests.gd").new()

var current_exp: float:
	get: return exp + exp_cents / 100.0

var exp_required: int:
	get: return GROWTH.required_exp(level)

var free_points: int:
	get: return earned_points - spent(allocated)

var speed_bonus: int:
	get: return allocated.get("agility", 0) * GROWTH.speed_per_agility

var bag_capacity: int:
	get: return BASE_SLOTS + EXTRA_SLOTS * bag_upgrades

# Equipped items stay in the bag. Each stack uses one slot regardless of quantity.
var used_slots: int:
	get: return gear.owned.size() + inventory.size()

var max_life: int:
	get:
		return GROWTH.starting_hp + GROWTH.hp_per_level * (level - 1) + GROWTH.hp_per_armor * armor \
			+ gear.bonus("hp") + allocated.get("vitality", 0) * GROWTH.hp_per_vitality

var max_energy: int:
	get: return GROWTH.starting_ce + gear.bonus("ce") + allocated.get("spirit", 0) * GROWTH.ce_per_spirit

func can_add_stack(id: String) -> bool:
	return inventory.has(id) or used_slots < bag_capacity

func combat_bonus(stat: String) -> int:
	var extra: int = allocated.get("strength", 0) * GROWTH.attack_per_strength if stat == "attack" else 0
	return gear.bonus(stat) + tools.bonus(stat) + extra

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

func record_hit(in_campus: bool, action: int) -> bool:
	var before := tutorial.progress
	tutorial.record_hit(in_campus, action)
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
	if not forest_complete or quest not in quests.ALL:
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
	var result := OK
	if story.step == story.Step.REPORT:
		var mission := story.current
		story.report()
		result = _reward(mission.exp, mission.yen, persist)
	elif story.step == story.Step.OFFER:
		story.step = story.Step.SEARCH
		result = persist.call()
	else:
		return ERR_UNAVAILABLE
	if result != OK: story.restore(previous, true)
	return result

func _reward(amount: int, money: int, persist: Callable) -> Error:
	var before := level
	var previous_exp := exp
	var previous_points := earned_points
	yen += money
	restore_exp(exp + amount)
	var result: Error = persist.call()
	if result != OK:
		level = before
		exp = previous_exp
		earned_points = previous_points
		yen -= money
	else:
		experience_gained.emit(amount, level - before)
	return result

func record_damage(target: Target, damage: int) -> bool:
	var gain := GROWTH.damage_exp_cents(target.level - level, target.boss, target.max_hp, target.hp, damage)
	if gain <= 0: return false
	_gain_exp(0, gain)
	return true

func _gain_exp(amount: int, cents := 0) -> void:
	var before := level
	exp_cents += cents
	@warning_ignore("integer_division")
	restore_exp(exp + amount + exp_cents / 100)
	exp_cents %= 100
	experience_gained.emit(amount + cents / 100.0, level - before)

func restore_exp(amount: int) -> void:
	exp = amount
	while exp >= exp_required:
		exp -= exp_required
		level += 1
		earned_points += GROWTH.points_per_level
