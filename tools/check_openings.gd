extends SceneTree

# godot --headless --audio-driver Dummy --script res://tools/check_openings.gd
# Todo falls after three used openings. Hanami and Mahito only fall to a blow in an opening.
const CAMPUS := preload("res://world/campus.tscn")
const Definition := preload("res://world/encounters/encounter_definition.gd")
const Spawn := preload("res://world/encounters/encounter_spawn.gd")

var test_dir := "user://openings_test_%d" % OS.get_process_id()
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, note: String) -> void:
	if condition: return
	failures += 1
	push_error("check_openings: " + note)

func meet(id: String) -> CampusGame:
	var stage: CampusGame = CAMPUS.instantiate()
	stage.save_path = "%s/%s.cfg" % [test_dir, id]
	root.add_child(stage)
	stage.set_physics_process(false)
	stage.progress.tutorial.progress = stage.Progress.Tutorial.Progress.COMPLETE
	stage.progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	var story := stage.progress.story
	story.chapter = story.index_of(id)
	story.step = stage.Story.Step.BOSS
	stage.transfer(story.current.fight_area())
	return stage

func close(actor) -> void:
	actor.exposed_left = 0.0

func check_counters() -> void:
	var stage := meet("s07")
	var todo = stage.targets.back()
	check(todo.boss and todo.counters == 3 and todo.counters_left == 3, "Todo thiếu bộ đếm phản công")
	todo.take_hit(todo.max_hp * 9)
	check(todo.hp == 1 and todo.counters_left == 3, "đòn ngoài sơ hở được tính")
	for left in [2, 1, 0]:
		todo.open_guard()
		for i in 5:
			if todo.hp > 0 and left > 0: todo.take_hit(todo.max_hp * 9)
		if left == 0: todo.take_hit(1)
		check(todo.counters_left == left, "sơ hở tính %d thay vì %d" % [todo.counters_left, left])
		check((todo.hp == 0) == (left == 0), "Todo gục sai lúc khi còn %d" % left)
		close(todo)
	todo.reset()
	check(todo.counters_left == 3 and todo.hp == todo.max_hp, "đấu lại không đặt lại bộ đếm")
	todo.open_guard()
	todo.take_hit(1)
	todo.open_guard()
	todo.take_hit(1)
	check(todo.counters_left == 2, "một sơ hở nối dài được tính hai lần")
	check(todo.opening_label().begins_with("PHẢN CÔNG 1/3"), "nhãn đếm sai: " + todo.opening_label())
	stage.free()

func check_finish(id: String) -> void:
	var stage := meet(id)
	if id == "s08":
		stage.encounters.call_wave(2)
		stage.settle_targets()
	var boss = stage.targets.filter(func(actor) -> bool: return actor.boss)[0]
	boss.reset()
	check(boss.finish_exposed, id + " thiếu luật đòn kết")
	for i in 3: boss.take_hit(boss.max_hp * 9)
	check(boss.hp == 1 and boss.opening_label() == "CHỜ SƠ HỞ", id + " gục ngoài sơ hở")
	boss.open_guard()
	boss.take_hit(1)
	check(boss.hp == 0, id + " không gục khi trúng sơ hở")
	stage.free()

func check_rules() -> void:
	var spawn := Spawn.new()
	spawn.id = &"a"
	var fight := Definition.new()
	fight.id = &"a"
	fight.respawn_seconds = 5.0
	fight.spawns = [spawn]
	check(fight.validation_error().is_empty(), "từ chối trận thường: " + fight.validation_error())
	spawn.counters = 3
	check(not fight.validation_error().is_empty(), "nhận bộ đếm khi không có giáp")
	spawn.armor = 0.5
	check(fight.validation_error().is_empty(), "từ chối bộ đếm có giáp")
	spawn.counters = -1
	check(not fight.validation_error().is_empty(), "nhận bộ đếm âm")

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	check_rules()
	check_counters()
	for id in ["s08", "s18"]: check_finish(id)
	for file_name in DirAccess.get_files_at(test_dir): DirAccess.remove_absolute(test_dir + "/" + file_name)
	DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: used openings, one count each, exposed finishing blow, reset and rules")
	quit(1 if failures > 0 else 0)
