extends RefCounted

# Solo dungeons by level band. Entering is a jump, and so is the way back to the board.
const Dungeon := preload("res://world/dungeons/dungeon.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Domain := preload("res://world/progression/player_domain.gd")
const BANDS: Array[Vector2i] = [Vector2i(20, 29), Vector2i(30, 39), Vector2i(40, 49), Vector2i(50, 59), Vector2i(60, 69), Vector2i(70, 80)]
const PATHS := ["res://world/zones/sewer/dungeon.tres", "res://world/zones/kyoto_depths/dungeon.tres", "res://world/zones/yasohachi/dungeon.tres",
	"res://world/zones/star_tomb/dungeon.tres", "res://world/zones/shibuya_platform/dungeon.tres", "res://world/zones/crater/dungeon.tres"]
# The tournament has one bracket for each of the last bands. They follow the dungeons in the list.
const BRACKETS := ["res://world/dungeons/tournament_40.tres", "res://world/dungeons/tournament_50.tres",
	"res://world/dungeons/tournament_60.tres", "res://world/dungeons/tournament_70.tres"]
# Time to pick up the loot, and to read the result of a lost run.
const LOOT_SECONDS := 30.0
const LOST_SECONDS := 6.0

var list: Array[Dungeon] = []
var active := false
var tournament: bool:
	get: return active and band >= BANDS.size()
var band := -1
# Counts from one, for display.
var wave := 0
var waves := 0
# Until the run fails, then until the way back.
var seconds_left := 0.0
var won := false
var over := false
var origin := 0
var _return_to := Vector2.ZERO
var _unpaid := false
var _retry := 0.0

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
	return list[band] if active else null

func title(index: int) -> String:
	return list[index].title

func boss(index: int) -> String:
	return list[index].boss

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
	origin = g.map_index
	_return_to = g.hero.position
	band = index
	active = true
	won = false
	over = false
	_unpaid = false
	wave = 1
	waves = list[index].fight.last_wave + 1
	seconds_left = list[index].seconds
	g.jump_to(list[index].area)
	g.encounters.call_wave(0)

func leave(g: CampusGame) -> void:
	if not active: return
	if _unpaid: _pay(g)
	active = false
	band = -1
	g.jump_to(origin, _return_to)

# Once per step, before the enemies move.
func tick(g: CampusGame, dt: float) -> void:
	if not active: return
	seconds_left = maxf(0.0, seconds_left - dt)
	if over:
		if _unpaid:
			_retry -= dt
			if _retry <= 0.0: _pay(g)
		if seconds_left == 0.0: leave(g)
	elif g.encounters.wave_left(wave - 1) == 0:
		if wave < waves:
			g.encounters.call_wave(wave)
			wave += 1
			g.settle_targets()
			g.hud.shop.notify_player("%s %d / %d" % ["Trận" if tournament else "Đợt", wave, waves])
		else:
			_win(g)
	elif seconds_left == 0.0:
		fail(g)
		g.hud.shop.notify_player("Hết giờ. Lần sau nhanh tay hơn nhé.")

# Out of time or defeated. Nothing else is lost.
func fail(g: CampusGame) -> void:
	if not active or over: return
	over = true
	seconds_left = LOST_SECONDS
	g.stop_auto(true)
	if g.megumi: g.megumi.end_domain()
	g.encounters.dismiss()

func _win(g: CampusGame) -> void:
	won = true
	over = true
	seconds_left = LOOT_SECONDS
	if g.megumi: g.megumi.end_domain()
	_unpaid = true
	_pay(g)

func _pay(g: CampusGame) -> void:
	var run := list[band]
	var items: Dictionary[String, int] = {}
	if run.stones > 0: items[Economy.STONE] = run.stones
	if run.shards > 0: items[Economy.SHARD] = run.shards
	_retry = 1.0
	var domain := g.progress.domain
	var fragments := domain.payout(g.progress, Domain.TOURNAMENT_SHARDS if tournament else Domain.DUNGEON_SHARDS)
	if g.progress.finish_dungeon(run.exp, run.yen, items, g.save.checkpoint, fragments) != OK:
		g.hud.shop.notify_player("Chưa lưu được phần thưởng. Đang thử lại.")
		return
	_unpaid = false
	g.life += g.progress.max_life - g.max_life
	g.max_life = g.progress.max_life
	var result := ("Vô địch giải đấu  ·  " if tournament else "Vượt phó bản  ·  ") + run.reward()
	if fragments > 0: result += "  ·  %d Mảnh Lãnh địa (%d/%d)" % [fragments, domain.shards, Domain.PRICE]
	g.hud.shop.notify_player(result)
