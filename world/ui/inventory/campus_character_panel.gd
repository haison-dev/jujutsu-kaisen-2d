extends RefCounted

const CharacterPreview := preload("res://world/ui/character_preview.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const ExpFormat := preload("res://world/progression/exp_format.gd")
const Progress := preload("res://world/progression/hunt_progress.gd")
const Collection := preload("res://world/ui/inventory/campus_collection.gd")
const Art := preload("res://world/ui/hud_art.gd")
const Shop := preload("res://world/ui/inventory/campus_shop.gd")
const TitleBadge := preload("res://world/ui/title_badge.gd")
const WIDTH := 554
const SLOT_SIDE := 86
const EYE := preload("res://world/ui/art/visibility.svg")

const FEET := Vector2(313, 436)
const Wardrobe := preload("res://world/progression/wardrobe.gd")
const WardrobePanel := preload("res://world/ui/inventory/wardrobe_panel.gd")

var idle_time := 0.0
var rig: Node2D
var _stage: CampusGame
var wardrobe := WardrobePanel.new()
var potential := preload("res://world/ui/inventory/campus_potential.gd").new()

func attach(hud: CampusHUD) -> void:
	_stage = hud.g
	# Leave room below the class name for the tallest pose at the top of its cycle.
	rig = CharacterPreview.create(hud.g.class_id, 1.14)
	rig.hide()
	hud.add_child(rig)

func _feet() -> Vector2:
	if wardrobe.active and wardrobe.slot == Wardrobe.MOUNT and not wardrobe.preview(_stage.progress, Wardrobe.MOUNT).is_empty():
		return FEET + Vector2(79, 0)
	return FEET

func update_preview(origin: Vector2, open: bool) -> void:
	if rig:
		rig.visible = open
		if rig.visible:
			rig.position = origin + _feet()
			CharacterPreview.outfit(rig, wardrobe.preview(_stage.progress, Wardrobe.OUTFIT))
			CharacterPreview.idle(rig, idle_time)

func equipped_cell(origin: Vector2, index: int) -> Rect2:
	return Rect2(origin + Vector2(484 if index >= 3 else 56, 172 + 100 * (index % 3)),
		Vector2.ONE * SLOT_SIDE)

func collection_cell(origin: Vector2, index: int) -> Rect2:
	return Rect2(origin + Vector2(120 + 104 * index, 492), Vector2.ONE * SLOT_SIDE)

func eye_button(origin: Vector2) -> Rect2:
	return Rect2(origin + Vector2(446, 500), Vector2(48, 48))

func visibility_row(origin: Vector2, index: int) -> Rect2:
	return Rect2(origin + Vector2(416, 364 + index * 42), Vector2(158, 42))

func item_at(origin: Vector2, point: Vector2, gear: Gear) -> String:
	for i in Collection.ENTRIES.size():
		if collection_cell(origin, i).has_point(point):
			return Collection.ENTRIES.keys()[i]
	for i in Gear.SLOTS.size():
		if equipped_cell(origin, i).has_point(point):
			return gear.equipped.get(Gear.SLOTS.keys()[i], "")
	return ""

func draw(hud: CampusHUD, origin: Vector2) -> void:
	var shop = hud.shop
	var progress = hud.g.progress
	var box := Rect2(origin + Vector2(36, 87), Vector2(WIDTH, 552))
	hud.Look.panel(hud, box)
	hud.Look.stage(hud, Rect2(origin + Vector2(158, 398), Vector2(310, 76)))
	shop.centered(hud.g.player_name, Rect2(box.position + Vector2(0, 8), Vector2(WIDTH, 36)), 26, Shop.GOLD)
	var summary := "%s   ·   Cấp %d" % [Gear.CLASSES[progress.gear.class_id], progress.level]
	shop.centered(summary, Rect2(box.position + Vector2(0, 42), Vector2(WIDTH, 28)), 19, Shop.CREAM)
	var title := wardrobe.preview(progress, Wardrobe.TITLE)
	if Wardrobe.TITLES.has(title):
		TitleBadge.draw(hud, hud.font, origin + Vector2(313, 180), Wardrobe.TITLES[title].name, hud.scale.x, title)
	if wardrobe.active and not wardrobe.selected.is_empty():
		if wardrobe.slot == Wardrobe.MOUNT and not wardrobe.preview(progress, Wardrobe.MOUNT).is_empty():
			Art.item(hud, wardrobe.selected, origin + Vector2(235, 330), 160)
		if wardrobe.trying(progress):
			var note := "Xem thử · Chưa cộng chỉ số" if wardrobe.has_tiers else "Xem trước"
			shop.centered(note, Rect2(origin + Vector2(164, 452), Vector2(298, 28)), 17, Shop.GOLD)
	hud.draw_set_transform(origin + _feet(), 0, Vector2(1, 0.15))
	hud.draw_circle(Vector2.ZERO, 91, Color("1e1019a0"))
	hud.draw_set_transform(Vector2.ZERO)
	var gear = progress.gear
	var index := 0
	for slot in Gear.SLOTS:
		var center := equipped_cell(origin, index).get_center()
		var id: String = gear.equipped.get(slot, "")
		Art.tile(hud, id, center, Color("97756c"), SLOT_SIDE, idle_time)
		if id.is_empty(): shop.centered(Gear.SLOTS[slot], equipped_cell(origin, index), 20, Shop.MUTED)
		index += 1
	shop.centered("Đang mặc   %d / %d" % [gear.equipped.size(), Gear.SLOTS.size()],
		Rect2(origin + Vector2(36, 592), Vector2(WIDTH, 36)), 18, Shop.GOLD)
	draw_collection(hud, origin)

func draw_slot(hud: CampusHUD, slot: String, center: Vector2, side: float) -> void:
	var item := WardrobePanel.equipped_item(hud.g.progress, slot)
	var box := Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	var outfit := wardrobe.ranked_outfit(hud.g.progress, slot)
	var tint: Color = WardrobePanel.rarity(outfit).get("color", hud.Look.AMBER)
	hud.Look.slot(hud, box, tint, item != null)
	if item:
		Art.item(hud, item.icon, center, side * 0.78)
		return
	# An empty slot says what belongs in it, one word per line.
	var words: PackedStringArray = Collection.ENTRIES[slot].name.split(" ")
	for i in words.size():
		hud.shop.centered(words[i], Rect2(box.position + Vector2(0, side * 0.5 - 23 * (words.size() * 0.5 - i)), Vector2(side, 23)), 19, Shop.MUTED)

func draw_collection(hud: CampusHUD, origin: Vector2) -> void:
	var mouse := hud.get_local_mouse_position()
	var opened := hud.bag.visibility_open
	var index := 0
	for slot in Collection.ENTRIES:
		var cell := collection_cell(origin, index)
		var focused: bool = (not opened and cell.has_point(mouse)) or hud.bag.selected == slot
		draw_slot(hud, slot, cell.get_center(), SLOT_SIDE + 4 if focused else SLOT_SIDE)
		index += 1
	var eye := eye_button(origin)
	var hidden := hud.g.progress.collection.hidden.size() == Collection.ENTRIES.size()
	hud.draw_texture_rect_region(EYE, eye.grow(2 if eye.has_point(mouse) else 0), Rect2(128 if hidden else 0, 0, 128, 128))
	hud.shop.centered("Hiển thị", Rect2(eye.position + Vector2(-26, 50), Vector2(100, 28)), 17, Shop.GOLD)
	if opened:
		draw_visibility(hud, origin, mouse)

func draw_visibility(hud: CampusHUD, origin: Vector2, mouse: Vector2) -> void:
	var ids := Collection.ENTRIES.keys()
	hud.paper(visibility_row(origin, 0).merge(visibility_row(origin, ids.size() - 1)).grow(6), Color("24150e"), 6, Shop.GOLD)
	for i in ids.size():
		var row := visibility_row(origin, i)
		if row.has_point(mouse): hud.draw_rect(row, Color("ffcb6426"))
		var box := Rect2(row.position + Vector2(10, 11), Vector2(20, 20))
		hud.paper(box, Color("140b07"), 4, Shop.BORDER)
		if not hud.g.progress.collection.is_hidden(ids[i]):
			var p := box.position
			hud.draw_polyline(PackedVector2Array([p + Vector2(4, 10), p + Vector2(9, 15), p + Vector2(17, 5)]), Shop.GOLD, 3, true)
		hud.shop.label(Collection.ENTRIES[ids[i]].name, row.position + Vector2(42, 27), 17)

const PANEL := Rect2(612, 137, 554, 502)
const LIST := Rect2(624, 147, 510, 482)
const VISIBLE_ROWS := 12
const STRIPE := Color("ffffff12")
var first_row := 0

func stats(stage: CampusGame) -> Dictionary[String, String]:
	var prog := stage.progress
	var experience := "Đã đạt cấp tối đa"
	if not prog.at_level_cap:
		var xp := ExpFormat.compact(prog.current_exp)
		var goal := ExpFormat.compact(prog.exp_required)
		var percent := String.num(100.0 * prog.current_exp / prog.exp_required, 1).replace(".", ",")
		experience = "%s / %s (%s%%)" % [xp, goal, percent]
	var values: Dictionary[String, String] = {
		"Sinh lực": CampusHUD.health_label(stage.life, stage.max_life),
		"Chú lực": "%d / %d" % [stage.energy, prog.max_energy],
		"Kinh nghiệm": experience,
		"Công thể thuật": _number(prog.stat("physical_attack")),
		"Công chú thuật": _number(prog.stat("curse_attack")),
		"Thủ thể thuật": _percent(Progress.BUILDS.guard_fraction(prog.stat("physical_guard"), prog.level)),
		"Thủ chú thuật": _percent(Progress.BUILDS.guard_fraction(prog.stat("curse_guard"), prog.level)),
		"Tốc đánh": _percent(prog.stat("attack_speed")),
		"Chí mạng": _percent(prog.stat("crit")),
		"Sát thương chí mạng": _percent(prog.stat("crit_damage")),
		"Xuyên thủ": _percent(prog.stat("penetration")),
		"Chính xác": _percent(prog.stat("accuracy")),
		"Sát thương lên quái": _percent(prog.stat("mob_damage")),
		"Sát thương lên boss": _percent(prog.stat("boss_damage")),
		"Sát thương lên người chơi": _percent(prog.stat("pvp_damage")),
		"Lợi thế PK": _matchups(prog, "advantages"),
		"Bất lợi PK": _matchups(prog, "disadvantages"),
		"Giảm sát thương": _percent(prog.stat("reduction")),
		"Né tránh": _percent(prog.stat("dodge")),
		"Hút máu": _percent(prog.stat("leech")),
		"Hồi HP mỗi %s giây" % _number(Progress.BUILDS.base["regen_interval"]): _percent(prog.stat("regen")),
		"Hồi CE mỗi giây": _number(prog.stat("energy_regen")),
		"Hiệu lực khống chế": _percent(prog.stat("control")),
		"Kháng khống chế": _percent(prog.stat("control_resist")),
		"Giảm hồi chiêu": _percent(prog.stat("cooldown")),
		"Tốc chạy cộng thêm": _percent(prog.stat("move_speed")),
	}
	for id in prog.ATTRIBUTES:
		values[potential.NAMES[id]] = str(prog.allocated.get(id, 0))
	return values

static func _number(value: float) -> String:
	if value < 1000: return String.num(value, 2).replace(".", ",")
	var parts := String.num(value, 2).trim_suffix(".0").split(".")
	parts[0] = CampusHUD.grouped(parts[0].to_int())
	return ",".join(parts)

static func _percent(value: float) -> String:
	return _number(value * 100.0) + "%"

static func _matchups(progress: Progress, key: String) -> String:
	var data: Dictionary = Progress.BUILDS.classes.get(String(progress.gear.class_id), {})
	var names := PackedStringArray()
	for profession: String in data.get(key, []): names.append(Gear.CLASSES[StringName(profession)])
	return " · ".join(names)

func scroll(stage: CampusGame, p: Vector2, point: Vector2, step: int) -> void:
	if potential.editing or not PANEL.has_point(point - p): return
	if wardrobe.active:
		wardrobe.turn(signi(step))
		return
	first_row = clampi(first_row + step, 0, maxi(0, stats(stage).size() - VISIBLE_ROWS))

func click(stage: CampusGame, p: Vector2, point: Vector2) -> void:
	if wardrobe.tab(p).has_point(point):
		if not wardrobe.active:
			potential.editing = false
			wardrobe.show(stage.progress)
		return
	if wardrobe.active:
		if potential.tab(p, false).has_point(point) or potential.tab(p, true).has_point(point):
			wardrobe.close()
		else:
			wardrobe.click(stage, p, point)
			return
	if not potential.editing and point.x >= p.x + LIST.end.x and PANEL.has_point(point - p):
		scroll(stage, p, point, -1 if point.y < p.y + LIST.get_center().y else 1)
		return
	potential.click(stage, p, point)
	if potential.editing: first_row = 0

func draw_profile(hud: CampusHUD, p: Vector2) -> void:
	potential.draw_tabs(hud, p, wardrobe.active)
	hud.Look.filter(hud, wardrobe.tab(p), "Sưu tập", wardrobe.active)
	var panel := Rect2(p + PANEL.position, PANEL.size)
	hud.Look.panel(hud, panel)
	if wardrobe.active:
		wardrobe.draw(hud, p)
		return
	if potential.editing:
		potential.draw(hud, p)
		return
	var values := stats(hud.g)
	var names := values.keys()
	var height := LIST.size.y / VISIBLE_ROWS
	var origin := p + LIST.position
	for i in mini(VISIBLE_ROWS, names.size()):
		var index := first_row + i
		var row := Rect2(origin + Vector2(0, roundf(i * height)), Vector2(LIST.size.x, floorf(height)))
		if index % 2 == 0: hud.draw_rect(row, STRIPE)
		if row.has_point(hud.get_local_mouse_position()): hud.draw_rect(row, Color("ffb52e38"))
		var name: String = names[index]
		var baseline := row.position + Vector2(18, 27)
		hud.shop.label(name, baseline, 19, Shop.CREAM)
		var value: String = values[name]
		var value_at := baseline + Vector2(210, 0)
		var text_width: float = hud.shop.font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var available := row.end.x - value_at.x - 12
		var value_size := floori(19 * available / text_width) if text_width > available else 19
		hud.shop.label(value, value_at, value_size, Shop.GOLD)
	if names.size() <= VISIBLE_ROWS: return
	var track := Rect2(origin + Vector2(LIST.size.x + 10, 0), Vector2(8, LIST.size.y))
	hud.draw_rect(track.grow(1), hud.Look.INK)
	var unit := track.size.y / values.size()
	hud.draw_rect(Rect2(track.position + Vector2(0, first_row * unit), Vector2(8, unit * VISIBLE_ROWS)), hud.Look.AMBER)
