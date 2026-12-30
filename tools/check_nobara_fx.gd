extends "res://tools/check_eight_skills.gd"

const Effects := preload("res://characters/nobara/nails.gd")

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	for face in [-1, 1]:
		for hz in [30, 60, 120]:
			await _shock(face, hz)
			await _flash(face, hz)
			await _forest(face, hz)
			await _linked(face, hz)
		_consume_forest(face)
		await _first_three(face)
		for slot in [5, 6, 7, 8]: _interrupt(face, slot)
	if failures == 0: print("OK: hammer contacts, planted foot, aura, cleanup at 30/60/120 Hz in both directions")
	finish()

func _effects(stage: CampusGame) -> Effects:
	for node in stage.arts.get_children():
		if node is Effects: return node
	return null

func _prepare(face: int, distance: float, offsets: Array) -> CampusGame:
	var stage := arena(Classes.NOBARA, offsets)
	stage.movement.facing = face
	stage.hero.position = stage.targets[0].position - Vector2(distance * face, 0)
	stage.hero.buff = 12.0
	_step(stage, _effects(stage), TICK)
	return stage

func _step(stage: CampusGame, fx: Effects, dt: float) -> void:
	for target: Target in stage.targets: target.position = target.home
	stage.advance(dt)
	fx.motion._update()
	fx._process(dt)

func _shock(face: int, hz: int) -> void:
	var stage := _prepare(face, 130, [Vector2.ZERO, Vector2(0, 80), Vector2(510, 0)])
	var fx := _effects(stage)
	var skills := fx.techniques
	var report := watch(stage)
	var start := stage.hero.position
	stage.cast(5)
	check(skills.casts.has(5) and fx.motion.fighter.action == 7, "Búa Chấn phải dùng dáng nện")
	var planted := INF
	var seen := false
	var dt := 1.0 / hz
	for frame in ceili(0.8 * hz):
		_step(stage, fx, dt)
		if frame % 3 == 0: await process_frame
		if not skills.casts.has(5): continue
		var cast := skills.casts[5]
		check(stage.hero.buff > 0.0 and skills.visible and skills.rear.z_index < -fx.z_index, "Phân lớp cùng hào quang")
		var t := stage.arts.elapsed
		var fighter := fx.motion.fighter
		if t >= 0.2 and t <= 0.40:
			var foot := fighter.skin().feet[1].x * fighter.UNIT
			if is_inf(planted): planted = foot
			near(foot, planted, "Chân trụ xê dịch", 0.01)
		if cast.beat < 0 or seen: continue
		seen = true
		near(t, 0.30, "Nhịp nện", dt + 0.0001)
		check(fighter.look == "slam" and stage.hero.position == start, "Búa chạm mà chân đổi chỗ")
		near(cast.tip.distance_to(start + Vector2(95 * face, 0)), 0.0, "Đầu búa phải sát mặt đất")
		check(cast.at == start and cast.radius == 210, "Tâm và bán kính Búa Chấn")
		check(cast.points.size() == 2 and cast.points == report.strikes[0].points, "Chỉ lóe trên mục tiêu trúng")
		stage.arts.points.clear()
		check(cast.points.size() == 2, "Hiệu ứng phải giữ vị trí lúc chạm")
	check(seen and skills.casts.is_empty() and not skills.visible, "Nện xong còn hình cũ")
	check(fx.motion.fighter.look == "stand", "Không về dáng đứng")
	stage.free()

func _flash(face: int, hz: int) -> void:
	var stage := _prepare(face, 420, [Vector2.ZERO, Vector2(0, 50)])
	var fx := _effects(stage)
	var skills := fx.techniques
	var start := stage.hero.position
	var target: Target = stage.targets[0]
	target.pin(2)
	stage.cast(6)
	check(skills.casts.has(6) and fx.motion.fighter.action == 8, "Thiếu đòn nhảy búa")
	var dt := 1.0 / hz
	var seen := false
	for frame in ceili(1.04 * hz):
		if frame == floori(hz * 0.25): target.home += Vector2(30 * face, 33)
		_step(stage, fx, dt)
		if frame % 4 == 0: await process_frame
		if not skills.casts.has(6): continue
		var cast := skills.casts[6]
		var t := stage.arts.elapsed
		if t < 0.12: check(stage.hero.position == start, "Lao trước bước đà")
		if cast.beat < 0:
			if t > 0.18 and t < 0.45:
				check(fx.motion.fighter.skin().feet[1].y < -25, "Chân trụ còn chạm đất trong lúc lao")
			continue
		if seen: continue
		seen = true
		near(t, 0.46, "Thời điểm Hắc Thiểm", dt + 0.0001)
		check(cast.points == [cast.at] and cast.radius == 0, "Hắc Thiểm chỉ trúng một người")
		check(fx.motion.fighter.look == "volley" and cast.face == face, "Dáng nhảy nện")
		near(cast.tip.distance_to(cast.at + skills.CHEST), 0.0, "Búa trượt khỏi thân")
		near(stage.hero.position.distance_to(cast.at), 130.0, "Khoảng cách hạ búa")
	check(seen and target.nails == 2 and stage.targets[1].hp == HUGE, "Búa làm mất đinh hoặc lan")
	check(skills.casts.is_empty() and fx.motion.fighter.look == "stand", "Hắc Thiểm chưa thu đòn")
	near(stage.hero.position.distance_to(start), 0.0, "Nhảy về chỗ cũ")
	stage.free()

func _forest(face: int, hz: int) -> void:
	var stage := _prepare(face, 350, [Vector2.ZERO, Vector2(0, 100), Vector2(420, 0)])
	var fx := _effects(stage)
	var skills := fx.techniques
	var report := watch(stage)
	var start := stage.clock
	var center: Vector2 = stage.targets[0].position + Vector2(20, 10)
	stage.cast(7)
	check(skills.casts.has(7) and fx.motion.fighter.action == 9, "Thiếu dáng cắm rừng đinh")
	var swing := skills.casts[7].swing
	check(swing[0].x < -20.0 and swing[0].y < -170.0, "Phải kéo búa lên sau đầu")
	check(swing[12].y < -120 and swing[14].x > 100, "Cung nện phải đi qua đỉnh rồi mới hạ tay")
	var contact := stage.hero.position + Vector2(95 * face, 0)
	check(skills.rear.STAKES.size() >= 12, "Thiếu lớp đinh quanh điểm đặt rừng")
	for stake: Vector3 in skills.rear.STAKES:
		check(Vector2(stake.x, stake.y).length() <= 1, "Chân đinh ngoài tầm tác dụng")
	var dt := 1.0 / hz
	var pulses := 0
	var planted := INF
	for frame in ceili(5.5 * hz):
		if frame == floori(hz * 0.22): stage.targets[0].home = center
		if frame == hz:
			stage.targets[0].home = center + Vector2(320, 0)
			stage.hero.position.y += 100
		_step(stage, fx, dt)
		if frame % 11 == 0: await process_frame
		if not skills.casts.has(7): continue
		var cast := skills.casts[7]
		if stage.arts.elapsed >= 0.26 and stage.arts.elapsed <= 0.46:
			var foot := fx.motion.fighter.skin().feet[1].x * fx.motion.fighter.UNIT
			if is_inf(planted): planted = foot
			near(foot, planted, "Chân trụ lúc cắm", 0.01)
		if cast.beat < pulses: continue
		if pulses == 0:
			check(fx.motion.fighter.look == "slam", "Tay phải nện, không vung ngang")
			near(cast.tip.distance_to(contact), 0, "Búa nện trượt nền")
		check(cast.at == center and cast.radius == 230.0, "Rừng phải đứng yên khi địch di chuyển")
		check(cast.points == report.strikes[pulses].points and cast.points.size() == (2 if pulses == 0 else 1), "Sóng lam sai đích")
		near(cast.contact - start, 0.36 + pulses, "Nhịp sóng lam", 2.0 * dt + 0.001)
		pulses += 1
	check(pulses == 5 and not skills.visible, "Rừng đinh phải thu sau năm nhịp")
	stage.free()

func _consume_forest(face: int) -> void:
	for mode in ["hairpin", "reload", "clear"]:
		var stage := _prepare(face, 360, [Vector2.ZERO, Vector2(0, 185)])
		var fx := _effects(stage)
		stage.cast(7)
		for i in 60: _step(stage, fx, TICK)
		check(stage.arts.has_forest() and fx.techniques.visible, "Rừng mất ngay khi thu búa")
		match mode:
			"hairpin":
				stage.energy = stage.progress.max_energy
				stage.cast(2)
				for i in 24: _step(stage, fx, TICK)
				var stacks: Array = fx.spells.echoes.back().pins.values()
				stacks.sort()
				check(stacks == [2, 3], "Trâm phải tính cả đinh vừa rút từ vùng")
			"reload": stage.load_ground()
			"clear": stage.arts.clear()
		check(not fx.techniques.visible and not stage.arts.has_forest(), "Rừng chưa thu sau " + mode)
		stage.free()

func _first_three(face: int) -> void:
	var stage := _prepare(face, 300, [Vector2.ZERO, Vector2(0, 120), Vector2(40, -135)])
	var fx := _effects(stage)
	for slot in [1, 2, 3]:
		stage.energy = stage.progress.max_energy
		stage.cast(slot)
		# Resonance pauses the combat clock for a tenth of a second on contact.
		for i in 84:
			_step(stage, fx, TICK)
			if i % 5 == 0: await process_frame
			if i == 10:
				check(fx.spells.rear.visible and fx.spells.rear.z_index < -fx.z_index, "Vệt sáng phải ở sau người")
			if i == 28:
				check(stage.hero.buff > 0 and not fx.spells.echoes.is_empty(), "Mất hiệu ứng khi bật hào quang")
		check(fx.spells.echoes.is_empty() and not fx.spells.rear.visible, "Chưa thu lớp sáng sau đòn")
	stage.free()

func _linked(face: int, hz: int) -> void:
	var stage := _prepare(face, 350, [Vector2.ZERO, Vector2(310 * face, 0), Vector2(0, 120), Vector2(415 * face, 0)])
	var start := stage.hero.position
	var fx := _effects(stage)
	var skills := fx.techniques
	var report := watch(stage)
	var linked: Target = stage.targets[1]
	linked.pin(2)
	stage.targets[3].pin()
	stage.cast(8)
	check(skills.casts.has(8) and fx.motion.fighter.action == 10, "Thiếu dáng Liên Kết")
	var dt := 1.0 / hz
	var planted := INF
	var seen := false
	for frame in ceili(1.18 * hz):
		if frame == floori(hz * 0.34): linked.home += Vector2(0, 74)
		_step(stage, fx, dt)
		if frame % 4 == 0: await process_frame
		if not skills.casts.has(8): continue
		var cast := skills.casts[8]
		var t := stage.arts.elapsed
		if t >= 0.38 and t <= 0.62:
			var foot := fx.motion.fighter.skin().feet[1].x * fx.motion.fighter.UNIT
			if is_inf(planted): planted = foot
			near(foot, planted, "Chân trụ khi đóng đinh", 0.01)
		if cast.beat < 0 or seen: continue
		seen = true
		near(t, 0.50, "Chạm búp bê", dt + 0.0001)
		var nail := start + fx.motion.doll_nail(0.5) * Vector2(face, 1)
		near(cast.tip.distance_to(nail), 0.0, "Đầu búa không trúng đinh", 0.15)
		check(fx.motion.fighter.look == "doll" and stage.hero.position == start, "Sai dáng búp bê rơm")
		check(cast.radius == 0 and cast.points.size() == 2 and cast.points.has(linked.position), "Nối sai đích có đinh")
		check(cast.points == report.strikes[0].points, "Sợi sáng khác điểm trúng")
	check(seen and linked.nails == 2 and report.blows == [1, 1, 0, 0], "Sai đinh hoặc phạm vi cộng hưởng")
	check(skills.casts.is_empty() and fx.motion.fighter.look == "stand", "Còn vệt Liên Kết khi thu búa")
	stage.free()

func _interrupt(face: int, slot: int) -> void:
	var stage := _prepare(face, 130, [Vector2.ZERO])
	var fx := _effects(stage)
	for mode in ["clear", "reload", "down", "miss"]:
		stage.hero.cooldowns.fill(0.0)
		stage.energy = stage.progress.max_energy
		stage.auto_combat.select_target(0, stage.targets, true)
		stage.hero.position = stage.targets[0].position - Vector2(130 * face, 0)
		stage.cast(slot)
		_step(stage, fx, TICK)
		check(fx.techniques.casts.has(slot), mode + " không mở lượt")
		match mode:
			"clear": stage.arts.clear()
			"reload": stage.load_ground()
			"down":
				stage.revival.waiting = true
				fx._process(TICK)
				stage.revival.waiting = false
				stage.arts.clear()
			"miss":
				for target: Target in stage.targets:
					target.home = stage.hero.position + Vector2(700, 0)
					if slot != 5: target.hp = 0
				for i in 34: _step(stage, fx, TICK)
				check(fx.techniques.casts[slot].points.is_empty(), "Nện hụt tạo điểm trúng giả")
				stage.arts.clear()
		check(fx.techniques.casts.is_empty(), "Không dọn hiệu ứng " + mode)
	stage.free()
