extends SceneTree

# godot --headless --script res://tools/check_activities.gd
# Add -- --only=rules, or --only=<class> to run one part.
# Loading the campus before the scripts it shares lets Godot free them all on exit.
const CAMPUS := preload("res://world/campus.tscn")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Clock := preload("res://world/activities/activity_clock.gd")
const Activities := preload("res://world/activities/activities.gd")
const Loadout := preload("res://tools/combat_loadout.gd")
const RULES := Activities.RULES
const HUNT := Activities.HUNT
const TICK := 1.0 / 60.0

var test_dir := "user://activities_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var failures := 0
var started := false
var finished := false
var now := {"year": 2026, "month": 12, "day": 28, "hour": 12, "minute": 0}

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
		push_error("check_activities: " + note)
	return condition

func set_time(day: int, hour: int, minute := 0) -> void:
	now.day = day
	now.hour = hour
	now.minute = minute

func open_stage(file_name: String, class_id := &"brawler") -> CampusGame:
	var stage: CampusGame = CAMPUS.instantiate()
	stage.class_id = class_id
	stage.save_path = test_dir + "/" + file_name
	root.add_child(stage)
	stage.set_physics_process(false)
	return stage

# A character with the whole story behind them, standing by the hunting instructor.
func create_stage(file_name: String, level: int, class_id := &"brawler") -> CampusGame:
	var stage := open_stage(file_name, class_id)
	var progress := stage.progress
	progress.tutorial.progress = progress.Tutorial.Progress.COMPLETE
	progress.forest_complete = true
	progress.story.chapter = progress.story.chapters.size() - 1
	progress.story.step = progress.story.Step.COMPLETE
	progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	set_level(stage, level)
	stand_by_instructor(stage)
	return stage

func set_level(stage: CampusGame, level: int) -> void:
	stage.progress.level = level
	stage.progress.exp = 0
	stage.progress.exp_cents = 0
	stage.progress.earned_points = (level - 1) * stage.progress.GROWTH.points_per_level
	stage.max_life = stage.progress.max_life
	stage.life = stage.max_life

func stand_by_instructor(stage: CampusGame, index := HUNT) -> void:
	if stage.map_index != stage.INSTRUCTOR_AREA: stage.jump_to(stage.INSTRUCTOR_AREA)
	stage.hero.position = stage.constrain(stage.npcs[stage.INSTRUCTORS[index]].feet + Vector2(-120, 60))

# Back beside the board where the run began.
func is_back(stage: CampusGame, at: Vector2) -> bool:
	return stage.map_index == stage.INSTRUCTOR_AREA and stage.hero.position == at and stage.in_npc_range(stage.INSTRUCTORS[HUNT])

func fell(stage: CampusGame, index: int) -> void:
	for i in 60:
		if stage.targets[index].hp > 0: stage.targets[index].take_hit(stage.targets[index].max_hp)

func kill(stage: CampusGame, count: int) -> void:
	for i in stage.targets.size():
		if count == 0: return
		if stage.targets[i].hp <= 0: continue
		fell(stage, i)
		count -= 1

# The player cannot fall while the clock runs.
func wait(stage: CampusGame, seconds: float) -> void:
	for i in roundi(seconds / TICK):
		stage.life = stage.max_life
		stage.advance(TICK)

func fall(stage: CampusGame) -> void:
	stage.safe_time = 0.0
	for i in 200:
		stage.hurt = 0.0
		if stage.receive_damage(9999999, Vector2.ZERO, true): break

func saved(stage: CampusGame) -> HuntSave.Progress:
	var file := HuntSave.new(stage.save_path, stage.class_id)
	check(file.load_error == OK, "Save của lượt thi không mở được")
	return file.progress

func wallet(progress: HuntSave.Progress) -> Array:
	var bag := progress.inventory
	return [progress.yen, bag.get("enhancement_stone", 0), bag.get("curse_shard", 0), progress.dungeon_log.points]

# What the goals from one to another pay together.
func pay(band: int, from: int, to: int) -> Array:
	var row := RULES.bands[band]
	var total := [0, 0, 0, 0]
	for i in range(from, to):
		for j in 4: total[j] += [row.yen, row.stones, row.shards, row.points][j][i]
	return total

func added(before: Array, extra: Array) -> Array:
	return range(4).map(func(i: int) -> int: return before[i] + extra[i])

func check_data() -> void:
	var stage := create_stage("data.cfg", 25)
	var board := stage.dungeons.activities
	check(board.valid(stage), "Dữ liệu hoạt động không hợp lệ")
	check(board.list.size() == 3 and not board.list[HUNT].needs_network and board.list[1].needs_network and board.list[2].needs_network, "Chỉ hai hoạt động đấu người chơi cần mạng")
	check(RULES.bands[0].levels.x == 1 and RULES.bands.back().levels.y == stage.progress.GROWTH.MAX_LEVEL, "Các dải phải phủ mọi cấp")
	for level in range(1, 81):
		var band := RULES.band_for_level(level)
		check(band == mini(level / 10, 7) and level >= RULES.bands[band].levels.x and level <= RULES.bands[band].levels.y, "Cấp %d vào sai dải" % level)
		check(stage.progress.GROWTH.damage_exp_cents(level, board._run(stage, band).fight.mob_level, false, 100, 0, 100) > 0, "Quái không cho EXP ở cấp %d" % level)
	check(RULES.band_for_level(0) < 0 and RULES.band_for_level(81) < 0, "Nhận cấp không có")
	for i in RULES.bands.size():
		var band = RULES.bands[i]
		var zone := stage.zones[band.area]
		var fight: Resource = board._run(stage, i).fight
		check(fight.validation_error().is_empty(), "Dải %d: %s" % [i, fight.validation_error()])
		check(band.haven == 0 and band.area == stage.FOREST or stage.zones[band.haven].is_haven and stage.zones[band.haven].region == zone.region, "Dải %d mượn sai vùng" % i)
		check(fight.spawns.size() >= 24 and fight.spawns == zone.encounter.spawns and zone.encounter.id != fight.id, "Dải %d không mượn đúng quái của bãi" % i)
		for spawn in fight.spawns: check(spawn.position.distance_to(zone.gates[0].arrival) > 120.0, "%s đứng sát chỗ vào" % spawn.id)
		var farm := zone.encounter
		if band.mob_level == 0: check(fight.mob_level == farm.mob_level and fight.mob_hp > farm.mob_hp, "Quái thi của dải %d phải trâu hơn quái bãi" % i)
	stage.free()

func check_schedule() -> void:
	var stage := create_stage("schedule.cfg", 25)
	var board := stage.dungeons.activities
	for time in [[10, 59, false], [11, 0, true], [13, 59, true], [14, 0, false], [18, 59, false], [19, 0, true], [21, 59, true], [22, 0, false], [0, 0, false], [23, 59, false]]:
		set_time(28, time[0], time[1])
		check(board.is_open(HUNT) == time[2], "Sai lịch lúc %02d:%02d" % [time[0], time[1]])
		check(not board.is_open(1) and not board.is_open(2), "Hoạt động cần mạng lại mở")
	check(board.list[HUNT].schedule() == "11:00–14:00  ·  19:00–22:00", "Sai chữ của lịch: " + board.list[HUNT].schedule())
	# One run works at any hour, so nobody loses the whole day.
	set_time(28, 15)
	check(board.blocked(stage, HUNT).is_empty() and board.status(stage, HUNT) == "Ngoài giờ  ·  Còn 1 lượt bù", "Ngoài giờ không có lượt bù: " + board.status(stage, HUNT))
	play(stage, 1)
	check(board.runs_left(stage) == 2 and board.extra_left(stage) == 0, "Lượt bù trừ sai")
	check(board.blocked(stage, HUNT) == "Mở lại lúc 19:00" and not board.enter(stage, HUNT), "Vào được lượt thứ hai ngoài giờ: " + board.blocked(stage, HUNT))
	set_time(28, 23)
	check(board.blocked(stage, HUNT) == "Mở lại lúc 11:00 ngày mai", "Sai giờ mở ngày mai: " + board.blocked(stage, HUNT))
	set_time(28, 20)
	check(board.status(stage, HUNT) == "Đang mở  ·  Còn 2 lượt", "Sai trạng thái trong giờ: " + board.status(stage, HUNT))
	for left in [1, 0]:
		play(stage, 1)
		check(board.runs_left(stage) == left and saved(stage).activity_log.runs_left(RULES) == left, "Trừ hoặc lưu sai lượt")
	check(board.blocked(stage, HUNT) == "Hết lượt hôm nay" and not board.enter(stage, HUNT), "Vào được khi hết lượt")
	set_time(29, 0)
	check(board.runs_left(stage) == 3 and board.extra_left(stage) == 1 and board.blocked(stage, HUNT).is_empty(), "Sang ngày mới không đầy lại lượt")
	play(stage, 1)
	# A clock set back does not refill anything.
	set_time(28, 12)
	check(board.runs_left(stage) == 2, "Vặn lùi đồng hồ được thêm lượt")
	# All runs used at the open hour leave none for later.
	set_time(30, 12)
	for i in 3: play(stage, 1)
	set_time(30, 15)
	check(board.extra_left(stage) == 0 and board.blocked(stage, HUNT) == "Hết lượt hôm nay", "Còn lượt bù khi đã hết lượt")
	set_time(28, 12)
	stage.free()

# One short run, left through the exit.
func play(stage: CampusGame, kills: int) -> void:
	stand_by_instructor(stage)
	if not check(stage.dungeons.activities.enter(stage, HUNT), "Không vào thi được: " + stage.dungeons.activities.blocked(stage, HUNT)): return
	kill(stage, kills)
	stage.advance(TICK)
	stage.dungeons.leave(stage)

func check_entry() -> void:
	var stage := create_stage("entry.cfg", 25)
	var board := stage.dungeons.activities
	var progress := stage.progress
	for index in [1, 2]:
		stand_by_instructor(stage, index)
		check(board.blocked(stage, index) == Activities.NO_NETWORK and not board.enter(stage, index), "Hoạt động cần mạng cho vào")
		check(board.status(stage, index) == "Chưa mở" and board.leaderboard(stage, index, 0).is_empty(), "Hoạt động cần mạng có bảng xếp hạng")
	check(not board.blocked(stage, -1).is_empty() and not board.blocked(stage, 3).is_empty() and not board.enter(stage, 3), "Nhận hoạt động không có")
	# Too far from the board, then in a zone without one.
	var board_at: Vector2 = stage.npcs[stage.INSTRUCTORS[HUNT]].feet
	var far: Vector2 = stage.zone.gates[0].arrival
	for gate in stage.zone.gates:
		if gate.arrival.distance_to(board_at) > far.distance_to(board_at): far = gate.arrival
	stage.hero.position = stage.constrain(far)
	check(not stage.in_npc_range(stage.INSTRUCTORS[HUNT]) and not board.enter(stage, HUNT) and board.runs_left(stage) == 3, "Vào thi được khi đứng xa giáo viên")
	stage.jump_to(0)
	check(stage.INSTRUCTORS.all(func(id: int) -> bool: return not stage.npcs.has(id)), "Sân trường còn bảng hoạt động")
	check(not board.enter(stage, HUNT) and board.runs_left(stage) == 3 and stage.map_index == 0, "Vào thi được từ sân trường")
	stand_by_instructor(stage)
	progress.forest_complete = false
	check(board.blocked(stage, HUNT) == "Cần hoàn thành Rừng trúc" and not board.enter(stage, HUNT), "Vào thi khi chưa xong Rừng trúc")
	progress.forest_complete = true
	progress.story.chapter = 0
	progress.story.step = progress.story.Step.OFFER
	check(board.blocked(stage, HUNT) == "Cần mở " + stage.zones[7].title, "Vào thi khi chưa mở vùng: " + board.blocked(stage, HUNT))
	set_level(stage, 5)
	check(board.blocked(stage, HUNT) == "Cần mở " + stage.zones[stage.INSTRUCTOR_AREA].title and not board.enter(stage, HUNT), "Người mới vào thi khi khu đặt bảng còn khóa: " + board.blocked(stage, HUNT))
	progress.story.chapter = progress.story.chapters.size() - 1
	progress.story.step = progress.story.Step.COMPLETE
	check(board.blocked(stage, HUNT).is_empty(), "Người mới không vào được dải đầu: " + board.blocked(stage, HUNT))
	# A save that fails costs nothing.
	stage.save.load_error = ERR_CANT_CREATE
	check(not board.enter(stage, HUNT) and board.runs_left(stage) == 3 and not stage.dungeons.active and progress.activity_log.current.is_empty(), "Lưu hỏng nhưng vẫn mất lượt")
	stage.save.load_error = OK
	var before: Vector2 = stage.hero.position
	check(board.enter(stage, HUNT) and stage.dungeons.hunt and stage.map_index == stage.FOREST, "Không vào được dải của người mới")
	check(not board.enter(stage, HUNT) and board.blocked(stage, HUNT) == "Đang ở trong phó bản", "Vào thi hai lần")
	check(not stage.dungeons.tournament and stage.dungeons.boss(stage.dungeons.band).is_empty(), "Lượt thi bị coi là giải đấu")
	# Gates and every other way of travelling are shut.
	stage.hero.position = stage.zone.gates[0].at
	for i in 30: stage.advance(TICK)
	stage.transfer(0)
	stage.walk_to_zone(0)
	stage.replay_story()
	check(stage.map_index == stage.FOREST and stage.dungeons.hunt and stage.route_target < 0 and not stage.transition.visible, "Đi ra khỏi cuộc thi bằng cổng")
	stage.dungeons.leave(stage)
	check(is_back(stage, before) and not stage.dungeons.active and stage.dungeons.current() == null, "Không về đúng chỗ cũ")
	check(stage.encounters.drops_loot, "Bản đồ sau cuộc thi không rơi đồ")
	stage.free()

func check_score() -> void:
	var types := RULES.points
	check(RULES.score(0, false, 1) == types[0] and RULES.score(0, true, 1) == types[0] * RULES.elite_factor, "Sai điểm quái thường hoặc tinh anh")
	check(types[7] > types[1] and types[1] > types[0], "Quái khó hơn phải nhiều điểm hơn")
	check(RULES.bonus(4) == 0 and RULES.bonus(5) == 10 and RULES.bonus(24) == 40 and RULES.bonus(25) == 50 and RULES.bonus(500) == 50, "Sai mức cộng của chuỗi")
	check(RULES.score(0, false, 25) == roundi(types[0] * 1.5), "Sai điểm có chuỗi")
	var stage := create_stage("score.cfg", 25)
	var board := stage.dungeons.activities
	var log := stage.progress.activity_log
	check(board.enter(stage, HUNT), "Không vào thi được")
	check(stage.dungeons.seconds_left == 300.0 and stage.live_targets().size() == stage.targets.size(), "Sai giờ hoặc sai số quái khi vào")
	var kinds: Array = stage.encounters.active.spawns.map(func(spawn: Resource) -> int: return spawn.kind)
	var expected := 0
	for i in 6:
		fell(stage, i)
		stage.advance(TICK)
		expected += RULES.score(kinds[i], false, i + 1)
	check(log.current.score == expected and log.current.kills == 6 and board.streak == 6, "Sai điểm của sáu lần hạ đầu")
	# The fallen do not count again, and the streak runs out.
	wait(stage, RULES.streak_seconds + 0.1)
	check(log.current.score == expected and board.streak == 0 and board.streak_left == 0.0 and log.current.streak == 6, "Chuỗi không dứt hoặc quái chết được tính lại")
	wait(stage, RULES.respawn_seconds)
	check(stage.live_targets().size() == stage.targets.size(), "Quái không ra lại")
	fell(stage, 0)
	stage.advance(TICK)
	expected += RULES.score(kinds[0], stage.targets[0].elite, 1)
	check(log.current.score == expected and log.current.kills == 7, "Quái ra lại không được tính")
	# An elite comes back within the time of the rules.
	var elite := -1
	for i in 40:
		kill(stage, 1)
		wait(stage, 1.0)
		for j in stage.targets.size():
			if stage.targets[j].elite and stage.targets[j].hp > 0: elite = j
		if elite >= 0: break
	if check(elite >= 0, "Không có quái tinh anh"):
		wait(stage, RULES.streak_seconds + 0.1)
		expected = log.current.score + RULES.score(kinds[elite], true, 1)
		fell(stage, elite)
		stage.advance(TICK)
		check(log.current.score == expected, "Sai điểm quái tinh anh")
	check(stage.loot.piles.is_empty(), "Quái trong cuộc thi rơi đồ")
	stage.free()

func check_goals() -> void:
	var stage := create_stage("goals.cfg", 25)
	var board := stage.dungeons.activities
	var log := stage.progress.activity_log
	var band := board.band(stage)
	var goals := RULES.bands[band].goals
	check(board.goals(stage, band).size() == goals.size() and board.goals(stage, band).all(func(row: Dictionary) -> bool: return not row.paid), "Mốc đã nhận từ đầu ngày")
	# Each score, and how many goals are paid after it.
	var paid := 0
	for case in [[goals[0] - 1, 0], [goals[1], 2], [goals[1] + 1, 2]]:
		stand_by_instructor(stage)
		check(board.enter(stage, HUNT), "Không vào thi được")
		log.current.score = case[0]
		log.current.kills = 1
		var before := wallet(stage.progress)
		var experience := [stage.progress.level, stage.progress.exp]
		stage.dungeons.leave(stage)
		check(wallet(stage.progress) == added(before, pay(band, paid, case[1])), "Trả sai thưởng ở %d điểm" % case[0])
		check([stage.progress.level, stage.progress.exp] == experience, "Mốc điểm trả EXP")
		paid = case[1]
		check(log.goals_paid == paid and wallet(saved(stage)) == wallet(stage.progress), "Chưa lưu mốc hoặc phần thưởng")
		for i in goals.size(): check(board.goals(stage, band)[i].paid == (i < paid), "Sai dấu đã nhận của mốc %d" % (i + 1))
	# The next day pays again, and a run over midnight belongs to the day it started.
	set_time(29, 23, 0)
	stand_by_instructor(stage)
	check(board.enter(stage, HUNT), "Không vào thi được ngày hôm sau")
	log.current.score = goals[-1]
	log.current.kills = 1
	set_time(30, 0, 1)
	var before := wallet(stage.progress)
	stage.dungeons.leave(stage)
	check(wallet(stage.progress) == added(before, pay(band, 0, goals.size())), "Ngày mới không trả lại đủ mốc")
	check(log.day == "2026-12-29" and board.runs_left(stage) == 3 and log.paid_today() == 0, "Lượt qua nửa đêm tính sai ngày")
	set_time(28, 12)
	stage.free()

func check_endings() -> void:
	var stage := create_stage("endings.cfg", 25)
	var board := stage.dungeons.activities
	var progress := stage.progress
	var log := progress.activity_log
	var band := board.band(stage)
	var at: Vector2 = stage.hero.position
	# Out of time.
	check(board.enter(stage, HUNT), "Không vào thi được")
	kill(stage, 3)
	stage.advance(TICK)
	var score: int = log.current.score
	stage.dungeons.seconds_left = 0.05
	wait(stage, 0.1)
	check(stage.dungeons.over and stage.dungeons.won and stage.live_targets().is_empty() and log.current.is_empty(), "Hết giờ mà lượt chưa kết thúc")
	check(log.records[band][0].score == score and log.records[band][0].kills == 3 and board.result.contains("Kỷ lục mới"), "Hết giờ mà mất điểm")
	check(board.headline(stage).begins_with("Kết thúc") and board.detail(stage) == board.result, "Sai chữ sau lượt")
	# Nobody comes back while the result is on screen.
	wait(stage, RULES.respawn_seconds + 0.5)
	check(stage.dungeons.over and stage.live_targets().is_empty(), "Quái sống lại trong màn kết quả")
	kill(stage, 3)
	wait(stage, stage.dungeons.HUNT_RESULT_SECONDS - RULES.respawn_seconds)
	check(is_back(stage, at) and not stage.dungeons.active and log.records[band].size() == 1, "Hết giờ không tự về hoặc ghi hai lần")
	# Defeat keeps the score, costs no charm and leads back to the instructor.
	progress.inventory[stage.Economy.REVIVE] = 2
	stand_by_instructor(stage)
	check(board.enter(stage, HUNT), "Không vào được lượt thứ hai")
	log.current.score = RULES.bands[band].goals[0] - 1
	var before := wallet(progress)
	fell(stage, 0)
	fall(stage)
	check(stage.revival.waiting and stage.dungeons.over and log.current.is_empty(), "Gục mà lượt chưa kết thúc")
	check(wallet(progress) == added(before, pay(band, 0, 1)), "Gục làm mất phần thưởng đã đạt")
	stage.revival.choose(stage, true)
	check(is_back(stage, at) and not stage.revival.waiting and stage.life == stage.max_life and progress.inventory[stage.Economy.REVIVE] == 2, "Gục xong không về cạnh bảng hoặc mất bùa")
	check(wallet(progress) == added(before, pay(band, 0, 1)) and board.runs_left(stage) == 1, "Trả thưởng hai lần hoặc sai lượt sau khi gục")
	# Leaving before the first kill gives the run back.
	stand_by_instructor(stage)
	check(board.enter(stage, HUNT) and board.runs_left(stage) == 0 and saved(stage).activity_log.runs_left(RULES) == 0, "Chưa trừ lượt khi vào")
	stage.dungeons.leave(stage)
	check(board.runs_left(stage) == 1 and saved(stage).activity_log.runs_left(RULES) == 1, "Rời khi chưa hạ quái mà vẫn mất lượt")
	set_time(29, 15)
	stand_by_instructor(stage)
	check(board.enter(stage, HUNT) and board.extra_left(stage) == 0, "Không vào được lượt bù")
	fall(stage)
	stage.revival.choose(stage, false)
	check(is_back(stage, at), "Gục rồi chọn về mà không về cạnh bảng")
	check(board.runs_left(stage) == 3 and board.extra_left(stage) == 1, "Lượt bù không được trả lại")
	set_time(28, 12)
	stage.free()

# The disk refuses at the bell. The score stays on screen and is paid once it works again.
func check_late_save() -> void:
	var stage := create_stage("late.cfg", 25)
	var board := stage.dungeons.activities
	var log := stage.progress.activity_log
	check(board.enter(stage, HUNT), "Không vào thi được")
	kill(stage, 3)
	stage.advance(TICK)
	var score: int = log.current.score
	stage.save.load_error = ERR_CANT_CREATE
	stage.dungeons.seconds_left = TICK * 0.5
	stage.advance(TICK)
	check(stage.dungeons.over and board.detail(stage).begins_with("%d điểm" % score), "Lưu hỏng lúc hết giờ thì không thấy điểm: " + board.detail(stage))
	stage.save.load_error = OK
	wait(stage, board.RETRY_SECONDS + 0.1)
	check(log.current.is_empty() and board.detail(stage) == board.result and log.records[board.band(stage)][0].score == score, "Lưu lại được mà chưa chốt lượt")
	stage.free()

# The save on disk is what a closed game leaves behind.
func check_closed_game() -> void:
	var stage := create_stage("closed.cfg", 25)
	var board := stage.dungeons.activities
	var band := board.band(stage)
	check(board.enter(stage, HUNT), "Không vào thi được")
	kill(stage, 2)
	wait(stage, 1.2)
	var score: int = stage.progress.activity_log.current.score
	check(saved(stage).activity_log.current.score == score, "Điểm đang có chưa được lưu sau một giây")
	stage.progress.activity_log.current.score = RULES.bands[band].goals[1]
	fell(stage, 5)
	stage.advance(TICK)
	score = stage.progress.activity_log.current.score
	var before := wallet(stage.progress)
	stage.free()
	stage = open_stage("closed.cfg")
	board = stage.dungeons.activities
	check(stage.map_index == 0 and stage.progress.activity_log.current.score == score and board.blocked(stage, HUNT) == "Đang chốt lượt trước", "Mất lượt đang thi khi tắt game")
	# The disk refuses once. Nothing is paid until a save works.
	stage.save.load_error = ERR_CANT_CREATE
	stage.advance(TICK)
	check(wallet(stage.progress) == before and not stage.progress.activity_log.current.is_empty(), "Lưu hỏng mà vẫn trả thưởng")
	stage.save.load_error = OK
	wait(stage, 1.2)
	var after := added(before, pay(band, 0, RULES.bands[band].reached(score)))
	check(wallet(stage.progress) == after and stage.progress.activity_log.current.is_empty(), "Mở lại game không chốt lượt cũ")
	check(stage.progress.activity_log.records[band][0].score == score and board.runs_left(stage) == 2, "Mở lại game sai kỷ lục hoặc sai lượt")
	wait(stage, 1.5)
	stage.free()
	stage = open_stage("closed.cfg")
	wait(stage, 1.2)
	check(wallet(stage.progress) == after and stage.progress.activity_log.records[band].size() == 1, "Mở game lần nữa lại được trả thưởng")
	# Closed before the first kill.
	stand_by_instructor(stage)
	check(stage.dungeons.activities.enter(stage, HUNT), "Không vào thi được")
	stage.free()
	stage = open_stage("closed.cfg")
	stage.advance(TICK)
	check(stage.dungeons.activities.runs_left(stage) == 2, "Tắt game khi chưa hạ quái mà vẫn mất lượt")
	stage.free()

func check_records() -> void:
	var stage := create_stage("records.cfg", 25)
	var board := stage.dungeons.activities
	var log := stage.progress.activity_log
	var places := []
	for score in [50, 80, 20, 80, 60, 70, 10]:
		log.day = "2026-12-28"
		log.current = {"band": 2, "score": score, "kills": score / 10, "streak": 1, "extra": false}
		places.append(log.finish())
	check(places == [1, 1, 3, 2, 3, 3, 0], "Sai hạng của kỷ lục: %s" % [places])
	var rows := board.leaderboard(stage, HUNT, 2)
	check(rows.map(func(row: Dictionary) -> int: return row.score) == [80, 80, 70, 60, 50], "Sai thứ tự bảng xếp hạng")
	check(rows[0].place == 1 and rows[4].place == 5 and rows.all(func(row: Dictionary) -> bool: return row.name == stage.player_name), "Bảng xếp hạng có tên lạ")
	check(board.leaderboard(stage, HUNT, 3).is_empty(), "Kỷ lục lẫn giữa các dải")
	stage.free()

# The farm, the hunt and the chapters behind the contest stay as they were.
func check_farm() -> void:
	var stage := create_stage("farm.cfg", 35)
	var progress := stage.progress
	progress.quests.counts[progress.quests.HUNT.id] = 5
	var story := [progress.story.snapshot(), progress.s05.snapshot(), progress.quests.counts.duplicate()]
	var board := stage.dungeons.activities
	check(board.enter(stage, HUNT) and stage.map_index == 13 and stage.director.event == null, "Không vào được dải 30")
	kill(stage, 4)
	wait(stage, 1.0)
	stage.dungeons.leave(stage)
	check([progress.story.snapshot(), progress.s05.snapshot(), progress.quests.counts] == story, "Cuộc thi làm đổi cốt truyện hoặc việc săn")
	stage.jump_to(13)
	check(stage.encounters.active == stage.zone.encounter and stage.encounters.drops_loot, "Bãi săn không trở lại như cũ")
	# A dungeon after a contest follows its own rules.
	stage.transfer(12)
	stage.hero.position = stage.constrain(stage.npcs[stage.Npc.COORDINATOR].feet + Vector2(-120, 60))
	check(stage.dungeons.enter(stage, 1) and not stage.dungeons.hunt and stage.encounters.drops_loot and stage.dungeons.current() == stage.dungeons.list[1], "Phó bản sau cuộc thi sai luật")
	stage.free()

func check_saves() -> void:
	var file := HuntSave.new(test_dir + "/save.cfg")
	check(file.checkpoint() == OK, "Không lưu được")
	var config := ConfigFile.new()
	config.load(file._path)
	config.erase_section_key(HuntSave.SECTION, "activities")
	config.save(file._path)
	var loaded := HuntSave.new(file._path)
	check(loaded.load_error == OK and loaded.progress.activity_log.runs_left(RULES) == 3 and loaded.progress.activity_log.records.is_empty(), "Save cũ chưa có hoạt động không mở được")
	var row := {"score": 90, "kills": 9, "streak": 3, "day": "2026-12-27"}
	var good := {"day": "2026-12-28", "used": 2, "extra_used": 1, "goals_paid": 2, "records": {2: [row]}, "current": {}}
	config.set_value(HuntSave.SECTION, "activities", good)
	config.save(file._path)
	loaded = HuntSave.new(file._path)
	check(loaded.load_error == OK and loaded.progress.activity_log.snapshot() == good and loaded.checkpoint() == OK, "Save mới không giữ đủ dữ liệu")
	check(HuntSave.new(file._path).progress.activity_log.snapshot() == good, "Lưu lại làm đổi dữ liệu")
	config.set_value(HuntSave.SECTION, "activities", good.merged({"day": "", "current": {"band": 2, "score": 9, "kills": 1, "streak": 1, "extra": false}}, true))
	config.save(file._path)
	loaded = HuntSave.new(file._path)
	check(loaded.load_error == OK and loaded.progress.activity_log.current.is_empty(), "Giữ lại lượt thi không có ngày")
	# Fewer runs a day in a later version must not reject the save.
	good.used = 9
	config.set_value(HuntSave.SECTION, "activities", good)
	config.save(file._path)
	check(HuntSave.new(file._path).progress.activity_log.runs_left(RULES) == 0, "Save có nhiều lượt hơn luật không mở được")
	for bad in [{"day": "hôm nay"}, {"used": -1}, {"used": "2"}, {"goals_paid": 1.5}, {"records": {"2": [row]}}, {"records": {2: [{"score": 9}]}}, {"records": {2: [row, row, row, row, row, row]}}, {"current": {"band": 2}}, {"current": 3}]:
		config.set_value(HuntSave.SECTION, "activities", good.merged(bad, true))
		config.save(file._path)
		check(HuntSave.new(file._path).load_error == ERR_INVALID_DATA, "Nhận dữ liệu hỏng: %s" % [bad])

# Auto plays one whole run from the instructor and back.
func check_auto(class_id: StringName) -> void:
	for level in [15, 45, 75]:
		var stage := create_stage("auto_%s_%d.cfg" % [class_id, level], level, class_id)
		for id in stage.progress.lessons.book: stage.progress.lessons.levels[id] = 5
		Loadout.dress(stage)
		seed(level)
		stage.combat.rng.seed = level
		stage.encounters.elite_rng.seed = level
		var board := stage.dungeons.activities
		var band := board.band(stage)
		check(board.enter(stage, HUNT), "%s cấp %d không vào được: %s" % [class_id, level, board.blocked(stage, HUNT)])
		var steps := 0
		while stage.dungeons.active and steps < 60 * 320:
			if not stage.auto_enabled and not stage.dungeons.over: stage.toggle_auto()
			stage.life = stage.max_life
			stage.advance(TICK)
			steps += 1
		var best: Array = stage.progress.activity_log.records.get(band, [])
		if not check(best.size() == 1 and stage.map_index == stage.INSTRUCTOR_AREA, "%s cấp %d không chơi trọn lượt" % [class_id, level]): continue
		var reached := RULES.bands[band].reached(best[0].score)
		print("%s cấp %d: %d điểm, hạ %d, chuỗi %d, mốc %d/%d" % [class_id, level, best[0].score, best[0].kills, best[0].streak, reached, RULES.bands[band].goals.size()])
		check(reached >= 2, "Auto của %s cấp %d chỉ đạt mốc %d" % [class_id, level, reached])
		stage.free()

func run() -> void:
	started = true
	Clock.read = func() -> Dictionary: return now
	if check(DirAccess.make_dir_absolute(test_dir) == OK, "Không tạo được thư mục save thử"):
		var only := ""
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--only="): only = argument.get_slice("=", 1)
		if only in ["", "rules"]:
			for case in [check_data, check_schedule, check_entry, check_score, check_goals, check_endings, check_late_save, check_closed_game, check_records, check_farm, check_saves]: case.call()
		for class_id: StringName in [&"brawler", &"summoner", &"caster", &"guardian"]:
			if only in ["", String(class_id)]: check_auto(class_id)
	finish()

func finish() -> void:
	finished = true
	# This function belongs to the test and must not outlive it.
	Clock.read = Time.get_datetime_dict_from_system
	if DirAccess.dir_exists_absolute(test_dir):
		for file_name in DirAccess.get_files_at(test_dir):
			DirAccess.remove_absolute(test_dir + "/" + file_name)
		DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: activity hours, daily runs, entry, bands, score, goals, endings, records and saves")
	quit(1 if failures > 0 else 0)
