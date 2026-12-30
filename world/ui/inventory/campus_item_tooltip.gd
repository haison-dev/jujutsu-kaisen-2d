extends RefCounted

const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Chests := preload("res://world/equipment/chests.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Art := preload("res://world/ui/hud_art.gd")
const Collection := preload("res://world/ui/inventory/campus_collection.gd")
const WardrobePanel := preload("res://world/ui/inventory/wardrobe_panel.gd")
const STATS := {"attack": "Công", "defense": "Thủ", "hp": "HP", "ce": "CE"}
const WIDTH := 342
const PALE := Color("f7e5c9")
const GREEN := Color("85e8bd")

static func supply_name(id: String) -> String:
	if Chests.rank_of(id): return Chests.title(id)
	if Gear.GEMS.is_gem(id): return Gear.GEMS.name_of(id)
	if id == Economy.STONE: return "Đá cường hóa"
	if id == CampusGame.Progress.CHARM: return "Mảnh bùa trúc"
	if Economy.Tools.CATALOG.has(id): return Economy.Tools.CATALOG[id].name
	return Economy.CATALOG[id].name if Economy.CATALOG.has(id) else id

static func effect(id: String, progress: CampusGame.Progress) -> String:
	if Chests.rank_of(id): return Chests.contents(id)
	if Gear.GEMS.is_gem(id): return Gear.GEMS.effect(id)
	if id == Economy.STONE: return "Dùng cùng Yên để cường hóa trang bị"
	if id == CampusGame.Progress.CHARM: return "Vật phẩm nhiệm vụ Rừng trúc"
	if id == Economy.REVIVE: return "Hồi sinh tại chỗ với đầy HP"
	if id == Economy.SHARD:
		return "Đổi ấn chú cụ tại Arai" if progress.story.fought("s16") else "Đổi ấn chú cụ tại Maki"
	if id in Economy.POTIONS:
		return "Hồi %d %s" % [Economy.potion_amount(progress, id), "HP" if id == Economy.HP else "CE"]
	if Economy.Tools.CATALOG.has(id): return Economy.Tools.effect(id) + " trong 5 phút · Không cộng dồn"
	return ""

static func stats(gear: Gear, id: String, bonus: bool) -> String:
	var parts := PackedStringArray()
	for stat in STATS:
		var value: int = Gear.item(id).get(stat, 0)
		if bonus: value = gear.item_bonus(id, stat) - value
		if value > 0: parts.append("+%d %s" % [value, STATS[stat]])
	return "    ".join(parts)

static func bounds(mouse: Vector2, screen: Vector2, height: int) -> Rect2:
	var x := mouse.x + 24 if mouse.x + WIDTH + 36 <= screen.x else mouse.x - WIDTH - 24
	return Rect2(x, clampf(mouse.y - 48, 12, screen.y - height - 12), WIDTH, height)

static func draw(hud: CampusHUD, id: String, mouse: Vector2) -> void:
	if id.is_empty(): return
	if Chests.rank_of(id):
		_draw_chest(hud, id, mouse)
		return
	if Collection.ENTRIES.has(id):
		_draw_collection(hud, id, mouse)
		return
	var progress := hud.g.progress
	var gear := progress.gear
	var item: Dictionary = Gear.item(id)
	var rarity := Gear.rarity(id) if not item.is_empty() else Gear.RARITIES[0]
	var color: Color = rarity.color
	var lines: Dictionary = gear.affixes.get(id, {})
	var height := 142 if item.is_empty() else 195 + lines.size() * 25
	var box := bounds(mouse, hud.size_ui(), height)
	box.position.x = maxf(box.position.x, hud.bag.origin().x + 606)
	var p := box.position
	hud.paper(box.grow(3), Color("140b07"), 8, Color("5e3c1c"))
	hud.paper(box, Color("21140cfa"), 6, color)
	Art.item(hud, id, p + Vector2(40, 41), 54)
	var title: String = item.name if not item.is_empty() else supply_name(id)
	var level: int = gear.levels.get(id, 0)
	if level > 0: title += "  +%d" % level
	var font_size := 20
	while font_size > 13 and hud.shop.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > WIDTH - 93:
		font_size -= 1
	hud.shop.label(title, p + Vector2(79, 34), font_size, color)
	var kind: String = Gear.SLOTS[item.slot] if not item.is_empty() else "Vật phẩm"
	hud.shop.label(kind + "  ·  " + rarity.name, p + Vector2(79, 60), 16, PALE)
	hud.draw_line(p + Vector2(16, 78), p + Vector2(WIDTH - 16, 78), Color("a5702f"))
	var required: int = rarity.required_level if item.is_empty() else gear.required_level(id)
	var requirement := "Cấp sử dụng   %d" % required
	hud.shop.label(requirement, p + Vector2(17, 102), 16, PALE if progress.level >= required else Color("ff8383"))
	if item.is_empty():
		hud.shop.label("Có  × %d" % progress.inventory.get(id, 0), p + Vector2(225, 102), 16, hud.GOLD)
		hud.shop.label(effect(id, hud.g.progress), p + Vector2(17, 127), 16, GREEN)
		return
	hud.shop.label(Gear.class_label(id), p + Vector2(17, 127), 16, hud.GOLD)
	var key := gear.primary_stat(id)
	var primary: String = Gear.STAT_NAMES[key]
	var amount := String.num(gear.primary_at(id, level), 1).replace(".", ",")
	hud.shop.label("%s  +%s" % [primary, amount], p + Vector2(17, 152), 17, PALE)
	var worn: String = gear.equipped.get(item.slot, "")
	if worn == id:
		hud.shop.label("Đang mặc", p + Vector2(224, 102), 16, GREEN)
	elif not worn.is_empty() and gear.primary_stat(worn) == key:
		var change := gear.primary_at(id, level) - gear.primary_at(worn, gear.levels.get(worn, 0))
		if absf(change) >= 0.05:
			var delta := ("%+.1f" % change).replace(".", ",")
			hud.shop.centered(delta, Rect2(p + Vector2(232,132),Vector2(92,27)), 17, GREEN if change > 0.0 else hud.shop.RED)
	var y := 177
	for stat: String in lines:
		var locked := " · Khóa" if gear.locks.get(id) == stat else ""
		hud.shop.label(Gear.line_text(stat, lines[stat]) + locked, p + Vector2(17, y), 16, GREEN)
		y += 25
	y = height - 13
	var filled: Dictionary = gear.sockets.get(id, {})
	var capacity := gear.socket_count(id)
	var limit := Gear.socket_limit(id)
	var info := "Đã khảm %d/%d" % [filled.size(), capacity]
	if capacity == 0: info = "Chưa đục lỗ"
	hud.shop.label(info, p + Vector2(17, y), 16, PALE)
	for i in limit:
		var center := p + Vector2(WIDTH - 27 - 32 * (limit - i - 1), y - 6)
		if i >= capacity:
			hud.Look.lock(hud, center, 19)
		else:
			hud.draw_circle(center, 10, color, true, -1, true)
			hud.draw_circle(center, 8, Color("100b12"), true, -1, true)
			if filled.has(i): Art.item(hud, filled[i], center, 23)

static func _draw_chest(hud: CampusHUD, id: String, mouse: Vector2) -> void:
	var progress := hud.g.progress
	var box := bounds(mouse, hud.size_ui(), 218)
	box.position.x = maxf(box.position.x, hud.bag.origin().x + 606)
	hud.paper(box, Color("21140cfa"), 6, hud.GOLD)
	var p := box.position
	Art.item(hud, id, p + Vector2(40, 41), 60)
	hud.shop.label(Chests.title(id), p + Vector2(79, 34), 19, hud.GOLD)
	hud.shop.label("Có × %d" % progress.inventory.get(id, 0), p + Vector2(79, 59), 16, PALE)
	hud.draw_line(p + Vector2(16, 77), p + Vector2(WIDTH - 16, 77), Color("a5702f"))
	hud.draw_multiline_string(hud.font, p + Vector2(16, 101), Chests.contents(id), HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 32, 16, 5, PALE)
	var reason := Chests.blocked(progress, id)
	hud.shop.label("Chọn để mở rương" if reason.is_empty() else reason, p + Vector2(16, 202), 16, GREEN if reason.is_empty() else hud.shop.RED)

static func _draw_collection(hud: CampusHUD, id: String, mouse: Vector2) -> void:
	var entry: Dictionary = Collection.ENTRIES[id]
	var collection := hud.g.progress.collection
	var outfit := hud.bag.character.wardrobe.ranked_outfit(hud.g.progress, id)
	var height := 145 if outfit.is_empty() else WardrobePanel.detail_height(outfit) + 32
	var box := bounds(mouse, hud.size_ui(), height)
	box.position.x = maxf(box.position.x, hud.bag.origin().x + 606)
	var p := box.position
	hud.paper(box, Color("21140cfa"), 6, WardrobePanel.rarity(outfit).get("color", hud.GOLD))
	if not outfit.is_empty():
		WardrobePanel.draw_equipped(hud, outfit, Rect2(p + Vector2(12, 5), Vector2(WIDTH - 24, WardrobePanel.LINE_HEIGHT)))
		hud.shop.centered("Chọn Xem sưu tập để so sánh.", Rect2(p + Vector2(12, height - 31), Vector2(WIDTH - 24, 24)), 16, hud.GOLD)
		return
	hud.shop.label(entry.name, p + Vector2(16, 26), 18, hud.GOLD)
	var item := WardrobePanel.equipped_item(hud.g.progress, id)
	hud.shop.label(item.name if item else entry.current, p + Vector2(16, 52), 17, PALE)
	var status: String = "Đang sử dụng" if item else entry.empty
	if collection.is_hidden(id): status = "Đã ẩn · Tích chọn trong mục Hiển thị"
	hud.shop.label(status, p + Vector2(16, 78), 16, PALE)
	var source := "Mua bằng Yên hoặc điểm từ boss phó bản."
	if id == "collection_title": source = "Tự mở theo thành tích của nhân vật."
	hud.shop.label(source, p + Vector2(16, 104), 16, PALE)
	hud.shop.label("Chọn Xem sưu tập để xem và dùng.", p + Vector2(16, 129), 16, hud.GOLD)
