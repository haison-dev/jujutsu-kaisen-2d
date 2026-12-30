extends "res://tools/check_eight_skills.gd"

const Motion := preload("res://characters/megumi/summon_motion.gd")

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	for face: int in [-1, 1]:
		for hz: int in [30, 60, 120]:
			await _pack(face, hz)
			await _ritual(face, hz)
			await _passage(face, hz, 2)
			await _passage(face, hz, 3)
		if failures == 0: print("OK: Ngọc Khuyển, Cóc, Nue và Ma Hư La ở 30/60/120 Hz, hướng ", face)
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

func _ritual(face: int, hz: int) -> void:
	var dt := 1.0 / hz
	var stage := _ready_stage(face, dt)
	# In the centre the guardian has room to charge in either direction.
	stage.targets[0].home.x = 1180
	stage.targets[1].home = stage.targets[0].home + Vector2(face * 116, -51)
	stage.hero.position = stage.targets[0].home - Vector2(face * 160, 0)
	var farm := stage.megumi
	farm.enter()
	farm.buff = farm.profile.BOOST_SECONDS
	farm.advance(dt, Vector2(face, 0.25))
	_step(stage, dt)
	stage.progress.forest_complete = true
	var giant := farm.mahoraga
	var report := watch(stage)
	check(stage.skills.use(7).is_empty(), "Chuyển chạy sang gọi Ma Hư La")
	var door := giant.gate
	var first := INF
	var partial := false
	for n in ceili(hz * 1.1):
		_step(stage, dt)
		var age := giant.age_seconds
		if is_inf(first) and report.hurt[0] > 0: first = (n + 1) * dt
		if age < giant.GATE_TIME:
			check(giant.to_global(door.foot).distance_to(giant.entrance) < 0.01, "Điểm mở cổng cố định")
			if door.opening > 0.95:
				var depth := giant.body_offset().x - door.foot.x - door.radius.x
				if absf(depth) < 75.0: partial = true
				check(farm.flames.visible and door.radius.y > door.radius.x, "Cổng đứng khi có hào quang")
		else:
			check(door.opening == 0 and giant.body_offset() == Vector2.ZERO, "Ra hết trước khi chém")
		if n == roundi(hz * 0.25) or n == hz: await process_frame
	check(giant.facing == -face and partial, "Ma Hư La bước ra từ phía đối diện")
	near(first, giant.FIRST_HIT, "Nhát chém đầu", dt + 0.001)
	check(giant.wheel_steps == 1 and report.blows == [1, 1], "Bánh xe xoay một nấc, hai mục tiêu")
	farm.fall()
	check(not giant.visible, "Gục dọn Ma Hư La và cổng")
	stage.free()

func _passage(face: int, hz: int, slot: int) -> void:
	var dt := 1.0 / hz
	var stage := _ready_stage(face, dt)
	var farm := stage.megumi
	var frog := farm.summons
	var bird := farm.nue
	var door := frog.toad_gate if slot == 2 else bird.gate
	if slot == 3:
		check(bird.z_index <= farm.actor.z_index and bird.show_behind_parent, "Cánh Nue không che mặt khi bổ nhào")
	var impact := Motion.WINDUP if slot == 2 else bird.IMPACT
	var report := watch(stage)
	check(stage.skills.use(slot).is_empty(), "Gọi thức thần khi đang chạy")
	var origin := door.foot
	var first := INF
	var crossed := false
	for n in ceili(0.9 * hz):
		_step(stage, dt)
		if door.opening > 0.0:
			check(door.foot == origin and door.face == face, "Cổng đứng yên theo hướng gọi")
			var where := frog.visible_toad() if slot == 2 else bird.visible_bird()
			var depth := (where.x - origin.x) * face - door.radius.x
			if absf(depth) < 64.0 and door.opening > 0.95: crossed = true
		if slot == 3 and bird.age >= bird.RELEASE:
			check(bird.visible_bird() == bird.bird_at(bird.age), "Nue ra khỏi cổng trước khi phóng sét")
		if is_inf(first) and report.hurt[0] > 0: first = (n + 1) * dt
		if n == roundi(0.10 * hz) or n == roundi(impact * hz): await process_frame
	check(crossed and door.opening == 0.0, "Qua cổng rồi đóng hẳn, ô %d" % slot)
	check(farm.flames.visible and farm.spirits[slot].hover == slot, "Theo chủ sau khi xong chiêu")
	near(first, impact, "Trúng đúng nhịp ô %d" % slot, dt + 0.001)
	check(report.blows == [1, 1], "Hai mục tiêu cùng trúng một lần")
	stage.free()
