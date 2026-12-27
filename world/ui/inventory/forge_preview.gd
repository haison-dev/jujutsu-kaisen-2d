extends RefCounted

const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Art := preload("res://world/ui/hud_art.gd")
const Look := preload("res://world/ui/hud_look.gd")
const RULES := Gear.RULES
const MINT := Color("9eeea4")
const GOLD := Color("ffcf59")

var hud: CampusHUD

func _init(owner: CampusHUD) -> void:
	hud = owner

static func action(at: Vector2, attempts: int) -> Rect2:
	return Rect2(at + Vector2(4 if attempts == 1 else 260, 459), Vector2(236, 52))

func draw(at: Vector2, id: String) -> void:
	var gear := hud.g.progress.gear
	var level: int = gear.levels.get(id, 0)
	if level >= RULES.MAX_LEVEL:
		_draw_maxed(at, id, level)
		return
	if not RULES.valid():
		hud.shop.centered("Chưa có dữ liệu cường hóa.", Rect2(at, Vector2(500, 506)), 22, GOLD)
		return
	_show_pair(at, id, level, level + 1)
	_stats(at + Vector2(0, 227), id, level, level + 1)
	_offer(at, id, level, 1)
	_offer(at, id, level, RULES.BATCH)

func _draw_maxed(at: Vector2, id: String, level: int) -> void:
	var gear := hud.g.progress.gear
	var panel := hud.shop
	Look.panel(hud, Rect2(at, Vector2(500, 511)), GOLD)
	Look.stage(hud, Rect2(at + Vector2(38, 75), Vector2(424, 175)))
	panel.centered(Gear.item(id).name, Rect2(at + Vector2(14, 8), Vector2(472, 40)), 24, Gear.rarity(id).color.lightened(.28))
	hud.bag.draw_item(id, at + Vector2(250, 126), 123)
	hud.text("Đã đạt cấp tối đa  +%d" % level, at + Vector2(250, 232), 23, GOLD)
	var stat: String = Gear.STAT_NAMES[gear.primary_stat(id)]
	var value := String.num(gear.primary_at(id, level), 1).replace(".", ",")
	Look.card(hud, Rect2(at + Vector2(22, 259), Vector2(456, 50)))
	hud.text(stat + "   +" + value, at + Vector2(250, 291), 21, MINT)
	var lines: Dictionary = gear.affixes.get(id, {})
	var y := 346
	for key: String in lines:
		hud.text(Gear.line_text(key, lines[key]), at + Vector2(250, y), 19, panel.CREAM)
		y += 34

func _show_pair(at: Vector2, id: String, level: int, next: int) -> void:
	var panel := hud.shop
	var box := Rect2(at, Vector2(500, 216))
	Look.plate(hud, box, 14, Color("251308"), Color("553318"), Look.TAN)
	hud.draw_texture_rect(Look.GLOW, box, false, Color("ffa22b58"))
	for sign_x in [-1, 1]:
		for sign_y in [-1, 1]:
			var corner := box.get_center() + Vector2(sign_x * 249, sign_y * 107)
			var tip := corner - Vector2(sign_x * 14, 0)
			var edge := PackedVector2Array([tip - Vector2(sign_x * 44, 0), tip,
				corner - Vector2(0, sign_y * 14), corner - Vector2(0, sign_y * 42)])
			hud.draw_polyline(edge, GOLD, 4.0, true)
	panel.centered(Gear.item(id).name, Rect2(at + Vector2(14, 5), Vector2(472, 32)), 23, Gear.rarity(id).color.lightened(.28))
	_piece(at + Vector2(98, 118), id, level, "Trước", false)
	_piece(at + Vector2(402, 118), id, next, "Sau", true)
	Look.stage(hud, Rect2(at + Vector2(147, 56), Vector2(206, 90)))
	for i in 3: Look.chevron(hud, at + Vector2(196 + 54 * i, 83), 31, false, i == 1)
	var stone := at + Vector2(250, 145)
	Look.slot(hud, Rect2(stone - Vector2.ONE * 32, Vector2.ONE * 64), GOLD, true)
	Art.item(hud, Economy.STONE, stone, 56)
	var owned: int = hud.g.progress.inventory.get(Economy.STONE, 0)
	var need: int = RULES.stones[level]
	panel.centered("%s / %d" % [hud.grouped(owned), need], Rect2(stone + Vector2(-78, 34), Vector2(156, 28)), 19, MINT if owned >= need else panel.RED)

func _piece(center: Vector2, id: String, level: int, title: String, upgraded: bool) -> void:
	var tint: Color = Gear.rarity(id).color
	hud.text(title, center - Vector2(0, 57), 19, GOLD)
	var box := Rect2(center - Vector2.ONE * 45, Vector2.ONE * 90)
	Look.slot(hud, box, tint, true)
	Art.item(hud, id, center, 78)
	if level > 0: Art.Effect.draw(hud, box, level, hud.g.clock, false)
	hud.text("Cấp %d" % hud.g.progress.gear.required_level(id), center + Vector2(0, 41), 15, Color.WHITE, 6)
	hud.text("Trang bị +%d" % level, center + Vector2(0, 77), 20, MINT if upgraded else Color.WHITE, 6)

func _stats(at: Vector2, id: String, level: int, next: int) -> void:
	var gear := hud.g.progress.gear
	var box := Rect2(at, Vector2(500, 89))
	Look.panel(hud, box)
	var stat: String = Gear.STAT_NAMES[gear.primary_stat(id)]
	hud.shop.label(stat, at + Vector2(19, 31), 20)
	for i in 2:
		var amount := gear.primary_at(id, level if i == 0 else next)
		hud.text(("+" + String.num(amount, 1)).replace(".", ","), at + Vector2(278 + i * 151, 31), 22, Color.WHITE if i == 0 else MINT)
	Look.arrow_right(hud, at + Vector2(354, 23), 12)
	hud.draw_line(at + Vector2(14, 45), at + Vector2(486, 45), Color("81542c"))
	var note := "Thất bại vẫn tốn Yên và đá, giữ nguyên cấp."
	if next in Gear.AFFIXES.boost_levels and not gear.affixes.get(id, {}).is_empty():
		note = "Lên +%d tăng %d%% cho một dòng phụ ngẫu nhiên." % [next, roundi((Gear.AFFIXES.boost_factor - 1.0) * 100)]
	hud.shop.centered(note, Rect2(at + Vector2(10, 46), Vector2(480, 40)), 17, hud.shop.CREAM)

func _offer(at: Vector2, id: String, level: int, attempts: int) -> void:
	var batch := attempts == RULES.BATCH
	var progress := hud.g.progress
	var price := RULES.cost(level, attempts)
	var chance := RULES.probability(level, attempts)
	var button := action(at, attempts)
	var origin := button.position - Vector2(0, 123)
	var bar := Rect2(origin + Vector2(3, 0), Vector2(230, 27))
	Look.bar(hud, bar, chance, [Color("ffdf5f"), Color("eb860d")], 5)
	var pct := String.num(chance * 100.0, 2).trim_suffix(".0").replace(".", ",") + "%"
	if chance < 1.0 and chance > 0.9999: pct = ">99,99%"
	hud.text(pct, bar.get_center() + Vector2(0, 7), 20, Color.WHITE, 6)
	Art.item(hud, "yen", origin + Vector2(57, 57), 32)
	Art.item(hud, Economy.STONE, origin + Vector2(57, 92), 30)
	hud.shop.label(hud.grouped(price.x) + " Yên", origin + Vector2(84, 64), 20, GOLD if progress.yen >= price.x else hud.shop.RED)
	hud.shop.label("%d đá" % price.y, origin + Vector2(84, 99), 19, hud.shop.CREAM if progress.inventory.get(Economy.STONE, 0) >= price.y else hud.shop.RED)
	hud.shop.button(button, "Cường hóa ×5" if batch else "Cường hóa", true, Economy.can_enhance(progress, id, attempts))
