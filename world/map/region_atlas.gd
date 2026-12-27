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
const TEAL := Color("165359")
const NAVY := Color("101f34ec")
# A hunt more than ten levels away still drops loot but no longer grants experience.
func needs_hint(g: CampusGame) -> bool:
	if g.dungeons.active or g.director.event or not g.zone.encounter: return false
	var rules := g.progress.GROWTH
	return g.zone.encounter.individual_respawn and g.level < rules.MAX_LEVEL and absi(g.level - g.zone.encounter.mob_level) > rules.LEVEL_RANGE

var active := false
var selected := 0
var places: Array[int] = []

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
	active = true
	selected = index
	places.clear()
	for zone: Zone in view.g.zones:
		if zone.region == selected and not zone.is_side_area:
			places.append(zone.area)
	view.selected_stop = -1
	view.hovered_stop = -1
	view.hovered = -1
	view.pressed = Vector2.INF
	view.dragging = false
	view.refresh()

func link(area: int) -> Rect2:
	var row := places.find(area)
	if row < 0: return Rect2()
	var height := minf(63, floorf(288.0 / places.size()))
	return Rect2(950, 290 + row * height, 205, height)

func island_at(p: Vector2) -> int:
	for i in ISLANDS.size():
		var box := Rect2(ISLANDS[i] - Vector2(102, 90), Vector2(204, 202))
		if box.has_point(p): return i
	return -1

func paint(view) -> void:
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
		box.bg_color = view.WINE if selected == i else NAVY
		box.border_color = view.GOLD if selected == i else Color("567993")
		box.set_corner_radius_all(9)
		box.set_border_width_all(2 if selected == i else 1)
		art.draw_style_box(box, Rect2(center - Vector2(99, 26), Vector2(198, 52)))
		view.label(art, Zone.REGION_TITLES[i], center - Vector2(0, 10), 17, view.PAPER)
		view.label(art, "Cấp %d–%d" % [levels.x, levels.y], center + Vector2(0, 10), 15, view.GOLD)
		if view.g.zone.region == i:
			view.mark(art, center - Vector2(0, 37), 0, 9)

func draw_list(view) -> void:
	var header := Rect2(954, 255, 197, 32)
	view.panel(header, TEAL)
	view.label(view, Zone.REGION_TITLES[selected], header.get_center(), 17, view.PAPER)
	for i in places:
		view.draw_destination(view, link(i).grow(-3), i)
	var goal := chapter_target(view.g)
	var center := Vector2(597, 610)
	if goal >= 0:
		var mission := "Tìm nhiệm vụ  ·  " + String(view.g.progress.story.current.id).to_upper()
		view.panel(CHAPTER, view.WINE, view.GOLD, 8)
		view.label(view, mission, CHAPTER.get_center(), 18, view.PAPER)
		center.x = 713
	var tip := "Chọn đảo để xem các khu   •   Chọn tên khu để đi bộ   •   M / Esc đóng"
	if view.selected_stop >= 0:
		var i: int = view.selected_stop
		var note: String = view.route_requirement(i)
		if note.is_empty():
			note = "Bãi săn phù hợp"
			if goal == i: note = view.g.progress.story.current.title
			note += "   •   " + ("Đang ở đây" if i == view.g.map_index else "Bấm tên khu để đi tới")
		tip = view.g.zones[i].title + "   •   " + note
	view.label(view, tip, center, 18, view.INK)
