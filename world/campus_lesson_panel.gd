extends RefCounted

const Art := preload("res://world/hud_art.gd")
const LessonBook := preload("res://world/campus_lessons.gd")
const ROW_GAP := 12.0
const ROW_AREA_HEIGHT := 404.0
var hud: CampusHUD
var open := false
var message := ""
var _skill_ids: Array[String] = []

func _init(owner_hud: CampusHUD) -> void:
	hud = owner_hud
	_skill_ids.assign(LessonBook.LESSONS.keys())

func toggle() -> void:
	open = not open
	message = ""

func entry() -> Rect2:
	return hud.service_button(1)

func row(slot: int) -> Rect2:
	var count := _skill_ids.size()
	var height := floorf((ROW_AREA_HEIGHT - ROW_GAP * (count - 1)) / count)
	return Rect2(hud.shop.origin() + Vector2(36, 160 + (slot - 1) * (height + ROW_GAP)), Vector2(1040, height))

func action(slot: int) -> Rect2:
	var box := row(slot)
	return Rect2(Vector2(box.position.x + 848, box.get_center().y - 23), Vector2(160, 46))

func branch_button(slot: int, index: int) -> Rect2:
	var box := row(slot)
	return Rect2(box.position + Vector2(593 + index * 122, box.size.y - 39), Vector2(118, 33))

func click(point: Vector2) -> void:
	if hud.shop.close_button().has_point(point):
		toggle()
		return
	if not open: return
	var stage := hud.g
	var progress := stage.progress
	for i in _skill_ids.size():
		var id := _skill_ids[i]
		if progress.lessons.level_for(id) >= progress.BUILDS.branch_level:
			var options := progress.branch_options(id)
			for index in options.size():
				if not branch_button(i + 1, index).has_point(point): continue
				if progress.skill_branches.has(id):
					message = "Tẩy tiềm năng để chọn lại nhánh."
				elif stage.hero.action < 0:
					var branch_id: String = options.keys()[index]
					var result := progress.choose_branch(id, branch_id, stage.save.checkpoint)
					message = options[branch_id].note if result == OK else "Chưa lưu được nhánh kỹ năng."
				else:
					message = "Chờ chiêu đang dùng kết thúc."
				return
		if action(i + 1).has_point(point):
			var lessons := progress.lessons
			if not lessons.eligible(progress.lesson_step, id, progress.level): return
			var result := lessons.upgrade(progress.lesson_step, id, stage.save.checkpoint, progress.level)
			message = "%s đã lên cấp %d." % [LessonBook.LESSONS[id].title, lessons.level_for(id)] if result == OK else "Chưa lưu được. Hãy thử lại."
			return

func draw() -> void:
	var panel = hud.shop
	var p: Vector2 = panel.origin()
	var progress = hud.g.progress
	var lessons = progress.lessons
	var profile := hud.g.COMBAT_PROFILE
	var combat := hud.g.combat
	var hover_tip := ""
	panel.frame(p, panel.PANEL, "KỸ NĂNG", panel.close_button())
	panel.label("Điểm kỹ năng còn lại   %d" % lessons.free_points, p + Vector2(51,121), 24, panel.GOLD)
	for i in _skill_ids.size():
		var slot := i + 1
		var id := _skill_ids[i]
		var lesson: Dictionary = LessonBook.LESSONS[id]
		var level: int = lessons.level_for(id)
		var unlocked: bool = lessons.is_unlocked(progress.lesson_step, id, progress.level)
		var ready: bool = lessons.eligible(progress.lesson_step, id, progress.level)
		var box := row(slot)
		var at := box.position
		var center := box.get_center().y
		var combat_slot := profile.skill_slots.find(StringName(id))
		Art.card(hud, box)
		if combat_slot > 0 and combat_slot < hud.SKILL_CENTERS.size():
			hud.icon(combat_slot + 2, Vector2(at.x + 54, center), minf(30, box.size.y * 0.37))
		panel.label("%d   %s" % [slot, lesson.title], Vector2(at.x + 104, center - 10), 24, panel.RED)
		var details: String = lessons.description(id) if unlocked else lesson.goal
		if progress.level < lesson.min_character_level:
			details = "Đạt cấp nhân vật %d" % lesson.min_character_level
		panel.label(details, Vector2(at.x + 104, center + 21), 18, panel.DARK)
		panel.centered("Cấp %d/%d" % [level, lessons.MAX_LEVEL], Rect2(at + Vector2(487, 0), Vector2(120, box.size.y)), 19, panel.RED)
		var options: Dictionary = progress.branch_options(id)
		var has_branches: bool = unlocked and level >= progress.BUILDS.branch_level and not options.is_empty()
		if combat_slot > 0:
			var stat_height := 46.0 if has_branches else box.size.y
			var cost := str(combat.energy_cost(combat_slot, progress))
			var cooldown := _seconds(combat.cooldown_duration(combat_slot, progress))
			if unlocked and level < lessons.MAX_LEVEL:
				cost += " → %d" % profile.energy_cost(combat_slot, level + 1)
				cooldown += " → " + _seconds(combat.cooldown_duration(combat_slot, progress, level + 1))
			panel.centered(cost + " CE", Rect2(at + Vector2(596, 0), Vector2(107, stat_height)), 16, panel.DARK)
			panel.centered(cooldown + " s", Rect2(at + Vector2(703, 0), Vector2(133, stat_height)), 16, panel.DARK)
		if has_branches:
			var selected: String = progress.skill_branches.get(id, "")
			for index in options.size():
				var branch_id: String = options.keys()[index]
				var button := branch_button(slot, index)
				panel.button(button, options[branch_id].label, selected == branch_id, selected.is_empty() or selected == branch_id)
				if button.has_point(hud.get_local_mouse_position()): hover_tip = options[branch_id].note
		var caption := "Nâng · %d điểm" % lessons.upgrade_cost(id)
		if level == lessons.MAX_LEVEL: caption = "Tối đa"
		elif not unlocked: caption = "Chưa mở"
		panel.button(action(slot), caption, true, ready)
	var hint := message if not message.is_empty() else "Chọn nhánh khi kỹ năng đạt cấp %d." % progress.BUILDS.branch_level
	panel.centered(hover_tip if not hover_tip.is_empty() else hint,
		Rect2(p + Vector2(30, 590), Vector2(1052, 54)), 19, panel.GOLD)

func _seconds(seconds: float) -> String:
	return String.num(seconds, 2).trim_suffix(".0").replace(".", ",")
