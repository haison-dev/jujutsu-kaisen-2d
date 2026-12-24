extends RefCounted

const Gear := preload("res://world/hunt_equipment.gd")
const GearFilter := preload("res://world/campus_gear_filter.gd")
const Economy := preload("res://world/hunt_economy.gd")
const SIZE := Vector2(1192, 682)
const GOLD := Color("f3cb86")
const TEXT := Color("fff5e5")
const COLUMNS := 5
const VISIBLE_ROWS := 5
const MENU_WIDTH := 248.0
const MENU_BUTTON_HEIGHT := 39.0
enum Filter { ALL, GEAR, SUPPLIES }
enum View { ITEMS, CHARACTER }
enum ItemAction { PRIMARY, SELL, FORGE, SALVAGE }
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
var first_row := 0
var selected := ""
var hovered := ""
var pointer := Vector2.ZERO
var _menu_anchor := Vector2.ZERO
var pinned: bool:
	get: return not selected.is_empty()
var forging := false
var confirming_salvage := false
var batch_salvage_open := false
var batch_salvage_tier := -1
var _batch_salvage_items: Array[String] = []
var _batch_salvage_shards := 0
var notice := ""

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
	first_row = 0
	gear_filter = GearFilter.new()
	switch_view(initial_view)

func switch_view(next: View) -> void:
	visibility_open = false
	character.potential.reset()
	character.first_row = 0
	view = next
	gear_filter.menu = GearFilter.Menu.CLOSED
	_clear_selection()

func _clear_selection() -> void:
	hovered = ""
	selected = ""
	forging = false
	confirming_salvage = false
	close_batch_salvage()
	notice = ""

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
	var first: int = Gear.item(a).get("tier", -1)
	var second: int = Gear.item(b).get("tier", -1)
	if first != second:
		return first > second
	if first >= 0:
		return Gear.item(a).name < Gear.item(b).name
	var items = stage.progress.inventory
	return items[a] > items[b] if items[a] != items[b] else a < b

func slot_count(item_count := -1) -> int:
	if filter == Filter.GEAR:
		return maxi(COLUMNS * VISIBLE_ROWS, item_count if item_count >= 0 else contents().size())
	var occupied := stage.progress.used_slots if filter == Filter.ALL else stage.progress.inventory.size()
	return maxi(stage.progress.bag_capacity, occupied)

func max_first_row(slots := -1) -> int:
	var count := slots if slots >= 0 else slot_count()
	return maxi(0, ceili(float(count) / COLUMNS) - VISIBLE_ROWS)

func visible_slots(slots := -1) -> int:
	var count := slots if slots >= 0 else slot_count()
	return clampi(count - first_row * COLUMNS, 0, COLUMNS * VISIBLE_ROWS)

func grid_rect() -> Rect2:
	var top := 237 if filter == Filter.GEAR else 191
	return Rect2(origin() + Vector2(612, top), Vector2(554, 610 - top))

func wallet_position() -> Vector2:
	return origin() + Vector2(612, 80)

func profile_origin() -> Vector2:
	return origin() + Vector2(0, 47)

func scroll(point: Vector2, rows: int) -> void:
	if visibility_open or batch_salvage_open: return
	if view == View.CHARACTER:
		character.scroll(stage, profile_origin(), point, rows)
	elif grid_rect().has_point(point) and gear_filter.menu == GearFilter.Menu.CLOSED:
		_set_first_row(first_row + rows)
		hover(point)

func _set_first_row(index: int) -> void:
	var next := clampi(index, 0, max_first_row())
	if next == first_row: return
	first_row = next
	_clear_selection()

func _scroll_track() -> Rect2:
	var grid := grid_rect()
	return Rect2(Vector2(grid.end.x - 13, grid.position.y + 9), Vector2(7, grid.size.y - 18))

func cell(index: int) -> Rect2:
	var gear := filter == Filter.GEAR
	var side := 68 if gear else 76
	var row := floori(float(index) / COLUMNS)
	var x := 673 + 108 * (index % COLUMNS)
	var y := 276 + 73 * row if gear else 235 + 82 * row
	return Rect2(origin() + Vector2(x, y) - Vector2.ONE * side * 0.5, Vector2.ONE * side)

func action() -> Rect2:
	return _action_rect(ItemAction.PRIMARY)

func sell_button() -> Rect2:
	return _action_rect(ItemAction.SELL)

func forge_button() -> Rect2:
	return _action_rect(ItemAction.FORGE)

func salvage_button() -> Rect2:
	return _action_rect(ItemAction.SALVAGE)

func _menu_actions() -> Array[ItemAction]:
	if Gear.is_gear(selected):
		if selected not in stage.progress.gear.owned: return []
		if forging: return [ItemAction.PRIMARY, ItemAction.FORGE]
		if stage.progress.gear.can_toggle(selected, stage.level):
			return [ItemAction.PRIMARY, ItemAction.FORGE, ItemAction.SALVAGE]
		return [ItemAction.SALVAGE]
	var actions: Array[ItemAction] = []
	if selected in Economy.POTIONS or Economy.Tools.CATALOG.has(selected): actions.append(ItemAction.PRIMARY)
	if Economy.CATALOG.has(selected) and Economy.CATALOG[selected].sell > 0: actions.append(ItemAction.SELL)
	return actions

func _menu_box(count: int) -> Rect2:
	var p := origin()
	var anchor := p + _menu_anchor
	var height := 10.0 + count * MENU_BUTTON_HEIGHT + (64.0 if forging else 0.0)
	var x := anchor.x + 16
	if x + MENU_WIDTH > p.x + SIZE.x - 18: x = anchor.x - MENU_WIDTH - 16
	var y := clampf(anchor.y - 16, p.y + 187, p.y + 610 - height)
	return Rect2(Vector2(maxf(x, p.x + 30), y), Vector2(MENU_WIDTH, height))

func _menu_row(box: Rect2, index: int) -> Rect2:
	var y := 5.0 + (64.0 if forging else 0.0) + index * MENU_BUTTON_HEIGHT
	return Rect2(box.position + Vector2(6, y), Vector2(box.size.x - 12, MENU_BUTTON_HEIGHT - 3))

func _action_rect(kind: ItemAction) -> Rect2:
	var actions := _menu_actions()
	var index := actions.find(kind)
	return _menu_row(_menu_box(actions.size()), index) if index >= 0 else Rect2()

func tab(index: int) -> Rect2:
	return Rect2(origin() + Vector2(612 + index * 186, 132), Vector2(182, 52))

func sort_button() -> Rect2:
	return Rect2(origin() + Vector2(1048, 616), Vector2(118, 43))

func batch_salvage_button() -> Rect2:
	return Rect2(origin() + Vector2(720, 616), Vector2(174, 43))

func batch_salvage_box() -> Rect2:
	return Rect2(origin() + Vector2(640, 239), Vector2(498, 322))

func batch_rarity_button(tier: int) -> Rect2:
	var at := batch_salvage_box().position
	return Rect2(at + Vector2(19 + 234 * (tier % 2), 75 + 45 * floori(tier / 2.0)), Vector2(225, 40))

func batch_salvage_action(confirm: bool) -> Rect2:
	return Rect2(batch_salvage_box().position + Vector2(266 if confirm else 111, 267), Vector2(145, 40))

func close_batch_salvage() -> bool:
	if not batch_salvage_open: return false
	batch_salvage_open = false
	batch_salvage_tier = -1
	_batch_salvage_items.clear()
	_batch_salvage_shards = 0
	return true

func close_button() -> Rect2:
	return hud.shop.close_rect(origin(), SIZE)

func item_at(point: Vector2) -> String:
	var equipped := character.item_at(origin(), point, stage.progress.gear)
	if view != View.ITEMS or not equipped.is_empty(): return equipped
	if not grid_rect().has_point(point): return ""
	var ids := contents()
	var start := first_row * COLUMNS
	for i in mini(visible_slots(slot_count(ids.size())), ids.size() - start):
		if cell(i).has_point(point):
			return ids[start + i]
	return ""

func hover(point: Vector2) -> void:
	hovered = ""
	if visibility_open or batch_salvage_open or gear_filter.menu != GearFilter.Menu.CLOSED: return
	if not _menu_actions().is_empty(): return
	pointer = point
	hovered = item_at(point)

func tick(dt: float) -> void:
	character.idle_time += dt
	character.update_preview(origin(), open)

func click(point: Vector2) -> void:
	hovered = ""
	if close_button().has_point(point):
		toggle()
		return
	if batch_salvage_open:
		_click_batch_salvage(point)
		return
	for i in View.size():
		if side_tab(i).has_point(point):
			switch_view(i as View)
			return
	var actions := _menu_actions()
	if not actions.is_empty():
		var menu := _menu_box(actions.size())
		if menu.has_point(point):
			for i in actions.size():
				if _menu_row(menu, i).has_point(point):
					_activate(actions[i])
					break
			return
	if character.eye_button(origin()).has_point(point):
		gear_filter.menu = GearFilter.Menu.CLOSED
		_clear_selection()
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
		_select(equipped, point)
		return
	if view == View.CHARACTER:
		if not equipped.is_empty():
			switch_view(View.ITEMS)
			_select(equipped, point)
		else:
			character.click(stage, profile_origin(), point)
		return
	if batch_salvage_button().has_point(point):
		gear_filter.menu = GearFilter.Menu.CLOSED
		_clear_selection()
		batch_salvage_open = true
		return
	if sort_button().has_point(point):
		sorted = not sorted
		gear_filter.menu = GearFilter.Menu.CLOSED
		first_row = 0
		_clear_selection()
		return
	for index in Filter.size():
		if tab(index).has_point(point):
			filter = index as Filter
			gear_filter.menu = GearFilter.Menu.CLOSED
			first_row = 0
			_clear_selection()
			return
	if filter == Filter.GEAR and gear_filter.click(origin(),point):
		first_row = 0
		_clear_selection()
		return
	var track := _scroll_track()
	var last := max_first_row()
	if last > 0 and track.grow(4).has_point(point):
		_set_first_row(roundi((point.y - track.position.y) / track.size.y * last))
		return
	_select(item_at(point), point)

func _click_batch_salvage(point: Vector2) -> void:
	for tier in Gear.RARITIES.size():
		if not batch_rarity_button(tier).has_point(point): continue
		batch_salvage_tier = tier
		_batch_salvage_items = stage.progress.gear.salvage_candidates(tier)
		_batch_salvage_shards = Gear.salvage_shards(_batch_salvage_items)
		return
	if batch_salvage_action(true).has_point(point) and not _batch_salvage_items.is_empty():
		notice = stage.economy.salvage_up_to(stage.save, batch_salvage_tier, _batch_salvage_items)
		first_row = mini(first_row, max_first_row())
		close_batch_salvage()
	elif batch_salvage_action(false).has_point(point) or not batch_salvage_box().has_point(point):
		close_batch_salvage()

func _select(id: String, at: Vector2) -> void:
	_clear_selection()
	selected = id
	_menu_anchor = at - origin()

func _activate(kind: ItemAction) -> void:
	if kind != ItemAction.SALVAGE: confirming_salvage = false
	match kind:
		ItemAction.PRIMARY:
			if not forging:
				apply_selected()
			elif _can_forge():
				notice = stage.enhance_gear(selected)
		ItemAction.SELL:
			notice = stage.sell_from_bag(selected)
			clear_empty_stack()
		ItemAction.FORGE:
			if forging or stage.progress.gear.levels.get(selected, 0) < Gear.RULES.MAX_LEVEL:
				forging = not forging
				notice = ""
		ItemAction.SALVAGE:
			if not stage.progress.gear.salvage_blocker(selected).is_empty(): return
			if not confirming_salvage:
				confirming_salvage = true
				return
			var result := stage.economy.salvage(stage.save, selected)
			if selected not in stage.progress.gear.owned: _clear_selection()
			confirming_salvage = false
			notice = result
			first_row = mini(first_row, max_first_row())

func _can_forge() -> bool:
	var progress := stage.progress
	var level: int = progress.gear.levels.get(selected, 0)
	var rules := Gear.RULES
	return rules.valid() and level < rules.MAX_LEVEL and progress.yen >= rules.yen[level] \
		and progress.inventory.get(Economy.STONE, 0) >= rules.stones[level]

func clear_empty_stack() -> void:
	if not stage.progress.inventory.has(selected):
		selected = ""
		first_row = mini(first_row, max_first_row())

func apply_selected() -> void:
	if selected in Economy.POTIONS or Economy.Tools.CATALOG.has(selected):
		if selected in Economy.POTIONS:
			stage.use_potion(selected)
			notice = hud.shop.message
		else:
			notice = stage.economy.activate(stage.save, selected)
		clear_empty_stack()
	elif Gear.is_gear(selected):
		if not stage.toggle_gear(selected):
			notice = "Lưu thất bại. Trang bị cũ được giữ lại."
		else:
			notice = ""

func draw_window() -> void:
	var p := origin()
	var progress = stage.progress
	hud.shop.frame(p,SIZE,"HÀNH TRANG",close_button())
	for i in VIEW_NAMES.size():
		hud.shop.button(side_tab(i), VIEW_NAMES[i], view == i)
	character.draw(hud, p)
	hud.shop.draw_wallet(wallet_position())
	if view == View.CHARACTER:
		character.draw_profile(hud, profile_origin())
		Tooltip.draw(hud, hovered, pointer)
		return
	var tabs := ["Tất cả", "Trang bị", "Khác"]
	for i in tabs.size():
		hud.shop.button(tab(i), tabs[i], filter == i)
	draw_grid()
	if filter == Filter.GEAR:
		gear_filter.draw(hud, p)
	hud.shop.button(batch_salvage_button(), "Tự phân giải", batch_salvage_open)
	hud.shop.button(sort_button(), "Thứ tự gốc" if sorted else "Sắp xếp", sorted)
	var count := "%d / %d ô" % [progress.used_slots, progress.bag_capacity]
	if filter == Filter.GEAR and gear_filter.catalog:
		count = "%d / %d món" % [progress.gear.owned.size(), Gear.ITEMS.size()]
	hud.shop.centered(count, Rect2(p + Vector2(900,616),Vector2(138,43)),17,GOLD)
	if not notice.is_empty():
		hud.text(notice, p + Vector2(SIZE.x * 0.5, SIZE.y + 28), 18, TEXT)
	if batch_salvage_open:
		_draw_batch_salvage()
		return
	Tooltip.draw(hud, hovered, pointer)
	_draw_menu()

func _draw_batch_salvage() -> void:
	var box := batch_salvage_box()
	hud.paper(box, Shop.DARK, 10, Shop.BORDER)
	hud.shop.centered("Tự phân giải", Rect2(box.position, Vector2(box.size.x, 43)), 24, GOLD)
	hud.shop.centered("Chọn độ hiếm cao nhất sẽ phân giải", Rect2(box.position + Vector2(0, 39), Vector2(box.size.x, 28)), 16, TEXT)
	for tier in Gear.RARITIES.size():
		hud.shop.button(batch_rarity_button(tier), Gear.RARITIES[tier].name, tier == batch_salvage_tier)
	var summary := "Chưa chọn độ hiếm."
	if batch_salvage_tier >= 0:
		var rarity: String = Gear.RARITIES[batch_salvage_tier].name
		summary = "%s trở xuống · %d món · +%d Mảnh nguyền" % [rarity, _batch_salvage_items.size(), _batch_salvage_shards]
	hud.shop.centered(summary, Rect2(box.position + Vector2(0, 214), Vector2(box.size.x, 24)), 17, GOLD)
	hud.shop.centered("Giữ đồ đang mặc, có ngọc, đã cường hóa hoặc khóa dòng.", Rect2(box.position + Vector2(0, 238), Vector2(box.size.x, 24)), 15, TEXT)
	hud.shop.button(batch_salvage_action(false), "Hủy")
	hud.shop.button(batch_salvage_action(true), "Phân giải", true, not _batch_salvage_items.is_empty())

func draw_item(id: String, center: Vector2, side: float) -> void:
	if Collection.ENTRIES.has(id):
		character.draw_slot(hud, id, center, side)
	else:
		Art.tile(hud, id, center, Shop.ACCENTS.get(id, GOLD), side, character.idle_time)

func draw_grid() -> void:
	var panel := grid_rect()
	hud.paper(panel, Color("69361f"), 10, Shop.BORDER)
	hud.paper(panel.grow(-4), Color("e4ba80"), 7, Color("ffda97"))
	var ids := contents()
	var start := first_row * COLUMNS
	var slots := slot_count(ids.size())
	var visible := visible_slots(slots)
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
		if Gear.is_gear(id) and not stage.progress.gear.can_toggle(id,stage.level):
			var lock := box.end - Vector2(10, 11)
			hud.draw_circle(lock, 11, Shop.DARK)
			hud.paper(Rect2(lock-Vector2(4,7),Vector2(8,10)),Shop.DARK,4,GOLD)
			hud.draw_rect(Rect2(lock-Vector2(6,1),Vector2(12,8)),GOLD)
			continue
		if Gear.is_gear(id) and stage.progress.gear.equipped.get(Gear.item(id).slot) == id:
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
	var last := max_first_row(slots)
	if last > 0:
		var track := _scroll_track()
		var thumb := maxf(24, track.size.y * VISIBLE_ROWS / (last + VISIBLE_ROWS))
		var offset := (track.size.y - thumb) * first_row / last
		hud.paper(track, Color("83533d"), 3, Shop.BORDER)
		hud.paper(Rect2(track.position + Vector2(0, offset), Vector2(track.size.x, thumb)), GOLD, 3, Shop.DARK)

func _draw_menu() -> void:
	var actions := _menu_actions()
	if actions.is_empty(): return
	var progress := stage.progress
	var box := _menu_box(actions.size())
	hud.paper(box, Shop.DARK, 7, Shop.BORDER)
	var level: int = progress.gear.levels.get(selected, 0)
	var rules := Gear.RULES
	var can_price := rules.valid() and level < rules.MAX_LEVEL
	if forging:
		var first_line := "Cường hóa +%d (%d%%)" % [level + 1, rules.chance[level]] if can_price else "Cường hóa"
		var second_line := "Đã đạt tối đa" if level >= rules.MAX_LEVEL else "Cấu hình cường hóa lỗi."
		if can_price:
			var stones: int = progress.inventory.get(Economy.STONE, 0)
			second_line = "%d Yên · %d đá (có %d)" % [rules.yen[level], rules.stones[level], stones]
		hud.shop.centered(first_line, Rect2(box.position, Vector2(box.size.x, 35)), 18, GOLD)
		hud.shop.centered(second_line, Rect2(box.position + Vector2(0, 33), Vector2(box.size.x, 28)), 16, TEXT)
	for i in actions.size():
		var caption := ""
		var available := true
		var primary := actions[i] == ItemAction.PRIMARY
		match actions[i]:
			ItemAction.PRIMARY:
				if forging:
					available = _can_forge()
					caption = "Đập +%d" % (level + 1) if available else "Chưa đủ hoặc đã tối đa"
				elif Gear.is_gear(selected):
					var worn: bool = progress.gear.equipped.get(Gear.item(selected).slot) == selected
					caption = "Tháo" if worn else "Mặc"
					primary = not worn
				elif selected in Economy.POTIONS:
					var delay: float = stage.economy.cooldown
					available = delay <= 0
					caption = "Dùng" if available else "Hồi %.1f giây" % delay
				else:
					available = progress.tools.remaining() == 0
					caption = "Dùng" if available else "Chờ hết ấn"
			ItemAction.SELL:
				caption = "Bán %d Yên" % Economy.CATALOG[selected].sell
				available = stage.near_vendor()
			ItemAction.FORGE:
				caption = "Quay lại" if forging else ("Cường hóa" if can_price else "Đã tối đa")
				available = forging or can_price
			ItemAction.SALVAGE:
				caption = progress.gear.salvage_blocker(selected)
				available = caption.is_empty()
				if available:
					var amount := Gear.AFFIXES.salvage_amount(Gear.item(selected).tier)
					caption = "Bấm lần nữa để xóa" if confirming_salvage else "Phân giải  ·  +%d mảnh" % amount
		hud.shop.button(_menu_row(box, i), caption, primary, available)
