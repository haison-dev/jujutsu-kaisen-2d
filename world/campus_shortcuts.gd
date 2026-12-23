extends RefCounted

const Art := preload("res://world/hud_art.gd")
const Economy := preload("res://world/hunt_economy.gd")
const MARKET := preload("res://world/hud_art/market.svg")
const OPTIONS := preload("res://world/hud_art/settings.svg")
enum Menu { SETTINGS, GAMEPLAY, BAG, CHARACTER, SHOP }
const NAMES := ["Cài đặt", "Thiết lập", "Túi đồ", "Nhân vật", "Cửa hàng"]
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
	hud.draw_circle(at, RADIUS, hud.INK, true, -1, true)
	hud.draw_circle(at, RADIUS - 2, hud.IVORY if hover else hud.GOLD, true, -1, true)
	hud.draw_circle(at, RADIUS - 4, Color("603337") if hover else Color("301822"), true, -1, true)
	hud.draw_arc(at, RADIUS - 6, 0, TAU, 48, accent, 1.5, true)

func draw(hud: CampusHUD) -> void:
	var mouse: Vector2 = hud.get_local_mouse_position()
	for i in Menu.size():
		var box := menu(hud, i)
		var at := box.get_center()
		var hover := menu_hitbox(box).has_point(mouse)
		_rim(hud, at, hover, hud.COPPER)
		match i:
			Menu.SETTINGS, Menu.GAMEPLAY:
				hud.draw_texture_rect_region(OPTIONS, box.grow(-10), Rect2(192*i, 0, 192, 192))
			Menu.BAG: Art.item(hud, "bag_upgrade", at, 50)
			Menu.CHARACTER: hud.icon(0, at, 25, true)
			Menu.SHOP: hud.draw_texture_rect(MARKET, box.grow(-5), false)
		hud.text(NAMES[i], at + Vector2(0, LABEL_BASELINE), 16, hud.GOLD if hover else hud.IVORY, 4)
	for i in Economy.POTIONS.size():
		var id: String = Economy.POTIONS[i]
		var box := potion(hud, i)
		var at := box.get_center()
		var hover := _over_potion(box, mouse)
		var count: int = hud.g.progress.inventory.get(id, 0)
		_rim(hud, at, hover, hud.shop.ACCENTS[id])
		Art.item(hud, id, at - Vector2(0, 2), 46)
		var cooldown: float = hud.g.economy.cooldown
		if cooldown > 0:
			hud.draw_circle(at, 26, Color("1d0c1ac8"), true, -1, true)
			hud.draw_arc(at, 26, -PI/2, TAU * cooldown / Economy.POTION_DELAY - PI/2, 48, hud.IVORY, 3, true)
			hud.text("%.1f" % cooldown, at + Vector2(0, 6), 18)
		hud.text("99+" if count > 99 else str(count), at + Vector2(21, -14), 17)
		hud.paper(Rect2(at + Vector2(-14, 19), Vector2(28, 23)), Color("321820"), 10)
		hud.text(KEYS[i], at + Vector2(0, 36), 16, hud.GOLD, 0)
		if hover:
			hud.text(Economy.CATALOG[id].name, at - Vector2(0, 44), 17)
