extends RefCounted

const Art := preload("res://world/ui/hud_art.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
enum Menu { SKILLS, SHOP, BAG, CHARACTER, ENHANCE, GAMEPLAY, SETTINGS, ACTIVITIES, HANDBOOK }
const NAMES := ["Kỹ năng", "Cửa hàng", "Túi đồ", "Nhân vật", "Cường hóa", "Thiết lập", "Cài đặt", "Hoạt động", "Cẩm nang"]
const KEYS := {Menu.SKILLS: "K", Menu.BAG: "B", Menu.CHARACTER: "C"}
const HINTS := {
	Menu.ACTIVITIES: "Xem các cuộc thi ở khu giáo viên",
	Menu.HANDBOOK: "Tra cứu hướng dẫn, vật phẩm và boss",
	Menu.BAG: "Túi đồ   ·   B hoặc I",
}
const Bindings := preload("res://world/settings/campus_bindings.gd")
const RADIUS := 32.0
const PITCH := 76.0
const BAND := 4 # The first four entries share the strip above the minimap.
const BAND_PITCH := 65.0
const ROUND_RADIUS := 25.0
const ROUND_PITCH := 74.0

func menu(hud: CampusHUD, index: int) -> Rect2:
	var left := band(hud).position.x
	if index < BAND:
		return Rect2(left + 26 + BAND_PITCH * index + 2, 4, BAND_PITCH - 4, 44)
	var center := Vector2(left - 20 - (Menu.SETTINGS - index) * ROUND_PITCH, 32)
	if index >= Menu.ACTIVITIES:
		center.x = hud.NAME_BAR.end.x + 52 + (index - Menu.ACTIVITIES) * 82
	return Rect2(center - Vector2.ONE * ROUND_RADIUS, Vector2.ONE * ROUND_RADIUS * 2)

func band(hud: CampusHUD) -> Rect2:
	var width := BAND_PITCH * BAND + 32
	return Rect2(hud.size_ui().x - width, 3, width, 62)

# The whole strip of buttons along the top edge.
func bounds(hud: CampusHUD) -> Rect2:
	return menu_hitbox(menu(hud, Menu.ACTIVITIES)).merge(menu_hitbox(menu(hud, Menu.CHARACTER)))

func covers(hud: CampusHUD, box: Rect2) -> bool:
	if not bounds(hud).intersects(box): return false
	for i in Menu.size():
		if menu_hitbox(menu(hud, i)).intersects(box): return true
	return false

# The label below belongs to the button. It may be wider than a round one.
func menu_hitbox(box: Rect2) -> Rect2:
	var pitch := ROUND_PITCH if box.size.x <= ROUND_RADIUS * 2 else BAND_PITCH
	var side := (pitch - box.size.x) * 0.5 - 1
	return box.grow_individual(side, 0, side, 20)

func label_point(hud: CampusHUD, index: int) -> Vector2:
	var box := menu(hud, index)
	return Vector2(box.get_center().x, box.end.y + (12 if index < BAND else 16))

func potion(hud: CampusHUD, index: int) -> Rect2:
	var center := hud.skill_center(Bindings.SKILL_SLOTS) - Vector2(94 + (1 - index) * PITCH, 0)
	return Rect2(center - Vector2.ONE * RADIUS, Vector2.ONE * RADIUS * 2)

func _over_potion(box: Rect2, point: Vector2) -> bool:
	return box.grow_individual(0, 0, 0, 10).has_point(point)

func click(hud: CampusHUD, point: Vector2) -> bool:
	for i in Menu.size():
		if menu_hitbox(menu(hud, i)).has_point(point):
			match i:
				Menu.SKILLS: hud.lessons.toggle()
				Menu.ENHANCE: hud.forge.toggle()
				Menu.SETTINGS, Menu.GAMEPLAY: hud.options.show_panel(hud, i == Menu.GAMEPLAY)
				Menu.BAG: hud.bag.toggle()
				Menu.CHARACTER: hud.bag.toggle(hud.bag.Filter.ALL, hud.bag.View.CHARACTER)
				Menu.SHOP: hud.shop.toggle()
				Menu.ACTIVITIES: hud.activities.toggle()
				Menu.HANDBOOK: hud.handbook.toggle()
			return true
	for i in Bindings.ITEM_SLOTS:
		if _over_potion(potion(hud, i), point):
			hud.g.use_bound_item(i)
			return true
	return false

func hovered(hud: CampusHUD, point: Vector2) -> int:
	for i in Menu.size():
		if menu_hitbox(menu(hud, i)).has_point(point): return i
	for i in Bindings.ITEM_SLOTS:
		if _over_potion(potion(hud, i), point): return Menu.size() + i
	return -1

func draw_icons(hud: CampusHUD, selected: int) -> void:
	var layer := hud.skill_art
	hud.Look.strip(layer, band(hud), Color("3a2116c8"), 34, 0, Color("e6a44a"))
	for i in Menu.size():
		var box := menu(hud, i)
		var at := box.get_center()
		var hover := selected == i
		if i >= BAND: hud.Look.disc(layer, at, ROUND_RADIUS + 2, hover)
		var side := 38.0 if i >= BAND else 42.0
		var glyph := i
		if i == Menu.ACTIVITIES: glyph = hud.Look.Glyph.ACTIVITIES
		if i == Menu.HANDBOOK: glyph = hud.Look.Glyph.HANDBOOK
		hud.Look.glyph(layer, glyph, at, side + (4 if hover else 0))
		if KEYS.has(i): hud.Look.key(hud, layer, at + Vector2(18, -13), KEYS[i])
		hud.text(NAMES[i], label_point(hud, i), 16, Color("ffd75e") if hover else Color.WHITE, 6, layer)
	for i in Bindings.ITEM_SLOTS:
		var id: String = hud.g.bindings.item(i)
		var at := potion(hud, i).get_center()
		var hover := selected == Menu.size() + i
		hud.Look.ring(layer, at, RADIUS, Color("6a4a35") if hover else Color("4b3428"))
		Art.item(layer, id, at, 46)
		hud.Look.key(hud, layer, at + Vector2(23, -23), hud.g.bindings.label(Bindings.SKILL_SLOTS + i))

static func item_name(id: String) -> String:
	return Economy.CATALOG[id].name if id in Economy.POTIONS else Economy.Tools.CATALOG[id].name

func draw_counts(hud: CampusHUD, selected: int) -> void:
	if hud.lessons.has_news(): hud.Look.dot(hud, menu(hud, Menu.SKILLS).position + Vector2(12, 8))
	if HINTS.has(selected):
		var box := Rect2(178, 99, 282, 34)
		if selected == Menu.BAG: box = Rect2(hud.minimap_frame().position.x - 186, 99, 174, 34)
		hud.paper(box, Color("24140ff0"), 7, hud.Look.TAN)
		hud.shop.centered(HINTS[selected], box, 17, hud.IVORY)
	for i in Bindings.ITEM_SLOTS:
		var id: String = hud.g.bindings.item(i)
		var box := potion(hud, i)
		var at := box.get_center()
		var hover := selected == Menu.size() + i
		var count: int = hud.g.progress.inventory.get(id, 0)
		var potion_item := id in Economy.POTIONS
		var cooldown: float = hud.g.economy.cooldown if potion_item else hud.g.progress.tools.remaining()
		if cooldown > 0:
			hud.draw_circle(at, 27, Color("1d0c1ac8"), true, -1, true)
			var duration := Economy.POTION_DELAY if potion_item else float(Economy.Tools.DURATION)
			hud.draw_arc(at, 27, -PI/2, TAU * cooldown / duration - PI/2, 48, hud.IVORY, 3, true)
			hud.text("%.1f" % cooldown if potion_item else hud.g.progress.tools.countdown(), at + Vector2(0, 6), 18)
		hud.text("x99+" if count > 99 else "x%d" % count, at + Vector2(20, 30), 18, Color.WHITE, 6)
		if hover:
			hud.text(item_name(id), at - Vector2(0, 46), 18)
