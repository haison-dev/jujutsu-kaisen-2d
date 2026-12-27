extends SceneTree

# godot --headless --script res://tools/check_s05.gd
# Add -- --only=state, --only=yuji or --only=megumi to run one part.
const HuntSave := preload("res://world/hunt_save.gd")
const Quest := preload("res://world/s05/progress.gd")
const Gate := preload("res://world/zones/gate.gd")
const SEWER_PATH := "res://world/s05/encounter.tres"
const TICK := 1.0 / 60.0
const LEVEL := 22
const VICTIM_AT := Vector2(1330, 1050)
const ENTRY := Vector2(620, 1050)

# Actor scripts preload art that only compiles once the game scene is loaded.
var Sewer: GDScript
var test_dir := "user://s05_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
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
		push_error("check_s05: " + note)
	return condition

func finish_s04(progress) -> void:
	progress.tutorial.progress = progress.Tutorial.Progress.COMPLETE
	progress.story.chapter = 2
	progress.story.step = progress.story.Step.COMPLETE

func set_level(progress) -> void:
	progress.level = LEVEL
	progress.earned_points = (LEVEL - 1) * progress.GROWTH.points_per_level

func load_save(file_name: String, class_id := HuntSave.Progress.Classes.YUJI) -> HuntSave:
	return HuntSave.new(test_dir + "/" + file_name, class_id)

func reload(saved: HuntSave, file_name: String) -> HuntSave:
	check(saved.checkpoint() == OK, "Không lưu được")
	var loaded := load_save(file_name)
	check(loaded.load_error == OK, "Không tải lại được save")
	return loaded

func reach(quest: Quest, step: Quest.Step) -> void:
	var clues := Quest.ALL_CLUES if step >= Quest.Step.SEWER else 0
	check(quest.restore({"step": int(step), "clues": clues, "identified": step > Quest.Step.SEWER}, true), "Không đặt được mốc thử")

func check_old_saves() -> void:
	var saved := load_save("old.cfg")
	var progress := saved.progress
	check(progress.interact_s05(saved.checkpoint) == ERR_UNAVAILABLE, "Save mới đã mở S05")
	finish_s04(progress)
	progress.story.step = progress.story.Step.REPORT
	check(progress.interact_s05(saved.checkpoint) == ERR_UNAVAILABLE, "S05 mở trước khi nhận thưởng S04")
	finish_s04(progress)
	check(saved.checkpoint() == OK, "Không lưu được save cũ")
	var config := ConfigFile.new()
	config.load(saved._path)
	config.erase_section_key(HuntSave.SECTION, "s05")
	config.save(saved._path)
	var story: Dictionary = progress.story.snapshot()
	saved = load_save("old.cfg")
	progress = saved.progress
	check(saved.load_error == OK and progress.s05_available(), "Save cũ xong S04 không mở được S05")
	check(progress.story.snapshot() == story and story.id == "jogo", "Mã nhiệm vụ cũ bị đổi")
	check(progress.s05.step == Quest.Step.OFFER and not progress.s05.theatre_open(), "S05 không bắt đầu từ lời mời")
	var reject := func() -> Error: return ERR_CANT_CREATE
	check(progress.interact_s05(reject) == ERR_CANT_CREATE and progress.s05.step == Quest.Step.OFFER, "Lưu hỏng nhưng vẫn nhận nhiệm vụ")
	check(progress.interact_s05(saved.checkpoint) == OK and progress.s05.theatre_open(), "Không nhận được S05")
	check(progress.interact_s05(saved.checkpoint) == ERR_UNAVAILABLE, "Nhận S05 hai lần")
	# A save that claims S05 progress before S04 is damaged.
	config.load(saved._path)
	config.set_value(HuntSave.SECTION, "main_story", {"id": "jogo", "step": 1})
	config.save(saved._path)
	check(load_save("old.cfg").load_error == ERR_INVALID_DATA, "Nhận save có S05 khi chưa xong S04")

func check_restore() -> void:
	var quest := Quest.new()
	check(quest.valid(), "Dữ liệu nhiệm vụ S05 không hợp lệ")
	for bad in [null, {}, {"step": 9, "clues": 0, "identified": false}, {"step": 1, "clues": 4, "identified": false},
			{"step": 0, "clues": 1, "identified": false}, {"step": 1, "clues": 3, "identified": false},
			{"step": 2, "clues": 1, "identified": false}, {"step": 1, "clues": 0, "identified": true},
			{"step": 3, "clues": 3, "identified": false}, {"step": 2, "clues": 3, "identified": 1}]:
		check(not quest.restore(bad, true), "Nhận dữ liệu hỏng: %s" % [bad])
	check(quest.snapshot() == Quest.new().snapshot(), "Dữ liệu hỏng làm đổi tiến độ")

func check_clues() -> void:
	for order in [[Quest.Clue.SEAT, Quest.Clue.EXIT], [Quest.Clue.EXIT, Quest.Clue.SEAT]]:
		var file_name := "clues_%d.cfg" % order[0]
		var saved := load_save(file_name)
		finish_s04(saved.progress)
		check(not saved.progress.s05.inspect(order[0]), "Điều tra được trước khi nhận nhiệm vụ")
		check(saved.progress.interact_s05(saved.checkpoint) == OK, "Không nhận được S05")
		var quest := saved.progress.s05
		var at := quest.mission.clue_positions
		check(quest.clue_near(at[order[0]], CampusGame.PROJECT) == order[0], "Không nhận ra dấu vết ở gần")
		check(quest.clue_near(Vector2.ZERO, CampusGame.PROJECT) == -1, "Nhận ra dấu vết ở xa")
		check(quest.inspect(order[0]) and not quest.inspect(order[0]), "Một dấu vết được tính sai số lần")
		check(quest.clue_near(at[order[0]], CampusGame.PROJECT) == -1, "Dấu vết đã xem vẫn mời xem lại")
		check(not quest.sewer_open(), "Cống mở khi mới xem một dấu vết")
		saved = reload(saved, file_name)
		quest = saved.progress.s05
		check(quest.has_clue(order[0]) and not quest.has_clue(order[1]), "Tải lại mất dấu đã điều tra")
		check(quest.inspect(order[1]) and quest.sewer_open(), "Xem đủ hai dấu vết nhưng cống chưa mở")
		saved = reload(saved, file_name)
		check(saved.progress.s05.step == Quest.Step.SEWER, "Tải lại mất mốc vào cống")

func check_reward() -> void:
	var saved := load_save("reward.cfg")
	var progress := saved.progress
	finish_s04(progress)
	set_level(progress)
	reach(progress.s05, Quest.Step.REPORT)
	var before := [progress.exp, progress.yen]
	var reject := func() -> Error: return ERR_CANT_CREATE
	check(progress.interact_s05(reject) == ERR_CANT_CREATE and progress.s05.step == Quest.Step.REPORT, "Lưu hỏng nhưng vẫn hoàn thành")
	check([progress.exp, progress.yen] == before, "Lưu hỏng nhưng vẫn trả thưởng")
	check(progress.interact_s05(saved.checkpoint) == OK, "Không nhận được thưởng")
	var mission := progress.s05.mission
	check(progress.exp == before[0] + mission.exp and progress.yen == before[1] + mission.yen, "Sai phần thưởng")
	check(progress.interact_s05(saved.checkpoint) == ERR_UNAVAILABLE, "Nhận thưởng hai lần")
	saved = load_save("reward.cfg")
	check(saved.load_error == OK and saved.progress.s05.step == Quest.Step.COMPLETE, "Tải lại mất trạng thái hoàn thành")
	check(saved.progress.interact_s05(saved.checkpoint) == ERR_UNAVAILABLE and saved.progress.yen == before[1] + mission.yen, "Tải lại rồi nhận thưởng lần nữa")

class Harness:
	var stage
	var sewer
	var milestones: Array[int] = []
	var rolls: Array[int] = []
	var hits: Dictionary = {}

	func tick() -> void:
		sewer.advance(stage.hero.position, stage.auto_combat)
		stage.advance(TICK)

	func visit() -> void:
		stage.load_ground()
		sewer.start()
		stage.hero.position = ENTRY
		stage.safe_time = 0.0

	# The recording callbacks hold this object, so drop the references they form.
	func close() -> void:
		stage.free()
		sewer = null

func connect_zones(zones: Array, from: int, to: int) -> void:
	for pair in [[from, to, Vector2(3190, 1050), Vector2(2930, 1050)], [to, from, Vector2(330, 1050), Vector2(590, 1050)]]:
		var gate := Gate.new()
		gate.destination = pair[1]
		gate.at = pair[2]
		gate.arrival = pair[3]
		zones[pair[0]].gates.append(gate)

# Stands in for the theatre and sewer until their zones are part of the game.
func add_missing_zones(stage) -> void:
	var sewer_area: int = load("res://world/s05/mission.tres").sewer_area
	if stage.zones.size() > sewer_area: return
	# The shared list is read-only.
	var zones = stage.zones.duplicate()
	# The route ends at the highest row. Side areas may come later in the list.
	var last := 0
	for zone in zones:
		if zone.menu_row > zones[last].menu_row: last = zone.area
	zones[last] = zones[last].duplicate()
	zones[last].gates = zones[last].gates.duplicate()
	var stops: Array[int] = [last]
	for area in range(zones.size(), sewer_area + 1):
		var zone = zones[last].duplicate()
		zone.area = area
		zone.menu_row = zones[last].menu_row + stops.size()
		stops.append(area)
		zone.gates = zone.gates.duplicate()
		zone.gates.clear()
		zones.append(zone)
	for i in range(1, stops.size()): connect_zones(zones, stops[i - 1], stops[i])
	assert(stage.Zones.validation_error(zones).is_empty())
	zones[sewer_area].encounter = load(SEWER_PATH)
	stage.zones = zones
	stage.encounters = stage.Encounters.new(zones)

func open_sewer(file_name: String, step: Quest.Step, with_megumi := false) -> Harness:
	var stage = load("res://world/campus.tscn").instantiate()
	stage.save_path = test_dir + "/" + file_name
	if with_megumi: stage.class_id = &"summoner"
	add_missing_zones(stage)
	root.add_child(stage)
	stage.set_physics_process(false)
	finish_s04(stage.progress)
	set_level(stage.progress)
	for id: String in stage.progress.lessons.book: stage.progress.lessons.levels[id] = 1
	stage.max_life = stage.progress.max_life
	if stage.progress.s05.step == Quest.Step.OFFER: reach(stage.progress.s05, step)
	var harness := Harness.new()
	harness.stage = stage
	harness.sewer = Sewer.new(stage.progress.s05, stage.PROJECT)
	var mission: Quest.Mission = harness.sewer.quest.mission
	var actors: Array = stage.encounters._groups[mission.sewer_area]
	for slot in actors.size():
		var actor = actors[slot]
		actor.damaged.connect(func(_amount: int, _critical: bool) -> void: harness.hits[slot] = harness.hits.get(slot, 0) + 1)
		actor.loot_roll.connect(func(_at: Vector2, _boss: bool, _lethal: bool) -> void: harness.rolls.append(slot))
	harness.sewer.bind(actors)
	harness.sewer.milestone_reached.connect(func() -> void: harness.milestones.append(int(harness.sewer.quest.step)))
	harness.sewer.milestone_reached.connect(stage.checkpoint)
	stage.map_index = mission.sewer_area
	harness.visit()
	if with_megumi:
		stage.summon_megumi()
		check(stage.megumi.totality_unlocked, "S05 làm mất Totality đã mở sau Eishu")
	return harness

func total_exp(progress) -> float:
	return progress.current_exp + progress.level * 1.0e9

# Every way of attacking must leave the victim alone, before and after identification.
func check_victim(with_megumi: bool) -> void:
	var file_name := "victim_%s.cfg" % with_megumi
	var harness := open_sewer(file_name, Quest.Step.SEWER, with_megumi)
	var stage = harness.stage
	var sewer = harness.sewer
	var victim = sewer.victim
	check(stage.live_targets().keys() == [0], "Trước khi nhận diện chỉ được khóa bóng người chắn lối")
	stage.hero.position = VICTIM_AT - Vector2(480, 0)
	stage.auto_combat.select_target(0, stage.targets, true)
	var before := total_exp(stage.progress)
	harness.tick()
	check(not sewer.quest.identified and stage.selected_target == 0, "Nhận diện quá sớm")
	victim.strike(500, true)
	check(sewer.quest.identified and victim.visible, "Đòn đầu tiên không làm lộ nạn nhân")
	harness.tick()
	check(stage.selected_target >= 0 and stage.targets[stage.selected_target] in sewer.clusters, "Dấu khóa không chuyển sang cụm chú lực")
	check(stage.auto_combat.focus.manual, "Khóa tay bị mất sau khi nhận diện")
	check(load_save(file_name, stage.class_id).progress.s05.identified, "Chưa lưu mốc nhận diện")
	stage.hero.position = VICTIM_AT - Vector2(90, 0)
	stage.layout()
	stage.stop_auto(true)
	for i in stage.targets.size() * 2:
		stage.cycle_target()
		check(stage.selected_target != 0, "Tab chọn nạn nhân")
	stage.stop_auto(true)
	check(stage.nearest_target() > 0 and 0 not in stage.live_targets(), "Auto hoặc chiêu lướt vẫn thấy nạn nhân")
	# Crowd the victim so every area attack and summon covers them.
	var life: int = stage.life
	for actor in sewer.flies:
		actor.home = VICTIM_AT + Vector2(70, 0).rotated(actor.home.x)
		actor.max_hp = 100000
		actor.reset()
	for slot in 6 if with_megumi else 5:
		for i in 240:
			stage.life = stage.max_life
			stage.energy = 100.0
			if i == 0:
				if with_megumi: stage.megumi.cooldowns.fill(0.0)
				else: stage.hero.cooldowns.fill(0.0)
				stage.cast(slot)
			harness.tick()
		check(stage.selected_target != 0, "Chiêu %d khóa vào nạn nhân" % slot)
	check(harness.hits.size() > 1, "Ca này chưa đánh trúng ruồi đầu quanh nạn nhân")
	check(life > 0 and not harness.hits.has(0), "Nạn nhân nhận sát thương")
	check(0 not in harness.rolls and not stage.encounters.defeated.has(0), "Nạn nhân rơi đồ hoặc bị tính là đã hạ")
	check(victim.position == VICTIM_AT and victim.echo_timer <= 0.0, "Nạn nhân bị kéo đi hoặc dính đòn trễ")
	check(before > 0.0, "Ca này cần có mốc EXP")
	harness.close()

func check_clusters() -> void:
	var harness := open_sewer("clusters.cfg", Quest.Step.SEWER)
	var stage = harness.stage
	var sewer = harness.sewer
	var clusters = sewer.clusters
	clusters[0].take_hit(9999)
	check(clusters[0].hp == 0 and sewer.quest.step == Quest.Step.SEWER, "Phá được cụm chú lực trước khi nhận diện")
	sewer.victim.take_hit(1)
	check(clusters[0].hp == clusters[0].max_hp and clusters[1].hp == clusters[1].max_hp, "Cụm chú lực không hiện sau khi nhận diện")
	var before := total_exp(stage.progress)
	for fly in sewer.flies: fly.take_hit(9999)
	check(total_exp(stage.progress) > before, "Ruồi đầu phải cho EXP như quái thường")
	check(sewer.quest.step == Quest.Step.SEWER, "Hạ ruồi đầu làm xong mục tiêu")
	sewer.flies[0].reset()
	before = total_exp(stage.progress)
	var loot_rolls := harness.rolls.size()
	clusters[0].take_hit(9999)
	clusters[0].take_hit(9999)
	check(sewer.broken_count() == 1 and sewer.quest.step == Quest.Step.SEWER, "Một cụm bị tính hai lần")
	# Losing restarts at the mouth of the sewer with the investigation intact.
	stage.life = 1
	stage.receive_damage(9999, Vector2.ZERO, false)
	stage.revival.waiting = false
	harness.visit()
	check(sewer.broken_count() == 0 and sewer.quest.identified and sewer.victim.hp == 0, "Thử lại sai mốc ở miệng cống")
	check(sewer.quest.clues == Quest.ALL_CLUES, "Thua làm mất dấu đã điều tra")
	harness.milestones.clear()
	for cluster in clusters: cluster.take_hit(9999)
	for cluster in clusters: cluster.take_hit(9999)
	check(harness.milestones == [int(Quest.Step.STAIRS)], "Phá hai cụm cùng lúc làm sai tiến độ")
	check(sewer.broken_count() == 2 and stage.live_targets().is_empty(), "Còn mục tiêu sau khi phá đủ hai cụm")
	check(is_equal_approx(total_exp(stage.progress), before) and harness.rolls.size() == loot_rolls, "Cụm chú lực cho EXP hoặc vật phẩm")
	harness.tick()
	check(sewer.quest.step == Quest.Step.STAIRS, "Xong nhiệm vụ khi chưa tới bậc thang")
	harness.close()
	# Leaving after the fight keeps the clusters broken.
	harness = open_sewer("clusters.cfg", Quest.Step.SEWER)
	sewer = harness.sewer
	check(sewer.quest.step == Quest.Step.STAIRS and harness.stage.live_targets().is_empty(), "Tải lại phải đánh lại hai cụm")
	harness.stage.hero.position = sewer.quest.mission.stairs
	harness.tick()
	check(sewer.quest.step == Quest.Step.REPORT and load_save("clusters.cfg").progress.s05.step == Quest.Step.REPORT, "Tới bậc thang nhưng chưa lưu mốc nhận thưởng")
	harness.visit()
	check(not sewer.victim.visible and harness.stage.live_targets().is_empty(), "Đi ngang cống lại gặp trận cũ")
	harness.close()

func check_encounter() -> void:
	var definition = load(SEWER_PATH)
	check(definition.validation_error().is_empty(), "Đợt quái ở cống không hợp lệ")
	var kinds = definition.Spawn.Kind
	check(kinds.JOGO == 12 and [kinds.VICTIM, kinds.CURSE_CLUSTER, kinds.FLY_HEAD] == [13, 14, 15], "Mã loại quái cũ bị đổi")
	for spawn in definition.spawns:
		if spawn.kind == kinds.FLY_HEAD: continue
		var broken = definition.duplicate()
		broken.spawns = definition.spawns.duplicate()
		broken.spawns.erase(spawn)
		check(not broken.validation_error().is_empty(), "Nhận đợt quái thiếu " + spawn.id)
	var repeating = definition.duplicate()
	repeating.single_wave = false
	check(not repeating.validation_error().is_empty(), "Nhận đợt quái tự hồi sinh")

func check_fly() -> void:
	var harness := open_sewer("fly.cfg", Quest.Step.SEWER)
	var stage = harness.stage
	harness.sewer.victim.take_hit(1)
	var fly = harness.sewer.flies[0]
	var start: Vector2 = fly.home - Vector2(250, 0)
	for sidestep in [false, true]:
		fly.reset()
		fly.cooldown = 0.0
		stage.hero.position = start
		var inflicted := 0
		var dived := false
		for i in 240:
			var was_aiming: bool = fly.flight == fly.Flight.AIM
			inflicted += fly.pursue(TICK)
			if was_aiming and sidestep: stage.hero.position.y += 2.4
			if fly.flight == fly.Flight.DIVE: dived = true
			if dived and fly.flight == fly.Flight.REST: break
		check(dived, "Ruồi đầu không bổ nhào")
		check(inflicted == (0 if sidestep else fly.DAMAGE), "Bước ngang không né được hoặc đứng yên không trúng (%s, %d)" % [sidestep, inflicted])
	harness.close()

# Auto cannot line up with a target outside the walking limits.
func check_positions() -> void:
	var harness := open_sewer("positions.cfg", Quest.Step.SEWER)
	var stage = harness.stage
	var mission: Quest.Mission = harness.sewer.quest.mission
	for actor in stage.targets:
		check(stage.constrain(actor.home).is_equal_approx(actor.home), "%s nằm ngoài vùng đi được" % actor.title)
	check(stage.constrain(mission.stairs).is_equal_approx(mission.stairs), "Bậc thang nằm ngoài vùng đi được")
	stage.map_index = mission.area
	for at in mission.clue_positions:
		check(stage.constrain(at).is_equal_approx(at), "Dấu vết nằm ngoài vùng đi được")
	harness.close()

# Plays the whole fight on Auto without the third skill.
func check_playthrough(with_megumi: bool) -> void:
	var harness := open_sewer("play_%s.cfg" % with_megumi, Quest.Step.SEWER, with_megumi)
	var stage = harness.stage
	var sewer = harness.sewer
	stage.toggle_auto()
	var seconds := 0.0
	var identified_at := 0.0
	var lowest: int = stage.life
	while seconds < 240.0 and sewer.quest.step == Quest.Step.SEWER and not stage.revival.waiting:
		if with_megumi: stage.megumi.cooldowns[3] = 99.0
		else: stage.hero.cooldowns[3] = 99.0
		harness.tick()
		seconds += TICK
		lowest = mini(lowest, stage.life)
		if sewer.quest.identified and identified_at == 0.0: identified_at = seconds
	var who := "Megumi" if with_megumi else "Yuji"
	check(identified_at > 0.0, who + " chưa nhận diện được nạn nhân")
	check(sewer.quest.step == Quest.Step.STAIRS, "%s không phá xong hai cụm (%d/2 sau %.0f giây, HP %d)" % [who, sewer.broken_count(), seconds, stage.life])
	check(not harness.hits.has(0), who + " đánh trúng nạn nhân")
	print("%s cấp %d không trang bị: nhận diện %.1f giây, phá xong %.1f giây, HP thấp nhất %d/%d" % [who, LEVEL, identified_at, seconds, lowest, stage.max_life])
	stage.stop_auto(true)
	for i in 1200:
		# A finishing blow clears the walking goal.
		if stage.hero.action < 0: stage.destination = sewer.quest.mission.stairs
		harness.tick()
		if sewer.quest.step == Quest.Step.REPORT: break
	check(sewer.quest.step == Quest.Step.REPORT, who + " không đi tới được bậc thang")
	harness.close()

func run() -> void:
	started = true
	if check(DirAccess.make_dir_absolute(test_dir) == OK, "Không tạo được thư mục save thử"):
		load("res://world/campus.tscn")
		Sewer = load("res://world/s05/sewer.gd")
		var only := ""
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--only="): only = argument.get_slice("=", 1)
		if only in ["", "state"]:
			for case in [check_restore, check_old_saves, check_clues, check_reward, check_encounter, check_positions, check_clusters, check_fly]: case.call()
		for with_megumi in [false, true]:
			if only not in ["", "megumi" if with_megumi else "yuji"]: continue
			check_victim(with_megumi)
			check_playthrough(with_megumi)
	finish()

func finish() -> void:
	finished = true
	Sewer = null
	if DirAccess.dir_exists_absolute(test_dir):
		for file_name in DirAccess.get_files_at(test_dir):
			DirAccess.remove_absolute(test_dir + "/" + file_name)
		DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: S05 saves, clues, victim, clusters, retry, single reward and both characters")
	quit(1 if failures > 0 else 0)
