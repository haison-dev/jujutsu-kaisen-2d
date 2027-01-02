extends SceneTree

# godot --headless --script res://tools/check_regions.gd
# Add -- --only=saves, --only=endings, --only=<class> or --only=auto-<class> to run one part. Classes are brawler, summoner and caster.
const CAMPUS := preload("res://world/campus.tscn")
const BossRig := preload("res://characters/enemies/story/layers/motion.gd")
const Loadout := preload("res://tools/combat_loadout.gd")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Spawn := preload("res://world/encounters/encounter_spawn.gd")
const TICK := 1.0 / 60.0
const FIRST_AREA := 9
# Kills per minute with ordinary gear.
const FARM_PACE := 27.0

var test_dir := "user://regions_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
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
		push_error("check_regions: " + note)
	return condition

func create_stage(file_name: String, class_id := &"brawler") -> CampusGame:
	var stage: CampusGame = CAMPUS.instantiate()
	stage.class_id = class_id
	stage.save_path = test_dir + "/" + file_name
	root.add_child(stage)
	stage.set_physics_process(false)
	return stage

func set_level(stage: CampusGame, level: int) -> void:
	var progress := stage.progress
	progress.level = level
	progress.exp = 0
	progress.exp_cents = 0
	progress.earned_points = (level - 1) * progress.GROWTH.points_per_level
	stage.max_life = progress.max_life
	stage.life = stage.max_life

# Stands at the end of Roppongi, Eishu and Jogo with the first offer of Nanami.
func finish_tokyo(stage: CampusGame) -> void:
	stage.progress.tutorial.progress = stage.Progress.Tutorial.Progress.COMPLETE
	stage.progress.story.chapter = stage.progress.story.index_of("s05")
	stage.progress.story.step = stage.Story.Step.OFFER

func advance(stage: CampusGame, seconds: float) -> void:
	for i in roundi(seconds / TICK): stage.advance(TICK)

func close_scenes(stage: CampusGame) -> Array[int]:
	var seen: Array[int] = []
	while stage.director.scene != stage.director.Scene.NONE:
		seen.append(int(stage.director.scene))
		if not check(seen.size() < 6, "Hội thoại không kết thúc"): return seen
		stage.director.proceed()
	return seen

func stand_by(stage: CampusGame, npc: int) -> void:
	stage.hero.position = stage.constrain(stage.npcs[npc].feet + Vector2(-120, 60))
	stage.open_npc(npc as CampusGame.Npc)

func giver(stage: CampusGame) -> int:
	return stage.Npc.NANAMI if stage.map_index == stage.KAWASAKI else stage.Npc.ENVOY

func clear_wave(stage: CampusGame) -> void:
	for actor in stage.targets:
		for i in 40:
			if actor.hp <= 0: break
			actor.take_hit(actor.max_hp)
		check(actor.hp <= 0, "Không hạ được %s sau 40 đòn" % actor.title)

func saved_story(stage: CampusGame) -> Dictionary:
	var saved := HuntSave.new(stage.save_path, stage.class_id)
	check(saved.load_error == OK, "Không tải lại được save ở %s" % stage.progress.story.current.id)
	return saved.progress.story.snapshot()

func check_zones() -> void:
	var stage := create_stage("zones.cfg")
	check(stage.zones.size() == 31, "Cần 31 khu")
	for zone in stage.zones:
		if zone.area < FIRST_AREA: continue
		check(zone.background != null, zone.title + " thiếu nền")
		for definition in [zone.encounter] + stage.progress.story.chapters.map(func(mission): return mission.fight if mission.fight and mission.fight_area() == zone.area else null):
			if definition == null: continue
			check(definition.validation_error().is_empty(), zone.title + ": " + definition.validation_error())
			for spawn in definition.spawns:
				check(zone.yard.has_point(spawn.position) and zone.constrain(spawn.position) == spawn.position, "%s đứng ngoài vùng đi được" % spawn.id)
				for exit in zone.gates: check(spawn.position.distance_to(exit.arrival) > 200.0, "%s đứng sát cổng" % spawn.id)
	# Every region past Tokyo has a town, and two farms once the road gets longer.
	for region in range(1, 7):
		var towns := stage.zones.filter(func(zone) -> bool: return zone.region == region and zone.is_haven).size()
		var farms := stage.zones.filter(func(zone) -> bool: return zone.region == region and zone.encounter != null and zone.encounter.individual_respawn).size()
		check(towns == 1, "Vùng %d cần đúng một khu an toàn" % region)
		check(farms == (2 if region >= 3 else 1), "Vùng %d có %d bãi săn" % [region, farms])
	for mission in stage.progress.story.chapters:
		if mission.giver_area == 0: continue
		check(stage.zones[mission.giver_area].is_haven, mission.id + " phải nhận ở khu an toàn")
	check_farm_rosters(stage)
	stage.free()

func check_farm_rosters(stage: CampusGame) -> void:
	var farms_by_monster: Dictionary[StringName, String] = {}
	for zone in stage.zones:
		var farm = zone.encounter
		if farm == null or not farm.individual_respawn: continue
		var roster: Dictionary[StringName, bool] = {}
		for spawn in farm.spawns:
			if spawn.kind in [Spawn.Kind.FOREST_BOSS, Spawn.Kind.SHRINE_BOSS]: continue
			check(spawn.skin.is_empty() or spawn.has_skin(), "%s thiếu tranh %s" % [zone.title, spawn.skin])
			var monster: StringName = spawn.skin if not spawn.skin.is_empty() else StringName("kind_%d" % spawn.kind)
			roster[monster] = true
		if roster.is_empty(): continue
		check(roster.size() >= 2, "%s cần ít nhất hai loại quái thường" % zone.title)
		var band: Vector2i = zone.REGION_LEVELS[zone.region]
		if zone.area != stage.DETENTION_WING:
			check(farm.mob_level >= band.x and farm.mob_level <= band.y, "%s có quái ngoài dải cấp" % zone.title)
		for monster in roster:
			var previous: String = farms_by_monster.get(monster, "")
			check(previous.is_empty(), "%s dùng chung %s với %s" % [zone.title, monster, previous])
			farms_by_monster[monster] = zone.title

# Every chapter from S05 to S19, with a reload in the middle and one payout each.
func check_story(class_id: StringName) -> void:
	var stage := create_stage("story_%s.cfg" % class_id, class_id)
	var story := stage.progress.story
	var steps := stage.Story.Step
	finish_tokyo(stage)
	set_level(stage, 19)
	var last_haven := stage.KAWASAKI
	var seen_zones := {}
	while story.step != steps.COMPLETE:
		var mission := story.current
		var note := mission.id + ": "
		if not check(story.step == steps.OFFER, note + "chương không bắt đầu từ lời mời"): break
		check(not stage.zone_locked(mission.giver_area), note + "không tới được người giao việc")
		stage.transfer(mission.giver_area)
		if mission.giver_area != stage.map_index: stage.transfer(mission.giver_area)
		if not check(stage.map_index == mission.giver_area, note + "không vào được khu an toàn"): break
		last_haven = stage.map_index
		check(stage.targets.is_empty() and stage.encounters.active == null, note + "khu an toàn có quái")
		for npc in [giver(stage), stage.Npc.NITTA, stage.Npc.MEI_MEI, stage.Npc.COORDINATOR]:
			check(stage.npcs.has(npc), note + "khu an toàn thiếu người %d" % npc)
		check(stage.guide.covers(stage) and stage.guide.goals(stage).size() >= 4, note + "bảng nhiệm vụ thiếu dòng")
		# Under level: the offer stays closed.
		if mission.min_level > 1:
			set_level(stage, mission.min_level - 1)
			stand_by(stage, giver(stage))
			check(not stage.guide.blocked(stage).is_empty(), note + "không báo thiếu cấp")
			stage.guide.choose(stage)
			check(story.step == steps.OFFER, note + "nhận được khi thiếu cấp")
			check(stage.progress.interact_story(stage.save.checkpoint) == ERR_UNAVAILABLE, note + "nhận thẳng được khi thiếu cấp")
			check(stage.guide.farm_area(stage) != stage.FOREST, note + "không gợi ý được bãi săn hợp cấp")
			set_level(stage, mission.min_level)
		stand_by(stage, giver(stage))
		check(stage.guide.blocked(stage).is_empty() and stage.guide.lines(stage).size() == 2, note + "người giao việc chưa sẵn sàng")
		check(stage.guide.lines(stage) == mission.briefing, note + "sai lời giao việc")
		var fight_area := mission.fight_area()
		if not seen_zones.has(fight_area): check(stage.zone_locked(fight_area), note + "khu mở trước khi nhận việc")
		var inquiry := stage.progress.s05.snapshot()
		check(stage.progress.interact_story(func() -> Error: return ERR_CANT_CREATE) == ERR_CANT_CREATE and story.step == steps.OFFER and stage.progress.s05.snapshot() == inquiry, note + "lưu hỏng nhưng vẫn nhận việc")
		stage.guide.choose(stage)
		if not check(story.step == steps.SEARCH, note + "không nhận được việc"): break
		check(saved_story(stage) == story.snapshot(), note + "chưa lưu mốc nhận việc")
		check(stage.route_target == stage.guide.chapter_area(stage), note + "nhận việc xong không tự đi tới khu")
		check(not stage.dialogue, note + "hội thoại còn mở khi đi")
		stage.cancel_route()
		if mission.id == "s05": play_s05(stage)
		else: play_waves(stage, mission)
		if not check(story.step == steps.REPORT, note + "đánh xong nhưng chưa tới bước báo cáo"): break
		check(saved_story(stage) == story.snapshot(), note + "chưa lưu mốc báo cáo")
		check_farm_kills(stage)
		seen_zones[fight_area] = true
		# The farm of the zone comes back at once. A zone without one is quiet.
		check(stage.director.event == null, note + "trận cốt truyện còn chạy sau khi xong")
		if stage.zone.encounter: check(stage.targets.size() == stage.zone.encounter.spawns.size() and stage.encounters.active == stage.zone.encounter, note + "bãi săn không mở lại")
		else: check(stage.targets.is_empty(), note + "khu yên tĩnh còn quái")
		check(stage.guide.chapter_area(stage) == mission.giver_area, note + "không chỉ đường về nhận thưởng")
		stage.transfer(mission.giver_area)
		stand_by(stage, giver(stage))
		var yen := stage.progress.yen
		var experience := [0.0]
		var count := func(amount: float, _levels: int) -> void: experience[0] += amount
		stage.progress.experience_gained.connect(count)
		inquiry = stage.progress.s05.snapshot()
		var failing := stage.progress.interact_story(func() -> Error: return ERR_CANT_CREATE)
		check(stage.progress.s05.snapshot() == inquiry, note + "lưu hỏng nhưng S05 vẫn khép lại")
		check(failing == ERR_CANT_CREATE and story.current == mission and story.step == steps.REPORT and stage.progress.yen == yen, note + "lưu hỏng nhưng vẫn trả thưởng")
		stage.guide.choose(stage)
		stage.progress.experience_gained.disconnect(count)
		check(stage.progress.yen == yen + mission.yen and is_equal_approx(experience[0], mission.exp), note + "sai phần thưởng (%d)" % experience[0])
		check(story.finished(mission.id), note + "chưa khép lại sau khi nhận thưởng")
		check(stage.progress.interact_story(stage.save.checkpoint) == ERR_UNAVAILABLE or story.current != mission, note + "nhận thưởng hai lần")
		if story.step == steps.SEARCH: story.step = steps.OFFER
		if story.current.id == "s05" or stage.progress.s05.step == stage.progress.s05.Step.INVESTIGATE: check(false, note + "S05 mở lại")
		stage.checkpoint()
		check(saved_story(stage) == story.snapshot(), note + "chưa lưu sau khi nhận thưởng")
	check(story.current.id == "s19", "Chuỗi chương dừng ở " + story.current.id)
	for zone in stage.zones: check(zone.area < 6 or not stage.zone_locked(zone.area), zone.title + " vẫn khóa khi đã xong hết")
	check(last_haven == 27, "Chương cuối phải nhận ở Trạm chỉ huy")
	check(stage.guide.goals(stage)[0].begins_with("Đã"), "Xong hết nhưng bảng nhiệm vụ vẫn giao việc")
	check_rematches(stage)
	stage.free()

# From level 1 to 80 the best open farm always gives EXP, at the pace of a character left on Auto.
func check_growth() -> void:
	var stage := create_stage("growth.cfg")
	var story := stage.progress.story
	var rules := stage.progress.GROWTH
	finish_tokyo(stage)
	stage.progress.forest_complete = true
	var first := story.chapter
	var minutes := 0.0
	var days := {}
	for level in range(1, rules.MAX_LEVEL):
		set_level(stage, level)
		if level in [30, 40, 50, 60, 70]: days[level] = minutes / 1440.0
		# Chapters are finished as soon as their level is reached, never earlier.
		if level >= story.chapters[first].min_level:
			stage.progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
			while story.current.min_level <= level and story.chapter + 1 < story.chapters.size(): story.report()
		var area := stage.guide.farm_area(stage)
		var mob := stage.zones[area].encounter.mob_level
		var cents := rules.damage_exp_cents(level, mob, false, 100, 0, 100)
		if not check(cents > 0, "Cấp %d không có bãi cho EXP (gần nhất là %s, quái cấp %d)" % [level, stage.zones[area].title, mob]): continue
		minutes += rules.required_exp(level) * 100.0 / cents / FARM_PACE
	days[rules.MAX_LEVEL] = minutes / 1440.0
	print("Số ngày treo máy tới từng cấp: %s" % days)
	for goal in [[30, 0.5, 1.3], [40, 1.5, 2.6], [50, 11.0, 17.0], [80, 60.0, 95.0]]:
		check(days[goal[0]] >= goal[1] and days[goal[0]] <= goal[2], "Cấp %d mất %.1f ngày" % [goal[0], days[goal[0]]])
	stage.free()

# Potions keep the flat amount early and stay useful once HP has grown.
func check_potions() -> void:
	var stage := create_stage("potions.cfg")
	var economy := stage.Economy
	check(economy.potion_amount(stage.progress, economy.HP) == 40 and economy.potion_amount(stage.progress, economy.CE) == 35, "Thuốc ở cấp 1 đổi lượng hồi")
	for level in [40, 80]:
		set_level(stage, level)
		var amount: int = economy.potion_amount(stage.progress, economy.HP)
		check(amount * 10 <= stage.max_life and (amount + 1) * 10 > stage.max_life and amount > 40, "Thuốc HP cấp %d hồi %d" % [level, amount])
		stage.progress.inventory[economy.HP] = 1
		stage.economy.cooldown = 0.0
		stage.life = 1
		stage.use_potion(economy.HP)
		check(stage.life == 1 + amount and not stage.progress.inventory.has(economy.HP), "Dùng thuốc không hồi đúng lượng")
	stage.free()

func check_boss_motion() -> void:
	for id in [&"sukuna", &"todo", &"toji", &"hanami", &"mahito"]:
		var rig := BossRig.new(id, load("res://characters/enemies/skins/%s.tres" % id).scale)
		var has_runner := check(rig.runner is BossRig.Pieces, "%s thiếu bộ khớp chạy" % id)
		if has_runner:
			var arms: Array = rig.runner.set_data.art.arm
			check(arms[0] != arms[1], "%s dùng chung hai mặt bàn tay khi chạy" % id)
			if id != &"sukuna":
				check(arms[0] == String(id) + "_run_far", "%s thiếu tay trong vẽ riêng" % id)
				var data := rig.runner.set_data
				var upper: Vector2 = data.elbow[0] - data.shoulder[0]
				var lower: Vector2 = data.wrist[0] - data.elbow[0]
				check(upper.cross(lower) < 0.0 and lower.x > 0.0 and lower.y < 0.0,
					"%s gập ngược khuỷu tay trong" % id)
				check(data.cuff[0] == data.wrist[0] and data.hand[0].is_equal_approx(lower),
					"%s lệch trục cổ tay khi chạy" % id)
			if id in [&"toji", &"hanami"]:
				var parts := rig.runner.parts
				check(parts.arm0.get_index() < parts.torso.get_index() and parts.torso.get_index() < parts.arm1.get_index()
					and not parts.has("forearm"), "%s cắt ngang lớp vai khi vung tay" % id)
		for side in [-1, 1]:
			if has_runner:
				for fps in [30, 60, 120]: check_boss_run(rig, side, fps)
			rig.reset(Vector2.ZERO, -side)
			check_relaxed_boss_arms(rig, "vừa xuất hiện")
			rig.time = 0.7
			rig.sample(side, -1.0, false, 0.0)
			check_relaxed_boss_arms(rig, "đứng nghỉ")
			rig.sample(side, 1.0, false, 160.0)
			var hook: float = rig.pose.upper[1]
			var socket := BossRig.Skins.point(rig.profile.sockets, 2)
			var shoulder := BossRig.Pieces.trunk(rig.active.set_data, rig.pose, socket)
			check(shoulder.distance_to(rig.pose.shoulder[1]) < 20.0, "%s kéo vai ra khỏi lưng" % id)
			check(rig.active.fist(rig.pose, 0).y < rig.pose.hips.y, "%s hạ tay thủ xuống hông" % id)
			rig.sample(side, 2.0, false, 160.0)
			check_relaxed_boss_arms(rig, "thu tay sau đòn thường")
			rig.sample(side, -1.0, false, 0.0)
			check(is_equal_approx(rig.active.set_data.arm[1], 1.0), "%s chưa thu tay sau đòn thường" % id)
			rig.sample(side, 1.0, true, 160.0)
			check(rig.active == rig.release and absf(hook - rig.pose.upper[1]) > 0.1, "%s trùng dáng hai đòn" % id)
			check_boss_swings(rig, side)
			check_boss_idle_sprite(rig, side)
		rig.free()

func check_boss_run(rig: BossRig, side: int, fps: int) -> void:
	rig.reset(Vector2.ZERO, -side)
	var note := "%s hướng %d ở %d Hz: " % [rig.who, side, fps]
	var anchor := 0.0
	var last_foot := -1
	var is_planted := false
	var slip := 0.0
	var swaps := 0
	var previous := PackedVector2Array()
	var moving_steps := PackedInt32Array()
	var samples := 0
	var max_step := 0.0
	for frame in range(1, fps * 2 + 1):
		var at := Vector2(side * 450.0 * frame / fps, 0)
		rig.gait.advance(1.0 / fps, at, CampusGame.PROJECT, side, rig.size, rig.profile)
		rig.sample(side, -1.0, false, 0.0)
		if not check(not rig.combat.visible, note + "dùng tranh cận chiến khi chạy"): return
		if rig.gait.run_weight < 1.0: continue
		if not check(rig.active == rig.runner and rig.runner.visible and not rig.idle.visible,
			note + "không hiện bộ khớp chạy"): return
		var points := boss_run_joints(rig)
		if previous.is_empty():
			moving_steps.resize(points.size())
		else:
			samples += 1
			for joint in points.size():
				var step := points[joint].distance_to(previous[joint])
				if step > 0.01: moving_steps[joint] += 1
				max_step = maxf(max_step, step)
		previous = points
		var foot := rig.gait.planted
		if foot < 0:
			is_planted = false
			continue
		var contact_x := at.x + (rig.transform * rig.runner.feet[foot]).x
		if is_planted and last_foot == foot:
			slip = maxf(slip, absf(anchor - contact_x))
		else:
			if last_foot >= 0 and last_foot != foot: swaps += 1
			anchor = contact_x
		is_planted = true
		last_foot = foot
	check(swaps >= 2 and slip < 0.05, note + "đổi chân %d lần, chân trụ trượt %.4f" % [swaps, slip])
	check(samples >= fps and max_step * fps < 3000.0, note + "khớp nhảy %.2f trong một bước" % max_step)
	for joint in moving_steps.size():
		check(moving_steps[joint] > 0.9 * samples,
			note + "khớp %d chỉ đổi vị trí %d/%d bước" % [joint, moving_steps[joint], samples])

func boss_run_joints(rig: BossRig) -> PackedVector2Array:
	var joints := PackedVector2Array()
	for limb in 2:
		var leg: MeshInstance2D = rig.runner.parts["leg%d" % limb]
		var knee: Vector2 = leg.material.get_shader_parameter("at")
		for point: Vector2 in [knee, rig.runner.feet[limb], rig.runner.elbow(rig.pose, limb), rig.runner.fist(rig.pose, limb)]:
			joints.append(rig.transform * point)
	return joints

func check_boss_idle_sprite(rig: BossRig, side: int) -> void:
	rig.reset(Vector2.ZERO, -side)
	var note := "%s hướng %d: " % [rig.who, side]
	if not check(rig.idle != null and rig.idle.texture != null, note + "thiếu hình đứng nghỉ"): return
	var image := rig.idle.texture.get_image()
	if image.is_compressed(): image.decompress()
	var painted := image.get_used_rect()
	var height := painted.size.y * rig.idle.scale.y * rig.size
	check(height > 250.0 and height < 310.0, note + "chiều cao dáng nghỉ %.2f" % height)
	for phase: float in [-1.0, 0.0, 1.0, 2.0]:
		rig.sample(side, phase, true, 0.0)
		var rests := phase < 0.0 or phase >= 2.0
		check(rig.idle.visible == rests and rig.active.visible != rests,
			note + "hiện sai hình ở pha %.1f" % phase)
		if rests:
			var transform := rig.transform * rig.idle.transform
			var sole_y := (transform * Vector2(0, painted.end.y + rig.idle.get_rect().position.y)).y
			check(signf(transform.x.x) == side and absf(sole_y) <= 3.0, note + "sai hướng hoặc đế lệch %.2f" % sole_y)
			var chest := rig.pose.hips.lerp(rig.pose.collar, 0.55)
			var pixel := Vector2i(rig.idle.transform.affine_inverse() * chest - rig.idle.get_rect().position)
			check(painted.has_point(pixel) and image.get_pixelv(pixel).a > 0.8, note + "điểm gắn đinh nằm ngoài thân")
	rig.sample(side, 2.0, false, 0.0, false, true)
	check(not rig.idle.visible and rig.active.visible, note + "chớp hình nghỉ khi nối đấm sang đá")
	rig.sample(side, 2.0, false, 0.0, true)
	check(rig.idle.visible and not rig.active.visible, note + "không về dáng nghỉ sau đá")
	rig.gait.advance(1.0 / 60.0, Vector2(side * 8.0, 0), CampusGame.PROJECT, side, rig.size, rig.profile)
	rig.sample(side, -1.0, false, 0.0)
	check(not rig.idle.visible and rig.active.visible and not rig.combat.visible, note + "dùng tranh đứng yên khi đang chạy")
	for frame in 30:
		rig.gait.advance(1.0 / 60.0, Vector2(side * 8.0, 0), CampusGame.PROJECT, side, rig.size, rig.profile)
	rig.sample(side, -1.0, false, 0.0)
	check(rig.idle.visible and not rig.active.visible, note + "không về dáng nghỉ sau khi dừng")

func check_relaxed_boss_arms(rig: BossRig, state: String) -> void:
	check(rig.active == rig.stand, "%s chưa hiện dáng đứng khi %s" % [rig.who, state])
	for arm in 2:
		var elbow := rig.active.elbow(rig.pose, arm)
		var fist := rig.active.fist(rig.pose, arm)
		var upper := (elbow - rig.pose.shoulder[arm]).normalized()
		var forearm := (fist - elbow).normalized()
		check(upper.y > 0.8 and forearm.y > 0.8 and fist.y > rig.pose.hips.y,
			"%s vung tay %d khi %s" % [rig.who, arm, state])

func check_boss_swings(rig: BossRig, side: int) -> void:
	const TIMING := preload("res://characters/enemies/forest_attack_timing.tres")
	const DT := 1.0 / 120.0
	var domain := BossRig.Domain.new(rig.who)
	var cast_duration := TIMING.slam_charge_duration + TIMING.slam_recovery_duration
	for is_domain: bool in [false, true]:
		rig.reset(Vector2.ZERO, -side)
		var last_hand := rig.transform * rig.active.fist(rig.pose, 0)
		var last_elbow := rig.transform * rig.active.elbow(rig.pose, 0)
		var max_step := 0.0
		var strikes := 0
		if is_domain: domain.open(Vector2.ZERO, Vector2.ZERO)
		while (domain.running if is_domain else rig.time < cast_duration):
			rig.time += DT
			var phase := rig.time / TIMING.slam_charge_duration
			if is_domain:
				var cuts := domain.advance(DT)
				phase = rig._domain_pose(domain) if domain.running else 2.0
				if cuts > 0 and absf(phase - 1.0) < 0.01: strikes += cuts
			elif phase > 1.0:
				phase = 1.0 + (rig.time - TIMING.slam_charge_duration) / TIMING.slam_recovery_duration
			rig.sample(side, phase, true, 220.0)
			var hand := rig.transform * rig.active.fist(rig.pose, 0)
			var elbow := rig.transform * rig.active.elbow(rig.pose, 0)
			max_step = maxf(max_step, maxf(last_hand.distance_to(hand), last_elbow.distance_to(elbow)))
			last_hand = hand
			last_elbow = elbow
		var attack := "pha đặc biệt" if is_domain else "tung chiêu"
		check(max_step < 10.0, "%s %s hướng %d giật tay %.2f trong một bước 120 Hz" % [rig.who, attack, side, max_step])
		check(is_equal_approx(rig.active.set_data.arm[0], 1.0), "%s chưa thu tay sau %s" % [rig.who, attack])
		check_relaxed_boss_arms(rig, "thu tay sau " + attack)
		if is_domain: check(strikes == domain.rules.beats.size(), "%s không khớp động tác với từng nhịp" % rig.who)

# Boss health follows the boss level and the difficulty of its fight, never the player.
func check_boss_health() -> void:
	var stage := create_stage("boss_health.cfg")
	var rules := stage.progress.BUILDS
	check(rules.validation_error().is_empty(), "Bảng máu boss sai: " + rules.validation_error())
	for row in [[5, 100000], [15, 200000], [30, 700000], [40, 1500000], [50, 3000000], [60, 5000000], [70, 9000000], [80, 15000000]]:
		check(rules.boss_health(row[0]) == row[1], "Máu boss cấp %d là %d" % [row[0], rules.boss_health(row[0])])
	for level in range(1, 80):
		var step: int = rules.boss_health(level + 1) - rules.boss_health(level)
		check(step >= 0 and step <= 700000, "Máu boss nhảy %d từ cấp %d" % [step, level])
	var fights := {}
	for zone in stage.zones:
		if zone.encounter: fights[zone.encounter] = zone.title
	for mission in stage.progress.story.chapters:
		if mission.fight: fights[mission.fight] = mission.id
	for run in stage.dungeons.list: fights[run.fight] = "phó bản " + str(run.levels)
	var health := {}
	for fight in fights:
		var group: Array
		for i in stage.zones.size():
			if stage.zones[i].encounter == fight: group = stage.encounters._groups[i]
		if group.is_empty(): group = stage.encounters._event_group(fight)
		for i in group.size():
			if not group[i].boss: continue
			var id: StringName = fight.spawns[i].id
			health[id] = group[i].max_hp
			var plain := roundi(rules.boss_health(fight.boss_level) * fight.spawns[i].health_share)
			print("Boss %s (%s) cấp %d: %d máu, x%.2f" % [id, fights[fight], fight.boss_level, group[i].max_hp, float(group[i].max_hp) / plain])
			check(group[i].level == fight.boss_level and group[i].max_hp >= 100000 and group[i].max_hp <= 25000000, "%s sai cấp hoặc sai thang máu" % id)
			check(group[i].max_hp >= plain and (id == &"sukuna" or group[i].max_hp <= plain * 2 + 1000), "%s lệch thang máu theo cấp" % id)
			group[i].reset()
			check(group[i].hp == group[i].max_hp, "%s hồi sinh không đầy máu" % id)
	for id in [&"sukuna", &"s07_1_0", &"s11_1_0", &"s17_1_0", &"run70_2_0"]: check(health.has(id), "Không tìm thấy boss %s" % id)
	check(health.values().max() == health.get(&"sukuna") and health.values().count(25000000) == 1, "Sukuna phải nhiều máu nhất")
	# Many small blows and one large blow pay the same EXP.
	var boss = stage.encounters._groups[stage.FOREST_BOSS][0]
	for blows in [1, 997]:
		set_level(stage, boss.level)
		boss.reset()
		var gained := [0.0]
		var add := func(amount: float, _levels: int) -> void: gained[0] += amount
		stage.progress.experience_gained.connect(add)
		while boss.hp > 0:
			var blow := mini(boss.hp, ceili(float(boss.max_hp) / blows))
			boss.hp -= blow
			stage.progress.record_damage(boss, blow)
		stage.progress.experience_gained.disconnect(add)
		var expected: int = stage.progress.GROWTH.enemy_exp(boss.level, true)
		check(absf(gained[0] - expected) < 0.02, "%d đòn cho %.2f EXP, cần %d" % [blows, gained[0], expected])
	stage.free()

func check_sukuna() -> void:
	var stage := create_stage("sukuna.cfg")
	finish_tokyo(stage)
	set_level(stage, 80)
	var story := stage.progress.story
	stage.progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	story.chapter = story.index_of("s17")
	story.step = story.Step.REPORT
	var hunt := stage.progress.sukuna
	stage.jump_to(hunt.AREA)
	var boss := stage.encounters.sukuna
	check(boss.layers != null, "Sukuna thiếu các lớp chuyển động")
	check(boss.hp == 0, "Sukuna ra trước khi trả S17")
	story.chapter += 1
	story.step = story.Step.OFFER
	stage.load_ground()
	var before := story.snapshot()
	var yen := stage.progress.yen
	check(boss.hp == 25000000 and boss.skin.validation_error(6).is_empty(), "Sai máu hoặc hình Sukuna sau S17")
	# Existing fights keep their absolute HP until the next respawn.
	var old := stage.encounters.Hunt.new()
	check(old.restore({"damage": 8000, "hp": 32000, "returns_at": 0}) and old.health(boss.max_hp) == 32000, "Nâng HP làm mất tiến độ đánh Sukuna cũ")
	var slot := stage.targets.find(boss)
	stage.hero.position = boss.position - Vector2(150, 0)
	stage.toggle_auto()
	check(stage.auto_target != slot, "Auto tự chọn Sukuna")
	for mob in stage.targets:
		if mob != boss: mob.hp = 0
	check(stage.nearest_target() == -1, "Auto đổi sang Sukuna khi hết quái thường")
	stage.stop_auto(true)
	stage.auto_combat.select_target(slot, stage.targets, true)
	stage.toggle_auto()
	check(stage.auto_target == slot and stage.auto_combat.focus.manual, "Auto làm mất khóa Sukuna")
	stage.stop_auto(true)
	boss.take_hit(hunt.DAMAGE_GOAL - 1)
	check(stage.exp_save_in > 0, "Cấp 80 chưa hẹn lưu sát thương Sukuna")
	check(stage.progress.yen == yen, "Trao thưởng Sukuna quá sớm")
	stage.jump_to(27)
	stage.jump_to(hunt.AREA)
	check(boss.hp == boss.max_hp - hunt.damage, "Đổi khu làm Sukuna đầy máu")
	boss.take_hit(1)
	check(stage.progress.yen == yen + hunt.YEN and boss.hp > 0, "Phải thưởng ngay khi đủ sát thương")
	boss.take_hit(boss.max_hp * 2)
	var deadline := hunt.returns_at
	check(hunt.seconds_left() in [1199, 1200] and story.snapshot() == before, "Sai lịch hồi hoặc tiến độ S17")
	stage.free()
	stage = create_stage("sukuna.cfg")
	stage.jump_to(hunt.AREA)
	boss = stage.encounters.sukuna
	hunt = stage.progress.sukuna
	check(stage.save.load_error == OK and hunt.returns_at == deadline and boss.hp == 0, "Tải lại làm mất thời hạn Sukuna")
	var shifted := hunt.snapshot()
	shifted.returns_at += 86400000
	check(hunt.restore(shifted) and hunt.seconds_left() in [1199, 1200], "Lùi đồng hồ làm kẹt Sukuna")
	stage.encounters.tick_respawn(12.0, false)
	check(boss.hp == 0, "Sukuna hồi theo quái thường")
	hunt.returns_at = 1
	stage.encounters.tick_respawn(TICK, false)
	check(boss.hp == boss.max_hp and hunt.returns_at == 0, "Sukuna không trở lại khi hết hạn")
	boss.take_hit(hunt.DAMAGE_GOAL)
	check(stage.progress.yen == yen + hunt.YEN, "Nhận hai lần thưởng sát thương")
	stage.free()

func check_notebook() -> void:
	var stage := create_stage("notebook.cfg")
	var story := stage.progress.story
	finish_tokyo(stage)
	stage.progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	story.chapter = story.index_of("s18")
	set_level(stage, story.current.min_level)
	stage.transfer(stage.KAWASAKI)
	var nanami := stage.npcs[stage.Npc.NANAMI]
	var at := nanami.feet
	var box := nanami.hitbox
	check(not stage.nanami_gone and nanami.title == "Nanami Kento" and nanami.turns, "Nanami biến mất trước khi nhận S18")
	check(stage.guide.goals(stage)[4] == "Chiến thuật · Nanami", "Bảng nhiệm vụ báo sổ tay quá sớm")
	stage.transfer(story.current.giver_area)
	stand_by(stage, stage.Npc.ENVOY)
	stage.guide.choose(stage)
	check(story.accepted("s18") and story.step == stage.Story.Step.SEARCH, "Không nhận được S18")
	stage.cancel_route()
	stage.transfer(stage.KAWASAKI)
	check_reading(stage, at, box)
	var path := stage.save_path
	stage.free()
	for state in [stage_story("s18", 1), stage_story("s18", 3), stage_story("s19", 0), stage_story("s19", 4)]:
		var saved := HuntSave.new(path, &"brawler")
		check(saved.load_error == OK and saved.progress.story.restore(state, true) and saved.checkpoint() == OK, "Không lưu được mốc %s" % state)
		stage = create_stage("notebook.cfg")
		check(stage.progress.story.snapshot() == state, "Tải lại sai mốc %s" % state)
		stage.transfer(stage.KAWASAKI)
		check_reading(stage, at, box)
		stage.free()

# The school changes with the story too, and every service there stays open.
func check_absences() -> void:
	for case in [["s13", 2, false, false], ["s13", 3, true, false], ["s16", 0, true, false], ["s16", 3, true, true], ["s19", 4, true, true]]:
		var path := test_dir + "/absent_%s_%d.cfg" % [case[0], case[1]]
		var saved := HuntSave.new(path, &"brawler")
		var progress := saved.progress
		progress.tutorial.progress = progress.Tutorial.Progress.COMPLETE
		progress.forest_complete = true
		progress.level = 80
		progress.earned_points = 79 * progress.GROWTH.points_per_level
		progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
		progress.quests.counts[progress.quests.MAIN.id] = progress.quests.MAIN.goal
		progress.inventory["curse_shard"] = 20
		progress.yen = 1000
		check(progress.story.restore(stage_story(case[0], case[1]), true) and saved.checkpoint() == OK, "Không lưu được mốc %s" % [case])
		var stage := create_stage(path.get_file())
		var note := "Trường ở %s bước %d: " % [case[0], case[1]]
		if not check(stage.save.load_error == OK, note + "không tải được save"):
			stage.free()
			continue
		var teacher := stage.npcs[stage.Npc.TEACHER]
		var vendor := stage.npcs[stage.Npc.VENDOR]
		check(stage.gojo_gone == case[2] and teacher.title == ("Takeda Ryo" if case[2] else "Gojo Satoru") and teacher.turns, note + "sai người ở chỗ Gojo")
		check(stage.maki_gone == case[3] and vendor.title == ("Arai Chiyo" if case[3] else "Maki Zenin") and vendor.turns, note + "sai người ở chỗ Maki")
		check(stage.npcs[stage.Npc.PRINCIPAL].title == ("Kudo Aya" if case[2] else "Yaga Masamichi"), note + "sai người giữ hồ sơ")
		check(teacher.feet == stage.GOJO and vendor.feet == stage.MAKI and teacher.sprite.visible and vendor.sprite.visible, note + "đổi chỗ hoặc bị ẩn")
		check("".join(stage.progress.story.teacher_lines()).contains("tin mới") or not case[2] or case[1] == 4, note + "Takeda chưa nhận báo cáo")
		# The forest quest is paid, the shop trades and the old lesson can be fought again.
		stand_by(stage, stage.Npc.TEACHER)
		var yen := stage.progress.yen
		stage.interact_quest(false)
		check(stage.progress.yen == yen + stage.progress.quests.MAIN.yen, note + "không trả được nhiệm vụ đền")
		stand_by(stage, stage.Npc.TEACHER)
		stage.director.depart(stage)
		check(stage.route_target == stage.Story.JOGO, note + "không ôn lại được với Jogo")
		stage.cancel_route()
		stand_by(stage, stage.Npc.VENDOR)
		stage.shop_open = true
		yen = stage.progress.yen
		stage.buy(stage.Economy.HP)
		check(stage.progress.yen == yen - stage.Economy.CATALOG[stage.Economy.HP].buy, note + "không mua được thuốc")
		stage.free()

func stage_story(id: String, step: int) -> Dictionary:
	return {"id": id, "step": step}

func check_reading(stage: CampusGame, at: Vector2, box: Rect2) -> void:
	var note := "Sổ tay ở %s: " % stage.progress.story.snapshot()
	var book := stage.npcs[stage.Npc.NANAMI]
	check(stage.nanami_gone and book.title == "Takeda Ryo" and book.role == "Sổ tay Nanami" and book.turns, note + "thiếu người giữ sổ")
	check(book.feet == at and book.hitbox == box and book.sprite.visible, note + "đổi chỗ hoặc bị ẩn")
	check(stage.guide.goals(stage)[4] == "Đọc sổ tay · Nanami", note + "bảng nhiệm vụ vẫn mời nói chuyện")
	stage.guide.follow(stage, 4)
	for i in 1800:
		if stage.dialogue: break
		stage.advance(TICK)
	if not check(stage.dialogue and stage.speaker == stage.Npc.NANAMI, note + "không mở được"): return
	check(stage.guide.action(stage) == "Đóng" and stage.guide.blocked(stage).is_empty() and stage.guide.lines(stage).size() == 2, note + "vẫn còn lời mời của người giao việc")
	stage.hud.station.click(stage.hud, stage.hud.choice().get_center())
	check(stage.hud.station.tactic_page == 0 and stage.save.tactics_seen, note + "không đọc được trang đầu")
	stage.hud.station.click(stage.hud, stage.hud.service_button(1).get_center())
	check(stage.hud.station.tactic_page == 1, note + "không đọc được trang hai")
	var before := stage.progress.story.snapshot()
	stage.guide.choose(stage)
	check(not stage.dialogue and stage.route_target < 0 and stage.progress.story.snapshot() == before, note + "đóng sổ làm đổi cốt truyện")

# Kills on a farm never move a chapter, whatever step it is on and wherever it is fought.
func check_farm_kills(stage: CampusGame) -> void:
	if not stage.zone.encounter: return
	var story := stage.progress.story
	var before := story.step
	for step in [stage.Story.Step.SEARCH, stage.Story.Step.BOSS]:
		story.step = step
		for actor in stage.targets.slice(0, 3): actor.take_hit(actor.max_hp * 2)
		check(story.step == step and stage.director.scene == stage.director.Scene.NONE, "Hạ quái ở %s làm đổi bước cốt truyện" % stage.zone.title)
	story.step = before
	stage.checkpoint()

func play_s05(stage: CampusGame) -> void:
	var inquiry := stage.progress.s05
	var sewer_area := inquiry.mission.sewer_area
	stage.transfer(inquiry.mission.area)
	check(stage.map_index == inquiry.mission.area and stage.zone_locked(sewer_area), "Rạp phim chưa mở hoặc cống mở quá sớm")
	var notes := {}
	for clue in 2:
		check(stage.guide.goals(stage)[0].ends_with("%d/2" % clue), "Bảng nhiệm vụ đếm sai dấu vết: " + stage.guide.goals(stage)[0])
		stage.guide.follow(stage, 0)
		for i in 1800:
			stage.advance(TICK)
			if inquiry.clues != 0 and int(inquiry.has_clue(0)) + int(inquiry.has_clue(1)) > clue: break
		notes[stage.hud.shop.message] = true
	check(inquiry.sewer_open() and stage.progress.story.step == stage.Story.Step.BOSS, "Xem đủ hai dấu nhưng cống chưa mở")
	check(notes.size() == 2, "Hai dấu vết phải có hai ghi chú")
	check(HuntSave.new(stage.save_path, stage.class_id).progress.s05.sewer_open(), "Chưa lưu mốc mở cống")
	stage.transfer(sewer_area)
	check(stage.map_index == sewer_area and stage.director.event == inquiry.mission, "Trận dưới cống không chạy")
	stage.hero.position = stage.director.sewer.victim.position - Vector2(150, 0)
	stage.safe_time = 0.0
	advance(stage, 0.1)
	check(close_scenes(stage) == [int(stage.director.Scene.ENCOUNTER)], "Thiếu lời Nanami khi nhận ra nạn nhân")
	for cluster in stage.director.sewer.clusters: cluster.take_hit(99999)
	advance(stage, 0.1)
	check(stage.guide.goals(stage)[0].contains("bậc thang"), "Không chỉ đường tới bậc thang")
	stage.guide.follow(stage, 0)
	for i in 1800:
		stage.advance(TICK)
		if stage.director.scene != stage.director.Scene.NONE: break
	check(close_scenes(stage) == [int(stage.director.Scene.RESCUE), int(stage.director.Scene.AFTERMATH)], "Thiếu hồi kết dưới cống")
	advance(stage, 0.05)

func play_waves(stage: CampusGame, mission: CampusGame.Story.Mission) -> void:
	var note := mission.id + ": "
	var scenes := stage.director.Scene
	stage.transfer(mission.fight_area())
	check(stage.map_index == mission.fight_area() and stage.director.event == mission, note + "trận không chạy")
	check(stage.director.wave == 0 and stage.live_targets().size() == stage.encounters.wave_size(0), note + "sai đợt đầu")
	check(stage.auto_skip().is_empty(), note + "Auto bỏ qua quái")
	for i in stage.targets.size():
		var scenery: bool = mission.fight.spawns[i].kind == stage.Encounters.Spawn.Kind.WARD
		check((stage.targets[i].level == 0) == scenery, note + "%s sai cấp quái" % mission.fight.spawns[i].id)
	var skins := {"s07": &"todo", "s08": &"hanami", "s11": &"toji"}
	if skins.has(mission.id):
		var opponent = stage.targets.back()
		check(opponent.boss and opponent.title == mission.boss and opponent.skin != null and opponent.skin.validation_error(6).is_empty() and mission.fight.spawns.back().skin == skins[mission.id], note + "thiếu đối thủ hoặc sai hình")
	if mission.id == "s14" and stage.megumi: check_pressure(stage)
	for wave in range(0, mission.fight.last_wave + 1):
		check(stage.guide.goals(stage)[0].contains("Còn %d" % stage.encounters.wave_size(wave)), note + "bảng nhiệm vụ đếm sai đợt %d" % wave)
		check(stage.live_targets().size() == stage.encounters.wave_size(wave), note + "sai số mục tiêu ở đợt %d" % wave)
		if wave == 1:
			# Losing after the search does not send the player through it again.
			var saved := HuntSave.new(stage.save_path, stage.class_id)
			check(saved.progress.story.step == stage.Story.Step.BOSS, note + "chưa lưu mốc trận chính")
			stage.life = 1
			stage.safe_time = 0.0
			stage.hurt = 0.0
			for i in 200:
				if stage.receive_damage(99999, Vector2.ZERO, true): break
				stage.hurt = 0.0
			if mission.id == "s07":
				check(not stage.revival.waiting and stage.life == stage.max_life, note + "đấu tập mở hồi sinh")
				check(close_scenes(stage) == [int(scenes.ENCOUNTER)], note + "thiếu lời mời đấu lại")
				check(stage.targets.back().hp == stage.targets.back().max_hp, note + "Todo chưa về vạch")
				stage.transfer(mission.giver_area)
				check(stage.map_index == mission.giver_area and stage.life == 20 and not stage.director.sparring(), note + "rời trận tập không trả lại HP")
				stage.transfer(mission.fight_area())
				check(stage.director.sparring() and stage.life == stage.max_life and stage.director.wave == 1, note + "quay lại trận tập sai")
			else:
				check(stage.revival.waiting, note + "không gục được")
				var home := stage.home_area()
				stage.revival.choose(stage, false)
				check(stage.map_index == home and home == mission.giver_area, note + "gục xong về %s" % stage.zone.title)
				stage.transfer(mission.fight_area())
				check(stage.director.wave == 1 and stage.live_targets().size() == stage.encounters.wave_size(1), note + "gục xong phải đánh lại từ đợt đầu")
		if mission.id == "s14" and wave == mission.fight.last_wave:
			# This one cannot be beaten, only held off.
			var bearer = stage.targets.back()
			bearer.take_hit(bearer.max_hp * 3)
			check(bearer.hp == 1, note + "đặc cấp gục trước khi có tín hiệu")
			bearer.special.held = bearer.special.HOLD
			bearer.take_hit(1)
			stage.hero.position = bearer.position - Vector2(120, 0)
			stage.safe_time = 0.0
			for i in 240:
				stage.life = stage.max_life
				stage.advance(TICK)
				if stage.director.scene != scenes.NONE: break
		else:
			clear_wave(stage)
			if mission.id == "s07" and wave == 0:
				stage.life = 20
				stage.director.tick(stage)
				check(stage.life == stage.max_life, note + "chưa hồi đầy khi vào trận tập")
			advance(stage, 0.05)
		if wave == mission.fight.last_wave: break
		var expected: Array[int] = []
		if wave == 0: expected = [int(scenes.ENCOUNTER)]
		elif wave + 1 == mission.fight.last_wave and not mission.interlude.is_empty(): expected = [int(scenes.INTERLUDE)]
		check(close_scenes(stage) == expected, note + "sai hội thoại sau đợt %d" % wave)
	if mission.way_out != Vector2.ZERO:
		check(stage.director.leaving and stage.director.scene == scenes.NONE, note + "xong trận khi chưa tới lối thoát")
		stage.guide.follow(stage, 0)
		for i in 2400:
			stage.advance(TICK)
			if stage.director.scene != scenes.NONE: break
	check(close_scenes(stage) == [int(scenes.RESCUE), int(scenes.AFTERMATH)], note + "thiếu hồi kết")
	advance(stage, 0.05)

# Megumi holds the special grade off from far away, but only while the shikigami land blows.
func check_pressure(stage: CampusGame) -> void:
	var bearer = stage.targets.back()
	for by_spirit in [false, true]:
		bearer.reset()
		stage.hero.position = bearer.position - Vector2(900, 0)
		bearer.take_hit(bearer.max_hp * 3)
		check(bearer.hp == 1, "Đặc cấp S14 không giữ lại 1 HP")
		if by_spirit: stage.megumi.strike_post(bearer, 1, 2)
		bearer.pursue(0.1)
		check((bearer.special.held > 0.0) == by_spirit, "Cầm chân từ xa %s" % ("không nhận đòn của thức thần" if by_spirit else "chạy khi không ai gây áp lực"))
	stage.transfer(stage.home_area())
	stage.transfer(stage.progress.story.current.fight_area())

# Rematches give no second reward and never touch the saved chapter.
func check_rematches(stage: CampusGame) -> void:
	for area in [10, 11, 13, 14, 22, 25, 30]:
		stage.transfer(area)
		var before := stage.progress.story.snapshot()
		var inquiry := stage.progress.s05.snapshot()
		var money := stage.progress.yen
		check(stage.director.event == null, "Trận cũ tự chạy lại ở " + stage.zone.title)
		stage.replay_story()
		check(stage.director.event != null and stage.director.replay, "Không đấu lại được ở " + stage.zone.title)
		if area == 10:
			stage.director.sewer.victim.take_hit(1)
			for cluster in stage.director.sewer.clusters: cluster.take_hit(99999)
			advance(stage, 0.05)
			close_scenes(stage)
			stage.hero.position = stage.progress.s05.mission.stairs
			advance(stage, 0.05)
		else:
			for wave in stage.director.event.fight.last_wave + 1:
				clear_wave(stage)
				advance(stage, 0.05)
				if wave < stage.director.event.fight.last_wave: close_scenes(stage)
			if stage.director.leaving:
				stage.hero.position = stage.director.event.way_out
				advance(stage, 0.05)
		check(close_scenes(stage).size() == 2, "Đấu lại không có hồi kết ở " + stage.zone.title)
		advance(stage, 0.05)
		check(stage.progress.story.snapshot() == before and stage.progress.s05.snapshot() == inquiry and stage.progress.yen == money, "Đấu lại làm đổi tiến độ ở " + stage.zone.title)
		check(stage.director.event == null, "Đấu lại xong mà trận chưa đóng")

# Auto fights whole chapters. It may not freeze, not even when bodies on both sides leave no room to step back.
func check_auto(class_id: StringName) -> void:
	for id in ["s06", "s07", "s08", "s09", "s12", "s14", "s17", "s18", "s19"]:
		var stage := create_stage("auto_%s_%s.cfg" % [class_id, id], class_id)
		var story := stage.progress.story
		finish_tokyo(stage)
		stage.progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
		story.chapter = story.index_of(id)
		story.step = stage.Story.Step.SEARCH
		set_level(stage, story.current.min_level)
		for book in stage.progress.lessons.book: stage.progress.lessons.levels[book] = 5
		Loadout.dress(stage)
		stage.transfer(story.current.fight_area())
		var seconds := 0.0
		var idle := 0.0
		while story.step != stage.Story.Step.REPORT and seconds < 400.0 and idle < 4.0:
			close_scenes(stage)
			if stage.director.leaving: stage.guide.follow(stage, 0)
			elif not stage.auto_enabled: stage.toggle_auto()
			stage.life = stage.max_life
			var before := stage.hero.position
			stage.advance(TICK)
			seconds += TICK
			var resting: bool = stage.hero.position == before and stage.hero.action < 0 and class_id == &"brawler"
			idle = idle + TICK if resting else 0.0
		print("%s của %s: %.0f giây" % [id, class_id, seconds])
		check(story.step == stage.Story.Step.REPORT, "%s: Auto của %s dừng ở đợt %d sau %.0f giây (đứng yên %.1f)" % [id, class_id, stage.director.wave, seconds, idle])
		stage.free()
	# Wedged between two bodies, right beside the target.
	if class_id != &"brawler": return
	var stage := create_stage("wedged.cfg")
	finish_tokyo(stage)
	set_level(stage, 30)
	stage.map_index = stage.DETENTION_WING
	stage.load_ground()
	stage.hero.position = Vector2(1700, 1100)
	for i in stage.targets.size(): stage.targets[i].hp = 0
	stage.targets[0].reset()
	stage.targets[0].position = stage.hero.position + Vector2(64, 0)
	stage.toggle_auto()
	stage.movement.blocked = true
	check(stage.is_pinned(), "Kẹt sát quái mà Auto không chịu đánh tại chỗ")
	stage.targets[0].position.x += 400
	check(not stage.is_pinned(), "Auto đánh tại chỗ khi quái ở ngoài tầm")
	stage.free()

func check_hunts(class_id: StringName) -> void:
	var stage := create_stage("hunts_%s.cfg" % class_id, class_id)
	finish_tokyo(stage)
	set_level(stage, 80)
	var quests := stage.progress.quests
	check(quests.HUNTS.size() == 6, "Mỗi vùng cần một việc săn")
	for hunt in quests.HUNTS:
		stage.progress.story.chapter = stage.progress.story.index_of(hunt.opens_after)
		stage.progress.story.step = stage.Story.Step.REPORT
		stage.progress.s05.restore({"step": 5 if hunt != quests.HUNT else 0, "clues": 3 if hunt != quests.HUNT else 0, "identified": hunt != quests.HUNT}, true)
		check(stage.progress.interact_quest(hunt, stage.save.checkpoint) == ERR_UNAVAILABLE, hunt.id + " mở quá sớm")
		stage.progress.story.chapter = stage.progress.story.chapters.size() - 1
		stage.progress.story.step = stage.Story.Step.COMPLETE
		stage.progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
		stage.transfer(hunt.board)
		check(stage.map_index == hunt.board and stage.local_hunt() == hunt, hunt.id + " không có trên bảng")
		stand_by(stage, stage.Npc.NITTA)
		stage.take_hunt()
		check(quests.accepted(hunt), hunt.id + " không nhận được")
		for area in hunt.areas:
			stage.transfer(area)
			var before: int = quests.counts[hunt.id]
			clear_wave(stage)
			check(quests.counts[hunt.id] == mini(hunt.goal, before + stage.zones[area].encounter.spawns.size()), hunt.id + " đếm sai ở " + stage.zone.title)
		quests.counts[hunt.id] = 0
		for area in hunt.areas:
			if not stage.progress.story.fight_at(area, true): continue
			stage.transfer(area)
			stage.replay_story()
			clear_wave(stage)
			check(stage.director.event != null and quests.counts[hunt.id] == 0, hunt.id + " đếm cả quái trong trận cốt truyện")
		if 25 in hunt.areas:
			set_level(stage, 65)
			stage.transfer(hunt.board)
			stand_by(stage, stage.Npc.COORDINATOR)
			check(stage.dungeons.enter(stage, 4) and stage.local_hunt() == hunt, "Không vào được phó bản ở khu săn")
			clear_wave(stage)
			check(quests.counts[hunt.id] == 0, hunt.id + " đếm cả quái trong phó bản")
			stage.dungeons.leave(stage)
			set_level(stage, 80)
		quests.counts[hunt.id] = hunt.goal
		var saved := HuntSave.new(stage.save_path, class_id)
		check(saved.load_error == OK and saved.progress.quests.accepted(hunt), hunt.id + " mất khi tải lại")
		stage.transfer(hunt.board)
		stand_by(stage, stage.Npc.NITTA)
		var yen := stage.progress.yen
		stage.take_hunt()
		check(quests.paid(hunt) and stage.progress.yen == yen + hunt.yen, hunt.id + " trả sai thưởng")
		stand_by(stage, stage.Npc.NITTA)
		stage.take_hunt()
		check(stage.progress.yen == yen + hunt.yen, hunt.id + " trả thưởng hai lần")
	stage.free()

# Saves from the build that ended with S04, and ones that contradict themselves.
func check_saves() -> void:
	var path := test_dir + "/old.cfg"
	var saved := HuntSave.new(path)
	saved.progress.tutorial.progress = saved.progress.Tutorial.Progress.COMPLETE
	check(saved.checkpoint() == OK, "Không lưu được save mẫu")
	var cases := [
		[{"id": "jogo", "step": 4}, null, "s05", 0], [{"id": "jogo", "step": 3}, null, "jogo", 3],
		[{"id": "jogo", "step": 4}, {"step": 1, "clues": 1, "identified": false}, "s05", 1],
		[{"id": "jogo", "step": 4}, {"step": 2, "clues": 3, "identified": true}, "s05", 2],
		[{"id": "jogo", "step": 4}, {"step": 4, "clues": 3, "identified": true}, "s05", 3],
		[{"id": "jogo", "step": 4}, {"step": 5, "clues": 3, "identified": true}, "s06", 0],
		[{"id": "s09", "step": 2}, {"step": 5, "clues": 3, "identified": true}, "s09", 2],
		[{"id": "s09", "step": 2}, {"step": 1, "clues": 0, "identified": false}, "", 0],
		[{"id": "jogo", "step": 1}, {"step": 1, "clues": 0, "identified": false}, "", 0],
		[{"id": "s08", "step": 4}, {"step": 5, "clues": 3, "identified": true}, "", 0],
		[{"id": "s99", "step": 1}, null, "", 0],
	]
	for entry in cases:
		var config := ConfigFile.new()
		config.load(saved._path)
		config.set_value(HuntSave.SECTION, "main_story", entry[0])
		if entry[1] == null: config.erase_section_key(HuntSave.SECTION, "s05")
		else: config.set_value(HuntSave.SECTION, "s05", entry[1])
		var file := test_dir + "/case.cfg"
		config.save(file)
		var loaded := HuntSave.new(file)
		if entry[2] == "":
			check(loaded.load_error == ERR_INVALID_DATA, "Nhận save mâu thuẫn: %s" % [entry])
			continue
		if not check(loaded.load_error == OK, "Từ chối save hợp lệ: %s" % [entry]): continue
		var story := loaded.progress.story
		check(story.current.id == entry[2] and int(story.step) == entry[3], "Save cũ mở sai chương: %s thành %s" % [entry, story.snapshot()])

# Walks the whole road through real gates, one zone at a time.
func check_road() -> void:
	var stage := create_stage("road.cfg")
	finish_tokyo(stage)
	stage.progress.story.chapter = stage.progress.story.chapters.size() - 1
	stage.progress.story.step = stage.Story.Step.COMPLETE
	stage.progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	set_level(stage, 80)
	stage.transfer(stage.KAWASAKI)
	stage.walk_to_zone(30)
	var ticks := 0
	while stage.map_index != 30 and ticks < 60 * 1500:
		stage.life = stage.max_life
		stage.advance(TICK)
		ticks += 1
	check(stage.map_index == 30, "Đi bộ từ Kawasaki dừng ở %s" % stage.zone.title)
	print("Kawasaki tới Hố sụt: %.0f giây đi bộ" % (ticks * TICK))
	stage.free()

# What the last boss of a chapter drops is still there once the closing pages are read.
func check_spoils() -> void:
	for id: String in ["s06", "s12", "s17"]:
		var stage := create_stage("spoils_%s.cfg" % id)
		finish_tokyo(stage)
		set_level(stage, 80)
		var story := stage.progress.story
		story.chapter = story.index_of(id)
		story.step = stage.Story.Step.SEARCH
		stage.transfer(story.current.fight_area())
		for wave in story.current.fight.last_wave + 1:
			close_scenes(stage)
			stage.loot.clear()
			clear_wave(stage)
			advance(stage, 0.05)
		check(stage.director.scene == stage.director.Scene.RESCUE and not stage.loot.piles.is_empty(), id + ": boss không rơi đồ")
		var fallen := stage.loot.piles.duplicate()
		# Every drop is a matter of luck, so compare with what really fell.
		var expected := {}
		for pile in fallen:
			for item: String in pile.items:
				var amount: int = 1 if stage.loot.Gear.is_gear(item) else pile.items[item]
				expected[item] = expected.get(item, 0) + amount
		close_scenes(stage)
		advance(stage, 0.05)
		check(not stage.director.event_over and stage.loot.piles == fallen, id + ": đồ của boss biến mất sau hồi kết")
		var yen := stage.progress.yen
		var bag := stage.progress.inventory.duplicate()
		var pieces := stage.progress.gear.owned.size()
		for pile in fallen:
			stage.hero.position = pile.point
			stage.safe_time = 9.0
			advance(stage, 0.4)
		check(stage.loot.piles.is_empty() and stage.loot.reserved.is_empty(), id + ": không nhặt được đồ của boss")
		for item: String in expected:
			if stage.loot.Gear.is_gear(item): pieces += 1
			elif item == stage.loot.Economy.YEN: yen += expected[item]
			else: check(stage.progress.inventory.get(item, 0) == bag.get(item, 0) + expected[item], id + ": sai số " + item)
		check(stage.progress.yen == yen, id + ": sai số Yên của boss")
		check(stage.progress.gear.owned.size() == pieces, id + ": thiếu trang bị của boss")
		# Another zone starts with a clean floor.
		stage.loot.drop(stage.hero.position, {"yen": 5})
		stage.transfer(stage.home_area())
		check(stage.loot.piles.is_empty(), id + ": đồ theo sang khu khác")
		stage.free()

func click(stage: CampusGame, at: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at * stage.hud.scale
	stage._unhandled_input(press)

# An open guide must not swallow the clicks meant for the revival panel or a story page.
func check_covered_panels() -> void:
	for panel: String in ["handbook", "activities"]:
		var stage := create_stage("covered_%s.cfg" % panel)
		finish_tokyo(stage)
		stage.transfer(stage.FOREST)
		stage.hud.get(panel).toggle()
		stage.revival.begin(stage)
		stage.advance(TICK)
		check(not stage.hud.get(panel).open and (panel != "handbook" or not stage.hud.handbook.search.visible), panel + " che bảng hồi sinh")
		var home := stage.home_area()
		click(stage, stage.hud.revival_panel.button(stage.hud, false).get_center())
		check(not stage.revival.waiting and stage.map_index == home and home != stage.FOREST, panel + ": không về được làng")
		check(stage.life == stage.max_life and stage.hero.position == stage.constrain(stage.hero.position), panel + ": về làng sai chỗ hoặc thiếu máu")
		stage.hud.get(panel).toggle()
		stage.director.scene = stage.director.Scene.RESCUE
		stage.advance(TICK)
		click(stage, stage.director.button(stage.hud).get_center())
		check(stage.director.scene == stage.director.Scene.AFTERMATH, panel + " che trang truyện")
		stage.director.proceed()
		stage.hud.get(panel).toggle()
		advance(stage, 0.1)
		check(stage.hud.get(panel).open, panel + " tự đóng khi không có gì che")
		stage.free()

func run() -> void:
	started = true
	if check(DirAccess.make_dir_absolute(test_dir) == OK, "Không tạo được thư mục save thử"):
		var only := ""
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--only="): only = argument.get_slice("=", 1)
		if only in ["", "saves"]:
			check_zones()
			check_boss_motion()
			check_notebook()
			check_boss_health()
			check_sukuna()
			check_absences()
			check_potions()
			check_growth()
			check_saves()
			check_road()
		if only in ["", "endings"]:
			check_spoils()
			check_covered_panels()
		for class_id: StringName in [&"brawler", &"summoner", &"caster"]:
			if only not in ["", String(class_id)]: continue
			check_story(class_id)
			check_hunts(class_id)
		for class_id: StringName in [&"brawler", &"summoner", &"caster"]:
			if only in ["", "auto-" + String(class_id)]: check_auto(class_id)
	finish()

func finish() -> void:
	finished = true
	if DirAccess.dir_exists_absolute(test_dir):
		for file_name in DirAccess.get_files_at(test_dir):
			DirAccess.remove_absolute(test_dir + "/" + file_name)
		DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: every region, chapters S05 to S19, hunts, older saves and the road to Shibuya")
	quit(1 if failures > 0 else 0)
