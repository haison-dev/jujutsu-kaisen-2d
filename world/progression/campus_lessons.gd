extends RefCounted

# A skill is learned once. After that every use in combat adds one point of mastery,
# and a full bar raises the skill by one level.
const GROWTH := preload("res://world/progression/growth.tres")
const MAX_LEVEL := GROWTH.MAX_SKILL_LEVEL
# "value" and "unit" describe a skill that deals no damage. Its power is a share of the value.
const LESSONS := {
	"flash_cut": {"title": "Đấm áp sát", "step": 1, "min_character_level": 0, "goal": "Nhận bài tập của Gojo",
		"power": 4, "extra": 2, "note": "Lao tới và đánh mọi quái quanh mục tiêu.", "effect": "Sát thương diện rộng"},
	"double_hit": {"title": "Kính Đình Quyền", "step": 3, "min_character_level": 0, "goal": "Hoàn thành bài tập",
		"power": 3, "extra": 2, "note": "Cú đấm hai nhịp, chú lực đến sau một nhịp.", "effect": "Sát thương hai nhịp"},
	"black_flash": {"title": "Hắc Thiểm", "step": 2, "min_character_level": 0, "goal": "Đấm áp sát người rơm",
		"power": 8, "extra": 4, "note": "Dồn chú lực đúng khoảnh khắc va chạm.", "effect": "Sát thương"},
	"energy_buff": {"title": "Chú lực", "step": 4, "min_character_level": 0, "goal": "Hoàn thành Rừng trúc",
		"power": 10, "extra": 5, "note": "Bọc chú lực quanh người để tăng sát thương.", "effect": "Sát thương khi bật"},
	"manji_kick": {"title": "Mãn Tự Cước", "step": 4, "min_character_level": 15, "goal": "Đạt cấp 15",
		"power": 3, "extra": 1, "note": "Xoay người né đòn rồi đá vòng, làm chậm quái quanh mình.", "effect": "Sát thương quanh người"},
	"rapid_fists": {"title": "Liên Hoàn Quyền", "step": 4, "min_character_level": 25, "goal": "Đạt cấp 25",
		"power": 2, "extra": 1, "note": "Năm cú đấm nhanh vào một mục tiêu, dồn chuỗi đòn.", "effect": "Sát thương mỗi cú"},
	"ground_breaker": {"title": "Phá Địa Quyền", "step": 4, "min_character_level": 35, "goal": "Đạt cấp 35",
		"power": 6, "extra": 3, "note": "Đấm xuống đất, đánh tối đa sáu quái trong vòng rộng.", "effect": "Sát thương diện rộng"},
	"black_flash_chain": {"title": "Hắc Thiểm Liên Kích", "step": 4, "min_character_level": 50, "goal": "Đạt cấp 50",
		"power": 7, "extra": 4, "note": "Bốn Hắc Thiểm liên tiếp lên một mục tiêu.", "effect": "Sát thương mỗi cú"},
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
	"rabbit_escape": {"title": "Thoát Thố", "step": 4, "min_character_level": 15, "goal": "Đạt cấp 15", "value": 3.0, "unit": " giây",
		"power": 5, "extra": 3, "note": "Đàn thỏ làm chậm quái và giúp Megumi khó trúng đòn.", "effect": "Thời gian né đòn"},
	"max_elephant": {"title": "Mãn Tượng", "step": 4, "min_character_level": 25, "goal": "Đạt cấp 25",
		"power": 20, "extra": 10, "note": "Voi rơi xuống phun nước, đánh và đẩy lùi quái trên diện rộng.", "effect": "Sát thương diện rộng"},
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
	"hammer_shock": {"title": "Búa Chấn", "step": 4, "min_character_level": 15, "goal": "Đạt cấp 15",
		"power": 3, "extra": 1, "note": "Vung búa đẩy lùi quái áp sát và ghim một đinh lên mỗi con.", "effect": "Sát thương quanh người"},
	"hammer_flash": {"title": "Hắc Thiểm · Búa", "step": 4, "min_character_level": 25, "goal": "Đạt cấp 25",
		"power": 8, "extra": 4, "note": "Một cú nện mạnh lên một mục tiêu, giữ lại đinh đang ghim.", "effect": "Sát thương"},
	"nail_forest": {"title": "Rừng Đinh", "step": 4, "min_character_level": 35, "goal": "Đạt cấp 35",
		"power": 2, "extra": 1, "note": "Rải đinh thành vùng trong 5 giây, làm chậm quái. Trâm kích nổ được cả vùng.", "effect": "Sát thương mỗi nhịp"},
	"linked_resonance": {"title": "Cộng Hưởng Liên Kết", "step": 4, "min_character_level": 50, "goal": "Đạt cấp 50",
		"power": 16, "extra": 8, "note": "Đánh xuyên giáp mọi mục tiêu đang ghim đinh. Nhiều đinh thì mạnh hơn.", "effect": "Sát thương mỗi mục tiêu"},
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
	"guard_stance": {"title": "Thủ Thế", "step": 4, "min_character_level": 15, "goal": "Đạt cấp 15", "value": 12.0, "unit": "% HP",
		"power": 8, "extra": 4, "note": "Tạo khiên, giảm sát thương nhận trong 4 giây và kéo quái gần vào mình.", "effect": "Khiên"},
	"horn_charge": {"title": "Húc Sừng", "step": 4, "min_character_level": 25, "goal": "Đạt cấp 25",
		"power": 8, "extra": 4, "note": "Lõi Tam Giác Long lao thẳng, đánh và làm choáng quái trên đường.", "effect": "Sát thương trên đường"},
	"earthquake": {"title": "Địa Chấn", "step": 4, "min_character_level": 35, "goal": "Đạt cấp 35",
		"power": 4, "extra": 2, "note": "Nện xuống đất tạo hai vòng chấn động nối tiếp.", "effect": "Sát thương mỗi vòng"},
	"triple_core": {"title": "Tam Lõi Hợp Kích", "step": 4, "min_character_level": 50, "goal": "Đạt cấp 50",
		"power": 8, "extra": 4, "note": "Ba lõi cùng đánh quanh người rồi dựng lại khiên.", "effect": "Sát thương mỗi đòn"},
}
const Classes := preload("res://characters/character_classes.gd")
const BOOKS := {Classes.YUJI: LESSONS, Classes.MEGUMI: SPIRIT_LESSONS, Classes.NOBARA: NAIL_LESSONS, Classes.PANDA: CORE_LESSONS}
# The basic attack of each class. Everyone knows it from the start, so it stays out of the books above,
# which list what can be learned, unlocked and branched. "bar" names its row in the mastery goals.
const BASICS := {
	Classes.YUJI: {"id": "basic_punch", "bar": "basic_punch", "title": "Quyền Chú Lực",
		"note": "Ba cú đấm liên tiếp bọc chú lực. Lên cấp thì đấm nhanh và mạnh hơn.", "effect": "Sát thương đánh thường"},
	Classes.MEGUMI: {"id": "basic_punch", "bar": "summoner_punch", "title": "Thể Thuật",
		"note": "Áp sát rồi ra đòn tay không. Lên cấp thì đánh nhanh và mạnh hơn, thức thần không đổi.", "effect": "Sát thương đánh thường"},
	Classes.NOBARA: {"id": "basic_nail", "bar": "basic_nail", "title": "Đinh Chú Lực",
		"note": "Vung búa phóng từng chiếc đinh bọc chú lực. Lên cấp thì phóng nhanh và mạnh hơn.", "effect": "Sát thương đánh thường"},
	Classes.PANDA: {"id": "basic_paw", "bar": "basic_paw", "title": "Quyền Gấu Trúc",
		"note": "Ba cú đấm nặng tay của Panda. Lên cấp thì đấm nhanh và mạnh hơn.", "effect": "Sát thương đánh thường"},
}
# Older saves awarded this many points per character level, starting at the given level.
const LEGACY_POINTS := {2: 1, 10: 2, 20: 3, 40: 4, 60: 5}
# Level of the character. A skill is out of reach below its own level.
var reached_level := 1
var levels: Dictionary[String, int] = {}
var mastery: Dictionary[String, int] = {}
var book: Dictionary
var basic: Dictionary
var basic_level := 1
var basic_points := 0

func _init(class_id := Classes.YUJI) -> void:
	book = BOOKS[class_id]
	basic = BASICS[class_id]

func restore(data: Variant, character_level: int, step: int) -> bool:
	reached_level = character_level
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
	# The first skills used to be free to cast, so those already unlocked count as learned.
	for id: String in book:
		if book[id].min_character_level > 0: continue
		if is_unlocked(step, id, character_level) and not restored.has(id): restored[id] = 1
	levels = restored
	mastery = {}
	basic_level = 1
	basic_points = 0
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
	# Saves from before the basic attack had levels have no entry and start at level 1.
	if not _restore_basic(data.get("basic", {"level": 1, "points": 0})): return false
	levels = restored
	mastery = points
	return true

func _restore_basic(data: Variant) -> bool:
	if not data is Dictionary: return false
	var rank: Variant = data.get("level")
	var points: Variant = data.get("points")
	if not rank is int or rank < 1 or rank > MAX_LEVEL or not points is int or points < 0 or (rank == MAX_LEVEL and points > 0): return false
	basic_level = rank
	basic_points = mini(points, maxi(0, GROWTH.mastery_needed(basic.bar, rank) - 1))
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
	return {"levels": levels.duplicate(), "mastery": mastery.duplicate(), "basic": {"level": basic_level, "points": basic_points}}

func is_basic(id: String) -> bool:
	return id == basic.id

# Title, note and effect of a skill or of the basic attack.
func lesson_for(id: String) -> Dictionary:
	return basic if is_basic(id) else book[id]

func level_for(id: String) -> int:
	return basic_level if is_basic(id) else levels.get(id, 0)

# Points in the current bar.
func points_for(id: String) -> int:
	return basic_points if is_basic(id) else mastery.get(id, 0)

func is_learned(id: String) -> bool:
	return is_basic(id) or (levels.has(id) and reached_level >= book[id].min_character_level)

# Why the player cannot learn or use this skill yet. Empty once it is learned.
func lock_reason(step: int, id: String) -> String:
	if is_learned(id): return ""
	var lesson: Dictionary = book[id]
	if reached_level < lesson.min_character_level: return "Cần cấp %d" % lesson.min_character_level
	return "Chưa học" if step >= lesson.step else "Mở khi: " + lesson.goal

func mastery_needed(id: String) -> int:
	return GROWTH.mastery_needed(basic.bar if is_basic(id) else id, level_for(id))

func is_unlocked(step: int, id: String, character_level := 1) -> bool:
	if not book.has(id): return false
	var lesson: Dictionary = book[id]
	return step >= lesson.step and character_level >= lesson.min_character_level

func can_learn(step: int, id: String, character_level := 1) -> bool:
	return is_unlocked(step, id, character_level) and not is_learned(id)

func learn(step: int, id: String, persist: Callable, character_level := 1) -> Error:
	if not can_learn(step, id, character_level): return ERR_UNAVAILABLE
	reached_level = character_level
	levels[id] = 1
	var result: Error = persist.call()
	if result != OK: levels.erase(id)
	return result

# Returns true when this use raised the level.
func practice(id: String) -> bool:
	var goal := mastery_needed(id)
	if goal == 0: return false
	if is_basic(id):
		basic_points += 1
		if basic_points < goal: return false
		basic_points = 0
		basic_level += 1
		return true
	mastery[id] = mastery.get(id, 0) + 1
	if mastery[id] < goal: return false
	mastery.erase(id)
	levels[id] += 1
	return true

# What the level of the basic attack multiplies. Level 1 changes nothing.
func basic_damage() -> float:
	return GROWTH.basic_damage(basic_level)

func basic_speed() -> float:
	return GROWTH.basic_speed(basic_level)

func power(id: String) -> int:
	return power_at(id, level_for(id))

static func power_at(id: String, rank: int) -> int:
	if rank < 2: return 0
	var lesson := _find(id)
	return 0 if lesson.is_empty() else lesson.power + (rank - 2) * lesson.extra

static func _find(id: String) -> Dictionary:
	for page: Dictionary in BOOKS.values():
		if page.has(id): return page[id]
	return {}

static func has_value(id: String) -> bool:
	return _find(id).has("value")

# What a skill without damage gives at one level.
static func value_at(id: String, rank: int) -> float:
	return _find(id).value * (1.0 + power_at(id, rank) / 100.0)

static func value_text(id: String, rank: int) -> String:
	return String.num(value_at(id, rank), 1).trim_suffix(".0").replace(".", ",") + _find(id).unit

func value(id: String) -> float:
	return value_at(id, level_for(id))
