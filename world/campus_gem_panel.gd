extends RefCounted

const Gear := preload("res://world/hunt_equipment.gd")
const Art := preload("res://world/hud_art.gd")
const GEMS := Gear.GEMS
const ROWS := 4

var hud: CampusHUD
var selected_gem := ""
var selected_slot := 0
var first_row := 0
var items: Array[String] = []
var message := ""

func _init(owner: CampusHUD) -> void:
	hud = owner

func refresh() -> void:
	items.clear()
	for id: String in hud.g.progress.inventory:
		if GEMS.is_gem(id): items.append(id)
	items.sort_custom(_gem_order)
	first_row = clampi(first_row, 0, maxi(0, items.size() - ROWS))
	if selected_gem not in items: selected_gem = items[0] if not items.is_empty() else ""

func _gem_order(first: String, second: String) -> bool:
	var first_type := GEMS.type_of(first)
	var second_type := GEMS.type_of(second)
	if first_type == second_type: return GEMS.level_of(first) < GEMS.level_of(second)
	return first_type < second_type

func select_item() -> void:
	selected_slot = 0
	message = ""

func slot_button(at: Vector2, slot: int) -> Rect2:
	return Rect2(at + Vector2(22 + slot * 154, 104), Vector2(146, 60))

func list_rect(at: Vector2) -> Rect2:
	return Rect2(at + Vector2(22, 199), Vector2(456, ROWS * 49))

func gem_row(at: Vector2, index: int) -> Rect2:
	return Rect2(list_rect(at).position + Vector2(0, 49 * index), Vector2(456, 45))

func action(at: Vector2, merge: bool) -> Rect2:
	return Rect2(at + Vector2(22 if merge else 245, 457), Vector2(216 if merge else 233, 49))

func scroll(at: Vector2, point: Vector2, step: int) -> void:
	if list_rect(at).has_point(point):
		first_row = clampi(first_row + step, 0, maxi(0, items.size() - ROWS))

func click(at: Vector2, id: String, point: Vector2) -> void:
	var stage := hud.g
	var gear := stage.progress.gear
	var capacity: int = 0 if id.is_empty() else Gear.rarity(id).sockets
	for slot in capacity:
		if slot_button(at, slot).has_point(point):
			selected_slot = slot
			message = ""
			return
	for index in mini(ROWS, items.size() - first_row):
		if gem_row(at, index).has_point(point):
			selected_gem = items[first_row + index]
			message = ""
			return
	var result := ERR_UNAVAILABLE
	var success := ""
	if action(at, true).has_point(point) and not selected_gem.is_empty():
		result = stage.economy.combine_gem(stage.save, selected_gem)
		success = "Đã ghép ngọc."
		if result == OK: selected_gem = GEMS.make_id(GEMS.type_of(selected_gem), GEMS.level_of(selected_gem) + 1)
	elif action(at, false).has_point(point) and selected_slot < capacity:
		var filled: Dictionary = gear.sockets.get(id, {})
		if filled.has(selected_slot):
			result = stage.economy.remove_gem(stage.save, id, selected_slot)
			success = "Đã trả ngọc về túi."
		else:
			result = stage.economy.socket_gem(stage.save, id, selected_slot, selected_gem)
			success = "Đã khảm ngọc."
	else: return
	match result:
		OK:
			message = success
			stage.sync_equipment_stats()
			refresh()
		ERR_UNAVAILABLE: message = "Chưa đủ điều kiện."
		ERR_OUT_OF_MEMORY: message = "Túi đồ đầy."
		_: message = "Chưa lưu được. Hãy thử lại."

func draw(at: Vector2, id: String) -> void:
	var panel := hud.shop
	var progress := hud.g.progress
	var gear := progress.gear
	var capacity: int = 0 if id.is_empty() else Gear.rarity(id).sockets
	var filled: Dictionary = gear.sockets.get(id, {})
	hud.paper(Rect2(at, Vector2(500, 525)), Color("f2d9b2"), 10, panel.BORDER)
	var title := "Ngọc trong túi" if id.is_empty() else String(Gear.item(id).name)
	panel.label(title, at + Vector2(22, 42), 22, panel.RED)
	var info := "Trang bị từ độ hiếm Hiếm có ô khảm." if capacity == 0 else "Ô khảm %d / %d · Tối đa %d ngọc cùng loại có hiệu lực" % [filled.size(), capacity, GEMS.active_per_type]
	panel.label(info, at + Vector2(22, 74), 16, panel.DARK)
	for slot in capacity:
		var box := slot_button(at, slot)
		var gem: String = filled.get(slot, "")
		if gem.is_empty():
			panel.button(box, "Ô %d · Trống" % (slot + 1), selected_slot == slot)
		else:
			hud.paper(box, panel.DARK, 5, panel.GOLD if selected_slot == slot else panel.BORDER)
			Art.item(hud, gem, box.position + Vector2(26, 30), 41)
			panel.label("Cấp %d" % GEMS.level_of(gem), box.position + Vector2(55, 37), 19, GEMS.color_of(gem))
	for index in mini(ROWS, items.size() - first_row):
		var gem := items[first_row + index]
		var box := gem_row(at, index)
		hud.paper(box, Color("e2bb81") if gem == selected_gem else Color("ead1a8"), 5, panel.RED if gem == selected_gem else panel.BORDER)
		Art.item(hud, gem, box.position + Vector2(26, 22), 34)
		panel.label(GEMS.name_of(gem), box.position + Vector2(54, 28), 16, panel.DARK)
		panel.centered("×%d" % progress.inventory.get(gem, 0), Rect2(box.end - Vector2(72, 45), Vector2(68, 45)), 17, panel.DARK)
	if items.size() > ROWS:
		panel.label("%d–%d / %d" % [first_row + 1, mini(first_row + ROWS, items.size()), items.size()], at + Vector2(368, 190), 15, panel.DARK)
	if items.is_empty(): panel.centered("Chưa có ngọc trong túi.", list_rect(at), 19, panel.DARK)
	var count: int = progress.inventory.get(selected_gem, 0)
	var merge_ready := count >= GEMS.merge_quantity and GEMS.level_of(selected_gem) < GEMS.maximum_level
	var mounted: String = filled.get(selected_slot, "")
	var caption := "Tháo · %d Yên" % GEMS.cost(mounted) if not mounted.is_empty() else "Khảm ngọc"
	var ready := progress.yen >= GEMS.cost(mounted) if not mounted.is_empty() else (capacity > 0 and gear.can_socket(id, selected_slot, selected_gem))
	var detail_gem := mounted if not mounted.is_empty() else selected_gem
	var hint := message if not message.is_empty() else (GEMS.effect(detail_gem) if not detail_gem.is_empty() else "")
	panel.label(hint, at + Vector2(22, 431), 18, panel.RED)
	panel.button(action(at, true), "Ghép · %d viên" % GEMS.merge_quantity, false, merge_ready)
	panel.button(action(at, false), caption, true, ready)
