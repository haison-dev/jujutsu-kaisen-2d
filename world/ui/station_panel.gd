extends RefCounted

const TACTICS := [
	["Khi quái dừng lại lấy đà, hãy bước lên hoặc xuống.", "Đợi nó đánh hụt rồi áp sát từ bên hông."],
	["Khi boss đánh dấu mặt đất, rời khỏi vòng tròn.", "Phản công ngay sau cú đập, lúc nó còn hồi sức."],
]
var tactic_page := -1
var record := -1
var page := 0

func covers(g: CampusGame) -> bool:
	return g.speaker in [g.Npc.DOCTOR, g.Npc.PRINCIPAL, g.Npc.MEDIC, g.Npc.TUTOR] or g.speaker in g.INSTRUCTORS or g.guide.covers(g)

func open(g: CampusGame) -> void:
	tactic_page = -1
	page = 0
	record = -1
	if g.speaker != g.Npc.PRINCIPAL: return
	var story := g.progress.story
	for chapter in story.chapters:
		if not story.finished(chapter.id): break
		record += 1

func _archive(hud: CampusHUD, start: Vector2) -> Array:
	if record < 0:
		hud.shop.button(hud.choice(), "Đóng", true)
		return ["Chưa có hồ sơ nào.", "Trả nhiệm vụ chính đầu tiên để mở hồ sơ."]
	var story := hud.g.progress.story
	var chapter := story.chapters[record]
	var screens := [chapter.briefing, chapter.encounter, chapter.turning_point, chapter.aftermath]
	# The school prologue is S01. The first archived mission is Roppongi (S02).
	var caption := "S%02d  ·  %s     %d/4" % [record + 2, chapter.title, page + 1]
	hud.shop.centered(caption, Rect2(start + Vector2(148,43),Vector2(580,28)), 19, hud.GOLD)
	hud.shop.button(hud.choice(), "Trang tiếp" if page < 3 else "Đọc lại", true)
	hud.shop.button(hud.service_button(1), "Hồ sơ trước", false, record > 0)
	var next := record + 1
	var unlocked := next < story.chapters.size() and story.finished(story.chapters[next].id)
	hud.shop.button(hud.service_button(2), "Hồ sơ sau", false, unlocked)
	return Array(screens[page])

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
		g.Npc.HUNT_INSTRUCTOR, g.Npc.GUILD_INSTRUCTOR, g.Npc.DUEL_INSTRUCTOR:
			if third: return
			g.dialogue = false
			if primary: hud.activities.show_event(g.INSTRUCTORS.find(g.speaker))
		g.Npc.TUTOR:
			g.dialogue = false
			if primary: hud.lessons.toggle()
			elif secondary: hud.handbook.toggle()
		g.Npc.DOCTOR, g.Npc.MEDIC:
			if secondary: g.dialogue = false
			elif primary and (g.life < g.max_life or g.energy < g.progress.max_energy):
				g.life = g.max_life
				g.energy = g.progress.max_energy
		g.Npc.PRINCIPAL:
			var story := g.progress.story
			if record < 0:
				if primary: g.dialogue = false
			elif primary: page = (page + 1) % 4
			elif secondary and record > 0:
				record -= 1
				page = 0
			elif third and record + 1 < story.chapters.size() and story.finished(story.chapters[record + 1].id):
				record += 1
				page = 0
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
		g.Npc.HUNT_INSTRUCTOR, g.Npc.GUILD_INSTRUCTOR, g.Npc.DUEL_INSTRUCTOR:
			lines = ["Xem lịch thi đấu, thể lệ và điều kiện tham gia."]
			hud.shop.button(hud.choice(), resident.role, true)
			hud.shop.button(hud.service_button(1), "Đóng")
		g.Npc.TUTOR:
			lines = ["Chọn chiêu để học hoặc đổi vị trí trên thanh kỹ năng.", "Mở Cẩm nang để tra cứu thêm."]
			hud.shop.button(hud.choice(), "Kỹ năng", true)
			hud.shop.button(hud.service_button(1), "Cẩm nang")
			hud.shop.button(hud.service_button(2), "Đóng")
		g.Npc.DOCTOR, g.Npc.MEDIC:
			var full := g.life >= g.max_life and g.energy >= g.progress.max_energy
			var rest := "Nghỉ tại trường" if g.speaker == g.Npc.DOCTOR else "Nghỉ tại trạm"
			lines = ["HP   %d / %d     ·     CE   %d / %d" % [g.life, g.max_life, int(g.energy), g.progress.max_energy],
				"Khỏe mạnh. Cứ yên tâm lên đường." if full else rest + " để hồi đầy máu và chú lực miễn phí."]
			hud.shop.button(hud.choice(), "Khỏe mạnh" if full else rest, true, not full)
			hud.shop.button(hud.service_button(1), "Đóng")
		g.Npc.PRINCIPAL:
			lines = _archive(hud, start)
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
