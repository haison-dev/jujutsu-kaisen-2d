extends RefCounted

const Gear := preload("res://world/hunt_equipment.gd")
const GearFilter := preload("res://world/campus_gear_filter.gd")
const Economy := preload("res://world/hunt_economy.gd")
const SIZE := Vector2(1192, 682)
const GOLD := Color("f3cb86")
const TEXT := Color("fff5e5")
const COLUMNS := 5
const PAGE_SIZE := COLUMNS * 4
enum Filter { ALL, GEAR, SUPPLIES }
enum View { ITEMS, CHARACTER }
const Collection := preload("res://world/campus_collection.gd")
const VIEW_NAMES := ["Vật phẩm", "Nhân vật"]
const Shop := preload("res://world/campus_shop.gd")
const Art := preload("res://world/hud_art.gd")
const Tooltip := preload("res://world/campus_item_tooltip.gd")

var hud: CampusHUD
var stage: CampusGame
var character := preload("res://world/campus_character_panel.gd").new()
var gear_filter := GearFilter.new()
var open := false
var visibility_open := false
var view := View.ITEMS
var sorted := false
var filter := Filter.ALL
var page := 0
var selected := ""
var hovered := ""
var pointer := Vector2.ZERO
var pinned := false
var forging := false
var notice := ""
var preview_timeout := 0.0

func _init(owner_hud: CampusHUD) -> void:
	hud = owner_hud
	stage = hud.g

func entry() -> Rect2:
	return hud.shortcuts.menu(hud, hud.shortcuts.Menu.BAG)

func origin() -> Vector2:
	# Leave room for the tabs beyond the right edge and for the roof on the left.
	return ((hud.size_ui() - SIZE) * 0.5).round() - Vector2(40, 0)

func side_tab(index: int) -> Rect2:
	return Rect2(origin() + Vector2(SIZE.x - 13, 360 + index * 64), Vector2(159, 56))

func toggle(initial_filter := Filter.ALL, initial_view := View.ITEMS) -> void:
	open = not open
	character.update_preview(origin(), open)
	filter = initial_filter
	sorted = false
	page = 0
	gear_filter = GearFilter.new()
	switch_view(initial_view)

func switch_view(next: View) -> void:
	visibility_open = false
	character.potential.reset()
	character.first_row = 0
	view = next
	gear_filter.menu = GearFilter.Menu.CLOSED
	change_page(page)

func change_page(index: int) -> void:
	page = index
	hovered = ""
	selected = ""
	pinned = false
	forging = false
	notice = ""
	preview_timeout = 0.0

func contents() -> Array[String]:
	var ids: Array[String] = []
	if filter == Filter.GEAR:
		ids = gear_filter.results(stage.progress.gear)
	else:
		if filter != Filter.SUPPLIES:
			ids.append_array(stage.progress.gear.owned)
		ids.append_array(stage.progress.inventory.keys())
	if sorted:
		ids.sort_custom(_order_items)
	return ids

func _order_items(a: String, b: String) -> bool:
	var first: int = Gear.ITEMS.get(a, {}).get("tier", -1)
	var second: int = Gear.ITEMS.get(b, {}).get("tier", -1)
	if first != second:
		return first > second
	if first >= 0:
		return Gear.ITEMS[a].name < Gear.ITEMS[b].name
	var items = stage.progress.inventory
	return items[a] > items[b] if items[a] != items[b] else a < b

func slot_count() -> int:
	if filter == Filter.GEAR:
		return maxi(PAGE_SIZE, contents().size())
	var occupied := stage.progress.used_slots if filter == Filter.ALL else stage.progress.inventory.size()
	return maxi(stage.progress.bag_capacity, occupied)

func page_count() -> int:
	return ceili(float(slot_count()) / PAGE_SIZE)

func visible_slots() -> int:
	return mini(PAGE_SIZE, slot_count() - page * PAGE_SIZE)

func cell(index: int) -> Rect2:
	var gear := filter == Filter.GEAR
	var side := 68 if gear else 76
	var row := floori(float(index) / COLUMNS)
	var x := 673 + 108 * (index % COLUMNS)
	var y := 227 + 73 * row if gear else 194 + 82 * row
	return Rect2(origin() + Vector2(x, y) - Vector2.ONE * side * 0.5, Vector2.ONE * side)

func action() -> Rect2:
	if Gear.ITEMS.has(selected) or selected in Economy.POTIONS:
		return Rect2(origin() + Vector2(1008, 504), Vector2(134, 42))
	return Rect2(origin() + Vector2(1008, 522), Vector2(134, 48))

func sell_button() -> Rect2:
	if not Economy.CATALOG.has(selected) or Economy.CATALOG[selected].sell <= 0:
		return Rect2()
	if selected in Economy.POTIONS:
		return Rect2(origin() + Vector2(1008, 548), Vector2(134, 42))
	return Rect2(origin() + Vector2(1008, 525), Vector2(134, 44))

func forge_button() -> Rect2:
	return Rect2(origin() + Vector2(1008, 547), Vector2(134, 42))

func detail_box() -> Rect2:
	return Rect2(origin() + Vector2(612, 493), Vector2(554, 108))

func tab(index: int) -> Rect2:
	return Rect2(origin() + Vector2(612 + index * 186, 85), Vector2(182, 52))

func page_button(forward: bool) -> Rect2:
	return Rect2(origin() + Vector2(1000 if forward else 900, 602), Vector2(42, 43))

func sort_button() -> Rect2:
	return Rect2(origin() + Vector2(1048, 602), Vector2(118, 43))

func close_button() -> Rect2:
	return hud.shop.close_rect(origin(), SIZE)

func item_at(point: Vector2) -> String:
	var equipped := character.item_at(origin(), point, stage.progress.gear)
	if view != View.ITEMS or not equipped.is_empty(): return equipped
	var ids := contents()
	var start := page * PAGE_SIZE
	for i in mini(PAGE_SIZE, ids.size() - start):
		if cell(i).has_point(point):
			return ids[start + i]
	return ""

func hover(point: Vector2) -> void:
	hovered = ""
	if visibility_open or gear_filter.menu != GearFilter.Menu.CLOSED or forging: return
	var id := item_at(point)
	pointer = point
	if not Collection.ENTRIES.has(id): hovered = id
	if view != View.ITEMS or pinned: return
	preview_timeout = 0.0
	if id.is_empty() and not selected.is_empty():
		if detail_box().has_point(point):
			return
		# Give the pointer time to cross blank cells on the way to the action.
		if Rect2(origin() + Vector2(36, 145), Vector2(1130, 456)).has_point(point):
			preview_timeout = 0.4
			return
	if selected != id:
		selected = id
		notice = ""

func tick(dt: float) -> void:
	character.idle_time += dt
	character.update_preview(origin(), open)
	if preview_timeout <= 0:
		return
	preview_timeout -= dt
	if preview_timeout <= 0:
		selected = ""
		notice = ""

func click(point: Vector2) -> void:
	hovered = ""
	preview_timeout = 0.0
	if close_button().has_point(point):
		toggle()
		return
	for i in View.size():
		if side_tab(i).has_point(point):
			switch_view(i as View)
			return
	if character.eye_button(origin()).has_point(point):
		gear_filter.menu = GearFilter.Menu.CLOSED
		visibility_open = not visibility_open
		return
	if visibility_open:
		for i in Collection.ENTRIES.size():
			if character.visibility_row(origin(), i).has_point(point):
				var saved := stage.progress.collection.toggle_visibility(Collection.ENTRIES.keys()[i], stage.save.checkpoint)
				notice = "" if saved else "Không lưu được tùy chọn hiển thị."
				return
		visibility_open = false
		return
	var equipped := character.item_at(origin(), point, stage.progress.gear)
	if Collection.ENTRIES.has(equipped):
		switch_view(View.ITEMS)
		selected = equipped
		pinned = true
		return
	if view == View.CHARACTER:
		if not equipped.is_empty():
			switch_view(View.ITEMS)
			selected = equipped
			pinned = true
		else:
			character.click(stage, origin(), point)
		return
	if sort_button().has_point(point):
		sorted = not sorted
		gear_filter.menu = GearFilter.Menu.CLOSED
		change_page(0)
		return
	for index in Filter.size():
		if tab(index).has_point(point):
			filter = index as Filter
			gear_filter.menu = GearFilter.Menu.CLOSED
			change_page(0)
			return
	if filter == Filter.GEAR and gear_filter.click(origin(),point):
		change_page(0)
		return
	if page > 0 and page_button(false).has_point(point):
		change_page(page - 1)
		return
	if page + 1 < page_count() and page_button(true).has_point(point):
		change_page(page + 1)
		return
	if detail_box().has_point(point):
		if Collection.ENTRIES.has(selected):
			return
		if Gear.ITEMS.has(selected) and not stage.progress.gear.can_toggle(selected,stage.level):
			return
	if sell_button().has_point(point):
		notice = stage.sell_from_bag(selected)
		clear_empty_stack()
		return
	if Gear.ITEMS.has(selected) and forge_button().has_point(point):
		if not forging and stage.progress.gear.levels.get(selected, 0) >= Gear.RULES.MAX_LEVEL:
			return
		forging = not forging
		pinned = true
		notice = ""
		return
	if not selected.is_empty() and action().has_point(point):
		if forging:
			notice = stage.enhance_gear(selected)
		else:
			apply_selected()
		return
	forging = false
	selected = item_at(point)
	pinned = not selected.is_empty()
	notice = ""

func clear_empty_stack() -> void:
	if not stage.progress.inventory.has(selected):
		selected = ""
		pinned = false
		page = mini(page, page_count() - 1)

func apply_selected() -> void:
	if selected in Economy.POTIONS or Economy.Tools.CATALOG.has(selected):
		if selected in Economy.POTIONS:
			stage.use_potion(selected)
			notice = hud.shop.message
		else:
			notice = stage.economy.activate(stage.save, selected)
		clear_empty_stack()
	elif Gear.ITEMS.has(selected):
		if not stage.toggle_gear(selected):
			notice = "Lưu thất bại. Trang bị cũ được giữ lại."
		else:
			notice = ""

func label(value: String, x: int, y: int, size: int, color := TEXT) -> void:
	var width := int(action().position.x - origin().x) - x - 8
	while size > 13 and hud.shop.font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	hud.shop.label(value, origin() + Vector2(x,y), size, color)

func draw_window() -> void:
	var p := origin()
	var progress = stage.progress
	hud.shop.frame(p,SIZE,"HÀNH TRANG",close_button())
	for i in VIEW_NAMES.size():
		hud.shop.button(side_tab(i), VIEW_NAMES[i], view == i)
	character.draw(hud, p)
	hud.shop.draw_wallet(p + Vector2(612, 602))
	if view == View.CHARACTER:
		character.draw_profile(hud, p)
		Tooltip.draw(hud, hovered, pointer)
		return
	var tabs := ["Tất cả", "Trang bị", "Khác"]
	for i in tabs.size():
		hud.shop.button(tab(i), tabs[i], filter == i)
	draw_grid()
	if filter == Filter.GEAR:
		gear_filter.draw(hud, p)
	if selected.is_empty():
		var hint := "Rê chuột để xem chi tiết  ·  Bấm vào món đồ để ghim"
		if filter == Filter.GEAR:
			var found := contents().size()
			hint = "%d món  ·  Rê chuột để xem hoặc bấm để ghim" % found if found else "Không có trang bị khớp bộ lọc."
			if not found and not gear_filter.catalog:
				hint = "Không có đồ phù hợp. Mở Danh mục để xem thêm."
		hud.shop.centered(notice if not notice.is_empty() else hint, Rect2(p + Vector2(612,493), Vector2(554,98)), 19, TEXT)
	else:
		draw_detail()
	hud.shop.button(sort_button(), "Thứ tự gốc" if sorted else "Sắp xếp", sorted)
	var count := "%d / %d ô" % [progress.used_slots, progress.bag_capacity]
	if filter == Filter.GEAR and gear_filter.catalog:
		count = "%d / %d món" % [progress.gear.owned.size(), Gear.ITEMS.size()]
	hud.shop.centered(count, Rect2(p + Vector2(783,602),Vector2(117,43)),17,GOLD)
	if page_count() > 1:
		draw_arrow(false, page > 0)
		draw_arrow(true, page + 1 < page_count())
		hud.shop.centered("%d / %d" % [page + 1, page_count()], Rect2(p + Vector2(942,602),Vector2(58,43)),16,TEXT)
	Tooltip.draw(hud, hovered, pointer)

func draw_arrow(forward: bool, enabled: bool) -> void:
	var button := page_button(forward)
	hud.shop.button(button, "", false, enabled)
	var center := button.get_center()
	var offset := Vector2(4 if forward else -4, 0)
	var points := PackedVector2Array([center - offset - Vector2(0,8), center + offset, center - offset + Vector2(0,8)])
	hud.draw_polyline(points, Shop.CREAM if enabled else Shop.MUTED, 3, true)

func draw_item(id: String, center: Vector2, side: float) -> void:
	if Collection.ENTRIES.has(id):
		character.draw_slot(hud, id, center, side)
	else:
		Art.tile(hud, id, center, Shop.ACCENTS.get(id, GOLD), side, character.idle_time)

func draw_grid() -> void:
	var panel := Rect2(origin() + Vector2(612,141), Vector2(554,352))
	hud.paper(panel, Color("69361f"), 10, Shop.BORDER)
	hud.paper(panel.grow(-4), Color("e4ba80"), 7, Color("ffda97"))
	var ids := contents()
	var start := page * PAGE_SIZE
	var visible := visible_slots()
	if visible <= PAGE_SIZE - 2 * COLUMNS and start < stage.progress.bag_capacity:
		var center := panel.get_center() + Vector2(0, 41 * ceili(float(visible) / COLUMNS))
		Art.item(hud, Economy.BAG, center - Vector2(0,26), 66)
		hud.shop.centered("Ô %d đến %d" % [start + 1, mini(start + visible, stage.progress.bag_capacity)],
			Rect2(center + Vector2(-160,15), Vector2(320,40)), 21, Shop.RED)
	for i in visible:
		var box := cell(i)
		if start + i >= ids.size():
			hud.paper(box, Color("603d32"), 6, Color("a37043"))
			hud.paper(box.grow(-4), Color("80533c"), 4, Color("492b22"))
			continue
		var id := ids[start + i]
		if id == selected:
			hud.paper(box.grow(4), Color("ffdc75"), 9, Color("98291a"))
		draw_item(id, box.get_center(), box.size.x)
		if Gear.ITEMS.has(id) and not stage.progress.gear.can_toggle(id,stage.level):
			var lock := box.end - Vector2(10, 11)
			hud.draw_circle(lock, 11, Shop.DARK)
			hud.paper(Rect2(lock-Vector2(4,7),Vector2(8,10)),Shop.DARK,4,GOLD)
			hud.draw_rect(Rect2(lock-Vector2(6,1),Vector2(12,8)),GOLD)
			continue
		if Gear.ITEMS.has(id) and stage.progress.gear.equipped.get(Gear.ITEMS[id].slot) == id:
			var at := box.end - Vector2(11, 11)
			hud.draw_circle(at, 12, Shop.DARK)
			hud.draw_circle(at, 10, Color("286755"))
			hud.draw_line(at + Vector2(-5,0), at + Vector2(-1,4), TEXT, 3)
			hud.draw_line(at + Vector2(-1,4), at + Vector2(5,-4), TEXT, 3)
		elif stage.progress.inventory.has(id):
			var count: int = stage.progress.inventory[id]
			var badge := Rect2(box.end - Vector2(40,24), Vector2(40,24))
			hud.paper(badge, Shop.DARK, 5, Shop.BORDER)
			hud.shop.centered("99+" if count > 99 else str(count), badge, 16, TEXT)

func draw_detail() -> void:
	var box := detail_box()
	Art.card(hud, box)
	if forging:
		draw_forge()
		return
	var title := selected
	var detail := ""
	var effect := ""
	var caption := ""
	var primary := true
	var available := true
	if Gear.ITEMS.has(selected):
		var item: Dictionary = Gear.ITEMS[selected]
		var worn: bool = stage.progress.gear.equipped.get(item.slot) == selected
		title = item.name
		var level: int = stage.progress.gear.levels.get(selected, 0)
		if level > 0:
			title += "  +%d" % level
		var rarity := Gear.rarity(selected)
		var badge := Rect2(origin() + Vector2(638,534),Vector2(136,25))
		hud.paper(badge, rarity.color, 5, Shop.DARK)
		hud.shop.centered(rarity.name, badge, 16, Shop.DARK)
		label(Gear.SLOTS[item.slot] + "  ·  " + Gear.class_label(selected),782,553,16,Shop.DARK)
		var bonuses := PackedStringArray()
		for stat in Tooltip.STATS:
			var value: int = stage.progress.gear.item_bonus(selected, stat)
			if value > 0:
				bonuses.append("+%d %s" % [value,Tooltip.STATS[stat]])
		effect = "   ".join(bonuses)
		if stage.progress.gear.can_toggle(selected,stage.level):
			caption = "Tháo" if worn else "Mặc"
			primary = not worn
			hud.shop.button(forge_button(), "Cường hóa" if level < Gear.RULES.MAX_LEVEL else "Đã tối đa", false, level < Gear.RULES.MAX_LEVEL)
		else:
			var compatible := Gear.supports(selected,stage.progress.gear.class_id)
			hud.shop.centered("Chưa sở hữu" if selected not in stage.progress.gear.owned else "Đã sở hữu", action(),18,Shop.RED)
			var requirement := "Cần cấp %d" % rarity.required_level if stage.level < rarity.required_level else "Phù hợp"
			hud.shop.centered(requirement if compatible else "Khác nghề",forge_button(),17,Shop.DARK)
	elif Collection.ENTRIES.has(selected):
		var entry: Dictionary = Collection.ENTRIES[selected]
		var collection: Collection = stage.progress.collection
		title = entry.name
		detail = collection.name_for(selected) + "    ·    Không tốn ô túi"
		effect = "Đang sử dụng" if collection.equipped.has(selected) else entry.empty
		if collection.is_hidden(selected): effect = "Đã ẩn · Tích chọn trong mục Hiển thị"
	else:
		detail = "Trong túi  × %d" % stage.progress.inventory.get(selected, 0)
		title = Tooltip.supply_name(selected)
		effect = Tooltip.effect(selected)
		if Economy.Tools.CATALOG.has(selected):
			available = stage.progress.tools.remaining() == 0
			if not available: effect = "Đang có hiệu ứng   " + stage.progress.tools.status()
			caption = "Dùng" if available else "Chờ hết ấn"
		elif Economy.CATALOG.has(selected):
			var item: Dictionary = Economy.CATALOG[selected]
			if selected in Economy.POTIONS:
				var delay: float = stage.economy.cooldown
				available = delay <= 0
				caption = "Dùng" if available else "%.1f giây" % delay
			var sell := sell_button()
			if sell.has_area():
				var nearby: bool = stage.near_vendor()
				if not nearby: detail += "    ·    Đến gần Maki để bán"
				hud.shop.button(sell, "Bán  %d Yên" % item.sell, false, nearby)
	label(title, 638, 528, 22, Shop.RED)
	if not detail.is_empty():
		label(detail, 638, 554, 18, Shop.DARK)
	label(notice if not notice.is_empty() else effect, 638, 579, 18, Shop.RED)
	if not caption.is_empty():
		hud.shop.button(action(), caption, primary, available)

func draw_forge() -> void:
	var progress = stage.progress
	var level: int = progress.gear.levels.get(selected, 0)
	var rules := Gear.RULES
	var ready := level < rules.MAX_LEVEL and rules.valid()
	var title := "%s  +%d" % [Gear.ITEMS[selected].name, level]
	var cost := "Đã đạt cấp tối đa." if level == rules.MAX_LEVEL else "Cấu hình cường hóa lỗi."
	var caption := "Tối đa"
	if ready:
		title += "   →   +%d  (%d%%)" % [level + 1, rules.chance[level]]
		var stones: int = progress.inventory.get(Economy.STONE, 0)
		cost = "%d Yên    ·    %d đá  (có %d)" % [rules.yen[level], rules.stones[level], stones]
		ready = progress.yen >= rules.yen[level] and stones >= rules.stones[level]
		caption = "Đập +%d" % (level + 1) if ready else "Chưa đủ"
	label(title, 638, 528, 17, Shop.RED)
	label(cost, 638, 554, 18, Shop.DARK)
	var hint := "Hụt vẫn tốn Yên và đá, giữ nguyên cấp."
	label(notice if not notice.is_empty() else hint, 638, 579, 17, Shop.RED)
	hud.shop.button(action(), caption, true, ready)
	hud.shop.button(forge_button(), "Quay lại")
