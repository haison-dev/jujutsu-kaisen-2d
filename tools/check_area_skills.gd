extends SceneTree

# Blows that also reach those next to the victim: Black Flash, the palm of Panda, Resonance and the bite of the hounds.
# godot --headless --script res://tools/check_area_skills.gd
# Loading the campus before the scripts it shares lets Godot free them all on exit.
const CAMPUS := preload("res://world/campus.tscn")
const Progress := preload("res://world/progression/hunt_progress.gd")
const Target := preload("res://world/combat/combat_target.gd")
const Classes := Progress.Classes
const Rules := Progress.BUILDS
const TICK := 1.0 / 60.0
const FARM := 28
const HUGE := 1 << 30
const SLOT := 3
# What the user approved. The game keeps its own copy.
const CASES: Dictionary[StringName, Dictionary] = {
	&"brawler": {"skill": "black_flash", "radius": 145.0, "limit": 3, "share": 0.35},
	&"guardian": {"skill": "drumming_beat", "radius": 145.0, "limit": 3, "share": 0.35},
	&"caster": {"skill": "resonance", "radius": 135.0, "limit": 2, "share": 0.25},
}
const BITE := {"skill": "divine_dogs", "radius": 105.0, "limit": 1, "share": 0.20}

# Everything one cast did.
class Report:
	# The blow on the victim alone, without a later aftershock.
	var main := 0
	var hurt: Array[int] = []
	var blows: Array[int] = []
	var criticals: Array[bool] = []
	var while_splashing: Array[bool] = []
	var splashes: Array[Array] = []

var test_dir := "user://area_skills_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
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
		push_error("check_area_skills: " + note)
	return condition

func near(actual: float, expected: float, note: String, slack := 1.0) -> void:
	check(absf(actual - expected) <= slack, "%s: %s, cần %s" % [note, actual, expected])

func run() -> void:
	started = true
	if check(DirAccess.make_dir_absolute(test_dir) == OK, "Không tạo được thư mục save thử"):
		for class_id in CASES:
			for choice in ["", "a", "b"]:
				check_reach(class_id, choice)
				check_limit(class_id, choice)
				check_unchanged(class_id, choice)
				check_luck(class_id, choice)
				check_damage(class_id, choice)
			check_alone(class_id)
			check_deaths(class_id)
			check_auto(class_id)
			print("OK: neighbors of ", CASES[class_id].skill)
		check_weakened()
		check_linked_nails()
		check_palm_echo()
		check_bite()
		check_hounds()
	finish()

func finish() -> void:
	finished = true
	if DirAccess.dir_exists_absolute(test_dir):
		for file_name in DirAccess.get_files_at(test_dir): DirAccess.remove_absolute(test_dir + "/" + file_name)
		DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: area skills")
	quit(1 if failures > 0 else 0)

# Curses that stand still at ground offsets from the first one, which is locked.
func arena(class_id: StringName, choice: String, offsets: Array) -> CampusGame:
	_serial += 1
	var stage: CampusGame = CAMPUS.instantiate()
	stage.class_id = class_id
	stage.save_path = test_dir + "/save_%d.cfg" % _serial
	root.add_child(stage)
	stage.set_physics_process(false)
	var progress := stage.progress
	progress.level = 60
	progress.earned_points = 59 * progress.GROWTH.points_per_level
	progress.tutorial.progress = Progress.Tutorial.Progress.COMPLETE
	progress.forest_complete = true
	progress.story.chapter = progress.story.chapters.size() - 1
	progress.story.step = stage.Story.Step.COMPLETE
	progress.s05.restore({"step": progress.s05.Step.COMPLETE, "clues": progress.s05.ALL_CLUES, "identified": true}, true)
	for id: String in progress.lessons.book: progress.lessons.levels[id] = 5
	if CASES.has(class_id) and not choice.is_empty(): progress.skill_branches.assign({CASES[class_id].skill: choice})
	set_luck(stage, {"crit": -1.0})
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
	stage.hero.position = center - Vector2(stage.hero.STRIKE_GAP, 0)
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.combat.rng.seed = 11
	return stage

# Lines on the gloves. A negative chance cancels the base one.
func set_luck(stage: CampusGame, lines: Dictionary) -> void:
	stage.progress.gear.affixes["wraps"] = lines
	stage.progress.gear.equipped["hands"] = "wraps"

func run_for(stage: CampusGame, seconds: float) -> void:
	for i in roundi(seconds / TICK):
		for target: Target in stage.targets: target.position = target.home
		stage.advance(TICK)

func watch(stage: CampusGame) -> Report:
	var report := Report.new()
	for list: Array in [report.hurt, report.blows, report.criticals, report.while_splashing]: list.resize(stage.targets.size())
	for i in stage.targets.size():
		stage.targets[i].damaged.connect(func(amount: int, critical: bool) -> void:
			if i == 0 and report.blows[0] == 0: report.main = amount
			report.hurt[i] += amount
			report.blows[i] += 1
			report.criticals[i] = report.criticals[i] or critical
			report.while_splashing[i] = stage.combat.splashing)
	stage.combat.splash.connect(func(origin: Vector2, radius: float) -> void: report.splashes.append([origin, radius]))
	return report

func cast(stage: CampusGame, automatic := false) -> Report:
	var report := watch(stage)
	stage.energy = stage.progress.max_energy
	stage.cast(SLOT, automatic)
	check(stage.acting, "Chiêu phải bắt đầu ngay")
	run_for(stage, 1.2)
	check(not stage.acting and not stage.combat.splashing, "Xong đòn thì splashing phải là false")
	return report

# The edge counts, the ground is tilted and the dead are skipped.
func check_reach(class_id: StringName, choice: String) -> void:
	var rules := CASES[class_id]
	var radius: float = rules.radius
	var note := "%s %s: " % [rules.skill, choice]
	var stage := arena(class_id, choice, [Vector2.ZERO, Vector2(radius, 0), Vector2(0, radius - 0.01), Vector2(-radius - 0.5, 0), Vector2(0, radius * 1.2), Vector2(20, 0)])
	stage.targets[5].hp = 0
	var report := cast(stage)
	check(report.main > 0 and report.blows[0] == (2 if class_id == Classes.PANDA and choice == "b" else 1), note + "mục tiêu chính trúng một đòn")
	for i in [1, 2]:
		near(report.hurt[i], report.main * float(rules.share), note + "phần lan của quái %d" % i)
		check(report.blows[i] == 1, note + "quái %d chỉ chịu một đòn lan" % i)
	check(report.hurt[3] == 0 and report.hurt[4] == 0, note + "ngoài vùng không trúng")
	check(report.hurt[5] == 0 and stage.targets[5].hp == 0, note + "quái đã chết không trúng")
	check(report.splashes == [[stage.targets[0].position, radius]], note + "tín hiệu phát đúng một lần: %s" % [report.splashes])
	check(not report.while_splashing[0] and report.while_splashing[1] and report.while_splashing[2], note + "splashing chỉ bật khi gây sát thương phụ")
	stage.free()

func check_limit(class_id: StringName, choice: String) -> void:
	var rules := CASES[class_id]
	# Farthest first, so the order of the list cannot help.
	var offsets: Array = [Vector2.ZERO]
	for i in 5: offsets.append(Vector2.from_angle(i * 1.3) * (120.0 - i * 20.0))
	var stage := arena(class_id, choice, offsets)
	var report := cast(stage)
	for i in range(1, 6): check((report.hurt[i] > 0) == (i > 5 - int(rules.limit)), "%s %s: chỉ %d quái gần nhất chịu đòn lan: %s" % [rules.skill, choice, rules.limit, report.hurt])
	check(report.splashes.size() == 1, "%s: nhiều mục tiêu vẫn một tín hiệu" % rules.skill)
	stage.free()

func measure(stage: CampusGame) -> Dictionary:
	var combat := stage.combat
	return {"chain": combat.chain, "chain_left": combat.chain_left, "rush": combat.rush, "crit_left": combat.black_flash_crit_left,
		"energy": stage.energy, "cooldowns": stage.hero.cooldowns.duplicate(), "mastery": stage.progress.lessons.mastery.duplicate(),
		"levels": stage.progress.lessons.levels.duplicate(), "luck": combat.rng.state, "shield": combat.shield}

# The same cast with and without anyone to splash.
func check_unchanged(class_id: StringName, choice: String) -> void:
	var results: Array[Dictionary] = []
	for distance: float in [60.0, 900.0]:
		var stage := arena(class_id, choice, [Vector2.ZERO, Vector2(distance, 0), Vector2(0, distance)])
		set_luck(stage, {"crit": 0.5, "extra_hit_chance": 0.5, "crit_cooldown": 0.5, "crit_lock": 1.0, "rush_hits": 1.0, "rush_duration": 5.0})
		var report := cast(stage)
		check((report.hurt[1] > 0) == (distance < 100.0), "%s %s: ca đối chứng" % [CASES[class_id].skill, choice])
		var result := measure(stage)
		result.main = report.hurt[0]
		check(result.chain in [1, 0] and result.mastery.get(CASES[class_id].skill, 0) == 1 and stage.hero.cooldown(SLOT) > 0.0, "%s: một đòn, một điểm thành thục" % CASES[class_id].skill)
		results.append(result)
		stage.free()
	check(results[0] == results[1], "%s %s: đòn lan làm đổi đòn chính, chuỗi, thành thục, CE hoặc hồi chiêu: %s" % [CASES[class_id].skill, choice, results])

# The victim takes a critical hit and an extra one. The neighbors take neither.
func check_luck(class_id: StringName, choice: String) -> void:
	var rules := CASES[class_id]
	var note := "%s %s: " % [rules.skill, choice]
	var amounts: Array[int] = []
	for lines: Dictionary in [{"crit": -1.0}, {"crit": 5.0, "extra_hit_chance": 5.0, "extra_hit_damage": 0.6}]:
		var stage := arena(class_id, choice, [Vector2.ZERO, Vector2(60, 0)])
		set_luck(stage, lines)
		# The crit limit is below certainty, so look for a lucky seed.
		if lines.crit > 0.0: stage.combat.rng.seed = lucky_seed()
		var report := cast(stage)
		amounts.append(report.hurt[1])
		check(report.blows[1] == 1 and not report.criticals[1], note + "đòn lan không chí mạng và không có đòn phụ")
		if lines.crit > 0.0:
			check(report.criticals[0] and report.blows[0] >= 2, note + "đòn chính vẫn chí mạng và có đòn phụ")
			check(report.splashes.size() == 1, note + "đòn phụ không lan thêm")
		stage.free()
	check(amounts[0] == amounts[1], note + "chí mạng của đòn chính không đổi đòn lan: %s" % [amounts])

func lucky_seed() -> int:
	var rng := RandomNumberGenerator.new()
	for candidate in 1000:
		rng.seed = candidate
		# Skipping a cooldown never rolls here, so the blow rolls first.
		if rng.randf() < 0.1 and rng.randf() < 0.1: return candidate
	check(false, "Không tìm được hạt giống chí mạng")
	return 0

# Each neighbor uses its own guard and only those with a level feel the damage scale.
func check_damage(class_id: StringName, choice: String) -> void:
	var rules := CASES[class_id]
	var note := "%s %s: " % [rules.skill, choice]
	var stage := arena(class_id, choice, [Vector2.ZERO, Vector2(50, 0), Vector2(0, 60)])
	stage.targets[1].guards = Vector2.ONE * Rules.rating(stage.level)
	stage.targets[2].level = 0
	# The chain and the last skill raise the blow and its share alike.
	stage.combat.chain = 5
	stage.combat.chain_left = 5.0
	stage.hero.buff = 10.0
	var pierce := 0.0
	if class_id == Classes.NOBARA: pierce = stage.arts.PIERCE
	elif class_id == Classes.PANDA: pierce = stage.arts.PIERCE + (0.20 if choice == "a" else 0.0)
	var report := cast(stage)
	var let_through := 1.0 - Rules.guard_fraction(Rules.rating(stage.level), stage.level, minf(stage.progress.stat("penetration") + pierce, Rules.limits["penetration"]))
	check(let_through < 0.95, note + "quái thử phải có thủ")
	near(report.hurt[1], report.main * float(rules.share) * let_through, note + "đòn lan theo thủ của quái phụ")
	check(stage.progress.damage_scale > 2.0, note + "hệ số sát thương ở cấp 60")
	near(report.hurt[2], report.main * float(rules.share) / stage.progress.damage_scale, note + "mục tiêu không cấp không nhân damage_scale")
	stage.free()

func check_alone(class_id: StringName) -> void:
	var stage := arena(class_id, "", [Vector2.ZERO, Vector2(700, 0), Vector2(30, 0)])
	stage.targets[2].hp = 0
	var report := cast(stage)
	check(report.hurt[0] > 0 and report.splashes.is_empty() and not report.while_splashing[0], "%s: không có mục tiêu phụ thì không phát tín hiệu" % CASES[class_id].skill)
	stage.free()

# Kills by either half of the blow, and someone who stands up because of the first kill.
func check_deaths(class_id: StringName) -> void:
	var stage := arena(class_id, "", [Vector2.ZERO, Vector2(50, 0), Vector2(0, 60)])
	stage.targets[0].hp = 1
	stage.targets[1].hp = 1
	stage.targets[2].hp = 0
	stage.auto_combat.focus.manual_only = stage.targets[1]
	stage.targets[0].damaged.connect(func(_amount: int, _critical: bool) -> void: stage.targets[2].hp = HUGE)
	var report := cast(stage)
	check(stage.targets[0].hp == 0 and stage.targets[1].hp == 0, "%s: đòn chính giết được quái mà vẫn lan, kể cả tới boss chỉ chọn bằng tay" % CASES[class_id].skill)
	check(report.hurt[2] == 0, "%s: quái vừa xuất hiện do đòn chính không chịu đòn lan" % CASES[class_id].skill)
	check(report.splashes.size() == 1 and not stage.combat.splashing, "%s: quái phụ chết vẫn tắt splashing" % CASES[class_id].skill)
	stage.free()

func check_auto(class_id: StringName) -> void:
	var stage := arena(class_id, "", [Vector2.ZERO, Vector2(60, 0)])
	var report := cast(stage, true)
	check(report.splashes.size() == 1, "%s: gọi từ Auto cũng lan" % CASES[class_id].skill)
	stage.toggle_auto()
	stage.energy = stage.progress.max_energy
	stage.hero.cooldowns.fill(0.0)
	report.splashes.clear()
	for i in 20:
		if report.splashes.is_empty(): run_for(stage, 0.5)
	check(not report.splashes.is_empty() and stage.auto_enabled, "%s: bật Auto thì đòn vẫn lan" % CASES[class_id].skill)
	stage.free()

# The finishing branches grow the blow on a weakened victim only.
func check_weakened() -> void:
	for row: Array in [[Classes.YUJI, "b"], [Classes.NOBARA, "a"]]:
		var amounts: Array[Array] = []
		for health: float in [1.0, 0.2]:
			var stage := arena(row[0], row[1], [Vector2.ZERO, Vector2(60, 0)])
			stage.targets[0].hp = roundi(HUGE * health)
			amounts.append(cast(stage).hurt)
			stage.free()
		near(amounts[1][0], amounts[0][0] * 1.3, "%s kết liễu mục tiêu chính" % row[0])
		check(amounts[0][1] == amounts[1][1], "%s: kết liễu không tính vào đòn lan" % row[0])
	print("OK: finishing bonus stays with the victim")

# Nails make Resonance and its share stronger. Whoever got the echo branch is not splashed too.
func check_linked_nails() -> void:
	for choice in ["", "b"]:
		var stage := arena(Classes.NOBARA, choice, [Vector2.ZERO, Vector2(30, 0), Vector2(50, 0), Vector2(0, 60), Vector2(400, 0)])
		stage.targets[0].pin(2)
		stage.targets[1].pin()
		stage.targets[4].pin()
		var report := cast(stage)
		var linked: bool = choice == "b"
		near(report.hurt[1], report.hurt[0] * (0.40 if linked else 0.25), "Quái ghim đinh đứng cạnh, nhánh '%s'" % choice)
		near(report.hurt[2], report.hurt[0] * 0.25, "Quái không đinh gần nhất, nhánh '%s'" % choice)
		near(report.hurt[3], report.hurt[0] * 0.25 if linked else 0.0, "Quái phụ thứ ba, nhánh '%s'" % choice)
		near(report.hurt[4], report.hurt[0] * 0.40 if linked else 0.0, "Quái ghim đinh ở xa, nhánh '%s'" % choice)
		check(report.blows[1] == 1 and not (linked and report.while_splashing[1]), "Dội khắp và đòn lan không cộng dồn")
		check(report.splashes.size() == 1 and stage.combat.chain == (3 if linked else 1), "Dội khắp vẫn nối chuỗi, đòn lan thì không: %d" % stage.combat.chain)
		check(stage.targets[0].nails == 2 and stage.targets[1].nails == 1 and stage.targets[2].nails == 0, "Đòn lan không đổi số đinh")
		stage.free()
	# Everyone around already got the echo, so nothing is left to splash.
	var stage := arena(Classes.NOBARA, "b", [Vector2.ZERO, Vector2(30, 0)])
	stage.targets[1].pin()
	check(cast(stage).splashes.is_empty(), "Chỉ còn quái đã trúng Dội khắp thì không phát tín hiệu")
	stage.free()
	print("OK: nails, the echo branch and splash")

func check_palm_echo() -> void:
	var stage := arena(Classes.PANDA, "b", [Vector2.ZERO, Vector2(60, 0)])
	var report := cast(stage)
	check(report.blows == [2, 1], "Dư chấn chỉ dội lên mục tiêu chính: %s" % [report.blows])
	check(report.splashes.size() == 1, "Dư chấn không lan thêm")
	check(stage.targets[0].slow_left > 0.0 and stage.targets[1].slow_left == 0.0, "Dư chấn chỉ làm chậm mục tiêu chính")
	stage.free()
	print("OK: aftershock stays with the victim")

# The hounds call the shared functions themselves. This covers the functions alone.
func check_bite() -> void:
	var radius: float = BITE.radius
	for branch in ["", "a", "b"]:
		var stage := arena(Classes.MEGUMI, "", [Vector2.ZERO, Vector2(radius, 0), Vector2(0, radius - 0.01), Vector2(-radius - 0.5, 0), Vector2(20, 0)])
		if not branch.is_empty(): stage.progress.skill_branches.assign({BITE.skill: branch})
		stage.targets[4].hp = 0
		var combat := stage.combat
		var victim: Target = stage.targets[0]
		var report := watch(stage)
		var pack := combat.neighbors(BITE.skill, victim, stage.targets)
		check(pack == [stage.targets[2]], "Cú cắn chọn quái gần nhất")
		check(combat.neighbors(BITE.skill, victim, [victim, stage.targets[1]]) == [stage.targets[1]], "Đúng biên 105 vẫn trúng")
		check(combat.neighbors(BITE.skill, victim, [victim, stage.targets[3], stage.targets[4]]).is_empty(), "Ngoài vùng hoặc đã chết thì bỏ qua")
		check(combat.neighbors(BITE.skill, victim, stage.targets, [stage.targets[2]] as Array[Target]) == [stage.targets[1]], "Bỏ qua quái đã trúng đòn")
		combat.land(victim, 20.0, 0.8, 1.5, stage.progress)
		var before := measure(stage)
		combat.spread(BITE.skill, victim, pack, 20.0, 0.8, 1.5, stage.progress)
		near(report.hurt[2], report.hurt[0] * float(BITE.share), "Cú cắn lan 20%")
		check(report.hurt[1] == 0 and report.hurt[3] == 0 and report.hurt[4] == 0, "Cú cắn chỉ lan một mục tiêu")
		check(measure(stage) == before and combat.chain == 1, "Cú cắn lan không đổi chuỗi hay hồi chiêu")
		check(report.splashes == [[victim.position, radius]] and report.while_splashing[2] and not combat.splashing, "Tín hiệu và splashing của cú cắn")
		combat.spread(BITE.skill, victim, [] as Array[Target], 20.0, 0.8, 1.5, stage.progress)
		check(report.splashes.size() == 1, "Không có mục tiêu phụ thì cú cắn không phát tín hiệu")
		stage.free()
	print("OK: shared functions for the hounds")

# The real bite. Nobody but the nearest neighbor feels it, and it trains the skill once.
func check_hounds() -> void:
	var radius: float = BITE.radius
	for branch in ["", "a", "b"]:
		var note := "Song Khuyển %s: " % branch
		var stage := hound_arena(branch, [Vector2.ZERO, Vector2(radius, 0), Vector2(0, 60), Vector2(20, 0)])
		stage.targets[3].hp = 0
		var report := watch(stage)
		stage.megumi.strike_post(stage.targets[0], 20, 1)
		check(report.blows[0] == 1 and report.blows[2] == 1 and report.blows[1] == 0 and report.blows[3] == 0, note + "lan tới đúng một quái gần nhất: %s" % [report.blows])
		near(report.hurt[2], report.hurt[0] * float(BITE.share), note + "lan 20%")
		check(report.splashes == [[stage.targets[0].position, radius]] and report.while_splashing[2] and not report.while_splashing[0] and not stage.combat.splashing, note + "tín hiệu và splashing")
		check(stage.combat.chain == 1 and stage.progress.lessons.mastery.get(BITE.skill, 0) == 1, note + "một cú cắn, một điểm thành thục")
		stage.free()
		stage = hound_arena(branch, [Vector2.ZERO, Vector2(radius, 0)])
		report = watch(stage)
		stage.megumi.strike_post(stage.targets[0], 20, 1)
		near(report.hurt[1], report.hurt[0] * float(BITE.share), note + "đúng biên 105")
		stage.free()
		stage = hound_arena(branch, [Vector2.ZERO, Vector2(radius + 0.5, 0), Vector2(0, radius * 1.2)])
		report = watch(stage)
		stage.megumi.strike_post(stage.targets[0], 20, 1)
		check(report.blows == [1, 0, 0] and report.splashes.is_empty(), note + "ngoài 105 thì không lan")
		check(stage.progress.lessons.mastery.get(BITE.skill, 0) == 1, note + "không lan vẫn một điểm thành thục")
		stage.free()
	# A boss that only the player may pick is left alone, and does not use up the one place.
	var stage := hound_arena("", [Vector2.ZERO, Vector2(30, 0), Vector2(0, 60)])
	stage.auto_combat.focus.manual_only = stage.targets[1]
	var report := watch(stage)
	stage.megumi.strike_post(stage.targets[0], 20, 1)
	check(report.blows == [1, 0, 1], "Song Khuyển bỏ qua boss chưa được chọn bằng tay: %s" % [report.blows])
	stage.auto_combat.select_target(1, stage.targets, true)
	stage.megumi.strike_post(stage.targets[0], 20, 1)
	check(report.blows == [2, 1, 1], "Người chơi đã chọn boss thì cú cắn lan tới được: %s" % [report.blows])
	stage.free()
	# Punches and lightning use the same function but stay as they were.
	for slot in [0, 3]:
		stage = hound_arena("", [Vector2.ZERO, Vector2(30, 0)])
		report = watch(stage)
		stage.megumi.strike_post(stage.targets[0], 20, slot)
		check(report.blows == [1, 0] and report.splashes.is_empty(), "Chỉ cú cắn mới lan, không phải chiêu %d" % slot)
		stage.free()
	print("OK: bites of the hounds")

# The fighter of Megumi keeps its own list of targets.
func hound_arena(branch: String, offsets: Array) -> CampusGame:
	var stage := arena(Classes.MEGUMI, "", offsets)
	if not branch.is_empty(): stage.progress.skill_branches.assign({BITE.skill: branch})
	stage.megumi.posts.assign(stage.targets)
	return stage
