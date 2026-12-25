extends RefCounted

const TACTICS := [
	["Khi quái dừng lại lấy đà, hãy bước lên hoặc xuống.", "Đợi nó đánh hụt rồi áp sát từ bên hông."],
	["Khi boss đánh dấu mặt đất, rời khỏi vòng tròn.", "Phản công ngay sau cú đập, lúc nó còn hồi sức."],
]
var tactic_page := -1

func click(hud: CampusHUD, point: Vector2) -> void:
	var g := hud.g
	if not g.in_npc_range(g.speaker): return
	var primary := hud.choice().has_point(point)
	var secondary := hud.service_button(1).has_point(point)
	if not primary and not secondary: return
	match g.speaker:
		g.Npc.NITTA:
			if not primary: return
			var q := g.progress.quests
			if not q.accepted(q.HUNT) or q.ready(q.HUNT):
				g.take_hunt()
			else:
				g.dialogue = false
				if not q.paid(q.HUNT): g.walk_to_zone(g.DETENTION_WING)
		g.Npc.MEI_MEI:
			g.dialogue = false
			if primary: hud.shop.toggle()
			else: hud.bag.toggle()
		g.Npc.NANAMI:
			tactic_page = int(secondary)
			if not g.save.tactics_seen:
				g.save.tactics_seen = true
				if g.save.checkpoint() != OK:
					g.save.tactics_seen = false
					hud.shop.notify_player("Chưa lưu được dấu đã đọc.")

func draw(hud: CampusHUD, start: Vector2) -> void:
	var g := hud.g
	var resident := g.npcs[g.speaker]
	hud.text(resident.title + "   ·   " + resident.role, start + Vector2(365, 32), 24, hud.GOLD)
	var art := resident.sprite.texture
	var size := art.get_size() * (114.0 / art.get_height())
	hud.draw_texture_rect(art, Rect2(start + Vector2(86, 109) - size * 0.5, size), false)
	var lines: Array
	match g.speaker:
		g.Npc.NITTA:
			var q := g.progress.quests
			var action := "Nhận việc săn"
			if q.paid(q.HUNT): action = "Đóng"
			elif q.ready(q.HUNT): action = "Nhận thưởng"
			elif q.accepted(q.HUNT): action = "Đến Dãy giam cũ"
			var status := "Đã nhận thưởng" if q.paid(q.HUNT) else q.tally(q.HUNT)
			lines = ["Hạ nguyền hồn ở Dãy giam cũ   ·   " + status, "Thưởng một lần   ·   " + q.HUNT.reward()]
			hud.shop.button(hud.choice(), action, true)
		g.Npc.MEI_MEI:
			lines = ["Mua thuốc hồi máu và chú lực tại đây.", "Để bán đồ, chọn vật phẩm trong túi rồi bấm Bán."]
			hud.shop.button(hud.choice(), "Mua thuốc", true)
			hud.shop.button(hud.service_button(1), "Bán đồ")
		g.Npc.NANAMI:
			lines = ["Quan sát đối thủ trước khi ra đòn.", "Cậu muốn tìm hiểu về đòn đánh nào?"]
			if tactic_page >= 0: lines = TACTICS[tactic_page]
			hud.shop.button(hud.choice(), "Đòn cận chiến", tactic_page == 0)
			hud.shop.button(hud.service_button(1), "Cú đập của boss", tactic_page == 1)
	for i in lines.size():
		hud.text(lines[i], start + Vector2(441, 95 + i * 40), 21, hud.IVORY)
