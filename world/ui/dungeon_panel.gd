extends RefCounted

const Zone := preload("res://world/zones/zone.gd")
const SIZE := Vector2(954, 578)
const CLOSE := Vector2(950, 2)
const ACTION := Rect2(503, 466, 260, 54)
const BANDS := preload("res://world/dungeons/dungeons.gd").BANDS
var visible := false
var selected := 0
var confirm_until := 0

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
	confirm_until = 0
	visible = true

func row(index: int) -> Rect2:
	return Rect2(30, 102 + 74 * index, 292, 66)

func click(hud: CampusHUD, point: Vector2) -> void:
	var local := point - (hud.size_ui() - SIZE) * 0.5
	if local.distance_to(CLOSE) < 28:
		visible = false
		return
	for i in BANDS.size():
		if row(i).has_point(local):
			selected = i
			return
	if ACTION.has_point(local):
		var g := hud.g
		if not g.dungeons.blocked(g, selected).is_empty(): return
		if g.dungeons.enter(g, selected): visible = false

func draw(hud: CampusHUD) -> void:
	var origin := (hud.size_ui() - SIZE) * 0.5
	hud.Look.window(hud, Rect2(origin, SIZE), "PHÓ BẢN", origin + CLOSE)
	hud.text("Ijichi Kiyotaka   ·   Điều phối", origin + Vector2(477, 76), 20, hud.IVORY)
	for i in BANDS.size():
		var box := row(i)
		box.position += origin
		var band: Vector2i = BANDS[i]
		hud.Look.card(hud, box, i == selected)
		var center := box.get_center()
		hud.text(Zone.REGION_TITLES[i + 1], center + Vector2(0, -3), 22)
		hud.text("Cấp %d–%d" % [band.x, band.y], center + Vector2(0, 21), 17, hud.GOLD)
	draw_detail(hud, origin)

func draw_detail(hud: CampusHUD, origin: Vector2) -> void:
	var g := hud.g
	var d := g.dungeons
	var box := Rect2(origin + Vector2(344, 102), Vector2(580, 436))
	hud.Look.panel(hud, box)
	var center := origin + Vector2(634, 321)
	var run := d.list[selected]
	var place := g.zones[run.area]
	var header := Rect2(box.position + Vector2(10, 10), Vector2(560, 130))
	var size := place.background.get_size()
	hud.draw_texture_rect_region(place.background, header, Rect2(0, 0, size.x, size.x * header.size.y / header.size.x))
	hud.draw_rect(header, Color("b2864f"), false, 2)
	hud.shop.centered(d.title(selected), Rect2(origin + Vector2(355, 248), Vector2(556, 42)), 29, hud.GOLD)
	hud.text("Boss  ·  " + d.boss(selected), center, 22, hud.IVORY)
	var reward: String = d.reward(selected)
	if g.progress.at_level_cap:
		reward = "%d Yên  ·  %d Đá cường hóa  ·  %d Mảnh nguyền" % [run.yen, run.stones, run.shards]
	hud.shop.centered(reward, Rect2(origin + Vector2(355, 335), Vector2(556, 34)), 19, hud.GOLD)
	var count := "Cấp %d   ·   %d đợt trong %d phút   ·   Còn %d lượt hôm nay" % [
		g.level, run.fight.last_wave + 1, ceili(run.seconds / 60.0), g.progress.dungeon_runs_left(selected)]
	hud.text(count, center + Vector2(0, 74), 20, hud.IVORY)
	var blocked: String = d.blocked(g, selected)
	var hint := blocked if not blocked.is_empty() else "Trừ 1 lượt khi vào  ·  Gục hoặc hết giờ sẽ kết thúc trận"
	hud.shop.centered(hint, Rect2(origin + Vector2(360, 413), Vector2(544, 38)), 18, hud.GOLD)
	hud.shop.button(Rect2(origin + ACTION.position, ACTION.size), "Vào phó bản", true, blocked.is_empty())

func exit_button(hud: CampusHUD) -> Rect2:
	return Rect2(Vector2(hud.size_ui().x * 0.5 + 72, 103), Vector2(180, 42))

func draw_run(hud: CampusHUD) -> void:
	var d := hud.g.dungeons
	var exit := exit_button(hud)
	var banner := Rect2(exit.position - Vector2(324, 0), Vector2(316, 42))
	hud.paper(banner, Color("24140ff0"), 10, hud.Look.TAN)
	var secs := maxi(0, ceili(d.seconds_left))
	var title := "Đợt %d/%d   ·   %02d:%02d" % [d.wave, d.waves, floori(secs / 60.0), secs % 60]
	if d.over:
		var result := "Thành công" if d.won else "Phó bản kết thúc"
		title = "%s   ·   Trở về sau %d giây" % [result, secs]
	hud.shop.centered(title, banner, 20, hud.GOLD)
	var action := "Xác nhận rời" if Time.get_ticks_msec() < confirm_until else "Rời phó bản"
	hud.shop.button(exit, "Trở về" if d.over else action, d.over)
