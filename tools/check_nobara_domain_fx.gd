extends "res://tools/check_nobara_fx.gd"

const Body := preload("res://characters/figure/body.gd")

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	_boss_layers()
	for face in [-1, 1]:
		for hz in [30, 60, 120]: await _play_domain(face, hz)
		_interrupt_domain(face)
	await _seal_frames()
	await _stage_overlap()
	if failures == 0: print("OK: Nobara domain art, six beats and cleanup, 30/60/120 Hz both directions")
	finish()

func _play_domain(face: int, hz: int) -> void:
	var stage := _prepare(face, 145, [Vector2.ZERO, Vector2(0, 240), Vector2(0, 480)])
	var at := stage.hero.position
	var fx := _effects(stage)
	var domain := fx.domain
	var motion := fx.motion
	var rules := stage.skills.class_domain
	stage.progress.domain.unlocked = true
	check(stage.skills.use(8).is_empty(), "Không kết ấn được")
	check(domain.sealing and motion.fighter.action == motion.Course.DOMAIN, "Thiếu dáng kết ấn")
	check(domain.ICON.get_size() == Vector2(256, 256), "Sai biểu tượng Vạn Đinh")
	check(domain.z_index + fx.z_index < 0 and domain.z_index + domain.front.z_index + fx.z_index > 0, "Lớp nền và đinh")
	var dt := 1.0 / hz
	var first := Vector2.INF
	var blows := 0
	var power := 0.0
	var total_usec := 0
	var frames := 0
	for frame in ceili(13.4 * hz):
		stage.clock += dt
		stage.move_player(dt)
		if not domain.visible: break
		if frame == 2 * hz: stage.hero.position += Vector2(90, 70)
		motion._update()
		var start := Time.get_ticks_usec()
		domain.tick()
		total_usec += Time.get_ticks_usec() - start
		frames += 1
		check(domain.at == at and domain.extent == stage.PROJECT * rules.RADIUS, "Mất tâm đã chốt")
		if domain.sealing:
			if rules.seal >= 0.17 and rules.seal <= 0.80:
				var fighter := motion.fighter
				var skin := fighter.skin()
				check(fighter.look == "seal" and not domain.surface.visible, "Sai dáng giữ ấn")
				var gap := skin.fist(fighter.pose, 0).distance_to(skin.fist(fighter.pose, 1)) * fighter.UNIT
				check(gap < 9.0, "Hai tay chưa khép")
				if not first.is_finite(): first = skin.feet[1]
				near(first.distance_to(skin.feet[1]), 0.0, "Trượt chân khi giữ ấn", 0.02)
			if frame % 11 == 0: await process_frame
			continue
		check(domain.dolls.size() == domain.DOLLS and domain.surface.visible, "Chưa treo hình nhân")
		if frame % 29 == 0: await process_frame
		if domain.beat != blows: continue
		near((frame + 1) * dt, rules.SEAL + rules.BEATS[blows], "Nhịp Vạn Đinh", dt + 0.0001)
		check(domain.points.size() == 2 and not domain.points.has(stage.targets[2].position), "Tia chạm ngoài trận")
		check(domain.strength > power if blows <= 2 else domain.strength == power, "Ba đinh phải cho tia mạnh nhất")
		check(stage.targets[0].nails == mini(3, blows + 1) and stage.targets[2].nails == 0, "Đinh thật trên mục tiêu")
		power = domain.strength
		blows += 1
		await process_frame
	check(blows == 6 and not domain.visible and domain.points.is_empty() and domain.dolls.is_empty(), "Thiếu nhịp hoặc chưa dọn")
	print("Nobara domain seal and doll update CPU ", face, " @", hz, " Hz, mean ", snappedf(float(total_usec) / maxi(1, frames), 0.1), " us")
	stage.free()

func _boss_layers() -> void:
	var stage := _prepare(1, 190, [Vector2.ZERO])
	stage.map_index = stage.SHRINE
	stage.load_ground()
	var ground := stage.get_node("Ground") as CanvasItem
	var fx := _effects(stage)
	var danger: CanvasItem
	for target: Target in stage.targets:
		if target.boss:
			danger = target.get("ground_fx")
			break
	check(danger != null, "Không tìm thấy báo đòn của boss ở đền")
	if danger:
		check(not danger.z_as_relative and danger.z_index == ground.z_index, "Sai tầng báo đòn")
		for layer: CanvasItem in [fx.domain, fx.domain.surface, fx.spells.rear, fx.techniques.rear]:
			var depth := 0
			var part := layer
			while part != stage:
				depth += part.z_index
				if not part.z_as_relative: break
				part = part.get_parent() as CanvasItem
			check(depth == ground.z_index and layer.is_greater_than(ground), "Nền khu che hiệu ứng")
			check(danger.is_greater_than(layer), "Hiệu ứng che báo đòn")
		check(fx.domain.surface.show_behind_parent, "Sàn che hình nhân")
	stage.free()

func _interrupt_domain(face: int) -> void:
	var stage := _prepare(face, 610, [Vector2.ZERO])
	var fx := _effects(stage)
	var rules := stage.skills.class_domain
	stage.progress.domain.unlocked = true
	for elapsed: float in [0.36, 2.3, 4.4]:
		stage.energy = stage.progress.max_energy
		rules.cooldown = 0.0
		check(stage.skills.use(8).is_empty(), "Mở lại sau khi ngắt")
		stage.move_player(elapsed)
		check(fx.domain.visible and fx.domain.points.is_empty(), "Không có đích vẫn đánh trúng")
		if elapsed > 4:
			stage.revival.waiting = true
			fx.domain.tick()
			check(not fx.domain.visible, "Không dọn lúc gục")
			stage.revival.waiting = false
		stage.skills.end_domain()
		check(not fx.domain.visible and fx.motion.fighter.action < 0, "Ngắt chưa thu ấn")
		check(fx.domain.dolls.is_empty() and fx.domain.points.is_empty(), "Còn vệt cũ sau khi kết thúc")
	stage.free()

# No manual motion or VFX updates here. Even while move_player returns early, the visible rig must follow the seal.
func _seal_frames() -> void:
	var stage := _prepare(1, 190, [Vector2.ZERO])
	var fx := _effects(stage)
	var rules := stage.skills.class_domain
	var fighter := fx.motion.fighter
	stage.progress.domain.unlocked = true
	check(stage.skills.use(8).is_empty(), "Không mở được Lãnh địa qua ô 8")
	for i in range(1, 121):
		stage.advance(0.01)
		if i not in [18, 60, 98, 120]: continue
		await process_frame
		await process_frame
		print("Nobara seal ", i, " cs, look=", fighter.look, " pose=", fighter.pose.hips, " progress=", rules.seal)
		if i == 120:
			check(not rules.is_sealing and fighter.look == "stand" and fx.domain.surface.visible, "Không thả ấn lúc 1,20 s")
			continue
		near(rules.seal, i / 120.0, "Sai thời gian kết ấn", 0.0001)
		check(fighter.look == "seal" and stage.acting, "Dáng bị đè khi kết ấn")
		var pose: Body = fx.motion.course.sample(fighter._keys, rules.seal * rules.SEAL)[0]
		near(fighter.pose.hips.distance_to(pose.hips), 0.0, "Dáng không bám đồng hồ ấn", 0.001)
	stage.free()

func _stage_overlap() -> void:
	var stage := _prepare(1, 190, [Vector2.ZERO, Vector2(-40, 153)])
	var fx := _effects(stage)
	stage.progress.domain.unlocked = true
	for target: Target in stage.targets: target.pin()
	stage.cast(7)
	for i in 60: _step(stage, fx, TICK)
	check(stage.skills.use(8).is_empty() and fx.domain.sealing, "Ô 8 phải mở Lãnh địa khi sẵn sàng")
	for i in 74: _step(stage, fx, TICK)
	check(not fx.domain.sealing and fx.domain.surface.visible, "Chưa mở sau 1,2 giây")
	check(stage.skills.use(8).is_empty() and fx.techniques.casts.has(8), "Ô 8 phải trả lại Liên Kết")
	for i in 61:
		_step(stage, fx, TICK)
		if i % 5 == 0: await process_frame
	check(stage.hero.buff > 0.0 and fx.domain.beat == 0 and fx.domain.points.size() == 2, "Thiếu nhịp đầu hoặc hào quang")
	check(fx.techniques.casts.has(7) and fx.techniques.casts.has(8), "Mất Rừng Đinh hoặc Liên Kết")
	stage.load_ground()
	check(not fx.domain.visible and fx.techniques.casts.is_empty(), "Tải lại khu chưa dọn")
	stage.free()
