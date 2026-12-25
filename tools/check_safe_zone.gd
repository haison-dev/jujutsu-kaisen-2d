extends SceneTree

# godot --headless --script res://tools/check_safe_zone.gd
const HuntSave := preload("res://world/hunt_save.gd")
const TICK := 1.0 / 60.0
const HUNT_CHAPTER := 2

var test_dir := "user://safe_zone_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var failures := 0
var started := false
var finished := false

func _initialize() -> void:
	run.call_deferred()

# A script error aborts run() without quitting. Report it instead of hanging.
func _process(_delta: float) -> bool:
	if started and not finished:
		check(false, "Kiểm thử dừng giữa chừng do lỗi script")
		finish()
	return false

func check(condition: bool, note: String) -> bool:
	if not condition:
		failures += 1
		push_error("check_safe_zone: " + note)
	return condition

func create_stage(file_name: String) -> Node:
	var stage = load("res://world/campus.tscn").instantiate()
	stage.save_path = test_dir + "/" + file_name
	root.add_child(stage)
	stage.set_physics_process(false)
	# Finish the lessons without clearing the forest.
	stage.training = 3
	return stage

func advance(stage, seconds: float) -> void:
	for i in roundi(seconds / TICK): stage.advance(TICK)

func check_safe_zone(stage) -> void:
	var area := -1
	for zone in stage.zones:
		if zone.encounter == null: area = zone.area
	if area < 0:
		print("Bỏ qua khu an toàn: chưa có khu nào để trống encounter")
		return
	stage.progress.story.chapter = HUNT_CHAPTER
	for step in [stage.Story.Step.OFFER, stage.Story.Step.SEARCH, stage.Story.Step.REPORT]:
		stage.progress.story.step = step
		check(stage.zone_locked(area), "Ga mở trước khi nhận thưởng S04")
	stage.progress.story.step = stage.Story.Step.COMPLETE
	stage.transfer(area)
	if not check(stage.map_index == area, "Không vào được khu an toàn"): return
	check(stage.targets.is_empty(), "Khu an toàn vẫn có quái")
	var life: int = stage.life
	stage.toggle_auto()
	advance(stage, 5.0)
	stage.cycle_target()
	check(stage.auto_target == -1 and stage.selected_target == -1, "Khu an toàn vẫn chọn được mục tiêu")
	check(stage.life == life, "Nhân vật mất máu trong khu an toàn")
	stage.stop_auto(true)
	stage.hero.position = stage.zone.gate
	advance(stage, 5.0)
	check(stage.map_index != area, "Không rời được khu an toàn qua cổng")
	stage.transfer(stage.DETENTION_WING)
	check(not stage.targets.is_empty(), "Khu có quái bị ảnh hưởng")

func check_hunt(stage) -> void:
	var progress = stage.progress
	var quests = progress.quests
	var hunt = quests.HUNT
	var reject := func() -> Error: return ERR_CANT_CREATE
	progress.story.chapter = HUNT_CHAPTER - 1
	check(progress.interact_quest(hunt, stage.save.checkpoint) == ERR_UNAVAILABLE, "Nhận được việc săn trước khi xong Eishu")
	progress.story.chapter = HUNT_CHAPTER
	check(not progress.forest_complete, "Ca này cần save chưa dọn Rừng trúc")
	check(progress.interact_quest(quests.MAIN, stage.save.checkpoint) == ERR_UNAVAILABLE, "Việc ở đền mở khi chưa dọn rừng")
	check(progress.interact_quest(hunt, reject) != OK and not quests.accepted(hunt), "Lưu hỏng nhưng vẫn nhận việc")
	quests.record_hunt()
	check(not quests.accepted(hunt), "Hạ quái trước khi nhận việc vẫn được tính")
	check(progress.interact_quest(hunt, stage.save.checkpoint) == OK, "Không nhận được việc săn")
	quests.record_kill(false)
	check(quests.tally(hunt) == "0/%d" % hunt.goal, "Quái ở đền được tính vào việc săn")
	stage.transfer(stage.DETENTION_WING)
	var story: Dictionary = progress.story.snapshot()
	stage.targets[0].take_hit(stage.targets[0].max_hp)
	check(quests.tally(hunt) == "1/%d" % hunt.goal, "Hạ quái ở Dãy giam cũ không được tính")
	check(progress.story.snapshot() == story, "Việc săn làm đổi cốt truyện")
	check(progress.interact_quest(hunt, stage.save.checkpoint) == ERR_UNAVAILABLE, "Trả việc khi chưa đủ số")
	for i in hunt.goal + 5: quests.record_hunt()
	check(quests.tally(hunt) == "%d/%d" % [hunt.goal, hunt.goal] and quests.ready(hunt), "Đếm sai khi đủ số")
	check(stage.save.checkpoint() == OK, "Không lưu được tiến độ")
	var saved := HuntSave.new(stage.save_path)
	check(saved.load_error == OK and saved.progress.quests.ready(hunt), "Tải lại mất tiến độ săn")
	var yen: int = progress.yen
	check(progress.interact_quest(hunt, reject) != OK and quests.ready(hunt) and progress.yen == yen, "Lưu hỏng nhưng vẫn trả thưởng")
	check(progress.interact_quest(hunt, stage.save.checkpoint) == OK, "Không nhận được thưởng")
	check(quests.paid(hunt) and progress.yen == yen + hunt.yen, "Sai số Yên thưởng")
	check(progress.interact_quest(hunt, stage.save.checkpoint) == ERR_UNAVAILABLE and progress.yen == yen + hunt.yen, "Nhận thưởng hai lần")
	saved = HuntSave.new(stage.save_path)
	check(saved.load_error == OK and saved.progress.quests.paid(hunt), "Tải lại mất trạng thái đã nhận thưởng")
	check(saved.progress.interact_quest(hunt, saved.checkpoint) == ERR_UNAVAILABLE, "Tải lại rồi nhận thưởng lần nữa")

func check_restore(stage) -> void:
	var quests = stage.progress.quests
	var restored = quests.get_script().new()
	check(not restored.restore({quests.MAIN.id: 0}, false), "Nhận dữ liệu đền khi chưa dọn rừng")
	check(not restored.restore({quests.HUNT.id: -2}, true), "Nhận số đếm hỏng")
	check(restored.restore({}, false) and restored.restore({quests.SIDE.id: 1}, true), "Từ chối save cũ hợp lệ")

func run() -> void:
	started = true
	if check(DirAccess.make_dir_absolute(test_dir) == OK, "Không tạo được thư mục save thử"):
		for case in [check_safe_zone, check_hunt, check_restore]:
			var stage = create_stage(case.get_method() + ".cfg")
			case.call(stage)
			stage.free()
	finish()

func finish() -> void:
	finished = true
	if DirAccess.dir_exists_absolute(test_dir):
		for file_name in DirAccess.get_files_at(test_dir):
			DirAccess.remove_absolute(test_dir + "/" + file_name)
		DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: safe zone without enemies, hunt progress, save, rollback and single reward")
	quit(1 if failures > 0 else 0)
