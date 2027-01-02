extends SceneTree

# godot --headless --audio-driver Dummy --script res://tools/check_openings.gd
# Armor always applies. An ordinary lethal hit must finish the fight at any time.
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

func check_finish(id: String) -> void:
	var stage := meet(id)
	if id in ["s08", "s14"]:
		stage.encounters.call_wave(2 if id == "s08" else 1)
		stage.settle_targets()
	var found := false
	for actor in stage.targets:
		if not actor.boss or actor.armor <= 0.0: continue
		found = true
		actor.reset()
		actor.take_hit(100)
		check(actor.max_hp - actor.hp == roundi(100 * (1.0 - actor.armor)), id + " sai sát thương qua giáp")
		actor.take_hit(ceili(actor.hp / (1.0 - actor.armor)))
		check(actor.hp == 0, id + " vẫn giữ 1 HP khi nhận đủ sát thương")
		actor.reset()
		check(actor.hp == actor.max_hp, id + " sai máu khi đấu lại")
		actor.take_hit(actor.max_hp * 9)
		check(actor.hp == 0, id + " không thể hạ ngay từ đòn đầu")
	check(found, id + " thiếu boss có giáp")
	stage.free()

func check_rules() -> void:
	var spawn := Spawn.new()
	spawn.id = &"a"
	var fight := Definition.new()
	fight.id = &"a"
	fight.respawn_seconds = 5.0
	fight.spawns = [spawn]
	check(fight.validation_error().is_empty(), "từ chối trận thường: " + fight.validation_error())
	spawn.armor = 0.5
	check(fight.validation_error().is_empty(), "từ chối giáp hợp lệ")
	for invalid in [-0.1, 1.0, NAN]:
		spawn.armor = invalid
		check(not fight.validation_error().is_empty(), "nhận giáp không hợp lệ")

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	check_rules()
	for id in ["s07", "s08", "s14", "s18"]: check_finish(id)
	for file_name in DirAccess.get_files_at(test_dir): DirAccess.remove_absolute(test_dir + "/" + file_name)
	DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: fixed armor, normal lethal hits and rematches in S07, S08, S14 and S18")
	quit(1 if failures > 0 else 0)
