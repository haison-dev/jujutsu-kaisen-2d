extends RefCounted

const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Art := preload("res://world/ui/hud_art.gd")
const GEMS := Gear.GEMS
const ROWS := 4

var hud: CampusHUD
var selected_gem := ""
var selected_slot := 0
var drilling := false
var wait_for_gem := false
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
	drilling = false
	wait_for_gem = false
	selected_slot = 0
	message = ""

func slot_button(at: Vector2, slot: int) -> Rect2:
	var step := 464.0 / GEMS.MAX_SOCKETS
	return Rect2(at + Vector2(22 + slot * step, 87), Vector2(step - 8, 73))

func list_rect(at: Vector2) -> Rect2:
	return Rect2(at + Vector2(22, 199), Vector2(456, ROWS * 49))

func gem_row(at: Vector2, index: int) -> Rect2:
	return Rect2(list_rect(at).position + Vector2(0, 49 * index), Vector2(456, 45))

func action(at: Vector2, merge: bool) -> Rect2:
	return Rect2(at + Vector2(22 if merge else 245, 457), Vector2(216 if merge else 233, 49))

func scroll(at: Vector2, point: Vector2, step: int) -> void:
	if not drilling and list_rect(at).has_point(point):
		first_row = clampi(first_row + step, 0, maxi(0, items.size() - ROWS))

func click(at: Vector2, id: String, point: Vector2) -> void:
	var stage := hud.g
	var gear := stage.progress.gear
	var capacity := 0 if id.is_empty() else gear.socket_count(id)
	var limit := 0 if id.is_empty() else Gear.socket_limit(id)
	for slot in limit:
		if slot_button(at, slot).has_point(point):
			if slot > capacity: return
			selected_slot = slot
			wait_for_gem = false
			drilling = slot >= capacity
			message = ""
			return
	if drilling:
		if action(at, true).has_point(point):
			select_item()
		elif action(at, false).has_point(point) and selected_slot == capacity and gear.can_drill(id):
			var result := stage.economy.drill_socket(stage.save, id)
			match result:
				OK:
					drilling = false
					wait_for_gem = true
					message = "Đã mở lỗ %d. Chọn ngọc để khảm." % (selected_slot + 1)
				FAILED:
					message = "Đục thất bại   ·   −%s Yên   ·   Giữ nguyên lỗ và ngọc" % hud.grouped(gear.drill_price(id))
				ERR_CANT_ACQUIRE_RESOURCE: message = "Không đủ Yên."
				ERR_UNAVAILABLE: select_item()
				_: message = "Không lưu được. Đã hoàn lại Yên."
		return
	for index in mini(ROWS, items.size() - first_row):
		if gem_row(at, index).has_point(point):
			wait_for_gem = false
			selected_gem = items[first_row + index]
			message = ""
			return
	var result := ERR_UNAVAILABLE
	var success := ""
	if action(at, true).has_point(point) and not selected_gem.is_empty():
		if stage.progress.inventory.get(selected_gem, 0) < GEMS.merge_quantity or GEMS.level_of(selected_gem) >= GEMS.maximum_level: return
		result = stage.economy.combine_gem(stage.save, selected_gem)
		success = "Đã ghép ngọc."
		if result == OK: selected_gem = GEMS.make_id(GEMS.type_of(selected_gem), GEMS.level_of(selected_gem) + 1)
	elif action(at, false).has_point(point) and not wait_for_gem and selected_slot < capacity:
		var filled: Dictionary = gear.sockets.get(id, {})
		if filled.has(selected_slot):
			if stage.progress.yen < GEMS.cost(filled[selected_slot]): return
			result = stage.economy.remove_gem(stage.save, id, selected_slot)
			success = "Đã trả ngọc về túi."
		else:
			if not gear.can_socket(id, selected_slot, selected_gem): return
			result = stage.economy.socket_gem(stage.save, id, selected_slot, selected_gem)
			success = "Đã khảm ngọc."
	else: return
	match result:
		OK:
			message = success
			stage.sync_equipment_stats()
			wait_for_gem = false
			refresh()
		ERR_UNAVAILABLE: message = "Chưa đủ điều kiện."
		ERR_OUT_OF_MEMORY: message = "Túi đồ đầy."
		_: message = "Chưa lưu được. Hãy thử lại."

func draw(at: Vector2, id: String) -> void:
	var panel := hud.shop
	var progress := hud.g.progress
	var gear := progress.gear
	var capacity := 0 if id.is_empty() else gear.socket_count(id)
	var limit := 0 if id.is_empty() else Gear.socket_limit(id)
	var filled: Dictionary = gear.sockets.get(id, {})
	hud.Look.panel(hud, Rect2(at, Vector2(500, 525)))
	if id.is_empty():
		panel.label("Ghép ngọc", at + Vector2(22, 43), 23, panel.GOLD)
	else:
		hud.bag.draw_item(id, at + Vector2(56, 51), 64)
		var rarity := Gear.rarity(id)
		panel.label(Gear.item(id).name, at + Vector2(106, 40), 22, rarity.color)
		var info := "%s   ·   Cấp %d   ·   Mở %d/%d lỗ" % [rarity.name, gear.required_level(id), capacity, limit]
		panel.label(info, at + Vector2(106, 70), 16, panel.CREAM)
	if limit == 0:
		var note := "Chọn trang bị để khảm ngọc." if id.is_empty() else "Trang bị này không thể đục lỗ."
		panel.centered(note, Rect2(at + Vector2(22, 92), Vector2(456, 60)), 18, panel.CREAM)
	for slot in limit:
		_draw_slot(at, slot, capacity, filled.get(slot, ""))
	if drilling:
		_draw_drill(at, id)
		return
	_draw_inventory(at)
	_draw_actions(at, id, capacity, filled.get(selected_slot, ""))

func _draw_slot(at: Vector2, slot: int, capacity: int, gem: String) -> void:
	var panel := hud.shop
	var box := slot_button(at, slot)
	var center := box.get_center() - Vector2(0, 13)
	var chosen := selected_slot == slot and (slot < capacity or drilling)
	hud.Look.card(hud, box, chosen)
	var caption := "Trống"
	var color := panel.CREAM
	if slot >= capacity:
		if slot == capacity:
			hud.text("+", center + Vector2(0, 11), 36, panel.GOLD, 5)
			caption = "Đục lỗ"
			color = panel.GOLD
		else:
			hud.Look.lock(hud, center, 27)
			caption = "Lỗ %d" % (slot + 1)
			color = Color("cfb59b")
	elif gem.is_empty():
		hud.draw_circle(center, 16, panel.BORDER, true, -1, true)
		hud.draw_circle(center, 13, panel.DARK, true, -1, true)
	else:
		Art.item(hud, gem, center, 41)
		caption = "Cấp %d" % GEMS.level_of(gem)
		color = GEMS.color_of(gem)
	panel.centered(caption, box.grow_individual(-3,-43,-3,-4), 16, color)

func _draw_drill(at: Vector2, id: String) -> void:
	var panel := hud.shop
	var progress := hud.g.progress
	var price := progress.gear.drill_price(id)
	var balance := progress.yen - price
	var box := Rect2(at + Vector2(22, 174), Vector2(456, 219))
	hud.Look.card(hud, box)
	var chance := progress.gear.drill_chance(id)
	panel.centered("Đục lỗ thứ %d" % (selected_slot + 1), Rect2(box.position + Vector2(0, 9), Vector2(456, 38)), 24, panel.GOLD)
	var bar := Rect2(box.position + Vector2(32, 57), Vector2(392, 30))
	hud.Look.bar(hud, bar, chance / 100.0, [Color("ffdf5f"), Color("eb860d")], 6)
	hud.text("Thành công %d%%" % chance, bar.get_center() + Vector2(0, 7), 20, Color.WHITE, 6)
	hud.draw_line(box.position + Vector2(25, 104), box.position + Vector2(431, 104), panel.BORDER)
	Art.item(hud, "yen", box.position + Vector2(46, 136), 29)
	panel.label("Phí mỗi lần", box.position + Vector2(69, 143), 18, panel.CREAM)
	panel.label("Còn lại" if balance >= 0 else "Còn thiếu", box.position + Vector2(33, 183), 18, panel.CREAM)
	panel.label(hud.grouped(price) + " Yên", box.position + Vector2(248, 143), 20, panel.GOLD)
	panel.label(hud.grouped(absi(balance)) + " Yên", box.position + Vector2(248, 183), 20, panel.GOLD if balance >= 0 else panel.RED)
	var hint := "Thất bại vẫn mất phí. Lỗ và ngọc cũ được giữ nguyên." if chance < 100 else "Lỗ đầu tiên chắc chắn thành công."
	panel.centered(message if message else hint, Rect2(at + Vector2(22, 404), Vector2(456, 42)), 18, panel.CREAM if message.is_empty() else panel.RED)
	panel.button(action(at, true), "Hủy")
	panel.button(action(at, false), "Xác nhận đục lỗ" if balance >= 0 else "Chưa đủ Yên", true, balance >= 0)

func _draw_inventory(at: Vector2) -> void:
	var panel := hud.shop
	var progress := hud.g.progress
	panel.label("Ngọc trong túi", at + Vector2(22, 186), 17, panel.GOLD)
	if items.size() > ROWS:
		panel.label("%d–%d / %d" % [first_row + 1, mini(first_row + ROWS, items.size()), items.size()], at + Vector2(371, 186), 15, panel.CREAM)
	if items.is_empty():
		panel.centered("Chưa có ngọc trong túi.", list_rect(at), 19, panel.CREAM)
	for index in mini(ROWS, items.size() - first_row):
		var gem := items[first_row + index]
		var box := gem_row(at, index)
		hud.Look.card(hud, box, gem == selected_gem)
		Art.item(hud, gem, box.position + Vector2(26, 22), 34)
		panel.label(GEMS.name_of(gem), box.position + Vector2(54, 28), 16, panel.CREAM)
		panel.centered("×%d" % progress.inventory.get(gem, 0), Rect2(box.end - Vector2(72, 45), Vector2(68, 45)), 17, panel.CREAM)

func _draw_actions(at: Vector2, id: String, capacity: int, mounted: String) -> void:
	var panel := hud.shop
	var progress := hud.g.progress
	var count: int = progress.inventory.get(selected_gem, 0)
	var merge_ready := count >= GEMS.merge_quantity and GEMS.level_of(selected_gem) < GEMS.maximum_level
	var caption := "Khảm ngọc"
	var ready := false
	var hint := ""
	if not mounted.is_empty():
		ready = progress.yen >= GEMS.cost(mounted)
		caption = "Tháo · %d Yên" % GEMS.cost(mounted)
		hint = GEMS.effect(mounted) if ready else "Chưa đủ Yên để tháo ngọc."
	elif not selected_gem.is_empty():
		ready = selected_slot < capacity and progress.gear.can_socket(id, selected_slot, selected_gem)
		hint = GEMS.effect(selected_gem)
		if selected_slot < capacity and not ready: hint = "Mỗi món chỉ khảm được một viên cùng loại."
	if capacity == 0 and not id.is_empty(): hint = "Chọn Đục lỗ để mở lỗ khảm đầu tiên."
	panel.centered(message if message else hint, Rect2(at + Vector2(22, 404), Vector2(456, 42)), 18, panel.GOLD)
	panel.button(action(at, true), "Ghép · %d viên" % GEMS.merge_quantity, false, merge_ready)
	panel.button(action(at, false), caption, true, ready and not wait_for_gem)
