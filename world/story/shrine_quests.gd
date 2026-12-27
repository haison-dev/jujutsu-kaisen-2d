extends RefCounted

const Quest := preload("res://world/story/hunt_quest.gd")
const Story := preload("res://world/story/main_story.gd")
# Load once the quest script is compiled, including in standalone headless runs.
var MAIN: Quest = load("res://world/zones/shrine/shrine_guardian.tres")
var SIDE: Quest = load("res://world/zones/shrine/shrine_patrol.tres")
# The quest panel lists these as shrine quests.
var ALL: Array[Quest] = [MAIN, SIDE]
# Hunts belong to the main route, so they do not depend on the forest. One per region, in story order.
var HUNTS: Array[Quest] = [load("res://world/zones/detention_wing/hunt.tres"), load("res://world/regions/kyoto/hunt.tres"),
	load("res://world/regions/yasohachi/hunt.tres"), load("res://world/regions/okinawa/hunt.tres"),
	load("res://world/regions/outer_shibuya/hunt.tres"), load("res://world/regions/shibuya/hunt.tres")]
var HUNT: Quest:
	get: return HUNTS[0]
# The chapter that starts once the Eishu reward is paid.
const HUNT_CHAPTER := 2

# An absent ID means not accepted. Paid quests stay paid if goals are retuned.
const PAID := -1
var counts: Dictionary[String, int] = {}

func valid() -> bool:
	var ids: Array[String] = []
	for quest: Quest in ALL + HUNTS:
		if quest == null or not quest.valid() or quest.id in ids or quest.boss != (quest == MAIN): return false
		if quest in HUNTS and (quest.board <= 0 or quest.areas.is_empty() or quest.opens_after.is_empty()): return false
		ids.append(quest.id)
	return true

func available(quest: Quest, forest_complete: bool, story: Story) -> bool:
	if quest in HUNTS: return story.finished(quest.opens_after)
	return forest_complete and quest in ALL

# The hunt offered or counted in this zone.
func hunt_for(area: int) -> Quest:
	for quest in HUNTS:
		if area == quest.board or area in quest.areas: return quest
	return null

func restore(data: Variant, forest_complete: bool) -> bool:
	if not data is Dictionary: return false
	var hunts := HUNTS.map(func(quest: Quest) -> String: return quest.id)
	for id in data:
		if not id is String or (id not in [MAIN.id, SIDE.id] and id not in hunts) or not data[id] is int or data[id] < PAID:
			return false
		if not forest_complete and id not in hunts:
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

func record_hunt(hunt: Quest = HUNT) -> void:
	_count_kill(hunt)

func _count_kill(quest: Quest) -> void:
	if accepted(quest) and not paid(quest) and not ready(quest): counts[quest.id] += 1
