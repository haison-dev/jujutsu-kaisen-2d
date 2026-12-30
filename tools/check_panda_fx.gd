extends "res://tools/check_classes.gd"

const Effects := preload("res://characters/panda/fx.gd")
const LOOKS := ["punch", "power", "punch", "rush", "slam", "punch", "power"]

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	for face in [-1, 1]:
		await _check_light(face)
		if OS.get_cmdline_user_args().has("--only=light"): continue
		await _check_guard(face)
		await _check_horn(face)
		await _check_quake(face)
		await _check_cores(face)
		var stage := arena(Classes.PANDA, [Vector2.ZERO, Vector2(45, 40), Vector2(710, 0)])
		var fx := _effects(stage)
		if not check(fx != null, "Thiếu hiệu ứng Hộ vệ"):
			stage.free()
			finish()
			return
		stage.hero.position = stage.targets[0].position - Vector2(410 * face, 0)
		stage.progress.skill_branches.assign({"drumming_beat":"b", "ground_slam":"a"})
		for id in [3, 0, 1, 2, 4, 5, 6]:
			stage.energy = stage.progress.max_energy
			stage.hero.cooldowns.fill(0.0)
			var cast_time := stage.clock
			stage.cast(maxi(0, id - 2))
			var seen := false
			var echo := false
			for frame in 135:
				hold(stage)
				stage.advance(TICK)
				fx.motion.update_pose()
				fx._process(TICK)
				for hit in fx.hits:
					if hit.id == Effects.ECHO and hit.start > cast_time: echo = true
					if hit.id != id or seen: continue
					seen = true
					var body := fx.motion.fighter
					check(body.look == LOOKS[id], "Dáng lúc chạm %d, nhận %s" % [id, body.look])
					check(not stage.hero.rig.visible and fx.motion.visible, "Chỉ hiện thân Panda")
					check(signf(stage.hero.scale.x) == face, "Hướng ra đòn")
					check(fx.motion.fist(1).is_finite(), "Khớp tay")
					if id == Effects.SLAM:
						near(hit.radius, stage.arts.SLAM_RADIUS * 1.3, "Vòng Chấn động theo bán kính thực")
						check(fx.armor > 0 and hit.points.size() == 2, "Đập đất tạo giáp và đánh hai quái")
					elif id == Effects.CORE:
						check(fx.emblem.visible and hit.points.is_empty(), "Lõi không tạo đòn trúng giả")
					elif id == Effects.RUSH:
						check(hit.from.distance_to(hit.at) > 200, "Vệt vai giữ vị trí xuất phát")
				if frame % 4 == 0: await process_frame
				if not stage.acting and stage.strike.pending < 0: break
			check(seen, "Không thấy điểm chạm %d" % id)
			check(echo == (id == Effects.PALM), "Dư chấn theo đòn phụ thật %d" % id)
		stage.progress.skill_branches.assign({"drumming_beat":"a"})
		perform(stage, 3)
		check(fx.pending == null and not fx.hits.any(func(h): return h.id == Effects.ECHO), "Xuyên giáp không kèm dư chấn")
		stage.combat.shield = 0
		stage.hero.buff = 0
		fx._process(TICK)
		check(not fx.emblem.visible and fx.armor == 0, "Hết khiên và cường hóa")
		run_for(stage, 0.9)
		fx._process(TICK)
		check(fx.hits.is_empty(), "Không sót hiệu ứng")
		stage.hero.cooldowns.fill(0.0)
		stage.cast(2)
		stage.advance(TICK)
		stage.arts.clear()
		check(fx.motion.fighter.action == -1 and fx.hits.is_empty(), "Ngắt khi lấy đà")
		perform(stage, 2)
		check(not fx.hits.is_empty(), "Có vết nứt trước chuyển khu")
		stage.load_ground()
		check(fx.hits.is_empty() and fx.pending == null, "Tải lại cùng khu không giữ hiệu ứng")
		stage.free()
		print("Panda direction ", face, " completed")
	finish()

func _effects(stage: CampusGame) -> Effects:
	for node in stage.arts.get_children():
		if node is Effects: return node
	return null

func _tick_pose(stage: CampusGame, fx: Effects, dt: float) -> void:
	stage.advance(dt)
	fx.motion.update_pose()
	fx._process(dt)

func _prepare_cast(face: int, distance: float, offsets: Array) -> CampusGame:
	var stage := arena(Classes.PANDA, offsets)
	stage.movement.facing = face
	stage.hero.position = stage.targets[0].home - Vector2(distance * face, 0)
	stage.combat.tick(0.0, stage.progress)
	return stage

const LIT_SLOTS := [1, 2, 3, 5, 6, 7, 8]

func _check_light(face: int) -> void:
	var stage := _prepare_cast(face, 128, [Vector2.ZERO, Vector2(53 * face, -31)])
	var fx := _effects(stage)
	var light := fx.attack_light
	for hz: int in [30, 60, 120]:
		_check_boost(stage, fx, hz)
		for slot: int in LIT_SLOTS:
			for boost in [false, true]:
				stage.arts.clear()
				stage.hero.position = stage.targets[0].home - Vector2((350 if slot in [1, 6] else 130) * face, 0)
				hold(stage)
				stage.energy = stage.progress.max_energy
				stage.hero.cooldowns.fill(0.0)
				stage.hero.buff = stage.hero.buff_seconds if boost else 0.0
				fx.motion.fighter.run(86, Vector2.RIGHT)
				stage.cast(slot)
				await _trace_light(stage, fx, slot, hz, boost)
				stage.arts.clear()
				check(not light.visible and not light.flash.visible, "Dọn ánh sáng sau chiêu %d" % slot)
		stage.hero.cooldowns.fill(0.0)
		stage.cast(1)
		_tick_pose(stage, fx, 1.0 / hz)
		light._process(1.0 / hz)
		stage.arts.clear()
		check(not light.visible, "Ngắt khi đang lấy đà")
	stage.free()

func _check_boost(stage: CampusGame, fx: Effects, hz: int) -> void:
	var dt := 1.0 / hz
	stage.hero.buff = 0.0
	stage.hero.cooldowns.fill(0.0)
	stage.energy = stage.progress.max_energy
	stage.cast(4)
	var onset := -1
	var light := stage.hero.flames
	for frame in ceili(hz * 3.11):
		_tick_pose(stage, fx, dt)
		fx.attack_light._process(dt)
		if not light.visible: continue
		if onset < 0:
			onset = frame
			check(frame * dt <= 0.32 and (frame + 1) * dt >= 0.32, "Đúng thời điểm cường hóa")
			check(fx.emblem.visible and fx.motion.fighter.look == "power", "Lõi Gorilla xuất hiện trên vai")
		var age := (frame - onset) * dt
		var back: float = light.flow.get_shader_parameter("seconds")
		var front: float = light.wrap.get_shader_parameter("seconds")
		near(back, age * light.FLOW_RATE, "Nhịp lửa vàng", 0.001)
		near(front, back, "Hai lớp đồng bộ", 0.001)
		check(not fx.attack_light.visible, "Không lặp hào quang của đòn tấn công")
	check(onset >= 0 and not fx.emblem.visible and light.visible, "Lửa qua hai vòng sau khi biểu tượng tan")
	stage.hero.buff = dt
	_tick_pose(stage, fx, dt)
	check(not light.visible, "Hết cường hóa dọn cả hai lớp")

func _trace_light(stage: CampusGame, fx: Effects, slot: int, hz: int, boost: bool) -> void:
	var dt := 1.0 / hz
	var light := fx.attack_light
	var seen := false
	var struck := false
	var beats := 0
	for frame in ceili(hz * 1.70):
		hold(stage)
		_tick_pose(stage, fx, dt)
		light._process(dt)
		if not stage.acting: break
		if not seen and stage.arts.elapsed >= 0.18:
			seen = true
			stage.layout()
			check(light.visible and light.id == slot + 2 and light.flash.visible, "Lớp sáng đúng chiêu %d" % slot)
			check(stage.hero.flames.visible == boost, "Không thay đổi hào quang ô 4")
			check(light.flash.scale.y >= 0.98, "Ánh sáng cao như lõi ô 4")
			check(light.z_index + fx.z_index + light.front.z_index < 2, "Tia ngắn dưới cảnh báo boss")
			await process_frame
		if slot == 8 and stage.arts.beat > beats:
			check(light.core == beats and light.flash.core == beats, "Màu đi theo từng lõi Tam Lõi Hợp Kích")
			beats += 1
		if slot == 7 and stage.arts.beat > beats:
			check(light.flash.scale.x > 1.3 and light.core == 2, "Lửa vàng xòe theo từng vòng Địa Chấn")
			beats += 1
		if not struck and stage.arts.connected:
			struck = true
			var at: float = stage.arts.moves[slot + 2].impact
			check(stage.arts.elapsed >= at and stage.arts.elapsed <= at + dt + 0.0001, "Không lệch nhịp %d" % slot)
			check(fx.motion.fist(0).is_finite() and fx.motion.fist(1).is_finite(), "Hai tay liền khớp")
			if slot == 6:
				check(light.core == 2 and light.flash.position.dot(light.axis) < -100, "Lửa vàng theo sau hướng Húc Sừng")
			if slot == 5:
				check(stage.combat.lasting_left(5) > 0 and light.core == 0, "Thủ Thế bật vòm bảo vệ")
			if slot == 3:
				check(light.axis.dot(Vector2(stage.arts.facing, 0)) > 0.9 and light.flash.position.dot(light.axis) < -70, "Kích Chấn Chưởng kéo lửa ra sau tay")
			if slot == 2:
				check(light.core == 1 and light.flash.scale.x > 1.2, "Đập đất xòe lửa đỏ khi nện")
			if slot == 1:
				check(light.flash.position.dot(light.axis) < -60.0, "Điện tụ sau vai theo hướng lao")
	if slot == 8: check(beats == 3, "Đổi đủ ba lõi")
	if slot == 7: check(beats == 2, "Địa Chấn có hai nhịp sáng")
	if slot == 5:
		check(light.visible and light.heat < 0.55, "Hào quang Thủ Thế dịu sau khi kéo")
	check(seen and struck, "Có cả tụ lực và trúng đích ô %d ở %d Hz" % [slot, hz])

func _check_cores(face: int) -> void:
	var times := [0.34, 0.74, 1.18]
	var looks := ["punch", "power", "rush"]
	for hz: int in [30, 60, 120]:
		var stage := _prepare_cast(face, 130, [Vector2.ZERO, Vector2(43 * face, 22), Vector2(300 * face, 0)])
		var fx := _effects(stage)
		var body := fx.motion.fighter
		var dt := 1.0 / hz
		var beats := 0
		var foot := Vector2.INF
		stage.cast(8)
		for frame in ceili(1.64 * hz):
			hold(stage)
			_tick_pose(stage, fx, dt)
			if not stage.acting: break
			var elapsed := stage.arts.elapsed
			if beats < 3 and elapsed >= times[beats]:
				check(body.action == Effects.Arts.CORES and body.look == looks[beats], "Lõi %d ra đòn" % beats)
				var hit := fx.hits.back() as Dictionary
				check(hit.beat == beats and hit.id == Effects.Arts.CORES and hit.points.size() == 2, "Tam Lõi trúng hai quái")
				near(hit.radius, 230.0, "Tầm của mỗi lõi")
				check(hit.shielded == (beats == 2), "Khiên chỉ về ở cú cuối")
				if beats < 2:
					var hand := fx.motion.fist(1 - beats)
					check((hand.x - stage.hero.position.x) * face > 80.0, "Hai lõi đầu đánh đổi tay")
					check(fx.core_shadows[beats].visible, "Bóng lõi theo nhịp")
				else:
					check(fx.crest_transform().is_finite(), "Cặp sừng cuối lệch khớp")
				foot = body.skin().feet[1]
				beats += 1
				await process_frame
			check(stage.arts.beat == beats, "Đòn Tam Lõi không sớm hoặc trễ")
			if beats > 0 and elapsed - times[beats - 1] < 0.07:
				check(body.skin().feet[1].distance_to(foot) < 0.001, "Không trượt chân khi trúng")
		check(beats == 3 and body.look == "stand" and fx.hits.is_empty() and fx.starts.is_empty(), "Hết Tam Lõi")
		stage.hero.cooldowns.fill(0.0)
		stage.energy = stage.progress.max_energy
		stage.cast(8)
		for frame in ceili(0.36 * hz): _tick_pose(stage, fx, dt)
		check(fx.core_shadows[0].visible, "Hiện lại bóng khi dùng lần sau")
		stage.arts.clear()
		for shadow in fx.core_shadows: check(not shadow.visible, "Hủy đòn dọn bóng lõi")
		check(fx.hits.is_empty() and fx.starts.is_empty() and body.action == -1, "Hủy đòn giữa chuỗi")
		stage.free()

func _check_quake(face: int) -> void:
	for hz: int in [30, 60, 120]:
		var stage := _prepare_cast(face, 130, [Vector2.ZERO, Vector2(152 * face, 0)])
		var fx := _effects(stage)
		var body := fx.motion.fighter
		var dt := 1.0 / hz
		var planted: Array[Vector2] = []
		var beats := 0
		stage.cast(7)
		for frame in ceili(1.24 * hz):
			hold(stage)
			_tick_pose(stage, fx, dt)
			if not stage.acting: break
			var elapsed := stage.arts.elapsed
			if elapsed >= 0.22 and elapsed <= 0.30:
				check(body.look == "lift" and body.skin().feet[0].y < -180 and body.skin().feet[1].y < -180, "Địa Chấn bật cả hai chân")
			var expected := int(elapsed >= 0.42) + int(elapsed >= 0.82)
			check(stage.arts.beat == expected, "Địa Chấn giữ nhịp 0,42 và 0,82")
			if beats != expected:
				var hit := fx.hits.back() as Dictionary
				check(hit.id == Effects.Arts.QUAKE and hit.beat == beats and hit.points.size() == expected, "Dư chấn mới chạm quái ở vòng ngoài")
				near(hit.radius, 240.0 if beats == 0 else 340.0, "Bán kính nứt")
				if beats == 0: planted.assign(body.skin().feet)
				else: near(hit.inner, 240.0, "Nứt tiếp từ mép vòng trong")
				beats += 1
				await process_frame
			if beats > 0 and elapsed <= 0.92:
				check(body.look == "slam", "Không bật lại ở dư chấn")
				for side in 2:
					check(body.skin().feet[side].distance_to(planted[side]) < 0.001, "Chân không trượt khi nện đất")
					near(fx.motion.fist(side).y, stage.hero.position.y - 14.0, "Nắm tay sát đất", 3.0)
		check(beats == 2 and body.look == "stand" and fx.hits.is_empty() and fx.starts.is_empty(), "Dọn sạch hai vòng Địa Chấn")
		stage.free()

func _check_horn(face: int) -> void:
	for hz: int in [30, 60, 120]:
		var stage := _prepare_cast(face, 420, [Vector2.ZERO, Vector2(-150 * face, 0), Vector2(-150 * face, 160)])
		var fx := _effects(stage)
		var body := fx.motion.fighter
		var dt := 1.0 / hz
		var start := stage.hero.position
		stage.cast(6)
		var struck := false
		var foot := Vector2.INF
		for frame in ceili(0.86 * hz):
			if hz == 120: stage.targets[0].home.x += face * 18 * dt
			hold(stage)
			_tick_pose(stage, fx, dt)
			if not stage.acting: break
			if stage.arts.elapsed < 0.34:
				check(fx.hits.is_empty(), "Sừng không lóe trước khi húc trúng")
				continue
			if not struck:
				struck = true
				check(body.look == "rush" and body.action == Effects.Arts.HORN and body.pose.lower[1] < 0.0, "Cúi đầu thu tay khi Húc Sừng")
				check(fx.hits.size() == 1 and fx.hits[0].from == start and fx.hits[0].points.size() == 2 and fx.hits[0].radius == 0.0, "Húc trúng hai mục tiêu trên đường và không lan tròn")
				var tip := fx.crest_transform() * (Effects.HORN_ROOTS[0] + Effects.HORN_AXES[0])
				check(tip.distance_to(fx.hits[0].at + Effects.CHEST) < 12.0, "Sừng chạm thân mục tiêu")
				foot = body.skin().feet[0]
				await process_frame
			if stage.arts.elapsed <= 0.54:
				check(body.skin().feet[0].distance_to(foot) < 0.001, "Chân trước hãm đà không trượt")
		check(struck and body.look == "stand" and fx.starts.is_empty() and fx.hits.is_empty(), "Hết Húc Sừng, dọn cả vệt lao")
		stage.free()

func _check_guard(face: int) -> void:
	for hz: int in [30, 60, 120]:
		var stage := _prepare_cast(face, 280, [Vector2.ZERO, Vector2(800 * face, 0)])
		var fx := _effects(stage)
		var body := fx.motion.fighter
		var dt := 1.0 / hz
		if hz == 120: stage.hero.position.y += 520
		body.rest(stage.clock)
		var foot := body.skin().feet[1]
		stage.cast(5)
		var struck := false
		for frame in ceili(0.72 * hz):
			_tick_pose(stage, fx, dt)
			if not stage.acting: break
			check(body.action == Effects.Arts.GUARD and body.skin().feet[1].distance_to(foot) < 0.001, "Thủ Thế giữ chân trụ")
			if stage.arts.elapsed < 0.28:
				check(fx.hits.is_empty(), "Thủ Thế chưa phát vòng kéo")
			elif not struck:
				struck = true
				check(body.look == "block" and body.skin().parts.arm0.get_index() > body.skin().parts.torso.get_index(), "Khoanh tay trước ngực")
				check((fx.motion.fist(1).x - fx.motion.fist(0).x) * face > 30, "Hai tay bắt chéo")
				check(fx.hits.size() == 1 and fx.hits[0].points.size() == int(hz != 120), "Chỉ kéo các đích thật")
				near(fx.hits[0].radius, 420.0, "Vòng kéo")
				await process_frame
		check(struck and body.look == "stand" and fx.starts.has(Effects.Arts.GUARD), "Trả dáng trước khi hết giảm sát thương")
		if hz == 30:
			stage.load_ground()
		elif hz == 60:
			stage.arts.clear()
		else:
			run_for(stage, 3.7)
			fx._process(dt)
		check(fx.starts.is_empty() and fx.hits.is_empty(), "Gỡ vòng và viền vai khi kết thúc Thủ Thế")
		stage.free()
