extends RefCounted

# The board of the instructors. The hunting contest is played on a private map that the dungeons open and close.
const Activity := preload("res://world/activities/activity.gd")
const Clock := preload("res://world/activities/activity_clock.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Dungeon := preload("res://world/dungeons/dungeon.gd")
const RULES := preload("res://world/activities/hunt_rules.tres")
const PATHS := ["res://world/activities/monster_hunt.tres", "res://world/activities/guild_war.tres", "res://world/activities/duel.tres"]
const HUNT := 0
const NO_NETWORK := "Cần chơi mạng  ·  Chưa mở"
const RETRY_SECONDS := 1.0

var list: Array[Activity] = []
# Kills in a row in this run, and the time left to add one.
var streak := 0
var streak_left := 0.0
# The last run in words, for the screen after it.
var result := ""
var _runs: Dictionary[int, Dungeon] = {}
# Fallen enemies that already counted. They count again after they come back.
var _down: Dictionary[int, bool] = {}
var _retry := 0.0

func _init() -> void:
	for path: String in PATHS: list.append(load(path))

func valid(g: CampusGame) -> bool:
	if list.size() != g.EVENTS.size() or not RULES.valid(g.zones): return false
	for i in list.size():
		if not list[i] or not list[i].valid() or list[i].title != g.EVENTS[i]: return false
	return true

# What the board shows.

func is_open(index: int) -> bool:
	return not list[index].needs_network and list[index].is_open(Clock.minute())

func band(g: CampusGame) -> int:
	return RULES.band_for_level(g.level)

func runs_left(g: CampusGame) -> int:
	return g.progress.activity_log.runs_left(RULES)

func extra_left(g: CampusGame) -> int:
	return g.progress.activity_log.extra_left(RULES)

# The goals of a band, lowest first. A paid one pays again tomorrow.
func goals(g: CampusGame, index: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var paid := g.progress.activity_log.paid_today()
	for i in RULES.bands[index].goals.size():
		rows.append({"score": RULES.bands[index].goals[i], "reward": RULES.bands[index].reward(i), "paid": i < paid})
	return rows

# Only this character for now. A server can send rows of the same shape for every activity.
func leaderboard(g: CampusGame, index: int, band_index: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if index != HUNT: return rows
	for record: Dictionary in g.progress.activity_log.records.get(band_index, []):
		var row := record.duplicate()
		row.place = rows.size() + 1
		row.name = g.player_name
		rows.append(row)
	return rows

func status(g: CampusGame, index: int) -> String:
	if list[index].needs_network: return "Chưa mở"
	if runs_left(g) <= 0: return "Hết lượt hôm nay"
	if is_open(index): return "Đang mở  ·  Còn %d lượt" % runs_left(g)
	if extra_left(g) > 0: return "Ngoài giờ  ·  Còn %d lượt bù" % extra_left(g)
	return _next_start(index)

# Empty when the player can enter.
func blocked(g: CampusGame, index: int) -> String:
	if index < 0 or index >= list.size() or list[index].needs_network: return NO_NETWORK
	if g.dungeons.active: return "Đang ở trong phó bản"
	if band(g) < 0: return "Chưa có bảng cho cấp %d" % g.level
	var haven := RULES.bands[band(g)].haven
	if not g.progress.forest_complete: return "Cần hoàn thành Rừng trúc"
	if g.zone_locked(g.INSTRUCTOR_AREA): return "Cần mở " + g.zones[g.INSTRUCTOR_AREA].title
	if haven > 0 and g.zone_locked(haven): return "Cần mở " + g.zones[haven].title
	if not g.progress.activity_log.current.is_empty(): return "Đang chốt lượt trước"
	if runs_left(g) <= 0: return "Hết lượt hôm nay"
	if not is_open(index) and extra_left(g) <= 0: return _next_start(index)
	return ""

func _next_start(index: int) -> String:
	var start := list[index].next_start(Clock.minute())
	return "Mở lại lúc %s%s" % [Clock.label(start), " ngày mai" if start >= Clock.DAY else ""]

# The run is spent here and comes back if it ends without a kill.
func enter(g: CampusGame, index: int) -> bool:
	if not blocked(g, index).is_empty() or not g.in_npc_range(g.INSTRUCTORS[index]): return false
	var record := g.progress.activity_log
	var previous := record.snapshot()
	record.begin(band(g), not is_open(index))
	if g.save.checkpoint() != OK:
		record.restore(previous)
		g.hud.shop.notify_player("Chưa lưu được. Hãy thử lại.")
		return false
	_down.clear()
	streak = 0
	streak_left = 0.0
	result = ""
	g.dungeons.begin_hunt(g, _run(g, record.current.band))
	return true

func _run(g: CampusGame, index: int) -> Dungeon:
	if not _runs.has(index): _runs[index] = RULES.build(index, list[HUNT].title, g.zones[RULES.bands[index].area].encounter)
	return _runs[index]

# Once per step while the run is on.
func tick(g: CampusGame, dt: float) -> void:
	streak_left = maxf(0.0, streak_left - dt)
	if streak_left == 0.0: streak = 0
	count_kills(g)
	var waits := g.encounters.elite_wait
	var fight := g.encounters.active.id
	waits[fight] = minf(waits[fight], RULES.elite_seconds)

func count_kills(g: CampusGame) -> void:
	for i in g.targets.size():
		if g.targets[i].hp > 0: _down.erase(i)
		elif not _down.has(i):
			_down[i] = true
			_count_kill(g, i)

func _count_kill(g: CampusGame, index: int) -> void:
	var record := g.progress.activity_log
	var goals_of := RULES.bands[record.current.band]
	var before := goals_of.reached(record.current.score)
	streak += 1
	streak_left = RULES.streak_seconds
	record.add_kill(RULES.score(g.encounters.active.spawns[index].kind, g.targets[index].elite, streak), streak)
	var after := goals_of.reached(record.current.score)
	if after > before: g.hud.shop.notify_player("Đạt mốc %d  ·  %d điểm" % [after, goals_of.goals[after - 1]])
	# The blow was saved before this kill counted.
	if g.exp_save_in <= 0.0: g.exp_save_in = 1.0

# Pays a run that is over. After a failed save, or when the game was closed during the run, it is paid later.
func settle(g: CampusGame, dt := 0.0) -> void:
	var record := g.progress.activity_log
	if record.current.is_empty(): return
	_retry -= dt
	if _retry > 0.0: return
	_retry = RETRY_SECONDS
	var previous := record.snapshot()
	var run := record.current
	var goals_of := RULES.bands[mini(run.band, RULES.bands.size() - 1)]
	var from := record.goals_paid
	var to := maxi(from, goals_of.reached(run.score))
	var place := record.finish()
	record.goals_paid = to
	var pay := [goals_of.yen, goals_of.stones, goals_of.shards, goals_of.points].map(func(amounts: PackedInt32Array) -> int:
		return Array(amounts.slice(from, to)).reduce(func(sum: int, amount: int) -> int: return sum + amount, 0))
	var items: Dictionary[String, int] = {}
	if pay[1] > 0: items[Economy.STONE] = pay[1]
	if pay[2] > 0: items[Economy.SHARD] = pay[2]
	g.progress.dungeon_log.points += pay[3]
	if g.progress.finish_dungeon(0, pay[0], items, g.save.checkpoint) != OK:
		g.progress.dungeon_log.points -= pay[3]
		record.restore(previous)
		g.hud.shop.notify_player("Chưa lưu được kết quả thi. Đang thử lại.")
		return
	_retry = 0.0
	result = "%d điểm  ·  Hạ %d" % [run.score, run.kills]
	if run.kills == 0: result = "Chưa hạ quái, được trả lại lượt"
	elif place == 1: result += "  ·  Kỷ lục mới"
	var note := list[HUNT].title + "  ·  " + result
	if to > from: note += "  ·  " + goals_of.describe(pay[0], pay[1], pay[2], pay[3])
	g.hud.shop.notify_player(note)

# The run in words, for the screen during it.

func headline(g: CampusGame) -> String:
	var secs := ceili(g.dungeons.seconds_left)
	if g.dungeons.over: return "Kết thúc   ·   Trở về sau %d giây" % secs
	@warning_ignore("integer_division")
	return "%d điểm   ·   %02d:%02d" % [g.progress.activity_log.current.score, secs / 60, secs % 60]

func detail(g: CampusGame) -> String:
	var run := g.progress.activity_log.current
	if g.dungeons.over: return result if run.is_empty() else "%d điểm  ·  Đang lưu kết quả" % run.score
	var goals_of := RULES.bands[run.band]
	var next := goals_of.reached(run.score)
	var text := "Đã đạt mọi mốc" if next == goals_of.goals.size() else "Mốc %d  ·  %d điểm" % [next + 1, goals_of.goals[next]]
	return text if streak < 2 else text + "  ·  Chuỗi %d  +%d%%" % [streak, RULES.bonus(streak)]
