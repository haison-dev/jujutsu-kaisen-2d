extends "res://tools/check_panda_fx.gd"

# Exercise the early return in CampusGame.move_player while the seal locks movement.
func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	_check_layer_order()
	_check_seal()
	for face in [-1, 1]:
		for hz in [30, 60, 120]:
			await _play(face, hz)
	print("OK: Tam Hồn Đồng Tâm, seal, trio, six signals and early exits")
	finish()

func _check_layer_order() -> void:
	var stage := arena(Classes.PANDA, [Vector2.ZERO], true)
	var fx := _effects(stage)
	var ground := stage.get_node("Ground") as CanvasItem
	var danger := stage.targets[0].get("ground_fx") as CanvasItem
	var base := stage.arts.z_index + fx.z_index
	check(not danger.z_as_relative and danger.z_index == ground.z_index, "Cảnh báo cùng lớp nền")
	for layer: CanvasItem in [fx.domain, fx.attack_light, fx.floor_fx]:
		check(base + layer.z_index == ground.z_index, "Lớp hiệu ứng trên mặt sân")
		check(layer.is_greater_than(ground) and danger.is_greater_than(layer), "Nền → hiệu ứng → báo đòn")
	for item: CanvasItem in [fx.domain.floor_panel, fx.domain.trio, fx.domain.shine.front, fx.attack_light.flash.front]:
		check(item.z_index == 0 and danger.is_greater_than(item), "Giữ vệt sáng sau cảnh báo")
	check(base + fx.domain.z_index + fx.domain.sparks.z_index == 1, "Mảnh lõi ở trước nhân vật")
	check(base + fx.attack_light.z_index + fx.attack_light.front.z_index == 1, "Vệt ngắn trước nhân vật")
	stage.free()

func _check_seal() -> void:
	var stage := _prepare_cast(1, 140, [Vector2.ZERO])
	var fx := _effects(stage)
	var rules := stage.skills.class_domain
	stage.progress.domain.unlocked = true
	stage.move_player(0.0)
	check(stage.skills.use(8).is_empty(), "Bắt đầu kết ấn từ ô Lãnh địa")
	var previous := 0.0
	var start := stage.hero.position
	for time: float in [0.18, 0.60, 0.98, 1.20]:
		var dt := time - previous
		stage.clock += dt
		stage.move_player(dt)
		fx.motion._process(dt)
		fx.domain._process(dt)
		check(stage.hero.position == start, "Giữ chân khi kết ấn")
		if time < rules.SEAL:
			near(fx.motion.seal_time, time, "Dáng theo đúng đồng hồ trận", 0.0001)
			near(fx.domain.seal, rules.seal, "Hiệu ứng theo tiến độ trận", 0.0001)
			check(fx.motion.fighter.look == "block", "Chắp tay trước ngực")
		else:
			check(not rules.is_sealing and rules.left > 0.0 and fx.motion.seal_time < 0.0, "Thả tay khi mở")
		print("Panda player ", time, " s, seal ", rules.seal, ", pose ", fx.motion.seal_time, ", ", fx.motion.fighter.look)
		previous = time
	stage.free()

func _play(face: int, hz: int) -> void:
	var stage := _prepare_cast(face, 140, [Vector2.ZERO, Vector2(55, 0), Vector2(750, 0)])
	var fx := _effects(stage)
	var domain := fx.domain
	var rules := stage.skills.class_domain
	var at := stage.hero.position
	stage.progress.domain.unlocked = true
	stage.hero.buff = 0.0 if hz == 60 else 10.0
	stage.hero.scale.x = face
	stage.move_player(0.0)
	check(stage.skills.use(8).is_empty(), "Bấm ô 8 để kết ấn")
	check(domain.sealing and fx.motion.fighter.action == fx.Motion.Moves.DOMAIN, "Dáng riêng Tam Hồn Đồng Tâm")
	check(domain.ICON.get_size() == Vector2(256, 256), "Biểu tượng Lãnh địa")
	var beats := 0
	var used := 0
	var ticks := 0
	var dt := 1.0 / hz
	var first := Vector2.INF
	for n in ceili(13.4 * hz):
		hold(stage)
		stage.move_player(dt)
		fx.motion._process(dt)
		if not domain.visible: break
		var start := Time.get_ticks_usec()
		domain._process(dt)
		used += Time.get_ticks_usec() - start
		ticks += 1
		if domain.sealing:
			if rules.seal > 0.17 and rules.seal < 0.80:
				var body := fx.motion.fighter
				check(body.look == "block" and not domain.trio.visible, "Hai bàn tay khép trước ngực")
				if not first.is_finite(): first = body.skin().feet[0]
				near(body.skin().feet[0].distance_to(first), 0.0, "Chân trụ không trượt", 0.02)
			if n == roundi(hz * 0.36): await process_frame
			continue
		check(domain.trio.forms.size() == 3 and domain.position == at, "Giữ ba bóng quanh tâm")
		check(domain.extent == stage.PROJECT * rules.RADIUS, "Bán trục đúng tầm trận")
		if domain.beat != beats: continue
		check(domain.trio.current == beats % 3 and domain.trio.fire.visible, "Đúng lõi ở nhịp %d" % beats)
		check(domain.points.size() == 2, "Không lóe trúng ngoài tầm")
		near((n + 1) * dt, rules.SEAL + rules.BEATS[beats], "Thời gian nhịp %d" % beats, dt + 0.0001)
		beats += 1
		await process_frame
	check(beats == 6 and not domain.visible and domain.points.is_empty(), "Đánh đủ sáu nhịp rồi dọn")
	print("Panda domain ", face, " @", hz, " Hz, pose and light mean CPU ", snappedf(float(used) / maxi(ticks, 1), 0.1), " us")
	for seconds in [0.35, 2.24]:
		rules.cooldown = 0.0
		stage.energy = stage.progress.max_energy
		check(stage.skills.use(8).is_empty(), "Mở lại trước khi hủy")
		stage.move_player(seconds)
		check(domain.visible, "Còn hiệu ứng trước khi hủy")
		stage.skills.end_domain()
		check(not domain.visible and domain.points.is_empty() and fx.motion.seal_time < 0, "Hủy dọn cả hai lớp")
	stage.free()
