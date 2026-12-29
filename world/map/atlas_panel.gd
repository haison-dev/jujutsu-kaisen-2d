extends RefCounted

const Look := preload("res://world/ui/hud_look.gd")
const Zone := preload("res://world/zones/zone.gd")
const BODY := Rect2(-48, -8, 1010, 686)
const FOREST := Color("166756")
const RED := Color("96253b")
const LIME := Color("aeef56")

static func _text(view, layer: CanvasItem, caption: String, center: Vector2, pixels: int, color: Color, edge := 0) -> void:
	view.hud.text(caption, center + Vector2(0, pixels * 0.34), pixels, color, edge, layer)

static func _button(view, rect: Rect2, caption: String, active := false) -> void:
	if active:
		Look.plate(view, rect, 7, Color("ffe391"), Color("ee9c21"), Look.LIGHT)
	else:
		Look.plate(view, rect, 7, Color("704726"), Color("382012"), Look.TAN)
	_text(view, view, caption, rect.get_center(), 18, Look.INK if active else Look.LIGHT)

static func _pin(layer: CanvasItem, at: Vector2) -> void:
	Look.arrow(layer, at + Vector2(0, 12), 21, false, Look.INK)
	Look.arrow(layer, at + Vector2(0, 12), 16, false, Look.AMBER)
	Look.ring(layer, at - Vector2(0, 5), 14, Look.AMBER)
	Look.glyph(layer, Look.Glyph.PIN, at - Vector2(0, 5), 19)

static func _badge(view, layer: CanvasItem, at: Vector2, is_boss: bool, live := false) -> void:
	var box := Rect2(at - Vector2(24, 12), Vector2(48, 24))
	Look.plate(layer, box, 5, Color("dc5050") if is_boss else Color("249a74"), RED if is_boss else FOREST, Look.CREAM, 1.4)
	_text(view, layer, "BOSS" if is_boss else "NPC", at, 15, Color.WHITE, 3)
	if live:
		layer.draw_circle(box.end, 6, Look.INK)
		layer.draw_circle(box.end, 4, LIME)

static func _quest(view, layer: CanvasItem, at: Vector2, report: bool) -> void:
	Look.ring(layer, at, 14, LIME if report else Color("ffba30"))
	_text(view, layer, "?" if report else "!", at, 21, Look.INK)

static func draw_site(view, pos: Vector2, area: int, target: int, focus: bool) -> void:
	var art: Control = view.art
	var here: bool = area == view.g.map_index
	var size := 10.0 if here or focus else 7.0
	var fill := Look.AMBER if here else (Color("b7ada0") if view.g.zone_locked(area) else LIME)
	art.draw_circle(pos, size + 2, Look.INK, true, -1, true)
	art.draw_circle(pos, size, fill, true, -1, true)
	art.draw_circle(pos + Vector2(-1, -1), size * 0.48, Look.LIGHT, true, -1, true)
	if here: _pin(art, pos + Vector2(0, -38))
	var badge := pos + Vector2(47, -20)
	if area in view.regions.bosses: _badge(view, art, badge, true, view.regions.live_boss(view.g, area))
	elif area in view.regions.residents: _badge(view, art, badge, false)
	if area == target:
		var spot := pos + Vector2(-43, -23)
		if view.regions.needs_level(view.g):
			Look.ring(art, spot, 15, Color("ddd2c1"))
			_text(view, art, str(view.g.progress.story.current.min_level), spot, 16, Look.INK)
		else:
			_quest(view, art, spot, view.g.progress.story.step == view.g.Story.Step.REPORT)
	var jobs: PackedStringArray = view.regions.side_jobs(view.g, area)
	if not jobs.is_empty():
		var point := pos + Vector2(-73, -54)
		var title := jobs[0]
		if jobs.size() > 1: title += " +1"
		Look.plate(art, Rect2(point - Vector2(50,12), Vector2(100,24)), 5, Color("435ba1"), Color("202f64"), Look.CREAM, 1.4)
		_text(view, art, title, point, 15, Color.WHITE, 2)

static func _header(view) -> void:
	var regions = view.regions
	var band := Rect2(BODY.position, Vector2(BODY.size.x, 58))
	Look.shaded(view, Look.corners(band), Color("543722"), Color("26140d"))
	view.draw_line(Vector2(-48, 50), Vector2(962, 50), Look.TAN, 2)
	view.draw_rect(Rect2(-50, -12, 1014, 6), Look.CREAM)
	var title := PackedVector2Array([Vector2(-54,-13), Vector2(192,-13), Vector2(148,51), Vector2(-54,51)])
	Look.outline(view, title, Look.INK, 6)
	Look.shaded(view, title, Look.LIGHT, Color("dda044"))
	view.draw_line(Vector2(179,-10), Vector2(139,48), Look.LIGHT, 3, true)
	_text(view, view, "BẢN ĐỒ", Vector2(53,19), 29, Color.WHITE, 8)
	_pin(view, Vector2(217, 22))
	_text(view, view, "Vị trí", Vector2(261,22), 18, Look.LIGHT)
	_badge(view, view, Vector2(340,22), false)
	_badge(view, view, Vector2(412,22), true)
	_quest(view, view, Vector2(486,22), false)
	_text(view, view, "Nhiệm vụ", Vector2(554,22), 18, Look.LIGHT)
	_quest(view, view, Vector2(653,22), true)
	_text(view, view, "Trả nhiệm vụ", Vector2(734,22), 18, Look.LIGHT)
	Look.cross(view, regions.CLOSE)
	var heading := "BẢY VÙNG"
	if not regions.overview:
		var levels: Vector2i = Zone.REGION_LEVELS[regions.selected]
		heading = "%s    ·    Cấp %d–%d" % [Zone.REGION_TITLES[regions.selected], levels.x, levels.y]
	Look.plate(view, Rect2(38,68,321,48), 13, Color("712437"), Color("381620"), Look.AMBER)
	_text(view, view, heading, Vector2(198,92), 21, Look.LIGHT, 3)
	_button(view, regions.LOCAL, "Khu hiện tại")
	_button(view, view.CAMPUS, "Lộ trình")
	_button(view, regions.LOCATE, "Vị trí của tôi", not regions.overview)
	_button(view, regions.TAB, "Bảy vùng", regions.overview)

static func _tabs(view) -> void:
	var regions = view.regions
	var goal: int = regions.chapter_target(view.g)
	for i in Zone.REGION_TITLES.size():
		var active: bool = regions.selected == i
		var rect: Rect2 = regions.tab_rect(i)
		var shape := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end - Vector2(20,0), Vector2(rect.position.x, rect.end.y)])
		Look.outline(view, shape, Look.INK, 5)
		Look.shaded(view, shape, Color("ffbf43") if active else Color("553321"), Color("db7017") if active else Color("21120d"))
		view.draw_line(shape[1], shape[2], Look.LIGHT if active else Look.AMBER, 4, true)
		view.draw_line(shape[0], shape[1], Look.LIGHT if active else Look.TAN, 2, true)
		var mid := rect.get_center() - Vector2(10, 0)
		var levels: Vector2i = Zone.REGION_LEVELS[i]
		_text(view, view, Zone.REGION_TITLES[i], mid - Vector2(0,10), 19, Color.WHITE, 4)
		_text(view, view, "Cấp %d–%d" % [levels.x, levels.y], mid + Vector2(0,12), 15, Look.INK if active else Look.CREAM)
		if i == view.g.zone.region: _pin(view, rect.position + Vector2(23, 30))
		if goal >= 0 and i == view.g.zones[goal].region:
			_quest(view, view, rect.end - Vector2(37,30), view.g.progress.story.step == view.g.Story.Step.REPORT)

static func _slider(view) -> void:
	var regions = view.regions
	var rect: Rect2 = regions.TRACK
	var ratio: float = (view.zoom - 1.0) / (view.WORLD_MAX_ZOOM - 1.0)
	var x := rect.get_center().x
	var thumb := Vector2(x, rect.end.y - ratio * rect.size.y)
	var bar := Rect2(x - 4, rect.position.y, 8, rect.size.y)
	view.draw_rect(bar.grow(2), Look.TAN)
	view.draw_rect(bar, Look.DISC)
	view.draw_rect(Rect2(thumb - Vector2(4,0), Vector2(8, ratio * rect.size.y)), Look.AMBER)
	for i in 5:
		var tick := Vector2(x-17, rect.position.y + i * rect.size.y * 0.25)
		view.draw_line(tick, tick + Vector2(8,0), Look.CREAM, 2)
	Look.ring(view, thumb, 14, Look.AMBER)
	Look.ring(view, regions.PLUS, 21)
	Look.ring(view, regions.MINUS, 21)
	_text(view, view, "+", regions.PLUS, 25, Look.LIGHT)
	_text(view, view, "−", regions.MINUS, 25, Look.LIGHT)
	_text(view, view, "%d%%" % roundi(view.zoom * 100), Vector2(x,575), 16, Look.LIGHT)

static func _preview(view) -> void:
	var regions = view.regions
	var area: int = regions.preview_area(view)
	var zone: Zone = view.g.zones[area]
	var picture := Rect2(38, 598, 110, 65)
	view.draw_rect(picture.grow(2), Look.TAN)
	view.draw_texture_rect(zone.background, picture, false)
	var title := zone.title
	if area == view.g.map_index: title += "    ·    Bạn đang ở đây"
	var status: String = view.route_requirement(area)
	var second_line := ""
	var locked := not status.is_empty()
	if regions.overview:
		status = "Chọn một đảo hoặc bấm tên vùng bên phải"
	elif status.is_empty():
		if area == regions.chapter_target(view.g) and regions.needs_level(view.g):
			status = "Đạt cấp %d để nhận nhiệm vụ" % view.g.progress.story.current.min_level
		elif area in regions.residents:
			var names: PackedStringArray = regions.residents[area]
			status = "NPC    ·    " + "  •  ".join(names)
			if view.hud.font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 540:
				var split := ceili(names.size() * 0.5)
				status = "NPC    ·    " + "  •  ".join(names.slice(0, split))
				second_line = "  •  ".join(names.slice(split))
		elif area in regions.bosses:
			var replay: bool = view.g.progress.story.completed(area) and view.g.progress.story.fight_at(area) == null
			var kind := "Đấu lại" if replay else "Boss"
			if area == view.g.Story.JOGO: kind = "Mô phỏng"
			if zone.encounter and zone.encounter.individual_respawn and not zone.is_side_area:
				kind = "Bãi săn cấp %d    ·    %s" % [zone.encounter.mob_level, kind]
			if view.g.dungeons.active: kind = "Giải đấu" if view.g.dungeons.tournament else "Phó bản"
			if regions.live_boss(view.g, area): kind = "Đang xuất hiện"
			status = kind + "    ·    " + regions.bosses[area]
			var hunt = view.g.progress.sukuna
			if area == hunt.AREA and regions.bosses[area] == view.g.encounters.sukuna.boss_name and hunt.seconds_left() > 0:
				status = hunt.label()
		elif zone.is_haven: status = "Khu an toàn    ·    Dịch vụ"
		elif zone.encounter and zone.encounter.individual_respawn: status = "Bãi săn    ·    Quái cấp %d" % zone.encounter.mob_level
		else: status = "Khu nhiệm vụ"
	var jobs: PackedStringArray = regions.side_jobs(view.g, area)
	if not regions.overview and not jobs.is_empty(): title += "    ·    " + "   /   ".join(jobs)
	elif not locked and not regions.overview and area != view.g.map_index: title += "    ·    Bấm mốc để đi"
	var two_rows := not second_line.is_empty()
	view.hud.text(title, Vector2(431, 611 if two_rows else 618), 19, Look.LIGHT, 2, view)
	view.hud.text(status, Vector2(431, 635 if two_rows else 646), 17, Look.CREAM, 0, view)
	if two_rows: view.hud.text(second_line, Vector2(431, 657), 17, Look.CREAM, 0, view)
	if regions.chapter_target(view.g) >= 0:
		_button(view, regions.CHAPTER, "Tìm nhiệm vụ", true)
	else:
		_text(view, view, "M / Esc   ·   Đóng", regions.CHAPTER.get_center(), 17, Look.CREAM)

static func draw(view) -> void:
	Look.panel(view, BODY)
	view.draw_rect(BODY, Look.TAN, false, 2)
	_header(view)
	_tabs(view)
	view.draw_rect(view.AREA.grow(4), Look.INK)
	view.draw_rect(view.AREA.grow(2), Look.CREAM)
	if not view.regions.overview: _slider(view)
	_preview(view)
