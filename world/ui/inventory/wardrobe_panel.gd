extends RefCounted

const Wardrobe := preload("res://world/progression/wardrobe.gd")
const Progress := preload("res://world/progression/hunt_progress.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Art := preload("res://world/ui/hud_art.gd")
const Form := preload("res://characters/figure/form.gd")
const PER_PAGE := 6
const OUTFITS_PER_PAGE := 4
const LINE_HEIGHT := 22
const GREEN := Color("9dff7a")
const SOFT := Color("ddc49f")

var catalog := Wardrobe.CATALOG
var active := false
var slot := Wardrobe.OUTFIT
var ids: Array[String] = []
var selected := ""
var page := 0
var page_size: int:
	get: return OUTFITS_PER_PAGE if has_tiers else PER_PAGE
var has_tiers := false
var pending := false
var message := ""
var _removed := false
var _class_id: StringName

func tab(p: Vector2) -> Rect2:
	return Rect2(p + Vector2(982, 81), Vector2(184, 50))

func category(p: Vector2, index: int) -> Rect2:
	return Rect2(p + Vector2(624 + 178 * index, 146), Vector2(174, 50))

func card(p: Vector2, index: int) -> Rect2:
	return Rect2(p + Vector2(625 + 267 * (index % 2), 204 + 75 * (index / 2)), Vector2(261, 68))

func arrow(p: Vector2, next: bool) -> Rect2:
	return Rect2(p + Vector2(732 if next else 624, 578), Vector2(50, 50))

func action(p: Vector2) -> Rect2:
	return Rect2(p + Vector2(948, 578), Vector2(206, 50))

func alternate(p: Vector2) -> Rect2:
	return Rect2(p + Vector2(800, 578), Vector2(139, 50))

func close() -> void:
	active = false
	pending = false
	message = ""

func show(progress: Progress, which := Wardrobe.OUTFIT) -> void:
	active = true
	_class_id = progress.gear.class_id
	slot = which
	ids.clear()
	has_tiers = false
	for id: String in catalog[slot]:
		if slot == Wardrobe.OUTFIT and not Form.supports(id, _class_id): continue
		if not ResourceLoader.exists(Wardrobe.art_path(id)): continue
		ids.append(id)
		if slot == Wardrobe.OUTFIT and catalog[slot][id].has("tier"):
			has_tiers = true
	var current: String = progress.wardrobe.worn.get(slot, "")
	_select(current if current in ids else (ids[0] if not ids.is_empty() else ""))

func _select(id: String) -> void:
	selected = id
	page = maxi(0, ids.find(id)) / page_size
	pending = false
	_removed = false
	message = ""

func pages() -> int:
	return ceili(float(ids.size()) / page_size)

func turn(step: int) -> void:
	if pages() <= 1: return
	_select(ids[posmod(page + step, pages()) * page_size])

# A preview is local to this tab. A hidden item stays hidden when it is worn.
func trying(progress: Progress) -> bool:
	if not active or _class_id != progress.gear.class_id or _removed: return false
	return selected in ids and selected != progress.wardrobe.worn.get(slot, "")

# An older save can contain a form that no longer belongs to the active class.
# Keep the save intact and show the regular empty slot until a valid item is worn.
static func equipped_item(progress: Progress, which: String) -> Wardrobe.Collection.Item:
	var item := progress.collection.equipped.get(which) as Wardrobe.Collection.Item
	if item and which == Wardrobe.OUTFIT and not Form.supports(item.icon, progress.gear.class_id):
		return null
	return item

func preview(progress: Progress, which: String) -> String:
	if which == slot and trying(progress): return selected
	if progress.collection.is_hidden(which): return ""
	var item := equipped_item(progress, which)
	return item.icon if item else ""

func click(stage: CampusGame, p: Vector2, point: Vector2) -> void:
	var progress := stage.progress
	if _class_id != progress.gear.class_id:
		show(progress, slot)
		return
	var wardrobe := progress.wardrobe
	for i in Wardrobe.SLOTS.size():
		if category(p, i).has_point(point):
			show(progress, Wardrobe.SLOTS[i])
			return
	for i in mini(page_size, ids.size() - page * page_size):
		if card(p, i).has_point(point):
			_select(ids[page * page_size + i])
			return
	if selected not in ids: return
	if pages() > 1:
		for next: bool in [false, true]:
			if arrow(p, next).has_point(point):
				turn(1 if next else -1)
				return
	var current: bool = selected == wardrobe.worn.get(slot, "")
	if alternate(p).has_point(point):
		if pending:
			pending = false
		elif current:
			var saved := progress.collection.toggle_visibility(slot, stage.save.checkpoint)
			message = "" if saved else "Không lưu được tùy chọn hiển thị."
		return
	if not action(p).has_point(point): return
	var save := stage.save.checkpoint
	var result: Error
	if current:
		result = wardrobe.take_off(progress, slot, save)
		_removed = result == OK
		message = "Đã tháo."
	elif wardrobe.has(progress, selected):
		result = wardrobe.wear(progress, selected, save)
		message = "Đã dùng. Chọn Hiện để nhìn thấy." if progress.collection.is_hidden(slot) else "Đang sử dụng."
	else:
		if not wardrobe.buy_blocked(progress, selected).is_empty() or slot == Wardrobe.TITLE:
			pending = false
			return
		if not pending:
			pending = true
			message = ""
			return
		pending = false
		result = wardrobe.buy(progress, selected, save)
		message = "Đã mua. Chọn Đổi để trang bị." if equipped_item(progress, slot) else "Đã mua. Chọn Dùng để trang bị."
	if result != OK: message = "Chưa lưu được. Hãy thử lại."

func _cost(hud: CampusHUD, info: Dictionary) -> String:
	if info.points > 0: return "%s điểm" % hud.grouped(info.points)
	return "%s Yên" % hud.grouped(info.yen)

func _source(info: Dictionary) -> String:
	if slot == Wardrobe.TITLE: return info.goal
	var step := "Cấp %d" % info.level
	if not info.chapter.is_empty(): step += " và hoàn thành " + info.chapter.to_upper()
	return step + ("  ·  Điểm từ boss phó bản" if info.points > 0 else "  ·  Mua bằng Yên")

func equipped_outfit(progress: Progress) -> Dictionary:
	# Hiding the picture does not change which outfit is worn.
	var id: String = progress.wardrobe.worn.get(Wardrobe.OUTFIT, "")
	if not Form.supports(id, progress.gear.class_id): return {}
	return catalog[Wardrobe.OUTFIT].get(id, {})

func ranked_outfit(progress: Progress, which: String) -> Dictionary:
	if which != Wardrobe.OUTFIT: return {}
	var info := equipped_outfit(progress)
	return {} if rarity(info).is_empty() else info

static func rarity(info: Dictionary) -> Dictionary:
	var tier: int = info.get("tier", -1)
	return Gear.RARITIES[tier] if tier >= 0 and tier < Gear.RARITIES.size() else {}

static func bonus_text(stat: String, value: float) -> String:
	var name: String = "EXP" if stat == "exp" else Gear.STAT_NAMES.get(stat, stat)
	return "%s +%s%%" % [name, String.num(value * 100.0, 2).trim_suffix(".0").replace(".", ",")]

static func is_capped(progress: Progress, bonuses: Dictionary) -> bool:
	return progress.at_level_cap and bonuses.has("exp")

static func detail_height(info: Dictionary) -> int:
	return 10 + (3 + info.get("bonuses", {}).size()) * LINE_HEIGHT

static func draw_equipped(hud: CampusHUD, info: Dictionary, line: Rect2) -> void:
	var rank := rarity(info)
	var bonuses: Dictionary = info.get("bonuses", {})
	var progress := hud.g.progress
	hud.shop.centered(info.name, line, 18, rank.color)
	line.position.y += LINE_HEIGHT
	var state := "Đang mặc" if not progress.collection.is_hidden(Wardrobe.OUTFIT) else "Đang mặc · Ẩn hình"
	hud.shop.centered(rank.name + "  ·  " + state, line, 16, hud.IVORY)
	for stat: String in bonuses:
		line.position.y += LINE_HEIGHT
		var capped := stat == "exp" and progress.at_level_cap
		hud.shop.centered(bonus_text(stat, bonuses[stat]), line, 16, SOFT if capped else GREEN)
	line.position.y += LINE_HEIGHT
	hud.shop.centered("Cấp tối đa · Không nhận EXP" if is_capped(progress, bonuses) else "Đổi hoặc tháo ở Sưu tập", line, 16, SOFT)

func _draw_card(hud: CampusHUD, box: Rect2, id: String) -> void:
	var progress := hud.g.progress
	var wardrobe := progress.wardrobe
	var info: Dictionary = catalog[slot][id]
	var owned := wardrobe.has(progress, id)
	var current: bool = wardrobe.worn.get(slot, "") == id
	var detail := ""
	var tint := SOFT
	if current:
		detail = "Đang ẩn" if progress.collection.is_hidden(slot) else "Đang dùng"
		tint = GREEN
	elif owned:
		detail = "Đã sở hữu"
		tint = GREEN
	elif slot == Wardrobe.TITLE:
		detail = "Chưa đạt"
	else:
		detail = _cost(hud, info)
		tint = hud.GOLD
	hud.Look.card(hud, box, selected == id)
	if box.has_point(hud.get_local_mouse_position()): hud.draw_rect(box.grow(-3), Color("ffb52e22"))
	var rank := rarity(info)
	if not rank.is_empty():
		hud.Look.slot(hud, Rect2(box.position + Vector2(7, 6), Vector2(56, 56)), rank.color, true)
	Art.item(hud, id, box.position + Vector2(35, 34), 55 if rank.is_empty() else 50)
	var line := Rect2(box.position + Vector2(66, 6), Vector2(189, 27))
	hud.shop.centered(info.name, line, 18, rank.get("color", hud.IVORY))
	line.position.y += 28
	hud.shop.centered(detail, line, 17, tint)
	if current: hud.Look.check(hud, box.position + Vector2(50, 52), 20)
	elif not owned and not wardrobe.buy_blocked(progress, id).is_empty():
		hud.Look.lock(hud, box.position + Vector2(50, 52), 20)

func _bonus_column(hud: CampusHUD, line: Rect2, stats: Dictionary, other: Dictionary, worn: bool) -> void:
	# Match common attributes first. The remaining rows also show bonuses lost on a swap.
	for shared: bool in [true, false]:
		var keys := other if worn and shared else stats
		for stat: String in keys:
			if not stats.has(stat) or other.has(stat) != shared: continue
			var amount: float = stats[stat]
			var tint := hud.IVORY
			if stat == "exp" and hud.g.progress.at_level_cap:
				tint = SOFT
			elif worn:
				if not shared: tint = hud.shop.RED
			elif amount > other.get(stat, 0.0):
				tint = GREEN
			elif amount < other.get(stat, 0.0):
				tint = hud.shop.RED
			hud.shop.centered(bonus_text(stat, amount), line, 17, tint)
			line.position.y += LINE_HEIGHT

func _draw_outfit(hud: CampusHUD, p: Vector2, info: Dictionary, current: bool) -> void:
	var progress := hud.g.progress
	var wearing := equipped_outfit(progress)
	var previous: Dictionary = wearing.get("bonuses", {})
	var bonuses: Dictionary = info.get("bonuses", {})
	var rank := rarity(info)
	var source := _source(info)
	if not rank.is_empty(): source = rank.name + "  ·  " + source
	var line := Rect2(p + Vector2(625, 351), Vector2(528, 24))
	hud.shop.centered(source, line, 17, rank.get("color", hud.GOLD))
	line.position.y += 24
	if not current and not wearing.is_empty():
		line.size.x = 258
		hud.shop.centered("Đang mặc · " + wearing.name, line, 17, rarity(wearing).get("color", hud.GOLD))
		_bonus_column(hud, Rect2(line.position + Vector2(0, 24), Vector2(258, LINE_HEIGHT)), previous, bonuses, true)
		hud.draw_line(p + Vector2(889, 380), p + Vector2(889, 527), hud.Look.TAN, 1)
		line.position.x += 270
	var heading := "Đang mặc" if current else "Đang xem"
	hud.shop.centered(heading + " · " + info.name, line, 17, rank.get("color", hud.GOLD))
	line.position.y += 24
	line.size.y = LINE_HEIGHT
	if bonuses.is_empty():
		hud.shop.centered("Không cộng chỉ số", line, 17, SOFT)
	else:
		_bonus_column(hud, line, bonuses, previous, false)
	var note := ""
	if is_capped(progress, bonuses) or is_capped(progress, previous): note = "Đã đạt cấp tối đa · Không nhận thêm EXP"
	elif not current and not wearing.is_empty(): note = "Xanh tăng · Đỏ giảm hoặc mất khi đổi"
	elif not current: note = "Chỉ cộng chỉ số khi mặc"
	if not note.is_empty():
		hud.shop.centered(note, Rect2(p + Vector2(625, 531), Vector2(528, 21)), 16, SOFT)

func draw(hud: CampusHUD, p: Vector2) -> void:
	var progress := hud.g.progress
	if _class_id != progress.gear.class_id: show(progress, slot)
	var wardrobe := progress.wardrobe
	for i in Wardrobe.SLOTS.size():
		var key: String = Wardrobe.SLOTS[i]
		var name: String = Wardrobe.Collection.ENTRIES[key].name
		hud.Look.filter(hud, category(p, i), name, slot == key)
	if ids.is_empty():
		hud.text("Chưa có mẫu để xem.", p + Vector2(889, 370), 20, SOFT)
		return
	for i in mini(page_size, ids.size() - page * page_size):
		_draw_card(hud, card(p, i), ids[page * page_size + i])
	var info: Dictionary = catalog[slot][selected]
	var current: bool = wardrobe.worn.get(slot, "") == selected
	var owned := wardrobe.has(progress, selected)
	var blocked := wardrobe.buy_blocked(progress, selected)
	if has_tiers:
		_draw_outfit(hud, p, info, current)
	else:
		_draw_description(hud, p, info)
	_draw_status(hud, p, info, current, owned, blocked)
	_draw_actions(hud, p, info, current, owned, blocked)

func _draw_description(hud: CampusHUD, p: Vector2, info: Dictionary) -> void:
	var progress := hud.g.progress
	hud.draw_line(p + Vector2(630, 430), p + Vector2(1148, 430), hud.Look.TAN, 1.5)
	var box := Rect2(p + Vector2(625, 435), Vector2(528, 34))
	var title: String = info.name
	if slot == Wardrobe.MOUNT: title += "   ·   +%d%% tốc độ" % roundi(info.speed * 100)
	hud.shop.centered(title, box, 22, hud.GOLD)
	box.position.y += 33
	hud.shop.centered(_source(info), box, 18, hud.IVORY)
	box.position.y += 29
	var detail := "Chỉ đổi trang phục, giữ nguyên chỉ số."
	if selected == "title_hunter":
		detail = "Khu giáo viên, %s  ·  Kỷ lục %s điểm" % [hud.g.zones[hud.g.INSTRUCTOR_AREA].title, hud.grouped(progress.wardrobe.best_hunt(progress))]
	elif selected == "title_domain":
		detail = "Gặp Ijichi đổi %d mảnh từ cấp %d sau khi nhận thưởng %s." % [progress.domain.PRICE, progress.domain.MIN_LEVEL, progress.domain.CHAPTER.to_upper()]
	elif slot == Wardrobe.TITLE: detail = "Tự mở khi đạt thành tích. Hiện phía trên tên nhân vật."
	elif slot == Wardrobe.MOUNT: detail = "Ngoài phó bản, tự cưỡi sau %d giây không giao chiến." % Wardrobe.REMOUNT_DELAY
	hud.shop.centered(detail, box, 17, SOFT)

func _draw_status(hud: CampusHUD, p: Vector2, info: Dictionary, current: bool, owned: bool, blocked: String) -> void:
	var progress := hud.g.progress
	var box := Rect2(p + Vector2(625, 552), Vector2(528, 24))
	var status := message
	var tint := GREEN
	if pending:
		status = "Xác nhận mua %s với %s?" % [info.name, _cost(hud, info)]
		tint = hud.GOLD
	elif status.is_empty() and current:
		status = "Đang ẩn" if progress.collection.is_hidden(slot) else "Đang sử dụng"
	elif status.is_empty() and not owned:
		status = "Chưa đạt thành tích" if slot == Wardrobe.TITLE else blocked
		if status.is_empty(): status = "Có thể mua ngay"
		else: tint = hud.GOLD
	elif status.is_empty(): status = "Đã sở hữu"
	elif status.begins_with("Chưa lưu") or status.begins_with("Không lưu"): tint = hud.shop.RED
	if not owned and has_tiers and info.points > 0 and pages() > 1:
		status += "  ·  Có %s điểm" % hud.grouped(progress.dungeon_log.points)
	hud.shop.centered(status, box, 18, tint)

func _draw_actions(hud: CampusHUD, p: Vector2, info: Dictionary, current: bool, owned: bool, blocked: String) -> void:
	var progress := hud.g.progress
	if pages() > 1:
		hud.shop.button(arrow(p, false), "‹")
		hud.shop.button(arrow(p, true), "›")
		hud.text("%d/%d" % [page + 1, pages()], p + Vector2(702, 610), 19, hud.IVORY)
	elif slot != Wardrobe.TITLE and info.points > 0:
		hud.shop.centered("%s điểm" % hud.grouped(progress.dungeon_log.points), Rect2(p + Vector2(624, 579), Vector2(158, 48)), 18, hud.GOLD)
	if current:
		hud.shop.button(alternate(p), "Hiện" if progress.collection.is_hidden(slot) else "Ẩn")
		hud.shop.button(action(p), "Tháo", true)
	elif owned:
		hud.shop.button(action(p), "Đổi" if equipped_item(progress, slot) else "Dùng", true)
	elif slot != Wardrobe.TITLE:
		if pending: hud.shop.button(alternate(p), "Hủy")
		hud.shop.button(action(p), "Xác nhận" if pending else "Mua  ·  " + _cost(hud, info), true, blocked.is_empty())
