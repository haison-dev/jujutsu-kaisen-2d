extends RefCounted

const Save := preload("res://world/hunt_save.gd")
const Tools := preload("res://world/curse_tools.gd")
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
const POTION_DELAY := 3.0
const SAVE_ERROR := "Chưa thể lưu. Giao dịch đã hủy."

var cooldown := 0.0

# Independent percentages. Rolls never edit the wallet or reserve bag space.
const YEN := "yen"
const RATES := {
	"wound": {YEN: 35, SHARD: 15, STONE: 5, "gear": 5},
	"normal": {YEN: 80, SHARD: 60, STONE: 30, "gear": 20},
	"boss": {YEN: 100, SHARD: 100, STONE: 100, "gear": 75},
}
var rng := RandomNumberGenerator.new()

func roll_loot(gear, reserved: Array[String], boss: bool, lethal: bool) -> Dictionary:
	var rates: Dictionary = RATES[("boss" if boss else "normal") if lethal else "wound"]
	var items := {}
	for id in rates:
		if rng.randi_range(1, 100) > rates[id]:
			continue
		match id:
			YEN: items[id] = (50 if boss else 10) if lethal else 5
			SHARD: items[id] = 4 if boss and lethal else 1
			STONE: items[id] = 3 if boss and lethal else 1
			"gear":
				var piece: String = gear.next_drop(boss, reserved)
				if not piece.is_empty():
					items[piece] = 1
	return items

# The UI and the transaction read the same row, indexed by the current level.
func enhance(save: Save, id: String, roll: int) -> String:
	var progress := save.progress
	var gear := progress.gear
	var rules := gear.RULES
	if not gear.can_use(id) or not rules.valid() or roll < 1 or roll > 100:
		return "Không thể cường hóa."
	var level: int = gear.levels.get(id, 0)
	if level >= rules.MAX_LEVEL:
		return "Đã đạt cấp tối đa."
	if progress.yen < rules.yen[level] or progress.inventory.get(STONE, 0) < rules.stones[level]:
		return "Chưa đủ Yên hoặc đá."
	var success: bool = roll <= rules.chance[level]
	var had_level := gear.levels.has(id)
	if success:
		gear.levels[id] = level + 1
	if not _commit(save, STONE, -rules.stones[level], -rules.yen[level]):
		if had_level:
			gear.levels[id] = level
		else:
			gear.levels.erase(id)
		return SAVE_ERROR
	return "Thành công  ·  +%d" % (level + 1) if success else "Thất bại  ·  Giữ cấp +%d" % level

func trade(save: Save, id: String, buying: bool) -> String:
	if not CATALOG.has(id):
		return "Vật phẩm không có trong cửa hàng."
	var item: Dictionary = CATALOG[id]
	var price: int = item.buy if buying else item.sell
	if price <= 0:
		return "Không thể giao dịch vật phẩm này."
	if buying and save.progress.yen < price:
		return "Còn thiếu %d Yên." % (price - save.progress.yen)
	if id == BAG:
		var progress := save.progress
		if progress.bag_upgrades >= progress.MAX_UPGRADES:
			return "Túi đã đạt sức chứa tối đa."
		progress.yen -= price
		progress.bag_upgrades += 1
		if save.checkpoint() != OK:
			progress.bag_upgrades -= 1
			progress.yen += price
			return SAVE_ERROR
		return "Đã mở thêm %d ô  ·  Sức chứa mới %d ô" % [progress.EXTRA_SLOTS, progress.bag_capacity]
	if buying and not save.progress.can_add_stack(id):
		return "Túi đã đầy. Hãy bán bớt đồ hoặc mua Túi mở rộng."
	if not buying and not save.progress.inventory.has(id):
		return "Bạn chưa có vật phẩm này."
	if not _commit(save, id, 1 if buying else -1, -price if buying else price):
		return SAVE_ERROR
	return "Đã mua %s  ·  −%d Yên" % [item.name, price] if buying else "Đã bán %s  ·  +%d Yên" % [item.name, price]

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
	return minf(missing, CATALOG[id].restore)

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
