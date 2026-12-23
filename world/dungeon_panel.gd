extends RefCounted

const BANDS: Array[Vector2i] = [Vector2i(20, 29), Vector2i(30, 39), Vector2i(40, 49)]
const SIZE := Vector2(746, 426)
const CLOSE := Vector2(706, 38)
var visible := false
var selected := 0

func band_for_level(level: int) -> int:
	for i in BANDS.size():
		if level >= BANDS[i].x and level <= BANDS[i].y: return i
	return -1

func open(level: int) -> void:
	selected = band_for_level(clampi(level, BANDS.front().x, BANDS.back().y))
	visible = true

func row(index: int) -> Rect2:
	return Rect2(28, 112 + 78 * index, 232, 66)

func click(hud: CampusHUD, point: Vector2) -> void:
	var local := point - (hud.size_ui() - SIZE) * 0.5
	if local.distance_to(CLOSE) < 28:
		visible = false
		return
	for i in BANDS.size():
		if row(i).has_point(local): selected = i

func draw(hud: CampusHUD) -> void:
	var origin := (hud.size_ui() - SIZE) * 0.5
	hud.draw_rect(Rect2(Vector2.ZERO, hud.size_ui()), Color("100914a8"))
	hud.paper(Rect2(origin, SIZE), Color("341c27"), 16)
	hud.text("PHÓ BẢN", origin + Vector2(373, 46), 28, hud.GOLD)
	hud.text("Ijichi Kiyotaka   ·   Điều phối", origin + Vector2(373, 79), 18, hud.IVORY)
	hud.draw_circle(origin + CLOSE, 19, Color("832d38"))
	hud.text("×", origin + CLOSE + Vector2(0, 8), 26, hud.IVORY, 0)
	var level := hud.g.level
	for i in BANDS.size():
		var box := row(i)
		box.position += origin
		var band := BANDS[i]
		hud.paper(box, Color("863b36") if i == selected else Color("241822"), 8, hud.GOLD if i == selected else hud.COPPER)
		hud.text("Cấp %d–%d" % [band.x, band.y], box.get_center() + Vector2(0, 7), 21)
	var band := BANDS[selected]
	var status := "Đủ cấp"
	if level < band.x: status = "Cần thêm %d cấp" % (band.x - level)
	elif level > band.y: status = "Đã vượt giới hạn cấp"
	hud.paper(Rect2(origin + Vector2(278,112), Vector2(440,222)), Color("221823"), 9, hud.COPPER)
	var center := origin + Vector2(498, 157)
	hud.text("Cấp %d–%d   ·   %s" % [band.x, band.y, status], center, 20, hud.GOLD)
	hud.text("Chưa mở phó bản", center + Vector2(0,65), 25)
	hud.text("Phần thưởng chưa công bố", center + Vector2(0,111), 18, hud.IVORY)
	hud.text("Cấp hiện tại  %d     ·     Chọn một nhóm cấp để xem điều kiện" % level, origin + Vector2(373,386), 18, hud.IVORY)
