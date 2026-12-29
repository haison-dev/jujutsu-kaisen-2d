extends RefCounted

# Solo dungeons by level band. Entering is a jump, and so is the way back to the board.
const Dungeon := preload("res://world/dungeons/dungeon.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Domain := preload("res://world/progression/player_domain.gd")
const Chests := preload("res://world/equipment/chests.gd")
const PointShop := preload("res://world/dungeons/point_shop.gd")
const ItemInfo := preload("res://world/ui/inventory/campus_item_tooltip.gd")
const Activities := preload("res://world/activities/activities.gd")
const BANDS: Array[Vector2i] = [Vector2i(20, 29), Vector2i(30, 39), Vector2i(40, 49), Vector2i(50, 59), Vector2i(60, 69), Vector2i(70, 80)]
const PATHS := ["res://world/zones/sewer/dungeon.tres", "res://world/zones/kyoto_depths/dungeon.tres", "res://world/zones/yasohachi/dungeon.tres",
	"res://world/zones/star_tomb/dungeon.tres", "res://world/zones/shibuya_platform/dungeon.tres", "res://world/zones/crater/dungeon.tres"]
# The tournament has one bracket for each of the last bands. They follow the dungeons in the list.
const BRACKETS := ["res://world/dungeons/tournament_40.tres", "res://world/dungeons/tournament_50.tres",
	"res://world/dungeons/tournament_60.tres", "res://world/dungeons/tournament_70.tres"]
# Time to pick up the loot, and to read the result of a lost run.
const LOOT_SECONDS := 30.0
const LOST_SECONDS := 6.0
const HUNT_RESULT_SECONDS := 10.0

var list: Array[Dungeon] = []
var active := false
var tournament: bool:
	get: return active and band >= BANDS.size()
var band := -1
# The hunting contest uses the same private map, locked gates and way back. It keeps its own score and has no band.
var activities := Activities.new()
var hunt: bool:
	get: return active and _hunt != null
var _hunt: Dungeon
# Counts from one, for display.
var wave := 0
var waves := 0
# Times the first wave has come back in this run, and its health now as a multiple of its own.
var returns := 0
var health_factor: float:
	get: return current().health_factor(returns) if active else 1.0
# Until the run fails, then until the way back.
var seconds_left := 0.0
var won := false
var over := false
var origin := 0
var _return_to := Vector2.ZERO
var _unpaid := false
var _retry := 0.0
var _return_in := 0.0

func _init() -> void:
	for path: String in PATHS + BRACKETS: list.append(load(path))

func valid() -> bool:
	if list.size() != BANDS.size() + BRACKETS.size(): return false
	for i in list.size():
		if not list[i] or not list[i].valid(): return false
		# A bracket covers exactly one band.
		var covered := i if i < BANDS.size() else band_for_level(list[i].levels.x)
		if covered < 0 or list[i].levels != BANDS[covered]: return false
	return true

func current() -> Dungeon:
	return (_hunt if hunt else list[band]) if active else null

func title(index: int) -> String:
	return list[index].title

func boss(index: int) -> String:
	return list[index].boss if index >= 0 else ""

func reward(index: int) -> String:
	return list[index].reward()

func band_for_level(level: int) -> int:
	for i in BANDS.size():
		if level >= BANDS[i].x and level <= BANDS[i].y: return i
	return -1

# Where the bracket of a level sits in the list, or -1 without one.
func bracket_for_level(level: int) -> int:
	for i in range(BANDS.size(), list.size()):
		if level >= list[i].levels.x and level <= list[i].levels.y: return i
	return -1

# Empty when the run can start.
func blocked(g: CampusGame, index: int) -> String:
	if active: return "Đang ở trong phó bản"
	if index < 0 or index >= BANDS.size(): return "Chưa mở"
	if g.level < BANDS[index].x: return "Cần cấp %d" % BANDS[index].x
	if g.level > BANDS[index].y: return "Đã vượt cấp %d" % BANDS[index].y
	if g.zone_locked(list[index].haven): return "Cần mở " + g.zones[list[index].haven].title
	if g.progress.dungeon_runs_left(index) <= 0: return "Hết lượt hôm nay"
	return ""

# The run is spent on entry, so closing the game does not give it back.
func enter(g: CampusGame, index: int) -> bool:
	if not blocked(g, index).is_empty() or not g.in_npc_range(g.Npc.COORDINATOR): return false
	if g.progress.start_dungeon(index, g.save.checkpoint) != OK:
		g.hud.shop.notify_player("Chưa lưu được. Hãy thử lại.")
		return false
	_begin(g, index)
	return true

# Empty when the exchange can go ahead.
func redeem_blocked(g: CampusGame, id: String, quantity := 1) -> String:
	if not g.in_npc_range(g.Npc.COORDINATOR): return "Hãy đến gần Ijichi"
	return PointShop.blocked(g.progress, id, quantity)

func redeem(g: CampusGame, id: String, quantity := 1) -> bool:
	if not redeem_blocked(g, id, quantity).is_empty(): return false
	if PointShop.redeem(g.progress, id, quantity, g.save.checkpoint) != OK:
		g.hud.shop.notify_player("Chưa lưu được. Hãy thử lại.")
		return false
	g.hud.shop.notify_player("Đã đổi %d %s  ·  −%d điểm" % [quantity, ItemInfo.supply_name(id), PointShop.PRICES[id] * quantity])
	return true

func tournament_reward() -> int:
	return Domain.TOURNAMENT_SHARDS

# Empty when the player can enter.
func tournament_blocked(g: CampusGame) -> String:
	var domain := g.progress.domain
	if active: return "Đang ở trong phó bản"
	if g.level < Domain.MIN_LEVEL: return "Cần cấp %d" % Domain.MIN_LEVEL
	if not domain.eligible(g.progress): return "Cần hoàn thành " + Domain.CHAPTER.to_upper()
	if bracket_for_level(g.level) < 0: return "Chưa có giải cho cấp %d" % g.level
	if not domain.tournament_open(): return "Đã thi đấu hôm nay"
	return ""

# The entry is spent here, as in a dungeon.
func enter_tournament(g: CampusGame) -> bool:
	if not tournament_blocked(g).is_empty() or not g.in_npc_range(g.Npc.COORDINATOR): return false
	if g.progress.domain.enter_tournament(g.save.checkpoint) != OK:
		g.hud.shop.notify_player("Chưa lưu được. Hãy thử lại.")
		return false
	_begin(g, bracket_for_level(g.level))
	return true

func _begin(g: CampusGame, index: int) -> void:
	band = index
	_start(g, list[index])

func begin_hunt(g: CampusGame, run: Dungeon) -> void:
	band = -1
	_hunt = run
	_start(g, run)
	g.encounters.drops_loot = false

func _start(g: CampusGame, run: Dungeon) -> void:
	origin = g.map_index
	_return_to = g.hero.position
	active = true
	won = false
	over = false
	_unpaid = false
	wave = 1
	waves = run.fight.last_wave + 1
	returns = 0
	_return_in = run.fight.respawn_seconds
	seconds_left = run.seconds
	g.jump_to(run.area)
	g.encounters.call_wave(0)

func leave(g: CampusGame) -> void:
	if not active: return
	if _unpaid: _pay(g)
	if hunt and not over:
		activities.count_kills(g)
		activities.settle(g)
	active = false
	_hunt = null
	band = -1
	g.jump_to(origin, _return_to)

# Once per step, before the enemies move.
func tick(g: CampusGame, dt: float) -> void:
	if not hunt or over: activities.settle(g, dt)
	if not active: return
	seconds_left = maxf(0.0, seconds_left - dt)
	if hunt and not over:
		activities.tick(g, dt)
		if seconds_left == 0.0:
			won = true
			fail(g)
	elif over:
		if _unpaid:
			_retry -= dt
			if _retry <= 0.0: _pay(g)
		if seconds_left == 0.0: leave(g)
	elif wave == waves and g.encounters.bosses_left() == 0:
		_win(g)
	elif seconds_left == 0.0:
		fail(g)
		g.hud.shop.notify_player("Hết giờ. Lần sau nhanh tay hơn nhé.")
	elif wave == waves:
		if current().health_growth > 0.0: _return_first_wave(g, dt)
	elif g.encounters.wave_left(wave - 1) == 0:
		g.encounters.call_wave(wave)
		wave += 1
		g.settle_targets()
		g.hud.shop.notify_player("%s %d / %d" % ["Trận" if tournament else "Ải", wave, waves])

# Clearing the first wave again only makes it tougher. The way out is through the boss.
func _return_first_wave(g: CampusGame, dt: float) -> void:
	_steer_auto(g)
	if g.encounters.wave_left(0) > 0: return
	_return_in -= dt
	if _return_in > 0.0: return
	_return_in = current().fight.respawn_seconds
	returns += 1
	g.encounters.return_wave(0, health_factor)
	g.hud.shop.notify_player("Quái ải 1 hồi sinh  ·  Máu %d%%" % roundi(health_factor * 100.0))

# Auto passes enemies that it has beaten before. It stays with them when its radius leaves out the boss.
func _steer_auto(g: CampusGame) -> void:
	var beaten := g.encounters.settled()
	var idle := g.auto_target < 0
	if not g.auto_enabled or g.acting or g.auto_combat.focus.manual or not (idle or beaten.has(g.auto_target)): return
	var next := g.auto_combat.nearest_target(g.targets, g.hero.position, beaten)
	if next < 0 or (not idle and beaten.has(next)): return
	g.destination = Vector2.INF
	g.auto_combat.select_target(next, g.targets)

# Out of time or defeated. Nothing else is lost.
func fail(g: CampusGame) -> void:
	if not active or over: return
	if hunt: activities.count_kills(g)
	over = true
	seconds_left = LOST_SECONDS
	g.stop_auto(true)
	g.skills.end_domain()
	g.encounters.dismiss()
	if not hunt: return
	seconds_left = HUNT_RESULT_SECONDS
	activities.settle(g)

func _win(g: CampusGame) -> void:
	won = true
	over = true
	seconds_left = LOOT_SECONDS
	g.skills.end_domain()
	_unpaid = true
	g.encounters.dismiss()
	_pay(g)

func _pay(g: CampusGame) -> void:
	var run := list[band]
	var items: Dictionary[String, int] = {}
	if run.stones > 0: items[Economy.STONE] = run.stones
	if run.shards > 0: items[Economy.SHARD] = run.shards
	items[Chests.id_for(run.levels.x)] = 1
	_retry = 1.0
	var domain := g.progress.domain
	var fragments := domain.payout(g.progress, Domain.TOURNAMENT_SHARDS if tournament else Domain.DUNGEON_SHARDS)
	var purse := g.progress.dungeon_log
	purse.points += run.points
	if g.progress.finish_dungeon(run.exp, run.yen, items, g.save.checkpoint, fragments) != OK:
		purse.points -= run.points
		g.hud.shop.notify_player("Chưa lưu được phần thưởng. Đang thử lại.")
		return
	_unpaid = false
	g.life += g.progress.max_life - g.max_life
	g.max_life = g.progress.max_life
	var result := ("Vô địch giải đấu  ·  " if tournament else "Vượt phó bản  ·  ") + run.reward()
	if run.points > 0: result += "  ·  %d điểm (đang có %d)" % [run.points, purse.points]
	if fragments > 0: result += "  ·  %d Mảnh Lãnh địa (%d/%d)" % [fragments, domain.shards, Domain.PRICE]
	g.hud.shop.notify_player(result)
