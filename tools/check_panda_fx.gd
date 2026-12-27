extends "res://tools/check_classes.gd"

const Effects := preload("res://characters/panda/fx.gd")
const LOOKS := ["punch", "power", "punch", "rush", "slam", "punch", "power"]

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	for face in [-1, 1]:
		var stage := arena(Classes.PANDA, [Vector2.ZERO, Vector2(45, 40), Vector2(710, 0)])
		var fx: Effects
		for node in stage.arts.get_children():
			if node is Effects: fx = node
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
