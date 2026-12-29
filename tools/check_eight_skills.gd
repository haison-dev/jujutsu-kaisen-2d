extends SceneTree

# Slots 5–8 of every class: levels, costs, blows, reach, control, shields, branches, saves, Auto and the skill bar.
# godot --headless --script res://tools/check_eight_skills.gd
# Add -- --class=brawler to run one class.
# Loading the campus before the scripts it shares lets Godot free them all on exit.
const CAMPUS := preload("res://world/campus.tscn")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const SkillBar := preload("res://world/combat/skill_bar.gd")
const Target := preload("res://world/combat/combat_target.gd")
const Progress := HuntSave.Progress
const Classes := Progress.Classes
const Rules := Progress.BUILDS
const TICK := 1.0 / 60.0
const FARM := 28
const HUGE := 1 << 30
const COMPLETE := Progress.Tutorial.Progress.COMPLETE
# The approved table: level, energy and seconds of slots 5–8. The game keeps its own copy.
const LEVELS := [15, 25, 35, 50]
const COSTS := [10, 15, 22, 35]
const COOLDOWNS := [10.0, 14.0, 20.0, 45.0]
const SKILLS: Dictionary[StringName, Array] = {
	&"brawler": ["manji_kick", "rapid_fists", "ground_breaker", "black_flash_chain"],
	&"summoner": ["rabbit_escape", "max_elephant"],
	&"caster": ["hammer_shock", "hammer_flash", "nail_forest", "linked_resonance"],
	&"guardian": ["guard_stance", "horn_charge", "earthquake", "triple_core"],
}

# Everything one cast did.
class Report:
	var hurt: Array[int] = []
	var blows: Array[int] = []
	var starts: Array[int] = []
	var strikes: Array[Dictionary] = []
	var ends: Array[int] = []

var test_dir := "user://eight_skills_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var failures := 0
var started := false
var finished := false
var _serial := 0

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
		push_error("check_eight_skills: " + note)
	return condition

func near(actual: float, expected: float, note: String, slack := 1.0) -> void:
	check(absf(actual - expected) <= slack, "%s: %s, cần %s" % [note, actual, expected])

func finish() -> void:
	finished = true
	if DirAccess.dir_exists_absolute(test_dir):
		for file_name in DirAccess.get_files_at(test_dir): DirAccess.remove_absolute(test_dir + "/" + file_name)
		DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: eight skills")
	quit(int(failures > 0))

func run() -> void:
	started = true
	DirAccess.make_dir_absolute(test_dir)
	var only := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--class="): only = argument.trim_prefix("--class=")
	for class_id: StringName in SKILLS:
		if not only.is_empty() and only != class_id: continue
		check_rules(class_id)
		check_unlocks(class_id)
		check_use(class_id)
		check_saves(class_id)
		match class_id:
			&"brawler": check_yuji()
			&"summoner": check_megumi()
			&"caster": check_nobara()
			&"guardian": check_panda()
		if class_id != Classes.MEGUMI: check_shared_slot(class_id)
		check_auto(class_id)
		print("OK: eight slots of ", class_id)
	finish()

func new_path() -> String:
	_serial += 1
	return test_dir + "/save_%d.cfg" % _serial

func create_stage(class_id: StringName, level := 60, path := new_path()) -> CampusGame:
	var stage: CampusGame = CAMPUS.instantiate()
	stage.class_id = class_id
	stage.save_path = path
	root.add_child(stage)
	stage.set_physics_process(false)
	var progress := stage.progress
	progress.level = level
	progress.earned_points = (level - 1) * progress.GROWTH.points_per_level
	progress.tutorial.progress = COMPLETE
	progress.forest_complete = true
	progress.story.chapter = progress.story.chapters.size() - 1
	progress.story.step = stage.Story.Step.COMPLETE
	progress.s05.restore({"step": progress.s05.Step.COMPLETE, "clues": progress.s05.ALL_CLUES, "identified": true}, true)
	stage.sync_equipment_stats()
	stage.life = stage.max_life
	stage.energy = progress.max_energy
	return stage

# Curses that stand still at ground offsets from the first one, which is locked.
func arena(class_id: StringName, offsets: Array, branches := {}, rank := 1) -> CampusGame:
	var stage := create_stage(class_id)
	var progress := stage.progress
	for id: String in progress.lessons.book: progress.lessons.levels[id] = rank
	progress.skill_branches.assign(branches)
	# A negative line cancels the base chance, so every hit has the same size.
	progress.gear.affixes["wraps"] = {"crit": -1.0}
	progress.gear.equipped["hands"] = "wraps"
	stage.sync_equipment_stats()
	stage.life = stage.max_life
	stage.map_index = FARM
	stage.load_ground()
	stage.safe_time = INF
	var center := stage.yard.get_center()
	var chosen: Array = stage.targets.filter(func(target: Target) -> bool: return target.hp > 0 and not target.boss).slice(0, offsets.size())
	check(chosen.size() == offsets.size(), "Đủ mục tiêu thử")
	for i in chosen.size():
		var curse: Target = chosen[i]
		curse.level = stage.level
		curse.max_hp = HUGE
		curse.hp = HUGE
		curse.guards = Vector2.ZERO
		curse.home = center + offsets[i] * stage.PROJECT
		curse.position = curse.home
	stage.targets = chosen
	stage.movement.ground.bodies = chosen
	if stage.megumi: stage.megumi.posts.assign(chosen)
	stage.hero.position = center - Vector2(stage.hero.STRIKE_GAP, 0)
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.combat.rng.seed = 11
	return stage

func run_for(stage: CampusGame, seconds: float, hold := true) -> void:
	for i in roundi(seconds / TICK):
		if hold:
			for target: Target in stage.targets: target.position = target.home
		stage.advance(TICK)

func watch(stage: CampusGame) -> Report:
	var report := Report.new()
	report.hurt.resize(stage.targets.size())
	report.blows.resize(stage.targets.size())
	for i in stage.targets.size():
		stage.targets[i].damaged.connect(func(amount: int, _critical: bool) -> void:
			report.hurt[i] += amount
			report.blows[i] += 1)
	stage.combat.skill_started.connect(func(slot: int, _at: Vector2, _radius: float) -> void: report.starts.append(slot))
	stage.combat.skill_struck.connect(func(slot: int, beat: int, at: Vector2, radius: float, points: Array[Vector2]) -> void:
		report.strikes.append({"slot": slot, "beat": beat, "at": at, "radius": radius, "points": points}))
	stage.combat.skill_ended.connect(func(slot: int) -> void: report.ends.append(slot))
	return report

# Uses one slot from the bar and waits for everything it starts.
func perform(stage: CampusGame, slot: int, seconds := 2.5, automatic := false) -> Report:
	# The first frame connects the fighter to the combat rules.
	run_for(stage, TICK)
	var report := watch(stage)
	stage.energy = stage.progress.max_energy
	var reason := SkillBar.new(stage).use(slot, automatic)
	check(reason.is_empty(), "Ô %d không dùng được: %s" % [slot, reason])
	run_for(stage, seconds)
	check(report.starts == [slot] and report.ends == [slot], "Ô %d phải phát một tín hiệu mở và một tín hiệu kết: %s %s" % [slot, report.starts, report.ends])
	return report

# One plain blow of a slot on someone without guard.
func plain(stage: CampusGame, slot: int, multiplier := 1.0) -> float:
	var profile := stage.combat.profile
	var id := String(profile.skill_slots[slot])
	var weight: float = Rules.curse_weights[slot + 2] if stage.class_id == Classes.YUJI else stage.progress.class_stat("skill_curse")
	return stage.combat.outgoing(profile.action_damage[slot + 2] + stage.progress.lessons.power(id), weight, multiplier, stage.targets[0], stage.progress)

func check_rules(class_id: StringName) -> void:
	var profile = Classes.profile(class_id)
	check(profile.validation_error().is_empty(), "%s: %s" % [class_id, profile.validation_error()])
	var book: Dictionary = Progress.Lessons.BOOKS[class_id]
	check(Progress.GROWTH.validation_error(book.keys()).is_empty(), "Độ thành thục của %s: %s" % [class_id, Progress.GROWTH.validation_error(book.keys())])
	check(Rules.validation_error().is_empty(), "Luật xây dựng: " + Rules.validation_error())
	for i in SKILLS[class_id].size():
		var id: String = SKILLS[class_id][i]
		var slot: int = 5 + i
		check(profile.skill_slots[slot] == id, "%s phải ở ô %d" % [id, slot])
		check(profile.energy_cost(slot) == COSTS[i] and profile.cooldowns[slot] == COOLDOWNS[i], "CE và hồi chiêu của %s" % id)
		check(book[id].min_character_level == LEVELS[i], "Cấp mở của %s" % id)
		check(not String(book[id].title).is_empty() and not String(book[id].note).is_empty(), "Tên và mô tả của %s" % id)
		var branches: Dictionary = Rules.branches[String(class_id)][id]
		check(branches.keys() == ["a", "b"], "Hai nhánh của %s" % id)
		for choice: String in branches:
			var row: Dictionary = branches[choice]
			check(not row.label.is_empty() and not row.note.is_empty() and row.size() > 2, "Nhánh %s của %s" % [choice, id])
		for rank in range(2, Progress.GROWTH.MAX_SKILL_LEVEL + 1):
			check(Progress.Lessons.power_at(id, rank) > Progress.Lessons.power_at(id, rank - 1), "%s mạnh hơn ở cấp %d" % [id, rank])
		for other: StringName in Classes.PROFILES:
			if other != class_id: check(id not in Classes.profile(other).skill_slots, "%s là chiêu riêng" % id)

# Each skill opens at its own level and says why until then.
func check_unlocks(class_id: StringName) -> void:
	var stage := create_stage(class_id, 1)
	var progress := stage.progress
	var bar := SkillBar.new(stage)
	check(bar.SLOTS == 8 and not bar.state(0).title.is_empty() and bar.state(0).is_learned, "Đánh thường luôn sẵn sàng")
	check(bar.state(9).id.is_empty() and bar.use(9).is_empty() and bar.use(-1).is_empty(), "Ô ngoài thanh kỹ năng không làm gì")
	for i in SKILLS[class_id].size():
		var slot: int = 5 + i
		var id: String = SKILLS[class_id][i]
		progress.level = LEVELS[i] - 1
		stage.combat.tick(0.0, progress)
		var before := stage.energy
		check(bar.state(slot).lock_reason == "Cần cấp %d" % LEVELS[i], "%s chưa đủ cấp: %s" % [id, bar.state(slot).lock_reason])
		check(bar.use(slot) == "Cần cấp %d" % LEVELS[i] and stage.energy == before and not stage.acting, "%s bị khóa thì không được dùng" % id)
		check(progress.lessons.learn(progress.lesson_step, id, stage.save.checkpoint, progress.level) != OK, "%s không học trước cấp" % id)
		progress.level = LEVELS[i]
		stage.combat.tick(0.0, progress)
		check(bar.state(slot).lock_reason == "Chưa học" and not bar.state(slot).is_learned, "%s đủ cấp nhưng chưa học" % id)
		check(progress.lessons.learn(progress.lesson_step, id, stage.save.checkpoint, progress.level) == OK, "Học %s" % id)
		var state := bar.state(slot)
		check(state.is_learned and state.lock_reason.is_empty() and state.id == id, "%s mở đúng cấp" % id)
		check(state.energy_cost == COSTS[i] and state.cooldown_left == 0.0 and is_equal_approx(state.cooldown_total, COOLDOWNS[i]), "Thông số của %s trên thanh kỹ năng" % id)
	stage.free()

# Energy, cooldown and the reasons in between, with a new skill of each class.
func check_use(class_id: StringName) -> void:
	for i in SKILLS[class_id].size():
		var slot: int = 5 + i
		var stage := arena(class_id, [Vector2.ZERO, Vector2(40, 0), Vector2(0, 40)])
		var bar := SkillBar.new(stage)
		run_for(stage, TICK)
		stage.energy = COSTS[i] - 1.0
		check(bar.use(slot) == "Chưa đủ chú lực" and stage.energy == COSTS[i] - 1.0, "Ô %d thiếu CE" % slot)
		stage.energy = 60.0
		check(bar.state(slot).blocked_reason.is_empty() and bar.use(slot).is_empty(), "Ô %d sẵn sàng" % slot)
		near(stage.energy, 60.0 - COSTS[i], "CE của ô %d" % slot, 0.01)
		var state := bar.state(slot)
		near(state.cooldown_left, COOLDOWNS[i] * (1.0 - stage.progress.stat("cooldown")), "Hồi chiêu của ô %d" % slot, 0.01)
		check(state.blocked_reason.begins_with("Hồi chiêu"), "Ô %d đang hồi chiêu" % slot)
		run_for(stage, 2.0)
		check(bar.state(slot).cooldown_left < state.cooldown_left - 1.9, "Hồi chiêu của ô %d phải giảm" % slot)
		check(stage.progress.lessons.mastery.get(SKILLS[class_id][i], 0) == 1, "Ô %d: một lần dùng là một điểm thành thục: %s" % [slot, stage.progress.lessons.mastery])
		stage.free()

func check_saves(class_id: StringName) -> void:
	# A save from before slots 5–8, with ranks and mastery of the first four.
	var path := new_path()
	var save := HuntSave.new(path, class_id)
	var progress := save.progress
	var profile: Resource = Classes.profile(class_id)
	progress.level = 60
	progress.earned_points = 59 * progress.GROWTH.points_per_level
	progress.tutorial.progress = COMPLETE
	progress.forest_complete = true
	var first := {}
	for slot in range(1, 5): first[String(profile.skill_slots[slot])] = slot + 1
	progress.lessons.levels.assign(first)
	progress.lessons.mastery.assign({String(profile.skill_slots[1]): 7})
	check(save.checkpoint() == OK, "Ghi save cũ")
	var again := HuntSave.new(path, class_id)
	check(again.progress.lessons.levels == progress.lessons.levels and again.progress.lessons.mastery == progress.lessons.mastery, "Save cũ giữ chiêu và thành thục: %s" % [again.progress.lessons.levels])
	for id: String in SKILLS[class_id]: check(not again.progress.lessons.is_learned(id), "%s bắt đầu ở trạng thái chưa học" % id)
	# The oldest formats had skill points instead of mastery.
	for data: Variant in [[String(profile.skill_slots[1])], {"earned": 3, "levels": {}}]:
		var lessons := Progress.Lessons.new(class_id)
		check(lessons.restore(data, 60, 4), "Đọc dạng save có điểm kỹ năng")
		for id: String in SKILLS[class_id]: check(not lessons.levels.has(id), "%s không được học sẵn từ save rất cũ" % id)
	for id: String in SKILLS[class_id]:
		again.progress.lessons.levels[id] = 5
		again.progress.lessons.mastery[id] = 3
		check(again.progress.choose_branch(id, "b", again.checkpoint) == OK, "Chọn nhánh của %s" % id)
	check(again.checkpoint() == OK, "Ghi save mới")
	var last := HuntSave.new(path, class_id)
	check(last.progress.lessons.levels == again.progress.lessons.levels and last.progress.lessons.mastery == again.progress.lessons.mastery \
		and last.progress.skill_branches == again.progress.skill_branches, "Save mới đọc lại đúng")
	for id: String in SKILLS[class_id]: check(last.progress.lessons.is_learned(id), "%s vẫn đã học sau khi đọc lại" % id)

func check_beats(report: Report, slot: int, beats: int, note: String) -> void:
	check(report.strikes.size() == beats, "%s: %d nhịp, cần %d" % [note, report.strikes.size(), beats])
	for i in report.strikes.size(): check(report.strikes[i].beat == i and report.strikes[i].slot == slot, "%s: thứ tự nhịp" % note)

func check_yuji() -> void:
	# The kick reaches five around Yuji, slows them and lets him turn away from blows.
	var around: Array = [Vector2.ZERO, Vector2(30, 0), Vector2(0, 40), Vector2(20, -40), Vector2(-40, 20), Vector2(60, 30), Vector2(500, 0)]
	var stage := arena(Classes.YUJI, around)
	run_for(stage, TICK)
	var kick := watch(stage)
	var bar := SkillBar.new(stage)
	check(bar.use(5).is_empty(), "Dùng Mãn Tự Cước")
	near(stage.combat.lent_stat("dodge", stage.progress), minf(stage.progress.stat("dodge") + 0.30, Rules.limits.dodge), "Né khi xoay người", 0.001)
	run_for(stage, 0.4)
	check(kick.hurt.filter(func(amount: int) -> bool: return amount > 0).size() == 5 and kick.hurt[6] == 0, "Mãn Tự Cước đánh tối đa năm quái gần: %s" % [kick.hurt])
	check(kick.blows.max() == 1, "Mỗi quái một đòn: %s" % [kick.blows])
	near(kick.hurt[0], plain(stage, 5), "Sát thương Mãn Tự Cước")
	near(stage.targets[0].move_factor(), 0.70, "Mãn Tự Cước làm chậm 30%", 0.01)
	run_for(stage, 0.4)
	near(stage.combat.lent_stat("dodge", stage.progress), stage.progress.stat("dodge"), "Hết đá thì hết né", 0.0001)
	run_for(stage, 1.8)
	near(stage.targets[0].move_factor(), 1.0, "Hết làm chậm sau 2 giây", 0.01)
	stage.free()
	# Five fists on one target, each a little stronger thanks to the chain.
	stage = arena(Classes.YUJI, [Vector2.ZERO, Vector2(30, 0)])
	var fists := perform(stage, 6)
	check_beats(fists, 6, 5, "Liên Hoàn Quyền")
	check(fists.blows == [5, 0], "Liên Hoàn Quyền: năm đòn lên một mục tiêu: %s" % [fists.blows])
	var expected := 0.0
	for i in 5: expected += plain(stage, 6, 1.0 + 0.02 * i)
	near(fists.hurt[0], expected, "Chuỗi tăng dần theo từng cú", 3.0)
	stage.free()
	# When the first victim falls, the remaining fists go to the next one.
	stage = arena(Classes.YUJI, [Vector2.ZERO, Vector2(60, 0)])
	stage.targets[0].hp = 1
	fists = perform(stage, 6)
	check(fists.blows == [1, 4], "Mục tiêu gục thì các cú còn lại chuyển sang quái gần: %s" % [fists.blows])
	stage.free()
	# Six at most around the victim.
	var ring: Array = [Vector2.ZERO]
	for i in 7: ring.append(Vector2.from_angle(i * 0.8) * (60 + i * 20))
	ring.append(Vector2(330, 0))
	stage = arena(Classes.YUJI, ring)
	var quake := perform(stage, 7)
	check_beats(quake, 7, 1, "Phá Địa Quyền")
	check(quake.hurt.filter(func(amount: int) -> bool: return amount > 0).size() == 6 and quake.hurt[8] == 0, "Phá Địa Quyền đánh tối đa sáu quái: %s" % [quake.hurt])
	near(quake.hurt[0], plain(stage, 7), "Sát thương Phá Địa Quyền")
	check(quake.strikes[0].points.size() == 6 and quake.strikes[0].radius == stage.hero.QUAKE_RADIUS, "Tín hiệu trúng đòn có vị trí và bán kính")
	stage.free()
	# Four flashes. Only the last one spreads, to three.
	stage = arena(Classes.YUJI, [Vector2.ZERO, Vector2(40, 0), Vector2(0, 50), Vector2(-60, 0), Vector2(0, 90), Vector2(300, 0)])
	var flashes := perform(stage, 8)
	check_beats(flashes, 8, 4, "Hắc Thiểm Liên Kích")
	check(flashes.blows == [4, 1, 1, 1, 0, 0], "Cú cuối lan tới ba quái gần nhất: %s" % [flashes.blows])
	near(flashes.hurt[1], plain(stage, 8, 1.06 * 0.35), "Phần lan của cú cuối")
	stage.free()
	# Whoever only the player may pick stays out of the areas.
	stage = arena(Classes.YUJI, [Vector2.ZERO, Vector2(30, 0), Vector2(0, 40)])
	stage.auto_combat.focus.manual_only = stage.targets[1]
	for slot in [5, 7, 8]:
		stage.hero.cooldowns.fill(0.0)
		check(perform(stage, slot, 2.5, true).hurt[1] == 0, "Ô %d không đánh lan vào boss chỉ chọn bằng tay" % slot)
	stage.free()
	check_yuji_branches()
	check_interruptions(Classes.YUJI)
	print("OK: Yuji's blows, limits, spread, dodge and branches")

func check_yuji_branches() -> void:
	var wide: Array = [Vector2.ZERO]
	for i in 8: wide.append(Vector2.from_angle(i * 0.75) * 50)
	for row: Array in [["manji_kick", 5, 7], ["ground_breaker", 7, 8]]:
		var stage := arena(Classes.YUJI, wide, {row[0]: "a"})
		var report := perform(stage, row[1])
		check(report.hurt.filter(func(amount: int) -> bool: return amount > 0).size() == row[2], "%s a trúng thêm hai quái: %s" % [row[0], report.hurt])
		check(report.strikes[0].radius > stage.hero.RADII[row[1] + 2] * 1.24, "%s a rộng hơn" % row[0])
		stage.free()
	var stage := arena(Classes.YUJI, [Vector2.ZERO], {"manji_kick": "b"})
	perform(stage, 5, 0.4 + 2.5)
	near(stage.targets[0].move_factor(), 0.55, "Níu chân chậm hơn và lâu hơn", 0.01)
	stage.free()
	var fists: Array[int] = []
	for choice: String in ["", "a", "b"]:
		stage = arena(Classes.YUJI, [Vector2.ZERO], {} if choice.is_empty() else {"rapid_fists": choice})
		fists.append(perform(stage, 6, 1.1).hurt[0])
		check((stage.targets[0].stun_left > 0.0) == (choice == "b"), "Chỉ Dồn choáng làm choáng")
		stage.free()
	near(fists[1] - fists[0], plain_like(1.08), "Cú chót mạnh gấp đôi", 2.0)
	var quakes: Array[int] = []
	for choice: String in ["", "b"]:
		stage = arena(Classes.YUJI, [Vector2.ZERO, Vector2(40, 0)], {} if choice.is_empty() else {"ground_breaker": choice})
		var report := perform(stage, 7)
		quakes.append(report.hurt[0])
		if choice == "b": near(report.hurt[1], quakes[0], "Tâm chấn chỉ tăng cho mục tiêu chính")
		stage.free()
	near(quakes[1], quakes[0] * 1.6, "Tâm chấn", 2.0)
	var flashes: Array[Array] = []
	for row: Array in [["", 1.0], ["a", 1.0], ["", 0.2], ["b", 0.2]]:
		stage = arena(Classes.YUJI, [Vector2.ZERO, Vector2(40, 0)], {} if row[0].is_empty() else {"black_flash_chain": row[0]})
		stage.targets[0].hp = roundi(HUGE * row[1])
		flashes.append(perform(stage, 8).hurt)
		stage.free()
	near(flashes[1][1], flashes[0][1] * 2.0, "Lan mạnh gấp đôi", 2.0)
	check(flashes[1][0] == flashes[0][0], "Lan mạnh không đổi mục tiêu chính")
	near(flashes[3][0], flashes[2][0] * 1.3, "Kết liễu mục tiêu yếu", 3.0)
	check(flashes[3][1] == flashes[2][1], "Kết liễu không tính vào phần lan")

# The last fist of the plain skill, for comparing the branch.
func plain_like(multiplier: float) -> float:
	var stage := arena(Classes.YUJI, [Vector2.ZERO])
	var result := plain(stage, 6, multiplier)
	stage.free()
	return result

# Falling or changing zones in the middle ends the skill once and leaves no bonus behind.
func check_interruptions(class_id: StringName) -> void:
	for slot: int in range(5, 5 + SKILLS[class_id].size()):
		for falls: bool in [true, false]:
			var stage := arena(class_id, [Vector2.ZERO])
			run_for(stage, TICK)
			var report := watch(stage)
			SkillBar.new(stage).use(slot)
			run_for(stage, 0.1)
			var note := "%s ô %d, %s" % [class_id, slot, "gục" if falls else "đổi khu"]
			check(report.starts == [slot] and report.ends.is_empty(), note + ": chiêu đang chạy")
			if falls:
				stage.life = 1
				for i in 200:
					if stage.life > 0:
						stage.hurt = 0.0
						stage.receive_damage(HUGE, stage.targets[0].position, false, stage.level)
				check(stage.revival.waiting, note + ": phải gục")
			else:
				stage.map_index = FARM
				stage.load_ground()
			run_for(stage, 0.2 if falls else 2.0)
			check(report.ends == [slot], note + ": một tín hiệu kết: %s" % [report.ends])
			for stat: String in ["dodge", "reduction"]:
				near(stage.combat.lent_stat(stat, stage.progress), minf(stage.progress.stat(stat), Rules.limits[stat]), note + ": không còn " + stat, 0.0001)
			if falls: check(SkillBar.new(stage).use(slot) == "Đang gục", note + ": đang gục thì không dùng được")
			stage.free()

func count_hurt(report: Report) -> int:
	return report.hurt.filter(func(amount: int) -> bool: return amount > 0).size()

func ground_gap(stage: CampusGame, target: Target, from: Vector2) -> float:
	return ((target.position - from) / stage.PROJECT).length()

# Uses a slot while the targets are free to be thrown, but unable to walk.
func perform_loose(stage: CampusGame, slot: int, seconds := 1.2) -> void:
	run_for(stage, TICK)
	stage.energy = stage.progress.max_energy
	for target: Target in stage.targets: target.root_left = 30.0
	check(SkillBar.new(stage).use(slot).is_empty(), "Ô %d dùng được" % slot)
	run_for(stage, seconds, false)

func check_nobara() -> void:
	# The hammer hits five close by, nails each once and throws them back.
	var close: Array = [Vector2.ZERO]
	for i in 6: close.append(Vector2.from_angle(i * 1.0) * 40)
	for choice: String in ["", "a", "b"]:
		var stage := arena(Classes.NOBARA, close, {} if choice.is_empty() else {"hammer_shock": choice})
		var shock := perform(stage, 5, 1.0)
		check_beats(shock, 5, 1, "Búa Chấn")
		check(count_hurt(shock) == 5 and shock.blows.max() == 1, "Búa Chấn đánh tối đa năm quái: %s" % [shock.hurt])
		near(shock.hurt[0], plain(stage, 5), "Sát thương Búa Chấn")
		check(stage.targets[0].nails == (2 if choice == "a" else 1), "Số đinh của Búa Chấn, nhánh '%s'" % choice)
		check((stage.targets[0].slow_left > 0.0) == (choice == "b"), "Chỉ Đánh bật làm chậm")
		stage.free()
	var moved: Array[float] = []
	for choice: String in ["", "b"]:
		var stage := arena(Classes.NOBARA, [Vector2.ZERO], {} if choice.is_empty() else {"hammer_shock": choice})
		perform_loose(stage, 5)
		moved.append(ground_gap(stage, stage.targets[0], stage.targets[0].home))
		stage.free()
	near(moved[0], 120.0, "Búa Chấn đẩy lùi", 6.0)
	near(moved[1], 192.0, "Đánh bật đẩy xa hơn", 8.0)
	# One heavy blow that leaves the nails in place and brings her back.
	var heavy: Array[int] = []
	for row: Array in [["", 0, 1.0], ["", 2, 1.0], ["a", 2, 1.0], ["", 0, 0.2], ["b", 0, 0.2]]:
		var stage := arena(Classes.NOBARA, [Vector2.ZERO, Vector2(40, 0)], {} if row[0].is_empty() else {"hammer_flash": row[0]})
		stage.hero.position = stage.targets[0].position - Vector2(420, 0)
		var from := stage.hero.position
		stage.targets[0].hp = roundi(HUGE * row[2])
		if row[1] > 0: stage.targets[0].pin(row[1])
		var blow := perform(stage, 6)
		check(blow.blows == [1, 0] and stage.targets[0].nails == row[1], "Hắc Thiểm · Búa: một đòn đơn, giữ đinh: %s, %d đinh" % [blow.blows, stage.targets[0].nails])
		check(stage.hero.position.distance_to(from) < 5.0, "Nobara nhảy về chỗ cũ: %s" % stage.hero.position.distance_to(from))
		heavy.append(blow.hurt[0])
		if row[0].is_empty(): near(blow.hurt[0], plain(stage, 6), "Sát thương Hắc Thiểm · Búa")
		stage.free()
	near(heavy[2], heavy[1] * 1.2, "Nện đinh", 2.0)
	near(heavy[4], heavy[3] * 1.3, "Búa kết liễu", 2.0)
	# Five blows over five seconds, a slow, and Hairpin blows the field up.
	var stage := arena(Classes.NOBARA, [Vector2.ZERO, Vector2(200, 0), Vector2(0, 90), Vector2(260, 0)])
	var forest := perform(stage, 7, 6.0)
	check_beats(forest, 7, 5, "Rừng Đinh")
	check(forest.blows == [5, 5, 5, 0], "Rừng Đinh: năm nhịp trong vùng: %s" % [forest.blows])
	near(forest.hurt[0], plain(stage, 7) * 5, "Sát thương Rừng Đinh", 5.0)
	stage.free()
	stage = arena(Classes.NOBARA, [Vector2.ZERO, Vector2(270, 0)], {"nail_forest": "a"})
	forest = perform(stage, 7, 6.0)
	check(forest.blows == [5, 5], "Rừng rộng tới được quái ở xa hơn: %s" % [forest.blows])
	stage.free()
	var blasts: Array[int] = []
	for row: Array in [["", false], ["", true], ["b", true]]:
		stage = arena(Classes.NOBARA, [Vector2.ZERO, Vector2(200, 0)], {} if row[0].is_empty() else {"nail_forest": row[0]})
		run_for(stage, TICK)
		var bar := SkillBar.new(stage)
		if row[1]:
			stage.energy = stage.progress.max_energy
			bar.use(7)
			run_for(stage, 1.5)
			near(stage.targets[0].move_factor(), 0.75, "Rừng Đinh làm chậm 25%", 0.01)
			check(bar.state(7).active_left > 3.0 and bar.state(7).active_total == 5.0, "Thanh kỹ năng biết vùng đinh còn bao lâu")
		stage.energy = stage.progress.max_energy
		var report := watch(stage)
		bar.use(2)
		run_for(stage, 0.32)
		blasts.append(report.hurt[1])
		if row[1]:
			run_for(stage, 3.0)
			check(report.ends == [7] and report.strikes.is_empty() and report.blows[1] == 1, "Trâm kích nổ rồi thì vùng đinh hết: %s %s" % [report.ends, report.blows])
		stage.free()
	check(blasts[0] == 0 and blasts[1] > 0 and blasts[2] > blasts[1], "Trâm nổ cả vùng đinh, nhánh Đinh nổ mạnh hơn: %s" % [blasts])
	# Only those with nails, more for more nails, through their guard.
	var linked: Array[Array] = []
	for choice: String in ["", "a", "b"]:
		stage = arena(Classes.NOBARA, [Vector2.ZERO, Vector2(100, 0), Vector2(0, 100), Vector2(60, 0)], {} if choice.is_empty() else {"linked_resonance": choice})
		stage.targets[1].pin(3)
		stage.targets[2].pin(1)
		stage.targets[2].guards = Vector2.ONE * Rules.rating(stage.level)
		var link := perform(stage, 8)
		check(link.blows == [1, 1, 1, 0], "Cộng Hưởng Liên Kết chỉ đánh mục tiêu có đinh: %s" % [link.blows])
		check(stage.targets[1].nails == 3, "Cộng Hưởng Liên Kết giữ lại đinh")
		var per_nail := 0.35 if choice == "b" else 0.25
		near(link.hurt[0], plain(stage, 8, 1.0 + per_nail), "Mục tiêu chính được ghim thêm một đinh")
		near(link.hurt[1], plain(stage, 8, 1.0 + per_nail * 3), "Nhiều đinh thì mạnh hơn")
		linked.append(link.hurt)
		var let_through := 1.0 - Rules.guard_fraction(Rules.rating(stage.level), stage.level, minf(stage.progress.stat("penetration") + (0.45 if choice == "a" else 0.30), Rules.limits.penetration))
		near(link.hurt[2], plain(stage, 8, 1.0 + per_nail) * let_through, "Xuyên giáp của Cộng Hưởng Liên Kết", 2.0)
		stage.free()
	check(linked[1][2] > linked[0][2], "Thấu xương xuyên thêm")
	check_spared(Classes.NOBARA, [5, 7, 8])
	check_interruptions(Classes.NOBARA)
	print("OK: Nobara's nails, throws, field, link and branches")

# Whoever only the player may pick stays out of every area.
func check_spared(class_id: StringName, slots: Array) -> void:
	for slot: int in slots:
		var stage := arena(class_id, [Vector2.ZERO, Vector2(30, 0), Vector2(0, 40)])
		stage.auto_combat.focus.manual_only = stage.targets[1]
		stage.targets[1].pin(2)
		var report := perform(stage, slot, 6.0, true)
		check(report.hurt[1] == 0 and stage.targets[1].slow_left == 0.0, "%s ô %d không chạm boss chỉ chọn bằng tay" % [class_id, slot])
		stage.free()

func check_panda() -> void:
	# The shield is a share of his health, the reduction lasts four seconds and enemies come to him.
	for choice: String in ["", "a", "b"]:
		var stage := arena(Classes.PANDA, [Vector2(0, 0), Vector2(200, 0), Vector2(370, 0)], {} if choice.is_empty() else {"guard_stance": choice})
		var before := stage.combat.lent_stat("reduction", stage.progress)
		var from := stage.hero.position
		perform_loose(stage, 5)
		near(stage.combat.shield, stage.max_life * 0.12 * (1.5 if choice == "a" else 1.0), "Khiên của Thủ Thế, nhánh '%s'" % choice)
		near(stage.combat.lent_stat("reduction", stage.progress), minf(before + 0.20, Rules.limits.reduction), "Giảm sát thương của Thủ Thế", 0.0001)
		check(stage.hero.position.is_equal_approx(from), "Thủ Thế đứng tại chỗ")
		near(ground_gap(stage, stage.targets[1], stage.hero.position), 130.0, "Kéo quái tới gần", 6.0)
		check((ground_gap(stage, stage.targets[2], stage.hero.position) < 200.0) == (choice == "b"), "Chỉ Thách đấu kéo được quái ở xa")
		check((stage.targets[1].slow_left > 0.0) == (choice == "b"), "Chỉ Thách đấu làm chậm")
		check(stage.targets.all(func(target: Target) -> bool: return target.hp == target.max_hp), "Thủ Thế không gây sát thương")
		run_for(stage, 3.5)
		near(stage.combat.lent_stat("reduction", stage.progress), before, "Hết 4 giây thì hết giảm sát thương", 0.0001)
		stage.free()
	# It needs nobody, and practising alone in the open does not count.
	var alone := arena(Classes.PANDA, [Vector2(3000, 0)])
	alone.auto_combat.select_target(-1, alone.targets)
	perform(alone, 5, 5.0)
	check(alone.combat.shield > 0 and alone.progress.lessons.mastery.is_empty(), "Thủ Thế dùng được khi không có quái, nhưng không tính thành thục")
	alone.free()
	# Everyone on the way, and nobody beside it.
	var stage := arena(Classes.PANDA, [Vector2(250, 0), Vector2(60, 0), Vector2(320, 0), Vector2(150, 200), Vector2(470, 0)])
	var horn := perform(stage, 6, 1.0)
	check_beats(horn, 6, 1, "Húc Sừng")
	check(horn.blows == [1, 1, 1, 0, 0], "Húc Sừng đánh quái trên đường: %s" % [horn.blows])
	near(horn.hurt[0], plain(stage, 6), "Sát thương Húc Sừng")
	near(stage.targets[0].stun_left, 1.0 * (1.0 + stage.progress.stat("control")) - 0.66, "Húc Sừng làm choáng 1 giây", 0.05)
	stage.free()
	for choice: String in ["a", "b"]:
		stage = arena(Classes.PANDA, [Vector2(250, 0), Vector2(150, 120)], {"horn_charge": choice})
		horn = perform(stage, 6, 1.0)
		check((horn.hurt[1] > 0) == (choice == "a"), "Chỉ Càn rộng tới được quái bên lề")
		if choice == "b": near(stage.targets[0].stun_left, 1.6 * (1.0 + stage.progress.stat("control")) - 0.66, "Húc choáng lâu hơn", 0.05)
		stage.free()
	# Two rings. Whoever stands between them only feels the second.
	var quakes: Array[Array] = []
	for choice: String in ["", "a", "b"]:
		stage = arena(Classes.PANDA, [Vector2.ZERO, Vector2(170, 0), Vector2(250, 0)], {} if choice.is_empty() else {"earthquake": choice})
		var quake := perform(stage, 7)
		check_beats(quake, 7, 2, "Địa Chấn")
		quakes.append(quake.hurt)
		check(quake.blows == ([2, 2, 1] if choice == "a" else [2, 1, 0]), "Hai vòng chấn động, nhánh '%s': %s" % [choice, quake.blows])
		check(quake.strikes[1].radius > quake.strikes[0].radius, "Vòng sau rộng hơn")
		if choice.is_empty(): near(quake.hurt[0], plain(stage, 7) * 2, "Sát thương Địa Chấn", 2.0)
		stage.free()
	near(quakes[2][0], quakes[0][0] * 1.25, "Dư chấn", 2.0)
	# Three blows and a new shield.
	var cores: Array[int] = []
	for choice: String in ["", "a", "b"]:
		stage = arena(Classes.PANDA, [Vector2.ZERO, Vector2(60, 0)], {} if choice.is_empty() else {"triple_core": choice})
		var strike := perform(stage, 8)
		check_beats(strike, 8, 3, "Tam Lõi Hợp Kích")
		check(strike.blows == [3, 3], "Tam Lõi Hợp Kích: ba đòn mỗi quái: %s" % [strike.blows])
		cores.append(strike.hurt[0])
		near(stage.combat.shield, stage.max_life * (0.20 if choice == "b" else 0.10), "Khiên của Tam Lõi, nhánh '%s'" % choice)
		if choice.is_empty(): near(strike.hurt[0], plain(stage, 8) * 3, "Sát thương Tam Lõi", 3.0)
		stage.free()
	near(cores[1], cores[0] * 1.2, "Hợp lực", 3.0)
	check_spared(Classes.PANDA, [5, 6, 7, 8])
	check_interruptions(Classes.PANDA)
	print("OK: Panda's shield, pull, charge, rings and branches")

func check_megumi() -> void:
	for choice: String in ["", "a", "b"]:
		var stage := arena(Classes.MEGUMI, [Vector2.ZERO, Vector2(150, 0), Vector2(270, 0)], {} if choice.is_empty() else {"rabbit_escape": choice})
		var bar := SkillBar.new(stage)
		var before := stage.combat.lent_stat("dodge", stage.progress)
		run_for(stage, TICK)
		var report := watch(stage)
		stage.energy = stage.progress.max_energy
		check(bar.use(5).is_empty(), "Dùng Thoát Thố")
		run_for(stage, 1.0)
		check_beats(report, 5, 1, "Thoát Thố")
		check(report.hurt.max() == 0, "Thoát Thố không gây sát thương")
		near(stage.targets[1].move_factor(), 0.60 if choice == "a" else 0.70, "Thoát Thố làm chậm", 0.01)
		check((stage.targets[2].slow_left > 0.0) == (choice == "a"), "Chỉ Đàn đông tới được quái ở xa")
		near(stage.combat.lent_stat("dodge", stage.progress), minf(before + 0.30, Rules.limits.dodge), "Né của Thoát Thố", 0.0001)
		near(bar.state(5).active_total, 4.5 if choice == "b" else 3.0, "Thời gian của Thoát Thố", 0.01)
		run_for(stage, 2.8)
		check(report.ends.is_empty() == (choice == "b"), "Chỉ Bóng thỏ kéo dài hơn 3 giây")
		run_for(stage, 1.5)
		near(stage.combat.lent_stat("dodge", stage.progress), before, "Hết thỏ thì hết né", 0.0001)
		check(report.starts == [5] and report.ends == [5], "Thoát Thố có đủ tín hiệu")
		stage.free()
	var ring: Array = [Vector2.ZERO]
	for i in 8: ring.append(Vector2.from_angle(i * 0.75) * 80)
	ring.append(Vector2(300, 0))
	for choice: String in ["", "a", "b"]:
		var stage := arena(Classes.MEGUMI, ring, {} if choice.is_empty() else {"max_elephant": choice})
		var drop := perform(stage, 6)
		check_beats(drop, 6, 1, "Mãn Tượng")
		check(count_hurt(drop) == (8 if choice == "a" else 6) and drop.blows.max() == 1, "Số quái trúng Mãn Tượng, nhánh '%s': %s" % [choice, drop.hurt])
		near(drop.hurt[0], plain(stage, 6, 1.0 + stage.progress.class_stat("summon_mob_bonus", 0.0)), "Sát thương Mãn Tượng")
		stage.free()
		stage = arena(Classes.MEGUMI, [Vector2.ZERO, Vector2(60, 0)], {} if choice.is_empty() else {"max_elephant": choice})
		perform_loose(stage, 6)
		near(ground_gap(stage, stage.targets[1], stage.targets[1].home), 110.0, "Mãn Tượng đẩy quái", 6.0)
		check((stage.targets[1].slow_left > 0.0) == (choice == "b"), "Chỉ Nước xiết làm chậm")
		stage.free()
	check_spared(Classes.MEGUMI, [5, 6])
	check_interruptions(Classes.MEGUMI)
	check_old_techniques()
	print("OK: Megumi's rabbits, elephant and branches, and his ritual and domain on the bar")

# The ritual sits in slot 7 and the domain in slot 8, with the rules they had.
func check_old_techniques() -> void:
	var stage := arena(Classes.MEGUMI, [Vector2.ZERO])
	var bar := SkillBar.new(stage)
	var farm := stage.megumi
	var domain := stage.progress.domain
	run_for(stage, TICK)
	check(bar.code(5) == farm.RABBIT and bar.code(6) == farm.ELEPHANT and bar.code(7) == farm.RITUAL and bar.code(8) == farm.DOMAIN and bar.code(3) == 3, "Ô của Megumi trỏ đúng chiêu")
	var ritual := bar.state(7)
	check(ritual.is_learned and ritual.energy_cost == 80 and ritual.cooldown_total == 180.0, "Ma Hư La giữ CE và hồi chiêu")
	stage.progress.forest_complete = false
	check(not bar.state(7).lock_reason.is_empty(), "Ma Hư La vẫn chờ Rừng trúc")
	stage.progress.forest_complete = true
	stage.energy = 90.0
	check(bar.use(7).is_empty() and farm.ritual_left > 0.0 and stage.energy < 11.0, "Ô 7 gọi Ma Hư La")
	check(bar.state(7).active_left > 0.0 and bar.state(7).cooldown_left > 0.0, "Ô 7 cho biết Ma Hư La đang có mặt")
	check(bar.state(8).lock_reason == "Cần 40 mảnh" and bar.use(8) == "Cần 40 mảnh", "Lãnh địa báo điều kiện: " + bar.state(8).lock_reason)
	stage.progress.level = 39
	check(bar.state(8).lock_reason == "Cần cấp 40", "Lãnh địa báo cấp")
	stage.progress.level = 60
	domain.unlocked = true
	run_for(stage, 2.0)
	stage.energy = 49.0
	check(bar.use(8) == "Chưa đủ chú lực", "Lãnh địa thiếu CE")
	stage.energy = 60.0
	check(bar.state(8).energy_cost == 50 and bar.state(8).cooldown_total == 180.0 and bar.use(8).is_empty(), "Ô 8 mở Lãnh địa")
	run_for(stage, 1.5)
	check(bar.state(8).active_left > 0.0 and bar.state(8).cooldown_left > 170.0, "Ô 8 cho biết Lãnh địa đang mở")
	stage.free()

# Slot 8 holds the strongest skill until a learned domain is ready, and again while that is on cooldown.
# This bar is not the one of the stage, so it works before the stage runs the domain. check_player_domain.gd has the rest.
func check_shared_slot(class_id: StringName) -> void:
	var stage := arena(class_id, [Vector2.ZERO])
	run_for(stage, TICK)
	var bar := SkillBar.new(stage)
	var domain := bar.class_domain
	var id: String = SKILLS[class_id][3]
	stage.progress.domain.unlocked = true
	stage.energy = 60.0
	check(bar.state(8).id == id, "%s: ô 8 đổi sang Lãnh địa khi sân chưa chạy Lãnh địa" % class_id)
	domain.advance(0.0)
	check(bar.state(8).id == "domain" and bar.state(8).blocked_reason.is_empty() and bar.skill_state(8).id == id, "%s: Lãnh địa sẵn sàng phải vào ô 8" % class_id)
	stage.energy = 40.0
	check(bar.use(8) == "Chưa đủ chú lực" and stage.energy == 40.0, "%s: thiếu CE cho Lãnh địa thì không tiêu cho chiêu lớn" % class_id)
	domain.cooldown = 100.0
	var state := bar.state(8)
	check(state.id == id and state.energy_cost == COSTS[3] and state.blocked_reason.is_empty() and state.domain_cooldown == 100.0, "%s: Lãnh địa đang hồi thì ô 8 là chiêu lớn" % class_id)
	stage.progress.lessons.levels.erase(id)
	stage.progress.level = 45
	stage.combat.tick(0.0, stage.progress)
	check(bar.use(8) == "Lãnh địa hồi 100 giây  ·  %s: cần cấp 50" % state.title, "%s: báo cả hai điều kiện: %s" % [class_id, bar.state(8).blocked_reason])
	stage.progress.domain.unlocked = false
	check(bar.use(8) == "Cần cấp 50", "%s: chưa học Lãnh địa thì ô 8 như cũ" % class_id)
	stage.free()

# Auto uses every new skill when it is worth it and still finds energy for the others.
func check_auto(class_id: StringName) -> void:
	var offsets: Array = [Vector2.ZERO, Vector2(50, 0), Vector2(0, 60), Vector2(-50, 40)]
	var stage := arena(class_id, offsets, {}, 3)
	run_for(stage, TICK)
	var used: Dictionary[int, int] = {}
	stage.combat.skill_started.connect(func(slot: int, _at: Vector2, _radius: float) -> void: used[slot] = used.get(slot, 0) + 1)
	var before := stage.progress.lessons.mastery.duplicate()
	stage.toggle_auto()
	for i in 130:
		# A crowd first, then one enemy left for the skills that strike a single target.
		if i == 90:
			for target: Target in stage.targets.slice(1): target.hp = 0
			stage.energy = stage.progress.max_energy
		# Weak enough for the defensive skills, and Nobara keeps finding someone next to her.
		stage.life = roundi(stage.max_life * 0.55)
		stage.combat.shield = 0
		if class_id == Classes.NOBARA and i % 10 == 0: stage.hero.position = stage.targets[0].position + Vector2(40, 0)
		run_for(stage, 1.0)
	check(stage.auto_enabled, "Auto vẫn chạy")
	for i in SKILLS[class_id].size(): check(used.get(5 + i, 0) > 0, "Auto dùng ô %d: %s" % [5 + i, used])
	for slot in range(1, 5):
		var id := String(stage.combat.profile.skill_slots[slot])
		check(stage.progress.lessons.mastery.get(id, 0) > before.get(id, 0) or stage.progress.lessons.level_for(id) > 3, "Auto vẫn dùng %s" % id)
	stage.free()
