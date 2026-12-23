extends RefCounted

const Quest := preload("res://world/hunt_quest.gd")
# Load once the quest script is compiled, including in standalone headless runs.
var MAIN: Quest = load("res://world/shrine_guardian.tres")
var SIDE: Quest = load("res://world/shrine_patrol.tres")
var ALL: Array[Quest] = [MAIN, SIDE]

# An absent ID means not accepted. Paid quests stay paid if goals are retuned.
const PAID := -1
var counts: Dictionary[String, int] = {}

func valid() -> bool:
	return MAIN != null and SIDE != null and MAIN.valid() and SIDE.valid() \
		and MAIN.id != SIDE.id and MAIN.boss and not SIDE.boss

func restore(data: Variant, forest_complete: bool) -> bool:
	if not data is Dictionary or (not forest_complete and not data.is_empty()):
		return false
	for id in data:
		if not id is String or id not in [MAIN.id, SIDE.id] or not data[id] is int or data[id] < PAID:
			return false
	counts.assign(data)
	return true

func accepted(quest: Quest) -> bool:
	return counts.has(quest.id)

func paid(quest: Quest) -> bool:
	return counts.get(quest.id, 0) == PAID

func ready(quest: Quest) -> bool:
	return counts.get(quest.id, 0) >= quest.goal

func tally(quest: Quest) -> String:
	return "%d/%d" % [clampi(counts.get(quest.id, 0), 0, quest.goal), quest.goal]

func record_kill(boss: bool) -> void:
	for quest in ALL:
		if quest.boss == boss and accepted(quest) and not paid(quest) and not ready(quest):
			counts[quest.id] += 1
