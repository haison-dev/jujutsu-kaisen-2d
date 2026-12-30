extends SceneTree

# Nobara and Panda: rules, training, moves, passives, branches, gear, zones, falls, saves and Auto.
# godot --headless --script res://tools/check_classes.gd
# Add -- --only=rules, --only=moves or --only=auto to run one part.
# Loading the campus before the scripts it shares lets Godot free them all on exit.
const CAMPUS := preload("res://world/campus.tscn")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Accounts := preload("res://world/accounts/local_accounts.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Progress := HuntSave.Progress
const Classes := Progress.Classes
const Rules := Progress.BUILDS
const Gear := Progress.Gear
const Target := preload("res://world/combat/combat_target.gd")
const Loadout := preload("res://tools/combat_loadout.gd")
const GearPreview := preload("res://characters/figure/fighter.gd")
const TICK := 1.0 / 60.0
const NEW: Array[StringName] = [Classes.NOBARA, Classes.PANDA]
const FARM := 28
const HUGE := 1 << 30
# One chapter with many curses, one with a hard boss and the last one.
const CHAPTERS := ["s07", "s12", "s17", "s19"]

var test_dir := "user://classes_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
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
		push_error("check_classes: " + note)
	return condition

func near(actual: float, expected: float, note: String, slack := 1.0) -> void:
	check(absf(actual - expected) <= slack, "%s: %s, cần %s" % [note, actual, expected])

func finish() -> void:
	finished = true
	remove_folder(test_dir)
	if failures == 0: print("OK: classes")
	quit(int(failures > 0))

func remove_folder(path: String) -> void:
	for folder in DirAccess.get_directories_at(path): remove_folder(path + "/" + folder)
	for file in DirAccess.get_files_at(path): DirAccess.remove_absolute(path + "/" + file)
	DirAccess.remove_absolute(path)

func run() -> void:
	started = true
	DirAccess.make_dir_absolute(test_dir)
	var only := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="): only = argument.trim_prefix("--only=")
	if only in ["", "rules"]:
		check_rules()
		check_accounts()
		check_gear()
		for id in NEW: check_training(id)
	if only in ["", "moves"]:
		check_nobara()
		check_panda()
		check_boost()
		check_reflect()
		for id in NEW:
			check_input(id)
			check_interruptions(id)
			check_reload(id)
	if only in ["", "auto"]:
		for id in NEW:
			check_forest(id)
			for chapter in CHAPTERS: check_chapter(id, chapter)
	finish()

func new_path() -> String:
	_serial += 1
	return test_dir + "/save_%d.cfg" % _serial

func create_stage(class_id: StringName, path := new_path()) -> CampusGame:
	var stage: CampusGame = CAMPUS.instantiate()
	stage.class_id = class_id
	stage.save_path = path
	root.add_child(stage)
	stage.set_physics_process(false)
	return stage

# Past the story, with every skill learned.
func prepare(stage: CampusGame, level := 60, rank := 5) -> void:
	var progress := stage.progress
	progress.level = level
	progress.earned_points = (level - 1) * progress.GROWTH.points_per_level
	progress.tutorial.progress = Progress.Tutorial.Progress.COMPLETE
	progress.forest_complete = true
	progress.story.chapter = progress.story.chapters.size() - 1
	progress.story.step = stage.Story.Step.COMPLETE
	progress.s05.restore({"step": progress.s05.Step.COMPLETE, "clues": progress.s05.ALL_CLUES, "identified": true}, true)
	for id: String in progress.lessons.book: progress.lessons.levels[id] = rank
	stage.sync_equipment_stats()
	stage.life = stage.max_life
	stage.energy = progress.max_energy

# Curses that stand still around one spot. The first one is locked.
func arena(class_id: StringName, offsets: Array, boss := false) -> CampusGame:
	var stage := create_stage(class_id)
	prepare(stage)
	stage.map_index = stage.SHRINE if boss else FARM
	stage.load_ground()
	stage.safe_time = INF
	var center := stage.yard.get_center()
	var chosen: Array = []
	for target: Target in stage.targets:
		if target.hp > 0 and target.boss == boss and chosen.size() < offsets.size(): chosen.append(target)
	check(chosen.size() == offsets.size(), "Đủ mục tiêu thử")
	for i in chosen.size():
		var curse: Target = chosen[i]
		curse.level = stage.level
		curse.max_hp = HUGE
		curse.hp = HUGE
		curse.guards = Vector2.ZERO
		curse.home = center + offsets[i]
		curse.position = curse.home
	stage.targets = chosen
	stage.movement.ground.bodies = chosen
	stage.hero.position = center + Vector2(-300, 0)
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.combat.rng.seed = 11
	return stage

func hold(stage: CampusGame, homes := true) -> void:
	if not homes: return
	for target: Target in stage.targets: target.position = target.home

# Runs one attack to its end and returns the damage each target took.
func perform(stage: CampusGame, slot: int, limit := 3.0) -> Array[int]:
	var before := stage.targets.map(func(target: Target) -> int: return target.hp)
	stage.energy = stage.progress.max_energy
	stage.hero.cooldowns.fill(0.0)
	stage.cast(slot)
	var time := 0.0
	while time < limit and (time < 0.05 or stage.acting or stage.strike.pending >= 0):
		hold(stage)
		stage.advance(TICK)
		time += TICK
	var result: Array[int] = []
	for i in stage.targets.size(): result.append(before[i] - stage.targets[i].hp)
	return result

func without_luck(stage: CampusGame) -> void:
	# A negative line cancels the base chance, so every hit has the same size.
	stage.progress.gear.affixes["wraps"] = {"crit": -1.0}
	stage.progress.gear.equipped["hands"] = "wraps"

# The plain blow of one action, before any multiplier.
func plain(stage: CampusGame, action: int, multiplier := 1.0, pierce := 0.0, target := 0) -> int:
	var progress := stage.progress
	var profile := stage.combat.profile
	var amount := profile.action_damage[action]
	var weight := progress.class_stat("basic_curse", 0.0)
	if action >= 3:
		amount += progress.lessons.power(profile.skill_slots[action - 2])
		weight = progress.class_stat("skill_curse")
	return stage.combat.outgoing(amount, weight, multiplier, stage.targets[target], progress, pierce)

func check_rules() -> void:
	for id in NEW:
		var profile = Classes.profile(id)
		check(profile.validation_error().is_empty(), "%s: %s" % [id, profile.validation_error()])
		check(profile.class_id == id and Classes.NAMES.has(id), "Hồ sơ và tên của %s" % id)
		var book: Dictionary = Progress.Lessons.BOOKS[id]
		check(book.size() == 8 and Progress.GROWTH.validation_error(book.keys()).is_empty(), "Tám chiêu và thành thạo của %s" % id)
		var steps := range(1, 5).map(func(slot: int) -> int: return book[String(profile.skill_slots[slot])].step)
		steps.sort()
		check(steps == [1, 2, 3, 4], "Mỗi chiêu đầu mở ở một bước riêng")
		check(Rules.branches[String(id)].size() == 8, "Tám chiêu có nhánh")
		for slot in range(1, 9):
			var skill := String(profile.skill_slots[slot])
			check(book.has(skill), "Bài học của %s" % skill)
			check(Rules.branches[String(id)][skill].keys() == ["a", "b"], "Hai nhánh của %s" % skill)
			for other: StringName in Classes.PROFILES:
				if other != id: check(skill not in Classes.profile(other).skill_slots, "%s là chiêu riêng" % skill)
			for rank in range(2, Progress.GROWTH.MAX_SKILL_LEVEL + 1):
				check(Progress.Lessons.power_at(skill, rank) > Progress.Lessons.power_at(skill, rank - 1), "%s mạnh hơn ở cấp %d" % [skill, rank])
		var skills: Array = Progress.TRAINING[id]
		check(book[String(skills[0])].step == 1 and book[String(skills[1])].step == 2, "Hai chiêu tập với Gojo")
	near(Progress.new(Classes.NOBARA).stat("crit"), 0.20, "Nội tại chí mạng của Nobara", 0.0001)
	near(Progress.new(Classes.NOBARA).stat("crit_damage"), 2.30, "Nội tại sát thương chí mạng của Nobara", 0.0001)
	var panda := Progress.new(Classes.PANDA)
	panda.allocated = {"vitality": 50}
	near(panda.modifier("physical_attack"), 0.30, "Thể lực tăng công thể thuật của Panda", 0.0001)
	print("OK: profiles, lessons, mastery, branches and passive stats")

func check_accounts() -> void:
	var folder := test_dir + "/accounts"
	var accounts := Accounts.new(folder)
	check(accounts.authenticate("tester_01", "matkhau123", true).is_empty(), "Tạo tài khoản")
	check(accounts.create_character("Người Hỗ Trợ", &"support") == Accounts.BAD_CLASS, "Lớp chưa có bị từ chối")
	check(accounts.create_character("Đinh Hương").is_empty(), "Tạo Yuji")
	check(accounts.create_character("Búa Gỗ", Classes.NOBARA).is_empty(), "Tạo Nobara")
	check(accounts.create_character("Gấu Trúc", Classes.PANDA).is_empty(), "Tạo Panda")
	check(accounts.create_character("Bóng Đêm", Classes.MEGUMI).is_empty(), "Tạo Megumi")
	check(accounts.characters.size() == 4 and not accounts.create_character("Người Thứ Năm", Classes.PANDA).is_empty(), "Tối đa bốn nhân vật")
	var again := Accounts.new(folder)
	check(again.authenticate("tester_01", "matkhau123", false).is_empty(), "Đăng nhập lại")
	var kinds := again.characters.map(func(row) -> StringName: return StringName(row.class_id))
	check(Classes.NOBARA in kinds and Classes.PANDA in kinds, "Giữ lớp sau khi đăng nhập lại")
	print("OK: every class on an account with four slots")

# Each class wears six pieces of every rarity, opens every socket, fills them and finds the same after reopening the save.
func check_gear() -> void:
	var economy := Economy.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for id: StringName in NEW:
		var path := new_path()
		var save := HuntSave.new(path, id)
		var progress := save.progress
		var gear := progress.gear
		progress.level = 80
		progress.earned_points = 79 * progress.GROWTH.points_per_level
		for tier in Gear.RARITIES.size():
			var note := "%s độ hiếm %d: " % [id, tier]
			for slot: String in Gear.SLOTS:
				var kind := Gear.piece_for(slot, tier, id, rng)
				if not check(Gear.valid_id(kind) and Gear.item(kind).slot == slot and Gear.item(kind).tier == tier, note + "thiếu đồ ô " + slot): continue
				var piece := gear.grant(kind, 80, Gear.AFFIXES.roll(slot, tier, rng, "", 0.0, 80))
				check(gear.toggle(piece, progress.level, save.checkpoint) and gear.equipped.get(slot) == piece, note + "không mặc được " + kind)
				while gear.can_drill(piece):
					progress.yen = gear.drill_price(piece)
					if not check(economy.drill_socket(save, piece, 1) == OK and progress.yen == 0, note + "không đục được " + kind): break
				check(gear.socket_count(piece) == Gear.socket_limit(piece), note + "chưa mở hết lỗ " + kind)
				for hole in gear.socket_count(piece):
					var gem: String = Gear.GEMS.make_id(Gear.GEMS.types.keys()[hole], 1)
					progress.inventory[gem] = 1
					check(economy.socket_gem(save, piece, hole, gem) == OK, note + "không khảm được lỗ %d của %s" % [hole, kind])
			check(gear.equipped.size() == Gear.SLOTS.size(), note + "phải mặc đủ sáu ô")
			var loaded := HuntSave.new(path, id)
			if not check(loaded.load_error == OK, note + "không mở lại được save"): continue
			var other := loaded.progress.gear
			check(other.owned == gear.owned and other.equipped == gear.equipped and other.drilled == gear.drilled and other.sockets == gear.sockets \
				and other.bands == gear.bands and loaded.progress.max_life == progress.max_life, note + "mở lại save bị khác")
			for stat: String in ["physical_attack", "curse_attack", "physical_guard", "curse_guard"]:
				check(is_equal_approx(loaded.progress.stat(stat), progress.stat(stat)), note + "chỉ số %s khác sau khi mở lại" % stat)
		# Bosses drop pieces that the class can wear.
		for roll in range(1, 683):
			var drop := economy.gear_drop(gear, [] as Array[String], "boss", roll)
			check(not drop.is_empty() and Gear.supports(drop, id), "Boss rơi món %s không mặc được: %s" % [id, drop])
	print("OK: both classes wear, drill and gem six slots of every rarity")

# Gojo's lesson: the two skills in order, each learned first and landed on the straw dummy.
func check_training(class_id: StringName) -> void:
	var path := new_path()
	var stage := create_stage(class_id, path)
	var progress := stage.progress
	progress.tutorial.accept_training()
	for i in 2:
		var skill := progress.training_skill()
		var slot := progress.profile.skill_slots.find(StringName(skill))
		check(skill == String(Progress.TRAINING[class_id][i]), "Chiêu tập thứ %d" % (i + 1))
		stage.hero.position = stage.constrain(stage.training_post_position + Vector2(-420, 0))
		stage.cast(slot)
		run_for(stage, 0.5)
		check(not stage.acting and progress.training_skill() == skill, "Chưa học thì chưa dùng được %s" % skill)
		check(progress.lessons.learn(progress.lesson_step, skill, stage.save.checkpoint, stage.level) == OK, "Học %s" % skill)
		stage.cast(0)
		run_for(stage, 2.0)
		check(progress.training_skill() == skill, "Đòn thường không tính vào bài tập")
		stage.energy = progress.max_energy
		stage.cast(slot)
		run_for(stage, 3.0)
		check(progress.training_skill() != skill, "%s trúng người rơm" % skill)
	check(progress.tutorial.progress == Progress.Tutorial.Progress.COMPLETE, "%s xong bài tập" % class_id)
	check(HuntSave.new(path, class_id).progress.tutorial.progress == Progress.Tutorial.Progress.COMPLETE, "Bài tập đã lưu")
	stage.free()
	print("OK: training of ", class_id)

func run_for(stage: CampusGame, seconds: float) -> void:
	for i in roundi(seconds / TICK): stage.advance(TICK)

func check_nobara() -> void:
	var stage := arena(Classes.NOBARA, [Vector2.ZERO, Vector2(90, 40), Vector2(-60, -70), Vector2(1100, 0)])
	without_luck(stage)
	var spot := stage.hero.position
	# Basic attacks land from where she stands. The third one leaves a nail.
	for blow in 3:
		var hurt := perform(stage, 0)
		near(hurt[0], plain(stage, blow), "Đinh thường thứ %d" % (blow + 1))
		check(hurt[1] == 0 and hurt[2] == 0, "Đinh thường chỉ trúng một mục tiêu")
	check(stage.hero.position == spot, "Đánh xa không phải bước tới")
	check(stage.targets[0].nails == 1, "Đòn thứ ba ghim một đinh")
	stage.targets[0].nails = 0
	var volley := perform(stage, 1)
	for i in 3: near(volley[i], plain(stage, 3), "Loạt đinh trúng quái %d" % i)
	check(volley[3] == 0, "Quái ở xa không trúng Loạt đinh")
	check(stage.targets.map(func(target: Target) -> int: return target.nails) == [2, 1, 1, 0], "Số đinh sau Loạt đinh")
	var arts := stage.arts
	var blast := perform(stage, 2)
	near(blast[0], plain(stage, 4, 1.0 + arts.NAIL_BLAST * 2), "Trâm nổ ba đinh")
	near(blast[1], plain(stage, 4), "Trâm nổ một đinh")
	check(stage.targets.all(func(target: Target) -> bool: return target.nails == 0), "Nổ xong thì hết đinh")
	blast = perform(stage, 2)
	near(blast[0], plain(stage, 4), "Chưa ghim thì Trâm tự đóng một đinh")
	near(blast[1], plain(stage, 4, arts.SPLASH), "Quái đứng cạnh chịu một phần")
	stage.targets[0].pin(3)
	stage.targets[1].pin(1)
	var doll := perform(stage, 3)
	var resonance: float = 1.0 + arts.NAIL_RESONANCE * 3
	near(doll[0], plain(stage, 5, resonance, arts.PIERCE), "Cộng Hưởng theo số đinh")
	for i in [1, 2]:
		near(doll[i], plain(stage, 5, resonance * 0.25, arts.PIERCE, i), "Cộng Hưởng lan 25%% tới quái %d" % i)
	check(doll[3] == 0, "Cộng Hưởng bỏ qua quái ở xa")
	check(stage.targets.map(func(target: Target) -> int: return target.nails) == [3, 1, 0, 0], "Cộng Hưởng giữ nguyên đinh trên từng mục tiêu")
	stage.targets[0].guards = Vector2.ONE * Rules.rating(stage.level)
	check(plain(stage, 5, 1.0, arts.PIERCE) > plain(stage, 5), "Cộng Hưởng xuyên giáp")
	stage.targets[0].guards = Vector2.ZERO
	run_for(stage, Target.NAIL_SECONDS)
	check(stage.targets[0].nails == 0, "Đinh rơi sau một lúc")
	stage.targets[0].pin()
	stage.targets[0].reset()
	check(stage.targets[0].nails == 0, "Quái hồi sinh không còn đinh")
	stage.free()
	# Branches: one wins against a crowd, the other against a single target.
	var volley_a := total(Classes.NOBARA, "nail_volley", "a", 1, 8)
	var volley_b := total(Classes.NOBARA, "nail_volley", "b", 1, 8)
	check(volley_a > volley_b and total(Classes.NOBARA, "nail_volley", "a", 1, 1) < total(Classes.NOBARA, "nail_volley", "b", 1, 1), "Nhánh Loạt đinh")
	check(total(Classes.NOBARA, "hairpin", "a", 2, 5) > total(Classes.NOBARA, "hairpin", "b", 2, 5) \
		and total(Classes.NOBARA, "hairpin", "a", 2, 1) < total(Classes.NOBARA, "hairpin", "b", 2, 1), "Nhánh Trâm")
	check(total(Classes.NOBARA, "resonance", "a", 3, 5, 0.2) < total(Classes.NOBARA, "resonance", "b", 3, 5, 0.2) \
		and total(Classes.NOBARA, "resonance", "a", 3, 1, 0.2) > total(Classes.NOBARA, "resonance", "b", 3, 1, 0.2), "Nhánh Cộng Hưởng")
	print("OK: nails, Hairpin, Resonance and their branches")

# Damage of one cast with a branch against a tight group, where everyone already has nails.
func total(class_id: StringName, skill: String, choice: String, slot: int, count: int, health := 1.0) -> int:
	var offsets: Array = []
	for i in count: offsets.append(Vector2.ZERO if i == 0 else Vector2.from_angle(i * 2.4) * 60.0)
	var stage := arena(class_id, offsets)
	without_luck(stage)
	stage.progress.skill_branches.assign({skill: choice})
	for i in stage.targets.size():
		stage.targets[i].pin(2 if i == 0 else 1)
		stage.targets[i].hp = roundi(HUGE * health)
	var sum := 0
	for amount in perform(stage, slot): sum += amount
	stage.free()
	return sum

func check_panda() -> void:
	var stage := arena(Classes.PANDA, [Vector2.ZERO, Vector2(70, 30), Vector2(900, 0)])
	without_luck(stage)
	var arts := stage.arts
	stage.hero.position = stage.targets[0].position + Vector2(-420, 0)
	var rush := perform(stage, 1)
	near(rush[0], plain(stage, 3), "Lao húc")
	near(rush[1], plain(stage, 3), "Lao húc trúng quái đứng cạnh")
	check(rush[2] == 0, "Lao húc không trúng quái ở xa")
	near(absf(stage.hero.position.x - stage.targets[0].position.x), stage.hero.STRIKE_GAP, "Đáp cạnh mục tiêu", 2.0)
	check(stage.targets[0].stun_left > 0.0, "Lao húc làm choáng")
	for blow in 3: near(perform(stage, 0)[0], plain(stage, blow), "Đấm gấu thứ %d" % (blow + 1))
	var slam := perform(stage, 2)
	near(slam[0], plain(stage, 4), "Đập đất")
	near(slam[1], plain(stage, 4), "Đập đất trúng quanh người")
	check(stage.targets[0].slow_left > 0.0 and is_equal_approx(stage.targets[0].slow_amount, arts.SLAM_SLOW), "Đập đất làm chậm")
	check(stage.combat.shield == roundi(arts.SLAM_SHIELD * stage.max_life), "Đập đất tạo khiên")
	near(perform(stage, 3)[0], plain(stage, 5, 1.0, arts.PIERCE), "Kích Chấn Chưởng")
	stage.targets[0].guards = Vector2.ONE * Rules.rating(stage.level)
	check(plain(stage, 5, 1.0, arts.PIERCE) > plain(stage, 5), "Kích Chấn Chưởng xuyên giáp")
	stage.targets[0].guards = Vector2.ZERO
	var before: int = stage.targets[0].hp
	stage.progress.skill_branches.assign({"drumming_beat": "b"})
	perform(stage, 3)
	run_for(stage, 0.3)
	near(before - stage.targets[0].hp, plain(stage, 5, 1.0, arts.PIERCE) + plain(stage, 5, Rules.branches.guardian.drumming_beat.b.echo, arts.PIERCE), "Dư chấn", 2.0)
	stage.progress.skill_branches.assign({"drumming_beat": "a"})
	check(perform(stage, 3)[0] > plain(stage, 5, 1.0 + Rules.branches.guardian.drumming_beat.b.echo, arts.PIERCE), "Nhánh Xuyên giáp mạnh hơn, nhánh Dư chấn làm chậm")
	stage.combat.shield = 0
	stage.progress.skill_branches.assign({"ground_slam": "b"})
	perform(stage, 2)
	check(stage.combat.shield > roundi(arts.SLAM_SHIELD * stage.max_life), "Nhánh Thủ thế cho khiên dày hơn")
	stage.free()
	var boss := arena(Classes.PANDA, [Vector2.ZERO], true)
	perform(boss, 1)
	check(boss.targets[0].stun_left == 0.0, "Boss không bị choáng")
	perform(boss, 2)
	check(is_equal_approx(boss.targets[0].slow_amount, arts_slow(boss) * Rules.base.boss_slow_scale), "Boss chịu nửa hiệu lực làm chậm")
	boss.free()
	print("OK: rush, slam, palm and their branches")

func arts_slow(stage: CampusGame) -> float:
	return stage.arts.SLAM_SLOW

func check_boost() -> void:
	for class_id in NEW:
		var stage := arena(class_id, [Vector2.ZERO])
		without_luck(stage)
		stage.hero.position = stage.targets[0].position + Vector2(-130, 0)
		var skill := stage.combat.boost_skill
		var usual := perform(stage, 3)[0]
		perform(stage, 4)
		check(stage.hero.buff > stage.hero.buff_seconds - 1.0, "%s bật %s" % [class_id, skill])
		near(perform(stage, 3)[0], usual * (stage.combat.profile.buff_multiplier + stage.progress.lessons.power(skill) / 100.0), "%s tăng sát thương" % skill, 2.0)
		var plain_hit := stage.combat.incoming(1000, stage.level, 0.0, stage.progress, true)
		var normal := stage.combat.boost(stage.progress)
		stage.progress.skill_branches.assign({skill: "a"})
		check(stage.combat.boost(stage.progress) > normal and stage.combat.incoming(1000, stage.level, 0.0, stage.progress, true) == plain_hit, "Nhánh công của %s" % skill)
		stage.progress.skill_branches.assign({skill: "b"})
		check(stage.combat.boost(stage.progress) < normal and stage.combat.incoming(1000, stage.level, 0.0, stage.progress, true) < plain_hit, "Nhánh thủ của %s" % skill)
		stage.free()
	print("OK: last skill of both classes and its two branches")

# Panda returns a fifth of what gets through. The answer cannot crit, heal or start a chain.
func check_reflect() -> void:
	for class_id: StringName in Classes.PROFILES:
		var stage := arena(class_id, [Vector2.ZERO, Vector2(300, 0)])
		stage.progress.gear.affixes["wraps"] = {"dodge": -1.0, "leech": 0.05, "crit": 1.0}
		stage.progress.gear.equipped["hands"] = "wraps"
		stage.life = stage.max_life - 200
		var life := stage.life
		var curse: Target = stage.targets[1]
		stage.receive_damage(400, curse.position, false, stage.level, 0.0, curse)
		var received := stage.combat.incoming(400, stage.level, 0.0, stage.progress)
		var returned := HUGE - curse.hp
		check(returned == (maxi(1, roundi(received * 0.20 * stage.progress.damage_scale)) if class_id == Classes.PANDA else 0), "%s phản %d từ %d" % [class_id, returned, received])
		check(stage.targets[0].hp == HUGE and stage.life == life - received and stage.combat.chain == 0, "%s: phản đòn không kéo theo gì khác" % class_id)
		stage.hurt = 0.0
		stage.progress.gear.affixes["wraps"] = {"dodge": 5.0}
		var hp := curse.hp
		for i in 40:
			stage.combat.rng.seed = i
			stage.hurt = 0.0
			life = stage.life
			stage.receive_damage(100, curse.position, false, stage.level, 0.0, curse)
			check(stage.life < life or curse.hp == hp, "Né được thì không phản")
			hp = curse.hp
		stage.free()
	print("OK: damage returned by Panda only")

# Keys, walking into reach, queued skills, energy and cooldowns.
func check_input(class_id: StringName) -> void:
	var stage := arena(class_id, [Vector2.ZERO])
	var seen: Array[int] = []
	var hits: Array[int] = []
	stage.arts.started.connect(func(action: int) -> void: seen.append(action))
	stage.arts.landed.connect(func(action: int) -> void: hits.append(action))
	stage.hero.position = stage.targets[0].position + Vector2(-900, 0)
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.cast(0)
	check(not stage.acting and stage.strike.pending == 0 and stage.destination.is_finite(), "Ở xa thì đi tới trước")
	run_for(stage, 2.5)
	check(seen == [0] and hits == [0], "Tới tầm thì đánh một lần")
	stage.energy = stage.progress.max_energy
	stage.cast(0)
	stage.cast(1)
	check(stage.queued_skill == 1, "Chiêu bấm giữa đòn chờ tới lượt")
	run_for(stage, 2.0)
	check(seen == [0, 1, 3] or seen == [0, 0, 3], "Chiêu chờ được dùng: %s" % [seen])
	var spent := stage.combat.energy_cost(3, stage.progress)
	stage.energy = spent - 1.0
	stage.hero.cooldowns.fill(0.0)
	stage.cast(3)
	check(not stage.acting, "Thiếu CE thì không dùng được")
	stage.energy = spent
	stage.cast(3)
	check(stage.acting and stage.energy < 0.01 and stage.hero.cooldown(3) > 0.0, "Trừ CE và vào hồi chiêu")
	run_for(stage, 2.0)
	stage.energy = stage.progress.max_energy
	stage.cast(3)
	check(not stage.acting, "Đang hồi chiêu thì không dùng lại được")
	stage.targets[0].hp = 0
	stage.auto_combat.select_target(-1, stage.targets)
	stage.cast(0)
	check(not stage.acting and stage.strike.pending < 0, "Không có mục tiêu thì không đánh")
	stage.free()
	print("OK: input of ", class_id)

# Changing zones or falling in the middle of an attack.
func check_interruptions(class_id: StringName) -> void:
	var stage := arena(class_id, [Vector2.ZERO])
	var stops: Array[int] = [0]
	stage.arts.stopped.connect(func() -> void: stops[0] += 1)
	var arts := stage.arts
	stage.hero.cooldowns[2] = 6.0
	stage.cast(1)
	run_for(stage, 0.05)
	check(stage.acting, "Đang ra đòn")
	stage.map_index = stage.KAWASAKI
	stage.load_ground()
	check(not stage.acting and stops[0] == 1 and arts == stage.arts, "Chuyển khu ngắt đòn")
	stage._settle_in()
	check(stage.hero.cooldown(2) > 5.0, "Hồi chiêu còn nguyên sau khi chuyển khu")
	stage.free()
	stage = arena(class_id, [Vector2.ZERO])
	stage.progress.inventory[stage.Economy.REVIVE] = 1
	stage.cast(3)
	run_for(stage, 0.05)
	while not stage.revival.waiting:
		stage.hurt = 0.0
		stage.life = 1
		stage.combat.shield = 0
		stage.receive_damage(5000, stage.targets[0].position, false, stage.level, 0.0, stage.targets[0])
	check(not stage.acting, "Gục thì ngắt đòn")
	var sheet := preload("res://characters/nobara/parts.tres") if class_id == Classes.NOBARA else preload("res://characters/panda/parts.tres")
	var preview := stage.hud.bag.character.rig
	var head := stage.hero.respawn.head
	check(preview is GearPreview and preview.parts == sheet and preview != stage.hero.class_fighter, "Sai hình nhân vật trong túi đồ")
	var stand := GearPreview.Stand.parts
	var part := &"nobara_head" if class_id == Classes.NOBARA else &"panda_head"
	check(head.texture == stand.texture and head.region_rect == stand.region(part), "Sai đầu hồn hồi sinh")
	var hp: int = stage.targets[0].hp
	stage.cast(1)
	run_for(stage, 1.0)
	check(not stage.acting and stage.targets[0].hp == hp, "Đang gục thì không đánh")
	stage.revival.choose(stage, true)
	check(not stage.revival.waiting and stage.life == stage.max_life, "Hồi sinh tại chỗ")
	check(stage.hero.is_respawning(), "Hồn đang nhập lại trước khi ra đòn")
	stage.hero.position = stage.targets[0].position - Vector2(60, 0)
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.arts.started.connect(func(_action: int) -> void:
		check(not stage.hero.is_respawning(), "Phải ẩn hồn và bia mộ trước khi bắt đầu đòn đánh")
	, CONNECT_ONE_SHOT)
	check(perform(stage, 0)[0] > 0, "Hồi sinh xong đánh tiếp được")
	stage.free()
	print("OK: zones and falls of ", class_id)

func check_reload(class_id: StringName) -> void:
	var path := new_path()
	var stage := create_stage(class_id, path)
	prepare(stage, 60, 5)
	var skill := String(stage.combat.profile.skill_slots[1])
	check(stage.progress.choose_branch(skill, "b", stage.save.checkpoint) == OK, "Chọn nhánh")
	stage.map_index = FARM
	stage.practice(1)
	stage.practice(1)
	stage.checkpoint()
	check(not stage.save_failed, "Lưu %s" % class_id)
	var mastery := stage.progress.lessons.mastery.duplicate()
	check(mastery.get(skill, 0) == 2, "Thành thạo tăng theo lần dùng")
	stage.free()
	var again := create_stage(class_id, path)
	check(again.save.load_error == OK and again.level == 60, "Nạp lại %s" % class_id)
	check(again.progress.lessons.mastery == mastery and again.progress.skill_branches == {skill: "b"}, "Giữ thành thạo và nhánh")
	check(again.arts != null and again.megumi == null, "Đúng bộ chiêu sau khi nạp lại")
	again.free()
	print("OK: save of ", class_id)

# Auto changes course to collect drops. Keep both drops and combat reproducible.
func auto_stage(class_id: StringName, sample: int) -> CampusGame:
	var stage := create_stage(class_id)
	stage.combat.rng.seed = sample
	stage.economy.rng.seed = sample
	stage.loot._gear_rng.seed = sample
	stage.encounters.elite_rng.seed = sample
	return stage

# A new character finishes the first forest quest on Auto.
func check_forest(class_id: StringName) -> void:
	var stage := auto_stage(class_id, 3)
	var progress := stage.progress
	progress.tutorial.progress = Progress.Tutorial.Progress.COMPLETE
	for id: String in progress.lessons.book: progress.lessons.learn(progress.lesson_step, id, stage.save.checkpoint, stage.level)
	stage.transfer(stage.FOREST)
	var time := 0.0
	var falls := 0
	while not progress.forest_complete and time < 240.0:
		if stage.map_index == stage.FOREST and stage.encounters.mobs_owed() == 0: stage.transfer(stage.FOREST_BOSS)
		if stage.revival.waiting:
			falls += 1
			stage.revival.choose(stage, false)
			stage.jump_to(stage.FOREST)
		if not stage.auto_enabled: stage.toggle_auto()
		stage.advance(TICK)
		time += TICK
	check(progress.forest_complete and falls <= 1, "%s qua Rừng trúc, gục %d lần" % [class_id, falls])
	print("OK: forest of %s in %d s, falls %d" % [class_id, time, falls])
	stage.free()

# One chapter at its lowest level, with plain gear and the suggested points.
func check_chapter(class_id: StringName, chapter: String) -> void:
	var stage := auto_stage(class_id, 1)
	prepare(stage)
	var progress := stage.progress
	var story := progress.story
	story.chapter = story.index_of(chapter)
	story.step = story.Step.SEARCH
	var mission := story.current
	progress.level = mission.min_level
	progress.earned_points = (progress.level - 1) * progress.GROWTH.points_per_level
	for id: String in progress.lessons.book: progress.lessons.levels[id] = clampi(1 + progress.level / 12, 1, 10)
	stage.sync_equipment_stats()
	Loadout.dress(stage)
	stage.map_index = mission.fight_area()
	stage.load_ground()
	stage.movement.arrive(stage.hero, stage.zone.gates[0])
	var time := 0.0
	var falls := 0
	while story.step != story.Step.REPORT and time < 300.0 and falls < 4:
		while stage.director.scene != stage.director.Scene.NONE: stage.director.proceed()
		if stage.director.leaving: stage.guide.follow(stage, 0)
		elif not stage.auto_enabled and not stage.revival.waiting: stage.toggle_auto()
		stage.advance(TICK)
		time += TICK
		if stage.revival.waiting:
			falls += 1
			stage.revival.choose(stage, false)
			stage.map_index = mission.fight_area()
			stage.load_ground()
			stage.movement.arrive(stage.hero, stage.zone.gates[0])
	check(story.step == story.Step.REPORT, "%s qua %s, gục %d lần" % [class_id, chapter, falls])
	print("OK: %s of %s in %d s, falls %d" % [chapter, class_id, time, falls])
	stage.free()
