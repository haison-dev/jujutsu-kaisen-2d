extends RefCounted

const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Art := preload("res://world/ui/hud_art.gd")
const Tooltip := preload("res://world/ui/inventory/campus_item_tooltip.gd")
const GemPanel := preload("res://world/ui/inventory/campus_gem_panel.gd")
const RULES := Gear.RULES
const Preview := preload("res://world/ui/inventory/forge_preview.gd")
enum Mode { ENHANCE, REROLL, GEMS }
const TABS := ["Cường hóa", "Tẩy dòng", "Đục lỗ / Khảm"]
const COLUMNS := 5
const ROWS := 4

var hud: CampusHUD
var open := false
var selected := ""
var message := ""
var items: Array[String] = []
var first_row := 0
var mode := Mode.ENHANCE
var gem_mode: bool:
	get: return mode == Mode.GEMS
var worn_only := false
var gems: GemPanel
var preview: Preview

func _init(owner_hud: CampusHUD) -> void:
	hud = owner_hud
	gems = GemPanel.new(hud)
	preview = Preview.new(hud)

func toggle() -> void:
	open = not open
	message = ""
	worn_only = false
	mode = Mode.ENHANCE
	selected = ""
	items.clear()
	if not open: return
	_refresh_items()
	gems.refresh()

func _refresh_items() -> void:
	var gear := hud.g.progress.gear
	items.clear()
	for id in gear.owned:
		if not gear.can_use(id): continue
		if worn_only and gear.equipped.get(Gear.item(id).slot) != id: continue
		items.append(id)
	if selected not in items: selected = items.front() if not items.is_empty() else ""
	first_row = 0 if selected.is_empty() else mini(floori(items.find(selected) / float(COLUMNS)), _last_row())
	gems.select_item()
	message = ""

func show_item(id: String) -> void:
	if not open: toggle()
	worn_only = false
	selected = id
	mode = Mode.ENHANCE
	_refresh_items()

func show_gems(id: String) -> void:
	show_item(id)
	mode = Mode.GEMS

func _last_row() -> int:
	return maxi(0, ceili(items.size() / float(COLUMNS)) - ROWS)

func _inventory_origin() -> Vector2:
	return hud.shop.origin() + Vector2(562, 90)

func cell(i: int) -> Rect2:
	var offset := Vector2(i % COLUMNS, floori(i / float(COLUMNS))) * Vector2(94, 89)
	return Rect2(_inventory_origin() + Vector2(19, 59) + offset, Vector2.ONE * 78)

func _filter_button(worn: bool) -> Rect2:
	return Rect2(_inventory_origin() + Vector2(355 if worn else 229, 4), Vector2(124, 40))

func action(attempts := 1) -> Rect2:
	return Preview.action(preview_origin(), attempts)

func reroll_button() -> Rect2:
	return Rect2(preview_origin() + Vector2(32, 441), Vector2(436, 54))

func lock_button(index: int) -> Rect2:
	return Rect2(preview_origin() + Vector2(350, 201 + index * 34), Vector2(121, 31))

func scroll(point: Vector2, step: int) -> void:
	if Rect2(_inventory_origin(), Vector2(508, 424)).has_point(point):
		first_row = clampi(first_row + step, 0, _last_row())
	elif gem_mode:
		gems.scroll(preview_origin(), point, step)

func tab_button(index: int) -> Rect2:
	return Rect2(hud.shop.origin() + Vector2(1092, 98 + index * 62), Vector2(171, 53))

func mode_button(gems_tab: bool) -> Rect2:
	return tab_button(Mode.GEMS if gems_tab else Mode.ENHANCE)

func preview_origin() -> Vector2:
	return hud.shop.origin() + Vector2(42, 90)

func available(attempts := 1) -> bool:
	return Economy.can_enhance(hud.g.progress, selected, attempts)

func click(point: Vector2) -> void:
	if hud.shop.close_button().has_point(point):
		toggle()
		return
	for index in TABS.size():
		if tab_button(index).has_point(point):
			mode = index as Mode
			message = ""
			gems.select_item()
			return
	for worn in [false, true]:
		if _filter_button(worn).has_point(point):
			worn_only = worn
			_refresh_items()
			return
	for i in clampi(items.size() - first_row * COLUMNS, 0, COLUMNS * ROWS):
		if cell(i).has_point(point):
			selected = items[first_row * COLUMNS + i]
			message = ""
			gems.select_item()
			return
	if gem_mode:
		gems.click(preview_origin(), selected, point)
		return
	if selected.is_empty(): return
	if mode == Mode.ENHANCE:
		for attempts: int in [1, RULES.BATCH]:
			if action(attempts).has_point(point) and available(attempts):
				message = hud.g.enhance_gear(selected, attempts)
				return
		return
	var lines: Dictionary = hud.g.progress.gear.affixes.get(selected, {})
	for index in lines.size():
		if not lock_button(index).has_point(point): continue
		var result := hud.g.economy.toggle_affix_lock(hud.g.save, selected, lines.keys()[index])
		message = "Đã lưu khóa dòng." if result == OK else "Chưa lưu được dòng phụ."
		return
	if lines.size() > int(hud.g.progress.gear.locks.has(selected)) and reroll_button().has_point(point):
		message = hud.g.economy.reroll_affixes(hud.g.save, selected)
		hud.g.sync_equipment_stats()

func draw() -> void:
	var panel := hud.shop
	var p := panel.origin()
	panel.frame(p, panel.PANEL, "CƯỜNG HÓA", panel.close_button())
	panel.draw_wallet(panel.wallet_position())
	for i in TABS.size(): hud.Look.side(hud, tab_button(i), TABS[i], mode == i)
	var mouse := hud.get_local_mouse_position()
	var hovered := _draw_inventory(mouse)
	var at := preview_origin()
	var hint := "×5 trừ đủ Yên và đá cho 5 lượt, chỉ tăng tối đa 1 cấp."
	if gem_mode:
		gems.draw(at, selected)
		if gems.drilling:
			hint = "Lỗ sau tốn nhiều Yên hơn và khó đục hơn."
		else:
			hint = "Mỗi loại tính %d viên cấp cao nhất đang mặc." % Gear.GEMS.active_per_type
	elif selected.is_empty():
		panel.centered("Chọn trang bị từ túi đồ.", Rect2(at, Vector2(500, 506)), 22, panel.CREAM)
		hint = "Chọn Tất cả để xem các món trong túi." if worn_only else ""
	elif mode == Mode.REROLL:
		_draw_affixes(at)
		hint = _line_hint(mouse)
		if hint.is_empty(): hint = "Dòng đã khóa được giữ nguyên khi tẩy."
	else:
		preview.draw(at, selected)
		if hud.g.progress.gear.levels.get(selected, 0) >= RULES.MAX_LEVEL: hint = "Chọn trang bị khác để tiếp tục."
	panel.centered(message if message else hint, Rect2(at + Vector2(0, 527), Vector2(500, 36)), 18, panel.GOLD)
	if hovered: Tooltip.draw(hud, hovered, mouse)

func _draw_inventory(mouse: Vector2) -> String:
	var at := _inventory_origin()
	var panel := hud.shop
	var gear := hud.g.progress.gear
	hud.Look.panel(hud, Rect2(at, Vector2(508, 424)))
	panel.label("Trang bị   %d" % items.size(), at + Vector2(18, 32), 21, panel.GOLD)
	hud.Look.filter(hud, _filter_button(false), "Tất cả", not worn_only)
	hud.Look.filter(hud, _filter_button(true), "Đang mặc", worn_only)
	var hovered := ""
	for i in COLUMNS * ROWS:
		var box := cell(i)
		var index := first_row * COLUMNS + i
		if index >= items.size():
			hud.Look.slot(hud, box)
			continue
		var id := items[index]
		if box.has_point(mouse): hovered = id
		if selected == id: hud.Look.plate(hud, box.grow(4), 7, hud.Look.AMBER, hud.Look.AMBER, hud.Look.LIGHT)
		hud.bag.draw_item(id, box.get_center(), box.size.x)
		hud.text("Cấp %d" % gear.required_level(id), box.end - Vector2(39, 5), 14, Color.WHITE, 5)
		if gear.equipped.get(Gear.item(id).slot) == id:
			hud.Look.ring(hud, box.position + Vector2(67, 11), 11, Color("356321"))
			hud.Look.check(hud, box.position + Vector2(67, 11), 14)
	if _last_row() > 0:
		var track := Rect2(at + Vector2(490, 57), Vector2(6, 349))
		hud.draw_rect(track, hud.Look.INK)
		var step := track.size.y / (_last_row() + ROWS)
		hud.draw_rect(Rect2(track.position + Vector2(0, step * first_row), Vector2(6, step * ROWS)), hud.Look.AMBER)
	_draw_materials(at + Vector2(0, 437))
	return hovered

func _draw_materials(at: Vector2) -> void:
	var panel := hud.shop
	hud.Look.panel(hud, Rect2(at, Vector2(508, 123)))
	panel.label("Vật phẩm", at + Vector2(18, 28), 20, panel.GOLD)
	for i in 2:
		var id: String = [Economy.STONE, Economy.SHARD][i]
		var center := at + Vector2(50 + 244 * i, 76)
		Art.tile(hud, id, center, panel.GOLD, 62)
		panel.label(Tooltip.supply_name(id), center + Vector2(46, -3), 18)
		panel.label(hud.grouped(hud.g.progress.inventory.get(id, 0)), center + Vector2(46, 23), 20, panel.GOLD)

func _line_hint(mouse: Vector2) -> String:
	var gear := hud.g.progress.gear
	var lines: Dictionary = gear.affixes.get(selected, {})
	for i in lines.size():
		if not lock_button(i).grow_side(SIDE_LEFT, 324).has_point(mouse): continue
		var stat: String = lines.keys()[i]
		var row := Gear.item(selected)
		if stat not in Gear.AFFIXES.lines_for(row.slot, row.tier):
			return "Dòng cũ không còn rơi ở phẩm này. Khóa để giữ lại."
		var limits := Gear.AFFIXES.line_range(stat, row.tier, gear.bands.get(selected, 1))
		return ("%s khi tẩy   %.2f%% – %.2f%%" % [Gear.STAT_NAMES[stat], limits.x * 100, limits.y * 100]).replace(".", ",")
	return ""

func _draw_affixes(p: Vector2) -> void:
	var panel := hud.shop
	var progress := hud.g.progress
	var gear := progress.gear
	hud.Look.panel(hud, Rect2(p, Vector2(500, 525)))
	hud.Look.card(hud, Rect2(p + Vector2(10, 10), Vector2(480, 108)))
	hud.bag.draw_item(selected, p + Vector2(72,64), 78)
	panel.label(Gear.item(selected).name, p + Vector2(132, 55), 23, Gear.rarity(selected).color)
	panel.label("%s · Cấp %d" % [Gear.rarity(selected).name, gear.required_level(selected)], p + Vector2(132, 86), 18, panel.CREAM)
	panel.label("Chọn một dòng để giữ lại khi tẩy.", p + Vector2(32, 148), 18, panel.CREAM)
	var lines: Dictionary = gear.affixes.get(selected, {})
	var locked: String = gear.locks.get(selected, "")
	var count: int = Gear.AFFIXES.lines_per_rarity[Gear.item(selected).tier]
	var subtitle := "Dòng phụ  ·  %d" % lines.size() if count > 0 else "Không có dòng phụ"
	if lines.size() < count: subtitle += "   ·   Tẩy để nhận đủ %d dòng" % count
	panel.label(subtitle, p + Vector2(32, 182), 17, panel.GOLD)
	for index in lines.size():
		var id: String = lines.keys()[index]
		panel.label(Gear.line_text(id, lines[id]), p + Vector2(32, 223 + index * 34), 17, panel.CREAM)
		panel.button(lock_button(index), "Bỏ khóa" if locked == id else "Khóa", locked == id)
	if not lines.is_empty():
		var price := Gear.AFFIXES.reroll_price(Gear.item(selected).tier, not locked.is_empty())
		panel.label("Tẩy dòng   %d Yên · %d mảnh" % [price.x, price.y], p + Vector2(32, 390), 17, panel.CREAM)
		panel.button(reroll_button(), "Tẩy dòng", false, lines.size() > int(not locked.is_empty()))
