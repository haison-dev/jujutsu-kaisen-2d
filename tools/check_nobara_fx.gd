extends "res://tools/check_eight_skills.gd"

const Effects := preload("res://characters/nobara/nails.gd")

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	for face in [-1, 1]:
		for hz in [30, 60, 120]:
			await _shock(face, hz)
		_interrupt(face)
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

func _interrupt(face: int) -> void:
	var stage := _prepare(face, 130, [Vector2.ZERO])
	var fx := _effects(stage)
	for mode in ["clear", "reload", "down", "miss"]:
		stage.hero.cooldowns.fill(0.0)
		stage.energy = stage.progress.max_energy
		stage.cast(5)
		_step(stage, fx, TICK)
		check(fx.techniques.casts.has(5), mode + " không mở lượt")
		match mode:
			"clear": stage.arts.clear()
			"reload": stage.load_ground()
			"down":
				stage.revival.waiting = true
				fx._process(TICK)
				stage.revival.waiting = false
				stage.arts.clear()
			"miss":
				for target: Target in stage.targets: target.home = stage.hero.position + Vector2(700, 0)
				for i in 21: _step(stage, fx, TICK)
				check(fx.techniques.casts[5].points.is_empty(), "Nện hụt tạo điểm trúng giả")
				stage.arts.clear()
		check(fx.techniques.casts.is_empty(), "Không dọn hiệu ứng " + mode)
	stage.free()
