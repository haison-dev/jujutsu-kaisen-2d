extends RefCounted

# Base techniques stay available to the tutorial and to old profiles.
const GROWTH := preload("res://world/growth.tres")
const MAX_LEVEL := GROWTH.MAX_SKILL_LEVEL
const LEGACY_RANK_TWO_IDS := ["flash_cut", "double_hit", "black_flash", "energy_buff"]
const LESSONS := {
	"flash_cut": {"title": "Đấm áp sát", "step": 1, "min_character_level": 0, "goal": "Nhận bài tập của Gojo", "power": 4, "extra": 2},
	"double_hit": {"title": "Kính Đình Quyền", "step": 2, "min_character_level": 0, "goal": "Đấm áp sát người rơm", "power": 3, "extra": 2},
	"black_flash": {"title": "Hắc Thiểm", "step": 3, "min_character_level": 0, "goal": "Hoàn thành bài tập", "power": 8, "extra": 4},
	"energy_buff": {"title": "Chú lực", "step": 4, "min_character_level": 0, "goal": "Dọn sạch Rừng trúc", "power": 10, "extra": 5},
}
var levels: Dictionary[String, int] = {}
var earned_points := 0
var free_points: int:
	get: return earned_points - _spent(levels)

func restore(data: Variant, character_level: int) -> bool:
	var restored: Dictionary[String, int] = {}
	var earned := 0
	if data is Array:
		for id in data:
			if not id is String or id not in LEGACY_RANK_TWO_IDS or restored.has(id): return false
			restored[id] = 2
		earned = GROWTH.skill_points_through_level(character_level) + _spent(restored)
	elif data is Dictionary:
		if not data.get("earned") is int or not data.get("levels") is Dictionary: return false
		earned = data.earned
		var legacy_credit := 0
		for id: String in LEGACY_RANK_TWO_IDS:
			legacy_credit += GROWTH.skill_upgrade_cost(id, 1)
		if earned < 0 or earned > (character_level - 1) * GROWTH.MAX_POINTS_PER_LEVEL + legacy_credit:
			return false
		for id in data.levels:
			if not id is String or not LESSONS.has(id): return false
			var rank: Variant = data.levels[id]
			if not rank is int or rank < 2 or rank > MAX_LEVEL: return false
			restored[id] = rank
	else:
		return false
	if _spent(restored) > earned: return false
	levels = restored
	earned_points = earned
	return true

func snapshot() -> Dictionary:
	return {"earned": earned_points, "levels": levels.duplicate()}

func level_for(id: String) -> int:
	return levels.get(id, 1)

func upgrade_cost(id: String) -> int:
	return GROWTH.skill_upgrade_cost(id, level_for(id)) if LESSONS.has(id) else 0

func is_unlocked(step: int, id: String, character_level := 1) -> bool:
	if not LESSONS.has(id): return false
	var lesson: Dictionary = LESSONS[id]
	return step >= lesson.step and character_level >= lesson.min_character_level

func eligible(step: int, id: String, character_level := 1) -> bool:
	var cost := upgrade_cost(id)
	return is_unlocked(step, id, character_level) and cost > 0 and free_points >= cost

func upgrade(step: int, id: String, persist: Callable, character_level := 1) -> Error:
	if not eligible(step, id, character_level): return ERR_UNAVAILABLE
	var rank := level_for(id)
	levels[id] = rank + 1
	var result: Error = persist.call()
	if result != OK:
		if rank == 1: levels.erase(id)
		else: levels[id] = rank
	return result

func power(id: String) -> int:
	return _power_at(id, level_for(id))

func description(id: String) -> String:
	var rank := level_for(id)
	var suffix := "%" if id == "energy_buff" else ""
	var value := "+%d%s" % [_power_at(id, rank), suffix]
	if rank < MAX_LEVEL:
		value += " → +%d%s" % [_power_at(id, rank + 1), suffix]
	match id:
		"flash_cut": return "%s sát thương diện rộng" % value
		"double_hit": return "%s sát thương mỗi nhịp" % value
		"energy_buff": return "%s sát thương khi bật" % value
	return "%s sát thương mỗi đòn" % value

func _power_at(id: String, rank: int) -> int:
	if rank < 2: return 0
	var lesson: Dictionary = LESSONS[id]
	return lesson.power + (rank - 2) * lesson.extra

static func _spent(ranks: Dictionary[String, int]) -> int:
	var points := 0
	for id: String in ranks:
		for previous_rank in range(1, ranks[id]):
			points += GROWTH.skill_upgrade_cost(id, previous_rank)
	return points
