extends RefCounted

# Reward chests, one for every ten levels. They stack in the bag and are opened one at a time.
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const PREFIX := "chest_"
const RANKS := 8
# Yen worth this many ordinary kills on a map of the chest's level.
const KILLS := 30
# Chances per hundred, best rarity first.
const GEAR := {4: 5, 3: 25}
const GEM_TYPES := ["mob_damage", "boss_damage", "physical_attack", "curse_attack", "crit_damage", "hp", "guard", "cooldown"]

static func id_for(level: int) -> String:
	@warning_ignore("integer_division")
	return PREFIX + str(clampi(level / 10, 1, RANKS))

static func rank_of(id: String) -> int:
	for rank in range(1, RANKS + 1):
		if id == PREFIX + str(rank): return rank
	return 0

static func title(id: String) -> String:
	return "Rương chú cụ cấp %d" % (rank_of(id) * 10)

static func contents(id: String) -> String:
	var rank := rank_of(id)
	return "%d Yên, %d đá cường hóa, %d Mảnh nguyền, một ngọc cấp %d. Có thể ra trang bị Sử thi hoặc Huyền thoại." % [_yen(rank), _stones(rank), _shards(rank), _gem_level(rank)]

static func _yen(rank: int) -> int:
	return KILLS * (10 + 2 * (rank * 10 - 1))

static func _stones(rank: int) -> int:
	return 4 + 2 * rank

static func _shards(rank: int) -> int:
	return 4 + rank

static func _gem_level(rank: int) -> int:
	return 1 if rank < 4 else (2 if rank < 7 else 3)

# Slots the worst outcome needs. The chest frees its own slot when it is the last one.
static func _slots_needed(progress: Economy.Save.Progress, id: String) -> int:
	var fresh := 2
	for stack in [Economy.STONE, Economy.SHARD]: fresh += int(not progress.inventory.has(stack))
	return fresh - int(progress.inventory[id] == 1)

# Empty when the chest can be opened.
static func blocked(progress: Economy.Save.Progress, id: String) -> String:
	if rank_of(id) == 0 or not progress.inventory.has(id): return "Chưa có rương này"
	var missing := progress.used_slots + _slots_needed(progress, id) - progress.bag_capacity
	return "Cần trống thêm %d ô" % missing if missing > 0 else ""

# Returns what came out, or nothing when the chest stayed shut. A failed save gives the chest back.
static func open(save: Economy.Save, id: String, rng: RandomNumberGenerator) -> Dictionary:
	var progress := save.progress
	if not blocked(progress, id).is_empty(): return {}
	var rank := rank_of(id)
	var gem: String = Gear.GEMS.make_id(GEM_TYPES[rng.randi_range(0, GEM_TYPES.size() - 1)], _gem_level(rank))
	var result := {"yen": _yen(rank), "items": {Economy.STONE: _stones(rank), Economy.SHARD: _shards(rank), gem: 1}, "gear": ""}
	var stock := progress.inventory.duplicate()
	var gear := progress.gear
	if stock[id] == 1: progress.inventory.erase(id)
	else: progress.inventory[id] -= 1
	for item: String in result.items: progress.inventory[item] = progress.inventory.get(item, 0) + result.items[item]
	progress.yen += result.yen
	var tier := _gear_tier(rng.randi_range(1, 100))
	if tier >= 0:
		var slots := Gear.SLOTS.keys()
		var base := Gear.piece_for(slots[rng.randi_range(0, slots.size() - 1)], tier, gear.class_id, rng)
		if not base.is_empty():
			var level := rank * 10
			var lines: Dictionary = Gear.AFFIXES.roll(Gear.item(base).slot, tier, rng, "", 0.0, Gear.AFFIXES.band_for(level))
			result.gear = gear.grant(base, level, lines)
	if save.checkpoint() == OK: return result
	progress.inventory.assign(stock)
	progress.yen -= result.yen
	if not result.gear.is_empty():
		gear.owned.erase(result.gear)
		gear.affixes.erase(result.gear)
		gear.bands.erase(result.gear)
	return {}

static func _gear_tier(roll: int) -> int:
	for tier: int in GEAR:
		roll -= GEAR[tier]
		if roll <= 0: return tier
	return -1
