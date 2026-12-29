extends "res://tools/ui_check.gd"

func check_size(size: Vector2i) -> void:
	for profession: StringName in CampusGame.Classes.PROFILES:
		create_stage(size, profession)
		await process_frame
		var panel := hud.lessons
		var lessons := stage.progress.lessons
		var id := String(stage.combat.profile.skill_slots[0])
		var title: String = lessons.lesson_for(id).title
		var slots := stage.bindings.SKILL_SLOTS
		key(KEY_K)
		var list := Rect2(hud.shop.origin() + panel.LIST.position, panel.LIST.size)
		check(slots == 8 and not list.intersects(panel.detail()), "Danh sách chạm phần thông số")
		for slot in slots + 1:
			var row := panel.row(slot)
			check(list.encloses(row), "Thiếu chỗ cho hàng %d" % slot)
			check(row.size.y * hud.scale.y >= 44.0, "Hàng %d quá nhỏ để bấm" % slot)
			if slot > 0: check(not row.intersects(panel.row(slot - 1)), "Hai hàng đè nhau")
			tap(row.get_center())
			check(panel.selected == slot and not hud.binding_panel.open, "Nhấn nhầm hàng %d" % slot)
			check(hud.bound_skill(slot) == slot, "Đã đổi vị trí chiêu %d" % slot)
		tap(panel.row(0).get_center())
		check(lessons.level_for(id) == 1 and lessons.mastery_needed(id) > 0, "Thiếu đánh thường cấp 1")
		await check_labels(["Đánh thường", "Space", "Cấp 1 / 10", "Tốc đánh hiện tại", "Điểm thành thục"])
		for rank in [1, 2]:
			var values := panel.rank_values(rank)
			check(values.size() == 2 and values[0] == stage.combat.strength(0, rank), "Sai sát thương cấp %d" % rank)
			check(values[1] == panel._percent(lessons.GROWTH.basic_speed(rank)), "Sai tốc đánh cấp %d" % rank)
			check(hud.labels.has(values[0]) and hud.labels.has(values[1]), "Thiếu số liệu trong bảng so sánh")
		tap(panel.assign_button().get_center())
		tap(panel.branch_button(0).get_center())
		tap(panel.learn_button().get_center())
		check(not hud.binding_panel.open and not stage.progress.skill_branches.has(id), "Gán hoặc chọn nhánh cho đánh thường")
		check(stage.progress.lessons.points_for(id) == 0 and not lessons.book.has(id), "Bấm xem làm thay đổi kỹ năng")
		check(hud.shop.width(title, 19) <= 269, "Tên đòn đánh vượt khung")
		lessons.basic_level = lessons.MAX_LEVEL - 1
		var goal := lessons.mastery_needed(id)
		lessons.basic_points = goal - 1
		await check_labels(["%s / %s" % [hud.grouped(goal - 1), hud.grouped(goal)], "Cấp 9", "Cấp 10"])
		check(lessons.practice(id), "Đòn cuối không tăng cấp")
		await check_labels(["Cấp 10 / 10", "Tối đa", "Đã thành thục", "Đánh thường đã đạt cấp cao nhất."])
		var final := panel.rank_values(lessons.MAX_LEVEL)
		check(hud.labels.has(final[0]) and hud.labels.has(final[1]) and not hud.labels.has("Cấp 11"), "Sai cấp tối đa")
		check(hud.labels.has(panel._percent(stage.progress.stat("attack_speed"))), "Sai tốc đánh sau khi lên cấp")
		tap(panel.branch_button(1).get_center())
		check(not stage.progress.skill_branches.has(id) and not hud.binding_panel.open, "Hiện nhánh hoặc gán ở cấp 10")
		tap(hud.shop.close_button().get_center())
		check(not panel.open, "Không đóng được bảng Kỹ năng")
		stage.free()
		if failed: return
		print("OK: %s basic attack and eight skills at %dp" % [profession, size.y])
