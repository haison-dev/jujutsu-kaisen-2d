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
			if only in [0, 6]: await _series(face, hz, 6)
			if only in [0, 8]: await _series(face, hz, 8)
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
	var resting := rig.look == "stand" and hero.action < 0 and rig.run_weight == 0.0
	check(rig._sets.stand.painting.is_visible_in_tree() == resting, label + " sai thời điểm hiện dáng nghỉ")
	for piece: MeshInstance2D in skin.parts.values():
		check(piece.visible != resting and piece.texture == atlas.texture, label + " lẫn hoặc thiếu mảnh tranh")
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

func _series(face: int, hz: int, slot: int) -> void:
	var flash := slot == 8
	var times := [0.26, 0.60, 0.94, 1.32] if flash else [0.12, 0.26, 0.40, 0.54, 0.76]
	var duration := 1.75 if flash else 1.0
	var stage := _field(face, 170.0 if flash else 0.0)
	var hero := stage.hero as Painted
	var rig := hero.rig
	var joints := PackedVector2Array()
	var count := 0
	var ticks := 0
	var total := 0
	hero.buff = 12.0
	stage.cast(slot)
	check(hero.action == slot + 2 and rig.action == hero.action and hero.active_slot == slot, "Sai chuỗi đòn ô %d" % slot)
	for frame in ceili((duration + 0.07) * hz):
		hold(stage)
		stage.advance(1.0 / hz)
		ticks += 1
		joints = _pose(hero, joints, hz)
		if not stage.acting: break
		var now := hero.elapsed
		if count < times.size() and now >= times[count]:
			var label := "Ô %d, nhịp %d" % [slot, count + 1]
			check(now <= times[count] + 1.0 / hz + 0.0001, label + " chậm nhịp")
			_strike(hero, face, count % 2)
			check(hero.targets.size() == 1 and hero.targets[0].distance_to(stage.targets[0].position) < 3.0, label + " sai mục tiêu")
			var contact: Vector2 = stage.targets[0].position + Vector2(0, rig.mark(0).y - hero.position.y)
			check(hero.center.is_equal_approx(contact), label + " điểm lóe không theo chiều cao nắm đấm")
			total += _damage(stage, slot, count)
			count += 1
			if flash and count == times.size():
				var hits := stage.splash_fx._impacts
				check(hits.size() == 1 and hits[0].origin == stage.targets[0].position, "Một lần lan ở nhịp cuối")
				if hits.size() == 1: check(hits[0].extent == stage.PROJECT * 170, "Đúng tầm lan cuối")
			await process_frame
			await process_frame
			check(hero.foreground.visible, label + " thiếu hiệu ứng tiếp xúc")
		check(hero.beat == count and hero.blow == count - 1, "Đòn và hiệu ứng lệch nhịp")
		check(HUGE - stage.targets[0].hp == total, "Sát thương không trùng với nhịp đánh ô %d" % slot)
		if not flash or count < times.size():
			check(stage.splash_fx._impacts.is_empty() and stage.targets[1].hp == HUGE, "Đánh lan sai nhịp")
		elif frame % 3 == 0: await process_frame
	near(float(ticks) / hz, duration, "Thời lượng ô %d" % slot, 1.0 / hz + 0.0001)
	check(count == times.size() and rig.look == "stand" and stage.splash_fx._impacts.is_empty(), "Chưa thu hết chuỗi đòn")
	if flash:
		var splash := _damage(stage, slot, 3, 0.35)
		check(HUGE - stage.targets[1].hp == splash and HUGE - stage.targets[2].hp == splash, "Sai sát thương lan cuối")
		check(stage.targets[3].hp == HUGE, "Lan ra ngoài tầm 170")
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
