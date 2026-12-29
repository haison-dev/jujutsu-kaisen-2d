extends "res://tools/check_classes.gd"

const Painted := preload("res://characters/yuji/painted_skills.gd")

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	for face: int in [-1, 1]:
		for hz: int in [30, 60, 120]:
			await _flurry(face, hz)
			await _smash(face, hz)
			await _black_chain(face, hz)
		await _interrupted(5, face, 0.28)
		await _interrupted(6, face, 0.16)
		await _interrupted(7, face, 0.39)
		await _interrupted(8, face, 0.31)
		print("OK: Yuji strikes and interruptions at 30/60/120 Hz facing ", face)
	finish()

func _field(face: int) -> CampusGame:
	var stage := arena(Classes.YUJI, [Vector2.ZERO, Vector2(face * 24, 26)])
	stage.hero.position = stage.targets[0].home - Vector2(123 * face, 0)
	stage.movement.facing = face
	stage.direction = Vector2(face, 0)
	stage.advance(TICK)
	stage.combat.tick(0.0, stage.progress)
	return stage

func _flurry(face: int, hz: int) -> void:
	var stage := _field(face)
	var hero := stage.hero as Painted
	var rig := hero.rig
	var feet := [rig.foot(0), rig.foot(1)]
	var times := [0.12, 0.26, 0.40, 0.54, 0.76]
	var count := 0
	stage.cast(6)
	check(hero.action == hero.FISTS and rig.action == hero.FISTS and hero.active_slot == 6, "Liên Hoàn Quyền có chuyển động riêng")
	for frame in ceili(1.05 * hz):
		hold(stage)
		stage.advance(1.0 / hz)
		if not stage.acting: break
		var now := hero.elapsed
		if count < times.size() and now >= times[count]:
			var skin: Node2D = rig._sets[rig.look]
			var fist: Vector2 = skin.to_global(skin.fist(rig.pose, count % 2))
			check(rig.look == "flurry" and signf(hero.scale.x) == face, "Đúng hướng và dáng Liên Hoàn Quyền")
			check(fist.distance_to(rig.mark(0)) < 0.001 and hero.fist_position().x > 88.0, "Đổi tay và chạm đúng tầm, nhịp %d" % count)
			check(hero.targets.size() == 1 and hero.targets[0].distance_to(stage.targets[0].position) < 3.0, "Vệt trúng theo đúng mục tiêu")
			count += 1
			await process_frame
		check(hero.beat == count and hero.blow == count - 1, "Vệt theo đúng nhịp gây sát thương")
		for side in 2: check(feet[side].distance_to(rig.foot(side)) < 0.001, "Không trượt chân ở nhịp %d" % count)
	check(count == 5 and rig.look == "stand", "Đủ năm đòn và trở về đứng")
	_clean(hero)
	stage.free()

func _smash(face: int, hz: int) -> void:
	var stage := _field(face)
	var hero := stage.hero as Painted
	var rig := hero.rig
	var feet := [rig.foot(0), rig.foot(1)]
	var wide := hz == 120
	if wide: stage.progress.skill_branches.assign({"ground_breaker": "a"})
	var contact := Vector2.INF
	stage.cast(7)
	check(hero.action == hero.QUAKE and rig.action == hero.QUAKE, "Đúng Phá Địa Quyền")
	for frame in ceili(0.90 * hz):
		hold(stage)
		stage.advance(1.0 / hz)
		if not stage.acting: break
		var now := hero.elapsed
		if now >= 0.20 and now < 0.26: check(hero.fist_position().y < -175, "Đưa tay lên cao")
		if now < 0.34:
			check(hero.blow == -1 and hero.extent == Vector2.ZERO, "Mặt đất không vỡ sớm")
		elif not contact.is_finite():
			check(rig.look == "smash" and hero.blow == 0 and hero.targets.size() == 2, "Nện đất trúng hai mục tiêu")
			contact = hero.ground_contact
			var local := hero.to_local(contact)
			check(local.x > 70 and absf(local.y) < 0.01, "Điểm chạm ngay trên sàn")
			check(hero.fist_position().distance_to(local) < 9, "Nắm đấm chạm sàn")
			check(hero.center == hero.targets[0], "Tâm vết nứt bám theo đích")
			var radius: float = hero.QUAKE_RADIUS * (1.0 + float(stage.progress.branch("ground_breaker").get("radius_bonus", 0.0)))
			check(hero.extent.is_equal_approx(stage.PROJECT * radius), "Bán kính theo đúng nhánh")
			if wide: check(radius > hero.QUAKE_RADIUS, "Nhánh mở rộng mặt đất")
			await process_frame
		else:
			check(hero.ground_contact == contact, "Vết nứt không đi theo tay khi thu đòn")
			if frame % 4 == 0: await process_frame
		for side in 2: check(feet[side].distance_to(rig.foot(side)) < 0.001, "Không trượt chân khi nện đất")
	check(contact.is_finite() and rig.look == "stand", "Phá Địa Quyền chạm và trở về đứng")
	_clean(hero)
	stage.free()

func _black_chain(face: int, hz: int) -> void:
	var stage := _field(face)
	var hero := stage.hero as Painted
	var rig := hero.rig
	var feet := [rig.foot(0), rig.foot(1)]
	var times := [0.26, 0.60, 0.94, 1.32]
	var count := 0
	hero.buff = 12.0
	stage.cast(8)
	check(hero.action == hero.FLASHES and rig.action == hero.FLASHES, "Hắc Thiểm Liên Kích không mượn đòn cũ")
	for frame in ceili(1.80 * hz):
		hold(stage)
		stage.advance(1.0 / hz)
		if not stage.acting: break
		var now := hero.elapsed
		if count < times.size() and now >= times[count]:
			var skin: Node2D = rig._sets[rig.look]
			var fist: Vector2 = skin.to_global(skin.fist(rig.pose, count % 2))
			check(rig.look == "black_chain" and signf(hero.scale.x) == face, "Đúng tay, đúng hướng Hắc Thiểm")
			check(fist.distance_to(rig.mark(0)) < 0.001 and hero.fist_position().x > 90, "Nắm đấm chạm ở nhịp %d" % count)
			check(hero.targets.size() == 1 and is_equal_approx(hero.center.x, hero.targets[0].x), "Tia chớp bám đúng đích")
			check(hero.flames.visible, "Giữ hào quang ô 4 trong chuỗi đòn")
			count += 1
			if count == 4:
				var hits := stage.splash_fx._impacts
				check(hits.size() == 1 and hits[0].origin == hero.targets[0], "Một lần lan ở nhịp cuối")
				if hits.size() == 1: check(hits[0].extent == stage.PROJECT * 170, "Đúng tầm lan cuối")
		if count < 4: check(stage.splash_fx._impacts.is_empty(), "Không lan trước nhịp cuối")
		if frame % 2 == 0: await process_frame
		check(hero.beat == count and hero.blow == count - 1, "Bốn lần trúng đồng bộ với hiệu ứng")
		for side in 2: check(feet[side].distance_to(rig.foot(side)) < 0.001, "Không trượt chân khi liên kích")
	check(count == 4 and rig.look == "stand" and stage.splash_fx._impacts.is_empty(), "Hết liên kích, trở về đứng")
	_clean(hero)
	stage.free()

func _clean(hero: Painted) -> void:
	check(hero.active_slot == 0 and hero.blow == -1 and hero.targets.is_empty() and not hero.foreground.visible, "Không giữ hiệu ứng cũ")
	check(hero.ground_contact == Vector2.ZERO and hero.center == Vector2.ZERO and hero.extent == Vector2.ZERO, "Không giữ vết nứt")

func _interrupted(slot: int, face: int, cutoff: float) -> void:
	for stop in ["cancel", "zone", "fall", "miss"]:
		var stage := _field(face)
		var hero := stage.hero as Painted
		hero.buff = 4.0
		stage.cast(slot)
		if stop == "miss":
			for target in stage.targets: target.hp = 0
		elif stop == "cancel":
			stage.targets[0].home.x += face * 25.0
		for frame in ceili(cutoff / TICK):
			hold(stage)
			stage.advance(TICK)
		await process_frame
		check(hero.blow == 0 and hero.active_slot == slot, "Có nhịp đầu trước khi ngắt")
		if stop == "miss": check(hero.targets.is_empty(), "Đánh hụt không lóe trúng")
		else: check(not hero.targets.is_empty(), "Có điểm chạm trước khi ngắt")
		match stop:
			"cancel":
				check(hero.targets[0].distance_to(stage.targets[0].home) < 4.0, "Đích di chuyển khi lấy đà")
				hero.action = -1
			"zone": stage.transfer(0)
			"fall": stage.revival.begin(stage)
			"miss": stage.combat.cancel_skills()
		_clean(hero)
		if stop == "cancel":
			stage.hero.cooldowns.fill(0.0)
			stage.energy = stage.progress.max_energy
			stage.cast(slot)
			check(hero.active_slot == slot and hero.targets.is_empty() and hero.blow == -1, "Dùng lại chiêu sạch")
		stage.free()
