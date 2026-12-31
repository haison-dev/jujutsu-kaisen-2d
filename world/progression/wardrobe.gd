extends RefCounted

# Mounts, outfits and titles of one character. None of them changes a combat stat.
# Mounts and outfits are bought once. Titles follow from what the character has done, so there is nothing to claim.
const Collection := preload("res://world/ui/inventory/campus_collection.gd")
const Progress := preload("res://world/progression/hunt_progress.gd")
const OUTFIT := "collection_outfit"
const MOUNT := "collection_mount"
const TITLE := "collection_title"
const SLOTS := [OUTFIT, MOUNT, TITLE]
# Seconds without a fight before the hero gets back on the mount.
const REMOUNT_DELAY := 3.0

# level, chapter: both must be met. yen, points: price, points are the boss points of the dungeons.
# speed: share added to the base walking speed outside a fight.
const MOUNTS := {
	"mount_bicycle": {"name": "Xe đạp Cao chuyên", "level": 10, "chapter": "", "yen": 3000, "points": 0, "speed": 0.15},
	"mount_hound": {"name": "Ngọc Khuyển đen", "level": 20, "chapter": "eishu", "yen": 7000, "points": 0, "speed": 0.2},
	"mount_broom": {"name": "Chổi bay giao lưu hội", "level": 30, "chapter": "s07", "yen": 12000, "points": 0, "speed": 0.25},
	"mount_ray": {"name": "Chú linh cá đuối", "level": 55, "chapter": "s11", "yen": 0, "points": 120, "speed": 0.35},
	"mount_motorbike": {"name": "Mô tô đêm Shibuya", "level": 65, "chapter": "s14", "yen": 45000, "points": 0, "speed": 0.42},
	"mount_dragon": {"name": "Hồng Long", "level": 80, "chapter": "s19", "yen": 0, "points": 400, "speed": 0.5},
}
const OUTFITS := {
	"outfit_training": {"name": "Đồ tập Cao chuyên", "level": 5, "chapter": "", "yen": 1500, "points": 0},
	"outfit_goodwill": {"name": "Đồ thi đấu giao lưu", "level": 30, "chapter": "s07", "yen": 9000, "points": 0},
	"outfit_casual": {"name": "Đồ dạo phố", "level": 40, "chapter": "s09", "yen": 15000, "points": 0},
	"outfit_summer": {"name": "Đồ hè Okinawa", "level": 50, "chapter": "s10", "yen": 0, "points": 80},
	"outfit_shibuya": {"name": "Áo khoác đêm Shibuya", "level": 62, "chapter": "s13", "yen": 40000, "points": 0},
	"outfit_formal": {"name": "Lễ phục chú thuật sư", "level": 80, "chapter": "s19", "yen": 0, "points": 300},
}
# goal explains how to earn the title. The other fields are the conditions, and all of them must hold.
const TITLES := {
	"title_student": {"name": "Tân sinh Cao chuyên", "goal": "Xong bài tập ở sân trường", "trained": true},
	"title_rescuer": {"name": "Người cứu hộ Roppongi", "goal": "Hoàn thành Roppongi", "chapter": "roppongi"},
	"title_survivor": {"name": "Kẻ sống sót ở Eishu", "goal": "Hoàn thành Eishu", "chapter": "eishu"},
	"title_grade_two": {"name": "Chú thuật sư cấp hai", "goal": "Đạt cấp 20", "level": 20},
	"title_best_friend": {"name": "Bạn chí cốt của Todo", "goal": "Hoàn thành S07", "chapter": "s07"},
	"title_grade_one": {"name": "Chú thuật sư cấp một", "goal": "Đạt cấp 40", "level": 40},
	"title_domain": {"name": "Chủ nhân Lãnh địa", "goal": "Học Lãnh địa", "domain": true},
	"title_hunter": {"name": "Thợ săn chú linh", "goal": "Đạt 1.000 điểm trong một lượt Thi diệt quái", "hunt_score": 1000},
	"title_star": {"name": "Người gác Mộ Tinh Cung", "goal": "Hoàn thành S11", "chapter": "s11"},
	"title_special": {"name": "Ứng viên đặc cấp", "goal": "Đạt cấp 60", "level": 60},
	"title_king": {"name": "Thách thức Vua Lời Nguyền", "goal": "Gây 10.000 sát thương lên Sukuna", "sukuna": true},
	"title_shibuya": {"name": "Người ở lại Shibuya", "goal": "Hoàn thành S19", "chapter": "s19"},
	"title_peak": {"name": "Đỉnh cao chú thuật", "goal": "Đạt cấp 80", "level": 80},
}
const CATALOG := {OUTFIT: OUTFITS, MOUNT: MOUNTS, TITLE: TITLES}

var owned: Array[String] = []
var worn: Dictionary[String, String] = {}

static func slot_of(id: String) -> String:
	for slot: String in SLOTS:
		if CATALOG[slot].has(id): return slot
	return ""

static func entry(id: String) -> Dictionary:
	var slot := slot_of(id)
	return CATALOG[slot][id] if not slot.is_empty() else {}

# The picture an item needs before players can see it.
static func art_path(id: String) -> String:
	return "res://world/ui/inventory/wardrobe/%s.png" % id

func has(progress: Progress, id: String) -> bool:
	return id in owned if slot_of(id) != TITLE else _earned(progress, TITLES[id])

func _earned(progress: Progress, rule: Dictionary) -> bool:
	if rule.has("trained") and progress.tutorial.progress != Progress.Tutorial.Progress.COMPLETE: return false
	if progress.level < rule.get("level", 1): return false
	if rule.has("chapter") and not progress.story.finished(rule.chapter): return false
	if rule.has("domain") and not progress.domain.unlocked: return false
	if rule.has("sukuna") and progress.sukuna.damage < progress.sukuna.DAMAGE_GOAL: return false
	return not rule.has("hunt_score") or best_hunt(progress) >= rule.hunt_score

func best_hunt(progress: Progress) -> int:
	var best := 0
	for list: Array in progress.activity_log.records.values():
		for row: Dictionary in list: best = maxi(best, row.score)
	return best

# Empty when the purchase can go ahead.
func buy_blocked(progress: Progress, id: String) -> String:
	var slot := slot_of(id)
	if slot.is_empty(): return "Không có món này"
	if slot == TITLE: return "" if has(progress, id) else entry(id).goal
	if id in owned: return "Đã sở hữu"
	var item := entry(id)
	if progress.level < item.level: return "Cần cấp %d" % item.level
	if not item.chapter.is_empty() and not progress.story.finished(item.chapter): return "Cần hoàn thành " + item.chapter.to_upper()
	if progress.yen < item.yen: return "Còn thiếu %d Yên" % (item.yen - progress.yen)
	if progress.dungeon_log.points < item.points: return "Còn thiếu %d điểm" % (item.points - progress.dungeon_log.points)
	return ""

func buy(progress: Progress, id: String, persist: Callable) -> Error:
	if slot_of(id) == TITLE or not buy_blocked(progress, id).is_empty(): return ERR_UNAVAILABLE
	var item := entry(id)
	progress.yen -= item.yen
	progress.dungeon_log.points -= item.points
	owned.append(id)
	var result: Error = persist.call()
	if result != OK:
		owned.erase(id)
		progress.yen += item.yen
		progress.dungeon_log.points += item.points
	return result

func wear(progress: Progress, id: String, persist: Callable) -> Error:
	var slot := slot_of(id)
	if slot.is_empty() or not has(progress, id) or worn.get(slot, "") == id: return ERR_UNAVAILABLE
	return _change(progress, slot, id, persist)

func take_off(progress: Progress, slot: String, persist: Callable) -> Error:
	if not worn.has(slot): return ERR_UNAVAILABLE
	return _change(progress, slot, "", persist)

func _change(progress: Progress, slot: String, id: String, persist: Callable) -> Error:
	var previous := worn.duplicate()
	if id.is_empty(): worn.erase(slot)
	else: worn[slot] = id
	var result: Error = persist.call()
	if result != OK: worn = previous
	show(progress.collection)
	return result

# The panels read the three slots from the collection.
func show(collection: Collection) -> void:
	for slot: String in SLOTS:
		if worn.has(slot): collection.equipped[slot] = Collection.Item.new(entry(worn[slot]).name, worn[slot])
		else: collection.equipped.erase(slot)

# Hiding a mount means walking.
func mount_speed(collection: Collection) -> float:
	return MOUNTS[worn[MOUNT]].speed if worn.has(MOUNT) and not collection.is_hidden(MOUNT) else 0.0

func snapshot() -> Dictionary:
	return {"owned": owned.duplicate(), "worn": worn.duplicate()}

# Call after level, story, domain and records are back. Items that left the catalog are dropped.
func restore(progress: Progress, data: Variant) -> bool:
	if not data is Dictionary or not data.get("owned") is Array or not data.get("worn") is Dictionary: return false
	var kept: Array[String] = []
	for id in data.owned:
		if not id is String or id in kept: return false
		if slot_of(id) in [OUTFIT, MOUNT]: kept.append(id)
	for slot in data.worn:
		if slot not in SLOTS or not data.worn[slot] is String: return false
	owned = kept
	worn = {}
	for slot: String in data.worn:
		var id: String = data.worn[slot]
		if slot_of(id) == slot and has(progress, id): worn[slot] = id
	show(progress.collection)
	return true
