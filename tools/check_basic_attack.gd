extends SceneTree

# Levels of the basic attack for every class: damage, speed, mastery, Auto and saves.
# godot --headless --script res://tools/check_basic_attack.gd
# Add -- --only=rules for the numbers and saves alone, or -- --class=brawler to run one class.
# Loading the campus before the scripts it shares lets Godot free them all on exit.
const CAMPUS := preload("res://world/campus.tscn")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Combat := preload("res://world/combat/campus_combat.gd")
const Target := preload("res://world/combat/combat_target.gd")
const Progress := HuntSave.Progress
const Classes := Progress.Classes
const Lessons := Progress.Lessons
const Growth := Progress.GROWTH
const Rules := Progress.BUILDS
const TICK := 1.0 / 60.0
const FARM := 28
const HUGE := 1 << 30
const COMBO := 3
const COMPLETE := Progress.Tutorial.Progress.COMPLETE

var test_dir := "user://basic_attack_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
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
		push_error("check_basic_attack: " + note)
	return condition

func near(actual: float, expected: float, note: String, slack := 1.0) -> void:
	check(absf(actual - expected) <= slack, "%s: %s, cần %s" % [note, actual, expected])

func finish() -> void:
	finished = true
	if DirAccess.dir_exists_absolute(test_dir):
		for file_name in DirAccess.get_files_at(test_dir): DirAccess.remove_absolute(test_dir + "/" + file_name)
		DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: basic attack")
	quit(int(failures > 0))

func run() -> void:
	started = true
	DirAccess.make_dir_absolute(test_dir)
	var only := ""
	var picked := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="): only = argument.trim_prefix("--only=")
		if argument.begins_with("--class="): picked = argument.trim_prefix("--class=")
	for class_id: StringName in Classes.PROFILES:
		if picked not in ["", String(class_id)]: continue
		check_entry(class_id)
		check_levels(class_id)
		check_blow(class_id)
		check_saves(class_id)
		check_old_saves(class_id)
		if only != "rules":
			check_swings(class_id)
			check_pace(class_id)
			check_skills(class_id)
			check_points(class_id)
			check_level_up(class_id)
			check_auto(class_id)
		print("OK: basic attack of ", class_id)
	finish()

func new_path() -> String:
	_serial += 1
	return test_dir + "/save_%d.cfg" % _serial

# The basic attack stays outside everything that lists skills.
func check_entry(class_id: StringName) -> void:
	var profile: Resource = Classes.profile(class_id)
	var progress := Progress.new(class_id)
	var lessons := progress.lessons
	var id := String(profile.skill_slots[0])
	check(lessons.is_basic(id) and lessons.basic.id == id, "Mã đánh thường của %s" % class_id)
	check(not lessons.book.has(id) and lessons.levels.is_empty() and not progress.quests.counts.has(id), "Đánh thường không nằm trong sách chiêu")
	for field: String in ["title", "note", "effect"]: check(not String(lessons.lesson_for(id)[field]).is_empty(), "Thiếu %s của %s" % [field, id])
	check(lessons.is_learned(id) and lessons.level_for(id) == 1 and lessons.points_for(id) == 0, "Đánh thường có sẵn ở cấp 1")
	check(lessons.lock_reason(0, id).is_empty() and not lessons.can_learn(4, id, 80), "Đánh thường không khóa và không cần học")
	check(lessons.learn(4, id, func() -> Error: return OK, 80) == ERR_UNAVAILABLE and lessons.level_for(id) == 1, "Không học lại đánh thường")
	lessons.basic_level = Lessons.MAX_LEVEL
	check(progress.branch_options(id).is_empty() and progress.choose_branch(id, "a", func() -> Error: return OK) == ERR_UNAVAILABLE, "Đánh thường không có nhánh")
	check(profile.energy_cost(0, 10) == 0 and Combat.new(profile).cooldown_duration(0, progress) == 0.0, "Đánh thường không tốn CE và không hồi chiêu")
	for skill: String in lessons.book:
		check(not lessons.is_basic(skill) and lessons.lesson_for(skill) == lessons.book[skill], "Tên của %s" % skill)
		check(not lessons.is_learned(skill) and lessons.level_for(skill) == 0, "%s không được mở theo đánh thường" % skill)

# Level 1 is the game as it was. Every later level is stronger and faster, also at the speed limit.
func check_levels(class_id: StringName) -> void:
	var progress := Progress.new(class_id)
	var lessons := progress.lessons
	var id := String(lessons.basic.id)
	check(lessons.basic_damage() == 1.0 and lessons.basic_speed() == 1.0, "Cấp 1 giữ nguyên số cũ")
	near(progress.stat("attack_speed"), progress.class_stat("attack_speed"), "Tốc đánh cấp 1", 0.0001)
	var others := {}
	for stat: String in ["physical_attack", "curse_attack", "crit", "crit_damage", "cooldown", "move_speed", "dodge", "energy_regen"]: others[stat] = progress.stat(stat)
	for agility in [0, 160]:
		progress.allocated.assign({"agility": agility} if agility > 0 else {})
		progress.gear.affixes["wraps"] = {"attack_speed": 1.0 if agility > 0 else 0.0}
		progress.gear.equipped["hands"] = "wraps"
		var last := 0.0
		for rank in range(1, Lessons.MAX_LEVEL + 1):
			lessons.basic_level = rank
			check(progress.stat("attack_speed") > last, "Cấp %d phải nhanh hơn" % rank)
			last = progress.stat("attack_speed")
			if agility > 0: near(last, Rules.limits["attack_speed"] * Growth.basic_speed(rank), "Giới hạn tốc đánh ở cấp %d" % rank, 0.0001)
	progress = Progress.new(class_id)
	lessons = progress.lessons
	for rank in range(1, Lessons.MAX_LEVEL):
		var goal := lessons.mastery_needed(id)
		check(goal > 0 and (rank == 1 or goal > Growth.mastery_needed(lessons.basic.bar, rank - 1)), "Mốc cấp %d" % rank)
		var before := Vector2(lessons.basic_damage(), lessons.basic_speed())
		lessons.basic_points = goal - 2
		check(not lessons.practice(id) and lessons.points_for(id) == goal - 1, "Thiếu một điểm chưa lên cấp")
		check(lessons.practice(id) and lessons.level_for(id) == rank + 1 and lessons.points_for(id) == 0, "Đủ điểm lên cấp %d" % (rank + 1))
		check(lessons.basic_damage() > before.x and lessons.basic_speed() > before.y, "Cấp %d mạnh và nhanh hơn" % (rank + 1))
	check(lessons.mastery_needed(id) == 0 and not lessons.practice(id) and lessons.level_for(id) == 10 and lessons.points_for(id) == 0, "Dừng ở cấp 10")
	check(lessons.levels.is_empty() and lessons.mastery.is_empty(), "Thành thục đánh thường không lẫn vào chiêu")
	for stat: String in others: check(progress.stat(stat) == others[stat], "%s không đổi theo cấp đánh thường" % stat)

# The shared rules alone, without a scene.
func check_blow(class_id: StringName) -> void:
	var progress := Progress.new(class_id)
	var combat := Combat.new(Classes.profile(class_id))
	progress.gear.affixes["wraps"] = {"crit": -1.0}
	progress.gear.equipped["hands"] = "wraps"
	var target := Target.new()
	target.max_hp = HUGE
	var blow := func(basic: bool) -> int:
		target.hp = HUGE
		combat.land(target, 1000.0, 0.5, 1.0, progress, 0.0, basic)
		return HUGE - target.hp
	target.level = 1
	var usual: int = blow.call(false)
	check(not combat.take_basic_hit(), "Chiêu không tính là đánh thường")
	check(usual == combat.outgoing(1000.0, 0.5, 1.0, target, progress) and blow.call(true) == usual, "Cấp 1 gây đúng sát thương cũ")
	# Two victims of one swing still make one point.
	blow.call(true)
	check(combat.take_basic_hit() and not combat.take_basic_hit(), "Một cú vung chỉ tính một lần")
	progress.lessons.basic_level = 10
	near(blow.call(true), usual * Growth.basic_damage(10), "Sát thương cấp 10")
	combat.take_basic_hit()
	check(blow.call(false) == usual and not combat.take_basic_hit(), "Chiêu không mạnh theo đánh thường")
	target.hp = 0
	combat.land(target, 1000.0, 0.5, 1.0, progress, 0.0, true)
	check(not combat.take_basic_hit(), "Đánh vào xác không tính")
	target.level = 0
	blow.call(true)
	check(not combat.take_basic_hit(), "Người rơm không tính")
	target.free()
	var post: Node2D = load("res://world/zones/campus/training_post.gd").new()
	var shown: Array[int] = []
	post.damaged.connect(func(amount: int, _critical: bool): shown.append(amount))
	for i in 5: post.take_hit(400_000_000)
	check(post.hp > 0 and shown == [400_000_000, 400_000_000, 400_000_000, 400_000_000, 400_000_000], "Người rơm không gục và hiện đủ sát thương")
	post.free()
	check(combat.strength(0, 1) == "100%" and combat.strength(0, 10) == "%d%%" % roundi(Growth.basic_damage(10) * 100), "Chữ sát thương cho bảng Kỹ năng")

func check_saves(class_id: StringName) -> void:
	var path := new_path()
	var save := HuntSave.new(path, class_id)
	var lessons := save.progress.lessons
	var id := String(lessons.basic.id)
	save.progress.level = 60
	save.progress.earned_points = 59 * Growth.points_per_level
	lessons.levels.assign({String(lessons.book.keys()[0]): 4})
	lessons.mastery.assign({String(lessons.book.keys()[0]): 9})
	lessons.basic_level = 6
	lessons.basic_points = 321
	check(save.checkpoint() == OK, "Lưu cấp đánh thường")
	var again := HuntSave.new(path, class_id)
	check(again.load_error == OK and again.progress.lessons.snapshot() == lessons.snapshot(), "Đọc lại đúng cấp và điểm")
	check(again.progress.lessons.level_for(id) == 6 and again.progress.lessons.points_for(id) == 321, "Cấp 6 với 321 điểm")
	# A save written before this feature has every other entry and must keep them all.
	var config := ConfigFile.new()
	config.load(path)
	var data: Dictionary = config.get_value(HuntSave.SECTION, "lessons")
	data.erase("basic")
	config.set_value(HuntSave.SECTION, "lessons", data)
	config.save(path)
	again = HuntSave.new(path, class_id)
	check(again.load_error == OK and again.progress.level == 60 and again.progress.lessons.level_for(id) == 1 and again.progress.lessons.points_for(id) == 0, "Save chưa có đánh thường bắt đầu ở cấp 1")
	check(again.progress.lessons.levels == lessons.levels and again.progress.lessons.mastery == lessons.mastery, "Save cũ giữ cấp và điểm của chiêu")
	check(again.checkpoint() == OK and HuntSave.new(path, class_id).load_error == OK, "Lưu lại save cũ")
	# A bar that a later version makes shorter stays just below full.
	var reader := Lessons.new(class_id)
	check(reader.restore({"levels": {}, "mastery": {}, "basic": {"level": 1, "points": HUGE}}, 60, 4) and reader.basic_points == reader.mastery_needed(id) - 1, "Điểm vượt mốc dừng sát mốc")
	check(reader.restore({"levels": {}, "mastery": {}, "basic": {"level": 10, "points": 0}}, 60, 4) and reader.basic_level == 10, "Đọc cấp 10")
	var before := reader.snapshot()
	for bad: Variant in [null, 3, "basic", [], {}, {"level": 2}, {"points": 2}, {"level": 0, "points": 0}, {"level": 11, "points": 0}, {"level": -1, "points": 0},
			{"level": 2.0, "points": 0}, {"level": "2", "points": 0}, {"level": 2, "points": -1}, {"level": 2, "points": 1.5}, {"level": 2, "points": null}, {"level": 10, "points": 1}]:
		check(not reader.restore({"levels": {}, "mastery": {}, "basic": bad}, 60, 4) and reader.snapshot() == before, "Phải từ chối %s" % [bad])
	# Nor may the attack hide among the skills.
	check(not reader.restore({"levels": {id: 1}, "mastery": {}}, 60, 4) and not reader.restore([id], 60, 4), "Đánh thường không phải chiêu đã học")
	data["basic"] = {"level": 99, "points": 0}
	config.set_value(HuntSave.SECTION, "lessons", data)
	config.save(path)
	check(HuntSave.new(path, class_id).load_error == ERR_INVALID_DATA, "Save sai cấp đánh thường bị từ chối")

# Both formats that kept a purse of points. The attack takes none of them.
func check_old_saves(class_id: StringName) -> void:
	var book: Dictionary = Lessons.BOOKS[class_id]
	var first := String(book.keys()[0])
	for data: Variant in [[first], {"earned": 40, "levels": {first: 3}}, {"earned": 9000, "levels": {}}]:
		var lessons := Lessons.new(class_id)
		lessons.basic_level = 7
		lessons.basic_points = 5
		check(lessons.restore(data, 60, 4), "Đọc dạng cũ %s" % [data])
		check(lessons.basic_level == 1 and lessons.basic_points == 0 and not lessons.levels.has(lessons.basic.id) and not lessons.mastery.has(lessons.basic.id), "Dạng cũ vào cấp 1")
		var spent := Lessons._legacy_spent(lessons.levels)
		var earned: int = data.earned if data is Dictionary else Lessons._legacy_total(60) + 1
		var full := lessons.levels.values().all(func(rank: int) -> bool: return rank == Lessons.MAX_LEVEL)
		var cheapest: int = lessons.levels.values().min()
		check(full or (earned >= spent and earned - spent < cheapest), "Điểm cũ phải dồn hết vào chiêu: %d / %d" % [spent, earned])
	var plain := HuntSave.new(new_path(), class_id)
	check(plain.progress.lessons.basic_level == 1, "Nhân vật mới ở cấp 1")

func create_stage(class_id: StringName, path := new_path()) -> CampusGame:
	var stage: CampusGame = CAMPUS.instantiate()
	stage.class_id = class_id
	stage.save_path = path
	root.add_child(stage)
	stage.set_physics_process(false)
	var progress := stage.progress
	progress.level = 60
	progress.earned_points = 59 * Growth.points_per_level
	progress.tutorial.progress = COMPLETE
	progress.forest_complete = true
	progress.story.chapter = progress.story.chapters.size() - 1
	progress.story.step = stage.Story.Step.COMPLETE
	progress.s05.restore({"step": progress.s05.Step.COMPLETE, "clues": progress.s05.ALL_CLUES, "identified": true}, true)
	return stage

# Curses that stand still at ground offsets from the first one, which is locked. Every blow has the same size.
func arena(class_id: StringName, offsets: Array, rank := 1, luck := {}) -> CampusGame:
	var stage := create_stage(class_id)
	var progress := stage.progress
	for id: String in progress.lessons.book: progress.lessons.levels[id] = 3
	progress.lessons.basic_level = rank
	progress.domain.unlocked = true
	progress.gear.affixes["wraps"] = {"crit": -1.0}.merged(luck)
	progress.gear.equipped["hands"] = "wraps"
	stage.sync_equipment_stats()
	stage.life = stage.max_life
	stage.energy = progress.max_energy
	stage.map_index = FARM
	stage.load_ground()
	stage.safe_time = INF
	var chosen: Array = stage.targets.filter(func(target: Target) -> bool: return target.hp > 0 and not target.boss).slice(0, offsets.size())
	for i in chosen.size():
		var curse: Target = chosen[i]
		curse.level = stage.level
		curse.max_hp = HUGE
		curse.hp = HUGE
		curse.guards = Vector2.ZERO
		curse.home = stage.yard.get_center() + offsets[i] * stage.PROJECT
		curse.position = curse.home
	stage.targets = chosen
	stage.movement.ground.bodies = chosen
	if stage.megumi: stage.megumi.posts.assign(chosen)
	stage.hero.position = stage.yard.get_center() - Vector2(stage.hero.STRIKE_GAP, 0)
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.combat.rng.seed = 11
	return stage

func run_for(stage: CampusGame, seconds: float, step := TICK) -> void:
	for i in roundi(seconds / step):
		for target: Target in stage.targets:
			if target.level > 0: target.position = target.home
		stage.advance(step)

# One basic attack from the key press to the end of the pose.
func swing(stage: CampusGame) -> int:
	var before: int = stage.targets[0].hp
	stage.cast(0)
	run_for(stage, 1.0)
	return before - stage.targets[0].hp

# How far the pose is from the moment of the blow, in seconds of the pose.
func contact_gap(stage: CampusGame) -> float:
	if stage.megumi: return stage.megumi.impact_of(0) - stage.megumi.cast_age
	return stage.arts.elapsed - stage.arts.impact_time() if stage.arts else stage.hero.elapsed - stage.hero.impact_time()

# The three blows of the combo at every level, against the rules without any level.
func check_swings(class_id: StringName) -> void:
	var stage := arena(class_id, [Vector2.ZERO])
	var progress := stage.progress
	var gaps: Array[float] = []
	stage.targets[0].damaged.connect(func(_amount: int, _critical: bool) -> void: gaps.append(contact_gap(stage)))
	var usual: Array[int] = []
	for action in COMBO: usual.append(stage.combat.outgoing(stage.combat.profile.action_damage[action], progress.class_stat("basic_curse", 0.0), 1.0, stage.targets[0], progress))
	usual.sort()
	var last := 0
	for rank in range(1, Lessons.MAX_LEVEL + 1):
		progress.lessons.basic_level = rank
		var dealt: Array[int] = []
		run_for(stage, 2.0)
		while dealt.size() < COMBO:
			stage.combat.reset_chain()
			# Keep the combo going without the bonus of a chain.
			var before: int = stage.targets[0].hp
			stage.cast(0)
			while stage.acting: run_for(stage, TICK)
			run_for(stage, 0.1)
			dealt.append(before - stage.targets[0].hp)
		dealt.sort()
		for i in COMBO: near(dealt[i], usual[i] * Growth.basic_damage(rank), "Cú %d ở cấp %d" % [i, rank])
		if rank == 1: check(dealt == usual, "Cấp 1 giữ nguyên sát thương: %s, cần %s" % [dealt, usual])
		var total: int = dealt.reduce(func(sum: int, value: int) -> int: return sum + value, 0)
		check(total > last, "Cấp %d phải mạnh hơn" % rank)
		last = total
	var step := TICK * progress.stat("attack_speed")
	check(gaps.size() == COMBO * Lessons.MAX_LEVEL and gaps.all(func(gap: float) -> bool: return gap >= -0.0001 and gap <= step + 0.0001), "Sát thương phải khớp khung chạm: %s" % [gaps])
	stage.free()

# Time of four combos while the attack button is held. Short steps keep the frame rate from hiding a small gain.
func check_pace(class_id: StringName) -> void:
	const SWINGS := 12
	var step := TICK / 4
	var stage := arena(class_id, [Vector2.ZERO])
	var ticks: Array[int] = []
	var seconds: Array[float] = []
	var clock: Array[int] = [0]
	stage.targets[0].damaged.connect(func(_amount: int, _critical: bool) -> void: ticks.append(clock[0]))
	for rank in range(1, Lessons.MAX_LEVEL + 1):
		stage.progress.lessons.basic_level = rank
		ticks.clear()
		clock[0] = 0
		while ticks.size() <= SWINGS and clock[0] < 10000:
			clock[0] += 1
			stage.targets[0].position = stage.targets[0].home
			stage.cast(0)
			stage.advance(step)
		if check(ticks.size() > SWINGS, "Đánh liên tục ở cấp %d" % rank): seconds.append((ticks[SWINGS] - ticks[0]) * step)
	for i in range(1, seconds.size()): check(seconds[i] < seconds[i - 1], "Cấp %d phải đánh nhanh hơn: %s" % [i + 1, seconds])
	near(seconds[0] / seconds.back(), Growth.basic_speed(10), "Tốc đánh thật ở cấp 10", 0.03)
	stage.free()

# Slots 1–8 one after another, with neighbours close by, so shares, echoes, bites and follow-ups take part.
func check_skills(class_id: StringName) -> void:
	var results := {1: [], 10: []}
	for rank: int in results:
		var stage := arena(class_id, [Vector2.ZERO, Vector2(60, 0), Vector2(0, 70)], rank)
		var hurt: Array[int] = [0, 0, 0]
		for i in 3: stage.targets[i].damaged.connect(func(amount: int, _critical: bool) -> void: hurt[i] += amount)
		run_for(stage, TICK)
		for slot in range(1, Combat.Profile.SKILL_COUNT + 1):
			hurt.fill(0)
			stage.energy = stage.progress.max_energy
			var reason: String = stage.skills.use(slot)
			check(reason.is_empty(), "Ô %d không dùng được: %s" % [slot, reason])
			run_for(stage, 3.0)
			results[rank].append(hurt.duplicate())
		check(stage.progress.lessons.basic_points == 0, "Chiêu không được cộng điểm đánh thường")
		stage.free()
	check(results[1] == results[10], "Chiêu đổi theo cấp đánh thường: %s" % results)
	check(results[1].filter(func(row: Array) -> bool: return row.max() > 0).size() >= 6, "Chiêu phải trúng thì mới so được: %s" % [results[1]])

func check_points(class_id: StringName) -> void:
	# Every blow brings a second one, which must not count again.
	var stage := arena(class_id, [Vector2.ZERO, Vector2(50, 0)], 1, {"extra_hit_chance": 1.0})
	var lessons := stage.progress.lessons
	var id := String(lessons.basic.id)
	for i in 4: check(swing(stage) > 0 and lessons.points_for(id) == i + 1, "Cú trúng thứ %d được đúng một điểm: %d" % [i + 1, lessons.points_for(id)])
	check(lessons.mastery.is_empty() and lessons.levels.size() == lessons.book.size() and not lessons.levels.has(id), "Điểm không lẫn vào chiêu")
	check(stage.exp_save_in > 0.0, "Điểm lẻ chờ lưu cùng EXP")
	# The victim is gone before the blow and nobody else is there.
	stage.cast(0)
	stage.advance(TICK)
	for target: Target in stage.targets: target.hp = 0
	for i in 60: stage.advance(TICK)
	check(lessons.points_for(id) == 4, "Đánh trượt không được điểm")
	# Something without a level on an ordinary map.
	var object: Target = stage.targets[0]
	object.hp = HUGE
	object.level = 0
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.hero.position = object.position - Vector2(stage.hero.STRIKE_GAP, 0)
	check(swing(stage) > 0 and lessons.points_for(id) == 4, "Vật không có cấp không cho điểm")
	stage.free()
	stage = create_stage(class_id)
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.hero.position = stage.targets[0].position - Vector2(stage.hero.STRIKE_GAP, 0)
	check(stage.map_index == 0 and swing(stage) > 0 and stage.progress.lessons.basic_points == 0, "Người rơm ở sân trường không cho điểm")
	stage.free()

func check_level_up(class_id: StringName) -> void:
	var stage := arena(class_id, [Vector2.ZERO])
	var lessons := stage.progress.lessons
	var id := String(lessons.basic.id)
	for rank in [1, Rules.branch_level - 1, Lessons.MAX_LEVEL - 1]:
		lessons.basic_level = rank
		lessons.basic_points = lessons.mastery_needed(id) - 1
		stage.hud.shop.message = ""
		swing(stage)
		check(lessons.level_for(id) == rank + 1 and lessons.points_for(id) == 0, "Đòn đủ điểm nâng lên cấp %d" % (rank + 1))
		check(stage.hud.shop.message == "%s lên cấp %d" % [lessons.basic.title, rank + 1], "Báo lên cấp: " + stage.hud.shop.message)
		var file := ConfigFile.new()
		check(file.load(stage.save_path) == OK and file.get_value(HuntSave.SECTION, "lessons").basic == {"level": rank + 1, "points": 0}, "Lên cấp thì lưu ngay")
	swing(stage)
	check(lessons.level_for(id) == Lessons.MAX_LEVEL and lessons.points_for(id) == 0, "Cấp 10 không cộng thêm")
	stage.free()

# Auto earns no more than one point for each moment a basic blow lands.
func check_auto(class_id: StringName) -> void:
	var stage := arena(class_id, [Vector2.ZERO, Vector2(50, 0), Vector2(0, 60)])
	var lessons := stage.progress.lessons
	stage.toggle_auto()
	run_for(stage, 20.0)
	var most := 20.0 * stage.progress.stat("attack_speed") / 0.3
	check(stage.auto_enabled and lessons.basic_points > 3 and lessons.basic_points < most, "Auto tập đánh thường: %d điểm" % lessons.basic_points)
	stage.free()
