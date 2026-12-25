extends SceneTree

# godot --headless --script res://tools/check_detention.gd
# Add "-- --measure=20" to print the Auto EXP rate at one level. Add "--megumi" to use him.
const Definition := preload("res://world/encounter_definition.gd")
const ZONE_PATH := "res://world/zones/detention_wing.tres"
const MOB_LEVEL := 20
const MIN_SPAWNS := 10
const TICK := 1.0 / 60.0
# Hero level and the EXP for one full kill.
const REWARDS := [[9, 0], [10, 21600], [15, 18000], [20, 14400], [30, 14400], [31, 0]]
const MEASURED_MINUTES := 10

var test_dir := "user://detention_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
# Load after script initialization so nested resources have their scripts attached.
var wing: Definition
var failures := 0
var started := false
var finished := false
var gained := 0.0
var kill_count := 0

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
		push_error("check_detention: " + note)
	return condition

func find_area(stage) -> int:
	for zone in stage.zones:
		if zone.encounter == wing: return zone.area
	return -1

func check_layout() -> void:
	check(wing.validation_error().is_empty(), wing.validation_error())
	check(wing.spawns.size() >= MIN_SPAWNS, "Cần ít nhất %d điểm quái" % MIN_SPAWNS)
	check(wing.individual_respawn and not wing.single_wave, "Quái phải hồi sinh riêng từng con")
	for spawn in wing.spawns:
		check(spawn.kind == Definition.Spawn.Kind.DETENTION_CURSE, "%s sai loại quái" % spawn.id)

func check_positions(stage, area: int) -> void:
	var zone = stage.zones[area]
	for spawn in wing.spawns:
		check(stage.YARD.has_point(spawn.position) and zone.constrain(spawn.position) == spawn.position,
			"%s nằm ngoài vùng đi lại" % spawn.id)
		check(((spawn.position - zone.gate) / stage.PROJECT).length() > 495.0, "%s quá gần cổng vào" % spawn.id)

func set_level(stage, level: int) -> void:
	stage.progress.level = level
	stage.progress.exp = 0
	stage.progress.exp_cents = 0

func check_rewards(stage) -> void:
	var mob = stage.targets[0]
	for case in REWARDS:
		set_level(stage, case[0])
		mob.reset()
		mob.take_hit(mob.max_hp)
		check(stage.progress.exp == case[1], "Cấp %d nhận %d EXP, cần %d" % [case[0], stage.progress.exp, case[1]])

func check_respawn(stage) -> void:
	var story: Dictionary = stage.progress.story.snapshot()
	stage.encounters.activate(stage.map_index)
	for actor in stage.targets: check(actor.level == MOB_LEVEL and not actor.boss, "Quái sai cấp hoặc là boss")
	stage.targets[0].take_hit(stage.targets[0].max_hp)
	stage.encounters.tick_respawn(wing.respawn_seconds * 0.5, true)
	stage.targets[1].take_hit(stage.targets[1].max_hp)
	stage.encounters.tick_respawn(wing.respawn_seconds * 0.5, true)
	check(stage.targets[0].hp > 0 and stage.targets[1].hp == 0, "Quái không hồi sinh lệch thời điểm")
	stage.encounters.elite_wait[wing.id] = 0.0
	stage.encounters.tick_respawn(wing.respawn_seconds * 0.5, true)
	check(stage.targets[1].elite and stage.targets[1].hp == stage.targets[1].max_hp, "Quái hồi sinh không thành Tinh anh")
	stage.targets[1].reset()
	check(stage.progress.story.snapshot() == story, "Hạ quái ở bãi làm đổi tiến độ cốt truyện")

func start_auto(stage, with_megumi: bool) -> void:
	stage.hero.position = stage.zone.gate + Vector2(320, 0)
	if with_megumi and not stage.megumi: stage.switch_forest_style()
	if not stage.auto_enabled: stage.toggle_auto()

func measure(stage, level: int, with_megumi: bool) -> void:
	var progress = stage.progress
	set_level(stage, level)
	progress.earned_points = (level - 1) * progress.GROWTH.points_per_level
	progress.allocated.clear()
	var profession := String(progress.gear.class_id)
	var preset := "farm"
	progress.allocated.assign(progress.BUILDS.suggested_points(profession, preset, progress.earned_points, {}))
	stage.max_life = progress.max_life
	stage.life = stage.max_life
	stage.encounters.activate(stage.map_index)
	gained = 0.0
	kill_count = 0
	var falls := 0
	start_auto(stage, with_megumi)
	if not check((stage.megumi != null) == with_megumi, "Không đổi được nhân vật"): return
	for i in MEASURED_MINUTES * 3600:
		stage.advance(TICK)
		set_level(stage, level)
		if stage.revival.waiting:
			falls += 1
			stage.revival.waiting = false
			stage.reset_hero_tint()
			stage.life = stage.max_life
			stage.hero.respawn = null
			start_auto(stage, with_megumi)
	stage.stop_auto(true)
	var rate := gained / MEASURED_MINUTES
	print("%s cấp %d · %s: %.1f quái/phút, %d EXP/phút, %.1f giờ lên cấp, gục %d lần" % [
		"Megumi" if with_megumi else "Yuji", level, preset, float(kill_count) / MEASURED_MINUTES, rate,
		progress.GROWTH.required_exp(level) / maxf(1.0, rate) / 60.0, falls])

func run() -> void:
	started = true
	wing = load("res://world/detention_wing.tres")
	check_layout()
	if check(DirAccess.make_dir_absolute(test_dir) == OK, "Không tạo được thư mục save thử"):
		var stage = load("res://world/campus.tscn").instantiate()
		stage.save_path = test_dir + "/wing.cfg"
		root.add_child(stage)
		stage.set_physics_process(false)
		var area := find_area(stage)
		if not ResourceLoader.exists(ZONE_PATH):
			print("Bỏ qua phần trong khu: chưa có " + ZONE_PATH)
		elif check(area >= 0, "Khu chưa có trong load_zones()"):
			check_positions(stage, area)
			check(stage.zone_locked(area), "Save mới phải bị khóa khu")
			stage.progress.story.chapter = 2
			check(not stage.zone_locked(area), "Đã nhận thưởng Eishu nhưng khu vẫn khóa")
			stage.transfer(area)
			if check(stage.map_index == area, "Không vào được khu"):
				check_rewards(stage)
				check_respawn(stage)
				for argument in OS.get_cmdline_user_args():
					if not argument.begins_with("--measure="): continue
					stage.progress.experience_gained.connect(func(amount: float, _levels: int) -> void: gained += amount)
					stage.encounters.enemy_defeated.connect(func(_boss: bool) -> void: kill_count += 1)
					measure(stage, int(argument.get_slice("=", 1)), "--megumi" in OS.get_cmdline_user_args())
		stage.free()
	finish()

func finish() -> void:
	finished = true
	if DirAccess.dir_exists_absolute(test_dir):
		for file_name in DirAccess.get_files_at(test_dir):
			DirAccess.remove_absolute(test_dir + "/" + file_name)
		DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: detention wing layout, rewards, respawn, elite and story isolation")
	quit(1 if failures > 0 else 0)
