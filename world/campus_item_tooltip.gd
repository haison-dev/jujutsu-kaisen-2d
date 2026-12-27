extends RefCounted

const Gear := preload("res://world/hunt_equipment.gd")
const Economy := preload("res://world/hunt_economy.gd")
const Art := preload("res://world/hud_art.gd")
const Collection := preload("res://world/campus_collection.gd")
const STATS := {"attack": "Công", "defense": "Thủ", "hp": "HP", "ce": "CE"}
const WIDTH := 342
const PALE := Color("f7e5c9")
const GREEN := Color("85e8bd")

static func supply_name(id: String) -> String:
	if Gear.GEMS.is_gem(id): return Gear.GEMS.name_of(id)
	if id == Economy.STONE: return "Đá cường hóa"
	if id == CampusGame.Progress.CHARM: return "Mảnh bùa trúc"
	if Economy.Tools.CATALOG.has(id): return Economy.Tools.CATALOG[id].name
	return Economy.CATALOG[id].name if Economy.CATALOG.has(id) else id

static func effect(id: String, progress: CampusGame.Progress) -> String:
	if Gear.GEMS.is_gem(id): return Gear.GEMS.effect(id)
	if id == Economy.STONE: return "Dùng cùng Yên để cường hóa trang bị"
	if id == CampusGame.Progress.CHARM: return "Vật phẩm nhiệm vụ Rừng trúc"
	if id == Economy.REVIVE: return "Hồi sinh tại chỗ với đầy HP"
	if id == Economy.SHARD:
		return "Đổi ấn tại tủ tiếp tế" if progress.story.fought("s16") else "Đổi ấn chú cụ tại Maki"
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
	var primary: String = Gear.STAT_NAMES[Gear.primary_stat(id)]
	var amount := String.num(gear.primary_at(id, level), 1).replace(".", ",")
	hud.shop.label("%s  +%s" % [primary, amount], p + Vector2(17, 152), 17, PALE)
	var y := 177
	for stat: String in lines:
		var locked := " · Khóa" if gear.locks.get(id) == stat else ""
		hud.shop.label(Gear.line_text(stat, lines[stat]) + locked, p + Vector2(17, y), 16, GREEN)
		y += 25
	y = height - 13
	var filled: Dictionary = gear.sockets.get(id, {})
	hud.shop.label("Ô khảm ngọc    %d / %d" % [filled.size(), rarity.sockets], p + Vector2(17, y), 16, PALE)
	for i in rarity.sockets:
		hud.draw_circle(p + Vector2(220 + 31 * i, y - 6), 10, color)
		hud.draw_circle(p + Vector2(220 + 31 * i, y - 6), 8, Color("100b12"))
		if filled.has(i): Art.item(hud, filled[i], p + Vector2(220 + 31 * i, y - 6), 23)

static func _draw_collection(hud: CampusHUD, id: String, mouse: Vector2) -> void:
	var entry: Dictionary = Collection.ENTRIES[id]
	var collection := hud.g.progress.collection
	var box := bounds(mouse, hud.size_ui(), 98)
	box.position.x = maxf(box.position.x, 12)
	var p := box.position
	hud.paper(box, Color("21140cfa"), 6, hud.GOLD)
	hud.shop.label(entry.name, p + Vector2(16, 26), 18, hud.GOLD)
	hud.shop.label(collection.name_for(id), p + Vector2(16, 52), 17, PALE)
	var status: String = "Đang sử dụng" if collection.equipped.has(id) else entry.empty
	if collection.is_hidden(id): status = "Đã ẩn · Tích chọn trong mục Hiển thị"
	hud.shop.label(status, p + Vector2(16, 78), 16, PALE)
