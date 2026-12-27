extends RefCounted

const Economy := preload("res://world/equipment/hunt_economy.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Sets := Gear.ShopSets
const BROWSE := Rect2(368, 442, 316, 162)
const Tooltip := preload("res://world/ui/inventory/campus_item_tooltip.gd")
const Art := preload("res://world/ui/hud_art.gd")
const Look := preload("res://world/ui/hud_look.gd")
enum Tab { ALL, GEAR, SUPPLIES, SPECIAL }
const LABELS := ["Tất cả", "Trang bị", "Vật phẩm", "Đặc biệt"]
const COLUMNS := 4
const ROWS := 3
const DETAIL := Rect2(698, 96, 374, 508)
const BUY := Rect2(887, 532, 164, 52)
const BAG := Rect2(719, 532, 154, 52)
const LESS := Rect2(726, 402, 48, 44)
const MORE := Rect2(888, 402, 48, 44)
const MAXIMUM := Rect2(950, 402, 94, 44)
const MINT := Color("9debba")

var tab := Tab.ALL
var products: Array[String] = []
var selected := ""
var quantity := 1
var purchased := ""
var profession: StringName
var band := 1
var current := 1

func open(stage: CampusGame) -> void:
	profession = stage.class_id
	current = Gear.AFFIXES.band_for(stage.level)
	band = current
	select_tab(Tab.ALL)

func select_tab(next: Tab) -> void:
	tab = next
	products.clear()
	if tab in [Tab.ALL, Tab.SUPPLIES]: products.append_array(Economy.POTIONS)
	if tab in [Tab.ALL, Tab.SPECIAL]: products.append_array([Economy.REVIVE, Economy.BAG])
	if tab in [Tab.ALL, Tab.GEAR]:
		products.append_array(Sets.stock(profession, band))
	_select(products[0])

func _select(id: String) -> void:
	selected = id
	quantity = 1
	purchased = ""

func side_tab(index: int) -> Rect2:
	return Rect2(1092, 98 + index * 62, 172, 53)

func band_button(index: int) -> Rect2:
	return Rect2(40 + 72 * index, 164, 68, 42)

func cell(index: int) -> Rect2:
	if tab == Tab.GEAR:
		return Rect2(40 + (index % 3) * 218, 219 + floori(index / 3.0) * 198, 207, 187)
	return Rect2(40 + (index % COLUMNS) * 164, 96 + floori(float(index) / COLUMNS) * 173, 152, 162)

func total_price() -> int:
	return Economy.shop_price(selected) * quantity

func _can_wear(stage: CampusGame) -> bool:
	return not purchased.is_empty() and stage.progress.gear.can_toggle(purchased, stage.level)

func _blocker(stage: CampusGame) -> String:
	var progress := stage.progress
	if Gear.is_gear(selected):
		var reason := Economy.gear_blocker(selected, stage.class_id, stage.level)
		if not reason.is_empty(): return reason
	if total_price() > progress.yen:
		return "Còn thiếu %s Yên" % CampusHUD.grouped(total_price() - progress.yen)
	if selected == Economy.BAG:
		return "Túi đã mở tối đa" if progress.bag_upgrades >= progress.MAX_UPGRADES else ""
	if Gear.is_gear(selected):
		if progress.used_slots >= progress.bag_capacity: return "Túi đã đầy"
	elif not progress.can_add_stack(selected):
		return "Túi đã đầy"
	return ""

# All hit boxes are relative to the shop frame, including the four side tabs.
func click(shop, point: Vector2) -> void:
	var stage: CampusGame = shop.stage
	var local: Vector2 = point - shop.origin()
	if tab == Tab.ALL and BROWSE.has_point(local):
		select_tab(Tab.GEAR)
		shop.remaining = 0.0
		return
	if tab == Tab.GEAR:
		for i in Sets.bands.size():
			if not band_button(i).has_point(local): continue
			if band != Sets.bands[i]:
				var index := products.find(selected)
				band = Sets.bands[i]
				select_tab(Tab.GEAR)
				_select(products[index])
				shop.remaining = 0.0
			return
	for i in LABELS.size():
		if side_tab(i).has_point(local):
			select_tab(i as Tab)
			shop.remaining = 0.0
			return
	for i in products.size():
		if cell(i).has_point(local):
			if selected != products[i]:
				_select(products[i])
				shop.remaining = 0.0
			return
	if BAG.has_point(local):
		var id := purchased
		var equip := _can_wear(stage)
		shop.toggle()
		shop.hud.bag.show_purchase(id, equip)
		return
	if BUY.has_point(local):
		var reason := _blocker(stage)
		if not reason.is_empty():
			shop.notify_player(reason)
			return
		var gear := stage.progress.gear
		var before := gear.owned.size()
		var yen := stage.progress.yen
		stage.buy(selected, quantity)
		if stage.progress.yen == yen: return
		if gear.owned.size() > before: purchased = gear.owned.back()
		elif selected != Economy.BAG: purchased = selected
		quantity = 1
		return
	var limit := Economy.purchase_limit(selected)
	if limit == 1: return
	if LESS.has_point(local): quantity = maxi(1, quantity - 1)
	elif MORE.has_point(local): quantity = mini(limit, quantity + 1)
	elif MAXIMUM.has_point(local):
		quantity = clampi(floori(float(stage.progress.yen) / Economy.shop_price(selected)), 1, limit)
	else: return
	shop.remaining = 0.0

func _title(id: String) -> String:
	return Gear.item(id).name if Gear.is_gear(id) else Tooltip.supply_name(id)

func _tint(shop, id: String) -> Color:
	return Gear.rarity(id).color if Gear.is_gear(id) else shop.ACCENTS[id]

# The catalog shows a fresh piece, even if the same template is already enhanced.
func _icon(hud: CampusHUD, id: String, center: Vector2, size: float, color: Color) -> void:
	Look.slot(hud, Rect2(center - Vector2.ONE * size * 0.5, Vector2.ONE * size), color, true)
	Art.item(hud, id, center, size - 9)

func _set_header(shop, origin: Vector2) -> void:
	var hud: CampusHUD = shop.hud
	var at := origin + Vector2(40, 96)
	var center := at + Vector2(30, 29)
	Look.ring(hud, center, 27)
	hud.icon(0, center, 24, true)
	shop.label("Bộ " + Sets.NAMES[profession], at + Vector2(70, 26), 25, shop.GOLD)
	shop.label(Gear.CLASSES[profession] + "   ·   6 món", at + Vector2(70, 51), 17, shop.CREAM)
	shop.centered("Cấp " + Sets.interval(band), Rect2(at + Vector2(368, 0), Vector2(274, 29)), 22, shop.GOLD)
	var status := "Đúng bậc hiện tại" if band == current else ("Chưa đủ cấp" if band > current else "Bậc thấp hơn")
	shop.centered(status, Rect2(at + Vector2(368, 29), Vector2(274, 29)), 17, shop.RED if band > current else MINT)
	for i in Sets.bands.size():
		var box := band_button(i)
		box.position += origin
		var from_level := Sets.bands[i]
		Look.filter(hud, box, Sets.interval(from_level), band == from_level)
		if current == from_level:
			hud.draw_circle(box.get_center() + Vector2(0, -21), 4, MINT, true, -1, true)

func _set_card(shop, box: Rect2, id: String) -> void:
	var hud: CampusHUD = shop.hud
	var at := box.position
	var row := Gear.item(id)
	var tint := _tint(shop, id)
	var price := Economy.shop_price(id)
	_icon(hud, id, at + Vector2(104, 51), 82, tint)
	shop.label(Gear.SLOTS[row.slot], at + Vector2(12, 25), 16, shop.MUTED)
	if selected == id:
		Look.ring(hud, at + Vector2(183, 23), 13, Color("356321"))
		Look.check(hud, at + Vector2(183, 23), 16)
	shop.centered(row.name, Rect2(at + Vector2(5, 95), Vector2(197, 26)), 20, shop.CREAM)
	shop.centered(_primary(id), Rect2(at + Vector2(5, 120), Vector2(197, 25)), 17, MINT)
	hud.draw_line(at + Vector2(14, 149), at + Vector2(193, 149), Color("865c31"))
	Art.item(hud, "yen", at + Vector2(74, 168), 26)
	shop.centered(hud.grouped(price), Rect2(at + Vector2(90, 152), Vector2(68, 32)), 19, shop.GOLD if hud.g.progress.yen >= price else shop.RED)

func _grid(shop, origin: Vector2) -> void:
	var hud: CampusHUD = shop.hud
	var mouse := hud.get_local_mouse_position()
	for i in LABELS.size():
		Look.side(hud, Rect2(origin + side_tab(i).position, side_tab(i).size), LABELS[i], tab == i)
	if tab == Tab.GEAR: _set_header(shop, origin)
	if tab == Tab.ALL:
		var box := Rect2(origin + BROWSE.position, BROWSE.size)
		Look.card(hud, box, box.has_point(mouse))
		shop.centered("Bộ %s   ·   Cấp %s" % [Sets.NAMES[profession], Sets.interval(band)], Rect2(box.position + Vector2(8, 16), Vector2(300, 38)), 22, shop.GOLD)
		shop.centered(Gear.CLASSES[profession] + "   ·   6 món", Rect2(box.position + Vector2(8, 53), Vector2(300, 30)), 18, shop.CREAM)
		shop.button(Rect2(box.position + Vector2(43, 94), Vector2(230, 48)), "Xem bộ theo cấp")
	for i in (products.size() if tab in [Tab.ALL, Tab.GEAR] else ROWS * COLUMNS):
		var box := cell(i)
		box.position += origin
		if i >= products.size():
			Look.panel(hud, box, Color("57391e"))
			continue
		var id := products[i]
		Look.card(hud, box, selected == id)
		if box.has_point(mouse): hud.draw_rect(box.grow(-4), Color("ffcc5336"))
		if tab == Tab.GEAR:
			_set_card(shop, box, id)
			continue
		var at := box.position
		var tint := _tint(shop, id)
		var cost := Economy.shop_price(id)
		_icon(hud, id, at + Vector2(76, 49), 74, tint)
		if selected == id:
			Look.ring(hud, at + Vector2(130, 21), 13, Color("356321"))
			Look.check(hud, at + Vector2(130, 21), 16)
		shop.centered(_title(id), Rect2(at + Vector2(5, 88), Vector2(142, 31)), 18, shop.CREAM)
		hud.draw_line(at + Vector2(12, 121), at + Vector2(140, 121), Color("865c31"))
		Art.item(hud, "yen", at + Vector2(49, 141), 26)
		shop.centered(hud.grouped(cost), Rect2(at + Vector2(66, 125), Vector2(55, 32)), 19, shop.GOLD if hud.g.progress.yen >= cost else shop.RED)

func _line(shop, x: Vector2, y: int, text: String, color: Color, size := 18) -> void:
	shop.centered(text, Rect2(x + Vector2(13,y), Vector2(348,30)), size, color)

func _primary(id: String) -> String:
	var row := Gear.item(id)
	var stat: String = row.primary
	var value := Gear.AFFIXES.primary(stat, row.tier, row.band, 0)
	return "%s  +%s" % [Gear.STAT_NAMES[stat], String.num(value, 1).replace(".", ",")]

func _gear_info(shop, at: Vector2) -> void:
	var stage: CampusGame = shop.stage
	var gear := stage.progress.gear
	var row := Gear.item(selected)
	var rarity := Gear.rarity(selected)
	var needed: int = row.band
	_line(shop, at, 119, "%s   ·   %s   ·   Cấp %d" % [Gear.SLOTS[row.slot], rarity.name, needed], shop.CREAM if stage.level >= needed else shop.RED)
	_line(shop, at, 161, _primary(selected), MINT, 20)
	_line(shop, at, 192, "Lỗ khảm   %d mở sẵn  ·  Tối đa %d" % [rarity.sockets, Gear.socket_limit(selected)], MINT)
	var lines: Dictionary = row.lines
	var y := 223
	for key in lines:
		_line(shop, at, y, Gear.line_text(key, lines[key]), shop.GOLD)
		y += 28
	var equipped: String = gear.equipped.get(row.slot, "")
	var comparison := "Ô %s đang trống" % Gear.SLOTS[row.slot].to_lower()
	if not equipped.is_empty():
		comparison = "Đang mặc   ·   " + _title(equipped) + " (cấp %d)" % gear.required_level(equipped)
		if gear.levels.get(equipped, 0) > 0: comparison += "  +%d" % gear.levels[equipped]
	_line(shop, at, 304, comparison, shop.CREAM, 17)
	var hint := "%s   ·   Bộ %s" % [Gear.CLASSES[profession], Sets.NAMES[profession]]
	if _can_wear(stage):
		hint = "Có thể trang bị ngay món vừa mua"
	elif row.slot == "hands" and row.band == 1 and "wraps" in gear.owned and gear.primary_stat("wraps") == row.primary:
		hint = "Công cơ bản bằng Băng tay tập luyện"
	_line(shop, at, 336, hint, shop.MUTED, 16)

func _supply_info(shop, at: Vector2, origin: Vector2) -> void:
	var progress: CampusGame.Progress = shop.stage.progress
	if selected == Economy.BAG:
		_line(shop, at, 119, "Đặc biệt    ·    Dùng ngay", shop.CREAM)
		_line(shop, at, 181, "Mở vĩnh viễn %d ô túi đồ" % progress.EXTRA_SLOTS, MINT, 21)
		var capacity := "Đã đạt tối đa %d ô" % progress.bag_capacity
		if progress.bag_upgrades < progress.MAX_UPGRADES:
			capacity = "Sức chứa    %d  →  %d ô" % [progress.bag_capacity, progress.bag_capacity + progress.EXTRA_SLOTS]
		_line(shop, at, 232, capacity, shop.GOLD)
		_line(shop, at, 314, "Ô mới dùng được ngay sau khi mua", shop.MUTED, 17)
		return
	_line(shop, at, 119, "Đang có   × %d" % progress.inventory.get(selected, 0), shop.CREAM)
	_line(shop, at, 175, Tooltip.effect(selected, progress), MINT, 22)
	var note := "Dùng khi gục để hồi sinh tại chỗ"
	if selected in Economy.POTIONS: note = "Thuốc HP và CE hồi chung sau %d giây" % Economy.POTION_DELAY
	_line(shop, at, 212, note, shop.MUTED, 17)
	_line(shop, at, 261, "Số lượng", shop.CREAM)
	for box in [LESS, MORE, MAXIMUM]:
		var text := "Tối đa" if box == MAXIMUM else ("+" if box == MORE else "−")
		var enabled := quantity > 1 if box == LESS else quantity < Economy.purchase_limit(selected)
		if box == MAXIMUM: enabled = progress.yen >= Economy.shop_price(selected)
		shop.button(Rect2(origin + box.position, box.size), text, false, enabled)
	shop.centered(str(quantity), Rect2(origin + Vector2(780, 402), Vector2(102, 44)), 23, shop.CREAM)

func draw(shop) -> void:
	var hud: CampusHUD = shop.hud
	var origin: Vector2 = shop.origin()
	if products.is_empty() or current != Gear.AFFIXES.band_for(hud.g.level):
		var previous_tab := tab
		open(hud.g)
		if previous_tab != Tab.ALL: select_tab(previous_tab)
	var progress := hud.g.progress
	var at := origin + DETAIL.position
	shop.centered("Túi đồ    %d / %d ô" % [progress.used_slots, progress.bag_capacity], Rect2(origin + Vector2(615, 36), Vector2(214, 31)), 18, shop.CREAM)
	_grid(shop, origin)
	Look.panel(hud, Rect2(at, DETAIL.size))
	var tint := _tint(shop, selected)
	_icon(hud, selected, at + Vector2(187, 51), 76, tint)
	_line(shop, at, 96, _title(selected), tint, 23)
	hud.draw_line(at + Vector2(24, 153), at + Vector2(350, 153), Look.TAN)
	if Gear.is_gear(selected): _gear_info(shop, at)
	else: _supply_info(shop, at, origin)
	hud.draw_line(at + Vector2(24, 370), at + Vector2(350, 370), Look.TAN)
	var reason := _blocker(hud.g)
	shop.label("Tổng tiền", at + Vector2(29, 407), 19)
	Art.item(hud, "yen", at + Vector2(191, 400), 32)
	shop.centered(hud.grouped(total_price()) + " Yên", Rect2(at + Vector2(209, 380), Vector2(146, 40)), 21, shop.GOLD if reason.is_empty() else shop.RED)
	shop.button(Rect2(origin + BAG.position, BAG.size), "Trang bị ngay" if _can_wear(hud.g) else "Túi đồ")
	shop.button(Rect2(origin + BUY.position, BUY.size), "Mua", true, reason.is_empty())
	var note := "Chọn một ô để xem thông tin trước khi mua."
	if tab == Tab.GEAR: note = "Cửa hàng bán tối đa phẩm Hiếm. Săn boss để nhận trang bị từ phẩm Sử thi."
	if not reason.is_empty(): note = reason
	if shop.remaining > 0: note = shop.message
	shop.centered(note, Rect2(origin + Vector2(40, 615), Vector2(1032, 38)), 19, shop.GOLD if shop.remaining > 0 or reason.is_empty() else shop.RED)
