extends RefCounted

# How a character earns the domain of its class. Dungeon and tournament wins pay the same shards.
const Classes := preload("res://characters/character_classes.gd")
const Progress := preload("res://world/progression/hunt_progress.gd")
const MIN_LEVEL := 40
const CHAPTER := "s09"
const PRICE := 40
const DUNGEON_SHARDS := 8
const TOURNAMENT_SHARDS := 8
# Classes without an entry still collect shards for later.
const TITLES := {Classes.MEGUMI: "Ám Ế Đình Viên"}

var shards := 0
var unlocked := false
# The day of the last tournament entry.
var tournament_day := ""

static func today() -> String:
	return Time.get_date_string_from_system()

func title(progress: Progress) -> String:
	return TITLES.get(progress.profile.class_id, "")

func eligible(progress: Progress) -> bool:
	return progress.level >= MIN_LEVEL and progress.story.finished(CHAPTER)

# What a win pays now. Nothing goes past the price or comes after the exchange.
func payout(progress: Progress, amount: int) -> int:
	return mini(amount, PRICE - shards) if eligible(progress) and not unlocked else 0

# Empty when the exchange can go ahead.
func exchange_blocked(progress: Progress) -> String:
	if unlocked: return "Đã học"
	if title(progress).is_empty(): return "Lớp này chưa có Lãnh địa"
	if progress.level < MIN_LEVEL: return "Cần cấp %d" % MIN_LEVEL
	if not progress.story.finished(CHAPTER): return "Cần hoàn thành " + CHAPTER.to_upper()
	if shards < PRICE: return "Cần %d mảnh" % PRICE
	return ""

func exchange(progress: Progress, checkpoint: Callable) -> Error:
	if not exchange_blocked(progress).is_empty(): return ERR_UNAVAILABLE
	shards -= PRICE
	unlocked = true
	var result: Error = checkpoint.call()
	if result != OK:
		shards += PRICE
		unlocked = false
	return result

# One entry a day. Turning the clock back does not give it back.
func tournament_open() -> bool:
	return today() > tournament_day

func enter_tournament(checkpoint: Callable) -> Error:
	if not tournament_open(): return ERR_UNAVAILABLE
	var previous := tournament_day
	tournament_day = today()
	var result: Error = checkpoint.call()
	if result != OK: tournament_day = previous
	return result

func snapshot() -> Dictionary:
	return {"shards": shards, "unlocked": unlocked, "tournament_day": tournament_day}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("shards") is int or not data.get("unlocked") is bool: return false
	if data.shards < 0: return false
	var day = data.get("tournament_day")
	if not day is String or (not day.is_empty() and (day.length() != 10 or Time.get_unix_time_from_datetime_string(day) <= 0)): return false
	unlocked = data.unlocked
	# A lower price later must not reject the save.
	shards = 0 if unlocked else mini(data.shards, PRICE)
	tournament_day = day
	return true
