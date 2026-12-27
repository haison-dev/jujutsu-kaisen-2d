extends RefCounted

const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Shop := preload("res://world/ui/inventory/campus_shop.gd")
enum Menu { CLOSED, PROFESSION, RARITY }

var catalog := false
var profession := &""
var tier := -1
var menu := Menu.CLOSED

func results(gear: Gear) -> Array[String]:
	var ids: Array[String] = []
	for id in (Gear.ITEMS.keys() if catalog else gear.owned):
		if profession != &"" and not Gear.supports(id, profession):
			continue
		if tier >= 0 and Gear.item(id).tier != tier:
			continue
		ids.append(id)
	return ids

func source_button(p: Vector2, all_items: bool) -> Rect2:
	return Rect2(p + Vector2(696 if all_items else 614, 137), Vector2(104 if all_items else 78, 38))

func selector(p: Vector2, kind: Menu) -> Rect2:
	var x := 806 if kind == Menu.PROFESSION else 989
	return Rect2(p + Vector2(x, 137), Vector2(177 if kind == Menu.PROFESSION else 168, 38))

func option(p: Vector2, index: int) -> Rect2:
	var box := selector(p, menu)
	box.position.y += 42 + index * 39
	return box

func option_count() -> int:
	return 1 + (Gear.CLASSES.size() if menu == Menu.PROFESSION else Gear.RARITIES.size())

func click(p: Vector2, point: Vector2) -> bool:
	for kind in [Menu.PROFESSION, Menu.RARITY]:
		if selector(p, kind).has_point(point):
			menu = Menu.CLOSED if menu == kind else kind
			return true
	for all_items in [false, true]:
		if source_button(p, all_items).has_point(point):
			catalog = all_items
			menu = Menu.CLOSED
			return true
	if menu == Menu.CLOSED:
		return false
	# Consume outside clicks too, so closing the list never activates an item underneath.
	for i in option_count():
		if option(p, i).has_point(point):
			if menu == Menu.PROFESSION:
				profession = &"" if i == 0 else Gear.CLASSES.keys()[i - 1]
			else:
				tier = i - 1
			break
	menu = Menu.CLOSED
	return true

func job_label(id: StringName, current: StringName) -> String:
	if id == &"":
		return "Tất cả nghề"
	return Gear.CLASSES[id] + (" (bạn)" if id == current else "")

func draw(hud: CampusHUD, p: Vector2) -> void:
	var shop = hud.shop
	var current: StringName = hud.g.progress.gear.class_id
	shop.button(source_button(p, false), "Đã có", not catalog)
	shop.button(source_button(p, true), "Danh mục", catalog)
	for kind in [Menu.PROFESSION, Menu.RARITY]:
		var box := selector(p, kind)
		var label := job_label(profession, current)
		var ink := Shop.CREAM
		if kind == Menu.RARITY:
			label = "Tất cả độ hiếm" if tier < 0 else Gear.RARITIES[tier].name
			if tier >= 0:
				ink = Gear.RARITIES[tier].color
		hud.Look.panel(hud, box, Shop.GOLD if menu == kind else Shop.BORDER)
		shop.centered(label, box.grow_side(SIDE_RIGHT,-19), 18, ink)
		var at := box.end - Vector2(20,19)
		hud.draw_colored_polygon(PackedVector2Array([at+Vector2(-6,-3),at+Vector2(6,-3),at+Vector2(0,4)]), Shop.GOLD)
	if menu == Menu.CLOSED:
		return
	var count := option_count()
	hud.paper(option(p,0).merge(option(p,count-1)).grow(3), Shop.DARK, 4, Shop.GOLD)
	for i in count:
		var box := option(p,i)
		var label := "Tất cả độ hiếm"
		var ink := Shop.CREAM
		if menu == Menu.PROFESSION:
			label = job_label(&"" if i == 0 else Gear.CLASSES.keys()[i-1], current)
		elif i > 0:
			label = Gear.RARITIES[i-1].name
			ink = Gear.RARITIES[i-1].color
		if box.has_point(hud.get_local_mouse_position()):
			hud.draw_rect(box, Color("8a5317"))
		shop.centered(label, box, 18, ink)
