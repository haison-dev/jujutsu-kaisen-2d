extends Resource

@export var pools: Dictionary[String, PackedStringArray]
@export var maximums: Dictionary[String, float]
@export var lines_per_rarity: PackedInt32Array
@export var minimum_quality: PackedFloat32Array
@export var boost_levels: PackedInt32Array
@export var boost_factor: float
@export var primary_by_slot: Dictionary[String, String]
@export var primary_base: Dictionary[String, float]
@export var primary_per_rarity: Dictionary[String, float]
@export var primary_per_upgrade: Dictionary[String, float]
@export var level_band_size: int
@export var primary_per_band: float
@export var reroll_yen: Vector2i
@export var reroll_shards: Vector2i
@export var locked_cost_factor: float
@export var salvage_shards: Vector2i

func valid(slots: Array, tiers: int) -> bool:
	if level_band_size < 1 or boost_factor <= 1.0 or lines_per_rarity.size() != tiers \
		or minimum_quality.size() != tiers or not pools.has_all(slots) or not primary_by_slot.has_all(slots): return false
	for slot: String in slots:
		var keys := pools[slot]
		for count in lines_per_rarity:
			if count < 0 or count > keys.size(): return false
		for key in keys:
			if not maximums.has(key) or maximums[key] <= 0.0 or not is_finite(maximums[key]): return false
	for quality in minimum_quality:
		if quality <= 0.0 or quality > 1.0: return false
	for id in primary_by_slot.values():
		if not primary_base.has(id) or not primary_per_rarity.has(id) or not primary_per_upgrade.has(id): return false
	return primary_base.has("curse_attack") and primary_per_rarity.has("curse_attack") and primary_per_upgrade.has("curse_attack")

func roll(slot: String, tier: int, rng: RandomNumberGenerator, kept := "", value := 0.0) -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	var available := pools[slot].duplicate()
	if not kept.is_empty():
		result[kept] = value
		available.remove_at(available.find(kept))
	while result.size() < lines_per_rarity[tier]:
		var index := rng.randi_range(0, available.size() - 1)
		var id := available[index]
		available.remove_at(index)
		result[id] = snappedf(maximums[id] * rng.randf_range(minimum_quality[tier], 1.0), 0.00001)
	return result

func boost(lines: Dictionary, level: int, rng: RandomNumberGenerator) -> void:
	if level not in boost_levels or lines.is_empty(): return
	var id: String = lines.keys()[rng.randi_range(0, lines.size() - 1)]
	lines[id] = snappedf(lines[id] * boost_factor, 0.00001)

func valid_lines(lines: Variant, slot: String, tier: int, level: int) -> bool:
	if not lines is Dictionary or lines.size() != lines_per_rarity[tier]: return false
	var factor := 1.0
	for threshold in boost_levels:
		if threshold <= level: factor *= boost_factor
	for id in lines:
		if not id is String or id not in pools[slot] or not (lines[id] is int or lines[id] is float): return false
		var value: float = lines[id]
		if not is_finite(value) or value < maximums[id] * minimum_quality[tier] - 0.00001 \
			or value > maximums[id] * factor + 0.0001: return false
	return true

func band_for(level: int) -> int:
	@warning_ignore("integer_division")
	return maxi(1, level / level_band_size * level_band_size)

func primary(id: String, tier: int, band: int, level: int) -> float:
	var scale := 1.0 + float(band - 1) / level_band_size * primary_per_band
	return (primary_base[id] + tier * primary_per_rarity[id] + level * primary_per_upgrade[id]) * scale

func reroll_price(tier: int, locked: bool) -> Vector2i:
	var factor := locked_cost_factor if locked else 1.0
	return Vector2i(ceili((reroll_yen.x + tier * reroll_yen.y) * factor), ceili((reroll_shards.x + tier * reroll_shards.y) * factor))

func salvage_amount(tier: int) -> int:
	return salvage_shards.x + tier * salvage_shards.y
