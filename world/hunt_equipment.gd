extends RefCounted

const SLOTS := {
	"head": "Đầu", "body": "Thân", "feet": "Chân",
	"hands": "Tay", "charm": "Bùa", "ring": "Nhẫn",
}
const CLASSES := {
	&"brawler": "Võ đấu sư", &"summoner": "Triệu hồi sư", &"caster": "Thuật sư",
	&"guardian": "Hộ vệ", &"support": "Hỗ trợ",
}
const RARITIES := [
	{"name": "Thường", "color": Color("d2d4da"), "required_level": 1, "sockets": 0},
	{"name": "Không phổ biến", "color": Color("60d98c"), "required_level": 2, "sockets": 0},
	{"name": "Hiếm", "color": Color("60b7ff"), "required_level": 3, "sockets": 1},
	{"name": "Sử thi", "color": Color("cd90ff"), "required_level": 5, "sockets": 1},
	{"name": "Huyền thoại", "color": Color("ffbe47"), "required_level": 7, "sockets": 2},
	{"name": "Thần thoại", "color": Color("ff647b"), "required_level": 9, "sockets": 3},
]
# The six basic pieces are shared. Advanced items declare eligible classes.
const ITEMS := {
	"wraps": {"name": "Băng tay tập luyện", "slot": "hands", "tier": 0, "attack": 2},
	"jacket": {"name": "Áo võ sinh", "slot": "body", "tier": 1, "hp": 18, "defense": 1},
	"amulet": {"name": "Bùa trúc xanh", "slot": "charm", "tier": 2, "ce": 20},
	"gauntlets": {"name": "Quyền giáp sừng đỏ", "slot": "hands", "tier": 3, "attack": 6, "classes": [&"brawler"]},
	"mantle": {"name": "Áo choàng trấn yêu", "slot": "body", "tier": 4, "hp": 36, "defense": 2, "classes": [&"brawler", &"support"]},
	"seal": {"name": "Ngón tay Sukuna", "slot": "charm", "tier": 5, "ce": 35, "attack": 3, "classes": [&"brawler", &"caster"]},
	"headband": {"name": "Khăn buộc trán", "slot": "head", "tier": 0, "hp": 10},
	"tabi": {"name": "Giày võ sinh", "slot": "feet", "tier": 1, "defense": 1},
	"jade_ring": {"name": "Nhẫn ngọc bích", "slot": "ring", "tier": 2, "ce": 15},
	"tengu": {"name": "Mặt nạ Thiên Cẩu", "slot": "head", "tier": 3, "hp": 22, "defense": 1, "classes": [&"brawler", &"summoner"]},
	"wing_boots": {"name": "Giày hỏa vân", "slot": "feet", "tier": 4, "defense": 2, "hp": 14, "classes": [&"brawler", &"guardian"]},
	"ruby_ring": {"name": "Nhẫn huyết ngọc", "slot": "ring", "tier": 5, "ce": 25, "attack": 2, "classes": [&"brawler"]},
	"fox_charm": {"name": "Bùa hồ linh", "slot": "charm", "tier": 3, "ce": 32, "classes": [&"summoner"]},
	"moon_ring": {"name": "Nhẫn tử nguyệt", "slot": "ring", "tier": 5, "ce": 40, "attack": 2, "classes": [&"caster"]},
	"guardian_armor": {"name": "Giáp trấn thủ", "slot": "body", "tier": 4, "hp": 42, "defense": 3, "classes": [&"guardian"]},
	"lotus_glove": {"name": "Găng thanh liên", "slot": "hands", "tier": 3, "ce": 26, "hp": 12, "classes": [&"support"]},
}
const MOB_DROPS := ["jacket", "amulet", "headband", "tabi", "jade_ring"]
const BOSS_DROPS := ["gauntlets", "mantle", "seal", "tengu", "wing_boots", "ruby_ring",
	"fox_charm", "moon_ring", "guardian_armor", "lotus_glove"]
const RULES := preload("res://world/enhancement.tres")

# Each unique piece has its own persistent ID, separate from stackable items.
var owned: Array[String] = ["wraps"]
var equipped: Dictionary[String, String] = {}
var levels: Dictionary[String, int] = {}
var class_id: StringName

func _init(profession: StringName) -> void:
	class_id = profession

static func supports(id: String, profession: StringName) -> bool:
	if not ITEMS.has(id) or not CLASSES.has(profession):
		return false
	var item: Dictionary = ITEMS[id]
	return not item.has("classes") or profession in item.classes

static func class_label(id: String) -> String:
	if not ITEMS[id].has("classes"):
		return "Mọi nghề"
	var labels := PackedStringArray()
	for profession in ITEMS[id].classes:
		labels.append(CLASSES[profession])
	return " / ".join(labels)

static func rarity(id: String) -> Dictionary:
	return RARITIES[ITEMS[id].tier]

func can_use(id: String) -> bool:
	return id in owned and supports(id, class_id)

func can_toggle(id: String, level: int) -> bool:
	return can_use(id) and (equipped.get(ITEMS[id].slot) == id or level >= rarity(id).required_level)

func restore(ids: Variant, slots: Variant, upgrades: Variant = {}) -> bool:
	if not ids is Array or not slots is Dictionary or not upgrades is Dictionary:
		return false
	var checked: Array[String] = []
	for id in ids:
		if not id is String or not ITEMS.has(id) or id in checked:
			return false
		checked.append(id)
	for slot in slots:
		var id = slots[slot]
		if not slot is String or not id is String or id not in checked or ITEMS[id].slot != slot:
			return false
		if not supports(id, class_id):
			return false
	for id in upgrades:
		if not id is String or id not in checked or not upgrades[id] is int:
			return false
		if upgrades[id] < 0 or upgrades[id] > RULES.MAX_LEVEL:
			return false
	owned = checked
	equipped.assign(slots)
	levels.assign(upgrades)
	return true

func next_drop(boss: bool, reserved: Array[String] = []) -> String:
	for id in (BOSS_DROPS if boss else MOB_DROPS):
		if id not in owned and id not in reserved and supports(id, class_id):
			return id
	return ""

func item_bonus(id: String, stat: String) -> int:
	var item: Dictionary = ITEMS[id]
	var level: int = levels.get(id, 0)
	var amount: int = item.get(stat, 0)
	if stat == ("ce" if item.has("ce") else "hp"):
		amount += level
	if stat == "attack" and item.has(stat):
		amount += floori(level / 3.0)
	if stat == "defense" and item.has(stat):
		amount += floori(level / 5.0)
	return amount

func bonus(stat: String) -> int:
	var total := 0
	for id in equipped.values():
		total += item_bonus(id, stat)
	return total

func toggle(id: String, level: int, persist: Callable) -> bool:
	if not can_toggle(id, level): return false
	var slot: String = ITEMS[id].slot
	var previous := equipped.duplicate()
	if equipped.get(slot, "") == id:
		equipped.erase(slot)
	else:
		equipped[slot] = id
	if persist.call() == OK:
		return true
	equipped.assign(previous)
	return false
