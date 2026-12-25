extends RefCounted

const Quest := preload("res://world/hunt_quest.gd")
# Load once the quest script is compiled, including in standalone headless runs.
var MAIN: Quest = load("res://world/shrine_guardian.tres")
var SIDE: Quest = load("res://world/shrine_patrol.tres")
# The quest panel lists these as shrine quests.
var ALL: Array[Quest] = [MAIN, SIDE]
# Belongs to the main route, so it does not depend on the forest.
var HUNT: Quest = load("res://world/detention_hunt.tres")
# The chapter that starts once the Eishu reward is paid.
const HUNT_CHAPTER := 2

# An absent ID means not accepted. Paid quests stay paid if goals are retuned.
const PAID := -1
var counts: Dictionary[String, int] = {}

func valid() -> bool:
	var ids: Array[String] = []
	for quest: Quest in [MAIN, SIDE, HUNT]:
		if quest == null or not quest.valid() or quest.id in ids or quest.boss != (quest == MAIN): return false
		ids.append(quest.id)
	return true

func available(quest: Quest, forest_complete: bool, chapter: int) -> bool:
	if quest == HUNT: return chapter >= HUNT_CHAPTER
	return forest_complete and quest in ALL

func restore(data: Variant, forest_complete: bool) -> bool:
	if not data is Dictionary: return false
	for id in data:
		if not id is String or id not in [MAIN.id, SIDE.id, HUNT.id] or not data[id] is int or data[id] < PAID:
			return false
		if not forest_complete and id != HUNT.id:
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
	_count_kill(MAIN if boss else SIDE)

func record_hunt() -> void:
	_count_kill(HUNT)

func _count_kill(quest: Quest) -> void:
	if accepted(quest) and not paid(quest) and not ready(quest): counts[quest.id] += 1
