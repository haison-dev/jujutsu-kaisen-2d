extends RefCounted

const Zone := preload("res://world/zones/zone.gd")
const SIZE := Vector2(954, 578)
const CLOSE := Vector2(950, 2)
const ACTION := Rect2(503, 466, 260, 54)
const BANDS := preload("res://world/dungeons/dungeons.gd").BANDS
enum Tab { DUNGEON, TOURNAMENT, DOMAIN }
const TABS := ["Phó bản đơn", "Giải đấu sức mạnh", "Lãnh địa"]
const HOW_TO_CAST := "Khi chiến đấu, bấm nút Lãnh địa hoặc nhấn F2."
var tab := Tab.DUNGEON
var visible := false
var selected := 0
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
	_has_save_error = false
	confirm_until = 0
	visible = true

func tab_rect(index: int) -> Rect2:
	return Rect2(30 + 301 * index, 52, 292, 39)

func row(index: int) -> Rect2:
	return Rect2(30, 102 + 74 * index, 292, 66)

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
			_has_save_error = false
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

func _blocked(stage: CampusGame) -> String:
	if not stage.in_npc_range(stage.Npc.COORDINATOR): return "Hãy đến gần bảng điều phối"
	if tab == Tab.DUNGEON: return stage.dungeons.blocked(stage, selected)
	if tab == Tab.TOURNAMENT: return stage.dungeons.tournament_blocked(stage)
	return stage.progress.domain.exchange_blocked(stage.progress)

func draw(hud: CampusHUD) -> void:
	var origin := (hud.size_ui() - SIZE) * 0.5
	hud.Look.window(hud, Rect2(origin, SIZE), "ĐIỀU PHỐI", origin + CLOSE)
	_draw_tabs(hud, origin)
	if tab == Tab.DUNGEON:
		_draw_bands(hud, origin)
	else:
		_draw_progress(hud, origin)
	hud.Look.panel(hud, Rect2(origin + Vector2(344, 102), Vector2(580, 436)))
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
	if domain.unlocked: balance = "Đã học   ·   " + domain.title(hud.g.progress)
	hud.shop.centered(balance, Rect2(origin + Vector2(621, 3), Vector2(290, 39)), 20, hud.GOLD)
	for i in TABS.size():
		var box := tab_rect(i)
		box.position += origin
		hud.Look.filter(hud, box, TABS[i], i == tab)
		if i == Tab.DOMAIN and tab != i and domain.exchange_blocked(hud.g.progress).is_empty():
			hud.Look.dot(hud, box.end - Vector2(19, 20))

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

func _draw_exchange(hud: CampusHUD, origin: Vector2) -> void:
	var progress := hud.g.progress
	var domain := progress.domain
	var chapter := progress.story.chapters[progress.story.index_of(domain.CHAPTER)]
	var skill := domain.title(progress)
	_draw_header(hud, origin, chapter.area, skill if not skill.is_empty() else "Mảnh Lãnh địa")
	if hud.g.megumi: hud.draw_seal(origin + Vector2(634, 177), 48)
	var center := origin + Vector2(634, 321)
	if domain.unlocked and hud.g.megumi:
		var farm := hud.g.megumi
		hud.Look.check(hud, center + Vector2(0, 1), 30)
		hud.text(HOW_TO_CAST, center + Vector2(0, 48), 21, hud.IVORY)
		var stats := "%d chú lực   ·   %d giây   ·   %d nhịp sát thương   ·   Hồi %d giây" % [
			farm.DOMAIN_COST, farm.DOMAIN_DURATION, farm.DOMAIN_BEATS.size(), farm.DOMAIN_COOLDOWN]
		hud.shop.centered(stats, Rect2(origin + Vector2(358, 384), Vector2(552, 38)), 19, hud.GOLD)
		hud.text("Auto dùng khi gặp boss hoặc ít nhất %d địch ở gần." % farm.DOMAIN_CROWD, center + Vector2(0, 122), 18)
		hud.shop.button(Rect2(origin + ACTION.position, ACTION.size), "Đã học", true, false)
		return
	var rules := "Đổi %d mảnh để học kỹ năng vĩnh viễn" % domain.PRICE
	if skill.is_empty(): rules = "Hiện chỉ Megumi có thể đổi kỹ năng."
	hud.text(rules, center, 22, hud.IVORY)
	hud.text("Thắng phó bản đơn   ·   Tối đa %d mảnh" % domain.DUNGEON_SHARDS, center + Vector2(0, 39), 20)
	hud.text("Vô địch giải đấu PvE   ·   Tối đa %d mảnh" % hud.g.dungeons.tournament_reward(), center + Vector2(0, 72), 20)
	_draw_action(hud, origin, "Đổi %d mảnh" % domain.PRICE, "Đã đủ mảnh để học " + skill)
	var note := "Bạn có thể tích mảnh cho lớp này." if skill.is_empty() else "Mảnh từ hai hoạt động được cộng chung."
	if domain.eligible(progress) and domain.shards < domain.PRICE:
		note += "   ·   Còn thiếu %d mảnh" % (domain.PRICE - domain.shards)
	hud.shop.centered(note, Rect2(origin + Vector2(30, 542), Vector2(894, 31)), 18, hud.GOLD)

func draw_detail(hud: CampusHUD, origin: Vector2) -> void:
	var g := hud.g
	var d := g.dungeons
	var domain := g.progress.domain
	var is_cup := tab == Tab.TOURNAMENT
	var center := origin + Vector2(634, 321)
	var index := d.bracket_for_level(maxi(domain.MIN_LEVEL, g.level)) if is_cup else selected
	var run := d.list[index]
	_draw_header(hud, origin, run.area, run.title + ("   ·   PvE" if is_cup else ""))
	hud.text(("Đối thủ  ·  " if is_cup else "Boss  ·  ") + run.boss, center, 22, hud.IVORY)
	var reward := run.reward()
	if g.progress.at_level_cap:
		reward = "%d Yên  ·  %d Đá cường hóa  ·  %d Mảnh nguyền" % [run.yen, run.stones, run.shards]
	hud.shop.centered(reward, Rect2(origin + Vector2(355, 335), Vector2(556, 34)), 19, hud.GOLD)
	var left := int(domain.tournament_open()) if is_cup else g.progress.dungeon_runs_left(selected)
	var count := "Cấp %d   ·   %d %s trong %d phút   ·   Còn %d lượt hôm nay" % [
		g.level, run.fight.last_wave + 1, "trận" if is_cup else "đợt", ceili(run.seconds / 60.0), left]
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

func draw_run(hud: CampusHUD) -> void:
	var d := hud.g.dungeons
	var exit := exit_button(hud)
	var banner := Rect2(exit.position - Vector2(324, 0), Vector2(316, 42))
	hud.paper(banner, Color("24140ff0"), 10, hud.Look.TAN)
	var secs := maxi(0, ceili(d.seconds_left))
	var title := "%s %d/%d   ·   %02d:%02d" % ["Trận" if d.tournament else "Đợt", d.wave, d.waves, floori(secs / 60.0), secs % 60]
	if d.over:
		var result := "Vô địch" if d.tournament else "Thành công"
		if not d.won: result = "Thất bại"
		title = "%s   ·   Trở về sau %d giây" % [result, secs]
	hud.shop.centered(title, banner, 20, hud.GOLD)
	var action := "Rời giải đấu" if d.tournament else "Rời phó bản"
	if Time.get_ticks_msec() < confirm_until: action = "Xác nhận rời"
	hud.shop.button(exit, "Trở về" if d.over else action, d.over)
