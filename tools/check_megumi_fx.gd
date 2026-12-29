extends "res://tools/check_eight_skills.gd"

const Rabbits := preload("res://characters/megumi/rabbit_escape.gd")
const Moves := preload("res://characters/megumi/moves.gd")

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	for face in [-1, 1]:
		for hz in [30, 60, 120]:
			await _check_rabbits(face, hz)
	print("OK: Megumi's rabbit escape, two directions at 30, 60 and 120 Hz")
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
