extends "res://tools/check_classes.gd"

const Painted := preload("res://characters/yuji/painted_skills.gd")
const Pieces := preload("res://characters/figure/pieces.gd")
const BREAKER := 7
const BASE_DAMAGE := {6: 13, 7: 36, 8: 42}
const ELEMENT := {6: 0.30, 7: 0.50, 8: 0.65}

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	var only := 0
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--slot="): only = argument.trim_prefix("--slot=").to_int()
	check(only in [0, 5, 6, 7, 8], "Chọn ô 5–8")
	for face: int in [-1, 1]:
		for hz: int in [30, 60, 120]:
			if only in [0, 7]: await _smash(face, hz)
			if only in [0, 6]: await _flurry(face, hz)
			if only in [0, 8]: await _black_chain(face, hz)
		for slot in range(5, 9):
			if only == 0 or only == slot: await _interrupted(slot, face, [0.28, 0.16, 0.39, 0.31][slot - 5])
		if failures == 0: print("OK: Yuji contacts and interruptions, slot ", only if only else "5–8", " at 30/60/120 Hz facing ", face)
	finish()

func _field(face: int, edge := 0.0) -> CampusGame:
	var offsets := [Vector2.ZERO, Vector2(face * 24, 26)]
	if edge > 0:
		offsets.append(Vector2(0, edge - 4) * CampusGame.PROJECT)
		offsets.append(Vector2(0, -edge - 4) * CampusGame.PROJECT)
	var stage := arena(Classes.YUJI, offsets)
	# Match the skill rules test, so a critical cannot change the measured hit.
	stage.progress.gear.affixes["wraps"] = {"crit": -1.0}
	stage.progress.gear.equipped["hands"] = "wraps"
	stage.sync_equipment_stats()
	stage.hero.position = stage.targets[0].home - Vector2(123 * face, 0)
	stage.movement.facing = face
	stage.direction = Vector2(face, 0)
	stage.advance(TICK)
	stage.combat.tick(0.0, stage.progress)
	return stage

func _damage(stage: CampusGame, slot: int, beat: int, share := 1.0) -> int:
	var skill: String = stage.combat.profile.skill_slots[slot]
	var base: int = BASE_DAMAGE[slot] + stage.progress.lessons.power(skill)
	var scale := stage.combat.boost(stage.progress) * (1.0 + 0.02 * beat) * share
	return stage.combat.outgoing(base, ELEMENT[slot], scale, stage.targets[0], stage.progress)

# Check the geometry passed to the limb shader, including the instant the painting changes.
func _pose(hero: Painted, before: PackedVector2Array, hz: int) -> PackedVector2Array:
	var rig := hero.rig
	var skin: Pieces = rig._sets[rig.look]
	var atlas := rig.Stand.parts if rig.look == "stand" else rig.parts
	var shown := 0
	for child in rig._canvas.get_children():
		if child.visible: shown += 1
	var label := "Ô %d, %.3f giây, %s" % [hero.active_slot, hero.elapsed, rig.look]
	check(shown == 1 and skin.visible and skin.atlas == atlas, label + " hiển thị sai bộ tranh")
	for piece: MeshInstance2D in skin.get_children():
		check(piece.visible and piece.texture == atlas.texture, label + " lẫn hoặc thiếu mảnh tranh")
	var body := rig.pose
	var joints := PackedVector2Array([rig.neck(), skin.to_global(body.hips)])
	for side in 2:
		var arm: ShaderMaterial = skin.parts["arm" + str(side)].material
		var leg: ShaderMaterial = skin.parts["leg" + str(side)].material
		var shoe: ShaderMaterial = skin.parts["shoe" + str(side)].material
		var knee: Vector2 = leg.get_shader_parameter("at")
		var turn: Vector2 = leg.get_shader_parameter("turn")
		var stretch: Vector2 = leg.get_shader_parameter("stretch")
		var shin: Vector2 = skin.set_data.ankle[side] - skin.set_data.knee[side]
		var ankle: Vector2 = knee + shin.rotated(turn.x + turn.y) * stretch.y * skin.set_data.scale
		check(ankle.distance_to(shoe.get_shader_parameter("at")) < 0.01, label + " giày rời ống chân")
		var elbow := skin.elbow(body, side)
		check(elbow.distance_to(arm.get_shader_parameter("at")) < 0.01, label + " cánh tay rời khuỷu")
		joints.append(skin.to_global(elbow))
		joints.append(skin.to_global(skin.fist(body, side)))
		joints.append(rig.foot(side))
	for i in before.size():
		var step := before[i].distance_to(joints[i])
		var limit := 28.0 if i < 2 else 54.0
		check(step < limit * 120.0 / hz, label + " khớp %d nhảy %.1f px" % [i, step])
	return joints

func _strike(hero: Painted, face: int, side: int) -> void:
	var rig := hero.rig
	var skin: Pieces = rig._sets[rig.look]
	var hand := skin.to_global(skin.fist(rig.pose, side))
	check(signf(hero.scale.x) == face and rig.look == ("jab" if side == 0 else "cross"), "Sai hướng hoặc tay khi trúng")
	check(hand.distance_to(rig.mark(0)) < 0.01 and hero.fist_position().x > 81.0, "Vệt phải theo tay vươn tới đích")
	for foot in 2:
		var sole := hero.to_local(rig.foot(foot)).y
		check(absf(sole) < 6.0, "Mũi chân %d rời sàn %.1f px khi trúng" % [foot, sole])
	check(hero.flames.visible and hero.buff > 0.0, "Mất hào quang ô 4")

func _flurry(face: int, hz: int) -> void:
	var stage := _field(face)
	var hero := stage.hero as Painted
	var rig := hero.rig
	var joints := PackedVector2Array()
	var times := [0.12, 0.26, 0.40, 0.54, 0.76]
	var count := 0
	var ticks := 0
	var total := 0
	hero.buff = 12.0
	stage.cast(6)
	check(hero.action == hero.FISTS and rig.action == hero.FISTS and hero.active_slot == 6, "Sai chuỗi Liên Hoàn Quyền")
	for frame in ceili(1.07 * hz):
		hold(stage)
		stage.advance(1.0 / hz)
		ticks += 1
		joints = _pose(hero, joints, hz)
		if not stage.acting: break
		var now := hero.elapsed
		if count < times.size() and now >= times[count]:
			var label := "Liên Hoàn Quyền, nhịp %d" % [count + 1]
			check(now <= times[count] + 1.0 / hz + 0.0001, label + " chậm nhịp")
			_strike(hero, face, count % 2)
			check(hero.targets.size() == 1 and hero.targets[0].distance_to(stage.targets[0].position) < 3.0, label + " sai mục tiêu")
			var contact: Vector2 = stage.targets[0].position + Vector2(0, rig.mark(0).y - hero.position.y)
			check(hero.center.is_equal_approx(contact), label + " điểm lóe không theo chiều cao nắm đấm")
			total += _damage(stage, 6, count)
			count += 1
			await process_frame
			await process_frame
			check(hero.foreground.visible, label + " thiếu hiệu ứng tiếp xúc")
		check(hero.beat == count and hero.blow == count - 1, "Đòn và hiệu ứng lệch nhịp")
		check(HUGE - stage.targets[0].hp == total, "Sát thương không trùng với nhịp đánh ô 6")
		check(stage.splash_fx._impacts.is_empty() and stage.targets[1].hp == HUGE, "Đánh lan sai nhịp")
	near(float(ticks) / hz, 1.0, "Thời lượng ô 6", 1.0 / hz + 0.0001)
	check(count == times.size() and rig.look == "stand", "Đủ năm đòn và trở về đứng")
	_clean(hero)
	stage.free()

func _smash(face: int, hz: int) -> void:
	var wide := hz == 120
	var radius := 325.0 if wide else 260.0
	var stage := _field(face, radius)
	var hero := stage.hero as Painted
	var rig := hero.rig
	var joints := PackedVector2Array()
	hero.buff = 12.0
	if wide: stage.progress.skill_branches.assign({"ground_breaker": "a"})
	var contact := Vector2.INF
	var ticks := 0
	stage.cast(BREAKER)
	check(hero.action == hero.QUAKE and rig.action == hero.QUAKE, "Đúng Phá Địa Quyền")
	for frame in ceili(0.90 * hz):
		hold(stage)
		stage.advance(1.0 / hz)
		ticks += 1
		joints = _pose(hero, joints, hz)
		if not stage.acting: break
		var now := hero.elapsed
		if now < 0.34:
			check(hero.blow == -1 and hero.extent == Vector2.ZERO and stage.targets[0].hp == HUGE, "Mặt đất không vỡ sớm")
		elif not contact.is_finite():
			check(now < 0.34 + 1.0 / hz and hero.blow == 0 and hero.targets.size() == 3, "Phá Địa Quyền phải trúng ba đích lúc 0,34 giây")
			_strike(hero, face, 1)
			contact = hero.ground_contact
			check(contact == hero.center and contact == stage.targets[0].position, "Chú lực từ nắm đấm chạm sàn ở chân đích")
			check(hero.extent.is_equal_approx(stage.PROJECT * radius), "Bán kính theo đúng nhánh")
			stage.targets[0].home += Vector2(32 * face, 17)
			await process_frame
			await process_frame
			check(hero.foreground.visible, "Chưa bật lớp hiệu ứng phía trước")
		else:
			check(hero.ground_contact == contact, "Vết nứt không đi theo tay khi thu đòn")
			if frame % 4 == 0: await process_frame
	near(float(ticks) / hz, 0.84, "Thời lượng Phá Địa Quyền", 1.0 / hz)
	for i in stage.targets.size():
		check(HUGE - stage.targets[i].hp == (_damage(stage, BREAKER, 0) if i < 3 else 0), "Sai sát thương hoặc biên bán kính, đích %d" % i)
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
