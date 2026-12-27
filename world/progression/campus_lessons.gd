extends RefCounted

# A skill is learned once. After that every use in combat adds one point of mastery,
# and a full bar raises the skill by one level.
const GROWTH := preload("res://world/progression/growth.tres")
const MAX_LEVEL := GROWTH.MAX_SKILL_LEVEL
const LESSONS := {
	"flash_cut": {"title": "Đấm áp sát", "step": 1, "min_character_level": 0, "goal": "Nhận bài tập của Gojo",
		"power": 4, "extra": 2, "note": "Lao tới và đánh mọi quái quanh mục tiêu.", "effect": "Sát thương diện rộng"},
	"double_hit": {"title": "Kính Đình Quyền", "step": 3, "min_character_level": 0, "goal": "Hoàn thành bài tập",
		"power": 3, "extra": 2, "note": "Cú đấm hai nhịp, chú lực đến sau một nhịp.", "effect": "Sát thương hai nhịp"},
	"black_flash": {"title": "Hắc Thiểm", "step": 2, "min_character_level": 0, "goal": "Đấm áp sát người rơm",
		"power": 8, "extra": 4, "note": "Dồn chú lực đúng khoảnh khắc va chạm.", "effect": "Sát thương"},
	"energy_buff": {"title": "Chú lực", "step": 4, "min_character_level": 0, "goal": "Hoàn thành Rừng trúc",
		"power": 10, "extra": 5, "note": "Bọc chú lực quanh người để tăng sát thương.", "effect": "Sát thương khi bật"},
}
# Damage of the spirits grows by a share of the blow, because the bites are small.
const SPIRIT_LESSONS := {
	"divine_dogs": {"title": "Ngọc Khuyển", "step": 3, "min_character_level": 0, "goal": "Hoàn thành bài tập",
		"power": 20, "extra": 10, "note": "Hai con sói tự đuổi và cắn mục tiêu.", "effect": "Sát thương mỗi cú cắn"},
	"toad": {"title": "Cóc", "step": 1, "min_character_level": 0, "goal": "Nhận bài tập của Gojo",
		"power": 20, "extra": 10, "note": "Kéo quái về một chỗ rồi trói lại.", "effect": "Sát thương diện rộng"},
	"nue": {"title": "Nue", "step": 2, "min_character_level": 0, "goal": "Dùng Cóc lên người rơm",
		"power": 20, "extra": 10, "note": "Phóng sét xuống nhóm quái đã gom.", "effect": "Sát thương diện rộng"},
	"energy_buff": {"title": "Chú lực", "step": 4, "min_character_level": 0, "goal": "Hoàn thành Rừng trúc",
		"power": 10, "extra": 5, "note": "Tăng sát thương của Megumi và thức thần.", "effect": "Sát thương khi bật"},
}
const NAIL_LESSONS := {
	"nail_volley": {"title": "Loạt đinh", "step": 1, "min_character_level": 0, "goal": "Nhận bài tập của Gojo",
		"power": 3, "extra": 2, "note": "Phóng đinh vào mục tiêu và quái đứng gần. Đinh ghim lại trên người.", "effect": "Sát thương diện rộng"},
	"hairpin": {"title": "Trâm", "step": 2, "min_character_level": 0, "goal": "Phóng Loạt đinh vào người rơm",
		"power": 3, "extra": 2, "note": "Truyền chú lực cho nổ mọi đinh đang ghim. Nhiều đinh nổ mạnh hơn.", "effect": "Sát thương mỗi mục tiêu"},
	"resonance": {"title": "Cộng Hưởng", "step": 3, "min_character_level": 0, "goal": "Hoàn thành bài tập",
		"power": 8, "extra": 4, "note": "Đóng đinh qua búp bê rơm, đánh thẳng vào mục tiêu ở xa và xuyên giáp.", "effect": "Sát thương"},
	"straw_doll": {"title": "Hình nhân rơm", "step": 4, "min_character_level": 0, "goal": "Hoàn thành Rừng trúc",
		"power": 10, "extra": 5, "note": "Dồn chú lực vào hình nhân để tăng sát thương.", "effect": "Sát thương khi bật"},
}
const CORE_LESSONS := {
	"panda_rush": {"title": "Lao húc", "step": 1, "min_character_level": 0, "goal": "Nhận bài tập của Gojo",
		"power": 4, "extra": 2, "note": "Lao tới húc văng, làm choáng quái quanh mục tiêu.", "effect": "Sát thương diện rộng"},
	"ground_slam": {"title": "Đập đất", "step": 2, "min_character_level": 0, "goal": "Lao húc vào người rơm",
		"power": 4, "extra": 2, "note": "Đánh quái quanh người, làm chậm chúng và tạo khiên.", "effect": "Sát thương diện rộng"},
	"drumming_beat": {"title": "Kích Chấn Chưởng", "step": 3, "min_character_level": 0, "goal": "Hoàn thành bài tập",
		"power": 10, "extra": 5, "note": "Chưởng lực của Lõi Khỉ đột truyền xuyên qua giáp.", "effect": "Sát thương"},
	"gorilla_core": {"title": "Lõi Khỉ đột", "step": 4, "min_character_level": 0, "goal": "Hoàn thành Rừng trúc",
		"power": 10, "extra": 5, "note": "Chuyển sang Lõi Khỉ đột để tăng sát thương.", "effect": "Sát thương khi bật"},
}
const Classes := preload("res://characters/character_classes.gd")
const BOOKS := {Classes.YUJI: LESSONS, Classes.MEGUMI: SPIRIT_LESSONS, Classes.NOBARA: NAIL_LESSONS, Classes.PANDA: CORE_LESSONS}
# Older saves awarded this many points per character level, starting at the given level.
const LEGACY_POINTS := {2: 1, 10: 2, 20: 3, 40: 4, 60: 5}
var levels: Dictionary[String, int] = {}
var mastery: Dictionary[String, int] = {}
var book: Dictionary

func _init(class_id := Classes.YUJI) -> void:
	book = BOOKS[class_id]

func restore(data: Variant, character_level: int, step: int) -> bool:
	if data is Dictionary and data.has("mastery"): return _restore_mastery(data)
	var restored: Dictionary[String, int] = {}
	var earned := 0
	if data is Array:
		for id in data:
			if not id is String or not book.has(id) or restored.has(id): return false
			restored[id] = 2
		earned = _legacy_total(character_level) + _legacy_spent(restored)
	elif data is Dictionary:
		if not data.get("earned") is int or not data.get("levels") is Dictionary: return false
		earned = data.earned
		if earned < 0 or earned > (character_level - 1) * GROWTH.MAX_POINTS_PER_LEVEL + book.size(): return false
		if not _read_levels(data.levels, 2, restored): return false
	else:
		return false
	var spare := earned - _legacy_spent(restored)
	if spare < 0: return false
	# Skills used to be free to cast, so everything already unlocked counts as learned.
	for id: String in book:
		if is_unlocked(step, id, character_level) and not restored.has(id): restored[id] = 1
	levels = restored
	mastery = {}
	_convert_points(spare)
	return true

func _restore_mastery(data: Dictionary) -> bool:
	var restored: Dictionary[String, int] = {}
	var points: Dictionary[String, int] = {}
	if not data.get("levels") is Dictionary or not data.mastery is Dictionary or not _read_levels(data.levels, 1, restored): return false
	for id in data.mastery:
		if not id is String or not restored.has(id) or restored[id] == MAX_LEVEL: return false
		var value: Variant = data.mastery[id]
		if not value is int or value < 0: return false
		# Tuning a bar later must not reject the save or skip a level.
		points[id] = mini(value, GROWTH.mastery_needed(id, restored[id]) - 1)
	levels = restored
	mastery = points
	return true

func _read_levels(data: Dictionary, lowest: int, into: Dictionary[String, int]) -> bool:
	for id in data:
		if not id is String or not book.has(id): return false
		var rank: Variant = data[id]
		if not rank is int or rank < lowest or rank > MAX_LEVEL: return false
		into[id] = rank
	return true

# Unspent points buy the cheapest levels. The rest becomes a share of the next bar.
func _convert_points(points: int) -> void:
	while points > 0:
		var cheapest := ""
		for id: String in levels:
			if levels[id] < MAX_LEVEL and (cheapest.is_empty() or levels[id] < levels[cheapest]): cheapest = id
		if cheapest.is_empty(): return
		var price := levels[cheapest]
		if points < price:
			mastery[cheapest] = floori(GROWTH.mastery_needed(cheapest, price) * float(points) / price)
			return
		levels[cheapest] = price + 1
		points -= price

static func _legacy_total(character_level: int) -> int:
	var total := 0
	for level in range(2, character_level + 1):
		var award := 0
		for first: int in LEGACY_POINTS:
			if level >= first: award = LEGACY_POINTS[first]
		total += award
	return total

# Going from one level to the next used to cost as many points as the current level.
static func _legacy_spent(ranks: Dictionary[String, int]) -> int:
	var points := 0
	for id: String in ranks:
		@warning_ignore("integer_division")
		points += ranks[id] * (ranks[id] - 1) / 2
	return points

func snapshot() -> Dictionary:
	return {"levels": levels.duplicate(), "mastery": mastery.duplicate()}

func level_for(id: String) -> int:
	return levels.get(id, 0)

func is_learned(id: String) -> bool:
	return levels.has(id)

func mastery_needed(id: String) -> int:
	return GROWTH.mastery_needed(id, level_for(id))

func is_unlocked(step: int, id: String, character_level := 1) -> bool:
	if not book.has(id): return false
	var lesson: Dictionary = book[id]
	return step >= lesson.step and character_level >= lesson.min_character_level

func can_learn(step: int, id: String, character_level := 1) -> bool:
	return is_unlocked(step, id, character_level) and not is_learned(id)

func learn(step: int, id: String, persist: Callable, character_level := 1) -> Error:
	if not can_learn(step, id, character_level): return ERR_UNAVAILABLE
	levels[id] = 1
	var result: Error = persist.call()
	if result != OK: levels.erase(id)
	return result

# Returns true when this use raised the level.
func practice(id: String) -> bool:
	var goal := mastery_needed(id)
	if goal == 0: return false
	mastery[id] = mastery.get(id, 0) + 1
	if mastery[id] < goal: return false
	mastery.erase(id)
	levels[id] += 1
	return true

func power(id: String) -> int:
	return power_at(id, level_for(id))

static func power_at(id: String, rank: int) -> int:
	if rank < 2: return 0
	for page: Dictionary in BOOKS.values():
		if page.has(id): return page[id].power + (rank - 2) * page[id].extra
	return 0
