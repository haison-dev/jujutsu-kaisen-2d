extends RefCounted

const Gear := preload("res://world/hunt_equipment.gd")
const Economy := preload("res://world/hunt_economy.gd")
const Art := preload("res://world/hud_art.gd")
const STATS := {"attack": "Công", "defense": "Thủ", "hp": "HP", "ce": "CE"}
const WIDTH := 342
const PALE := Color("f7e5c9")
const GREEN := Color("85e8bd")

static func supply_name(id: String) -> String:
	if id == Economy.STONE: return "Đá cường hóa"
	if id == CampusGame.Progress.CHARM: return "Mảnh bùa trúc"
	if Economy.Tools.CATALOG.has(id): return Economy.Tools.CATALOG[id].name
	return Economy.CATALOG[id].name if Economy.CATALOG.has(id) else id

static func effect(id: String) -> String:
	if id == Economy.STONE: return "Dùng cùng Yên để cường hóa trang bị"
	if id == CampusGame.Progress.CHARM: return "Vật phẩm nhiệm vụ Rừng trúc"
	if id == Economy.REVIVE: return "Hồi sinh tại chỗ với đầy HP"
	if id == Economy.SHARD: return "Đổi ấn chú cụ tại Maki"
	if id in Economy.POTIONS:
		return "Hồi %d %s" % [Economy.CATALOG[id].restore, "HP" if id == Economy.HP else "CE"]
	if Economy.Tools.CATALOG.has(id): return Economy.Tools.effect(id) + " trong 5 phút · Không cộng dồn"
	return ""

static func stats(gear: Gear, id: String, bonus: bool) -> String:
	var parts := PackedStringArray()
	for stat in STATS:
		var value: int = Gear.ITEMS[id].get(stat, 0)
		if bonus: value = gear.item_bonus(id, stat) - value
		if value > 0: parts.append("+%d %s" % [value, STATS[stat]])
	return "    ".join(parts)

static func bounds(mouse: Vector2, screen: Vector2, height: int) -> Rect2:
	var x := mouse.x + 24 if mouse.x + WIDTH + 36 <= screen.x else mouse.x - WIDTH - 24
	return Rect2(x, clampf(mouse.y - 48, 12, screen.y - height - 12), WIDTH, height)

static func draw(hud: CampusHUD, id: String, mouse: Vector2) -> void:
	if id.is_empty(): return
	var progress := hud.g.progress
	var gear := progress.gear
	var item: Dictionary = Gear.ITEMS.get(id, {})
	var rarity := Gear.rarity(id) if not item.is_empty() else Gear.RARITIES[0]
	var color: Color = rarity.color
	var bonus := stats(gear, id, true) if not item.is_empty() else ""
	var height := 142 if item.is_empty() else (247 if bonus else 212)
	var box := bounds(mouse, hud.size_ui(), height)
	box.position.x = maxf(box.position.x, hud.bag.origin().x + 606)
	var p := box.position
	hud.paper(box.grow(3), Color("180e18"), 10, Color("5e382a"))
	hud.paper(box, Color("261623fc"), 8, color)
	Art.item(hud, id, p + Vector2(40, 41), 54)
	var title: String = item.name if not item.is_empty() else supply_name(id)
	var level: int = gear.levels.get(id, 0)
	if level > 0: title += "  +%d" % level
	hud.shop.label(title, p + Vector2(79, 34), 20, color)
	var kind: String = Gear.SLOTS[item.slot] if not item.is_empty() else "Vật phẩm"
	hud.shop.label(kind + "  ·  " + rarity.name, p + Vector2(79, 60), 16, PALE)
	hud.draw_line(p + Vector2(16, 78), p + Vector2(WIDTH - 16, 78), Color("835037"))
	var requirement := "Cấp sử dụng   %d" % rarity.required_level
	hud.shop.label(requirement, p + Vector2(17, 102), 16, PALE if progress.level >= rarity.required_level else Color("ff8383"))
	if item.is_empty():
		hud.shop.label("Có  × %d" % progress.inventory.get(id, 0), p + Vector2(225, 102), 16, hud.GOLD)
		hud.shop.label(effect(id), p + Vector2(17, 127), 16, GREEN)
		return
	hud.shop.label(Gear.class_label(id), p + Vector2(17, 127), 16, hud.GOLD)
	hud.shop.label("Cơ bản", p + Vector2(17, 161), 17, PALE)
	hud.shop.label(stats(gear, id, false), p + Vector2(120, 161), 17, PALE)
	if bonus:
		hud.shop.label("Cường hóa", p + Vector2(17, 195), 16, GREEN)
		hud.shop.label(bonus, p + Vector2(120, 195), 17, GREEN)
	var y := height - 19
	hud.shop.label("Ô khảm ngọc    0 / %d" % rarity.sockets, p + Vector2(17, y), 16, PALE)
	for i in rarity.sockets:
		hud.draw_circle(p + Vector2(220 + 31 * i, y - 6), 10, color)
		hud.draw_circle(p + Vector2(220 + 31 * i, y - 6), 8, Color("100b12"))
