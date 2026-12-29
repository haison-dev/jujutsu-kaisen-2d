extends RefCounted

const Wardrobe := preload("res://world/progression/wardrobe.gd")
const Progress := preload("res://world/progression/hunt_progress.gd")
const Art := preload("res://world/ui/hud_art.gd")
const PER_PAGE := 6
const GREEN := Color("9dff7a")
const SOFT := Color("ddc49f")

var active := false
var slot := Wardrobe.OUTFIT
var ids: Array[String] = []
var selected := ""
var page := 0
var pending := false
var message := ""
var _removed := false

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
	slot = which
	ids.clear()
	for id: String in Wardrobe.CATALOG[slot]:
		if ResourceLoader.exists(Wardrobe.art_path(id)): ids.append(id)
	var current: String = progress.wardrobe.worn.get(slot, "")
	_select(current if current in ids else (ids[0] if not ids.is_empty() else ""))

func _select(id: String) -> void:
	selected = id
	page = maxi(0, ids.find(id)) / PER_PAGE
	pending = false
	_removed = false
	message = ""

func pages() -> int:
	return ceili(float(ids.size()) / PER_PAGE)

func turn(step: int) -> void:
	if pages() <= 1: return
	_select(ids[posmod(page + step, pages()) * PER_PAGE])

# A preview is local to this tab. A hidden item stays hidden when it is worn.
func trying(progress: Progress) -> bool:
	return active and not _removed and not selected.is_empty() and selected != progress.wardrobe.worn.get(slot, "")

func preview(progress: Progress, which: String) -> String:
	if which == slot and trying(progress): return selected
	var item := progress.collection.visible_item(which)
	return item.icon if item else ""

func click(stage: CampusGame, p: Vector2, point: Vector2) -> void:
	var progress := stage.progress
	var wardrobe := progress.wardrobe
	for i in Wardrobe.SLOTS.size():
		if category(p, i).has_point(point):
			show(progress, Wardrobe.SLOTS[i])
			return
	for i in mini(PER_PAGE, ids.size() - page * PER_PAGE):
		if card(p, i).has_point(point):
			_select(ids[page * PER_PAGE + i])
			return
	if selected.is_empty(): return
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
		message = "Đã mua. Chọn Đổi để trang bị." if wardrobe.worn.has(slot) else "Đã mua. Chọn Dùng để trang bị."
	if result != OK: message = "Chưa lưu được. Hãy thử lại."

func _cost(hud: CampusHUD, info: Dictionary) -> String:
	if info.points > 0: return "%s điểm" % hud.grouped(info.points)
	return "%s Yên" % hud.grouped(info.yen)

func _source(info: Dictionary) -> String:
	if slot == Wardrobe.TITLE: return info.goal
	var step := "Cấp %d" % info.level
	if not info.chapter.is_empty(): step += " và hoàn thành " + info.chapter.to_upper()
	return step + ("  ·  Điểm từ boss phó bản" if info.points > 0 else "  ·  Mua bằng Yên")

func _draw_card(hud: CampusHUD, box: Rect2, id: String) -> void:
	var progress := hud.g.progress
	var wardrobe := progress.wardrobe
	var info := Wardrobe.entry(id)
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
	Art.item(hud, id, box.position + Vector2(35, 34), 55)
	var line := Rect2(box.position + Vector2(66, 6), Vector2(189, 27))
	hud.shop.centered(info.name, line, 18, hud.IVORY)
	line.position.y += 28
	hud.shop.centered(detail, line, 17, tint)
	if current: hud.Look.check(hud, box.position + Vector2(50, 52), 20)
	elif not owned and not wardrobe.buy_blocked(progress, id).is_empty():
		hud.Look.lock(hud, box.position + Vector2(50, 52), 20)

func draw(hud: CampusHUD, p: Vector2) -> void:
	var progress := hud.g.progress
	var wardrobe := progress.wardrobe
	for i in Wardrobe.SLOTS.size():
		var key: String = Wardrobe.SLOTS[i]
		var name: String = Wardrobe.Collection.ENTRIES[key].name
		hud.Look.filter(hud, category(p, i), name, slot == key)
	if ids.is_empty():
		hud.text("Chưa có mẫu để xem.", p + Vector2(889, 370), 20, SOFT)
		return
	for i in mini(PER_PAGE, ids.size() - page * PER_PAGE):
		_draw_card(hud, card(p, i), ids[page * PER_PAGE + i])
	hud.draw_line(p + Vector2(630, 430), p + Vector2(1148, 430), hud.Look.TAN, 1.5)
	var info := Wardrobe.entry(selected)
	var current: bool = wardrobe.worn.get(slot, "") == selected
	var owned := wardrobe.has(progress, selected)
	var blocked := wardrobe.buy_blocked(progress, selected)
	var box := Rect2(p + Vector2(625, 435), Vector2(528, 34))
	var title: String = info.name
	if slot == Wardrobe.MOUNT: title += "   ·   +%d%% tốc độ" % roundi(info.speed * 100)
	hud.shop.centered(title, box, 22, hud.GOLD)
	box.position.y += 33
	hud.shop.centered(_source(info), box, 18, hud.IVORY)
	box.position.y += 29
	var detail := "Chỉ đổi trang phục, giữ nguyên chỉ số."
	if selected == "title_hunter":
		detail = "Khu giáo viên, %s  ·  Kỷ lục %s điểm" % [hud.g.zones[hud.g.INSTRUCTOR_AREA].title, hud.grouped(wardrobe.best_hunt(progress))]
	elif selected == "title_domain":
		detail = "Gặp Ijichi đổi %d mảnh từ cấp %d sau khi nhận thưởng %s." % [progress.domain.PRICE, progress.domain.MIN_LEVEL, progress.domain.CHAPTER.to_upper()]
	elif slot == Wardrobe.TITLE: detail = "Tự mở khi đạt thành tích. Hiện phía trên tên nhân vật."
	elif slot == Wardrobe.MOUNT: detail = "Ngoài phó bản, tự cưỡi sau %d giây không giao chiến." % Wardrobe.REMOUNT_DELAY
	hud.shop.centered(detail, box, 17, SOFT)
	box.position.y += 32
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
	hud.shop.centered(status, box, 18, tint)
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
		hud.shop.button(action(p), "Đổi" if wardrobe.worn.has(slot) else "Dùng", true)
	elif slot != Wardrobe.TITLE:
		if pending: hud.shop.button(alternate(p), "Hủy")
		hud.shop.button(action(p), "Xác nhận" if pending else "Mua  ·  " + _cost(hud, info), true, blocked.is_empty())
