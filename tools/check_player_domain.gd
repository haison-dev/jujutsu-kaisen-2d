extends SceneTree

# godot --headless --script res://tools/check_player_domain.gd
# Add -- --only=rules, or --only=<class> to time the tournament of one class on Auto.
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Domain := preload("res://world/progression/player_domain.gd")
const Loadout := preload("res://tools/combat_loadout.gd")
const Farm := preload("res://characters/megumi/forest_farm.gd")
const Target := preload("res://world/combat/combat_target.gd")
const TICK := 1.0 / 60.0

var test_dir := "user://player_domain_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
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
		push_error("check_player_domain: " + note)
	return condition

func saved() -> Error:
	return OK

func unsaved() -> Error:
	return ERR_CANT_CREATE

# A character with the whole story behind them, in the safe zone of the tournament.
func create_stage(file_name: String, level: int, class_id := &"summoner") -> CampusGame:
	var stage: CampusGame = load("res://world/campus.tscn").instantiate()
	stage.class_id = class_id
	stage.save_path = test_dir + "/" + file_name
	root.add_child(stage)
	stage.set_physics_process(false)
	var progress := stage.progress
	progress.tutorial.progress = progress.Tutorial.Progress.COMPLETE
	progress.story.chapter = progress.story.chapters.size() - 1
	progress.story.step = progress.story.Step.COMPLETE
	progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	progress.level = level
	progress.exp = 0
	progress.exp_cents = 0
	progress.earned_points = (level - 1) * progress.GROWTH.points_per_level
	stage.max_life = progress.max_life
	stage.life = stage.max_life
	stage.transfer(stage.dungeons.list[stage.dungeons.BANDS.size()].haven)
	stand_by_board(stage)
	return stage

func stand_by_board(stage: CampusGame) -> void:
	stage.hero.position = stage.constrain(stage.npcs[stage.Npc.COORDINATOR].feet + Vector2(-120, 60))

# Megumi with the domain, on the hunting ground of Sukuna.
func hunt(file_name: String) -> CampusGame:
	var stage := create_stage(file_name, 80)
	stage.progress.domain.unlocked = true
	stage.jump_to(stage.progress.sukuna.AREA)
	stage.energy = stage.progress.max_energy
	return stage

# Leaves only these many ordinary enemies, each at its own offset on the ground.
func place(stage: CampusGame, offsets: Array[Vector2]) -> Array[Target]:
	var placed: Array[Target] = []
	for mob: Target in stage.targets:
		if mob.boss or placed.size() == offsets.size():
			mob.hp = 0
			continue
		mob.hp = mob.max_hp
		mob.position = stage.hero.position + offsets[placed.size()] * stage.PROJECT
		placed.append(mob)
	check(placed.size() == offsets.size(), "Bãi săn không đủ quái để thử")
	return placed

# Only Megumi acts, so the enemies stay where they were placed.
func act(stage: CampusGame, seconds: float, tick := TICK) -> void:
	for i in roundi(seconds / tick): stage.megumi.advance(tick, Vector2.ZERO)

func check_shards() -> void:
	var stage := create_stage("shards.cfg", 39)
	var progress := stage.progress
	var domain := progress.domain
	var nothing: Dictionary[String, int] = {}
	check(not domain.eligible(progress) and progress.finish_dungeon(1, 1, nothing, saved, 8) == OK and domain.shards == 0, "Nhận mảnh khi chưa đủ cấp")
	progress.level = 40
	progress.story.chapter = progress.story.index_of("s09")
	progress.story.step = progress.story.Step.SEARCH
	check(not domain.eligible(progress) and domain.payout(progress, 8) == 0, "Nhận mảnh khi chưa xong S09")
	progress.story.chapter = progress.story.index_of("s09") + 1
	progress.story.step = progress.story.Step.OFFER
	check(domain.eligible(progress), "Đủ cấp và xong S09 mà vẫn chưa được nhận mảnh")
	check(progress.finish_dungeon(1, 1, nothing, unsaved, 8) == ERR_CANT_CREATE and domain.shards == 0, "Lưu hỏng mà vẫn nhận mảnh")
	check(domain.exchange(progress, saved) == ERR_UNAVAILABLE, "Đổi được khi thiếu mảnh")
	for win in range(1, 7):
		check(progress.finish_dungeon(1, 1, nothing, saved, 8) == OK and domain.shards == mini(win * 8, 40), "Sai số mảnh sau %d lượt thắng" % win)
	check(domain.exchange(progress, unsaved) == ERR_CANT_CREATE and domain.shards == 40 and not domain.unlocked, "Lưu hỏng mà vẫn mất mảnh")
	check(domain.exchange(progress, stage.save.checkpoint) == OK and domain.shards == 0 and domain.unlocked, "Đủ mảnh mà không đổi được")
	check(HuntSave.new(stage.save_path, stage.class_id).progress.domain.unlocked, "Chưa lưu kỹ năng vừa đổi")
	check(domain.exchange(progress, saved) == ERR_UNAVAILABLE and domain.payout(progress, 8) == 0, "Đổi hai lần hoặc còn nhận mảnh sau khi học")
	stage.free()
	# A class without a domain yet keeps its shards for later.
	stage = create_stage("brawler.cfg", 60, &"brawler")
	domain = stage.progress.domain
	domain.shards = 40
	check(domain.eligible(stage.progress) and domain.title(stage.progress).is_empty() and domain.exchange(stage.progress, saved) == ERR_UNAVAILABLE and domain.shards == 40, "Lớp chưa có Lãnh địa vẫn đổi được")
	stage.free()

# Both kinds of runs pay through the same place. How many waves they have does not matter here.
func check_sources() -> void:
	var stage := create_stage("sources.cfg", 45)
	var dungeons := stage.dungeons
	var domain := stage.progress.domain
	var band := dungeons.band_for_level(45)
	check(dungeons.enter(stage, band) and not dungeons.tournament, "Không vào được phó bản: " + dungeons.blocked(stage, band))
	dungeons._pay(stage)
	check(domain.shards == 8 and HuntSave.new(stage.save_path, stage.class_id).progress.domain.shards == 8, "Phó bản không trả đúng 8 mảnh")
	dungeons.leave(stage)
	stage.hero.position = stage.zone.gates[0].arrival
	check(not dungeons.enter_tournament(stage) and domain.tournament_open(), "Vào giải khi đứng xa bảng")
	stand_by_board(stage)
	check(domain.enter_tournament(unsaved) == ERR_CANT_CREATE and domain.tournament_open(), "Lưu hỏng mà vẫn mất lượt giải")
	check(dungeons.enter_tournament(stage) and dungeons.tournament and dungeons.band == dungeons.bracket_for_level(45), "Không vào được giải: " + dungeons.tournament_blocked(stage))
	check(HuntSave.new(stage.save_path, stage.class_id).progress.domain.tournament_day == Domain.today(), "Chưa lưu lượt giải đã dùng")
	dungeons._pay(stage)
	check(domain.shards == 8 + dungeons.tournament_reward(), "Giải đấu không trả đúng số mảnh")
	dungeons.leave(stage)
	stand_by_board(stage)
	check(dungeons.tournament_blocked(stage) == "Đã thi đấu hôm nay" and not dungeons.enter_tournament(stage), "Thi đấu hai lần một ngày")
	domain.tournament_day = "2099-01-01"
	check(not domain.tournament_open(), "Vặn lùi đồng hồ được thêm lượt giải")
	domain.tournament_day = "2020-01-01"
	check(domain.tournament_open(), "Sang ngày mới không có lượt giải")
	for level in range(1, 100):
		var expected := -1 if level < 40 or level > 80 else dungeons.BANDS.size() + mini((level - 40) / 10, 3)
		check(dungeons.bracket_for_level(level) == expected, "Cấp %d vào sai giải" % level)
	stage.free()

func check_saves() -> void:
	var saving := HuntSave.new(test_dir + "/save.cfg")
	saving.progress.domain.shards = 16
	saving.progress.domain.tournament_day = "2026-12-27"
	check(saving.checkpoint() == OK, "Không lưu được")
	var loaded := HuntSave.new(saving._path)
	check(loaded.load_error == OK and loaded.progress.domain.snapshot() == saving.progress.domain.snapshot(), "Tải lại sai dữ liệu Lãnh địa")
	var config := ConfigFile.new()
	config.load(saving._path)
	config.erase_section_key(HuntSave.SECTION, "domain")
	config.save(saving._path)
	loaded = HuntSave.new(saving._path)
	check(loaded.load_error == OK and loaded.progress.domain.shards == 0 and not loaded.progress.domain.unlocked and loaded.progress.domain.tournament_open(), "Save cũ chưa có Lãnh địa không mở được")
	for row in [[{"shards": 99, "unlocked": false, "tournament_day": ""}, 40], [{"shards": 5, "unlocked": true, "tournament_day": ""}, 0]]:
		config.set_value(HuntSave.SECTION, "domain", row[0])
		config.save(saving._path)
		loaded = HuntSave.new(saving._path)
		check(loaded.load_error == OK and loaded.progress.domain.shards == row[1], "Mảnh thừa không được đưa về %d" % row[1])
	for bad in [1, {}, {"shards": -1, "unlocked": false, "tournament_day": ""}, {"shards": "8", "unlocked": false, "tournament_day": ""},
			{"shards": 8, "unlocked": 1, "tournament_day": ""}, {"shards": 8, "unlocked": false, "tournament_day": "hôm nay"}, {"shards": 8, "unlocked": false}]:
		config.set_value(HuntSave.SECTION, "domain", bad)
		config.save(saving._path)
		check(HuntSave.new(saving._path).load_error == ERR_INVALID_DATA, "Nhận dữ liệu Lãnh địa hỏng: %s" % [bad])

func check_opening() -> void:
	var stage := hunt("opening.cfg")
	var farm := stage.megumi
	place(stage, [])
	stage.progress.domain.unlocked = false
	check(farm.domain_blocked().begins_with("Chưa học") and not farm.cast_domain(), "Mở được khi chưa học")
	stage.progress.domain.unlocked = true
	stage.energy = farm.DOMAIN_COST - 1
	check(farm.domain_blocked() == "Chưa đủ chú lực" and not farm.cast_domain(), "Mở được khi thiếu chú lực")
	stage.energy = farm.DOMAIN_COST
	var at := stage.hero.position
	check(farm.cast_domain() and stage.energy == 0 and farm.domain_cooldown == farm.DOMAIN_COOLDOWN, "Không trừ chú lực hoặc hồi chiêu từ lúc kết ấn")
	check(farm.domain_left == 0.0 and farm.domain_center == at and not farm.cast_domain(), "Sai trạng thái lúc kết ấn")
	for i in 36: farm.advance(TICK, Vector2.RIGHT)
	check(stage.hero.position == at and absf(farm.domain_seal - 0.5) < 0.02 and stage.acting, "Đi lại được hoặc sai nhịp kết ấn")
	act(stage, 0.62)
	check(farm.domain_left > 11.9 and farm.domain_seal == 0.0 and farm.action < 0, "Kết ấn xong mà Lãnh địa chưa mở")
	for i in 60: farm.advance(TICK, Vector2.RIGHT)
	check(stage.hero.position.x > at.x and farm.domain_center == at, "Không đi lại được trong Lãnh địa hoặc tâm chạy theo người")
	act(stage, 11.1)
	check(farm.domain_left == 0.0 and absf(farm.domain_cooldown - (180.0 - 0.6 - 0.62 - 1.0 - 11.1)) < 0.05, "Lãnh địa không tan sau 12 giây hoặc hồi chiêu trừ sai: %.2f" % farm.domain_cooldown)
	# The cooldown follows the player to other zones, safe or not.
	var left := farm.domain_cooldown
	for area in [stage.dungeons.list[stage.dungeons.BANDS.size()].haven, stage.progress.sukuna.AREA]:
		stage.jump_to(area)
		farm = stage.megumi
		check(is_equal_approx(farm.domain_cooldown, left) and farm.domain_left == 0.0, "Đổi khu làm mất hồi chiêu")
		check(not farm.cast_domain(), "Đổi khu mở lại được ngay")
	# A whole step of the game takes its time off once.
	stage.safe_time = 999.0
	for i in 60: stage.advance(TICK)
	check(absf(left - farm.domain_cooldown - 1.0) < 0.02, "Hồi chiêu bị trừ sai mỗi bước: %.2f" % (left - farm.domain_cooldown))
	farm.domain_cooldown = 0.0
	stage.energy = 100
	stage.jump_to(stage.dungeons.list[stage.dungeons.BANDS.size()].haven)
	check(stage.megumi.domain_blocked().begins_with("Khu an toàn") and not stage.megumi.cast_domain(), "Mở được trong khu an toàn")
	stage.jump_to(0)
	check(not stage.megumi.cast_domain(), "Mở được trong trường")
	stage.free()

func check_queue() -> void:
	var stage := hunt("queue.cfg")
	var farm := stage.megumi
	for book in stage.progress.lessons.book: stage.progress.lessons.levels[book] = 1
	var mob := place(stage, [Vector2(120, 0)])[0]
	farm.cast(0)
	check(farm.action == 0 and farm.cast_domain() and farm.action == farm.DOMAIN, "Cú đấm không nhường cho kết ấn")
	act(stage, 0.4)
	check(mob.hp == mob.max_hp, "Cú đấm đã hủy vẫn gây sát thương")
	farm.end_domain()
	farm.domain_cooldown = 0.0
	stage.energy = stage.progress.max_energy
	farm.sync_player()
	farm.cast(3)
	check(farm.action == 3 and farm.cast_domain() and farm.action == 3 and farm.domain_cooldown == 0.0, "Kết ấn cắt ngang kỹ năng khác")
	act(stage, 2.5)
	check(farm.domain_left > 0.0 and farm.domain_cooldown > 0.0, "Không mở sau khi kỹ năng trước xong")
	stage.free()

func check_area() -> void:
	var stage := hunt("area.cfg")
	var farm := stage.megumi
	var mobs := place(stage, [Vector2(415, 0), Vector2(0, -415), Vector2(425, 0), Vector2(0, 425), Vector2(-300, 0)])
	mobs[4].level = 0
	stage.life = stage.max_life / 2
	var life := stage.life
	var chance := stage.combat.rng.state
	var expected := mini(stage.combat.outgoing(farm.DOMAIN_DAMAGE, stage.progress.class_stat("skill_curse", 0.0), 1.0, mobs[0], stage.progress), mobs[0].max_hp / 2)
	farm.cast_domain()
	act(stage, farm.DOMAIN_SEAL + 0.95)
	check(mobs[0].hp == mobs[0].max_hp, "Gây sát thương trước nhịp đầu")
	act(stage, 0.1)
	for i in 5:
		check(mobs[i].max_hp - mobs[i].hp == (expected if i < 2 else 0), "Quái %d mất %d máu, cần %d" % [i, mobs[i].max_hp - mobs[i].hp, expected if i < 2 else 0])
	check(farm.domain_pulse_age < 0.1, "Sai tuổi của nhịp vừa đánh")
	check(stage.life == life and stage.combat.rng.state == chance and stage.combat.chain == 0 and not stage.reflecting, "Nhịp đánh hồi máu, chí mạng hoặc tăng chuỗi")
	stage.free()

# The same beats and the same damage however many steps a second takes.
func check_rates() -> void:
	var totals: Array[int] = []
	for rate in [30, 60, 120]:
		var stage := hunt("rate_%d.cfg" % rate)
		var boss := stage.encounters.sukuna
		place(stage, [])
		boss.hp = boss.max_hp
		boss.position = stage.hero.position + Vector2(200, 0)
		var hits: Array[int] = []
		boss.damaged.connect(func(amount: int, critical: bool) -> void:
			hits.append(amount)
			check(not critical, "Nhịp đánh chí mạng"))
		stage.megumi.cast_domain()
		act(stage, 14.0, 1.0 / rate)
		check(hits.size() == 6, "%d khung hình mỗi giây đánh %d nhịp" % [rate, hits.size()])
		totals.append(boss.max_hp - boss.hp)
		stage.free()
	check(totals[0] == totals[1] and totals[1] == totals[2], "Sát thương đổi theo tốc độ khung hình: %s" % [totals])

func check_limits() -> void:
	var stage := hunt("limits.cfg")
	var mob := place(stage, [Vector2(100, 0)])[0]
	var boss := stage.encounters.sukuna
	mob.max_hp = 1001
	mob.hp = 1001
	boss.max_hp = 10000
	boss.hp = 10000
	boss.position = stage.hero.position + Vector2(200, 0)
	var hits := {mob: [], boss: []}
	for target: Target in hits: target.damaged.connect(func(amount: int, _critical: bool) -> void: hits[target].append(amount))
	stage.megumi.cast_domain()
	act(stage, 13.5)
	check(hits[mob] == [500, 500, 1], "Quái thường mất quá nửa máu một nhịp: %s" % [hits[mob]])
	check(hits[boss].size() == 6 and hits[boss].max() <= 200, "Boss mất quá 2%% máu một nhịp: %s" % [hits[boss]])
	stage.free()

func check_endings() -> void:
	var stage := hunt("death.cfg")
	for seconds in [0.5, 3.0]:
		var farm := stage.megumi
		place(stage, [])
		farm.domain_cooldown = 0.0
		stage.energy = stage.progress.max_energy
		check(farm.cast_domain(), "Không mở được trước khi gục: " + farm.domain_blocked())
		act(stage, seconds)
		stage.safe_time = 0.0
		for i in 200:
			stage.hurt = 0.0
			if stage.receive_damage(9999999, Vector2.ZERO, true): break
		check(stage.revival.waiting and farm.domain_left == 0.0 and farm.action < 0 and farm.domain_cooldown > 170.0, "Gục mà Lãnh địa còn mở")
		check(farm.domain_blocked() == "Đang gục" and not farm.cast_domain(), "Mở được khi đang gục")
		stage.progress.inventory[stage.Economy.REVIVE] = 1
		stage.revival.choose(stage, true)
		check(stage.megumi.domain_left == 0.0 and stage.megumi.domain_cooldown > 170.0, "Hồi sinh làm mở lại hoặc mất hồi chiêu")
	stage.free()
	# Winning, running out of time and leaving all close it.
	for ending in ["win", "fail", "leave"]:
		stage = create_stage("%s.cfg" % ending, 45)
		stage.progress.domain.unlocked = true
		check(stage.dungeons.enter(stage, stage.dungeons.band_for_level(45)), "Không vào được phó bản")
		stage.energy = stage.progress.max_energy
		check(stage.megumi.cast_domain(), "Không mở được trong phó bản: " + stage.megumi.domain_blocked())
		act(stage, 2.0)
		check(stage.megumi.domain_left > 0.0, "Lãnh địa chưa mở trong phó bản")
		match ending:
			"win": stage.dungeons._win(stage)
			"fail": stage.dungeons.fail(stage)
			"leave": stage.dungeons.leave(stage)
		check(stage.megumi.domain_left == 0.0 and stage.megumi.domain_cooldown > 170.0, "Lãnh địa còn mở sau khi %s" % ending)
		stage.megumi.domain_cooldown = 0.0
		check(not stage.megumi.cast_domain(), "Mở lại được sau khi %s" % ending)
		stage.free()

func check_auto() -> void:
	for row in [[4, false], [5, true]]:
		var stage := hunt("auto_%d.cfg" % row[0])
		var ring: Array[Vector2] = []
		for i in row[0]: ring.append(Vector2.from_angle(TAU * i / row[0]) * 300.0)
		place(stage, ring)
		stage.toggle_auto()
		stage.megumi.advance(TICK, Vector2.ZERO)
		check((stage.megumi.action == Farm.DOMAIN) == row[1], "Auto xử lý sai khi có %d quái" % row[0])
		stage.free()
	# The optional world boss counts only after the player picks it.
	for picked in [false, true]:
		var stage := hunt("auto_boss_%s.cfg" % picked)
		var boss := stage.encounters.sukuna
		place(stage, [])
		boss.hp = boss.max_hp
		boss.position = stage.hero.position + Vector2(200, 0)
		if picked: stage.auto_combat.select_target(stage.targets.find(boss), stage.targets, true)
		stage.toggle_auto()
		stage.megumi.advance(TICK, Vector2.ZERO)
		check((stage.megumi.action == Farm.DOMAIN) == picked, "Auto xử lý sai Sukuna khi người chơi %s chọn" % ("đã" if picked else "chưa"))
		stage.free()

# Every bracket is beaten on Auto within its limit. Megumi goes without the domain.
func time_tournament(class_id: StringName) -> void:
	for bracket in 4:
		var stage := create_stage("cup_%s_%d.cfg" % [class_id, bracket], 43 + bracket * 10, class_id)
		var lessons := stage.progress.lessons
		for id in lessons.book: lessons.levels[id] = 5
		Loadout.dress(stage)
		check(stage.dungeons.enter_tournament(stage), "Không vào được giải: " + stage.dungeons.tournament_blocked(stage))
		var seconds := 0.0
		var marks := PackedStringArray()
		var wave := stage.dungeons.wave
		while not stage.dungeons.over and seconds < 900.0:
			if not stage.auto_enabled: stage.toggle_auto()
			stage.life = stage.max_life
			stage.advance(TICK)
			seconds += TICK
			if stage.dungeons.wave != wave:
				wave = stage.dungeons.wave
				marks.append("%.0f" % seconds)
		print("Giải %d của %s: %.0f giây (đổi trận ở %s)" % [43 + bracket * 10, class_id, seconds, ", ".join(marks)])
		check(stage.dungeons.won, "Auto của %s không thắng giải cấp %d (trận %d, %.0f giây)" % [class_id, 43 + bracket * 10, wave, seconds])
		stage.free()

func run() -> void:
	started = true
	if check(DirAccess.make_dir_absolute(test_dir) == OK, "Không tạo được thư mục save thử"):
		load("res://world/campus.tscn")
		var only := ""
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--only="): only = argument.get_slice("=", 1)
		if only in ["", "rules"]:
			for case in [check_shards, check_sources, check_saves, check_opening, check_queue, check_area, check_rates, check_limits, check_endings, check_auto]: case.call()
		for class_id: StringName in [&"brawler", &"summoner", &"caster", &"guardian"]:
			if only in ["", String(class_id)]: time_tournament(class_id)
	finish()

func finish() -> void:
	finished = true
	if DirAccess.dir_exists_absolute(test_dir):
		for file_name in DirAccess.get_files_at(test_dir):
			DirAccess.remove_absolute(test_dir + "/" + file_name)
		DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: domain shards, exchange, saves, seal, area, beats, limits, endings and Auto")
	quit(1 if failures > 0 else 0)
