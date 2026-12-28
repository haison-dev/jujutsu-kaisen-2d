extends RefCounted

const ShopSets := preload("res://world/equipment/shop_sets.gd")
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
	"gauntlets": {"name": "Quyền giáp sừng đỏ", "slot": "hands", "tier": 3, "attack": 6, "classes": [&"brawler", &"guardian"]},
	"mantle": {"name": "Áo choàng trấn yêu", "slot": "body", "tier": 4, "hp": 36, "defense": 2, "classes": [&"brawler", &"summoner", &"caster", &"support"]},
	"seal": {"name": "Ngón tay Sukuna", "slot": "charm", "tier": 5, "ce": 35, "attack": 3, "classes": [&"brawler", &"caster"]},
	"headband": {"name": "Khăn buộc trán", "slot": "head", "tier": 0, "hp": 10},
	"tabi": {"name": "Giày võ sinh", "slot": "feet", "tier": 1, "defense": 1},
	"jade_ring": {"name": "Nhẫn ngọc bích", "slot": "ring", "tier": 2, "ce": 15},
	"tengu": {"name": "Mặt nạ Thiên Cẩu", "slot": "head", "tier": 3, "hp": 22, "defense": 1, "classes": [&"brawler", &"summoner"]},
	"wing_boots": {"name": "Giày hỏa vân", "slot": "feet", "tier": 4, "defense": 2, "hp": 14, "classes": [&"brawler", &"summoner", &"guardian"]},
	"ruby_ring": {"name": "Nhẫn huyết ngọc", "slot": "ring", "tier": 5, "ce": 25, "attack": 2, "classes": [&"brawler", &"guardian"]},
	"fox_charm": {"name": "Bùa hồ linh", "slot": "charm", "tier": 3, "ce": 32, "classes": [&"summoner"]},
	"moon_ring": {"name": "Nhẫn tử nguyệt", "slot": "ring", "tier": 5, "ce": 40, "attack": 2, "classes": [&"summoner", &"caster"]},
	"guardian_armor": {"name": "Giáp trấn thủ", "slot": "body", "tier": 4, "hp": 42, "defense": 3, "classes": [&"guardian"]},
	"lotus_glove": {"name": "Găng thanh liên", "slot": "hands", "tier": 3, "ce": 26, "hp": 12, "classes": [&"summoner", &"caster", &"support"]},
}
const RULES := preload("res://world/equipment/enhancement.tres")
const AFFIXES := preload("res://world/equipment/equipment_affixes.tres")
const GEMS := preload("res://world/equipment/gem_rules.tres")
const STAT_NAMES := {
	"physical_attack": "Công thể thuật", "curse_attack": "Công chú thuật", "physical_guard": "Thủ thể thuật",
	"curse_guard": "Thủ chú thuật", "hp": "HP", "ce": "CE", "control_resist": "Kháng khống chế",
	"crit_damage": "Sát thương chí mạng", "accuracy": "Chính xác", "regen": "Hồi HP", "attack_speed": "Tốc đánh",
	"crit": "Chí mạng", "penetration": "Xuyên thủ", "leech": "Hút máu", "dodge": "Né tránh", "cooldown": "Giảm hồi chiêu",
	"move_speed": "Tốc chạy", "control": "Hiệu lực khống chế", "energy_regen": "Hồi CE",
	"mob_damage": "Sát thương lên quái", "boss_damage": "Sát thương lên boss",
}

static func line_text(id: String, value: float) -> String:
	return "%s  +%s%%" % [STAT_NAMES.get(id, id), String.num(value * 100.0, 2).replace(".", ",")]

# Each unique piece has its own persistent ID, separate from stackable items.
# "jacket@3#2" is the third jacket of rarity 3. A piece of its usual rarity leaves out the "@" part.
var owned: Array[String] = ["wraps"]
var equipped: Dictionary[String, String] = {}
var levels: Dictionary[String, int] = {}
var affixes: Dictionary[String, Dictionary] = {}
var locks: Dictionary[String, String] = {}
var bands: Dictionary[String, int] = {}
var sockets: Dictionary[String, Dictionary] = {}
# Sockets added to a piece after it dropped.
var drilled: Dictionary[String, int] = {}
var class_id: StringName

func _init(profession: StringName) -> void:
	class_id = profession
	affixes["wraps"] = {}
	bands["wraps"] = 1

static func template(id: String) -> String:
	return id.get_slice("#", 0).get_slice("@", 0)

# The ID of a template in another rarity.
static func with_tier(base: String, tier: int) -> String:
	return base if ITEMS[base].tier == tier else "%s@%d" % [base, tier]

static var _variants: Dictionary[String, Dictionary] = {}

static func item(id: String) -> Dictionary:
	var base := template(id)
	var kind := id.get_slice("#", 0)
	if ShopSets.pieces.has(kind): return ShopSets.pieces[kind]
	if kind == base or not ITEMS.has(base): return ITEMS.get(base, {})
	if not _variants.has(kind):
		var row: Dictionary = ITEMS[base].duplicate()
		row.tier = clampi(int(kind.get_slice("@", 1)), 0, RARITIES.size() - 1)
		_variants[kind] = row
	return _variants[kind]

static func is_gear(id: String) -> bool:
	return ITEMS.has(template(id)) or ShopSets.pieces.has(id.get_slice("#", 0))

static func valid_id(id: String) -> bool:
	if not is_gear(id): return false
	var tokens := id.split("#")
	if not ShopSets.pieces.has(tokens[0]) and tokens[0] != with_tier(template(id), item(id).tier): return false
	return tokens.size() == 1 or (tokens.size() == 2 and tokens[1].is_valid_int() and int(tokens[1]) > 0 and str(int(tokens[1])) == tokens[1])

# Every piece of one slot that can drop in a rarity: the best art that usually drops at or below it.
static func possible_pieces(slot: String, tier: int, profession: StringName) -> Array[String]:
	var best: Array[String] = []
	for id: String in ITEMS:
		if ITEMS[id].slot != slot or not supports(id, profession): continue
		var rank := _fit(id, tier)
		var current := _fit(best[0], tier) if not best.is_empty() else -INF
		if rank > current: best.clear()
		if rank >= current: best.append(id)
	for index in best.size(): best[index] = with_tier(best[index], tier)
	return best

static func piece_for(slot: String, tier: int, profession: StringName, rng: RandomNumberGenerator) -> String:
	var found := possible_pieces(slot, tier, profession)
	return found[rng.randi_range(0, found.size() - 1)] if not found.is_empty() else ""

static func _fit(id: String, tier: int) -> float:
	var usual: int = ITEMS[id].tier
	return usual if usual <= tier else -usual

static func supports(id: String, profession: StringName) -> bool:
	if not is_gear(id) or not CLASSES.has(profession):
		return false
	var row := item(id)
	return not row.has("classes") or profession in row.classes

static func class_label(id: String) -> String:
	var row := item(id)
	if not row.has("classes"):
		return "Mọi nghề"
	var labels := PackedStringArray()
	for profession in row.classes:
		labels.append(CLASSES[profession])
	return " / ".join(labels)

static func rarity(id: String) -> Dictionary:
	return RARITIES[item(id).tier]

func can_use(id: String) -> bool:
	return id in owned and supports(id, class_id)

func can_toggle(id: String, level: int) -> bool:
	return can_use(id) and (equipped.get(item(id).slot) == id or level >= required_level(id))

func salvage_blocker(id: String) -> String:
	if id not in owned: return "Chưa có món này."
	if equipped.get(item(id).slot) == id: return "Tháo ra để phân giải"
	if not sockets.get(id, {}).is_empty(): return "Tháo ngọc để phân giải"
	return ""

func salvage_candidates(max_tier: int) -> Array[String]:
	var items: Array[String] = []
	if max_tier < 0 or max_tier >= RARITIES.size(): return items
	for id in owned:
		if item(id).tier > max_tier or levels.get(id, 0) > 0 or locks.has(id) or drilled.has(id): continue
		if salvage_blocker(id).is_empty(): items.append(id)
	return items

static func salvage_shards(items: Array[String]) -> int:
	var total := 0
	for id in items: total += AFFIXES.salvage_amount(item(id).tier)
	return total

func required_level(id: String) -> int:
	return maxi(rarity(id).required_level, bands.get(id, item(id).get("band", 1)))

func restore(ids: Variant, slots: Variant, upgrades: Variant = {}) -> bool:
	if not ids is Array or not slots is Dictionary or not upgrades is Dictionary:
		return false
	var checked: Array[String] = []
	for id in ids:
		if not id is String or not valid_id(id) or id in checked:
			return false
		checked.append(id)
	for slot in slots:
		var id = slots[slot]
		if not slot is String or not id is String or id not in checked or item(id).slot != slot:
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

func restore_affixes(data: Variant, lock_data: Variant, level_bands: Variant) -> bool:
	if not data is Dictionary or not lock_data is Dictionary or not level_bands is Dictionary \
		or data.size() != owned.size() or level_bands.size() != owned.size(): return false
	for id in owned:
		var row := item(id)
		if not AFFIXES.valid_lines(data.get(id), row.slot, row.tier, levels.get(id, 0)): return false
		var band = level_bands.get(id)
		if row.has("band") and band != row.band: return false
		if not band is int or band < 1 or band > 80 or band != AFFIXES.band_for(band): return false
	for id in lock_data:
		if id not in owned or not lock_data[id] is String or not data[id].has(lock_data[id]): return false
	affixes.assign(data)
	locks.assign(lock_data)
	bands.assign(level_bands)
	return true

func migrate_affixes(seed_value: int) -> void:
	affixes.clear()
	locks.clear()
	bands.clear()
	var rng := RandomNumberGenerator.new()
	for id in owned:
		rng.seed = hash([seed_value, id])
		var row := item(id)
		var lines := AFFIXES.roll(row.slot, row.tier, rng)
		for threshold in AFFIXES.boost_levels:
			if threshold <= levels.get(id, 0): AFFIXES.boost(lines, threshold, rng)
		affixes[id] = lines
		bands[id] = 1

func grant(id: String, level: int, lines: Dictionary) -> String:
	if "#" in id or not valid_id(id) or not supports(id, class_id): return ""
	var row := item(id)
	if row.has("band") and row.band != level: return ""
	if not AFFIXES.valid_lines(lines, row.slot, row.tier, 0): return ""
	var instance := id
	var suffix := 1
	while instance in owned:
		instance = "%s#%d" % [id, suffix]
		suffix += 1
	owned.append(instance)
	affixes[instance] = lines.duplicate()
	bands[instance] = AFFIXES.band_for(clampi(level, 1, 80))
	return instance

# Sockets that can hold a gem now.
func socket_count(id: String) -> int:
	return rarity(id).sockets + drilled.get(id, 0)

static func socket_limit(id: String) -> int:
	return GEMS.MAX_SOCKETS if is_gear(id) else 0

func can_drill(id: String) -> bool:
	return can_use(id) and socket_count(id) < socket_limit(id)

func drill_chance(id: String) -> int:
	return GEMS.drill_chances[socket_count(id)] if can_drill(id) else 0

func drill_price(id: String) -> int:
	if not can_drill(id): return 0
	return GEMS.drill_price(item(id).tier, bands.get(id, 1), drilled.get(id, 0))

func restore_drilled(data: Variant) -> bool:
	if not data is Dictionary: return false
	for id in data:
		if id not in owned or not data[id] is int or data[id] < 1 or rarity(id).sockets + data[id] > socket_limit(id): return false
	drilled.assign(data)
	return true

func can_socket(id: String, slot: int, gem: String) -> bool:
	if not can_use(id) or not GEMS.is_gem(gem) or slot < 0 or slot >= socket_count(id): return false
	var current: Dictionary = sockets.get(id, {})
	if current.has(slot): return false
	for other: String in current.values():
		if GEMS.type_of(gem) == GEMS.type_of(other): return false
	return true

func restore_sockets(data: Variant) -> bool:
	if not data is Dictionary: return false
	for id in data:
		if id not in owned or not data[id] is Dictionary: return false
		var capacity := socket_count(id)
		var types := PackedStringArray()
		for slot in data[id]:
			var gem = data[id][slot]
			if not slot is int or slot < 0 or slot >= capacity or not gem is String or not GEMS.is_gem(gem): return false
			var type := GEMS.type_of(gem)
			if type in types: return false
			types.append(type)
	sockets.assign(data)
	return true

func primary_stat(id: String) -> String:
	var row := item(id)
	if row.has("primary"): return row.primary
	# Drop origin isn't stored. Resolve epic and higher rings per wearer, including old copies.
	if row.slot == "ring" and row.tier >= 3 and class_id in [&"brawler", &"guardian"]:
		return "physical_attack"
	if row.slot in ["hands", "ring"] and (StringName("caster") in row.get("classes", []) or row.has("ce")):
		return "curse_attack"
	return AFFIXES.primary_by_slot[row.slot]

func primary_at(id: String, level: int) -> float:
	var row := item(id)
	return AFFIXES.primary(primary_stat(id), row.tier, bands.get(id, row.get("band", 1)), level)

func main_bonus(stat: String) -> float:
	var total := 0.0
	for id: String in equipped.values():
		if primary_stat(id) == stat: total += primary_at(id, levels.get(id, 0))
	return total

func affix_bonus(stat: String) -> float:
	var total := 0.0
	for id: String in equipped.values(): total += float(affixes.get(id, {}).get(stat, 0.0))
	return total

func item_bonus(id: String, stat: String) -> int:
	return bonus_at(id, stat, levels.get(id, 0))

static func bonus_at(id: String, stat: String, level: int) -> int:
	var row := item(id)
	var amount: int = row.get(stat, 0)
	if stat == ("ce" if row.has("ce") else "hp"):
		amount += level
	if stat == "attack" and row.has(stat):
		amount += floori(level / 3.0)
	if stat == "defense" and row.has(stat):
		amount += floori(level / 5.0)
	return amount

func bonus(stat: String) -> int:
	var total := 0
	for id in equipped.values():
		total += item_bonus(id, stat)
	return total

func toggle(id: String, level: int, persist: Callable) -> bool:
	if not can_toggle(id, level): return false
	var slot: String = item(id).slot
	var previous := equipped.duplicate()
	if equipped.get(slot, "") == id:
		equipped.erase(slot)
	else:
		equipped[slot] = id
	if persist.call() == OK:
		return true
	equipped.assign(previous)
	return false
