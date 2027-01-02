extends "res://tools/check_regions.gd"

# godot --headless --script res://tools/check_boss_domain.gd
# The special phase of Sukuna, Todo, Toji, Hanami and Mahito, in the open, in chapters and in dungeons.
# Add -- --only=rules, --only=bosses, --only=auto or --only=auto-bosses to run one part.
# The Auto fights wear shop gear. Add --bare to fight without gear or points and compare.
const Domain := preload("res://characters/enemies/story/boss_domain.gd")
const Enemy := preload("res://characters/enemies/forest_curse.gd")
const Phase := Domain.Phase

func run() -> void:
	started = true
	if check(DirAccess.make_dir_absolute(test_dir) == OK, "Không tạo được thư mục save thử"):
		var only := ""
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--only="): only = argument.get_slice("=", 1)
		if only in ["", "rules"]:
			check_clock()
			check_opening()
			check_sukuna_cues()
			check_cuts()
			check_crossing_slash()
			check_crossing_run()
			check_melee()
			check_cleanup()
			check_reload()
			check_owners()
		if only in ["", "bosses"]: check_bosses()
		if only in ["", "auto-bosses"]: check_auto_bosses()
		if only in ["", "auto"]:
			for class_id: StringName in [&"brawler", &"summoner", &"caster"]: check_auto_fight(class_id)
	finish()

func finish() -> void:
	if failures == 0: print("OK: boss domain checks completed")
	super()

# The same cuts at the same times, whatever the frame rate.
func check_clock() -> void:
	for who: StringName in Domain.RULES:
		var rules: Dictionary = Domain.RULES[who]
		var length: float = rules.seconds[0] + rules.seconds[1] + rules.seconds[2]
		check(rules.seconds[0] >= 1.0, "%s: báo trước quá ngắn" % who)
		check(rules.beats.back() < rules.seconds[1], "%s: nhịp cuối rơi ngoài pha chém" % who)
		for i in range(1, rules.beats.size()): check(rules.beats[i] - rules.beats[i - 1] > 0.55, "%s: hai nhịp quá sát, nhịp sau bị bỏ qua" % who)
		for rate in [7, 30, 60, 120, 144]:
			var note := "%s ở %d Hz: " % [who, rate]
			var domain := Domain.new(who)
			check(domain.phase == Phase.IDLE and domain.phase_progress == 0.0 and domain.pulse_age == INF, note + "không bắt đầu ở IDLE")
			domain.open(Vector2(100, 200), Vector2(300, 400))
			var center := Vector2(300, 400) if who == &"todo" else Vector2(100, 200)
			var seen: Array[int] = [domain.phase]
			var cuts := 0
			var clock := 0.0
			var first := -1.0
			while domain.running and clock < 20.0:
				var landed := domain.advance(1.0 / rate)
				clock += 1.0 / rate
				if landed > 0 and first < 0.0: first = clock
				cuts += landed
				if domain.phase != seen.back(): seen.append(domain.phase)
				check(domain.phase_progress >= 0.0 and domain.phase_progress <= 1.0, note + "phase_progress ra ngoài 0..1")
				if domain.running: check(domain.center == center, note + "đổi điểm phát chiêu giữa chừng")
			check(seen == [Phase.WINDUP, Phase.ACTIVE, Phase.RECOVERY, Phase.IDLE], note + "sai thứ tự pha %s" % [seen])
			check(cuts == rules.beats.size(), note + "%d nhịp" % cuts)
			var due: float = rules.seconds[0] + rules.beats[0]
			check(first >= due - 0.001 and first <= due + 1.01 / rate, note + "nhịp đầu ở %.3f giây" % first)
			check(absf(clock - length) <= 1.01 / rate, note + "kéo dài %.3f giây" % clock)
			check(domain.spent and not domain.ready(1, 100), note + "mở được lần hai trong một trận")
			domain.reset()
			check(domain.ready(50, 100) and not domain.ready(51, 100) and not domain.ready(0, 100), note + "sai mốc 50%")

func arena(file_name: String, class_id := &"brawler") -> CampusGame:
	var stage := create_stage(file_name, class_id)
	finish_tokyo(stage)
	set_level(stage, 80)
	stage.progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	stage.progress.story.chapter = stage.progress.story.index_of("s17") + 1
	stage.progress.story.step = stage.Story.Step.OFFER
	stage.jump_to(stage.progress.sukuna.AREA)
	stage.safe_time = 0.0
	return stage

# Only Sukuna is left, so every hit comes from him.
func duel(file_name: String) -> CampusGame:
	var stage := arena(file_name)
	for mob in stage.targets:
		if mob != stage.encounters.sukuna: mob.hp = 0
	stage.hero.position = stage.encounters.sukuna.position + Vector2(-160, 0)
	return stage

func wait_for(stage: CampusGame, phase: Phase, seconds := 8.0) -> bool:
	var domain := stage.encounters.sukuna.boss_domain
	for i in roundi(seconds / TICK):
		if domain.phase == phase: return true
		stage.life = stage.max_life
		stage.advance(TICK)
	return domain.phase == phase

func check_opening() -> void:
	var stage := duel("opening.cfg")
	var boss := stage.encounters.sukuna
	boss.take_hit(boss.max_hp / 2 - 1)
	check(not wait_for(stage, Phase.WINDUP, 6.0), "Mở lãnh địa khi còn trên 50% máu")
	boss.take_hit(1)
	check(boss.hp * 2 == boss.max_hp and wait_for(stage, Phase.WINDUP), "Không mở ở đúng 50% máu")
	var at := boss.position
	check(boss.boss_domain.center == at, "Tâm không đặt tại Sukuna")
	var life := stage.max_life
	stage.life = life
	stage.hurt = 0.0
	for i in roundi(1.45 / TICK): stage.advance(TICK)
	check(boss.boss_domain.phase == Phase.WINDUP and stage.life == life, "Mất máu khi đang báo trước")
	check(wait_for(stage, Phase.RECOVERY) and boss.position == at, "Sukuna di chuyển khi mở lãnh địa")
	check(wait_for(stage, Phase.IDLE) and not wait_for(stage, Phase.WINDUP, 12.0), "Mở lãnh địa hai lần trong một trận")
	stage.free()
	# Too far away to fight: nothing opens until the player comes back.
	stage = duel("far.cfg")
	boss = stage.encounters.sukuna
	stage.hero.position = boss.home + Vector2(-900, 200)
	boss.take_hit(boss.max_hp * 3 / 5)
	check(not wait_for(stage, Phase.WINDUP, 3.0), "Mở lãnh địa khi người chơi ở xa")
	stage.hero.position = boss.position + Vector2(-160, 0)
	check(wait_for(stage, Phase.WINDUP), "Không mở khi người chơi quay lại")
	# A stun during the warning does not close it.
	boss.apply_control(boss.ControlKind.STUN, 3.0)
	check(wait_for(stage, Phase.ACTIVE, 1.6), "Choáng làm kẹt lãnh địa")
	stage.free()

func check_sukuna_cues() -> void:
	var stage := duel("sukuna_cues.cfg")
	var boss := stage.encounters.sukuna
	var domain := boss.boss_domain
	var rig := boss.layers
	var voice := stage.settings.boss_voice
	var events: Array[bool] = []
	domain.windup_changed.connect(func(active: bool) -> void: events.append(active))
	stage.settings.set_audio({"effects": 70, "music": 0})
	for side in [-1, 1]:
		boss.facing = -side
		rig.reset(boss.position, boss.facing)
		rig.sample(side, 0.68, true, 0.0)
		var gap := Enemy.BossFX.dismantle_source(rig) - rig.cast_tip()
		check(gap.x * side > 40 and gap.y < -30, "Tụ chiêu che tay Sukuna hướng %d" % side)
		domain.reset()
		events.clear()
		domain.open(boss.position, stage.hero.position)
		check(voice.stream == preload("res://characters/enemies/story/sukuna_cry.wav"), "Thiếu tiếng hét mở lãnh địa")
		for i in 126:
			domain.advance(1.0 / 120)
			rig.advance(1.0 / 120, boss, true)
		var far := rig.active.fist(rig.pose, 0)
		var near := rig.active.fist(rig.pose, 1)
		check(far.distance_to(near) < 32 and near.y < rig.pose.hips.y, "Sukuna chưa chụm tay kết ấn")
		check(rig.seal_center().is_equal_approx(rig.transform * far.lerp(near, 0.5)), "Chú lực lệch khỏi tâm ấn")
		domain.advance(0.46)
		rig.advance(TICK, boss, true)
		check(rig.active == rig.release and is_equal_approx(rig.active.set_data.arm[1], 1.0), "Chưa bung tay khi chém")
		domain.advance(5.0)
		check(events == [true, false] and voice.stream == null, "Tiếng hét lặp theo nhịp chém")
	domain.reset()
	domain.open(boss.position, stage.hero.position)
	boss.reset()
	check(voice.stream == null, "Đặt lại trận chưa ngắt tiếng hét")
	domain.open(boss.position, stage.hero.position)
	stage.settings.set_audio({"effects": 0, "music": 0})
	check(voice.stream == null, "Tắt hiệu ứng chưa ngắt tiếng hét")
	domain.reset()
	domain.open(boss.position, stage.hero.position)
	check(voice.stream == null, "Vẫn hét khi đã tắt hiệu ứng")
	stage.free()

func check_cuts() -> void:
	var rules := HuntSave.Progress.BUILDS
	var dodge: float = rules.base["dodge"]
	rules.base["dodge"] = 0.0
	var losses := {}
	for place in ["near", "corner", "opposite", "leave", "enter"]:
		var stage := duel("cuts_%s.cfg" % place)
		var boss := stage.encounters.sukuna
		var domain := boss.boss_domain
		boss.take_hit(boss.max_hp / 2)
		if not check(wait_for(stage, Phase.WINDUP), "Không mở lãnh địa: " + place): return
		var near := domain.center + Vector2(-160, 0)
		var corner := stage.constrain(Vector2.ZERO)
		var opposite := stage.constrain(stage.zone.map_size)
		check(corner.distance_to(near) > 1200 and opposite.distance_to(near) > 1200, "Chưa thử ở hai góc xa boss")
		var hits := 0
		var lost := 0
		while domain.running:
			var late := domain.phase == Phase.ACTIVE and domain.phase_progress > 0.5
			match place:
				"near": stage.hero.position = near
				"corner": stage.hero.position = corner
				"opposite": stage.hero.position = opposite
				"leave": stage.hero.position = corner if late else near
				"enter": stage.hero.position = near if late else opposite
			stage.life = stage.max_life
			var counting := domain.phase in [Phase.WINDUP, Phase.ACTIVE]
			stage.advance(TICK)
			if counting and stage.life < stage.max_life:
				hits += 1
				lost += stage.max_life - stage.life
		losses[place] = [hits, snappedf(100.0 * lost / stage.max_life, 0.1)]
		var wanted: int = domain.rules.beats.size()
		check(hits == wanted, "%s: trúng %d nhát, cần %d" % [place, hits, wanted])
		stage.free()
	print("Nhát trúng và % máu mất, Yuji cấp 80 không đồ: ", losses)
	# Sprint beyond the old 470-unit circle before the first cut.
	var stage := duel("run.cfg")
	var boss := stage.encounters.sukuna
	boss.take_hit(boss.max_hp / 2)
	check(wait_for(stage, Phase.WINDUP), "Không mở lãnh địa khi chạy thử")
	stage.life = stage.max_life
	for i in roundi(0.4 / TICK): stage.advance(TICK)
	stage.destination = stage.constrain(Vector2.ZERO)
	while boss.boss_domain.phase == Phase.WINDUP: stage.advance(TICK)
	check(((stage.hero.position - boss.position) / stage.PROJECT).length() > 470.0, "Chưa chạy qua biên cũ")
	stage.advance(TICK)
	check(stage.life < stage.max_life, "Chạy khỏi biên cũ làm né được toàn bộ lãnh địa")
	rules.base["dodge"] = dodge
	stage.free()

func check_crossing_slash() -> void:
	var stage := duel("crossing_slash.cfg")
	var boss := stage.encounters.sukuna
	for rate: int in [30, 60, 120]:
		for sidestep in [false, true]:
			boss.reset()
			boss.cooldown = 0.0
			stage.hero.position = boss.position - Vector2(410, 0)
			var tick := 1.0 / rate
			check(boss.pursue(tick) == 0 and boss.charging > 0.0, "Sukuna không báo đòn chém tầm xa")
			var end := boss.mark
			if sidestep:
				stage.hero.position.y += (boss.CUT_HALF_WIDTH + 8.0) * stage.PROJECT.y
				boss.lock_target(null)
			var hits := 0
			while boss.charging > 0.0:
				if boss.pursue(tick) > 0: hits += 1
			check(boss.mark == end, "Vệt báo đòn đổi hướng sau khi người chơi né")
			check(hits == (0 if sidestep else 1), "Sai số lần trúng vệt chém ở %d Hz" % rate)
			check(boss.recovery > 0.0 and boss.pursue(tick) == 0, "Vệt chém gây trúng thêm trong hậu đòn")
	boss.reset()
	boss.cooldown = 0.0
	stage.hero.position = boss.position - Vector2(410, 0)
	boss.pursue(TICK)
	stage.jump_to(27)
	check(not boss.visible and boss.charging == 0.0 and boss.recovery == 0.0, "Rời khu vẫn giữ vệt chém")
	stage.free()

func check_crossing_run() -> void:
	var stage := duel("crossing_run.cfg")
	var boss := stage.encounters.sukuna
	var center := Vector2(stage.zone.map_size.x, stage.zone.walk_y.x + stage.zone.walk_y.y) * 0.5
	check(boss.home == center, "Sukuna chưa xuất hiện ở giữa giao lộ")
	var rig := boss.layers
	var parts := ["head", "hood", "run_torso", "run_arm", "run_far_arm",
		"run_leg", "run_far_leg", "run_foot", "run_far_foot"]
	check(rig.runner.atlas.validation_error(parts).is_empty(), "Thiếu lớp chạy của Sukuna")
	for side in [-1, 1]:
		rig.reset(center, -side)
		var previous := -1
		var anchor := 0.0
		var contacts := 0
		for frame in 120:
			var at := center + Vector2(7 * side * (frame + 1), 0)
			rig.gait.advance(TICK, at, stage.PROJECT, side, rig.size, rig.profile)
			rig.sample(side, -1.0, false, 0.0)
			var foot := rig.gait.planted
			if foot >= 0 and rig.pose.gait == 1.0:
				var x := at.x + (rig.transform * rig.active.feet[foot]).x
				if previous == foot:
					if not check(absf(x - anchor) < 1.0, "Chân trụ Sukuna bị trượt"): break
				else:
					contacts += 1
					anchor = x
				previous = foot
			else:
				previous = -1
		check(contacts >= 4, "Sukuna chưa đổi chân trụ khi chạy")
	stage.hero.position = center - Vector2(1300, 0)
	for rate: int in [30, 60, 120]:
		boss.reset()
		check(rig.idle.visible and not rig.runner.visible, "Dáng chạy chồng lên dáng nghỉ")
		var bounds := Rect2(center, Vector2.ZERO)
		var distance := 0.0
		var airborne := 0
		var running := 0
		for frame in 8 * rate:
			var before := boss.position
			boss.pursue(1.0 / rate)
			boss.animate(1.0 / rate)
			var travel := ((boss.position - before) / stage.PROJECT).length()
			distance += travel
			if boss.layers.gait.planted == -1: airborne += 1
			if rig.pose.lean > 0.2 and rig.active == rig.runner and rig.runner.visible:
				running += 1
				if not check(not rig.idle.visible and not rig.stand.visible, "Lẫn lớp đứng khi chạy"): break
			if not check(travel <= 451.0 / rate, "Sukuna nhảy vị trí khi chạy"): break
			bounds = bounds.expand(boss.position)
		check(bounds.size.x > 700 and bounds.size.y > 150 and distance > 3000, "Sukuna chưa chạy vòng ở %d Hz" % rate)
		check(bounds.size.x < 1000 and bounds.size.y < 350, "Sukuna chạy ra khỏi vùng giữa")
		check(airborne > rate / 2 and airborne < 6 * rate and running > 5 * rate,
			"Sukuna thiếu pha bật chân hoặc ngả thân ở %d Hz" % rate)
		stage.hero.position = boss.position + Vector2(110, 0)
		var stop := boss.position
		boss.pursue(TICK)
		check(boss.windup > 0 and boss.position == stop, "Sukuna không dừng chạy để đánh")
		rig.sample(1.0, 1.0, false, 0.0)
		check(not rig.runner.visible and rig.active == rig.stand, "Sukuna còn dùng lớp chạy khi đấm")
		stage.hero.position = center - Vector2(1300, 0)
		for frame in 2 * rate: boss.pursue(1.0 / rate)
		check(boss.moving and boss.position.distance_to(stop) > 100.0, "Sukuna chưa chạy tiếp khi hết giao tranh")
	stage.free()

func check_melee() -> void:
	var rules := HuntSave.Progress.BUILDS
	var dodge: float = rules.base["dodge"]
	rules.base["dodge"] = 0.0
	for place: String in ["farm", "s07", "s08", "s11", "s18"]:
		var stage := duel("melee.cfg") if place == "farm" else meet(place)
		var boss := boss_of(stage)
		if check(boss != null, place + ": thiếu boss cận chiến"):
			check_signature(stage, boss)
			for side: int in [-1, 1]:
				for rate: int in [30, 60, 120]:
					check_pair(stage, boss, side, rate)
					check_blink(stage, boss, side, rate)
				boss.reset()
				boss.cooldown = 0.0
				stage.hero.position = boss.position + Vector2(side * 125, 0)
				boss.pursue(TICK)
				check(boss.windup > 0.0, place + ": không chuẩn bị đấm")
				stage.hero.position.y += 112.0 * stage.PROJECT.y
				var damage := 0
				for frame in 16: damage += boss.pursue(TICK)
				check(damage == 0, place + ": né ngang vẫn trúng đấm")
				stage.hero.position = boss.position - Vector2(side * 125, 0)
				for frame in 38: damage += boss.pursue(TICK)
				check(damage == 0, place + ": đòn đá tự xoay theo mục tiêu ra sau lưng")
			boss.reset()
			boss.cooldown = 0.0
			stage.hero.position = boss.position - Vector2(230, 0)
			var first_hit := 0
			for frame in 34:
				first_hit = boss.pursue(TICK)
				boss.animate(TICK)
				if first_hit > 0: break
			check(first_hit > 0 and boss.position.x < boss.home.x - 60.0 and boss.recovery == 0.0,
				place + ": không áp sát để đấm ở cự ly trung bình")
			if place == "farm":
				check_blink_cancel(stage, boss)
				boss.reset()
				boss.cooldown = 0.0
				stage.hero.position = boss.position - Vector2(125, 0)
				var hits := 0
				for frame in 60:
					var before := stage.life
					stage.update_targets(TICK)
					if stage.life < before: hits += 1
				check(hits == 2, "Sukuna: người chơi phải nhận đủ cả đấm và đá khi đứng yên")
			if place in ["farm", "s18"]: check_summon_combo(stage, boss)
		stage.free()
	rules.base["dodge"] = dodge

func check_signature(stage: CampusGame, boss: Enemy) -> void:
	var id := boss.layers.who
	for side in [-1, 1]:
		boss.reset()
		boss.cooldown = 0.0
		var origin := boss.position
		var target := origin + Vector2(side * 265, 0)
		stage.hero.position = target
		boss.pursue(TICK)
		if not check(boss.charging > 0, "%s thiếu kỹ năng riêng" % id): return
		var aim := boss.mark
		var damage := 0
		for i in 60:
			damage += boss.pursue(TICK)
			boss.animate(TICK)
			if boss.recovery > 0.0: break
		check(boss.mark == aim and damage > 0 and boss.recovery > 0, "%s đánh sai điểm báo" % id)
		var art := boss.layers.combat
		check(art.visible and art.frame == (art.Pose.DRIVE if id == &"todo" else art.Pose.SKILL),
			"%s chưa hiện tranh kỹ năng" % id)
		check(boss.cast_damage_at(origin - Vector2(side * 130, 0)) == 0, "%s đánh trúng phía sau" % id)
		var across := Vector2(0, 156) * stage.PROJECT
		match id:
			&"todo":
				check((boss.position.x - target.x) * side > 0 and boss.facing == side, "Todo chưa đổi bên")
				check(boss.cast_damage_at(origin.lerp(target, 0.5)) == 0, "Todo trúng cả đường đi")
			&"toji":
				check(boss.position != origin and boss.cast_damage_at(origin.lerp(target, 0.5)) > 0
					and boss.cast_damage_at(target + across) == 0, "Sai đường đột kích Toji")
			&"hanami":
				check(boss.cast_damage_at(target + across) > 0 and boss.cast_damage_at(target - across) > 0
					and boss.cast_damage_at(target + across * 2) == 0, "Sai cụm rễ Hanami")
			&"mahito":
				check(boss.cast_damage_at(target + across) > 0 and boss.cast_damage_at(origin + across) == 0,
					"Sai góc quét của Mahito")

func check_blink(stage: CampusGame, boss: Enemy, side: int, rate: int) -> void:
	var note := "%s dịch chuyển hướng %d ở %d Hz: " % [boss.layers.who, side, rate]
	var tick := 1.0 / rate
	for evade in [false, true]:
		boss.reset()
		boss.cooldown = 0.0
		var origin := boss.position
		var target := origin + Vector2(side * 330, 64) * stage.PROJECT
		stage.hero.position = target
		if not check(boss.pursue(tick) == 0 and boss.is_blinking, note + "thiếu báo đòn"): return
		var landing := boss.blink_landing
		check(landing == boss.field.constrain(landing) and origin.distance_to(landing) > 150.0,
			note + "điểm đến ngoài sân hoặc quá gần chỗ cũ")
		if evade: stage.hero.position.y += 120.0 * stage.PROJECT.y
		var hits := 0
		var arrival := -1
		for frame in rate:
			var damage := boss.pursue(tick)
			boss.animate(tick)
			if arrival < 0 and boss.position != origin:
				arrival = frame + 1
				check(boss.position.is_equal_approx(landing) and damage == 0, note + "sai điểm đến hoặc trúng sớm")
			if damage <= 0: continue
			hits += 1
			check(frame + 1 == rate / 2 and damage == roundi(7 * boss.power), note + "sai nhịp hoặc lực đấm")
			check(boss.layers.combat.visible and boss.layers.combat.frame == boss.layers.combat.Pose.DRIVE,
				note + "thiếu tranh đấm lao")
			check(arrival > 0 and frame + 1 > arrival and is_equal_approx(boss.attack_phase(), 1.0)
				and not boss.is_kicking, note + "sát thương lệch nhịp đấm")
			var fist := boss.position + boss.layers.contact(false)
			check(absf(fist.x - target.x) < 55.0 and fist.y < target.y - 40.0, note + "tay đấm hụt")
		check(absf(arrival * tick - boss.BLINK_WARNING) <= tick * 1.01, note + "sai thời gian báo trước")
		check(hits == (0 if evade else 1), note + "số lần trúng %d" % hits)
		check(not boss.is_blinking and not boss.is_kicking and boss.blink_cd > 0.0, note + "không kết thúc sau một đấm")
		check(boss.cooldown > 0.0, note + "thiếu khoảng nghỉ")
		stage.hero.position = boss.position + Vector2(side * 125, 0)
		for frame in rate / 2:
			if not check(boss.pursue(tick) == 0 and boss.windup == 0.0, note + "đánh tiếp khi đang nghỉ"): break
		stage.hero.position = boss.position + Vector2(-side * 330, 0)
		boss.cooldown = 0.0
		boss.pursue(tick)
		check(not boss.is_blinking, note + "dịch chuyển liên tiếp khi còn hồi chiêu")

func check_blink_cancel(stage: CampusGame, boss: Enemy) -> void:
	for rate: int in [30, 60, 120]:
		boss.reset()
		stage.hero.position = boss.position - Vector2(490, 0)
		for frame in rate:
			boss.pursue(1.0 / rate)
			if boss.is_blinking: break
		check(boss.is_blinking, "Sukuna không dịch chuyển khi tiếp cận ở %d Hz" % rate)
	boss.reset()
	boss.cooldown = 0.0
	stage.hero.position = boss.position + Vector2(330, 0)
	boss.pursue(TICK)
	boss.reset()
	check(not boss.is_blinking and boss.blink_cd == 0.0 and boss.position == boss.home,
		"Đặt lại trận vẫn giữ dịch chuyển")
	boss.cooldown = 0.0
	boss.pursue(TICK)
	check(boss.is_blinking, "Không thể dịch chuyển sau khi đặt lại trận")
	stage.hero.position = boss.blink_landing
	check(boss.pursue(boss.BLINK_WARNING + 0.01) == 0 and boss.position == boss.home
		and not boss.is_blinking and boss.cooldown > 0.0, "Boss đáp chồng lên người chơi")
	boss.reset()
	boss.cooldown = 0.0
	stage.hero.position = boss.position + Vector2(330, 0)
	boss.pursue(TICK)
	boss.hide()
	check(not boss.is_blinking and boss.windup == 0.0, "Rời khu vẫn giữ đấm dịch chuyển")
	boss.show()

func check_summon_combo(stage: CampusGame, boss: Enemy) -> void:
	boss.reset()
	boss.cooldown = 0.0
	var spirit := Enemy.Summon.new(1.0, 90.0)
	stage.add_child(spirit)
	# The hound follows Mahito at this offset, even when the boss steps forward.
	var offset := Vector2(159, 16) if boss.layers.who == &"mahito" else Vector2(110, 0)
	stage.hero.position = boss.position - Vector2(125, 0)
	spirit.summon(1, boss.position - offset)
	boss.lock_target(spirit)
	var damage := 0
	for frame in 60:
		if spirit.hp > 0: spirit.position = boss.position - offset
		if frame == 16: boss.lock_target(null)
		damage += boss.pursue(TICK)
	check(spirit.hp == 0 and damage == 0, "Mất thức thần giữa chuỗi, cú đá chuyển nhầm sang người chơi")

func check_pair(stage: CampusGame, boss: Enemy, side: int, rate: int) -> void:
	boss.reset()
	boss.cooldown = 0.0
	stage.hero.position = boss.position + Vector2(side * 125, 0)
	var note := "%s hướng %d ở %d Hz: " % [boss.layers.who, side, rate]
	var tick := 1.0 / rate
	var hits: Array[float] = []
	boss.layers.reset(boss.position, -side)
	var feet := boss.layers.active.feet.duplicate()
	var slip := 0.0
	for frame in rate:
		var damage := boss.pursue(tick)
		boss.animate(tick)
		var support := 0 if boss.is_kicking else 1
		var planted := boss.layers.transform * boss.layers.active.feet[support]
		slip = maxf(slip, planted.distance_to(feet[support] * boss.layers.scale))
		if damage <= 0: continue
		check(boss.charging == 0.0 and boss.recovery == 0.0 and is_equal_approx(boss.attack_phase(), 1.0),
			note + "sát thương không khớp lúc chạm")
		check(boss.is_kicking == (hits.size() == 1), note + "sai thứ tự đấm và đá")
		var art := boss.layers.combat
		check(art.visible and art.frame == (art.Pose.KICK if boss.is_kicking else art.Pose.PUNCH),
			note + "sai tranh tiếp xúc")
		var contact: Vector2 = boss.layers.contact(boss.is_kicking)
		check(absf(boss.position.x + contact.x - stage.hero.position.x) < 55.0 and contact.y < -40.0,
			note + "điểm chạm nằm ngoài thân người %s" % contact)
		hits.append(frame * tick)
	check(slip < 0.05, note + "chân trụ trượt %.3f" % slip)
	if check(hits.size() == 2, note + "số lần trúng %d" % hits.size()):
		check(hits[0] <= 0.29 and hits[1] - hits[0] > 0.55, note + "nhịp đòn sai %s" % [hits])

func check_cleanup() -> void:
	for phase: Phase in [Phase.WINDUP, Phase.ACTIVE, Phase.RECOVERY]:
		var stage := duel("dead_%d.cfg" % phase)
		var boss := stage.encounters.sukuna
		boss.take_hit(boss.max_hp / 2)
		check(wait_for(stage, phase), "Không tới pha %d" % phase)
		boss.take_hit(boss.max_hp)
		check(boss.hp == 0 and not boss.boss_domain.running and boss.boss_domain.pulse_age == INF, "Boss chết còn lãnh địa ở pha %d" % phase)
		stage.life = stage.max_life
		advance(stage, 3.0)
		check(stage.life == stage.max_life, "Mất máu sau khi boss chết")
		# The next respawn is a new fight.
		stage.progress.sukuna.returns_at = 1
		stage.encounters.tick_respawn(TICK, false)
		check(boss.hp == boss.max_hp and not boss.boss_domain.spent, "Hồi sinh không đặt lại lãnh địa")
		stage.free()
		stage = duel("away_%d.cfg" % phase)
		boss = stage.encounters.sukuna
		boss.take_hit(boss.max_hp / 2)
		check(wait_for(stage, phase), "Không tới pha %d trước khi rời khu" % phase)
		stage.jump_to(27)
		check(not boss.visible and not boss.boss_domain.running, "Rời khu còn lãnh địa ở pha %d" % phase)
		stage.free()
	# A revival on the spot ends the domain instead of resuming it without a warning.
	var stage := duel("revive.cfg")
	var boss := stage.encounters.sukuna
	stage.progress.inventory[stage.Economy.REVIVE] = 1
	stage.checkpoint()
	boss.take_hit(boss.max_hp / 2)
	check(wait_for(stage, Phase.ACTIVE), "Không mở lãnh địa trước khi gục")
	for i in 300:
		if stage.revival.waiting: break
		stage.life = 1
		stage.hero.position = boss.boss_domain.center - Vector2(160, 0)
		stage.advance(TICK)
	check(stage.revival.waiting, "Nhát chém không hạ được người chơi")
	stage.revival.choose(stage, true)
	advance(stage, 0.1)
	check(not stage.revival.waiting and not boss.boss_domain.running, "Hồi sinh tại chỗ vẫn còn lãnh địa cũ")
	check(not wait_for(stage, Phase.WINDUP, 8.0), "Mở lại lãnh địa sau khi hồi sinh trong cùng trận")
	stage.free()

func check_reload() -> void:
	for health in [20000000, 10000000]:
		var stage := duel("reload_%d.cfg" % health)
		var boss := stage.encounters.sukuna
		boss.take_hit(boss.max_hp - health)
		if health == 10000000: check(wait_for(stage, Phase.ACTIVE), "Không mở trước khi lưu")
		stage.checkpoint()
		stage.free()
		stage = duel("reload_%d.cfg" % health)
		boss = stage.encounters.sukuna
		check(boss.hp == health and not boss.boss_domain.running and stage.progress.sukuna.returns_at == 0, "Tải lại sai máu hoặc còn lãnh địa ở %d" % health)
		check(wait_for(stage, Phase.WINDUP, 6.0) == (health == 10000000), "Sai lãnh địa sau khi tải lại ở %d máu" % health)
		stage.free()

# Exactly the five named bosses, wherever they appear.
func check_owners() -> void:
	var stage := arena("owners.cfg")
	var found := {}
	for zone in stage.zones.size():
		if stage.zones[zone].encounter: _collect(stage.encounters._groups[zone], stage.zones[zone].encounter, "farm", found)
	for chapter in stage.progress.story.chapters:
		if chapter.fight: _collect(stage.encounters._event_group(chapter.fight), chapter.fight, chapter.id, found)
	for band in stage.dungeons.list.size():
		var fight: Resource = stage.dungeons.list[band].fight
		_collect(stage.encounters._event_group(fight), fight, "dungeon%d" % band, found)
	var expected := {"farm": [&"sukuna"], "s07": [&"todo"], "s08": [&"hanami"], "s11": [&"toji"], "s18": [&"mahito"],
		"dungeon0": [&"mahito"], "dungeon1": [&"hanami"], "dungeon3": [&"toji"]}
	var dungeons := stage.dungeons
	for i in dungeons.BRACKETS.size(): expected["dungeon%d" % (dungeons.BANDS.size() + i)] = [&"todo", &"hanami", &"toji"]
	check(found == expected, "Sai boss có pha đặc biệt: %s" % [found])
	stage.free()

func _collect(group: Array, fight: Resource, place: String, found: Dictionary) -> void:
	for i in group.size():
		if not (group[i] is Enemy) or not group[i].boss_domain: continue
		check(group[i].boss, "Quái thường có pha đặc biệt ở " + place)
		if not found.has(place): found[place] = []
		found[place].append(fight.spawns[i].skin)

const PLACES := ["s07", "s08", "s11", "s18", "dungeon0", "dungeon1", "dungeon3"]

# Walks the real chapter or dungeon up to the wave of its boss. Everyone else is gone by then.
func meet(place: String, class_id := &"brawler") -> CampusGame:
	var stage := create_stage("%s_%s.cfg" % [place, class_id], class_id)
	var story := stage.progress.story
	finish_tokyo(stage)
	stage.progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	if place.begins_with("dungeon"):
		var band := int(place.trim_prefix("dungeon"))
		story.chapter = story.chapters.size() - 1
		story.step = stage.Story.Step.COMPLETE
		set_level(stage, 23 + band * 10)
		stage.transfer(stage.dungeons.list[band].haven)
		stage.hero.position = stage.constrain(stage.npcs[stage.Npc.COORDINATOR].feet + Vector2(-120, 60))
		check(stage.dungeons.enter(stage, band), place + ": không vào được")
	else:
		story.chapter = story.index_of(place)
		story.step = stage.Story.Step.SEARCH
		set_level(stage, story.current.min_level)
		stage.transfer(story.current.fight_area())
	for book in stage.progress.lessons.book: stage.progress.lessons.levels[book] = 5
	for i in 1200:
		close_scenes(stage)
		if boss_of(stage): break
		for actor in stage.targets:
			for blow in 60:
				if actor.hp > 0: actor.take_hit(actor.max_hp)
		stage.life = stage.max_life
		stage.advance(TICK)
	var boss := boss_of(stage)
	if not check(boss != null, place + ": không gặp được boss"): return stage
	close_scenes(stage)
	for actor in stage.targets:
		if actor != boss: actor.hp = 0
	# The first wave of a dungeon would come back and hit the player. Only the boss is measured here.
	stage.dungeons._return_in = INF
	return stage

func boss_of(stage: CampusGame) -> Enemy:
	for actor in stage.targets:
		if actor is Enemy and actor.boss_domain and actor.hp > 0: return actor
	return null

# A new fight at half health, with the player close by.
func rearm(stage: CampusGame, boss: Enemy) -> bool:
	boss.reset()
	boss.take_hit(ceili((boss.max_hp - boss.max_hp / 2) / (1.0 - boss.armor)))
	stage.life = stage.max_life
	stage.hurt = 0.0
	stage.safe_time = 0.0
	stage.hero.position = boss.position - Vector2(160, 0)
	return reach(stage, boss, Phase.WINDUP)

func reach(stage: CampusGame, boss: Enemy, phase: Phase, seconds := 8.0) -> bool:
	for i in roundi(seconds / TICK):
		if boss.boss_domain.phase == phase: return true
		stage.life = stage.max_life
		stage.advance(TICK)
	return boss.boss_domain.phase == phase

func check_bosses() -> void:
	var rules := HuntSave.Progress.BUILDS
	var dodge: float = rules.base["dodge"]
	rules.base["dodge"] = 0.0
	for place: String in PLACES: check_boss(place)
	rules.base["dodge"] = dodge

func check_boss(place: String) -> void:
	var stage := meet(place)
	var boss := boss_of(stage)
	if not boss: return
	var domain := boss.boss_domain
	var beats: int = domain.rules.beats.size()
	var note := "%s (%s): " % [boss.boss_name, place]
	check(not reach(stage, boss, Phase.WINDUP, 4.0), note + "mở khi còn đầy máu")
	var worst := 0.0
	for is_near in [true, false]:
		if not check(rearm(stage, boss), note + "không mở ở 50% máu"): break
		var start := boss.position
		var spot := stage.constrain(domain.center - Vector2(40, 0)) if is_near else stage.constrain(Vector2.ZERO)
		if not is_near: check(spot.distance_to(domain.center) > 500, note + "chưa thử tại góc xa")
		check(stage.constrain(spot) == spot, note + "không có chỗ đứng để thử")
		var hits := 0
		var lost := 0
		while domain.phase in [Phase.WINDUP, Phase.ACTIVE]:
			var warned := domain.phase == Phase.WINDUP
			stage.hero.position = spot
			stage.life = stage.max_life
			stage.advance(TICK)
			if stage.life == stage.max_life: continue
			hits += 1
			lost += stage.max_life - stage.life
			check(not warned or domain.phase == Phase.ACTIVE, note + "trúng đòn khi đang báo trước")
			check(boss.hit_curse_weight == domain.rules.curse, note + "sai loại sát thương")
		check(hits == beats, note + "%s trúng %d/%d nhịp" % ["gần boss" if is_near else "góc xa", hits, beats])
		worst = maxf(worst, 100.0 * lost / stage.max_life)
		check(domain.phase == Phase.RECOVERY and boss.windup == 0.0, note + "không nghỉ sau nhịp cuối")
		if domain.rules.get("blink", false):
			check((boss.position.x - domain.center.x) * (start.x - domain.center.x) < 0.0, note + "không đổi bên")
			check(stage.constrain(boss.position) == boss.position, note + "nhảy ra ngoài sân")
			check((boss.facing == 1) == (domain.center.x < boss.position.x), note + "quay lưng về phía người chơi")
		else: check(boss.position == start, note + "di chuyển khi mở pha")
		check(reach(stage, boss, Phase.IDLE) and not reach(stage, boss, Phase.WINDUP, 6.0), note + "mở hai lần trong một trận")
	check(worst < 60.0, note + "đứng yên mất %.0f%% máu" % worst)
	# Movement during the warning cannot escape a map-wide attack.
	check(rearm(stage, boss), note + "không mở khi chạy thử")
	advance(stage, 0.4)
	var origin := stage.hero.position
	stage.destination = stage.constrain(Vector2.ZERO)
	while is_inf(domain.pulse_age) and domain.running: stage.advance(TICK)
	check(stage.hero.position.distance_to(origin) > 100 and stage.life < stage.max_life, note + "đang chạy không trúng nhịp đầu")
	stage.destination = Vector2.INF
	for phase: Phase in [Phase.WINDUP, Phase.ACTIVE, Phase.RECOVERY]:
		check(rearm(stage, boss) and reach(stage, boss, phase), note + "không tới pha %d" % phase)
		boss.hp = 0
		stage.encounters.dismiss()
		boss.animate(TICK)
		check(not domain.running, note + "bị cho rút nhưng còn vùng nguy hiểm")
	if place == "s07": check_practice(stage, boss)
	check(rearm(stage, boss) and reach(stage, boss, Phase.ACTIVE), note + "không mở trước khi rời khu")
	if stage.dungeons.active: stage.dungeons.leave(stage)
	else: stage.jump_to(stage.KAWASAKI)
	check(not boss.visible and not domain.running, note + "rời khu còn vùng nguy hiểm")
	stage.free()
	stage = meet(place)
	boss = boss_of(stage)
	check(rearm(stage, boss) and reach(stage, boss, Phase.ACTIVE), note + "không mở trước khi hạ boss")
	boss.take_hit(ceili(boss.hp / (1.0 - boss.armor)))
	check(boss.hp == 0 and not boss.boss_domain.running, note + "chết còn vùng nguy hiểm")
	advance(stage, 0.5)
	check(stage.dungeons.won if place.begins_with("dungeon") else stage.progress.story.step == stage.Story.Step.REPORT or stage.encounters.wave_left(stage.director.wave) > 0 or stage.director.leaving, note + "hạ boss không khép lại trận")
	print("%s đứng yên mất %.0f%% máu (%d nhịp)" % [note, worst, beats])
	stage.free()

# Losing the practice starts it over with a full phase and costs no charm.
func check_practice(stage: CampusGame, boss: Enemy) -> void:
	check(rearm(stage, boss) and reach(stage, boss, Phase.ACTIVE), "S07: không mở khi đấu tập")
	var charms: int = stage.progress.inventory.get(stage.Economy.REVIVE, 0)
	for i in 120:
		if not boss.boss_domain.running: break
		stage.hero.position = boss.boss_domain.center
		stage.life = 1
		stage.advance(TICK)
	check(boss.hp == boss.max_hp and stage.life == stage.max_life and not stage.revival.waiting, "S07: thua không đấu lại tại chỗ")
	# The opening lines of the duel come up again and hold the fight until they are closed.
	check(stage.director.scene != stage.director.Scene.NONE, "S07: đấu lại không mở lời thoại")
	close_scenes(stage)
	check(not boss.boss_domain.running and not boss.boss_domain.spent and stage.progress.inventory.get(stage.Economy.REVIVE, 0) == charms, "S07: đấu lại không đặt lại pha")

# The boss from 55% to 10% health against Auto, with and without the phase, each in a fresh fight.
# Life is refilled to add up what Auto loses.
func check_auto_bosses() -> void:
	var picked := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--class="): picked = argument.get_slice("=", 1)
	for class_id: StringName in [&"brawler", &"summoner", &"caster"]:
		if picked not in ["", String(class_id)]: continue
		for place: String in PLACES:
			var row := []
			for opens in [false, true]:
				var stage := meet(place, class_id)
				Loadout.dress(stage)
				var boss := boss_of(stage)
				boss.reset()
				boss.boss_domain.spent = true
				boss.take_hit(roundi(boss.max_hp * 0.45 / (1.0 - boss.armor)))
				boss.boss_domain.spent = not opens
				stage.combat.rng.seed = 7
				stage.energy = stage.progress.max_energy
				stage.safe_time = 0.0
				stage.hero.position = boss.position - Vector2(200, 0)
				stage.auto_combat.select_target(stage.targets.find(boss), stage.targets, true)
				stage.toggle_auto()
				var seconds := 0.0
				var lost := 0
				while boss.hp * 10 > boss.max_hp and seconds < 120.0:
					stage.life = stage.max_life
					stage.advance(TICK)
					seconds += TICK
					lost += maxi(0, stage.max_life - stage.life)
				check(seconds < 120.0, "%s ở %s: Auto không hạ được boss" % [class_id, place])
				check(boss.boss_domain.spent, "%s ở %s: không mở pha" % [class_id, place])
				row.append("%.0fs mất %d%%" % [seconds, roundi(100.0 * lost / stage.max_life)])
				stage.free()
			print("Auto %s %s: không pha %s · có pha %s" % [class_id, place, row[0], row[1]])

# Level 80 with ordinary skills, Sukuna locked by hand like a player does.
func check_auto_fight(class_id: StringName) -> void:
	var results := []
	for opens in [false, true]:
		var stage := arena("auto_%s_%s.cfg" % [class_id, opens], class_id)
		stage.combat.rng.seed = 7
		for book in stage.progress.lessons.book: stage.progress.lessons.levels[book] = 5
		Loadout.dress(stage)
		var boss := stage.encounters.sukuna
		stage.hero.position = boss.position - Vector2(200, 0)
		boss.take_hit(boss.max_hp * 45 / 100)
		boss.boss_domain.spent = not opens
		stage.auto_combat.select_target(stage.targets.find(boss), stage.targets, true)
		stage.toggle_auto()
		var seconds := 0.0
		var lost := 0
		var cut := 0
		while boss.hp > 0 and seconds < 40.0:
			var before := stage.life
			var active := boss.boss_domain.phase == Phase.ACTIVE
			stage.advance(TICK)
			seconds += TICK
			var loss := maxi(0, before - stage.life)
			lost += loss
			if active: cut += loss
			stage.life = stage.max_life
			if not check(not stage.revival.waiting, "%s gục dù được hồi đầy" % class_id): break
			check(stage.auto_target == stage.targets.find(boss) or boss.hp == 0, "%s: Auto bỏ khóa Sukuna" % class_id)
		results.append([snappedf(seconds, 0.1), boss.hp, roundi(100.0 * lost / stage.max_life), roundi(100.0 * cut / stage.max_life)])
		check(boss.boss_domain.spent, "%s: lãnh địa không mở khi Auto" % class_id)
		stage.free()
	print("Auto %s [giây, HP còn, %%máu mất, %%mất lúc chém]: tắt %s · bật %s" % [class_id, results[0], results[1]])
