extends RefCounted

# What boss points buy at the board. One point stands for about 30 Yen of the reward for a win.
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Progress := preload("res://world/progression/hunt_progress.gd")
const GEM_PRICE := 15
# Points for one unit, in the order of the list. Gems for fights between players are left out.
const PRICES: Dictionary[String, int] = {
	Economy.HP: 1,
	Economy.CE: 1,
	Economy.SHARD: 1,
	Economy.STONE: 2,
	Economy.REVIVE: 3,
	"gem/mob_damage/2": GEM_PRICE,
	"gem/boss_damage/2": GEM_PRICE,
	"gem/physical_attack/2": GEM_PRICE,
	"gem/curse_attack/2": GEM_PRICE,
	"gem/crit_damage/2": GEM_PRICE,
	"gem/hp/2": GEM_PRICE,
	"gem/guard/2": GEM_PRICE,
	"gem/cooldown/2": GEM_PRICE,
}

# Empty when the exchange can go ahead.
static func blocked(progress: Progress, id: String, quantity := 1) -> String:
	if not PRICES.has(id): return "Không đổi được món này"
	if quantity < 1 or quantity > Economy.MAX_QUANTITY: return "Mỗi lần đổi từ 1 đến %d món" % Economy.MAX_QUANTITY
	var missing := PRICES[id] * quantity - progress.dungeon_log.points
	if missing > 0: return "Còn thiếu %d điểm" % missing
	if not progress.can_add_stack(id): return "Túi đã đầy"
	return ""

# Points and items change together. A failed save gives both back.
static func redeem(progress: Progress, id: String, quantity: int, checkpoint: Callable) -> Error:
	if not blocked(progress, id, quantity).is_empty(): return ERR_UNAVAILABLE
	var stock := progress.inventory
	var before: int = stock.get(id, 0)
	var price := PRICES[id] * quantity
	stock[id] = before + quantity
	progress.dungeon_log.points -= price
	var result: Error = checkpoint.call()
	if result == OK: return OK
	progress.dungeon_log.points += price
	if before > 0: stock[id] = before
	else: stock.erase(id)
	return result
