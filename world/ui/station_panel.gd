extends RefCounted

const TACTICS := [
	["Khi quái dừng lại lấy đà, hãy bước lên hoặc xuống.", "Đợi nó đánh hụt rồi áp sát từ bên hông."],
	["Khi boss đánh dấu mặt đất, rời khỏi vòng tròn.", "Phản công ngay sau cú đập, lúc nó còn hồi sức."],
]
var tactic_page := -1

func reading(g: CampusGame) -> bool:
	return g.speaker == g.Npc.NANAMI and g.nanami_gone

func click(hud: CampusHUD, point: Vector2) -> void:
	var g := hud.g
	if not g.in_npc_range(g.speaker): return
	var primary := hud.choice().has_point(point)
	var secondary := hud.service_button(1).has_point(point)
	var third := hud.service_button(2).has_point(point)
	if not primary and not secondary and not third: return
	match g.speaker:
		g.Npc.NITTA:
			if not primary or not g.local_hunt(): return
			var q := g.progress.quests
			var hunt := g.local_hunt()
			if not q.accepted(hunt) or q.ready(hunt):
				g.take_hunt()
			else:
				g.dialogue = false
				if not q.paid(hunt): g.walk_to_zone(g.local_hunt_area())
		g.Npc.MEI_MEI:
			if third: return
			g.dialogue = false
			if primary: hud.shop.toggle()
			else: hud.bag.toggle()
		g.Npc.ENVOY, g.Npc.NANAMI:
			if reading(g) and third: return
			if primary and not reading(g):
				tactic_page = -1
				var reason := g.guide.blocked(g)
				if reason.is_empty(): g.guide.choose(g)
				else: hud.shop.notify_player(reason)
				return
			if g.speaker != g.Npc.NANAMI: return
			tactic_page = int(secondary)
			if not g.save.tactics_seen:
				g.save.tactics_seen = true
				if g.save.checkpoint() != OK:
					g.save.tactics_seen = false
					hud.shop.notify_player("Chưa lưu được dấu đã đọc.")

func draw(hud: CampusHUD, start: Vector2) -> void:
	var g := hud.g
	var resident := g.npcs[g.speaker]
	hud.dialog_title(resident.title + "  ·  " + resident.role, start)
	var art := resident.sprite.texture
	var size := art.get_size() * (114.0 / art.get_height())
	hud.draw_texture_rect(art, Rect2(start + Vector2(86, 109) - size * 0.5, size), false)
	var lines: Array = []
	match g.speaker:
		g.Npc.NITTA:
			var q := g.progress.quests
			var hunt := g.local_hunt()
			if not hunt: return
			var action := "Nhận việc săn"
			if q.paid(hunt): action = "Đóng"
			elif q.ready(hunt): action = "Nhận thưởng"
			elif q.accepted(hunt): action = "Đi đến bãi săn"
			var status := "Đã nhận thưởng" if q.paid(hunt) else q.tally(hunt)
			lines = [g.zones[g.local_hunt_area()].title + "   ·   " + status, "Thưởng một lần   ·   " + hunt.reward()]
			hud.shop.button(hud.choice(), action, true)
		g.Npc.MEI_MEI:
			lines = ["Mua thuốc hồi máu và chú lực tại đây.", "Để bán đồ, chọn vật phẩm trong túi rồi bấm Bán."]
			hud.shop.button(hud.choice(), "Mua thuốc", true)
			hud.shop.button(hud.service_button(1), "Bán đồ")
		g.Npc.ENVOY, g.Npc.NANAMI:
			lines.assign(g.guide.lines(g))
			if reading(g):
				hud.shop.button(hud.choice(), "Trang 1  ·  Cận chiến", tactic_page == 0)
				hud.shop.button(hud.service_button(1), "Trang 2  ·  Cú đập", tactic_page == 1)
			else:
				var reason := g.guide.blocked(g)
				hud.shop.button(hud.choice(), g.guide.action(g), true, reason.is_empty())
				if not reason.is_empty():
					hud.shop.centered(reason, Rect2(start + Vector2(150,44),Vector2(570,24)), 17, hud.GOLD)
			if g.speaker == g.Npc.NANAMI and tactic_page >= 0: lines = TACTICS[tactic_page]
			if g.speaker == g.Npc.NANAMI and not reading(g):
				hud.shop.button(hud.service_button(2), "Đòn cận chiến", tactic_page == 0)
				hud.shop.button(hud.service_button(1), "Cú đập của boss", tactic_page == 1)
	for i in lines.size():
		hud.shop.centered(lines[i], Rect2(start + Vector2(162,70 + 40*i), Vector2(580,38)), 21, hud.IVORY)
