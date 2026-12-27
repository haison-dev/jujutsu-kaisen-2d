extends RefCounted

const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Art := preload("res://world/ui/hud_art.gd")
const Tooltip := preload("res://world/ui/inventory/campus_item_tooltip.gd")
const GemPanel := preload("res://world/ui/inventory/campus_gem_panel.gd")
const RULES := Gear.RULES
var hud: CampusHUD
var open := false
var selected := ""
var message := ""
var items: Array[String] = []
var first_row := 0
var gem_mode := false
var gems: GemPanel

func _init(owner_hud: CampusHUD) -> void:
	hud = owner_hud
	gems = GemPanel.new(hud)

func toggle() -> void:
	open = not open
	message = ""
	first_row = 0
	gem_mode = false
	items.clear()
	if not open: return
	var gear := hud.g.progress.gear
	for id in gear.owned:
		if gear.can_use(id): items.append(id)
	selected = items.front() if not items.is_empty() else ""
	gems.select_item()
	gems.refresh()

func show_gems(id: String) -> void:
	if not open: toggle()
	var index := items.find(id)
	if index < 0: return
	gem_mode = true
	selected = id
	first_row = mini(floori(index / 5.0), maxi(0, ceili(items.size() / 5.0) - 4))
	gems.select_item()

func cell(i: int) -> Rect2:
	var offset := Vector2(i % 5, floori(i / 5.0)) * Vector2(96, 94)
	return Rect2(hud.shop.origin() + Vector2(64, 164) + offset, Vector2(80, 80))

func action() -> Rect2:
	return Rect2(hud.shop.origin() + Vector2(817, 538), Vector2(227, 56))

func reroll_button() -> Rect2:
	return Rect2(hud.shop.origin() + Vector2(596, 538), Vector2(213, 56))

func lock_button(index: int) -> Rect2:
	return Rect2(hud.shop.origin() + Vector2(923, 290 + index * 34), Vector2(121, 31))

func scroll(point: Vector2, step: int) -> void:
	if Rect2(hud.shop.origin() + Vector2(46, 145), Vector2(500, 399)).has_point(point):
		first_row = clampi(first_row + step, 0, maxi(0, ceili(items.size() / 5.0) - 4))
	elif gem_mode:
		gems.scroll(preview_origin(), point, step)

func mode_button(gems_tab: bool) -> Rect2:
	return Rect2(hud.shop.origin() + Vector2(230 if gems_tab else 48, 93), Vector2(231 if gems_tab else 174, 40))

func preview_origin() -> Vector2:
	return hud.shop.origin() + Vector2(570, 88)

func available() -> bool:
	if selected.is_empty() or not RULES.valid(): return false
	var progress := hud.g.progress
	var level: int = progress.gear.levels.get(selected, 0)
	return level < RULES.MAX_LEVEL and progress.yen >= RULES.yen[level] and progress.inventory.get(Economy.STONE, 0) >= RULES.stones[level]

func click(point: Vector2) -> void:
	if hud.shop.close_button().has_point(point):
		toggle()
		return
	for is_gems in [false, true]:
		if mode_button(is_gems).has_point(point):
			gem_mode = is_gems
			message = ""
			gems.select_item()
			return
	for i in clampi(items.size() - first_row * 5, 0, 20):
		if cell(i).has_point(point):
			selected = items[first_row * 5 + i]
			message = ""
			gems.select_item()
			return
	if gem_mode:
		gems.click(preview_origin(), selected, point)
		return
	if action().has_point(point) and available():
		message = hud.g.enhance_gear(selected)
		return
	var lines: Dictionary = hud.g.progress.gear.affixes.get(selected, {})
	for index in lines.size():
		if not lock_button(index).has_point(point): continue
		var result := hud.g.economy.toggle_affix_lock(hud.g.save, selected, lines.keys()[index])
		message = "Đã lưu khóa dòng." if result == OK else "Chưa lưu được dòng phụ."
		return
	if not lines.is_empty() and reroll_button().has_point(point):
		message = hud.g.economy.reroll_affixes(hud.g.save, selected)
		hud.g.sync_equipment_stats()

func draw() -> void:
	var panel := hud.shop
	var p := panel.origin()
	panel.frame(p, panel.PANEL, "CƯỜNG HÓA", panel.close_button())
	hud.Look.filter(hud, mode_button(false), "Cường hóa", not gem_mode)
	hud.Look.filter(hud, mode_button(true), "Đục lỗ / Khảm ngọc", gem_mode)
	panel.draw_wallet(panel.wallet_position())
	hud.Look.panel(hud, Rect2(p + Vector2(46, 145), Vector2(500, 399)))
	var mouse := hud.get_local_mouse_position()
	var hovered := ""
	for i in 20:
		var box := cell(i)
		var index := first_row * 5 + i
		if index >= items.size():
			hud.Look.slot(hud, box)
			continue
		var id := items[index]
		if box.has_point(mouse): hovered = id
		if selected == id: hud.Look.plate(hud, box.grow(4), 7, hud.Look.AMBER, hud.Look.AMBER, hud.Look.LIGHT)
		hud.bag.draw_item(id, box.get_center(), box.size.x)
		if hud.g.progress.gear.equipped.get(Gear.item(id).slot) == id:
			hud.Look.check(hud, box.end - Vector2(14, 14), 20)
	var hint := "Mỗi loại chỉ tính %d viên cấp cao nhất đang mặc." % Gear.GEMS.active_per_type if gem_mode else "Thất bại vẫn tốn Yên và đá, giữ nguyên cấp."
	var detail := _line_hint(mouse) if not gem_mode and not selected.is_empty() else ""
	if detail.is_empty(): detail = message if message else hint
	panel.centered(detail,
		Rect2(p + Vector2(40, 553), Vector2(510, 60)), 18, panel.GOLD)
	if gem_mode:
		gems.draw(preview_origin(), selected)
		Tooltip.draw(hud, hovered, mouse)
		return
	if selected.is_empty():
		panel.label("Chưa có trang bị phù hợp.", p + Vector2(670, 310), 22)
		return
	draw_preview(preview_origin())
	Tooltip.draw(hud, hovered, mouse)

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

func draw_preview(p: Vector2) -> void:
	var panel := hud.shop
	var progress := hud.g.progress
	var gear := progress.gear
	var level: int = gear.levels.get(selected, 0)
	var capped := level >= RULES.MAX_LEVEL
	var next := mini(level + 1, RULES.MAX_LEVEL)
	hud.Look.panel(hud, Rect2(p, Vector2(500, 525)))
	hud.Look.card(hud, Rect2(p + Vector2(10, 10), Vector2(480, 108)))
	hud.bag.draw_item(selected, p + Vector2(72,64), 78)
	panel.label(Gear.item(selected).name, p + Vector2(132, 55), 23, Gear.rarity(selected).color)
	panel.label("%s · Cấp %d" % [Gear.rarity(selected).name, gear.required_level(selected)], p + Vector2(132, 86), 18, panel.CREAM)
	var main: String = Gear.STAT_NAMES[Gear.primary_stat(selected)]
	var before := String.num(gear.primary_at(selected, level), 1)
	var after := String.num(gear.primary_at(selected, next), 1)
	panel.label(("%s  +%s%s" % [main, before, " → +" + after if not capped else ""]).replace(".", ","), p + Vector2(32, 144), 19, panel.CREAM)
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
	if not capped and RULES.valid():
		panel.label("Cường hóa   %d%% · %d Yên · %d đá" % [RULES.chance[level], RULES.yen[level], RULES.stones[level]], p + Vector2(32, 425), 18, panel.GOLD)
	var caption := "Cường hóa +%d" % next if available() else "Chưa đủ nguyên liệu"
	panel.button(action(), "Đã đạt tối đa" if capped else caption, true, available())
