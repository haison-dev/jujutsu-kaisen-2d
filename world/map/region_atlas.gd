extends RefCounted

# The seven islands are painted in two rows. Centers are in local map pixels.
const Zone := preload("res://world/zones/zone.gd")
const SEA := preload("res://world/regions/atlas.png")
const Trail := preload("res://world/map/trail.gd")
const TAB := Rect2(796, 75, 137, 36)
const CHAPTER := Rect2(46, 590, 228, 38)
const ISLANDS := [
	Vector2(118, 108), Vector2(333, 108), Vector2(553, 108), Vector2(772, 108),
	Vector2(739, 318), Vector2(443, 318), Vector2(164, 318)
]
const BRIDGES := [
	Vector2(228, 127), Vector2(443, 128), Vector2(661, 127),
	Vector2(822, 222), Vector2(594, 335), Vector2(297, 333)
]
# Painted landmarks in the 895 × 461 map frame. Tokyo uses its original layered map.
const TERRAIN := ["", "kawasaki", "kyoto", "yasohachi", "okinawa", "outer", "shibuya"]
const POINTS := {
	0: Vector2(413, 228), 1: Vector2(319, 363), 2: Vector2(107, 288), 3: Vector2(137, 120),
	4: Vector2(371, 81), 6: Vector2(619, 117), 5: Vector2(734, 268), 8: Vector2(546, 370),
	7: Vector2(163, 282), 9: Vector2(350, 169), 10: Vector2(560, 322), 11: Vector2(755, 165),
	12: Vector2(173, 265), 13: Vector2(449, 154), 14: Vector2(734, 333),
	15: Vector2(136, 168), 16: Vector2(341, 341), 17: Vector2(555, 128), 18: Vector2(752, 321),
	19: Vector2(153, 312), 20: Vector2(339, 154), 21: Vector2(589, 330), 22: Vector2(753, 176),
	23: Vector2(139, 201), 24: Vector2(352, 346), 25: Vector2(562, 152), 26: Vector2(733, 287),
	27: Vector2(145, 313), 28: Vector2(369, 143), 29: Vector2(575, 349), 30: Vector2(747, 157)
}
const BACK := Rect2(960, 520, 185, 48)
const TEAL := Color("165359")
const NAVY := Color("101f34ec")
# A hunt more than ten levels away still drops loot but no longer grants experience.
func needs_hint(g: CampusGame) -> bool:
	if g.dungeons.active or g.director.event or not g.zone.encounter: return false
	var rules := g.progress.GROWTH
	return g.zone.encounter.individual_respawn and g.level < rules.MAX_LEVEL and absi(g.level - g.zone.encounter.mob_level) > rules.LEVEL_RANGE

var active := false
var selected := -1
var overview: bool:
	get: return active and selected < 0
var terrain: Texture2D
var places: Array[int] = []
var paths: Array[Vector2i] = []
var exits: Array[Vector2i] = []

func chapter_target(g: CampusGame) -> int:
	var story := g.progress.story
	if g.dungeons.active or story.step == story.Step.COMPLETE: return -1
	if g.training < g.Progress.Tutorial.Progress.COMPLETE: return -1
	return g.guide.chapter_area(g)

func locate_chapter(view) -> void:
	var area := chapter_target(view.g)
	if area == -1: return
	select(view, view.g.zones[area].region)
	view.selected_stop = area

func suggest(view) -> void:
	var g: CampusGame = view.g
	var area := g.guide.farm_area(g)
	var mob := g.zones[area].encounter.mob_level
	view.open_map(true)
	if absi(mob - g.level) <= g.progress.GROWTH.LEVEL_RANGE:
		select(view, g.zones[area].region)
		view.selected_stop = area
	else:
		select(view, g.zones[g.progress.story.current.giver_area].region)

func select(view, index: int) -> void:
	selected = index
	active = true
	places.clear()
	paths.clear()
	exits.clear()
	view.selected_stop = -1
	view.hovered_stop = -1
	view.hovered = -1
	view.pressed = Vector2.INF
	view.dragging = false
	view.reset_view(false)
	if not overview:
		terrain = view.WORLD if index == Zone.Region.TOKYO else load("res://world/map/terrain/%s.png" % TERRAIN[index])
		for zone: Zone in view.g.zones:
			if zone.region != selected: continue
			places.append(zone.area)
			# Both gates describe the same road. Keep just one copy inside a region.
			for gate in zone.gates:
				var edge := Vector2i(zone.area, gate.destination)
				if view.g.zones[gate.destination].region != selected:
					exits.append(edge)
				elif zone.area < gate.destination:
					paths.append(edge)
	view.refresh()

func island_at(p: Vector2) -> int:
	for i in ISLANDS.size():
		var box := Rect2(ISLANDS[i] - Vector2(102, 90), Vector2(204, 202))
		if box.has_point(p): return i
	return -1

func point(view, area: int) -> Vector2:
	return view.pan + POINTS[area] * view.zoom

func exit_rect(view, edge: Vector2i) -> Rect2:
	var left: bool = view.g.zones[edge.y].region < selected
	var at := Vector2(95 if left else 800, 56 if POINTS[edge.x].y >= 230 else 400)
	var center: Vector2 = view.pan + at * view.zoom
	return Rect2(center - Vector2(83, 19), Vector2(166, 38))

func follow_exit(view, p: Vector2) -> bool:
	for edge in exits:
		if exit_rect(view, edge).has_point(p):
			select(view, view.g.zones[edge.y].region)
			view.selected_stop = edge.y
			return true
	return false

# Drawing and hit testing share the same bounds, even after dragging and zooming.
func caption(view, area: int) -> Rect2:
	var text: String = view.g.zones[area].title
	var width := maxf(136, view.hud.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 46)
	var center := point(view, area) + Vector2.DOWN * 35
	return Rect2(center - Vector2(width * 0.5, 18), Vector2(width, 36))

func area_at(view, p: Vector2) -> int:
	for area in places:
		if caption(view, area).has_point(p): return area
	for area in places:
		var delta: Vector2 = (p - point(view, area)) / view.zoom + Vector2(0, 36)
		delta /= Vector2(83, 67)
		if delta.length_squared() <= 1.0: return area
	return -1

func paint(view) -> void:
	if overview:
		_paint_islands(view)
		return
	var art: Control = view.art
	var frame := Rect2(view.pan, art.size * view.zoom)
	if selected == Zone.Region.TOKYO:
		art.draw_texture_rect_region(terrain, frame, Rect2(490, 172, 690, 379))
	else:
		art.draw_texture_rect(terrain, frame, false)
	for edge in paths:
		_trail(art, point(view, edge.x), point(view, edge.y))
	for edge in exits:
		var rect := exit_rect(view, edge)
		var region: int = view.g.zones[edge.y].region
		var title: String = Zone.REGION_TITLES[region]
		_trail(art, point(view, edge.x), rect.get_center())
		art.draw_style_box(_exit_style(), rect)
		view.label(art, "‹  " + title if region < selected else title + "  ›", rect.get_center(), 16, view.PAPER)
	for i in places:
		var pos := point(view, i)
		if selected == Zone.Region.TOKYO: _tokyo_icon(view, i, pos)
		var focus: bool = view.hovered == i or view.selected_stop == i
		if focus: art.draw_circle(pos, 17, Color("ffdf9155"), true, -1, true)
		if i == view.g.map_index:
			view.mark(art, pos, 0, 12)
		else:
			view.mark(art, pos, 2, 11 if focus else 9)
		view.draw_destination(art, caption(view, i), i)

func _exit_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = TEAL
	box.border_color = Color("ffdd89")
	box.set_border_width_all(2)
	box.set_corner_radius_all(18)
	return box

func _tokyo_icon(view, area: int, pos: Vector2) -> void:
	var zone: Zone = view.g.zones[area]
	if area == view.g.FOREST_BOSS:
		const Boss := preload("res://characters/forest_pose_atlas.tres")
		const Spawn := preload("res://world/encounter_spawn.gd")
		var src := Rect2(Boss.frame_rects[Spawn.Kind.FOREST_BOSS * 3])
		var size: Vector2 = src.size * (68.0 * view.zoom / src.size.y)
		view.art.draw_texture_rect_region(Boss.texture, Rect2(pos - size * Vector2(0.5, 1), size), src)
	else:
		var size: Vector2 = zone.landmark_size * view.AREA.size * view.CAMPUS_ZOOM * view.zoom
		view.art.draw_texture_rect(zone.landmark_art, Rect2(pos - size * Vector2(0.5, 0.95), size), false)

# Only draw trails between adjacent gates. The two control points give a soft S bend.
func _trail(art: Control, start: Vector2, end: Vector2) -> void:
	var bend := (end.x - start.x) * Vector2(0.52, 0)
	var path := PackedVector2Array()
	for i in 33:
		path.append(start.bezier_interpolate(start + bend, end - bend, end, i / 32.0))
	art.draw_polyline(path, Color("39201de0"), 6.5, true)
	art.draw_polyline(path, Color("ffdd89"), 3.5, true)
	for i in range(2, 32, 3):
		art.draw_circle(path[i], 2.0, Color("ab5429"), true, -1, true)

func _paint_islands(view) -> void:
	var art: Control = view.art
	art.draw_texture_rect(SEA, Rect2(Vector2.ZERO, art.size), false)
	for i in BRIDGES.size():
		art.draw_set_transform(BRIDGES[i], PI * 0.5 if i == 3 else 0.0)
		art.draw_texture_rect(Trail.BRIDGE, Rect2(-31, -11, 62, 22), false)
	art.draw_set_transform(Vector2.ZERO)
	for i in Zone.REGION_TITLES.size():
		var center: Vector2 = ISLANDS[i] + Vector2(0, 80)
		var levels: Vector2i = Zone.REGION_LEVELS[i]
		var box := StyleBoxFlat.new()
		box.bg_color = view.WINE if view.g.zone.region == i else NAVY
		box.border_color = view.GOLD if view.g.zone.region == i else Color("567993")
		box.set_corner_radius_all(9)
		box.set_border_width_all(2 if view.g.zone.region == i else 1)
		art.draw_style_box(box, Rect2(center - Vector2(99, 26), Vector2(198, 52)))
		view.label(art, Zone.REGION_TITLES[i], center - Vector2(0, 10), 17, view.PAPER)
		view.label(art, "Cấp %d–%d" % [levels.x, levels.y], center + Vector2(0, 10), 15, view.GOLD)
		if view.g.zone.region == i:
			view.mark(art, center - Vector2(0, 37), 0, 9)

func preview_area(view) -> int:
	if overview: return view.g.map_index
	if view.hovered in places: return view.hovered
	if view.selected_stop in places: return view.selected_stop
	if view.g.map_index in places: return view.g.map_index
	return places[0]

func draw_panel(view) -> void:
	var area := preview_area(view)
	var zone: Zone = view.g.zones[area]
	var header := Rect2(954, 255, 197, 36)
	view.panel(header, TEAL)
	view.label(view, Zone.REGION_TITLES[zone.region], header.get_center(), 17, view.PAPER)
	var picture := Rect2(960, 302, 185, 110)
	view.panel(picture.grow(2), view.INK, view.INK, 2)
	view.draw_texture_rect(zone.background, picture, false)
	view.label(view, zone.title, Vector2(1053, 434), 17, view.INK)
	var kind := "Khu an toàn" if zone.is_haven else "Cốt truyện"
	if zone.is_side_area: kind = "Boss  ·  Cấp %d" % zone.encounter.boss_level
	elif zone.encounter and zone.encounter.individual_respawn:
		kind = "Bãi săn  ·  Cấp %d" % zone.encounter.mob_level
	view.label(view, kind, Vector2(1053, 462), 16, TEAL)
	var note := "Đang ở đây" if area == view.g.map_index else "Đã mở"
	if view.g.zone_locked(area): note = "Chưa mở"
	view.label(view, note, Vector2(1053, 493), 16, view.WINE)
	view.panel(BACK, view.WINE, view.GOLD, 8)
	view.label(view, "Vùng hiện tại" if overview else "‹  Bảy vùng", BACK.get_center(), 19, view.PAPER)
	var goal := chapter_target(view.g)
	var center := Vector2(597, 610)
	if goal >= 0:
		var mission := "Tìm nhiệm vụ  ·  " + String(view.g.progress.story.current.id).to_upper()
		view.panel(CHAPTER, view.WINE, view.GOLD, 8)
		view.label(view, mission, CHAPTER.get_center(), 18, view.PAPER)
		center.x = 713
	var tip := "Chọn đảo để mở bản đồ vùng   •   M / Esc đóng" if overview else "Bấm mốc để đi   •   Cuộn để thu phóng   •   Kéo để xem"
	if not overview and (view.selected_stop >= 0 or view.hovered >= 0):
		var i := area
		var action: String = view.route_requirement(i)
		if action.is_empty():
			action = "Đang ở đây" if i == view.g.map_index else "Bấm mốc để đi tới"
			if goal == i: action = view.g.progress.story.current.title + "   •   " + action
		tip = view.g.zones[i].title + "   •   " + action
	view.label(view, tip, center, 18, view.INK)
