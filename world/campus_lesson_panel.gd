extends RefCounted

const Art := preload("res://world/hud_art.gd")
var hud: CampusHUD
var open := false
var message := ""

func _init(owner_hud: CampusHUD) -> void:
	hud = owner_hud

func toggle() -> void:
	open = not open
	message = ""

func entry() -> Rect2:
	return hud.service_button(1)

func action(slot: int) -> Rect2:
	return hud.shop.action_button(slot - 1)

func click(point: Vector2) -> void:
	if hud.shop.close_button().has_point(point):
		toggle()
		return
	var stage := hud.g
	if not stage.dialogue or not stage.near_teacher(): return
	for slot in range(1, stage.COMBAT_PROFILE.skill_slots.size()):
		if action(slot).has_point(point):
			var id: String = stage.COMBAT_PROFILE.skill_slots[slot]
			if stage.progress.lessons.eligible(stage.progress.lesson_step, id):
				message = stage.progress.lessons.study(stage.progress.lesson_step, id, stage.save.checkpoint)
			return

func draw() -> void:
	var panel = hud.shop
	var p: Vector2 = panel.origin()
	var progress = hud.g.progress
	var lessons = progress.lessons
	panel.frame(p, panel.PANEL, "HỌC KỸ NĂNG", panel.close_button())
	panel.label("Gojo Satoru   ·   Nâng kỹ năng lên bậc II", p + Vector2(51,118), 23, panel.GOLD)
	panel.label("Đã học   %d / 4" % lessons.learned.size(), p + Vector2(912,118), 20)
	for slot in range(1, hud.g.COMBAT_PROFILE.skill_slots.size()):
		var id: String = hud.g.COMBAT_PROFILE.skill_slots[slot]
		var learned: bool = id in lessons.learned
		var ready: bool = lessons.eligible(progress.lesson_step, id)
		var box: Rect2 = panel.card(slot - 1)
		var at := box.position
		Art.card(hud, box)
		hud.icon(slot+2, at + Vector2(70,74), 40)
		panel.label("%d   %s" % [slot, hud.SKILLS[slot]], at + Vector2(133,40), 23, panel.RED)
		panel.label(lessons.description(id), at + Vector2(133,70), 18, panel.DARK)
		var goal: String = lessons.LESSONS[id].goal
		panel.label("Đã hoàn thành" if learned else ("Có thể học" if ready else goal), at + Vector2(133,113), 16, panel.RED)
		panel.button(action(slot), "Đã học" if learned else ("Học ngay" if ready else "Chưa mở"), true, ready)
	hud.icon(1,p+Vector2(110,534),47)
	panel.label("Gojo Satoru", p+Vector2(190,516), 23, panel.GOLD)
	panel.label("Luyện tập trên sân rồi thử sức ở Rừng trúc. Xong bài nào, về đây học chiêu đó nhé!",
		p+Vector2(190,556), 20)
	panel.centered(message if message else "Học miễn phí   ·   Bấm × để trở về danh sách",
		Rect2(p+Vector2(30,598),Vector2(1052,58)), 19, panel.GOLD)
