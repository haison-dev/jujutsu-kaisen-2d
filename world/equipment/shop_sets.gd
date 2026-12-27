extends RefCounted

# A shop template identifies one class, band and slot. It never enters the loot pool.
const RULES := preload("res://world/equipment/equipment_affixes.tres")
const SLOTS := ["hands", "head", "body", "feet", "charm", "ring"]
const PRICES := [60, 60, 120, 120, 240, 240]
const NAMES := {&"brawler": "Yuji", &"summoner": "Megumi", &"caster": "Nobara", &"guardian": "Panda"}
const TITLES := {
	&"brawler": ["Băng tay", "Khăn trán", "Áo trùm", "Giày", "Bùa", "Nhẫn"],
	&"summoner": ["Găng tay", "Mặt nạ", "Áo cổ cao", "Giày", "Bùa", "Nhẫn"],
	&"caster": ["Búa", "Băng đô", "Áo khoác", "Bốt", "Bù nhìn", "Nhẫn"],
	&"guardian": ["Quyền giáp", "Băng đô", "Võ phục", "Giày vuốt", "Bùa", "Nhẫn"],
}
# Leave room for boss rolls: mix utility into the guaranteed lines on new purchases.
const PRIORITY := {
	&"brawler": ["accuracy", "move_speed", "control_resist", "cooldown", "physical_guard", "physical_attack", "crit"],
	&"summoner": ["energy_regen", "cooldown", "curse_guard", "control_resist", "curse_attack", "crit"],
	&"caster": ["accuracy", "cooldown", "control", "crit", "control_resist", "curse_attack", "hp"],
	&"guardian": ["control_resist", "move_speed", "control", "physical_guard", "hp", "physical_attack", "crit"],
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
				var primary: String = RULES.primary_by_slot[slot]
				if slot in ["hands", "ring"] and profession in [&"summoner", &"caster"]:
					primary = "curse_attack"
				pieces[key(profession, band, slot)] = {
					"name": TITLES[profession][i] + " " + NAMES[profession], "slot": slot,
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
