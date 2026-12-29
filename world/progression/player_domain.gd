extends RefCounted

# How a character earns the domain of its class. Dungeon and tournament wins pay the same shards.
const Classes := preload("res://characters/character_classes.gd")
const Progress := preload("res://world/progression/hunt_progress.gd")
const MIN_LEVEL := 40
const CHAPTER := "s09"
const PRICE := 40
const DUNGEON_SHARDS := 8
const TOURNAMENT_SHARDS := 8
# The story never names the domain of Yuji and shows none for Nobara and Panda.
const TITLES: Dictionary[StringName, String] = {
	Classes.YUJI: "Sân Ga Ký Ức",
	Classes.MEGUMI: "Ám Ế Đình Viên",
	Classes.NOBARA: "Vạn Đinh Cộng Hưởng",
	Classes.PANDA: "Tam Hồn Đồng Tâm",
}
const NOTES: Dictionary[StringName, String] = {
	Classes.YUJI: "Mỗi nhịp đánh thẳng vào linh hồn ba địch gần Yuji nhất, mạnh hơn khi áp sát. Nhịp cuối là Hắc Thiểm. Truyện chưa đặt tên cho Lãnh địa này, tên và hiệu quả là của game.",
	Classes.MEGUMI: "Bóng tối dâng lên quanh chỗ kết ấn. Mỗi nhịp gây sát thương lên mọi địch trong vùng.",
	Classes.NOBARA: "Mỗi nhịp ghim một đinh vào mọi địch trong vùng rồi cộng hưởng, càng nhiều đinh càng đau. Đinh còn lại dùng được cho Trâm và Cộng Hưởng. Đây là thiết kế riêng của game.",
	Classes.PANDA: "Ba lõi thay phiên theo nhịp. Gấu trúc dựng khiên, Khỉ đột giáng đòn nặng, Tam Giác Long kéo địch vào giữa và làm choáng. Mọi nhịp đều làm chậm. Đây là thiết kế riêng của game.",
}

var shards := 0
var unlocked := false
# The day of the last tournament entry.
var tournament_day := ""

static func today() -> String:
	return Time.get_date_string_from_system()

func title(progress: Progress) -> String:
	return TITLES[progress.profile.class_id]

func note(progress: Progress) -> String:
	return NOTES[progress.profile.class_id]

func eligible(progress: Progress) -> bool:
	return progress.level >= MIN_LEVEL and progress.story.finished(CHAPTER)

# What a win pays now. Nothing goes past the price or comes after the exchange.
func payout(progress: Progress, amount: int) -> int:
	return mini(amount, PRICE - shards) if eligible(progress) and not unlocked else 0

# Empty when the exchange can go ahead.
func exchange_blocked(progress: Progress) -> String:
	if unlocked: return "Đã học"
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
