extends "res://tools/check_nobara_fx.gd"

# Use the same destination and cast entry points as a click on the map and the skill bar.
func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	for face in [-1, 1]:
		var stage := _prepare(face, 350, [Vector2.ZERO, Vector2(0, -85)])
		for hz in [30, 60, 120]:
			for slot in range(1, 10): _from_run(stage, face, hz, slot)
			if failures == 0: print("OK: Nobara running into 8 skills and seal, ", face, " at ", hz, " Hz")
		stage.free()
	finish()

func _from_run(stage: CampusGame, face: int, hz: int, slot: int) -> void:
	var fx := _effects(stage)
	var rig := fx.motion.fighter
	var dt := 1.0 / hz
	var seal := slot == 9
	var at: Vector2 = stage.targets[0].home
	stage.skills.end_domain()
	stage.skills.class_domain.cooldown = 0
	stage.progress.domain.unlocked = seal
	stage.arts.clear()
	stage.energy = stage.progress.max_energy
	stage.hero.cooldowns.fill(0.0)
	stage.hero.buff = 0.0 if slot == 4 else 12.0
	stage.hero.position = at - Vector2((220 if slot == 5 else 420) * face, 0)
	stage.movement.facing = face
	_step(stage, fx, 0.0)
	stage.destination = at
	for i in ceili(0.22 * hz): _step(stage, fx, dt)
	var label := "Ô %d, hướng %d, %d Hz" % [slot, face, hz]
	check(rig.look == "run" and not stage.hero.rig.visible, label + " thiếu dáng chạy")
	var previous := _joints(fx, label)
	stage.auto_combat.select_target(0, stage.targets, true)
	if seal:
		check(stage.skills.use(8).is_empty(), label + " không mở Lãnh địa")
	else:
		stage.cast(slot)
	check(rig.action == slot + 2, label + " sai động tác")
	var row := fx.motion.course.actions[slot + 2]
	var elapsed := 0.0
	var committed := false
	for i in ceili((row.time + 0.17) * hz):
		_step(stage, fx, dt)
		var current := _joints(fx, label)
		for j in previous.size():
			var distance := previous[j].distance_to(current[j])
			var limit := 25.0 if j < 2 else 60.0
			check(distance < limit * 120.0 / hz, label + " khớp %d nhảy %.1f px ở %.3f" % [j, distance, elapsed])
		previous = current
		elapsed += dt
		if seal:
			if not fx.domain.sealing:
				committed = fx.domain.visible
				break
			continue
		if stage.arts.action < 0: break
		if stage.arts.elapsed < row.impact or committed: continue
		committed = true
		check(stage.hero.buff > 0 and fx.motion.face == face, label + " sai hướng hoặc thiếu hào quang")
		check(stage.arts.connected or slot == 4, label + " không trúng đòn")
	check(committed and rig.action < 0, label + " không hoàn tất")

func _joints(fx: Effects, label: String) -> PackedVector2Array:
	var rig := fx.motion.fighter
	var skin := rig.skin()
	var pose := rig.pose
	var atlas := rig.Stand.parts if rig.look in ["stand", "seal"] else rig.parts
	var shown := 0
	for child in rig.get_children():
		if child.visible: shown += 1
	check(shown == 1 and skin.visible and skin.atlas == atlas, label + " nhầm bộ tranh " + rig.look)
	check(not fx.motion.legs.visible, label + " chân chạy đè lên chân trụ")
	for part: MeshInstance2D in skin.get_children():
		check(part.visible and part.texture == atlas.texture, label + " thiếu hoặc lẫn mảnh")
	var local := PackedVector2Array([pose.hips, skin.parts.head.material.get_shader_parameter("at")])
	for side in 2:
		var arm: ShaderMaterial = skin.parts["arm" + str(side)].material
		var leg: ShaderMaterial = skin.parts["leg" + str(side)].material
		var shoe: ShaderMaterial = skin.parts["shoe" + str(side)].material
		var knee: Vector2 = leg.get_shader_parameter("at")
		var turn: Vector2 = leg.get_shader_parameter("turn")
		var stretch: Vector2 = leg.get_shader_parameter("stretch")
		var shin: Vector2 = skin.set_data.ankle[side] - skin.set_data.knee[side]
		var ankle: Vector2 = knee + shin.rotated(turn.x + turn.y) * stretch.y * skin.set_data.scale
		check(ankle.distance_to(shoe.get_shader_parameter("at")) < 0.01, label + " đứt cổ chân")
		var elbow := skin.elbow(pose, side)
		check(elbow.distance_to(arm.get_shader_parameter("at")) < 0.01, label + " đứt khuỷu tay")
		local.append_array([elbow, skin.fist(pose, side), knee, ankle])
	for i in local.size(): local[i] *= rig.UNIT * absf(fx.motion.game.hero.scale.x)
	return local
