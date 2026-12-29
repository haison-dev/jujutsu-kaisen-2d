extends "res://tools/check_eight_skills.gd"

const Rabbits := preload("res://characters/megumi/rabbit_escape.gd")
const Moves := preload("res://characters/megumi/moves.gd")
const ElephantFX := preload("res://characters/megumi/max_elephant.gd")

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	for face in [-1, 1]:
		for hz in [30, 60, 120]:
			await _check_rabbits(face, hz)
			await _check_elephant(face, hz)
	print("OK: Megumi's rabbit escape and elephant, two directions at 30, 60 and 120 Hz")
	finish()

func _prepare_cast(face: int, branches := {}) -> CampusGame:
	var stage := arena(Classes.MEGUMI, [Vector2.ZERO, Vector2(84 * face, 24), Vector2(580 * face, 0)], branches)
	stage.hero.position = stage.targets[0].home - Vector2(140 * face, 0)
	stage.movement.facing = face
	stage.megumi.enter()
	stage.combat.tick(0.0, stage.progress)
	return stage

func _tick_pose(stage: CampusGame, dt: float) -> void:
	for mob in stage.targets: mob.position = mob.home
	stage.advance(dt)

func _check_rabbits(face: int, hz: int) -> void:
	var stage := _prepare_cast(face, {"rabbit_escape": "b" if hz == 120 else "a"})
	var fx: Rabbits
	for child in stage.megumi.get_children():
		if child is Rabbits: fx = child
	var hero := stage.megumi
	var fighter := hero.pose.fighter
	var center := stage.hero.position
	var dt := 1.0 / hz
	var report := watch(stage)
	check(SkillBar.new(stage).use(5).is_empty(), "Gọi Thoát Thố từ thanh chiêu")
	check(fighter.action == Moves.RABBITS and fx.is_processing() and fx.facing == face, "Megumi kết ấn đúng chiêu và hướng")
	var poses := {}
	var foot := Vector2.INF
	for n in hz:
		_tick_pose(stage, dt)
		var elapsed := (n + 1) * dt
		if hero.action == hero.RABBIT:
			check(stage.hero.position == center, "Đứng tại chỗ trong lúc kết ấn")
			if hero.cast_age >= 0.2 and hero.cast_age < 0.45:
				check(fighter.look == "seal", "Kết ấn Thoát Thố tại 0,20 giây")
				var support := fighter.moves.ball(fighter.pose, "seal", 0)
				if not foot.is_finite(): foot = support
				near(foot.distance_to(support), 0.0, "Chân trụ đứng yên", 0.01)
		if elapsed < 0.30 - 0.0001:
			check(is_inf(fx.struck) and fx.targets.is_empty(), "Chưa thả thỏ trước khi chạm")
		if is_finite(fx.struck):
			var age := hero.elapsed - fx.struck
			if age > Rabbits.RUSH: break
			check(fx.origin == center and fx.targets.size() == 2, "Thả thỏ từ chân, chỉ lóe trên hai mục tiêu thật")
			near(fx.radius, hero.skill_radius(hero.RABBIT), "Tầm thật của từng nhánh", 0.01)
			var hop := Rabbits.leap(0, age, fx.radius, face, stage.PROJECT)
			poses[hop.frame] = true
			check(hop.face == face and hop.at.y <= hop.feet.y, "Thỏ không xuyên mặt đất")
			check(((hop.feet as Vector2) / stage.PROJECT).length() <= fx.radius, "Thỏ trong vòng chiêu")
		if n in [roundi(0.25 * hz), roundi(0.4 * hz), roundi(0.65 * hz)]: await process_frame
	near(fx.struck, 0.30, "Thoát Thố trúng ở giây 0,30", dt + 0.0001)
	check(poses.size() == 4 and fighter.action == -1, "Bốn dáng thỏ và trả thế đứng")
	check(report.hurt.max() == 0, "Thỏ không gây sát thương")
	check(fx.is_processing() and stage.combat.lasting_left(5) > 0.0, "Giữ bóng thỏ khi còn né")
	await process_frame
	if hz == 30:
		hero.fall()
		check(not fx.is_processing() and fx.targets.is_empty(), "Gục dọn thỏ")
	elif hz == 60:
		stage.load_ground()
		check(not is_instance_valid(fx), "Đổi khu xóa đàn thỏ")
	else:
		run_for(stage, 4.2)
		check(not fx.is_processing() and fx.targets.is_empty(), "Hết né dọn thỏ")
	stage.free()

func _check_elephant(face: int, hz: int) -> void:
	var stage := _prepare_cast(face)
	var fx: ElephantFX
	for child in stage.megumi.get_children():
		if child is ElephantFX: fx = child
	var farm := stage.megumi
	var fighter := farm.pose.fighter
	var dt := 1.0 / hz
	var summary := watch(stage)
	farm.buff = farm.profile.BOOST_SECONDS
	check(SkillBar.new(stage).use(6).is_empty(), "Gọi Mãn Tượng từ thanh chiêu")
	check(fighter.action == Moves.ELEPHANT and fx.visible and fx.facing == face, "Megumi kết ấn Mãn Tượng đúng hướng")
	check(fx.animal.ART.validation_error(fx.animal.ORDER).is_empty(), "Đủ chín mảnh Mãn Tượng")
	var height := fx.animal.HEIGHT
	var foot := Vector2.INF
	var landing := Vector2.INF
	var tip := Vector2.INF
	var used := 0
	for n in ceili(1.12 * hz):
		if n == roundi(hz * 0.42): stage.targets[0].home += Vector2(53 * face, 18)
		_tick_pose(stage, dt)
		if not fx.visible: break
		var start := Time.get_ticks_usec()
		fx._process(dt)
		used += Time.get_ticks_usec() - start
		if farm.cast_age >= 0.18 and farm.cast_age <= 0.79:
			check(fighter.look == "seal", "Lên ấn rồi ghìm vai khi voi đáp")
			var ball := fighter.moves.ball(fighter.pose, "seal", 0)
			if not foot.is_finite(): foot = ball
			near(foot.distance_to(ball), 0.0, "Trụ chân khi hạ voi", 0.01)
		if farm.cast_age < 0.40:
			near(fx.animal.height, height, "Giữ độ cao trước khi rơi", 0.01)
		if is_inf(fx.struck):
			check(fx.position == farm.aim and fx.points.is_empty(), "Voi bám mục tiêu di chuyển trước khi đáp")
			check(fx.animal.height <= height, "Voi rơi liên tục từ 0,40")
			height = fx.animal.height
		else:
			if not landing.is_finite():
				landing = summary.strikes[0].at
				tip = fx.animal.tip
				near(fx.struck, 0.60, "Đặt chân Mãn Tượng đúng 0,60", dt + 0.0001)
				check(fx.points == summary.strikes[0].points and fx.points.size() == 2, "Chỉ vỡ nước ở điểm trúng")
				check(farm.flames.visible and fx.tide.visible and fx.tide.scale.y > farm.flames.scale.y, "Đủ ánh sáng khi dùng cùng ô 4")
			check(fx.position == landing and is_zero_approx(fx.animal.height), "Mặt nước cố định dù quái bị đẩy")
			var sole := fx.animal.layers[&"fore"] * Vector2(322, 454)
			near(sole.y, 0.0, "Chân voi chạm đất và giữ tại đó", 0.001)
			if farm.cast_age >= 0.67 and farm.cast_age < 0.72:
				check(fx.animal.tip.distance_to(tip) > 8, "Vòi hạ theo quán tính")
		if n in [roundi(hz * 0.29), roundi(hz * 0.51), roundi(hz * 0.61), roundi(hz * 0.75)]: await process_frame
	check(landing.is_finite() and not fx.visible and fx.points.is_empty(), "Xong Mãn Tượng dọn đủ hai lớp")
	print("Elephant ", face, " @", hz, " Hz, pose and glow CPU total ", used, " us")
	farm.cooldowns.fill(0.0)
	stage.energy = stage.progress.max_energy
	check(SkillBar.new(stage).use(6).is_empty(), "Gọi lại trước khi gục")
	farm.fall()
	check(not fx.visible and not fx.tide.visible and fx.points.is_empty(), "Gục dọn nước và voi")
	stage.free()
