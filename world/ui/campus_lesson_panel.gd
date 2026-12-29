extends RefCounted

const LIST := Rect2(40, 92, 430, 546)
const DETAIL := Rect2(488, 92, 584, 546)
const SkillBar := preload("res://world/combat/skill_bar.gd")
const Bindings := preload("res://world/settings/campus_bindings.gd")
const ROW_GAP := 5.0
const MASTERY := [Color("ffd45e"), Color("ea8b12")]
const READY := Color("9dff7a")
const SOFT := Color("d9c3a0")
var hud: CampusHUD
var open := false
var selected := 1
var message := ""
var _skill_ids: Array[String] = []
var _announced: Array[String] = []

func _init(owner_hud: CampusHUD) -> void:
	hud = owner_hud
	_skill_ids.assign(hud.g.combat.profile.skill_slots.slice(1))

func toggle() -> void:
	hud.binding_panel.close()
	open = not open
	message = ""
	if not open: return
	for i in _skill_ids.size():
		if learnable(_skill_ids[i]):
			selected = i + 1
			return

func entry() -> Rect2:
	return hud.service_button(1)

func learnable(id: String) -> bool:
	var progress := hud.g.progress
	return progress.lessons.can_learn(progress.lesson_step, id, progress.level)

func has_news() -> bool:
	return _skill_ids.any(learnable)

# Tells the player once about each skill that has just opened.
func announce() -> void:
	for id in _skill_ids:
		if id in _announced or not learnable(id): continue
		_announced.append(id)
		hud.shop.notify_player("Học được %s  ·  Mở bảng Kỹ năng" % hud.g.progress.lessons.book[id].title)

func row(slot: int) -> Rect2:
	var count := Bindings.SKILL_SLOTS + 1
	var height := floorf((LIST.size.y - ROW_GAP * (count - 1)) / count)
	return Rect2(hud.shop.origin() + LIST.position + Vector2(0, slot * (height + ROW_GAP)), Vector2(LIST.size.x, height))

func detail() -> Rect2:
	return Rect2(hud.shop.origin() + DETAIL.position, DETAIL.size)

func learn_button() -> Rect2:
	var box := detail()
	return Rect2(Vector2(box.get_center().x - 120, box.end.y - 62), Vector2(240, 48))

func assign_button() -> Rect2:
	return Rect2(detail().position + Vector2(425, 26), Vector2(138, 46))

func branch_button(index: int) -> Rect2:
	return Rect2(detail().position + Vector2(20 + index * 277, 396), Vector2(267, 44))

func branches_open(id: String) -> bool:
	var progress := hud.g.progress
	return progress.lessons.level_for(id) >= progress.BUILDS.branch_level

func click(point: Vector2) -> void:
	if hud.shop.close_button().has_point(point):
		toggle()
		return
	if not open: return
	for slot in Bindings.SKILL_SLOTS + 1:
		if row(slot).has_point(point):
			selected = slot
			message = ""
			if slot > 0 and hud.learned_skill(slot):
				hud.binding_panel.arm_skill(slot, point)
			return
	if selected == 0: return
	var stage := hud.g
	var progress := stage.progress
	if hud.learned_skill(selected):
		if assign_button().has_point(point):
			hud.binding_panel.show_skill(selected)
			return
		if point.distance_to(detail().position + Vector2(74, 74)) <= 57:
			hud.binding_panel.arm_skill(selected, point)
			return
	if not _has_lesson(selected): return
	var id := _skill_ids[selected - 1]
	if learnable(id) and learn_button().has_point(point):
		var result := progress.lessons.learn(progress.lesson_step, id, stage.save.checkpoint, progress.level)
		message = "Đã học %s." % hud.g.progress.lessons.book[id].title if result == OK else "Chưa lưu được. Hãy thử lại."
		return
	if not branches_open(id): return
	var options := progress.branch_options(id)
	for index in options.size():
		if branch_button(index).has_point(point):
			_choose_branch(id, options.keys()[index])
			return

func _choose_branch(id: String, choice: String) -> void:
	var stage := hud.g
	var progress := stage.progress
	if progress.skill_branches.has(id):
		message = "Tẩy tiềm năng để chọn lại nhánh."
	elif stage.acting:
		message = "Chờ chiêu đang dùng kết thúc."
	elif progress.choose_branch(id, choice, stage.save.checkpoint) == OK:
		message = "Đã chọn nhánh %s." % progress.branch(id).label
	else:
		message = "Chưa lưu được nhánh kỹ năng."

func draw() -> void:
	hud.shop.frame(hud.shop.origin(), hud.shop.PANEL, "KỸ NĂNG", hud.shop.close_button())
	for slot in Bindings.SKILL_SLOTS + 1: _draw_row(slot)
	if _has_lesson(selected): _draw_detail()
	else: _draw_special()

func _has_lesson(slot: int) -> bool:
	return slot >= 0 and slot <= _skill_ids.size()

func _draw_icon(slot: int, state: SkillBar.State, at: Vector2, radius: float) -> void:
	hud.icon(slot + 2, at, radius)
	if not state.is_learned: hud.draw_locked_skill(state, at, radius)

func _draw_row(slot: int) -> void:
	var lessons := hud.g.progress.lessons
	var shop := hud.shop
	var box := row(slot)
	hud.Look.card(hud, box, slot == selected)
	var middle := box.get_center().y
	var state := hud.g.skills.skill_state(slot)
	_draw_icon(slot, state, Vector2(box.position.x + 36, middle), 18)
	var left := box.position.x + 74
	var title := "Đánh thường" if slot == 0 else state.title
	shop.label(title, Vector2(left, middle - 4), 20, shop.GOLD)
	var key := OS.get_keycode_string(KEY_SPACE) if slot == 0 else hud.g.bindings.skill_label(slot)
	hud.Look.key(hud, hud, box.position + Vector2(393 if slot == 0 else 406, 16), key)
	if not _has_lesson(slot):
		var hint := "Đã học" if state.is_learned else state.lock_reason
		shop.label(hint, Vector2(left, middle + 20), 17, SOFT)
		return
	var id := state.id
	if state.is_learned:
		var level := lessons.level_for(id)
		var caption := "Tối đa" if level == lessons.MAX_LEVEL else "Cấp %d" % level
		shop.label(caption, Vector2(box.end.x - (76 if slot == 0 else 46) - shop.width(caption, 17), middle - 4), 17, shop.CREAM)
		_draw_mastery(id, Rect2(left, middle + 4, box.end.x - left - 18, 19), 15)
	elif learnable(id):
		shop.label("Học được", Vector2(left, middle + 20), 17, READY)
		hud.Look.dot(hud, Vector2(box.end.x - 23, middle + 13))
	else:
		shop.label(state.lock_reason.trim_prefix("Mở khi: "), Vector2(left, middle + 20), 17, SOFT)

func _draw_special() -> void:
	var box := detail()
	var shop := hud.shop
	var progress := hud.g.progress
	var at := box.position
	hud.Look.panel(hud, box)
	var state := hud.g.skills.skill_state(selected)
	_draw_icon(selected, state, at + Vector2(74, 74), 50)
	shop.label(state.title, at + Vector2(146, 57), 28, shop.GOLD)
	if state.is_learned: shop.button(assign_button(), "Gán   [%s]" % hud.g.bindings.skill_label(selected), true)
	shop.label("Đã học" if state.is_learned else "Chưa học", at + Vector2(146, 93), 20, shop.CREAM)
	var middle := box.get_center()
	var stats := "%d CE   ·   %s   ·   Hồi %s" % [state.energy_cost, _seconds(state.active_total), _seconds(state.cooldown_total)]
	hud.text(stats, middle - Vector2(0, 108), 21, shop.GOLD)
	if hud.is_ritual_skill(selected):
		hud.text("Đã mở Ma Hư La" if state.is_learned else state.lock_reason + " Ma Hư La.", middle, 22)
		return
	var domain := progress.domain
	if state.is_learned:
		hud.text("Chạm ô Lãnh địa khi chiến đấu để kết ấn.", middle, 22)
		hud.text("Gây sát thương %d nhịp lên địch trong vùng." % hud.g.megumi.DOMAIN_BEATS.size(), middle + Vector2(0, 44), 20, SOFT)
		return
	var requirement := "Đạt cấp %d và nhận thưởng %s" % [domain.MIN_LEVEL, domain.CHAPTER.to_upper()]
	hud.text(requirement, middle - Vector2(0, 43), 23)
	var bar := Rect2(middle - Vector2(194, 12), Vector2(388, 32))
	hud.Look.bar(hud, bar, float(domain.shards) / domain.PRICE, hud.Look.CE)
	hud.text("Mảnh Lãnh địa   %d/%d" % [domain.shards, domain.PRICE], bar.get_center() + Vector2(0, 7), 19)
	hud.text("Thắng phó bản cá nhân hoặc giải đấu PvE để nhận mảnh.", middle + Vector2(0, 72), 20, SOFT)
	hud.text("Đổi %d mảnh ở thẻ Lãnh địa khi gặp Ijichi." % domain.PRICE, middle + Vector2(0, 116), 21, shop.GOLD)

func _draw_mastery(id: String, box: Rect2, size: int) -> void:
	var lessons := hud.g.progress.lessons
	var goal := lessons.mastery_needed(id)
	var points := lessons.points_for(id)
	hud.Look.bar(hud, box, float(points) / goal if goal > 0 else 1.0, MASTERY, 7)
	var caption := "%s / %s" % [hud.grouped(points), hud.grouped(goal)] if goal > 0 else "Đã thành thục"
	hud.text(caption, box.get_center() + Vector2(0, size * 0.36), size, Color.WHITE, 5)

func rank_values(rank: int) -> PackedStringArray:
	var combat := hud.g.combat
	var state := hud.g.skills.skill_state(selected)
	if selected == 0:
		return PackedStringArray([combat.strength(0, rank), _percent(hud.g.progress.GROWTH.basic_speed(rank))])
	if rank == maxi(1, hud.g.progress.lessons.level_for(state.id)):
		return PackedStringArray([combat.strength(selected, rank), "%d CE" % state.energy_cost, _seconds(state.cooldown_total)])
	return PackedStringArray([
		combat.strength(selected, rank),
		"%d CE" % combat.profile.energy_cost(selected, rank),
		_seconds(combat.cooldown_duration(selected, hud.g.progress, rank))
	])

func _draw_detail() -> void:
	var state := hud.g.skills.skill_state(selected)
	var id := state.id
	var lesson := hud.g.progress.lessons.lesson_for(id)
	var lessons := hud.g.progress.lessons
	var shop := hud.shop
	var level := lessons.level_for(id)
	var learned := state.is_learned
	var box := detail()
	var at := box.position
	hud.Look.panel(hud, box)
	_draw_icon(selected, state, at + Vector2(74, 74), 50)
	var title: String = lesson.title if selected == 0 else state.title
	var title_size := 30
	while title_size > 19 and shop.width(title, title_size) > 269: title_size -= 1
	shop.label(title, at + Vector2(146, 52), title_size, shop.GOLD)
	if selected == 0:
		shop.centered("Đánh thường  [%s]" % OS.get_keycode_string(KEY_SPACE), assign_button(), 16, shop.CREAM)
	elif learned:
		shop.button(assign_button(), "Gán   [%s]" % hud.g.bindings.skill_label(selected), true)
	shop.label("Cấp %d / %d" % [level, lessons.MAX_LEVEL] if learned else "Chưa học", at + Vector2(146, 82), 20, shop.CREAM)
	var note: String = lesson.note
	if selected == SkillBar.Profile.BOOST_SLOT:
		note += " Duy trì %s rồi mới hồi chiêu." % _seconds(state.active_total)
	var spread: Dictionary = hud.g.combat.SPREADS.get(id, {})
	if not spread.is_empty():
		if id == "resonance": note = "Đánh từ xa qua búp bê rơm, xuyên giáp."
		note += " Lan %d%% sát thương tới tối đa %d địch gần." % [roundi(spread.share * 100), spread.limit]
	var description := ""
	var y := 106
	for word in note.split(" "):
		if shop.width(description + word, 18) > 418:
			shop.label(description, at + Vector2(146, y), 18, SOFT)
			description = ""
			y += 21
		description += word + " "
	shop.label(description, at + Vector2(146, y), 18, SOFT)
	shop.label("Điểm thành thục", at + Vector2(20, 164), 19, shop.CREAM)
	if learned: _draw_mastery(id, Rect2(at + Vector2(170, 144), Vector2(394, 28)), 18)
	else: shop.label("Học xong mới bắt đầu tích lũy", at + Vector2(170, 164), 18, SOFT)

	var shown := maxi(level, 1)
	var next := mini(shown + 1, lessons.MAX_LEVEL)
	var rows := PackedStringArray([lesson.effect, "Tốc đánh"]) if selected == 0 else PackedStringArray([lesson.effect, "Tốn chú lực", "Hồi chiêu"])
	var current := rank_values(shown)
	var upgraded := rank_values(next) if next > shown else PackedStringArray()
	var table := Rect2(at + Vector2(20, 192), Vector2(544, 38 * (rows.size() + 1)))
	hud.draw_rect(Rect2(table.position, Vector2(table.size.x, 38)), Color("6b4319"))
	shop.label("Thông số gốc", table.position + Vector2(14, 26), 19, shop.CREAM)
	shop.centered("Cấp %d" % shown, Rect2(table.position + Vector2(224, 0), Vector2(150, 38)), 19, shop.CREAM)
	shop.centered("Cấp %d" % next if next > shown else "Tối đa", Rect2(table.position + Vector2(394, 0), Vector2(150, 38)), 19, shop.GOLD)
	for i in rows.size():
		var line := Rect2(table.position + Vector2(0, 38 * (i + 1)), Vector2(table.size.x, 38))
		if i % 2 == 0: hud.draw_rect(line, Color("ffffff0e"))
		shop.label(rows[i], line.position + Vector2(14, 26), 19, SOFT)
		shop.centered(current[i], Rect2(line.position + Vector2(224, 0), Vector2(150, 38)), 20, shop.CREAM)
		if next == shown: continue
		hud.Look.arrow_right(hud, line.position + Vector2(384, 19), 12)
		shop.centered(upgraded[i], Rect2(line.position + Vector2(394, 0), Vector2(150, 38)), 20, shop.CREAM if i == 1 and selected != 0 else READY)
	hud.draw_rect(table, hud.Look.TAN, false, 1.5)
	if selected == 0:
		_draw_basic_info(at)
		return
	_draw_branches(id, at)
	if learnable(id): shop.button(learn_button(), "Học", true)
	var hint := "Dùng chiêu này đánh quái để tăng điểm thành thục."
	if level == lessons.MAX_LEVEL: hint = "Kỹ năng đã đạt cấp cao nhất."
	elif not learned: hint = "" if learnable(id) else state.lock_reason
	if not message.is_empty(): hint = message
	var footer := Rect2(Vector2(box.position.x, box.end.y - (96 if learnable(id) else 58)), Vector2(box.size.x, 40))
	shop.centered(hint, footer, 19, shop.GOLD)

static func _percent(factor: float) -> String:
	return String.num(factor * 100.0, 2).replace(".", ",") + "%"

func _draw_basic_info(at: Vector2) -> void:
	var progress := hud.g.progress
	var shop := hud.shop
	var middle := detail().get_center().x
	shop.label("Tốc đánh hiện tại", at + Vector2(34, 349), 19, shop.CREAM)
	hud.text(_percent(progress.stat("attack_speed")), at + Vector2(319, 349), 20, READY)
	shop.label("Đã tính trang bị và tiềm năng.", at + Vector2(34, 376), 17, SOFT)
	hud.text("Giữ phím %s hoặc nhấn nút đánh thường." % OS.get_keycode_string(KEY_SPACE), Vector2(middle, at.y + 425), 19)
	hud.text("Không tốn chú lực.", Vector2(middle, at.y + 454), 18, SOFT)
	var maxed := progress.lessons.level_for(progress.lessons.basic.id) == progress.lessons.MAX_LEVEL
	var hint := "Đánh thường đã đạt cấp cao nhất." if maxed else "Mỗi đòn trúng quái cộng 1 điểm. Người rơm không tính."
	hud.text(hint, Vector2(middle, at.y + 515), 19, shop.GOLD)

func _draw_branches(id: String, at: Vector2) -> void:
	var progress := hud.g.progress
	var shop := hud.shop
	var opened := branches_open(id)
	var chosen: String = progress.skill_branches.get(id, "")
	var options := progress.branch_options(id)
	var note := ""
	shop.label("Nhánh kỹ năng", at + Vector2(20, 380), 19, shop.CREAM)
	if not opened: note = "Mở khi kỹ năng đạt cấp %d." % progress.BUILDS.branch_level
	elif chosen.is_empty(): note = "Chọn một trong hai nhánh."
	else: note = options[chosen].note
	for index in options.size():
		var key: String = options.keys()[index]
		var button := branch_button(index)
		shop.button(button, options[key].label, chosen == key, opened and (chosen.is_empty() or chosen == key))
		if button.has_point(hud.get_local_mouse_position()): note = options[key].note
	shop.label(note, at + Vector2(20, 468), 18, SOFT)

static func _seconds(seconds: float) -> String:
	return String.num(seconds, 2).trim_suffix(".0").replace(".", ",") + " giây"
