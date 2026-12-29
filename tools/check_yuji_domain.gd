extends "res://tools/ui_check.gd"

const Painted := preload("res://characters/yuji/painted_skills.gd")

func check_size(size: Vector2i) -> void:
	create_stage(size, CampusGame.Classes.YUJI)
	stage.training = stage.progress.Tutorial.Progress.COMPLETE
	set_level(80)
	stage.jump_to(stage.progress.sukuna.AREA)
	stage.progress.domain.unlocked = true
	var hero := stage.hero as Painted
	var station := hero.station
	check(station and not station.visible, "Sân ga phải ẩn trước khi kết ấn")
	if not station:
		stage.free()
		return
	var ground := stage.get_node("Ground") as Node2D
	check(station.z_index == ground.z_index and station.get_index() == ground.get_index() + 1, "Nền không ngay trên mặt đất")
	check(station.z_index < stage.get_node("Portal").z_index, "Nền che báo đòn")
	var shared := stage.skills.class_domain
	shared.advance(0.0)
	var at := hero.position
	var marks: Array[Vector2] = []
	for mob in stage.targets:
		if mob.boss or marks.size() == 3:
			mob.hp = 0
			continue
		mob.max_hp = 1 << 40
		mob.hp = mob.max_hp
		mob.position = at + Vector2([120, -213, 279][marks.size()], marks.size() * 45)
		marks.append(mob.position)
	check(marks.size() == 3, "Thiếu mục tiêu thử ba bóng")
	for hz: int in [30, 60, 120]:
		for face: int in [-1, 1]:
			var dt := 1.0 / hz
			hero.position = at
			hero.scale.x = absf(hero.scale.x) * face
			hero.pose(0.0, 0, false)
			var feet := [hero.rig.foot(0), hero.rig.foot(1)]
			hero.buff = 45.0
			hero.flames.show()
			stage.energy = stage.progress.max_energy
			shared.cooldown = 0
			shared.request()
			check(station.visible and station.sealing and station.extent == stage.PROJECT * shared.RADIUS, "Thiếu hiệu ứng bắt đầu kết ấn")
			for i in ceili(hz * shared.SEAL) + 1:
				if not shared.advance(dt): break
				var time := shared.seal * shared.SEAL
				if time >= 0.18 and time <= 0.98:
					var gap := hero.rig.mark(0).distance_to(hero.rig.mark(1))
					check(gap < 7.0 and gap > 2.0, "Hai tay kết ấn không khớp %.2f" % gap)
					for leg in 2:
						check(feet[leg].distance_to(hero.rig.foot(leg)) <= 0.1, "Trượt chân lúc kết ấn")
				if i in [2, roundi(hz * 0.47), hz]:
					await process_frame
					check(station.light.visible and hero.flames.visible, "Hào quang và kết ấn không xuất hiện cùng nhau")
			check(not station.sealing and shared.left > 0 and station.beat == -1 and station.points.is_empty(), "Mở sai nhịp")
			hero.position += Vector2(12 * face, 15)
			await process_frame
			for i in shared.BEATS.size():
				var age := shared.DURATION - shared.left
				shared.advance(shared.BEATS[i] - age - dt * 0.5)
				check(station.beat == i - 1, "Chém sớm hơn tín hiệu")
				shared.advance(dt)
				check(station.beat == i and station.position == at, "Sai nhịp hoặc tâm chạy theo người")
				check(station.points.size() == 3, "Số bóng khác số mục tiêu")
				for point in station.points: check(point in marks, "Chém ra ngoài điểm trúng")
				await process_frame
			shared.advance(shared.left + dt)
			check(not station.visible and station.points.is_empty() and not station.is_processing(), "Sân ga chưa biến mất")
	shared.cooldown = 0.0
	stage.energy = stage.progress.max_energy
	shared.request()
	shared.advance(0.55)
	shared.end()
	check(not station.visible and not station.sealing and hero.rig.mark(0).distance_to(hero.rig.mark(1)) > 18, "Còn giữ ấn sau khi ngắt")
	for mob in stage.targets: mob.hp = 0
	shared.cooldown = 0.0
	stage.energy = stage.progress.max_energy
	shared.request()
	shared.advance(shared.SEAL + shared.BEATS[0] + 0.01)
	check(station.beat == 0 and station.points.is_empty(), "Vùng trống còn vệt chém")
	shared.end()
	await process_frame
	check(not station.visible and not station.front.is_visible_in_tree(), "Còn lớp sáng phía trước khi đóng")
	await _live_cast(hero)
	stage.free()
	if not failed: print("OK: Yuji station, seal, six hits, aura, cancel at 30/60/120 Hz, ", size.y, "p")

func _live_cast(hero: Painted) -> void:
	var station := hero.station
	var shared := stage.skills.class_domain
	stage.energy = stage.progress.max_energy
	shared.cooldown = 0.0
	hero.buff = 30.0
	stage.advance(1.0 / 60)
	tap(hud.skill_center(8))
	for tick in range(1, 121):
		stage.move_player(0.01)
		if tick in [18, 60, 98]:
			var gap := hero.rig.mark(0).distance_to(hero.rig.mark(1))
			check(is_equal_approx(shared.seal, tick * 0.01 / shared.SEAL), "Sai đồng hồ kết ấn ở %d ms" % (10 * tick))
			check(gap > 2.0 and gap < 7.0, "Động tác kết ấn bị ghi đè ở %d ms" % (10 * tick))
			check(stage.acting and station.sealing and hero.flames.visible, "Thiếu khóa tay, kết ấn hoặc hào quang")
		if tick == 60: await check_labels(["Kết ấn"])
	check(not shared.is_sealing and shared.left > 0.0 and not station.sealing, "Chưa mở Lãnh địa ở giây 1,20")
	check(hero.rig.mark(0).distance_to(hero.rig.mark(1)) > 18, "Mở Lãnh địa vẫn chắp tay")
	var start := station.position
	var events := 0
	for i in 66:
		stage.advance(1.0 / 60)
		if station.beat == events: events += 1
	check(events == 1 and not station.sealing and station.position == start, "Lượt đầu không theo đồng hồ trận")
	var recovery := shared.cooldown
	stage.transfer(0)
	check(stage.map_index == 0 and not station.visible and shared.left == 0.0, "Không đóng Lãnh địa khi đổi khu")
	check(shared.cooldown == recovery and recovery > 0.0, "Đổi khu bỏ qua hồi Lãnh địa")
