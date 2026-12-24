extends RefCounted

const Hero := preload("res://characters/yuji/yuji.gd")
const Gear := preload("res://world/hunt_equipment.gd")
const ExpFormat := preload("res://world/exp_format.gd")
const Progress := preload("res://world/hunt_progress.gd")
const Collection := preload("res://world/campus_collection.gd")
const Art := preload("res://world/hud_art.gd")
const Shop := preload("res://world/campus_shop.gd")
const WIDTH := 554
const SLOT_SIDE := 82
const EYE := preload("res://world/hud_art/visibility.svg")

const FRAME := preload("res://world/hud_art/collection_frame.svg")
const FEET := Vector2(313, 440)

var idle_time := 0.0
var rig: Hero.Locomotion
var potential := preload("res://world/campus_potential.gd").new()

func attach(hud: Node2D) -> void:
	if Hero.Locomotion.PROFILE.validation_error().is_empty():
		rig = Hero.Locomotion.new()
		rig.scale = Vector2.ONE * 1.25
		rig.hide()
		hud.add_child(rig)

func update_preview(origin: Vector2, open: bool) -> void:
	if rig:
		rig.visible = open
		if rig.visible:
			rig.position = origin + FEET
			rig.idle(idle_time)

func equipped_cell(origin: Vector2, index: int) -> Rect2:
	return Rect2(origin + Vector2(477 if index >= 3 else 67, 174 + 111 * (index % 3)),
		Vector2.ONE * SLOT_SIDE)

func collection_cell(origin: Vector2, index: int) -> Rect2:
	return Rect2(origin + Vector2(60 + 132 * index, 516), Vector2(112, 110))

func eye_button(origin: Vector2) -> Rect2:
	return Rect2(origin + Vector2(490, 533), Vector2(48, 48))

func visibility_row(origin: Vector2, index: int) -> Rect2:
	return Rect2(origin + Vector2(401, 386 + index * 42), Vector2(174, 42))

func item_at(origin: Vector2, point: Vector2, gear: Gear) -> String:
	for i in Collection.ENTRIES.size():
		if collection_cell(origin, i).has_point(point):
			return Collection.ENTRIES.keys()[i]
	for i in Gear.SLOTS.size():
		if equipped_cell(origin, i).has_point(point):
			return gear.equipped.get(Gear.SLOTS.keys()[i], "")
	return ""

func idle_rect(origin: Vector2) -> Rect2:
	var atlas := Hero.ATLAS
	var frame := Rect2(atlas.frame_rects[0])
	var scale := atlas.frame_scale(0) * 1.25
	var feet := origin + FEET + Vector2(0, Hero.idle_offset(idle_time))
	return Rect2(feet + ((frame.position - atlas.foot_anchors[0]) * scale).round(), frame.size * scale)

func draw(hud: CampusHUD, origin: Vector2) -> void:
	var shop = hud.shop
	var progress = hud.g.progress
	var box := Rect2(origin + Vector2(36, 87), Vector2(WIDTH, 552))
	hud.paper(box, Color("391924"), 10, Shop.BORDER)
	shop.centered(hud.g.player_name, Rect2(box.position + Vector2(0, 10), Vector2(WIDTH, 36)), 25, Shop.GOLD)
	var summary := "%s   ·   Cấp %d" % [progress.CLASS_PROFILE.class_name_vi, progress.level]
	shop.centered(summary, Rect2(box.position + Vector2(0, 48), Vector2(WIDTH, 28)), 18, Shop.CREAM)
	for height in [166, 508]:
		hud.draw_line(origin + Vector2(55, height), origin + Vector2(571, height), Shop.BORDER, 1)
	hud.draw_set_transform(origin + FEET, 0, Vector2(1, 0.15))
	hud.draw_circle(Vector2.ZERO, 91, Color("1e1019"))
	hud.draw_set_transform(Vector2.ZERO)
	if not rig:
		hud.draw_texture_rect_region(Hero.ATLAS.texture, idle_rect(origin), Rect2(Hero.ATLAS.frame_rects[0]))
	var gear = progress.gear
	var index := 0
	for slot in Gear.SLOTS:
		var center := equipped_cell(origin, index).get_center()
		var id: String = gear.equipped.get(slot, "")
		Art.tile(hud, id, center, Color("97756c"), SLOT_SIDE, idle_time)
		shop.centered(Gear.SLOTS[slot], Rect2(center + Vector2(-48, 41), Vector2(96, 26)), 17, Shop.CREAM)
		index += 1
	shop.centered("Đang mặc   %d / %d" % [gear.equipped.size(), Gear.SLOTS.size()],
		Rect2(origin + Vector2(216, 456), Vector2(194, 36)), 16, Shop.GOLD)
	draw_collection(hud, origin)

func draw_slot(hud: CampusHUD, slot: String, center: Vector2, side: float) -> void:
	hud.draw_texture_rect(FRAME, Rect2(center - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
	var item = hud.g.progress.collection.equipped.get(slot)
	if item:
		Art.item(hud, item.icon, center, side * 0.78)

func draw_collection(hud: CampusHUD, origin: Vector2) -> void:
	var mouse := hud.get_local_mouse_position()
	var opened := hud.bag.visibility_open
	var index := 0
	for slot in Collection.ENTRIES:
		var cell := collection_cell(origin, index)
		var focused: bool = (not opened and cell.has_point(mouse)) or hud.bag.selected == slot
		draw_slot(hud, slot, cell.get_center() - Vector2(0, 14), 78 if focused else 74)
		var label := Rect2(cell.position + Vector2(0, 79), Vector2(cell.size.x, 28))
		hud.shop.centered(Collection.ENTRIES[slot].name, label, 16, Shop.GOLD if focused else Shop.CREAM)
		index += 1
	var eye := eye_button(origin)
	var hidden := hud.g.progress.collection.hidden.size() == Collection.ENTRIES.size()
	hud.draw_texture_rect_region(EYE, eye.grow(2 if eye.has_point(mouse) else 0), Rect2(128 if hidden else 0, 0, 128, 128))
	hud.shop.centered("Hiển thị", Rect2(eye.position + Vector2(-26, 62), Vector2(100, 28)), 16, Shop.GOLD)
	if opened:
		draw_visibility(hud, origin, mouse)

func draw_visibility(hud: CampusHUD, origin: Vector2, mouse: Vector2) -> void:
	var ids := Collection.ENTRIES.keys()
	hud.paper(visibility_row(origin, 0).merge(visibility_row(origin, ids.size() - 1)).grow(6), Color("321521"), 8, Shop.GOLD)
	for i in ids.size():
		var row := visibility_row(origin, i)
		if row.has_point(mouse): hud.draw_rect(row, Color("ffcb6426"))
		var box := Rect2(row.position + Vector2(10, 11), Vector2(20, 20))
		hud.paper(box, Color("1c0c12"), 4, Shop.BORDER)
		if not hud.g.progress.collection.is_hidden(ids[i]):
			var p := box.position
			hud.draw_polyline(PackedVector2Array([p + Vector2(4, 10), p + Vector2(9, 15), p + Vector2(17, 5)]), Shop.GOLD, 3, true)
		hud.shop.label(Collection.ENTRIES[ids[i]].name, row.position + Vector2(42, 27), 17)

const PANEL := Rect2(612, 141, 554, 448)
const LIST := Rect2(628, 157, 502, 416)
const VISIBLE_ROWS := 10
const STRIPE := Color("debc8d")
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
		"Sinh lực": "%d / %d" % [stage.life, stage.max_life],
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
	return String.num(value, 2).replace(".", ",")

static func _percent(value: float) -> String:
	return _number(value * 100.0) + "%"

static func _matchups(progress: Progress, key: String) -> String:
	var data: Dictionary = Progress.BUILDS.classes.get(String(progress.gear.class_id), {})
	var names := PackedStringArray()
	for profession: String in data.get(key, []): names.append(Gear.CLASSES[StringName(profession)])
	return " · ".join(names)

func scroll(stage: CampusGame, p: Vector2, point: Vector2, step: int) -> void:
	if potential.editing or not PANEL.has_point(point - p): return
	first_row = clampi(first_row + step, 0, maxi(0, stats(stage).size() - VISIBLE_ROWS))

func click(stage: CampusGame, p: Vector2, point: Vector2) -> void:
	if not potential.editing and point.x >= p.x + LIST.end.x and PANEL.has_point(point - p):
		scroll(stage, p, point, -1 if point.y < p.y + LIST.get_center().y else 1)
		return
	potential.click(stage, p, point)
	if potential.editing: first_row = 0

func draw_profile(hud: CampusHUD, p: Vector2) -> void:
	potential.draw_tabs(hud, p)
	var panel := Rect2(p + PANEL.position, PANEL.size)
	hud.paper(panel, Color("f2dbb4"), 7, Shop.BORDER)
	hud.draw_rect(panel.grow(-6), Color("c69b66"), false, 1)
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
		if row.has_point(hud.get_local_mouse_position()): hud.draw_rect(row, Color("ffefb873"))
		var name: String = names[index]
		var baseline := row.position + Vector2(18, 27)
		hud.shop.label(name, baseline, 18, Shop.RED)
		var value: String = values[name]
		var value_at := baseline + Vector2(210, 0)
		var text_width: float = hud.shop.font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var available := row.end.x - value_at.x - 12
		var value_size := floori(19 * available / text_width) if text_width > available else 19
		hud.shop.label(value, value_at, value_size, Shop.DARK)
	if names.size() <= VISIBLE_ROWS: return
	var track := Rect2(origin + Vector2(LIST.size.x + 10, 0), Vector2(8, LIST.size.y))
	hud.draw_rect(track, Color("9c673e"))
	var unit := track.size.y / values.size()
	hud.draw_rect(Rect2(track.position + Vector2(0, first_row * unit), Vector2(8, unit * VISIBLE_ROWS)), Color("e99937"))
