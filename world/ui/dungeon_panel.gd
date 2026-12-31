extends RefCounted

const Zone := preload("res://world/zones/zone.gd")
const Dungeons := preload("res://world/dungeons/dungeons.gd")
const PointShop := Dungeons.PointShop
const ItemInfo := Dungeons.ItemInfo
const SIZE := Vector2(954, 578)
const CLOSE := Vector2(950, 2)
const ACTION := Rect2(503, 466, 260, 54)
const MINUS := Rect2(503, 336, 54, 44)
const PLUS := Rect2(709, 336, 54, 44)
const BANDS := Dungeons.BANDS
enum Tab { DUNGEON, PARTY, POINTS, TOURNAMENT, DOMAIN }
const TABS := ["Cá nhân", "Tổ đội", "Đổi điểm", "Giải đấu PvE", "Lãnh địa"]
const HOW_TO_CAST := "Khi chiến đấu, chạm ô Lãnh địa để kết ấn."
var tab := Tab.DUNGEON
var visible := false
var selected := 0
var item_index := 0
var quantity := 1
var feedback := ""
var _items := PackedStringArray(PointShop.PRICES.keys())
var confirm_until := 0
var _has_save_error := false

func request_exit(g: CampusGame) -> void:
	var now := Time.get_ticks_msec()
	if g.dungeons.over or now < confirm_until:
		confirm_until = 0
		g.dungeons.leave(g)
	else:
		confirm_until = now + 3000

func band_for_level(level: int) -> int:
	for i in BANDS.size():
		if level >= BANDS[i].x and level <= BANDS[i].y: return i
	return -1

func open(level: int) -> void:
	selected = band_for_level(clampi(level, BANDS.front().x, BANDS.back().y))
	tab = Tab.DUNGEON
	item_index = 0
	quantity = 1
	feedback = ""
	_has_save_error = false
	confirm_until = 0
	visible = true

func tab_rect(index: int) -> Rect2:
	return Rect2(30 + 180 * index, 52, 174, 39)

func row(index: int) -> Rect2:
	return Rect2(30, 102 + 74 * index, 292, 66)

func item_rect(index: int) -> Rect2:
	var step := 440.0 / _items.size()
	return Rect2(30, 102 + step * index, 292, step - 4)

func click(hud: CampusHUD, point: Vector2) -> void:
	if not visible: return
	var local := point - (hud.size_ui() - SIZE) * 0.5
	if local.distance_to(CLOSE) < 28:
		visible = false
		return
	var stage := hud.g
	for i in TABS.size():
		if tab_rect(i).has_point(local):
			tab = i as Tab
			feedback = ""
			_has_save_error = false
			return
	if tab == Tab.PARTY: return
	if tab == Tab.POINTS:
		_click_points(hud, local)
		return
	if tab == Tab.DUNGEON:
		for i in BANDS.size():
			if row(i).has_point(local):
				selected = i
				_has_save_error = false
				return
	if not ACTION.has_point(local) or not _blocked(stage).is_empty(): return
	match tab:
		Tab.DUNGEON:
			visible = not stage.dungeons.enter(stage, selected)
			_has_save_error = visible
		Tab.TOURNAMENT:
			visible = not stage.dungeons.enter_tournament(stage)
			_has_save_error = visible
		Tab.DOMAIN:
			_has_save_error = stage.progress.domain.exchange(stage.progress, stage.save.checkpoint) != OK

func _click_points(hud: CampusHUD, local: Vector2) -> void:
	for i in _items.size():
		if item_rect(i).has_point(local):
			item_index = i
			quantity = 1
			feedback = ""
			return
	if MINUS.has_point(local) or PLUS.has_point(local):
		quantity = clampi(quantity + (1 if PLUS.has_point(local) else -1), 1, PointShop.Economy.MAX_QUANTITY)
		feedback = ""
	elif ACTION.has_point(local):
		var id := _items[item_index]
		feedback = hud.g.dungeons.redeem_blocked(hud.g, id, quantity)
		if feedback.is_empty():
			hud.g.dungeons.redeem(hud.g, id, quantity)
			feedback = hud.shop.message

func _blocked(stage: CampusGame) -> String:
	if not stage.in_npc_range(stage.Npc.COORDINATOR): return "Hãy đến gần Ijichi"
	if tab == Tab.DUNGEON: return stage.dungeons.blocked(stage, selected)
	if tab == Tab.TOURNAMENT: return stage.dungeons.tournament_blocked(stage)
	var domain := stage.progress.domain
	if not domain.unlocked and domain.eligible(stage.progress) and domain.shards < domain.PRICE:
		return "Còn thiếu %d mảnh" % (domain.PRICE - domain.shards)
	return domain.exchange_blocked(stage.progress)

func draw(hud: CampusHUD) -> void:
	var origin := (hud.size_ui() - SIZE) * 0.5
	hud.Look.window(hud, Rect2(origin, SIZE), "ĐIỀU PHỐI", origin + CLOSE)
	_draw_tabs(hud, origin)
	if tab == Tab.PARTY:
		hud.Look.panel(hud, Rect2(origin + Vector2(30, 102), Vector2(894, 436)))
		hud.Look.lock(hud, origin + Vector2(477, 260), 52)
		hud.text("Phó bản tổ đội", origin + Vector2(477, 332), 29, hud.IVORY)
		hud.text("Chưa mở", origin + Vector2(477, 373), 22, hud.GOLD)
		return
	hud.Look.panel(hud, Rect2(origin + Vector2(344, 102), Vector2(580, 436)))
	if tab == Tab.POINTS:
		_draw_points(hud, origin)
		return
	if tab == Tab.DUNGEON:
		_draw_bands(hud, origin)
	else:
		_draw_progress(hud, origin)
	if tab == Tab.DOMAIN:
		_draw_exchange(hud, origin)
	else:
		draw_detail(hud, origin)

func _draw_bands(hud: CampusHUD, origin: Vector2) -> void:
	for i in BANDS.size():
		var box := row(i)
		box.position += origin
		var band: Vector2i = BANDS[i]
		hud.Look.card(hud, box, i == selected)
		var center := box.get_center()
		hud.text(Zone.REGION_TITLES[i + 1], center + Vector2(0, -3), 22)
		hud.text("Cấp %d–%d" % [band.x, band.y], center + Vector2(0, 21), 17, hud.GOLD)

func _draw_tabs(hud: CampusHUD, origin: Vector2) -> void:
	var domain := hud.g.progress.domain
	var coordinator: CampusGame.ZoneNpc = hud.g.npcs.get(hud.g.Npc.COORDINATOR)
	if coordinator: hud.text(coordinator.title, origin + Vector2(477, 29), 21, hud.IVORY)
	var balance := "Mảnh Lãnh địa   %d / %d" % [domain.shards, domain.PRICE]
	if domain.unlocked: balance = "Đã học Lãnh địa"
	if tab != Tab.TOURNAMENT and tab != Tab.DOMAIN:
		balance = "Điểm phó bản   " + hud.grouped(hud.g.progress.dungeon_log.points)
	hud.shop.centered(balance, Rect2(origin + Vector2(621, 3), Vector2(290, 39)), 20, hud.GOLD)
	for i in TABS.size():
		var box := tab_rect(i)
		box.position += origin
		hud.Look.filter(hud, box, TABS[i], i == tab)
		if i == Tab.PARTY: hud.Look.lock(hud, box.end - Vector2(22, 20), 18)
		if i == Tab.DOMAIN and tab != i and domain.exchange_blocked(hud.g.progress).is_empty():
			hud.Look.dot(hud, box.end - Vector2(19, 20))

func _draw_points(hud: CampusHUD, origin: Vector2) -> void:
	for i in _items.size():
		var box := item_rect(i)
		box.position += origin
		var item := _items[i]
		hud.Look.card(hud, box, i == item_index)
		hud.shop.Art.item(hud, item, box.get_center() - Vector2(127, 0), 25)
		hud.shop.centered(ItemInfo.supply_name(item), box.grow_individual(-37, 0, -66, 0), 17, hud.IVORY)
		hud.text("%d điểm" % PointShop.PRICES[item], box.get_center() + Vector2(111, 6), 16, hud.GOLD)
	var progress := hud.g.progress
	var id := _items[item_index]
	var price := PointShop.PRICES[id]
	var center := origin + Vector2(633, 358)
	hud.shop.Art.tile(hud, id, center - Vector2(0, 195), hud.GOLD, 82)
	hud.text(ItemInfo.supply_name(id), center - Vector2(0, 117), 26, hud.GOLD)
	hud.text(ItemInfo.effect(id, progress), center - Vector2(0, 85), 21, hud.IVORY)
	var stock := "%d điểm mỗi món   ·   Trong túi   %d" % [price, progress.inventory.get(id, 0)]
	hud.text(stock, center - Vector2(0, 50), 19)
	hud.shop.button(Rect2(origin + MINUS.position, MINUS.size), "−", false, quantity > 1)
	hud.text(str(quantity), center + Vector2(0, 8), 24)
	hud.shop.button(Rect2(origin + PLUS.position, PLUS.size), "+", false, quantity < PointShop.Economy.MAX_QUANTITY)
	var blocked := hud.g.dungeons.redeem_blocked(hud.g, id, quantity)
	var hint := "Còn lại %s điểm sau khi đổi" % hud.grouped(progress.dungeon_log.points - price * quantity)
	hud.text(hint if blocked.is_empty() else blocked, center + Vector2(0, 67), 20, hud.GOLD if blocked.is_empty() else hud.shop.RED)
	var caption := "Đổi bằng %d điểm" % (price * quantity)
	hud.shop.button(Rect2(origin + ACTION.position, ACTION.size), caption, true, blocked.is_empty())
	var note := "Hạ boss ở ải cuối của phó bản cá nhân để nhận điểm." if feedback.is_empty() else feedback
	hud.shop.centered(note, Rect2(origin + Vector2(30, 542), Vector2(894, 31)), 19, hud.GOLD)

func _draw_progress(hud: CampusHUD, origin: Vector2) -> void:
	var progress := hud.g.progress
	var domain := progress.domain
	hud.Look.panel(hud, Rect2(origin + Vector2(30, 102), Vector2(292, 436)))
	hud.icon(0, origin + Vector2(176, 190), 56)
	hud.text(progress.gear.CLASSES[hud.g.class_id], origin + Vector2(176, 291), 25, hud.IVORY)
	var level := "Đạt cấp %d" % domain.MIN_LEVEL
	_draw_requirement(hud, origin + Vector2(72, 334), level, progress.level >= domain.MIN_LEVEL)
	var chapter := "Nhận thưởng " + domain.CHAPTER.to_upper()
	_draw_requirement(hud, origin + Vector2(72, 376), chapter, progress.story.finished(domain.CHAPTER))
	hud.text("Lãnh địa" if domain.unlocked else "Mảnh Lãnh địa", origin + Vector2(176, 438), 21, hud.GOLD)
	var bar := Rect2(origin + Vector2(58, 460), Vector2(236, 28))
	var ratio := 1.0 if domain.unlocked else float(domain.shards) / domain.PRICE
	hud.Look.bar(hud, bar, ratio, hud.Look.GREEN if domain.unlocked else hud.Look.CE, 8)
	var count := "Đã học" if domain.unlocked else "%d / %d" % [domain.shards, domain.PRICE]
	hud.text(count, bar.get_center() + Vector2(0, 6), 18, Color.WHITE, 5)

func _draw_requirement(hud: CampusHUD, at: Vector2, caption: String, met: bool) -> void:
	if met: hud.Look.check(hud, at, 21)
	else: hud.Look.lock(hud, at, 23)
	hud.shop.label(caption, at + Vector2(26, 7), 20, hud.IVORY)

func _draw_header(hud: CampusHUD, origin: Vector2, area: int, title: String) -> void:
	var background := hud.g.zones[area].background
	var header := Rect2(origin + Vector2(354, 112), Vector2(560, 130))
	var width := background.get_width()
	hud.draw_texture_rect_region(background, header, Rect2(0, 0, width, width * header.size.y / header.size.x))
	hud.draw_rect(header, Color("b2864f"), false, 2)
	hud.shop.centered(title, Rect2(origin + Vector2(355, 248), Vector2(556, 42)), 29, hud.GOLD)

func _draw_action(hud: CampusHUD, origin: Vector2, caption: String, hint: String) -> void:
	var blocked := _blocked(hud.g)
	if not blocked.is_empty(): hint = blocked
	elif _has_save_error: hint = "Chưa lưu được. Hãy thử lại."
	hud.shop.centered(hint, Rect2(origin + Vector2(360, 413), Vector2(544, 38)), 18, hud.GOLD)
	hud.shop.button(Rect2(origin + ACTION.position, ACTION.size), caption, true, blocked.is_empty())

func _draw_domain_note(hud: CampusHUD, origin: Vector2, note: String) -> void:
	var lines := PackedStringArray()
	var line := ""
	for word in note.split(" ", false):
		var next := line + " " + word if not line.is_empty() else word
		if not line.is_empty() and hud.shop.width(next, 17) > 870:
			lines.append(line)
			line = word
		else:
			line = next
	lines.append(line)
	for i in lines.size():
		var y := 548.0 + (i - (lines.size() - 1) * 0.5) * 20
		hud.shop.centered(lines[i], Rect2(origin + Vector2(32, y), Vector2(890, 20)), 17, hud.IVORY)

func _draw_exchange(hud: CampusHUD, origin: Vector2) -> void:
	var progress := hud.g.progress
	var domain := progress.domain
	var chapter := progress.story.chapters[progress.story.index_of(domain.CHAPTER)]
	_draw_header(hud, origin, chapter.area, hud.domain_caption())
	hud.draw_seal(origin + Vector2(634, 177), 48)
	_draw_domain_note(hud, origin, domain.note(progress))
	var center := origin + Vector2(634, 321)
	if domain.unlocked:
		var shared := hud.g.skills.class_domain
		hud.Look.check(hud, center + Vector2(0, 1), 30)
		var how := HOW_TO_CAST if hud.g.megumi else "Khi đang mở hoặc hồi, ô này dùng chiêu lớn đã học."
		hud.shop.centered(how, Rect2(origin + Vector2(358, 348), Vector2(552, 35)), 19, hud.IVORY)
		var stats := "%d chú lực   ·   %d giây   ·   %d nhịp sát thương   ·   Hồi %d giây" % [
			shared.COST, shared.DURATION, shared.BEATS.size(), shared.COOLDOWN]
		hud.shop.centered(stats, Rect2(origin + Vector2(358, 384), Vector2(552, 38)), 19, hud.GOLD)
		hud.text("Auto dùng khi gặp boss hoặc ít nhất %d địch ở gần." % shared.CROWD, center + Vector2(0, 122), 18)
		hud.shop.button(Rect2(origin + ACTION.position, ACTION.size), "Đã học", true, false)
		return
	var rules := "Đổi %d mảnh để học kỹ năng vĩnh viễn" % domain.PRICE
	hud.text(rules, center, 22, hud.IVORY)
	hud.text("Thắng phó bản đơn   ·   Tối đa %d mảnh" % domain.DUNGEON_SHARDS, center + Vector2(0, 39), 20)
	hud.text("Vô địch giải đấu PvE   ·   Tối đa %d mảnh" % hud.g.dungeons.tournament_reward(), center + Vector2(0, 72), 20)
	_draw_action(hud, origin, "Đổi %d mảnh" % domain.PRICE, "Đã đủ mảnh để học Lãnh địa")

func draw_detail(hud: CampusHUD, origin: Vector2) -> void:
	var g := hud.g
	var d := g.dungeons
	var domain := g.progress.domain
	var is_cup := tab == Tab.TOURNAMENT
	var center := origin + Vector2(634, 321)
	var index := d.bracket_for_level(maxi(domain.MIN_LEVEL, g.level)) if is_cup else selected
	var run := d.list[index]
	_draw_header(hud, origin, run.area, run.title + ("   ·   PvE" if is_cup else ""))
	var opponent := "Đối thủ  ·  " + run.boss if is_cup else "Hạ %s  ·  +%d điểm" % [run.boss, run.points]
	hud.text(opponent, center, 22, hud.IVORY)
	var reward := run.reward()
	if g.progress.at_level_cap:
		reward = "%d Yên  ·  %d Đá cường hóa  ·  %d Mảnh nguyền" % [run.yen, run.stones, run.shards]
	hud.shop.centered(reward, Rect2(origin + Vector2(355, 335), Vector2(556, 34)), 19, hud.GOLD)
	var left := int(domain.tournament_open()) if is_cup else g.progress.dungeon_runs_left(selected)
	var count := "Cấp %d   ·   %d %s trong %d phút   ·   Còn %d lượt hôm nay" % [
		g.level, run.fight.last_wave + 1, "trận" if is_cup else "ải", ceili(run.seconds / 60.0), left]
	hud.text(count, center + Vector2(0, 74), 20, hud.IVORY)
	var hint := "Mỗi ngày 1 lượt  ·  Trừ lượt ngay khi vào giải" if is_cup else "Trừ 1 lượt khi vào  ·  Gục hoặc hết giờ sẽ kết thúc trận"
	_draw_action(hud, origin, "Vào giải đấu" if is_cup else "Vào phó bản", hint)
	var amount := d.tournament_reward() if is_cup else domain.DUNGEON_SHARDS
	var note := "Vô địch giải đấu" if is_cup else "Thắng phó bản đơn"
	if domain.unlocked:
		note = HOW_TO_CAST
	elif not domain.eligible(g.progress):
		note += " nhận %d Mảnh Lãnh địa sau khi đạt cấp %d và nhận thưởng %s" % [amount, domain.MIN_LEVEL, domain.CHAPTER.to_upper()]
	elif domain.shards >= domain.PRICE:
		note = "Đã đủ %d mảnh   ·   Xem thẻ Lãnh địa" % domain.PRICE
	else:
		note += " nhận %d Mảnh Lãnh địa   ·   Xem thẻ Lãnh địa" % domain.payout(g.progress, amount)
	hud.shop.centered(note, Rect2(origin + Vector2(30, 542), Vector2(894, 31)), 18, hud.GOLD)

func exit_button(hud: CampusHUD) -> Rect2:
	return Rect2(Vector2(hud.size_ui().x * 0.5 + 72, 103), Vector2(180, 42))

func run_title(d: Dungeons) -> String:
	var secs := maxi(0, ceili(d.seconds_left))
	if d.over:
		var result := "Vô địch" if d.tournament else "Thành công"
		if not d.won: result = "Thất bại"
		return "%s   ·   Trở về sau %d giây" % [result, secs]
	return "%s %d/%d   ·   %02d:%02d" % ["Trận" if d.tournament else "Ải", d.wave, d.waves, floori(secs / 60.0), secs % 60]

func respawn_info(d: Dungeons) -> String:
	if not d.active or d.tournament or d.hunt or d.over or d.wave != d.waves: return ""
	return "Quái ải 1 hồi sinh %d lần  ·  HP +%d%%" % [d.returns, roundi((d.health_factor - 1.0) * 100.0)]

func draw_run(hud: CampusHUD) -> void:
	var d := hud.g.dungeons
	var exit := exit_button(hud)
	var banner := Rect2(exit.position - Vector2(324, 0), Vector2(316, 42))
	var heading := d.activities.headline(hud.g) if d.hunt else run_title(d)
	var info := d.activities.detail(hud.g) if d.hunt else respawn_info(d)
	var card := banner
	if not info.is_empty(): card.size.y += 30
	hud.paper(card, Color("24140ff0"), 10, hud.Look.TAN)
	hud.shop.centered(heading, banner, 20, hud.GOLD)
	if not info.is_empty():
		hud.shop.centered(info, Rect2(banner.position + Vector2(8, 35), Vector2(300, 30)), 18, hud.IVORY)
	var action := hud.g.guide.exit_label(hud.g)
	if not d.over and Time.get_ticks_msec() < confirm_until: action = "Xác nhận rời"
	hud.shop.button(exit, action, d.over)
