extends RefCounted

# A shop template identifies one class, band and slot. It never enters the loot pool.
const RULES := preload("res://world/equipment/equipment_affixes.tres")
const SLOTS := ["hands", "head", "body", "feet", "charm", "ring"]
const PRICES := [60, 60, 120, 120, 240, 240]
const NAMES := {&"brawler": "Yuji", &"summoner": "Megumi", &"caster": "Nobara", &"guardian": "Panda"}
const ART := {
	&"brawler": ["wraps", "headband", "jacket", "tabi", "amulet", "ruby_ring"],
	&"summoner": ["lotus_glove", "tengu", "mantle", "tabi", "fox_charm", "moon_ring"],
	&"caster": ["lotus_glove", "headband", "jacket", "wing_boots", "amulet", "moon_ring"],
	&"guardian": ["gauntlets", "headband", "guardian_armor", "wing_boots", "amulet", "jade_ring"],
}
const TITLES := {
	"wraps": "Băng tay", "headband": "Khăn trán", "jacket": "Áo", "tabi": "Giày", "amulet": "Bùa",
	"ruby_ring": "Nhẫn", "lotus_glove": "Găng tay", "tengu": "Mặt nạ", "mantle": "Áo choàng",
	"fox_charm": "Bùa", "moon_ring": "Nhẫn", "gauntlets": "Quyền giáp", "guardian_armor": "Giáp",
	"wing_boots": "Giày", "jade_ring": "Nhẫn",
}
const PRIORITY := {
	&"brawler": ["physical_attack", "attack_speed", "crit", "hp", "physical_guard", "curse_guard", "cooldown", "control"],
	&"summoner": ["curse_attack", "cooldown", "energy_regen", "curse_guard", "hp", "physical_guard", "crit"],
	&"caster": ["curse_attack", "crit", "accuracy", "cooldown", "hp", "dodge", "curse_guard"],
	&"guardian": ["hp", "physical_guard", "curse_guard", "physical_attack", "control", "control_resist", "attack_speed"],
}
static var bands: Array[int] = []
static var pieces: Dictionary[String, Dictionary] = {}

static func _static_init() -> void:
	bands.append(1)
	for band in range(RULES.level_band_size, RULES.MAX_BAND + 1, RULES.level_band_size):
		bands.append(band)
	for profession: StringName in NAMES:
		for band in bands:
			var tier := 0 if band == 1 else (1 if band < 30 else 2)
			for i in SLOTS.size():
				var slot: String = SLOTS[i]
				var art: String = ART[profession][i]
				var primary: String = RULES.primary_by_slot[slot]
				if slot in ["hands", "ring"] and profession in [&"summoner", &"caster"]:
					primary = "curse_attack"
				pieces[key(profession, band, slot)] = {
					"name": TITLES[art] + " " + NAMES[profession], "icon": art, "slot": slot,
					"classes": [profession], "band": band, "tier": tier, "primary": primary,
					"price": PRICES[i] * (1 + bands.find(band)), "lines": _lines(profession, slot, tier, band),
				}

static func key(profession: StringName, band: int, slot: String) -> String:
	return "shop_%s_%d_%s" % [profession, band, slot]

static func stock(profession: StringName, band: int) -> Array[String]:
	var ids: Array[String] = []
	if not NAMES.has(profession) or band not in bands: return ids
	for slot: String in SLOTS: ids.append(key(profession, band, slot))
	return ids

static func interval(band: int) -> String:
	var index := bands.find(band)
	if index == bands.size() - 1: return str(band)
	return "%d–%d" % [band, bands[index + 1] - 1]

static func _lines(profession: StringName, slot: String, tier: int, band: int) -> Dictionary[String, float]:
	var lines: Dictionary[String, float] = {}
	var allowed := RULES.lines_for(slot, tier)
	for stat: String in PRIORITY[profession]:
		if lines.size() == RULES.lines_per_rarity[tier]: break
		if stat in allowed:
			lines[stat] = snappedf(RULES.line_range(stat, tier, band).x, .00001)
	return lines
