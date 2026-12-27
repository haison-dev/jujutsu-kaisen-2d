extends Resource

const MAX_BAND := 80

@export var pools: Dictionary[String, PackedStringArray]
@export var maximums: Dictionary[String, float]
@export var lines_per_rarity: PackedInt32Array
@export var minimum_quality: PackedFloat32Array
@export var maximum_quality: PackedFloat32Array
# Fewest lines a piece from an older save may have, and the lowest quality they were rolled with.
@export var legacy_lines: PackedInt32Array
# Lowest rarity that can roll a line. Lines without an entry start at the first rarity.
@export var line_rarity: Dictionary[String, int]
# Share of a line at the lowest source level. It grows to the full size at the highest one.
@export var line_start: float
@export var boost_levels: PackedInt32Array
@export var boost_factor: float
@export var primary_by_slot: Dictionary[String, String]
@export var primary_base: Dictionary[String, float]
@export var primary_per_rarity: Dictionary[String, float]
@export var primary_per_upgrade: Dictionary[String, float]
@export var level_band_size: int
# Growth of a main stat for every band of source levels.
@export var band_growth: Dictionary[String, float]
@export var reroll_yen: Vector2i
@export var reroll_shards: Vector2i
@export var locked_cost_factor: float
@export var salvage_shards: Vector2i

func valid(slots: Array, tiers: int) -> bool:
	if level_band_size < 1 or boost_factor <= 1.0 or lines_per_rarity.size() != tiers \
		or minimum_quality.size() != tiers or maximum_quality.size() != tiers or legacy_lines.size() != tiers \
		or line_start <= 0.0 or line_start > 1.0 or not pools.has_all(slots) or not primary_by_slot.has_all(slots): return false
	for slot: String in slots:
		var keys := pools[slot]
		for tier in tiers:
			if legacy_lines[tier] < 0 or legacy_lines[tier] > lines_per_rarity[tier] or lines_per_rarity[tier] > lines_for(slot, tier).size(): return false
		for key in keys:
			if not maximums.has(key) or maximums[key] <= 0.0 or not is_finite(maximums[key]): return false
	for tier in tiers:
		if minimum_quality[tier] <= 0.0 or maximum_quality[tier] < minimum_quality[tier] or maximum_quality[tier] > 1.0: return false
	for id in primary_by_slot.values():
		if not primary_base.has(id) or not primary_per_rarity.has(id) or not primary_per_upgrade.has(id) or not band_growth.has(id): return false
	return primary_base.has("curse_attack") and primary_per_rarity.has("curse_attack") and primary_per_upgrade.has("curse_attack")

func lines_for(slot: String, tier: int) -> PackedStringArray:
	var result := PackedStringArray()
	for id in pools[slot]:
		if tier >= line_rarity.get(id, 0): result.append(id)
	return result

# Smallest and largest value of a new line.
func line_range(id: String, tier: int, band := MAX_BAND) -> Vector2:
	var share := lerpf(line_start, 1.0, float(band - 1) / (MAX_BAND - 1))
	return Vector2(minimum_quality[tier], maximum_quality[tier]) * maximums[id] * share

func roll(slot: String, tier: int, rng: RandomNumberGenerator, kept := "", value := 0.0, band := MAX_BAND) -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	var available := lines_for(slot, tier)
	if not kept.is_empty():
		result[kept] = value
		if kept in available: available.remove_at(available.find(kept))
	while result.size() < lines_per_rarity[tier]:
		var index := rng.randi_range(0, available.size() - 1)
		var id := available[index]
		available.remove_at(index)
		var limits := line_range(id, tier, band)
		result[id] = snappedf(rng.randf_range(limits.x, limits.y), 0.00001)
	return result

func boost(lines: Dictionary, level: int, rng: RandomNumberGenerator) -> void:
	if level not in boost_levels or lines.is_empty(): return
	var id: String = lines.keys()[rng.randi_range(0, lines.size() - 1)]
	lines[id] = snappedf(lines[id] * boost_factor, 0.00001)

# Older pieces may have fewer lines, or lines that now need a higher rarity.
func valid_lines(lines: Variant, slot: String, tier: int, level: int) -> bool:
	if not lines is Dictionary or lines.size() < legacy_lines[tier] or lines.size() > lines_per_rarity[tier]: return false
	var factor := 1.0
	for threshold in boost_levels:
		if threshold <= level: factor *= boost_factor
	for id in lines:
		if not id is String or id not in pools[slot] or not (lines[id] is int or lines[id] is float): return false
		var value: float = lines[id]
		if not is_finite(value) or value < line_range(id, tier, 1).x - 0.00001 \
			or value > maximums[id] * factor + 0.0001: return false
	return true

func band_for(level: int) -> int:
	@warning_ignore("integer_division")
	return maxi(1, level / level_band_size * level_band_size)

func primary(id: String, tier: int, band: int, level: int) -> float:
	var scale := 1.0 + float(band - 1) / level_band_size * band_growth[id]
	return (primary_base[id] + tier * primary_per_rarity[id] + level * primary_per_upgrade[id]) * scale

func reroll_price(tier: int, locked: bool) -> Vector2i:
	var factor := locked_cost_factor if locked else 1.0
	return Vector2i(ceili((reroll_yen.x + tier * reroll_yen.y) * factor), ceili((reroll_shards.x + tier * reroll_shards.y) * factor))

func salvage_amount(tier: int) -> int:
	return salvage_shards.x + tier * salvage_shards.y
