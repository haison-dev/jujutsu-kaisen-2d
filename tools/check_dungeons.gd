extends SceneTree

# godot --headless --script res://tools/check_dungeons.gd
# Add -- --only=rules, or --only=<class> to run one part.
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const TICK := 1.0 / 60.0
const Loadout := preload("res://tools/combat_loadout.gd")
# Far more than any class needs with the first wave coming back. A run may last thirty minutes.
const AUTO_SECONDS := 600.0

var test_dir := "user://dungeons_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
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
		push_error("check_dungeons: " + note)
	return condition

# A character with the whole story behind them, standing at the board of one region.
func create_stage(file_name: String, level: int, haven: int, class_id := &"brawler") -> CampusGame:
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
	set_level(stage, level)
	stage.transfer(haven)
	stand_by_board(stage)
	return stage

func set_level(stage: CampusGame, level: int) -> void:
	stage.progress.level = level
	stage.progress.exp = 0
	stage.progress.exp_cents = 0
	stage.progress.earned_points = (level - 1) * stage.progress.GROWTH.points_per_level
	stage.max_life = stage.progress.max_life
	stage.life = stage.max_life

func stand_by_board(stage: CampusGame) -> void:
	stage.hero.position = stage.constrain(stage.npcs[stage.Npc.COORDINATOR].feet + Vector2(-120, 60))

func clear_wave(stage: CampusGame) -> void:
	for actor in stage.targets:
		for i in 60:
			if actor.hp > 0: actor.take_hit(actor.max_hp)

# Everyone up now falls, and the next wave comes.
func reach_last_wave(stage: CampusGame) -> void:
	while stage.dungeons.wave < stage.dungeons.waves:
		clear_wave(stage)
		stage.advance(TICK)

func first_wave(stage: CampusGame) -> Array:
	var group := []
	for i in stage.targets.size():
		if stage.encounters.active.spawns[i].wave == 0: group.append(stage.targets[i])
	return group

func boss_of(stage: CampusGame) -> Node2D:
	for actor in stage.targets:
		if actor.boss and actor.hp > 0: return actor
	return null

func fell(actor: Node2D) -> void:
	for i in 60:
		if actor.hp > 0: actor.take_hit(actor.max_hp)

# The player cannot fall while the clock runs.
func wait(stage: CampusGame, seconds: float) -> void:
	for i in roundi(seconds / TICK):
		stage.life = stage.max_life
		stage.advance(TICK)

func check_bands() -> void:
	var stage := create_stage("bands.cfg", 20, 7)
	var dungeons := stage.dungeons
	check(dungeons.valid() and dungeons.BANDS.size() == 6 and dungeons.BANDS.size() == stage.progress.dungeon_log.BAND_COUNT, "Cần sáu dải phó bản")
	check(dungeons.BANDS.front().x == 20 and dungeons.BANDS.back().y == 80, "Các dải phải phủ cấp 20 tới 80")
	for level in range(1, 100):
		var expected := -1 if level < 20 or level > 80 else mini((level - 20) / 10, 5)
		check(dungeons.band_for_level(level) == expected, "Cấp %d vào sai dải" % level)
	for band in dungeons.BANDS.size():
		check(not dungeons.title(band).is_empty() and not dungeons.boss(band).is_empty() and dungeons.reward(band).contains("EXP"), "Dải %d thiếu thông tin" % band)
		var run = dungeons.list[band]
		var zone: Resource = stage.zones[run.area]
		check(stage.zones[run.haven].is_haven and stage.zones[run.haven].region == zone.region or band == 0, "Dải %d mượn sai vùng" % band)
		check(run.seconds == 1800.0 and run.health_growth > 0.0 and run.health_limit > 1.0, "Dải %d sai thời lượng hoặc mức tăng máu" % band)
		check(run.points > (dungeons.list[band - 1].points if band > 0 else 0), "Điểm boss của dải %d phải cao hơn dải trước" % band)
		var bosses := 0
		for spawn in run.fight.spawns:
			check(zone.yard.has_point(spawn.position) and zone.constrain(spawn.position) == spawn.position, "%s đứng ngoài vùng đi được" % spawn.id)
			check(spawn.position.distance_to(zone.gates[0].arrival) > 200.0, "%s đứng sát chỗ vào" % spawn.id)
			if spawn.hp > 0:
				bosses += 1
				check(spawn.wave == run.fight.last_wave, "Boss của dải %d phải ở đợt cuối" % band)
		check(bosses == 1, "Dải %d cần đúng một boss" % band)
		check(run.fight.last_wave == 2 and run.fight.spawns.filter(func(spawn: Resource) -> bool: return spawn.wave == 2).size() == 1, "Dải %d phải có ba ải, ải 3 chỉ có boss" % band)
		var group: Array = stage.encounters._event_group(run.fight)
		for i in group.size(): check(group[i].boss == (run.fight.spawns[i].wave == 2), "Dải %d: %s đứng sai ải" % [band, run.fight.spawns[i].id])
		# Players of the whole band still get EXP from these enemies.
		for level in [run.levels.x, run.levels.y]: check(stage.progress.GROWTH.damage_exp_cents(level, run.fight.mob_level, false, 100, 0, 100) > 0, "Quái ở dải %d không cho EXP ở cấp %d" % [band, level])
	for i in range(dungeons.BANDS.size(), dungeons.list.size()):
		var cup = dungeons.list[i]
		check(cup.seconds == 480.0 and cup.health_growth == 0.0 and cup.points == 0, "Giải đấu %s không được theo luật phó bản" % cup.levels)
	stage.free()

func check_entry() -> void:
	var stage := create_stage("entry.cfg", 19, 7)
	var dungeons := stage.dungeons
	var progress := stage.progress
	check(dungeons.blocked(stage, 0) == "Cần cấp 20" and not dungeons.enter(stage, 0), "Vào được khi thiếu cấp")
	set_level(stage, 30)
	check(dungeons.blocked(stage, 0) == "Đã vượt cấp 29" and not dungeons.enter(stage, 0), "Vào được khi đã vượt cấp")
	check(not dungeons.blocked(stage, 99).is_empty() and not dungeons.blocked(stage, -1).is_empty(), "Nhận dải không có")
	set_level(stage, 35)
	progress.story.chapter = progress.story.index_of("s06")
	progress.story.step = progress.story.Step.SEARCH
	check(dungeons.blocked(stage, 1) == "Cần mở " + stage.zones[12].title and not dungeons.enter(stage, 1), "Vào được khi chưa mở vùng")
	set_level(stage, 25)
	check(dungeons.blocked(stage, 0).is_empty(), "Đủ điều kiện mà vẫn khóa: " + dungeons.blocked(stage, 0))
	stage.hero.position = stage.zone.gates[0].arrival
	check(not dungeons.enter(stage, 0) and progress.dungeon_runs_left(0) == 3, "Vào được khi đứng xa bảng")
	stand_by_board(stage)
	var snapshot := progress.dungeon_log.snapshot()
	check(progress.start_dungeon(0, func() -> Error: return ERR_CANT_CREATE) == ERR_CANT_CREATE and progress.dungeon_log.snapshot() == snapshot, "Lưu hỏng nhưng vẫn mất lượt")
	for left in [2, 1, 0]:
		var before: Vector2 = stage.hero.position
		check(dungeons.enter(stage, 0) and progress.dungeon_runs_left(0) == left, "Không vào được hoặc trừ sai lượt")
		check(HuntSave.new(stage.save_path).progress.dungeon_runs_left(0) == left, "Chưa lưu lượt đã dùng khi vào")
		check(not dungeons.enter(stage, 0) and dungeons.blocked(stage, 0) == "Đang ở trong phó bản", "Vào phó bản hai lần")
		dungeons.leave(stage)
		check(stage.map_index == 7 and stage.hero.position == before and not dungeons.active and stage.targets.is_empty(), "Không về đúng chỗ cũ")
	check(dungeons.blocked(stage, 0) == "Hết lượt hôm nay" and not dungeons.enter(stage, 0), "Vào được khi hết lượt")
	# The next morning.
	progress.dungeon_log.day = "2020-01-01"
	check(progress.dungeon_runs_left(0) == 3 and dungeons.enter(stage, 0) and progress.dungeon_runs_left(0) == 2, "Sang ngày mới không đầy lại lượt")
	dungeons.leave(stage)
	# A clock set back does not refill anything.
	progress.dungeon_log.restore({"day": "2099-01-01", "used": {0: 3}})
	check(progress.dungeon_runs_left(0) == 0, "Vặn lùi đồng hồ được thêm lượt")
	stage.free()

func check_run() -> void:
	var stage := create_stage("run.cfg", 25, 7)
	var dungeons := stage.dungeons
	var progress := stage.progress
	var scenes := stage.director.Scene
	# A chapter is waiting on the same ground, and a hunt is open. Neither may notice the run.
	progress.s05.restore({"step": 2, "clues": 3, "identified": false}, true)
	progress.story.chapter = progress.story.index_of("s05")
	progress.story.step = progress.story.Step.BOSS
	progress.quests.counts[progress.quests.HUNT.id] = 5
	stand_by_board(stage)
	var story := [progress.story.snapshot(), progress.s05.snapshot(), progress.quests.counts.duplicate()]
	check(dungeons.enter(stage, 0), "Không vào được phó bản")
	check(stage.map_index == 10 and stage.director.event == null and stage.director.scene == scenes.NONE, "Trận cốt truyện chạy trong phó bản")
	check(dungeons.wave == 1 and dungeons.waves == 3 and dungeons.seconds_left > 1799.0, "Sai đợt hoặc sai giờ khi vào")
	check(stage.guide.covers(stage) and stage.guide.goals(stage)[0].contains(" 1/3 · Còn 6"), "Bảng mục tiêu sai: " + stage.guide.goals(stage)[0])
	# Gates are shut, and every other way of travelling too.
	check(not stage.portals[0].visible and not stage.portals[1].visible, "Cổng vẫn hiện trong phó bản")
	stage.hero.position = stage.zone.gates[0].at
	for i in 60: stage.advance(TICK)
	stage.transfer(9)
	stage.walk_to_zone(7)
	stage.replay_story()
	check(stage.map_index == 10 and dungeons.active and stage.route_target < 0 and not stage.transition.visible, "Đi ra khỏi phó bản bằng cổng")
	check(stage.home_area() == 7, "Khu về của phó bản sai")
	for wave in range(1, dungeons.waves + 1):
		check(dungeons.wave == wave and stage.live_targets().size() == stage.encounters.wave_size(wave - 1), "Sai số quái ở đợt %d" % wave)
		if wave == dungeons.waves: break
		clear_wave(stage)
		stage.advance(TICK)
	var experience := [0.0]
	progress.experience_gained.connect(func(amount: float, _levels: int) -> void: experience[0] = maxf(experience[0], amount))
	var stones: int = progress.inventory.get(stage.Economy.STONE, 0)
	var yen := progress.yen
	clear_wave(stage)
	stage.advance(TICK)
	var run = dungeons.list[0]
	check(dungeons.won and dungeons.over and is_equal_approx(experience[0], run.exp), "Thắng nhưng sai EXP thưởng")
	check(progress.yen == yen + run.yen and progress.inventory.get(stage.Economy.STONE, 0) == stones + run.stones, "Thắng nhưng sai Yên hoặc đá thưởng")
	var chest: String = preload("res://world/equipment/chests.gd").id_for(run.levels.x)
	check(progress.inventory.get(chest, 0) == 1, "Thắng phó bản mà không có đúng một rương")
	var paid := [progress.yen, progress.inventory.duplicate()]
	for i in 120: stage.advance(TICK)
	dungeons.leave(stage)
	check(progress.yen == paid[0] and progress.inventory.get(chest, 0) == 1, "Trả thưởng hai lần")
	check(HuntSave.new(stage.save_path).progress.yen == paid[0], "Chưa lưu phần thưởng")
	check([progress.story.snapshot(), progress.s05.snapshot(), progress.quests.counts] == story, "Phó bản làm đổi cốt truyện hoặc việc săn")
	check(stage.map_index == 7 and stage.portals[0].visible, "Không về Phố ga")
	# The ground behind the board is back to normal.
	stage.transfer(10)
	check(stage.director.event == progress.s05.mission and stage.encounters.active == progress.s05.mission.fight, "Trận S05 không trở lại sau phó bản")
	stage.free()

# The first wave returns for as long as the boss lives, tougher every time.
func check_returns() -> void:
	var stage := create_stage("returns.cfg", 25, 7)
	var dungeons := stage.dungeons
	var purse := stage.progress.dungeon_log
	check(dungeons.enter(stage, 0), "Không vào được phó bản")
	check(dungeons.seconds_left == 1800.0, "Lượt không bắt đầu ở 30 phút")
	dungeons.seconds_left = 1000.0
	var clock := func() -> float: return snappedf(1000.0 - dungeons.seconds_left, 0.01)
	var rest: float = dungeons.current().fight.respawn_seconds
	var mobs := first_wave(stage)
	var health := mobs.map(func(actor: Node2D) -> int: return actor.max_hp)
	clear_wave(stage)
	wait(stage, rest * 2.0)
	check(dungeons.wave == 2 and stage.encounters.wave_left(0) == 0 and dungeons.returns == 0, "Ải 1 hồi sinh trước khi boss ra")
	clear_wave(stage)
	stage.advance(TICK)
	var boss := boss_of(stage)
	check(dungeons.wave == 3 and boss != null and stage.encounters.wave_left(0) == 0, "Dọn ải 2 mà boss chưa ra")
	check(is_equal_approx(clock.call(), snappedf(rest * 2.0 + TICK, 0.01)), "Chuyển ải làm đồng hồ chạy lại: đã trôi %.2f giây" % clock.call())
	for turn in range(1, 4):
		wait(stage, rest - 0.5)
		check(dungeons.returns == turn - 1 and stage.encounters.wave_left(0) == 0, "Ải 1 hồi sinh quá sớm ở lần %d" % turn)
		wait(stage, 1.0)
		var factor := 1.0 + 0.1 * turn
		check(dungeons.returns == turn and is_equal_approx(dungeons.health_factor, factor), "Sai cấp máu ở lần %d" % turn)
		for i in mobs.size():
			check(mobs[i].hp == mobs[i].max_hp and mobs[i].max_hp == roundi(health[i] * factor), "Sai máu quái %d ở lần %d" % [i, turn])
		check(first_wave(stage) == mobs and boss.hp > 0 and boss_of(stage) == boss, "Hồi sinh làm đổi quái hoặc boss")
		# A lock and nails from before must survive the return.
		stage.auto_combat.select_target(stage.targets.find(mobs[0]), stage.targets, true)
		mobs[0].pin(2)
		for i in range(1, mobs.size()): fell(mobs[i])
		wait(stage, rest * 1.5)
		check(dungeons.returns == turn and stage.encounters.wave_left(0) == 1, "Ải 1 hồi sinh khi chưa bị dọn sạch")
		fell(mobs[0])
		stage.advance(TICK)
		check(stage.selected_target < 0 and mobs[0].nails == 0 or stage.targets[stage.selected_target].hp > 0, "Còn khóa mục tiêu đã gục")
	dungeons.returns = 500
	wait(stage, rest + 0.5)
	check(mobs[0].max_hp == roundi(health[0] * dungeons.current().health_limit), "Máu quái vượt trần")
	# The boss alone ends the run.
	check(dungeons.seconds_left < 1000.0, "Hồi sinh làm đồng hồ chạy lại")
	fell(boss)
	stage.advance(TICK)
	check(dungeons.won and stage.live_targets().is_empty() and purse.points == dungeons.current().points, "Hạ boss mà lượt chưa thắng hoặc sai điểm")
	wait(stage, rest * 2.0)
	check(stage.live_targets().is_empty() and dungeons.returns == 501, "Boss chết mà ải 1 vẫn hồi sinh")
	dungeons.leave(stage)
	check(purse.points == dungeons.list[0].points and HuntSave.new(stage.save_path).progress.dungeon_log.points == purse.points, "Cộng điểm hai lần hoặc chưa lưu điểm")
	check(dungeons.enter(stage, 0) and dungeons.returns == 0 and dungeons.health_factor == 1.0, "Lượt sau còn cấp máu của lượt trước")
	for i in mobs.size(): check(mobs[i].max_hp == health[i] and mobs[i].hp == health[i], "Lượt sau còn máu tăng của lượt trước")
	# Out of time while the boss still stands.
	reach_last_wave(stage)
	wait(stage, rest + 0.5)
	dungeons.seconds_left = 0.05
	wait(stage, 0.2)
	check(dungeons.over and not dungeons.won and stage.live_targets().is_empty(), "Hết giờ còn boss mà lượt chưa kết thúc")
	wait(stage, dungeons.LOST_SECONDS + 0.5)
	check(stage.map_index == 7 and purse.points == dungeons.list[0].points, "Hết giờ mà vẫn có điểm")
	stage.free()

# A radius around the first wave keeps Auto there. Without one it goes for the boss.
func check_auto_radius() -> void:
	var stage := create_stage("radius.cfg", 25, 7)
	for id in stage.progress.lessons.book: stage.progress.lessons.levels[id] = 5
	Loadout.dress(stage)
	check(stage.dungeons.enter(stage, 0), "Không vào được phó bản")
	reach_last_wave(stage)
	var mobs := first_wave(stage)
	stage.hero.position = stage.constrain(mobs[0].home)
	stage.settings.values.radius = 500
	stage.toggle_auto()
	for actor in mobs.slice(1): actor.hp = 0
	var hits := [0]
	mobs[0].damaged.connect(func(_amount: int, _critical: bool) -> void: hits[0] += 1)
	wait(stage, 12.0)
	check(hits[0] > 0 and stage.dungeons.returns > 0, "Auto có phạm vi không ở lại ải 1")
	stage.settings.values.radius = 0
	wait(stage, 3.0)
	check(stage.auto_target >= 0 and not stage.targets[stage.auto_target] in mobs, "Auto kẹt ở ải 1 khi không giới hạn phạm vi")
	stage.free()

func check_tournament() -> void:
	var stage := create_stage("cup.cfg", 45, 15)
	var dungeons := stage.dungeons
	check(dungeons.enter_tournament(stage) and dungeons.tournament, "Không vào được giải: " + dungeons.tournament_blocked(stage))
	check(dungeons.seconds_left == 480.0, "Giải đấu sai thời lượng")
	reach_last_wave(stage)
	wait(stage, 12.0)
	check(dungeons.wave == dungeons.waves and stage.live_targets().size() == 1 and dungeons.returns == 0, "Đối thủ giải đấu hồi sinh")
	clear_wave(stage)
	stage.advance(TICK)
	check(dungeons.won and stage.progress.dungeon_log.points == 0, "Giải đấu chưa thắng hoặc cộng điểm phó bản")
	stage.free()

func check_losses() -> void:
	var stage := create_stage("losses.cfg", 25, 7)
	var dungeons := stage.dungeons
	var progress := stage.progress
	progress.inventory[stage.Economy.REVIVE] = 2
	var stock := progress.inventory.duplicate()
	var yen := progress.yen
	for on_site in [false, true]:
		check(dungeons.enter(stage, 0), "Không vào được phó bản")
		stage.safe_time = 0.0
		for i in 200:
			stage.hurt = 0.0
			if stage.receive_damage(99999, Vector2.ZERO, true): break
		check(stage.revival.waiting and dungeons.over and not dungeons.won, "Gục mà lượt chưa kết thúc")
		stage.revival.choose(stage, on_site)
		check(stage.map_index == 7 and not dungeons.active and not stage.revival.waiting and stage.life == stage.max_life, "Gục xong không về khu an toàn")
	check(progress.inventory == stock and progress.yen == yen and progress.dungeon_log.points == 0, "Gục trong phó bản làm mất đồ")
	check(progress.dungeon_runs_left(0) == 1, "Gục không tính lượt")
	check(dungeons.enter(stage, 0), "Không vào được lượt thứ ba")
	dungeons.seconds_left = 0.05
	stage.safe_time = 999.0
	for i in 10: stage.advance(TICK)
	check(dungeons.over and not dungeons.won and stage.live_targets().is_empty(), "Hết giờ mà lượt chưa kết thúc")
	for i in 60 * 7: stage.advance(TICK)
	check(stage.map_index == 7 and progress.yen == yen, "Hết giờ không tự về khu an toàn")
	stage.free()

func check_unsaved_reward() -> void:
	var stage := create_stage("unsaved.cfg", 25, 7)
	var progress := stage.progress
	var level := progress.level
	var yen := progress.yen
	var stock := progress.inventory.duplicate()
	var items: Dictionary[String, int] = {"enhancement_stone": 4}
	check(progress.finish_dungeon(1000, 50, items, func() -> Error: return ERR_CANT_CREATE) == ERR_CANT_CREATE, "Lưu hỏng mà vẫn báo xong")
	check(progress.level == level and progress.exp == 0 and progress.yen == yen and progress.inventory == stock, "Lưu hỏng mà vẫn trả thưởng")
	# The same through a run. The reward waits for a save that works, and comes once.
	var dungeons := stage.dungeons
	var purse := progress.dungeon_log
	check(dungeons.enter(stage, 0), "Không vào được phó bản")
	reach_last_wave(stage)
	stage.save.load_error = ERR_CANT_CREATE
	fell(boss_of(stage))
	yen = progress.yen
	wait(stage, 0.5)
	check(dungeons.won and purse.points == 0 and progress.yen == yen, "Lưu hỏng mà vẫn cộng điểm")
	stage.save.load_error = OK
	wait(stage, 1.0)
	check(purse.points == dungeons.current().points, "Lưu lại được mà chưa cộng điểm")
	wait(stage, 3.0)
	dungeons.leave(stage)
	check(purse.points == dungeons.list[0].points and progress.yen >= yen + dungeons.list[0].yen, "Cộng điểm sai sau khi lưu lại")
	stage.free()

func check_redeem() -> void:
	var stage := create_stage("redeem.cfg", 25, 7)
	var dungeons := stage.dungeons
	var progress := stage.progress
	var purse := progress.dungeon_log
	var shop = dungeons.PointShop
	for id: String in shop.PRICES:
		check(shop.PRICES[id] > 0 and dungeons.ItemInfo.supply_name(id) != id, "Món đổi điểm không hợp lệ: " + id)
		check(not id.begins_with("gem/") or progress.gear.GEMS.is_gem(id), "Ngọc không có thật: " + id)
	var stone: String = stage.Economy.STONE
	var price: int = shop.PRICES[stone]
	progress.inventory.clear()
	purse.points = price * 3 - 1
	var refused := func(id: String, quantity: int, reason: String) -> void:
		var before := [purse.points, progress.inventory.duplicate()]
		check(dungeons.redeem_blocked(stage, id, quantity) == reason, "Sai lý do: " + dungeons.redeem_blocked(stage, id, quantity))
		check(not dungeons.redeem(stage, id, quantity) and [purse.points, progress.inventory] == before, "Đổi hỏng mà vẫn mất đồ: " + reason)
	refused.call("domain_shard", 1, "Không đổi được món này")
	refused.call(stone, 0, "Mỗi lần đổi từ 1 đến 99 món")
	refused.call(stone, -5, "Mỗi lần đổi từ 1 đến 99 món")
	refused.call(stone, 100, "Mỗi lần đổi từ 1 đến 99 món")
	refused.call(stone, 3, "Còn thiếu 1 điểm")
	stage.hero.position = stage.zone.gates[0].arrival
	refused.call(stone, 1, "Hãy đến gần Ijichi")
	stand_by_board(stage)
	stage.save.load_error = ERR_CANT_CREATE
	refused.call(stone, 1, "")
	stage.save.load_error = OK
	check(dungeons.redeem(stage, stone, 2) and purse.points == price - 1 and progress.inventory == {stone: 2}, "Đổi điểm sai số")
	var saved := HuntSave.new(stage.save_path).progress
	check(saved.dungeon_log.points == price - 1 and saved.inventory == {stone: 2}, "Đổi điểm mà chưa lưu")
	# A full bag still takes more of what is already there.
	purse.points = 100
	while progress.used_slots < progress.bag_capacity: progress.inventory["test_%d" % progress.used_slots] = 1
	refused.call(stage.Economy.HP, 1, "Túi đã đầy")
	stage.save.load_error = ERR_CANT_CREATE
	refused.call(stone, 1, "")
	stage.save.load_error = OK
	check(dungeons.redeem(stage, stone, 1) and progress.inventory[stone] == 3 and purse.points == 100 - price, "Túi đầy không nhận thêm món đã có")
	stage.free()

func check_saves() -> void:
	var saved := HuntSave.new(test_dir + "/save.cfg")
	check(saved.checkpoint() == OK, "Không lưu được")
	var config := ConfigFile.new()
	config.load(saved._path)
	config.erase_section_key(HuntSave.SECTION, "dungeons")
	config.save(saved._path)
	var loaded := HuntSave.new(saved._path)
	check(loaded.load_error == OK and loaded.progress.dungeon_runs_left(5) == 3, "Save cũ chưa có phó bản không mở được")
	config.set_value(HuntSave.SECTION, "dungeons", {"day": "2099-12-27", "used": {0: 2}})
	config.save(saved._path)
	loaded = HuntSave.new(saved._path)
	check(loaded.load_error == OK and loaded.progress.dungeon_runs_left(0) == 1 and loaded.progress.dungeon_log.points == 0, "Save có phó bản nhưng chưa có điểm không mở được")
	loaded.progress.dungeon_log.points = 77
	check(loaded.checkpoint() == OK and HuntSave.new(saved._path).progress.dungeon_log.points == 77, "Điểm không còn sau khi lưu")
	for points in [-1, "5", 1.5, null]:
		config.set_value(HuntSave.SECTION, "dungeons", {"day": "", "used": {}, "points": points})
		config.save(saved._path)
		check(HuntSave.new(saved._path).load_error == ERR_INVALID_DATA, "Nhận điểm hỏng: %s" % [points])
	for bad in [1, {}, {"day": "hôm nay", "used": {}}, {"day": "2026-12-27", "used": {6: 1}}, {"day": "2026-12-27", "used": {0: 4}}, {"day": "2026-12-27", "used": {0: "1"}}, {"day": 3, "used": {}}]:
		config.set_value(HuntSave.SECTION, "dungeons", bad)
		config.save(saved._path)
		check(HuntSave.new(saved._path).load_error == ERR_INVALID_DATA, "Nhận dữ liệu phó bản hỏng: %s" % [bad])

# Every band is beaten on Auto within the limit.
func check_auto(class_id: StringName) -> void:
	for band in 6:
		var haven: int = load("res://world/dungeons/dungeons.gd").new().list[band].haven
		var stage := create_stage("auto_%s_%d.cfg" % [class_id, band], 20 + band * 10 + 3, haven, class_id)
		var lessons := stage.progress.lessons
		for id in lessons.book: lessons.levels[id] = 5
		Loadout.dress(stage)
		check(stage.dungeons.enter(stage, band), "Dải %d không vào được: %s" % [band, stage.dungeons.blocked(stage, band)])
		var seconds := 0.0
		while not stage.dungeons.over and seconds < AUTO_SECONDS:
			if not stage.auto_enabled: stage.toggle_auto()
			stage.life = stage.max_life
			stage.advance(TICK)
			seconds += TICK
		print("Dải %d của %s: %.0f giây, ải 1 hồi sinh %d lần" % [band, class_id, seconds, stage.dungeons.returns])
		check(stage.dungeons.won, "Auto của %s không qua được dải %d (đợt %d, %.0f giây)" % [class_id, band, stage.dungeons.wave, seconds])
		stage.free()

func run() -> void:
	started = true
	if check(DirAccess.make_dir_absolute(test_dir) == OK, "Không tạo được thư mục save thử"):
		load("res://world/campus.tscn")
		var only := ""
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--only="): only = argument.get_slice("=", 1)
		if only in ["", "rules"]:
			for case in [check_bands, check_entry, check_run, check_returns, check_auto_radius, check_tournament, check_losses, check_unsaved_reward, check_redeem, check_saves]: case.call()
		for class_id: StringName in [&"brawler", &"summoner", &"caster", &"guardian"]:
			if only in ["", String(class_id)]: check_auto(class_id)
	finish()

func finish() -> void:
	finished = true
	if DirAccess.dir_exists_absolute(test_dir):
		for file_name in DirAccess.get_files_at(test_dir):
			DirAccess.remove_absolute(test_dir + "/" + file_name)
		DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: dungeon bands, daily runs, waves, returning enemies, one reward, boss points and their exchange, defeat, time limit and saves")
	quit(1 if failures > 0 else 0)
