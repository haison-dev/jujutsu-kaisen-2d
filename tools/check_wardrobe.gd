extends SceneTree

# godot --headless --audio-driver Dummy --script res://tools/check_wardrobe.gd
const CAMPUS := preload("res://world/campus.tscn")
const Save := preload("res://world/accounts/hunt_save.gd")
const Wardrobe := preload("res://world/progression/wardrobe.gd")
const Progress := Save.Progress

var failures := 0
var saves := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, note: String) -> void:
	if condition: return
	failures += 1
	push_error("check_wardrobe: " + note)

func good() -> Error:
	saves += 1
	return OK

func bad() -> Error:
	return ERR_CANT_CREATE

func grown(level: int, chapter := "s19") -> Progress:
	var progress := Progress.new()
	progress.level = level
	progress.tutorial.progress = Progress.Tutorial.Progress.COMPLETE
	progress.story.chapter = progress.story.index_of(chapter)
	progress.story.step = progress.story.Step.COMPLETE if chapter == "s19" else progress.story.Step.OFFER
	return progress

func check_catalog() -> void:
	var seen: Array[String] = []
	for slot: String in Wardrobe.SLOTS:
		for id: String in Wardrobe.CATALOG[slot]:
			check(id not in seen and Wardrobe.slot_of(id) == slot, id + " trùng mã")
			seen.append(id)
			var item := Wardrobe.entry(id)
			check(not item.name.is_empty(), id + " thiếu tên")
			var chapter: String = item.get("chapter", "")
			check(chapter.is_empty() or Progress.new().story.index_of(chapter) >= 0, id + " trỏ tới chương không có")
			if slot != Wardrobe.TITLE: check(item.yen > 0 or item.points > 0, id + " không có giá")
	# A better mount always comes later.
	var before := {"level": 0, "speed": 0.0}
	for mount: Dictionary in Wardrobe.MOUNTS.values():
		check(mount.level > before.level and mount.speed > before.speed, mount.name + " sai thứ tự")
		before = mount

func check_buying() -> void:
	var fresh := Progress.new()
	var closet := Wardrobe.new()
	check(closet.buy_blocked(fresh, "mount_bicycle") == "Cần cấp 10", "thiếu điều kiện cấp")
	var early := grown(80, "s07")
	early.yen = 999999
	early.dungeon_log.points = 999
	check(closet.buy_blocked(early, "mount_broom") == "Cần hoàn thành S07", "bán trước khi xong chương")
	check(closet.buy(early, "mount_broom", good) == ERR_UNAVAILABLE and early.yen == 999999, "mua khi chưa đủ điều kiện")
	check(closet.buy_blocked(early, "nothing") == "Không có món này", "nhận mã lạ")
	for slot in [Wardrobe.MOUNT, Wardrobe.OUTFIT]:
		for id: String in Wardrobe.CATALOG[slot]:
			var item := Wardrobe.entry(id)
			var hero := grown(item.level)
			var own := Wardrobe.new()
			hero.yen = maxi(0, item.yen - 1)
			hero.dungeon_log.points = maxi(0, item.points - 1)
			check(own.buy_blocked(hero, id).begins_with("Còn thiếu 1"), id + " bán khi thiếu tiền")
			hero.yen = item.yen
			hero.dungeon_log.points = item.points
			check(own.buy(hero, id, bad) == ERR_CANT_CREATE and own.owned.is_empty() and hero.yen == item.yen and hero.dungeon_log.points == item.points, id + " mất tiền khi lưu lỗi")
			check(own.buy(hero, id, good) == OK and hero.yen == 0 and hero.dungeon_log.points == 0, id + " trừ sai giá")
			hero.yen = 999999
			hero.dungeon_log.points = 9999
			check(own.buy(hero, id, good) == ERR_UNAVAILABLE and own.owned == [id] and hero.yen == 999999, id + " mua được hai lần")

func check_wearing() -> void:
	var hero := grown(80)
	hero.yen = 999999
	var closet := Wardrobe.new()
	var stats := {}
	for stat: String in ["physical_attack", "curse_attack", "physical_guard", "crit", "move_speed"]: stats[stat] = hero.stat(stat)
	var life := hero.max_life
	check(closet.wear(hero, "mount_bicycle", good) == ERR_UNAVAILABLE, "cưỡi thú chưa mua")
	for id in ["mount_bicycle", "mount_broom", "outfit_goodwill"]: closet.buy(hero, id, good)
	check(closet.wear(hero, "mount_bicycle", bad) == ERR_CANT_CREATE and closet.worn.is_empty() and hero.collection.equipped.is_empty(), "lưu lỗi vẫn đổi")
	check(closet.wear(hero, "mount_bicycle", good) == OK and closet.mount_speed(hero.collection) == 0.15, "không cưỡi được")
	check(closet.wear(hero, "mount_broom", good) == OK and closet.mount_speed(hero.collection) == 0.25 and closet.worn.size() == 1, "không đổi được thú cưỡi")
	check(hero.collection.name_for(Wardrobe.MOUNT) == "Chổi bay giao lưu hội", "bảng nhân vật chưa thấy thú cưỡi")
	hero.collection.toggle_visibility(Wardrobe.MOUNT, good)
	check(closet.mount_speed(hero.collection) == 0.0, "ẩn thú cưỡi mà vẫn nhanh")
	check(closet.wear(hero, "outfit_goodwill", good) == OK and closet.wear(hero, "title_peak", good) == OK, "không mặc được")
	for stat: String in stats: check(is_equal_approx(hero.stat(stat), stats[stat]), stat + " đổi theo ngoại hình")
	check(hero.max_life == life, "máu đổi theo ngoại hình")
	check(closet.take_off(hero, Wardrobe.MOUNT, bad) == ERR_CANT_CREATE and closet.worn.has(Wardrobe.MOUNT), "tháo khi lưu lỗi")
	check(closet.take_off(hero, Wardrobe.MOUNT, good) == OK and not hero.collection.equipped.has(Wardrobe.MOUNT), "không tháo được")
	check(closet.take_off(hero, Wardrobe.MOUNT, good) == ERR_UNAVAILABLE, "tháo ô trống")

func check_titles() -> void:
	var fresh := Progress.new()
	var closet := Wardrobe.new()
	for id: String in Wardrobe.TITLES:
		check(not closet.has(fresh, id), id + " có sẵn từ đầu")
		check(closet.buy_blocked(fresh, id) == Wardrobe.TITLES[id].goal, id + " thiếu lời chỉ")
		check(closet.buy(fresh, id, good) == ERR_UNAVAILABLE, id + " mua được")
	var hero := grown(80)
	check(not closet.has(hero, "title_domain") and not closet.has(hero, "title_king") and not closet.has(hero, "title_hunter"), "danh hiệu mở sớm")
	hero.domain.unlocked = true
	hero.sukuna.damage = hero.sukuna.DAMAGE_GOAL
	hero.activity_log.records[2] = [{"score": 1000, "kills": 9, "streak": 3, "day": "2026-12-29"}]
	for id: String in Wardrobe.TITLES: check(closet.has(hero, id), id + " không mở được")

func check_restoring() -> void:
	var hero := grown(80)
	hero.yen = 999999
	var closet := Wardrobe.new()
	closet.buy(hero, "mount_bicycle", good)
	closet.wear(hero, "mount_bicycle", good)
	closet.wear(hero, "title_shibuya", good)
	var again := Wardrobe.new()
	var twin := grown(80)
	check(again.restore(twin, closet.snapshot()) and again.snapshot() == closet.snapshot(), "nạp lại khác lúc lưu")
	check(twin.collection.equipped.size() == 2, "nạp lại chưa hiện ngoại hình")
	# A title that no longer holds and items that left the catalog are only dropped.
	var young := grown(20, "s05")
	check(again.restore(young, {"owned": ["mount_bicycle", "mount_gone"], "worn": {Wardrobe.TITLE: "title_shibuya", Wardrobe.OUTFIT: "outfit_formal"}}), "từ chối save còn dùng được")
	check(again.owned == ["mount_bicycle"] and again.worn.is_empty(), "giữ món không hợp lệ")
	for broken in [null, [], {"owned": []}, {"owned": ["mount_bicycle", "mount_bicycle"], "worn": {}}, {"owned": [3], "worn": {}}, {"owned": [], "worn": {"hat": "x"}}, {"owned": [], "worn": {Wardrobe.MOUNT: 2}}]:
		check(not Wardrobe.new().restore(hero, broken), "nhận dữ liệu hỏng %s" % [broken])

func check_save_and_riding() -> void:
	var path := "user://wardrobe_test_%d.cfg" % OS.get_process_id()
	var stage: CampusGame = CAMPUS.instantiate()
	stage.save_path = path
	root.add_child(stage)
	stage.set_physics_process(false)
	var progress := stage.progress
	progress.level = 10
	progress.earned_points = 9 * Progress.GROWTH.points_per_level
	progress.yen = 3000
	var walking := stage.move_bonus()
	check(progress.wardrobe.buy(progress, "mount_bicycle", stage.save.checkpoint) == OK and progress.wardrobe.wear(progress, "mount_bicycle", stage.save.checkpoint) == OK, "không mua hoặc cưỡi được trong game")
	var loaded := Save.new(path)
	check(loaded.load_error == OK and loaded.progress.wardrobe.snapshot() == progress.wardrobe.snapshot() and loaded.progress.collection.equipped.size() == 1, "tệp lưu thiếu ngoại hình")
	stage.combat.engaged = 0.0
	for i in 200: stage.advance(1.0 / 60)
	check(stage.riding() and stage.move_bonus() == walking + 68, "cưỡi thú mà không nhanh hơn: %d" % stage.move_bonus())
	stage.combat.engaged = 1.0
	stage.advance(1.0 / 60)
	check(not stage.riding() and stage.move_bonus() == walking, "đang đánh mà vẫn cưỡi")
	for i in 120: stage.advance(1.0 / 60)
	check(not stage.riding(), "lên thú cưỡi quá sớm")
	for i in 180: stage.advance(1.0 / 60)
	check(stage.riding(), "không lên lại thú cưỡi")
	stage.dungeons.active = true
	check(not stage.riding(), "cưỡi thú trong phó bản")
	stage.dungeons.active = false
	# Chests of chapters come with the payout and go back when the save fails.
	progress.tutorial.progress = Progress.Tutorial.Progress.COMPLETE
	progress.story.step = progress.story.Step.REPORT
	check(progress.interact_story(bad) == ERR_CANT_CREATE and not progress.inventory.has("chest_1"), "giữ rương khi lưu lỗi")
	check(progress.interact_story(stage.save.checkpoint) == OK and progress.inventory.get("chest_1") == 1, "trả nhiệm vụ không có rương")
	stage.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path.get_basename() + "_settings.cfg")

# Bought, ridden and taken off in the game, with the save file read back after every step.
func check_hound() -> void:
	var path := "user://wardrobe_hound_%d.cfg" % OS.get_process_id()
	var old: Array[String] = ["mount_bicycle", "mount_broom", "mount_ray", "mount_motorbike", "mount_dragon"]
	var veteran := Save.new(path)
	_finish_eishu(veteran.progress)
	veteran.progress.yen = 7000
	check(veteran.progress.wardrobe.restore(veteran.progress, {"owned": old, "worn": {Wardrobe.MOUNT: "mount_bicycle"}}), "từ chối năm mã cũ")
	check(veteran.checkpoint() == OK, "không ghi được save cũ")
	var stage: CampusGame = CAMPUS.instantiate()
	stage.save_path = path
	root.add_child(stage)
	stage.set_physics_process(false)
	var progress := stage.progress
	var closet := progress.wardrobe
	check(not stage.save_failed and closet.owned == old and closet.worn == {Wardrobe.MOUNT: "mount_bicycle"}, "save cũ mất thú cưỡi")
	stage.combat.engaged = 1.0
	stage.advance(1.0 / 60)
	var walking := stage.move_bonus()
	check(closet.buy(progress, "mount_hound", stage.save.checkpoint) == OK and progress.yen == 0, "không mua được Ngọc Khuyển")
	check(closet.wear(progress, "mount_hound", stage.save.checkpoint) == OK, "không cưỡi được Ngọc Khuyển")
	check(Save.new(path).progress.wardrobe.snapshot() == {"owned": old + ["mount_hound"], "worn": {Wardrobe.MOUNT: "mount_hound"}}, "tải lại mất Ngọc Khuyển")
	for i in 260: stage.advance(1.0 / 60)
	check(stage.riding() and stage.move_bonus() == walking + 90, "Ngọc Khuyển sai tốc độ: %d" % (stage.move_bonus() - walking))
	check(closet.take_off(progress, Wardrobe.MOUNT, stage.save.checkpoint) == OK and not stage.riding() and stage.move_bonus() == walking, "không xuống được Ngọc Khuyển")
	var loaded := Save.new(path).progress.wardrobe
	check(loaded.worn.is_empty() and loaded.owned.has("mount_hound"), "tải lại sau khi tháo bị sai")
	stage.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path.get_basename() + "_settings.cfg")

func _finish_eishu(progress: Progress) -> void:
	progress.level = 20
	progress.earned_points = 19 * Progress.GROWTH.points_per_level
	progress.tutorial.progress = Progress.Tutorial.Progress.COMPLETE
	progress.story.chapter = progress.story.index_of("eishu") + 1
	progress.story.step = progress.story.Step.OFFER

func run() -> void:
	check_catalog()
	check_buying()
	check_wearing()
	check_titles()
	check_restoring()
	check_save_and_riding()
	check_hound()
	if failures == 0: print("OK: mounts, outfits and titles, prices, one purchase each, failed saves and restoring")
	quit(1 if failures > 0 else 0)
