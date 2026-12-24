extends RefCounted

const Art := preload("res://world/hud_art.gd")
const Economy := preload("res://world/hunt_economy.gd")
const MARKET := preload("res://world/hud_art/market.svg")
const OPTIONS := preload("res://world/hud_art/settings.svg")
const BOOK := preload("res://world/hud_art/book.svg")
const ANVIL := preload("res://world/hud_art/anvil.svg")
enum Menu { SKILLS, SHOP, BAG, CHARACTER, ENHANCE, GAMEPLAY, SETTINGS }
const NAMES := ["Kỹ năng", "Cửa hàng", "Túi đồ", "Nhân vật", "Cường hóa", "Thiết lập", "Cài đặt"]
const KEYS := ["H", "C"]
const RADIUS := 32.0
const PITCH := 76.0
const COLUMNS := 4
const MENU_PITCH := Vector2(82, 92)
const LABEL_BASELINE := 49.0

func menu(hud: CampusHUD, index: int) -> Rect2:
	var cell := Vector2(index % COLUMNS - COLUMNS + 1, floori(float(index) / COLUMNS))
	var center := hud.minimap().position + Vector2(-52, 3) + cell * MENU_PITCH
	return Rect2(center - Vector2.ONE * RADIUS, Vector2.ONE * RADIUS * 2)

func menu_hitbox(box: Rect2) -> Rect2:
	return box.grow_individual(6, 0, 6, LABEL_BASELINE + 5 - RADIUS)

func potion(hud: CampusHUD, index: int) -> Rect2:
	var center: Vector2 = hud.skill_center(4) - Vector2(94 + (1 - index) * PITCH, 0)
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
			return true
	for i in Economy.POTIONS.size():
		if _over_potion(potion(hud, i), point):
			hud.g.use_potion(Economy.POTIONS[i])
			return true
	return false

func _rim(hud: CampusHUD, at: Vector2, hover: bool, accent: Color) -> void:
	hud.skill_art.draw_circle(at, RADIUS, hud.INK, true, -1, true)
	hud.skill_art.draw_circle(at, RADIUS - 2, hud.IVORY if hover else hud.GOLD, true, -1, true)
	hud.skill_art.draw_circle(at, RADIUS - 4, Color("603337") if hover else Color("301822"), true, -1, true)
	hud.skill_art.draw_arc(at, RADIUS - 6, 0, TAU, 48, accent, 1.5, true)

func hovered(hud: CampusHUD, point: Vector2) -> int:
	for i in Menu.size():
		if menu_hitbox(menu(hud, i)).has_point(point): return i
	for i in Economy.POTIONS.size():
		if _over_potion(potion(hud, i), point): return Menu.size() + i
	return -1

func draw_icons(hud: CampusHUD, selected: int) -> void:
	var layer := hud.skill_art
	for i in Menu.size():
		var box := menu(hud, i)
		var at := box.get_center()
		var hover := selected == i
		_rim(hud, at, hover, hud.COPPER)
		match i:
			Menu.SKILLS: layer.draw_texture_rect(BOOK, box.grow(-8), false)
			Menu.ENHANCE: layer.draw_texture_rect(ANVIL, box.grow(-8), false)
			Menu.SETTINGS, Menu.GAMEPLAY:
				layer.draw_texture_rect_region(OPTIONS, box.grow(-10), Rect2(0 if i == Menu.SETTINGS else 192, 0, 192, 192))
			Menu.BAG: Art.item(layer, "bag_upgrade", at, 50)
			Menu.CHARACTER: hud.icon(0, at, 25, true, layer)
			Menu.SHOP: layer.draw_texture_rect(MARKET, box.grow(-5), false)
		hud.text(NAMES[i], at + Vector2(0, LABEL_BASELINE), 15 if i == Menu.ENHANCE else 16, hud.GOLD if hover else hud.IVORY, 4, layer)
	for i in Economy.POTIONS.size():
		var id: String = Economy.POTIONS[i]
		var box := potion(hud, i)
		var at := box.get_center()
		var hover := selected == Menu.size() + i
		_rim(hud, at, hover, hud.shop.ACCENTS[id])
		Art.item(layer, id, at - Vector2(0, 2), 46)
		hud.paper(Rect2(at + Vector2(-14, 19), Vector2(28, 23)), Color("321820"), 10, hud.GOLD, layer)
		hud.text(KEYS[i], at + Vector2(0, 36), 16, hud.GOLD, 0, layer)

func draw_counts(hud: CampusHUD, selected: int) -> void:
	for i in Economy.POTIONS.size():
		var id: String = Economy.POTIONS[i]
		var box := potion(hud, i)
		var at := box.get_center()
		var hover := selected == Menu.size() + i
		var count: int = hud.g.progress.inventory.get(id, 0)
		var cooldown: float = hud.g.economy.cooldown
		if cooldown > 0:
			hud.draw_circle(at, 26, Color("1d0c1ac8"), true, -1, true)
			hud.draw_arc(at, 26, -PI/2, TAU * cooldown / Economy.POTION_DELAY - PI/2, 48, hud.IVORY, 3, true)
			hud.text("%.1f" % cooldown, at + Vector2(0, 6), 18)
		hud.text("99+" if count > 99 else str(count), at + Vector2(21, -14), 17)
		if hover:
			hud.text(Economy.CATALOG[id].name, at - Vector2(0, 44), 17)
