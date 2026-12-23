extends RefCounted

const Progress := preload("res://world/hunt_progress.gd")
const Shop := preload("res://world/campus_shop.gd")
const NAMES := {"strength": "Sức mạnh", "vitality": "Thể lực", "agility": "Nhanh nhẹn", "spirit": "Tinh thần"}
const BONUS := Color("286353")

var editing := false
var pending: Dictionary[String, int] = {}
var message := ""

func reset() -> void:
	editing = false
	pending.clear()
	message = ""

func tab(p: Vector2, potential: bool) -> Rect2:
	return Rect2(p + Vector2(892 if potential else 612, 85), Vector2(274, 52))

func row(p: Vector2, index: int) -> Rect2:
	return Rect2(p + Vector2(628, 204 + index * 73), Vector2(522, 68))

func adjust_button(p: Vector2, index: int, plus: bool) -> Rect2:
	return Rect2(row(p, index).position + Vector2(466 if plus else 346, 13), Vector2(44,42))

func action(p: Vector2, confirm: bool) -> Rect2:
	return Rect2(p + Vector2(1030 if confirm else 906, 527), Vector2(120, 49))

func remaining(progress: Progress) -> int:
	return progress.free_points - Progress.spent(pending)

func click(stage: CampusGame, p: Vector2, point: Vector2) -> void:
	for potential in [false, true]:
		if tab(p, potential).has_point(point):
			editing = potential
			return
	if not editing:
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

func draw_tabs(hud: CampusHUD, p: Vector2) -> void:
	hud.shop.button(tab(p, false), "Chỉ số", not editing)
	hud.shop.button(tab(p, true), "Tiềm năng   ·   %d" % remaining(hud.g.progress), editing)

func draw(hud: CampusHUD, p: Vector2) -> void:
	var shop = hud.shop
	var prog: Progress = hud.g.progress
	var rules := Progress.GROWTH
	var effects := {
		"strength": ["Công cộng thêm", prog.combat_bonus("attack"), rules.attack_per_strength],
		"vitality": ["HP tối đa", prog.max_life, rules.hp_per_vitality],
		"agility": ["Tốc độ di chuyển", int(hud.g.Movement.SPEED) + prog.speed_bonus, rules.speed_per_agility],
		"spirit": ["CE tối đa", prog.max_energy, rules.ce_per_spirit],
	}
	shop.label("Điểm còn lại   %d" % remaining(prog), p + Vector2(646,181), 20, Shop.RED)
	shop.label("Mỗi cấp nhận %d điểm" % rules.points_per_level, p + Vector2(956,181), 17, Shop.DARK)
	for i in Progress.ATTRIBUTES.size():
		var id: String = Progress.ATTRIBUTES[i]
		var box := row(p,i)
		var data: Array = effects[id]
		var delta: int = pending.get(id, 0)
		var value: int = prog.allocated.get(id, 0) + delta
		hud.draw_rect(box, Color("debc8d") if i % 2 == 0 else Color("ebcea1"))
		shop.label(NAMES[id], box.position + Vector2(18,41), 19, Shop.RED)
		shop.label(data[0], box.position + Vector2(145,28), 16, Shop.DARK)
		var preview := "%d    (+%d mỗi điểm)" % [data[1], data[2]]
		if delta > 0:
			preview = "%d   →   %d" % [data[1], data[1] + delta * data[2]]
		shop.label(preview, box.position + Vector2(145,52), 17, BONUS if delta > 0 else Shop.RED)
		shop.centered(str(value), Rect2(box.position + Vector2(390,0), Vector2(76,68)), 21, BONUS if delta > 0 else Shop.DARK)
		for plus in [false, true]:
			var button := adjust_button(p,i,plus)
			var enabled := remaining(prog) > 0 if plus else delta > 0
			hud.paper(button, Shop.GOLD if enabled else Color("d9be96"), 5, Shop.BORDER)
			shop.centered("+" if plus else "−", button, 23, Shop.RED if enabled else Color("957653"))
	var hint := "Chọn + để cộng thử điểm."
	if not pending.is_empty():
		hint = "Xác nhận để lưu %d điểm đã chọn." % Progress.spent(pending)
	hud.draw_line(p + Vector2(628,507), p + Vector2(1150,507), Shop.BORDER)
	shop.label(hint if message.is_empty() else message, p + Vector2(634,558), 15, Shop.DARK)
	shop.button(action(p,false), "Hủy", false, not pending.is_empty())
	shop.button(action(p,true), "Xác nhận", true, not pending.is_empty())
