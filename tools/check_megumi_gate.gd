extends "res://tools/check_eight_skills.gd"

const Motion := preload("res://characters/megumi/summon_motion.gd")

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	for face: int in [-1, 1]:
		for hz: int in [30, 60, 120]:
			await _pack(face, hz)
		if failures == 0: print("OK: Song Khuyển, hai cổng ở 30/60/120 Hz, hướng ", face)
	finish()

func _ready_stage(face: int, dt: float) -> CampusGame:
	var stage := arena(Classes.MEGUMI, [Vector2.ZERO, Vector2(116 * face, -51)])
	stage.hero.position = stage.targets[0].home - Vector2(160 * face, 0)
	stage.movement.facing = face
	stage.megumi.enter()
	stage.megumi.buff = stage.megumi.profile.BOOST_SECONDS
	stage.megumi.advance(dt, Vector2(face, 0.25))
	stage.combat.tick(0.0, stage.progress)
	return stage

func _step(stage: CampusGame, dt: float) -> void:
	for target: Target in stage.targets: target.position = target.home
	stage.advance(dt)

func _pack(face: int, hz: int) -> void:
	var dt := 1.0 / hz
	var stage := _ready_stage(face, dt)
	var farm := stage.megumi
	var report := watch(stage)
	check(stage.skills.use(1).is_empty(), "Chuyển chạy sang gọi Song Khuyển")
	var pair: Array[Motion] = [farm.summons, farm.white_motion]
	var entrances: Array[Vector2] = []
	var partial := [false, false]
	var elapsed := 0.0
	var first := INF
	for n in ceili(0.62 * hz):
		_step(stage, dt)
		elapsed += dt
		if is_inf(first) and report.hurt[0] > 0: first = elapsed
		for i in 2:
			var dog := pair[i]
			var door := dog.gate
			if n == 0: entrances.append(door.foot)
			check(door.foot == entrances[i] and door.face == face, "Cổng giữ nguyên điểm gọi và hướng xuất hiện")
			if door.opening > 0.95:
				var span := (dog.visible_dog().x - door.foot.x) * face - door.radius.x
				if absf(span) < 82.0: partial[i] = true
				check(farm.flames.visible and door.radius.y > door.radius.x, "Cổng đứng cùng hào quang ô 4")
			if dog.dog_age >= Motion.GATE_TIME:
				check(door.opening == 0.0, "Đã khép cổng")
				check(dog.visible_dog() == dog.dog_at - Vector2(0, dog.dog_lift), "Trả về đúng điểm cắn")
		if n == roundi(0.14 * hz) or n == roundi(0.33 * hz): await process_frame
	check(absf(entrances[0].x - entrances[1].x) > 100, "Không đặt chồng hai cổng")
	check(partial.all(func(value: bool) -> bool: return value), "Cả hai chó đều lộ một phần khi qua cổng")
	near(first, 0.40, "Cú cắn đầu", dt + 0.015)
	check(report.blows[0] == 1, "Chỉ cắn một lần trước khi chó trắng bắt kịp")
	stage.free()
	var interrupted := _ready_stage(face, dt)
	check(interrupted.skills.use(1).is_empty(), "Mở lại hai cổng")
	for i in ceili(0.14 * hz): _step(interrupted, dt)
	var black := interrupted.megumi.summons
	var white := interrupted.megumi.white_motion
	if hz == 60:
		interrupted.load_ground()
		check(not is_instance_valid(black) and not is_instance_valid(white), "Đổi khu dọn hai cổng")
	else:
		interrupted.megumi.fall()
		check(black.dog_frame < 0 and white.dog_frame < 0, "Ngắt khi gục")
	interrupted.free()
