extends RefCounted

const Save := preload("res://world/accounts/hunt_save.gd")
const Tools := preload("res://world/equipment/curse_tools.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const HP := "hp_potion"
const CE := "ce_potion"
const SHARD := "curse_shard"
const BAG := "bag_upgrade"
const STONE := "enhancement_stone"
const REVIVE := "revival_charm"
const POTIONS := [HP, CE]
const CATALOG := {
	HP: {"name": "Thuốc HP", "buy": 30, "sell": 15, "restore": 40},
	CE: {"name": "Thuốc CE", "buy": 25, "sell": 12, "restore": 35},
	SHARD: {"name": "Mảnh nguyền", "buy": 0, "sell": 8, "restore": 0},
	BAG: {"name": "Túi mở rộng", "buy": 200, "sell": 0, "restore": 0},
	REVIVE: {"name": "Bùa hồi sinh", "buy": 100, "sell": 0, "restore": 0},
}
const ShopSets := Gear.ShopSets
const MAX_QUANTITY := 99
const POTION_DELAY := 3.0
const POTION_SHARE := 10
const SAVE_ERROR := "Chưa thể lưu. Giao dịch đã hủy."

var cooldown := 0.0

# Independent percentages. Rolls never edit the wallet or reserve bag space.
const YEN := "yen"
const RATES := {
	"wound": {YEN: 30, SHARD: 15, STONE: 5},
	"normal": {YEN: 75, SHARD: 60, STONE: 30},
	"elite": {YEN: 85, SHARD: 80, STONE: 60},
	"boss": {YEN: 95, SHARD: 100, STONE: 100},
}
# Rarities per 1,000 defeats. They exclude each other.
const GEAR_RATES := {
	"wound": {1: 10, 0: 30},
	"normal": {3: 6, 2: 30, 1: 56, 0: 88},
	"elite": {5: 2, 4: 20, 3: 120},
	"boss": {5: 2, 4: 80, 3: 600},
}
var rng := RandomNumberGenerator.new()

func gear_drop(gear, reserved: Array[String], rank: String, roll: int) -> String:
	for tier: int in GEAR_RATES[rank]:
		roll -= GEAR_RATES[rank][tier]
		if roll <= 0: return _any_piece(gear, reserved, tier)
	return ""

# Every slot is as likely as the others. A kind that already lies on the ground does not drop again.
func _any_piece(gear, reserved: Array[String], tier: int) -> String:
	var found: Array[String] = []
	for slot: String in Gear.SLOTS:
		var id := Gear.piece_for(slot, tier, gear.class_id, rng)
		if not id.is_empty() and id not in reserved: found.append(id)
	return found[rng.randi_range(0, found.size() - 1)] if not found.is_empty() else ""

func roll_loot(gear, reserved: Array[String], boss: bool, lethal: bool, elite: bool, map_level: int) -> Dictionary:
	var rank := "normal"
	if not lethal:
		rank = "wound"
	elif boss:
		rank = "boss"
	elif elite:
		rank = "elite"
	var rates: Dictionary = RATES[rank]
	var base_yen := 10 + 2 * (map_level - 1)
	var items := {}
	for id in rates:
		if rng.randi_range(1, 100) > rates[id]:
			continue
		match id:
			YEN:
				var factor := 5 if boss else (2 if elite else 1)
				items[id] = base_yen * factor if lethal else base_yen >> 1
			SHARD: items[id] = 4 if boss and lethal else 1
			STONE: items[id] = 3 if boss and lethal else 1
	var piece := gear_drop(gear,reserved,rank,rng.randi_range(1,1000))
	if not piece.is_empty():
		var row := Gear.item(piece)
		items[piece] = {"level": map_level, "lines": Gear.AFFIXES.roll(row.slot, row.tier, rng, "", 0.0, Gear.AFFIXES.band_for(map_level))}
	if lethal:
		var gem := Gear.GEMS.drop(rng)
		if not gem.is_empty(): items[gem] = 1
	return items

static func can_enhance(progress: Save.Progress, id: String, attempts := 1) -> bool:
	var gear := progress.gear
	var rules := Gear.RULES
	var level: int = gear.levels.get(id, 0)
	if attempts not in [1, rules.BATCH] or not gear.can_use(id) or not rules.valid() or level >= rules.MAX_LEVEL: return false
	var price := rules.cost(level, attempts)
	return progress.yen >= price.x and progress.inventory.get(STONE, 0) >= price.y

func enhance(save: Save, id: String, roll: int) -> String:
	return enhance_rolls(save, id, PackedInt32Array([roll]))

func enhance_rolls(save: Save, id: String, rolls: PackedInt32Array) -> String:
	var progress := save.progress
	var gear := progress.gear
	var rules := gear.RULES
	var attempts := rolls.size()
	if not gear.can_use(id) or not rules.valid() or attempts not in [1, rules.BATCH]:
		return "Không thể cường hóa."
	var level: int = gear.levels.get(id, 0)
	if level >= rules.MAX_LEVEL:
		return "Đã đạt cấp tối đa."
	if not can_enhance(progress, id, attempts): return "Chưa đủ Yên hoặc đá."
	var price := rules.cost(level, attempts)
	var success := false
	for roll in rolls:
		if roll < 1 or roll > 100: return "Không thể cường hóa."
		if roll <= rules.chance[level]: success = true
	var had_level := gear.levels.has(id)
	var previous: Dictionary = gear.affixes.get(id, {}).duplicate()
	if success:
		gear.levels[id] = level + 1
		Gear.AFFIXES.boost(gear.affixes.get(id, {}), level + 1, rng)
	if not _commit(save, STONE, -price.y, -price.x):
		if had_level:
			gear.levels[id] = level
		else:
			gear.levels.erase(id)
		gear.affixes[id] = previous
		return SAVE_ERROR
	var result := "Thành công  ·  +%d" % (level + 1) if success else "Thất bại  ·  Giữ cấp +%d" % level
	return result + "   ·   −%d Yên   −%d đá" % [price.x, price.y]

func toggle_affix_lock(save: Save, id: String, line: String) -> Error:
	var gear := save.progress.gear
	if not gear.can_use(id) or not gear.affixes.get(id, {}).has(line): return ERR_UNAVAILABLE
	var previous: String = gear.locks.get(id, "")
	if previous == line: gear.locks.erase(id)
	else: gear.locks[id] = line
	var result := save.checkpoint()
	if result != OK:
		if previous.is_empty(): gear.locks.erase(id)
		else: gear.locks[id] = previous
	return result

func reroll_affixes(save: Save, id: String) -> String:
	var progress := save.progress
	var gear := progress.gear
	var current: Dictionary = gear.affixes.get(id, {})
	var locked: String = gear.locks.get(id, "")
	if not gear.can_use(id) or current.size() <= int(not locked.is_empty()): return "Không có dòng để tẩy."
	var row := Gear.item(id)
	var price := Gear.AFFIXES.reroll_price(row.tier, not locked.is_empty())
	if progress.yen < price.x or progress.inventory.get(SHARD, 0) < price.y:
		return "Chưa đủ Yên hoặc Mảnh nguyền."
	gear.affixes[id] = Gear.AFFIXES.roll(row.slot, row.tier, rng, locked, current.get(locked, 0.0), gear.bands.get(id, 1))
	if not _commit(save, SHARD, -price.y, -price.x):
		gear.affixes[id] = current
		return SAVE_ERROR
	return "Đã tẩy dòng phụ."

# Destroys one piece for shards. Worn or gemmed pieces must be cleared first.
func salvage(save: Save, id: String) -> String:
	var blocker := save.progress.gear.salvage_blocker(id)
	if not blocker.is_empty(): return blocker
	return _salvage_items(save, [id])

func salvage_up_to(save: Save, max_tier: int, confirmed: Array[String]) -> String:
	var items := save.progress.gear.salvage_candidates(max_tier)
	if items != confirmed: return "Trang bị đã thay đổi. Hãy chọn lại."
	if items.is_empty(): return "Không có trang bị phù hợp."
	return _salvage_items(save, items)

func _salvage_items(save: Save, items: Array[String]) -> String:
	var gear := save.progress.gear
	var amount := Gear.salvage_shards(items)
	var owned := gear.owned.duplicate()
	var tables: Array[Dictionary] = [gear.levels, gear.affixes, gear.locks, gear.bands, gear.sockets, gear.drilled]
	var previous := tables.map(func(table): return table.duplicate())
	var removed: Dictionary[String, bool] = {}
	for id in items:
		removed[id] = true
		for table in tables: table.erase(id)
	gear.owned.assign(owned.filter(func(id: String) -> bool: return not removed.has(id)))
	if _commit(save, SHARD, amount, 0): return "Đã phân giải %d món  ·  +%d Mảnh nguyền" % [items.size(), amount]
	gear.owned.assign(owned)
	for i in tables.size(): tables[i].assign(previous[i])
	return SAVE_ERROR

func combine_gem(save: Save, gem: String) -> Error:
	var progress := save.progress
	var rules := Gear.GEMS
	var count: int = progress.inventory.get(gem, 0)
	if not rules.is_gem(gem) or rules.level_of(gem) >= rules.maximum_level or count < rules.merge_quantity:
		return ERR_UNAVAILABLE
	var merged := rules.make_id(rules.type_of(gem), rules.level_of(gem) + 1)
	if count > rules.merge_quantity and not progress.can_add_stack(merged): return ERR_OUT_OF_MEMORY
	var previous: int = progress.inventory.get(merged, 0)
	progress.inventory[merged] = previous + 1
	if _commit(save, gem, -rules.merge_quantity, 0): return OK
	if previous > 0: progress.inventory[merged] = previous
	else: progress.inventory.erase(merged)
	return ERR_CANT_CREATE

func socket_gem(save: Save, id: String, slot: int, gem: String) -> Error:
	var progress := save.progress
	var gear := progress.gear
	if progress.inventory.get(gem, 0) <= 0 or not gear.can_socket(id, slot, gem): return ERR_UNAVAILABLE
	var current: Dictionary = gear.sockets.get(id, {})
	var updated := current.duplicate()
	updated[slot] = gem
	gear.sockets[id] = updated
	if _commit(save, gem, -1, 0): return OK
	if current.is_empty(): gear.sockets.erase(id)
	else: gear.sockets[id] = current
	return ERR_CANT_CREATE

# Always works. The socket stays with the piece and its price is never returned.
# FAILED means a paid miss. A rejected request or a write error never costs Yen.
func drill_socket(save: Save, id: String, roll: int = rng.randi_range(1, 100)) -> Error:
	var progress := save.progress
	var gear := progress.gear
	if not gear.can_drill(id) or roll < 1 or roll > 100: return ERR_UNAVAILABLE
	var price := gear.drill_price(id)
	if progress.yen < price: return ERR_CANT_ACQUIRE_RESOURCE
	var success := roll <= gear.drill_chance(id)
	var before: int = gear.drilled.get(id, 0)
	if success: gear.drilled[id] = before + 1
	progress.yen -= price
	if save.checkpoint() == OK: return OK if success else FAILED
	progress.yen += price
	if success:
		if before > 0: gear.drilled[id] = before
		else: gear.drilled.erase(id)
	return ERR_CANT_CREATE

func remove_gem(save: Save, id: String, slot: int) -> Error:
	var progress := save.progress
	var gear := progress.gear
	var current: Dictionary = gear.sockets.get(id, {})
	if not gear.can_use(id) or not current.has(slot): return ERR_UNAVAILABLE
	var gem: String = current[slot]
	var price := Gear.GEMS.cost(gem)
	if progress.yen < price: return ERR_UNAVAILABLE
	if not progress.can_add_stack(gem): return ERR_OUT_OF_MEMORY
	var updated := current.duplicate()
	updated.erase(slot)
	if updated.is_empty(): gear.sockets.erase(id)
	else: gear.sockets[id] = updated
	if _commit(save, gem, 1, -price): return OK
	gear.sockets[id] = current
	return ERR_CANT_CREATE

# Yen for one unit, or 0 for anything the shop does not sell.
static func shop_price(id: String) -> int:
	return ShopSets.pieces[id].price if ShopSets.pieces.has(id) else CATALOG.get(id, {}).get("buy", 0)

# Bag upgrades and gear are sold one at a time.
static func purchase_limit(id: String) -> int:
	return MAX_QUANTITY if id in POTIONS or id == REVIVE else 1

static func gear_blocker(id: String, profession: StringName, level: int) -> String:
	var row: Dictionary = ShopSets.pieces[id]
	if profession not in row.classes: return "Trang bị không đúng lớp."
	if level < row.band: return "Cần đạt cấp %d để mua." % row.band
	return ""

func purchase(save: Save, id: String, quantity := 1) -> String:
	var is_gear := ShopSets.pieces.has(id)
	if is_gear:
		var reason := gear_blocker(id, save.progress.gear.class_id, save.progress.level)
		if not reason.is_empty(): return reason
	if not is_gear and not CATALOG.has(id): return "Vật phẩm không có trong cửa hàng."
	if shop_price(id) <= 0: return "Không thể giao dịch vật phẩm này."
	var limit := purchase_limit(id)
	if quantity < 1 or quantity > limit:
		return "Món này chỉ mua từng cái." if limit == 1 else "Mỗi lượt mua từ 1 đến %d món." % limit
	var progress := save.progress
	var price := shop_price(id) * quantity
	if progress.yen < price: return "Còn thiếu %d Yên." % (price - progress.yen)
	if id == BAG: return _expand_bag(save, price)
	# Gear never stacks, so each piece needs a free slot.
	if not progress.can_add_stack(id): return "Túi đã đầy. Hãy bán bớt đồ hoặc mua Túi mở rộng."
	var saved := _buy_gear(save, id, price) if is_gear else _commit(save, id, quantity, -price)
	if not saved: return SAVE_ERROR
	var title: String = Gear.item(id).name if is_gear else CATALOG[id].name
	return "Đã mua %s  ·  −%d Yên" % [title if quantity == 1 else "%d %s" % [quantity, title], price]

func _expand_bag(save: Save, price: int) -> String:
	var progress := save.progress
	if progress.bag_upgrades >= progress.MAX_UPGRADES: return "Túi đã đạt sức chứa tối đa."
	progress.yen -= price
	progress.bag_upgrades += 1
	if save.checkpoint() != OK:
		progress.bag_upgrades -= 1
		progress.yen += price
		return SAVE_ERROR
	return "Đã mở thêm %d ô  ·  Sức chứa mới %d ô" % [progress.EXTRA_SLOTS, progress.bag_capacity]

func _buy_gear(save: Save, id: String, price: int) -> bool:
	var gear := save.progress.gear
	var row: Dictionary = ShopSets.pieces[id]
	var piece := gear.grant(id, row.band, row.lines)
	if piece.is_empty(): return false
	save.progress.yen -= price
	if save.checkpoint() == OK: return true
	save.progress.yen += price
	gear.owned.erase(piece)
	gear.affixes.erase(piece)
	gear.bands.erase(piece)
	return false

func trade(save: Save, id: String, buying: bool) -> String:
	if buying: return purchase(save, id)
	if not CATALOG.has(id):
		return "Vật phẩm không có trong cửa hàng."
	var item: Dictionary = CATALOG[id]
	if item.sell <= 0:
		return "Không thể giao dịch vật phẩm này."
	if not save.progress.inventory.has(id):
		return "Bạn chưa có vật phẩm này."
	if not _commit(save, id, -1, item.sell):
		return SAVE_ERROR
	return "Đã bán %s  ·  +%d Yên" % [item.name, item.sell]

func exchange(save: Save, id: String) -> String:
	if not Tools.CATALOG.has(id): return "Không có vật phẩm này."
	var item: Dictionary = Tools.CATALOG[id]
	var stock := save.progress.inventory
	var shards: int = stock.get(SHARD, 0)
	if shards < item.cost:
		return "Còn thiếu %d Mảnh nguyền." % (item.cost - shards)
	# Spending the last shard frees its slot in the same transaction.
	if not save.progress.can_add_stack(id) and (shards != item.cost or save.progress.used_slots > save.progress.bag_capacity):
		return "Túi đã đầy."
	stock[id] = stock.get(id, 0) + 1
	if not _commit(save, SHARD, -item.cost, 0):
		stock[id] -= 1
		if stock[id] == 0: stock.erase(id)
		return SAVE_ERROR
	return "Đã nhận %s. Mở Túi đồ để dùng." % item.name

func activate(save: Save, id: String) -> String:
	var tools := save.progress.tools
	if not Tools.CATALOG.has(id) or not save.progress.inventory.has(id):
		return "Chưa có ấn này."
	if tools.remaining() > 0:
		return "Hãy chờ ấn đang dùng hết hiệu lực."
	var previous := tools.active
	var until := tools.expires
	tools.active = id
	tools.expires = int(Time.get_unix_time_from_system()) + Tools.DURATION
	if not _commit(save, id, -1, 0):
		tools.active = previous
		tools.expires = until
		return SAVE_ERROR
	return "Đã kích hoạt %s." % Tools.CATALOG[id].name

func spend_revival_charm(save: Save) -> bool:
	return save.progress.inventory.get(REVIVE, 0) > 0 and _commit(save, REVIVE, -1, 0)

func consume(save: Save, id: String, missing: float) -> float:
	if id not in POTIONS or cooldown > 0 or missing <= 0 or not save.progress.inventory.has(id):
		return 0.0
	if not _commit(save, id, -1, 0):
		return -1.0
	cooldown = POTION_DELAY
	return minf(missing, potion_amount(save.progress, id))

# HP and CE grow with the level, so a potion restores a share of them once that beats the flat amount.
static func potion_amount(progress: Save.Progress, id: String) -> int:
	var full := progress.max_life if id == HP else progress.max_energy
	@warning_ignore("integer_division")
	return maxi(CATALOG[id].restore, full * POTION_SHARE / 100)

# Persist the wallet and stack together. A failed write must not spend either.
func _commit(save: Save, id: String, quantity: int, yen: int) -> bool:
	var progress := save.progress
	var previous: int = progress.inventory.get(id, 0)
	if previous + quantity == 0:
		progress.inventory.erase(id)
	else:
		progress.inventory[id] = previous + quantity
	progress.yen += yen
	if save.checkpoint() == OK:
		return true
	progress.yen -= yen
	if previous == 0:
		progress.inventory.erase(id)
	else:
		progress.inventory[id] = previous
	return false
