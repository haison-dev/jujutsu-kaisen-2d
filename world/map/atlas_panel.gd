extends RefCounted

const Look := preload("res://world/ui/hud_look.gd")
const Zone := preload("res://world/zones/zone.gd")
const BODY := Rect2(-48, -8, 1010, 686)
const LIME := Color("aeef56")
enum Site { NPC, FARM, BOSS, WORLD_BOSS }
const SITE_TITLES := ["NPC", "Bãi quái", "Boss", "Boss thế giới"]
const SITE_WIDTHS := [48.0, 84.0, 52.0, 104.0]
const SITE_LIGHT := [Color("249a74"), Color("da8e24"), Color("dc5050"), Color("a75dd7")]
const SITE_DARK := [Color("166756"), Color("995015"), Color("96253b"), Color("572b8d")]

static func _text(view, layer: CanvasItem, caption: String, center: Vector2, pixels: int, color: Color, edge := 0) -> void:
	view.hud.text(caption, center + Vector2(0, pixels * 0.34), pixels, color, edge, layer)

static func fitted_size(view, caption: String, width: float, pixels: int) -> int:
	while pixels > 12 and view.hud.font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > width:
		pixels -= 1
	return pixels

static func _button(view, rect: Rect2, caption: String, active := false) -> void:
	if active:
		Look.plate(view, rect, 7, Color("ffe391"), Color("ee9c21"), Look.LIGHT)
	else:
		Look.plate(view, rect, 7, Color("704726"), Color("382012"), Look.TAN)
	_text(view, view, caption, rect.get_center(), fitted_size(view, caption, rect.size.x - 20, 18), Look.INK if active else Look.LIGHT)

static func _pin(layer: CanvasItem, at: Vector2) -> void:
	Look.arrow(layer, at + Vector2(0, 12), 21, false, Look.INK)
	Look.arrow(layer, at + Vector2(0, 12), 16, false, Look.AMBER)
	Look.ring(layer, at - Vector2(0, 5), 14, Look.AMBER)
	Look.glyph(layer, Look.Glyph.PIN, at - Vector2(0, 5), 19)

static func _badge(view, layer: CanvasItem, left: Vector2, kind: Site, level := 0, live := false) -> void:
	var size := Vector2(SITE_WIDTHS[kind], 24)
	var box := Rect2(left - Vector2(0, size.y * 0.5), size)
	var title: String = "Quái cấp %d" % level if level > 0 else SITE_TITLES[kind]
	var rim := Look.AMBER if kind == Site.WORLD_BOSS else Look.CREAM
	Look.plate(layer, box, 5, SITE_LIGHT[kind], SITE_DARK[kind], rim, 1.4)
	_text(view, layer, title, box.get_center(), 15, Color.WHITE, 3)
	if live:
		var dot := Vector2(box.end.x, box.position.y)
		layer.draw_circle(dot, 6, Look.INK)
		layer.draw_circle(dot, 4, LIME)

static func _quest(view, layer: CanvasItem, at: Vector2, report: bool) -> void:
	Look.ring(layer, at, 14, LIME if report else Color("ffba30"))
	_text(view, layer, "?" if report else "!", at, 21, Look.INK)

static func _site_badges(view, area: int, caption: Rect2) -> void:
	var regions = view.regions
	var has_boss: bool = area in regions.bosses
	var has_service_or_farm: bool = area in regions.residents or area in regions.farm_levels
	if not has_service_or_farm and not has_boss: return
	var kind := Site.FARM if area in regions.farm_levels else Site.NPC
	var boss := Site.WORLD_BOSS if area == regions.world_boss_area else Site.BOSS
	var width: float = SITE_WIDTHS[kind] if has_service_or_farm else 0.0
	if has_boss: width += SITE_WIDTHS[boss] + (6.0 if has_service_or_farm else 0.0)
	var left := Vector2(caption.get_center().x - width * 0.5, caption.end.y + 16)
	# Leave the downhill bend to the right of the detention wing clear.
	if area == view.g.DETENTION_WING: left.x -= 18
	if has_service_or_farm:
		_badge(view, view.art, left, kind, regions.farm_levels.get(area, 0))
		left.x += SITE_WIDTHS[kind] + 6.0
	if has_boss:
		_badge(view, view.art, left, boss, 0, regions.live_boss(view.g, area))

static func draw_site(view, pos: Vector2, area: int, target: int, focus: bool) -> void:
	var art: Control = view.art
	var here: bool = area == view.g.map_index
	var size := 10.0 if here or focus else 7.0
	var fill := Look.AMBER if here else (Color("b7ada0") if view.g.zone_locked(area) else LIME)
	art.draw_circle(pos, size + 2, Look.INK, true, -1, true)
	art.draw_circle(pos, size, fill, true, -1, true)
	art.draw_circle(pos + Vector2(-1, -1), size * 0.48, Look.LIGHT, true, -1, true)
	if here: _pin(art, pos + Vector2(0, -38))
	var caption: Rect2 = view.regions.caption(view, area)
	view.draw_destination(art, caption, area)
	_site_badges(view, area, caption)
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
	if not view.world:
		_local_legend(view)
	elif regions.active and not regions.overview:
		_pin(view, Vector2(207, 22))
		_text(view, view, "Vị trí", Vector2(248,22), 17, Look.LIGHT)
		_badge(view, view, Vector2(283,22), Site.NPC)
		_badge(view, view, Vector2(343,22), Site.FARM)
		_badge(view, view, Vector2(439,22), Site.BOSS)
		_badge(view, view, Vector2(503,22), Site.WORLD_BOSS)
		_quest(view, view, Vector2(639,22), false)
		_text(view, view, "Nhiệm vụ", Vector2(695,22), 17, Look.LIGHT)
		_quest(view, view, Vector2(761,22), true)
		_text(view, view, "Trả nhiệm vụ", Vector2(833,22), 17, Look.LIGHT)
	Look.cross(view, regions.CLOSE)
	var heading := "BẢY VÙNG"
	if not view.world:
		heading = view.g.zone.title
		if not view.g.zone.is_side_area and not view.g.dungeons.active:
			heading += "   ·   Khu %d" % (view.g.map_index + 1)
	elif view.is_route:
		heading = "LỘ TRÌNH"
	elif not regions.overview:
		var levels: Vector2i = Zone.REGION_LEVELS[regions.selected]
		heading = "%s    ·    Cấp %d–%d" % [Zone.REGION_TITLES[regions.selected], levels.x, levels.y]
	Look.plate(view, Rect2(38,68,321,48), 13, Color("712437"), Color("381620"), Look.AMBER)
	_text(view, view, heading, Vector2(198,92), fitted_size(view, heading, 284, 21), Look.LIGHT, 3)
	if view.is_route:
		_button(view, view.OVERVIEW, "Toàn cảnh", view.zoom == 1.0)
		_button(view, view.CAMPUS, Zone.REGION_TITLES[Zone.Region.TOKYO], view.zoom == view.CAMPUS_ZOOM)
		_button(view, view.EAST, Zone.REGION_TITLES[Zone.Region.KAWASAKI])
		_button(view, view.ROUTE_LOCAL, "Khu hiện tại")
	else:
		_button(view, view.TABS[0], "Khu hiện tại", not view.world)
		_button(view, view.CAMPUS, "Lộ trình")
		_button(view, view.TABS[1], "Vị trí của tôi" if view.world else "Thế giới", view.world and not regions.overview)
	_button(view, regions.TAB, "Bảy vùng", regions.overview)

static func _local_legend(view) -> void:
	var step := minf(147.0, 684.0 / view.symbols.size())
	var x := 210.0
	for kind: int in view.symbols:
		var title: String = view.MARK_NAMES[kind]
		var pixels := fitted_size(view, title, step - 38, 18)
		var width: float = view.hud.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x
		view.mark(view, Vector2(x, 22), kind, 9)
		_text(view, view, title, Vector2(x + 19 + width * 0.5, 22), pixels, Look.LIGHT)
		x += step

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
		if regions.overview: continue
		if i == view.g.zone.region: _pin(view, rect.position + Vector2(23, 30))
		if goal >= 0 and i == view.g.zones[goal].region:
			_quest(view, view, rect.end - Vector2(37,30), view.g.progress.story.step == view.g.Story.Step.REPORT)

static func _slider(view) -> void:
	var regions = view.regions
	var rect: Rect2 = regions.TRACK
	var ratio: float = (view.zoom - 1.0) / (view.max_zoom - 1.0)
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

static func _thumbnail(view, zone: Zone) -> void:
	var picture := Rect2(38, 598, 110, 65)
	view.draw_rect(picture.grow(2), Look.TAN)
	view.draw_texture_rect(zone.background, picture, false)

static func _local_preview(view) -> void:
	_thumbnail(view, view.g.zone)
	var player: Vector2 = view.g.hero.position
	view.hud.text("X %d   Y %d" % [player.x, player.y], Vector2(233, 618), 18, Look.LIGHT, 2, view)
	view.hud.text("Bấm để di chuyển", Vector2(233, 646), 17, Look.CREAM, 0, view)
	for i: int in view.link_indices():
		_button(view, view.link(i), view.action_label(i), i == 0)

static func _preview(view) -> void:
	var regions = view.regions
	if regions.chapter_target(view.g) >= 0:
		_button(view, regions.CHAPTER, "Tìm nhiệm vụ", true)
	else:
		_text(view, view, "M / Esc   ·   Đóng", regions.CHAPTER.get_center(), 17, Look.CREAM)
	if regions.overview: return
	var area: int = regions.preview_area(view)
	var zone: Zone = view.g.zones[area]
	_thumbnail(view, zone)
	var title := zone.title
	if area == view.g.map_index: title += "    ·    Bạn đang ở đây"
	var status: String = view.route_requirement(area)
	var second_line := ""
	var locked := not status.is_empty()
	if not locked:
		if area == view.g.map_index and view.g.dungeons.hunt:
			var run = view.g.dungeons
			status = run.current().title + "    ·    " + run.activities.headline(view.g)
		elif area == regions.chapter_target(view.g) and regions.needs_level(view.g):
			status = "Đạt cấp %d để nhận nhiệm vụ" % view.g.progress.story.current.min_level
			var farm: Zone = view.g.zones[view.g.guide.farm_area(view.g)]
			if farm.encounter and absi(farm.encounter.mob_level - view.g.level) <= view.g.progress.GROWTH.LEVEL_RANGE:
				status += "    ·    Săn ở " + farm.title
		elif area in regions.residents:
			var names: PackedStringArray = regions.residents[area]
			status = "NPC    ·    " + "  •  ".join(names)
			if view.hud.font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 540:
				var split := ceili(names.size() * 0.5)
				status = "NPC    ·    " + "  •  ".join(names.slice(0, split))
				second_line = "  •  ".join(names.slice(split))
		elif area == regions.world_boss_area:
			var hunt = view.g.progress.sukuna
			status = "Boss thế giới    ·    " + (hunt.label() if hunt.seconds_left() > 0 else regions.bosses[area])
			if regions.live_boss(view.g, area): status += "    ·    Đang xuất hiện"
		elif area in regions.bosses:
			var replay: bool = view.g.progress.story.completed(area) and view.g.progress.story.fight_at(area) == null
			var kind := "Đấu lại" if replay else "Boss"
			if area == view.g.Story.JOGO: kind = "Mô phỏng"
			if area in regions.farm_levels: kind = "Bãi săn cấp %d    ·    %s" % [regions.farm_levels[area], kind]
			if view.g.dungeons.active: kind = "Giải đấu" if view.g.dungeons.tournament else "Phó bản"
			if regions.live_boss(view.g, area): kind = "Đang xuất hiện"
			status = kind + "    ·    " + regions.bosses[area]
		elif zone.is_haven: status = "Khu an toàn    ·    Dịch vụ"
		elif area in regions.farm_levels: status = "Bãi săn    ·    Quái cấp %d" % regions.farm_levels[area]
		else: status = "Khu nhiệm vụ"
	var jobs: PackedStringArray = regions.side_jobs(view.g, area)
	var action: String = regions.chapter_action(view.g, area)
	if not action.is_empty(): jobs.insert(0, action)
	if not jobs.is_empty(): title += "    ·    " + "   /   ".join(jobs)
	elif not locked and area != view.g.map_index:
		if view.g.dungeons.active: title += "    ·    " + view.g.guide.exit_label(view.g) + " để chuyển khu"
		else: title += "    ·    Bấm mốc để đi"
	var two_rows := not second_line.is_empty()
	view.hud.text(title, Vector2(431, 611 if two_rows else 618), fitted_size(view, title, 540, 19), Look.LIGHT, 2, view)
	view.hud.text(status, Vector2(431, 635 if two_rows else 646), fitted_size(view, status, 540, 17), Look.CREAM, 0, view)
	if two_rows: view.hud.text(second_line, Vector2(431, 657), 17, Look.CREAM, 0, view)

static func _route_tabs(view) -> void:
	for region: int in view.ROUTE_REGIONS:
		var box: Rect2 = view.region_header(region)
		var levels: Vector2i = Zone.REGION_LEVELS[region]
		var title := "%s   ·   Cấp %d–%d" % [Zone.REGION_TITLES[region], levels.x, levels.y]
		Look.plate(view, box, 8, Color("712437"), Color("381620"), Look.AMBER)
		_text(view, view, title, box.get_center(), 17, Look.LIGHT)
	for i: int in view.world_areas:
		var active: bool = view.hovered == i or view.selected_stop == i or view.g.map_index == i
		_button(view, view.link(i).grow(-3), view.zone_title(i), active)

static func _route_preview(view) -> void:
	var index: int = view.selected_stop if view.selected_stop > 0 else view.hovered_stop
	if index <= 0:
		_text(view, view, "Chọn mốc để xem đường đi   ·   Cuộn để thu phóng   ·   M / Esc đóng", Vector2(485, 630), 17, Look.CREAM)
		return
	var target: int = view.g.zone.destination if index == view.g.map_index else index
	var destination: Zone = view.g.zones[target]
	_thumbnail(view, destination)
	var caption: String = view.g.zones[index].stop_name + "   →   " + destination.title
	var requirement: String = view.route_requirement(target)
	var action := "Đi tiếp"
	if not requirement.is_empty():
		action = "Chưa mở"
	elif target == view.g.progress.story.current.area and view.g.progress.story.step == view.g.Story.Step.REPORT:
		action = "Trả nhiệm vụ"
	view.hud.text(caption, Vector2(431, 618), fitted_size(view, caption, 540, 19), Look.LIGHT, 2, view)
	var note := requirement if not requirement.is_empty() else "Bấm vào mốc để chọn đường đi"
	view.hud.text(note, Vector2(431, 646), fitted_size(view, note, 540, 17), Look.CREAM, 0, view)
	if view.selected_stop > 0: _button(view, view.CONTINUE_BUTTON, action, requirement.is_empty())

static func draw(view) -> void:
	Look.panel(view, BODY)
	view.draw_rect(BODY, Look.TAN, false, 2)
	_header(view)
	if view.is_route: _route_tabs(view)
	else: _tabs(view)
	view.draw_rect(view.AREA.grow(4), Look.INK)
	view.draw_rect(view.AREA.grow(2), Look.CREAM)
	if not view.regions.overview: _slider(view)
	if not view.world: _local_preview(view)
	elif view.is_route: _route_preview(view)
	else: _preview(view)
