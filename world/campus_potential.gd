extends RefCounted

const Progress := preload("res://world/hunt_progress.gd")
const Shop := preload("res://world/campus_shop.gd")
const NAMES := {"strength": "Sức mạnh", "vitality": "Thể lực", "agility": "Nhanh nhẹn", "spirit": "Tinh thần"}
const BONUS := Color("286353")
const PRESETS := {"farm": "Treo máy", "alternate": "Chú quyền", "boss": "Săn boss", "pvp": "PK"}
const PREVIEW := {
	"strength": "Công thể thuật · Xuyên thủ",
	"vitality": "HP · Giảm sát thương · Kháng",
	"agility": "Tốc đánh · Chí mạng · Né · Chạy",
	"spirit": "Công chú thuật · Hồi chiêu · CE · Khống chế",
}

var editing := false
var pending: Dictionary[String, int] = {}
var message := ""
var choosing_preset := false
var confirm_reset := false

func reset() -> void:
	editing = false
	pending.clear()
	message = ""
	choosing_preset = false
	confirm_reset = false

func tab(p: Vector2, potential: bool) -> Rect2:
	return Rect2(p + Vector2(892 if potential else 612, 85), Vector2(274, 52))

func row(p: Vector2, index: int) -> Rect2:
	return Rect2(p + Vector2(628, 240 + index * 61), Vector2(522, 56))

func adjust_button(p: Vector2, index: int, plus: bool) -> Rect2:
	return Rect2(row(p, index).position + Vector2(466 if plus else 346, 8), Vector2(44,40))

func action(p: Vector2, confirm: bool) -> Rect2:
	return Rect2(p + Vector2(1030 if confirm else 906, 527), Vector2(120, 49))

func build_button(p: Vector2, index: int) -> Rect2:
	return Rect2(p + Vector2(628 + index * 76, 190), Vector2(70, 40))

func reset_button(p: Vector2) -> Rect2:
	return Rect2(p + Vector2(795, 190), Vector2(168, 40))

func presets_button(p: Vector2) -> Rect2:
	return Rect2(p + Vector2(969, 190), Vector2(181, 40))

func preset_button(p: Vector2, index: int) -> Rect2:
	return Rect2(p + Vector2(976, 241 + 45 * index), Vector2(165, 42))

func remaining(progress: Progress) -> int:
	return progress.free_points - Progress.spent(pending)

func click(stage: CampusGame, p: Vector2, point: Vector2) -> void:
	for potential in [false, true]:
		if tab(p, potential).has_point(point):
			editing = potential
			choosing_preset = false
			confirm_reset = false
			return
	if not editing:
		return
	var prog := stage.progress
	if choosing_preset:
		choosing_preset = false
		for index in PRESETS.size():
			if preset_button(p, index).has_point(point):
				pending = Progress.BUILDS.suggested_points(String(prog.gear.class_id), PRESETS.keys()[index], prog.earned_points, prog.allocated)
				message = ""
				return
		return
	if confirm_reset and not reset_button(p).has_point(point): confirm_reset = false
	for index in 2:
		if build_button(p, index).has_point(point) and index != prog.active_build:
			_track_change(stage.change_potential(index), "Đã đổi bộ tiềm năng.")
			return
	if reset_button(p).has_point(point):
		if prog.allocated.is_empty() and prog.skill_branches.is_empty(): return
		if confirm_reset:
			_track_change(stage.change_potential(-1), "Đã hoàn điểm tiềm năng.")
			confirm_reset = false
		else:
			message = "Bấm lại để xác nhận."
			confirm_reset = true
		return
	if presets_button(p).has_point(point):
		choosing_preset = prog.free_points > 0
		return
	for i in Progress.ATTRIBUTES.size():
		var id: String = Progress.ATTRIBUTES[i]
		var current: int = pending.get(id, 0)
		if adjust_button(p, i, true).has_point(point) and remaining(stage.progress) > 0:
			pending[id] = current + 1
			message = ""
			return
		if adjust_button(p, i, false).has_point(point) and current > 0:
			if current == 1:
				pending.erase(id)
			else:
				pending[id] = current - 1
			message = ""
			return
	if pending.is_empty():
		return
	if action(p, false).has_point(point):
		pending.clear()
		message = ""
	elif action(p, true).has_point(point):
		if stage.allocate_potential(pending) == OK:
			pending.clear()
			message = "Đã lưu điểm tiềm năng."
		else:
			message = "Chưa lưu được. Hãy thử lại."

func _track_change(result: Error, success: String) -> void:
	match result:
		OK:
			pending.clear()
			message = success
		ERR_BUSY: message = "Chờ hết giao chiến."
		ERR_UNAVAILABLE: message = "Chưa đủ điều kiện."
		_: message = "Chưa lưu được. Hãy thử lại."

func draw_tabs(hud: CampusHUD, p: Vector2) -> void:
	hud.shop.button(tab(p, false), "Chỉ số", not editing)
	hud.shop.button(tab(p, true), "Tiềm năng   ·   %d" % remaining(hud.g.progress), editing)

func draw(hud: CampusHUD, p: Vector2) -> void:
	var shop = hud.shop
	var prog: Progress = hud.g.progress
	var rules := Progress.BUILDS
	shop.label("Điểm còn lại  %d" % remaining(prog), p + Vector2(646,179), 20, Shop.RED)
	var tiers := PackedStringArray()
	for threshold: int in rules.milestones["strength"]: tiers.append(str(threshold))
	shop.label("Mốc mở  " + " · ".join(tiers), p + Vector2(973,179), 16, Shop.DARK)
	for index in 2:
		shop.button(build_button(p, index), "Bộ %d" % (index + 1), prog.active_build == index, index == 0 or prog.level >= rules.second_build_level)
	var price := rules.recovery_cost(prog.level)
	var caption := "Tẩy miễn phí" if price == 0 else "Tẩy · %d Yên" % price
	shop.button(reset_button(p), caption, confirm_reset, not prog.allocated.is_empty() or not prog.skill_branches.is_empty())
	shop.button(presets_button(p), "Cộng gợi ý", choosing_preset, prog.free_points > 0)
	for i in Progress.ATTRIBUTES.size():
		var id: String = Progress.ATTRIBUTES[i]
		var box := row(p,i)
		var delta: int = pending.get(id, 0)
		var value: int = prog.allocated.get(id, 0) + delta
		hud.draw_rect(box, Color("debc8d") if i % 2 == 0 else Color("ebcea1"))
		shop.label(NAMES[id], box.position + Vector2(15,23), 18, Shop.RED)
		shop.label(PREVIEW[id], box.position + Vector2(15,44), 15, Shop.DARK)
		var effect := "Điểm kế %d%%" % roundi(100.0 * rules.point_weight(value))
		shop.label(effect, box.position + Vector2(208,23), 14, BONUS)
		shop.centered(str(value), Rect2(box.position + Vector2(390,0), Vector2(76,56)), 21, BONUS if delta > 0 else Shop.DARK)
		for plus in [false, true]:
			var button := adjust_button(p,i,plus)
			var enabled := remaining(prog) > 0 if plus else delta > 0
			hud.paper(button, Shop.GOLD if enabled else Color("d9be96"), 5, Shop.BORDER)
			shop.centered("+" if plus else "−", button, 23, Shop.RED if enabled else Color("957653"))
	var hint := "Bộ thứ hai mở ở cấp %d." % rules.second_build_level if prog.level < rules.second_build_level else "Chọn bộ ngoài giao chiến."
	if not pending.is_empty():
		hint = "Xác nhận để lưu %d điểm đã chọn." % Progress.spent(pending)
	hud.draw_line(p + Vector2(628,507), p + Vector2(1150,507), Shop.BORDER)
	shop.label(hint if message.is_empty() else message, p + Vector2(634,558), 15, Shop.DARK)
	shop.button(action(p,false), "Hủy", false, not pending.is_empty())
	shop.button(action(p,true), "Xác nhận", true, not pending.is_empty())
	if choosing_preset:
		hud.paper(Rect2(p + Vector2(968, 235), Vector2(182, 186)), Shop.DARK, 7, Shop.BORDER)
		for index in PRESETS.size():
			shop.button(preset_button(p, index), PRESETS.values()[index])
