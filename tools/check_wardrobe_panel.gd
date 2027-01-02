extends "res://tools/ui_check.gd"

const WardrobePanel := preload("res://world/ui/inventory/wardrobe_panel.gd")
const Wardrobe := WardrobePanel.Wardrobe
var panel: WardrobePanel
var p := Vector2.ZERO

func check_size(size: Vector2i) -> void:
	for profession: StringName in CampusGame.Classes.PROFILES:
		create_stage(size, profession)
		await process_frame
		var bag := hud.bag
		var character := bag.character
		panel = character.wardrobe
		p = bag.profile_origin()
		key(KEY_C)
		check(bag.open and bag.view == bag.View.CHARACTER, "Không mở được Nhân vật")
		_layout()
		tap(panel.tab(p).get_center())
		await check_labels(["Chỉ số", "Tiềm năng", "Sưu tập", "Ngoại trang", "Thú cưỡi", "Danh hiệu", "Cần cấp 5"])
		check(panel.active, "Không mở được Sưu tập")
		for id: String in Wardrobe.OUTFITS:
			check((id in panel.ids) == WardrobePanel.Form.supports(id, profession), "Sai lớp của mẫu " + id)
		tap(panel.action(p).get_center())
		check(not panel.pending and stage.progress.wardrobe.owned.is_empty(), "Mua được khi chưa đủ cấp")
		await _test_outfits()
		if not failed: await _test_ranked()
		if not failed: await _test_forms()
		if not failed: await _test_titles()
		if not failed: await _test_mounts()
		if not failed: await _bag()
		stage.free()
		if failed: return
		print("OK: %s outfit preview, purchase, saved appearance, titles and mounts at %dp" % [profession, size.y])

func _layout() -> void:
	var character := hud.bag.character
	var tabs: Array[Rect2] = [character.potential.tab(p, false), character.potential.tab(p, true), panel.tab(p)]
	for i in tabs.size():
		check(Rect2(Vector2.ZERO, hud.size_ui()).encloses(tabs[i]), "Thẻ ngoài màn hình")
		if i > 0: check(not tabs[i - 1].intersects(tabs[i]), "Các thẻ chồng lên nhau")
	var bounds := Rect2(p + character.PANEL.position, character.PANEL.size)
	var controls: Array[Rect2] = [panel.action(p), panel.alternate(p), panel.arrow(p, false), panel.arrow(p, true)]
	for i in 3: controls.append(panel.category(p, i))
	for i in panel.page_size: controls.append(panel.card(p, i))
	for i in controls.size():
		check(bounds.encloses(controls[i]) and controls[i].size.y * hud.scale.y >= 44, "Vùng bấm quá nhỏ hoặc ngoài bảng %s" % controls[i])
		for j in i: check(not controls[i].intersects(controls[j]), "Vùng bấm đè nhau")

func _refresh() -> void:
	hud.bag.tick(1.0 / 30)
	hud.refresh(1.0 / 30)

func _outfit(rig: Node2D) -> String:
	var cloth: Texture2D = rig.get_meta(&"outfit") if rig.has_meta(&"outfit") else null
	return cloth.resource_path if cloth else ""

func _saved() -> void:
	var again := HuntSave.new(stage.save_path, stage.class_id)
	check(again.load_error == OK and again.progress.wardrobe.snapshot() == stage.progress.wardrobe.snapshot(), "Không giữ trang phục khi tải lại")
	check(again.progress.collection.hidden == stage.progress.collection.hidden, "Không giữ trạng thái ẩn")

func _test_outfits() -> void:
	var progress := stage.progress
	var rig := hud.bag.character.rig
	var slot := Wardrobe.OUTFIT
	var id := "outfit_training"
	var price: int = Wardrobe.OUTFITS[id].yen
	set_level(20)
	progress.yen = price
	var before := progress.used_slots
	_refresh()
	check(_outfit(rig) == Wardrobe.art_path(id) and _outfit(stage.hero).is_empty(), "Xem thử đã đổi người thật")
	tap(panel.action(p).get_center())
	await check_labels(["Xác nhận mua", "Hủy"])
	tap(panel.alternate(p).get_center())
	check(not panel.pending and progress.yen == price, "Hủy vẫn mất tiền")
	tap(panel.action(p).get_center())
	tap(panel.action(p).get_center())
	check(progress.yen == 0 and progress.wardrobe.owned == [id] and not progress.wardrobe.worn.has(slot), "Mua không đúng giá hoặc tự mặc")
	tap(panel.action(p).get_center())
	_refresh()
	await check_labels(["Ẩn", "Tháo"])
	check(progress.collection.icon_for(slot) == id and _outfit(stage.hero) == Wardrobe.art_path(id), "Ngoại trang chưa hiện trên người")
	_saved()
	tap(panel.alternate(p).get_center())
	_refresh()
	check(progress.collection.is_hidden(slot) and _outfit(stage.hero).is_empty() and _outfit(rig).is_empty(), "Ẩn vẫn còn áo")
	_saved()
	tap(panel.alternate(p).get_center())
	tap(panel.card(p, 1).get_center())
	_refresh()
	await check_labels(["Cần cấp 30"])
	check(_outfit(rig) != _outfit(stage.hero), "Xem bộ khác làm thay đổi bộ đang mặc")
	tap(panel.card(p, 0).get_center())
	tap(panel.action(p).get_center())
	_refresh()
	check(_outfit(rig).is_empty() and _outfit(stage.hero).is_empty(), "Tháo vẫn còn áo trong phần xem trước")
	check(not progress.wardrobe.worn.has(slot) and progress.used_slots == before, "Tháo bị mất ô")
	set_level(80)
	progress.yen = 999999
	progress.dungeon_log.points = 999
	progress.tutorial.progress = progress.Tutorial.Progress.COMPLETE
	progress.story.chapter = progress.story.index_of("s19")
	progress.story.step = progress.story.Step.COMPLETE
	progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	for i in range(1, panel.ids.size()):
		if i % panel.page_size == 0: tap(panel.arrow(p, true).get_center())
		tap(panel.card(p, i % panel.page_size).get_center())
		var which := panel.ids[i]
		var data := Wardrobe.entry(which)
		var money := progress.yen
		var points := progress.dungeon_log.points
		check(panel.selected == which, "Nhấn nhầm mẫu " + which)
		tap(panel.action(p).get_center())
		tap(panel.action(p).get_center())
		check(progress.wardrobe.owned.has(which) and progress.yen == money - data.yen and progress.dungeon_log.points == points - data.points, "Sai tiền hoặc điểm " + which)
		tap(panel.action(p).get_center())
		_refresh()
		check(progress.collection.icon_for(slot) == which and _outfit(stage.hero) == Wardrobe.art_path(which), "Đổi bộ thất bại " + which)
	_saved()

func _test_ranked() -> void:
	# Exercise the display contract without changing shop rules, save data or the shared catalog.
	var progress := stage.progress
	var bag := hud.bag
	var worn: String = progress.wardrobe.worn[Wardrobe.OUTFIT]
	var candidate := panel.ids.front() as String
	var real := progress.wardrobe.snapshot()
	var stats := bag.character.stats(stage)
	var exp_before := progress.current_exp
	panel.catalog = Wardrobe.CATALOG.duplicate(true)
	var outfits: Dictionary = panel.catalog[Wardrobe.OUTFIT]
	outfits[worn].tier = 5
	outfits[worn].bonuses = {
		"hp": 0.08, "physical_guard": 0.05, "curse_guard": 0.05, "energy_regen": 0.06, "cooldown": 0.03, "exp": 0.1,
	}
	outfits[candidate].tier = 5
	outfits[candidate].bonuses = {
		"physical_attack": 0.05, "curse_attack": 0.05, "crit": 0.03, "crit_damage": 0.08, "penetration": 0.03, "exp": 0.1,
	}
	panel.show(progress)
	_layout()
	check(panel.page > 0 and panel.selected == worn, "Mở Sưu tập không tìm trang có bộ đang mặc")
	var tier := WardrobePanel.rarity(outfits[worn])
	check(tier.color == WardrobePanel.Gear.RARITIES[5].color, "Sai màu phẩm ngoại trang")
	await check_labels([tier.name, "HP +8%", "EXP +10%", "Không nhận thêm EXP"])
	tap(panel.arrow(p, true).get_center())
	_refresh()
	check(panel.page == 0 and panel.selected == candidate and panel.trying(progress), "Lật trang không chọn bộ thử")
	await check_labels(["Đang mặc", "Đang xem", "Xem thử · Chưa cộng chỉ số", "HP +8%", "Hồi CE +6%", "Sát thương chí mạng +8%", "Xuyên thủ +3%", "EXP +10%"])
	for column in 2:
		var x := p.x + 754 + 270 * column
		var labels := PackedStringArray()
		for pos in hud.captions:
			if absf(pos.x - x) > 1 or pos.y < p.y + 399 or pos.y > p.y + 530: continue
			var value := hud.captions[pos]
			labels.append(value)
			check(hud.shop.width(value, 17) < 258, "Chữ vượt cột so sánh " + value)
		check(labels.size() == 6 and labels.has("EXP +10%"), "Thiếu dòng so sánh %s" % str(labels))
	check(progress.wardrobe.snapshot() == real and progress.current_exp == exp_before, "Xem thử đã đổi save hoặc EXP")
	check(bag.character.stats(stage) == stats and _outfit(stage.hero) == Wardrobe.art_path(worn), "Xem thử làm thay đổi chỉ số hoặc hình đang mặc")
	set_level(progress.GROWTH.MAX_LEVEL - 1)
	outfits[candidate].bonuses.exp = 0.0825
	await check_labels(["Xanh tăng", "EXP +10%", "EXP +8,25%"])
	check(not "\n".join(hud.labels).contains("Không nhận thêm EXP"), "Chặn EXP trước cấp tối đa")
	set_level(progress.GROWTH.MAX_LEVEL)
	var cell := bag.character.collection_cell(bag.origin(), 0)
	var hover := InputEventMouseMotion.new()
	hover.position = cell.get_center() * hud.scale
	stage._unhandled_input(hover)
	await check_labels(["Chọn Xem sưu tập để so sánh", "HP +8%", "Cấp tối đa · Không nhận EXP"])
	tap(cell.get_center())
	var menu := bag._menu_box(1)
	check(Rect2(bag.origin(), bag.SIZE).encloses(menu), "Menu ngoại trang vượt ngoài Túi")
	await check_labels(["Thần thoại", "Hồi CE +6%", "EXP +10%", "Xem sưu tập"])
	tap(bag._action_rect(bag.ItemAction.COLLECTION).get_center())
	check(panel.active and panel.selected == worn and not panel.trying(progress), "Túi chưa quay lại bộ đang mặc")
	tap(panel.alternate(p).get_center())
	_refresh()
	await check_labels(["Đang ẩn", "HP +8%", "EXP +10%"])
	check(progress.wardrobe.snapshot() == real and _outfit(stage.hero).is_empty(), "Ẩn hình đã tháo bộ đang mặc")
	tap(panel.alternate(p).get_center())
	panel.catalog = Wardrobe.CATALOG
	panel.show(progress)
	_saved()

func _test_forms() -> void:
	var progress := stage.progress
	var original := progress.wardrobe.snapshot()
	var slot := Wardrobe.OUTFIT
	var ids := [WardrobePanel.Form.TEACHER, WardrobePanel.Form.KING]
	var allowed := stage.class_id in [CampusGame.Classes.YUJI, CampusGame.Classes.MEGUMI]
	var rig := hud.bag.character.rig
	# Mock only the missing catalog entries, leaving the rules and the save untouched.
	panel.catalog = Wardrobe.CATALOG.duplicate(true)
	var offers: Dictionary = panel.catalog[slot]
	for id: String in ids:
		var offer := Wardrobe.entry("outfit_training").duplicate()
		offer.name = "Mẫu thử"
		offer.tier = 5
		offers[id] = offer
	panel.show(progress)
	for id: String in ids: check((id in panel.ids) == allowed, "Lẫn bộ biến hình sai lớp")
	check("outfit_training" in panel.ids, "Mất mẫu không giới hạn lớp")
	for id: String in offers.keys():
		if id not in ids: offers.erase(id)
	var other := CampusGame.Classes.NOBARA if allowed else CampusGame.Classes.YUJI
	panel.show(WardrobePanel.Progress.new(other))
	panel.pending = true
	check(not panel.trying(progress), "Đổi lớp vẫn thử bộ cũ")
	panel.click(stage, p, panel.action(p).get_center())
	check(not panel.pending, "Đổi lớp còn giữ xác nhận mua")
	_refresh()
	if allowed:
		check(panel.ids == ids and panel.pages() == 1, "Không thấy đủ hai bộ biến hình")
		for i in ids.size():
			tap(panel.card(p, i).get_center())
			_refresh()
			check(panel.trying(progress) and panel.preview(progress, slot) == ids[i], "Không thử được ngoại trang")
			check(_outfit(rig) == Wardrobe.art_path(ids[i]), "Khung xem sai bộ biến hình")
		tap(panel.card(p, 2).get_center())
		check(panel.selected == ids[1], "Ô trống thay đổi lựa chọn")
	else:
		check(panel.ids.is_empty() and panel.pages() == 0 and not panel.has_tiers, "Còn hàng dành cho lớp khác")
		await check_labels(["Chưa có mẫu để xem."])
		var old_item: Wardrobe.Collection.Item = progress.collection.equipped[slot]
		var old_id: String = progress.wardrobe.worn[slot]
		for id: String in ids:
			progress.collection.equipped[slot] = Wardrobe.Collection.Item.new("Mẫu thử", id)
			progress.wardrobe.worn[slot] = id
			panel.show(progress)
			tap(panel.card(p, 0).get_center())
			tap(panel.action(p).get_center())
			_refresh()
			check(panel.selected.is_empty() and not panel.pending, "Ô trống cho phép mua")
			check(panel.preview(progress, slot).is_empty() and _outfit(rig).is_empty(), "Còn hình sai lớp")
			check(panel.equipped_outfit(progress).is_empty(), "Còn chỉ số sai lớp")
		tap(hud.bag.character.collection_cell(hud.bag.origin(), 0).get_center())
		await check_labels([Wardrobe.Collection.ENTRIES[slot].current, "Xem sưu tập"])
		check(not "\n".join(hud.labels).contains("Mẫu thử"), "Túi còn tên ngoại trang sai lớp")
		progress.wardrobe.worn[slot] = old_id
		progress.collection.equipped[slot] = old_item
		tap(hud.bag._action_rect(hud.bag.ItemAction.COLLECTION).get_center())
	panel.catalog = Wardrobe.CATALOG
	panel.show(progress)
	_refresh()
	check(progress.wardrobe.snapshot() == original, "Xem thử làm thay đổi ngoại trang thật")
	_saved()

func _test_titles() -> void:
	tap(panel.category(p, 2).get_center())
	check(panel.slot == Wardrobe.TITLE and panel.pages() == 3 and panel.ids.size() == 13, "Thiếu danh hiệu")
	for i in panel.ids.size():
		if i > 0 and i % panel.PER_PAGE == 0: tap(panel.arrow(p, true).get_center())
		tap(panel.card(p, i % panel.PER_PAGE).get_center())
		var which := panel.ids[i]
		check(panel.selected == which, "Nhấn nhầm danh hiệu")
		var info := Wardrobe.entry(which)
		await check_labels([info.name, info.goal])
		if not stage.progress.wardrobe.has(stage.progress, which):
			tap(panel.action(p).get_center())
			check(not stage.progress.wardrobe.worn.has(Wardrobe.TITLE), "Gắn được danh hiệu đang khóa")
	tap(panel.action(p).get_center())
	check(stage.progress.collection.icon_for(Wardrobe.TITLE) == "title_peak", "Thiếu danh hiệu cấp 80")
	_saved()
	tap(panel.arrow(p, false).get_center())
	check(panel.page == 1, "Nút lùi không đổi trang")
	hud.bag.scroll(panel.card(p, 0).get_center(), -1)
	check(panel.page == 0, "Cuộn chuột không đổi trang")
	await check_labels(["Đổi"])
	tap(panel.action(p).get_center())
	check(stage.progress.collection.icon_for(Wardrobe.TITLE) == "title_student", "Không đổi được danh hiệu")

func _test_mounts() -> void:
	tap(panel.category(p, 1).get_center())
	check(panel.slot == Wardrobe.MOUNT and panel.ids.size() == Wardrobe.MOUNTS.size(), "Chưa mở đủ thú cưỡi có hình")
	for i in panel.ids.size():
		var which := panel.ids[i]
		tap(panel.card(p, i).get_center())
		var data := Wardrobe.entry(which)
		await check_labels([data.name, "+%d%% tốc độ" % roundi(data.speed * 100)])
		for press in 3: tap(panel.action(p).get_center())
		var wardrobe := stage.progress.wardrobe
		check(wardrobe.mount_speed(stage.progress.collection) == data.speed, "Sai tốc độ " + which)
		tap(panel.alternate(p).get_center())
		check(wardrobe.mount_speed(stage.progress.collection) == 0.0, "Ẩn thú vẫn chạy nhanh")
		check(panel.preview(stage.progress, Wardrobe.MOUNT).is_empty(), "Ẩn thú vẫn hiện hình")
		tap(panel.alternate(p).get_center())
		_saved()
	print("  Mount art available: ", panel.ids.size(), " / ", Wardrobe.MOUNTS.size())

func _bag() -> void:
	var bag := hud.bag
	var char_panel := bag.character
	for i in Wardrobe.SLOTS.size():
		tap(char_panel.collection_cell(bag.origin(), i).get_center())
		check(bag.view == bag.View.ITEMS and bag.pinned and not bag.action().has_area() and not bag.sell_button().has_area(), "Đổi thao tác nút cũ")
		await check_labels(["Xem sưu tập"])
		tap(bag._action_rect(bag.ItemAction.COLLECTION).get_center())
		check(bag.view == bag.View.CHARACTER and panel.active and panel.slot == Wardrobe.SLOTS[i], "Túi mở sai thẻ Sưu tập")
	tap(char_panel.potential.tab(p, true).get_center())
	check(char_panel.potential.editing and not panel.active, "Không quay lại Tiềm năng")
	tap(char_panel.potential.tab(p, false).get_center())
	check(not char_panel.potential.editing and not panel.active, "Không quay lại Chỉ số")
	tap(bag.close_button().get_center())
	check(not char_panel.rig.visible and not bag.open, "Đóng bảng vẫn còn hình")
