extends "res://tools/ui_check.gd"

const Bindings := preload("res://world/settings/campus_bindings.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")

func check_size(size: Vector2i) -> void:
	for profession: StringName in CampusGame.Classes.PROFILES:
		create_stage(size, profession)
		await process_frame
		_check_layout()
		await _check_menus()
		if failed:
			stage.free()
			return
		await _check_slots()
		_check_migration()
		stage.free()
		if failed: return
		print("OK: %s, eight slots, keys, touch, saved layout and handbook at %dp" % [profession, size.y])

func _check_layout() -> void:
	var screen := Rect2(Vector2.ZERO, hud.size_ui())
	check(Bindings.SKILL_SLOTS == 8, "Cần tám ô ngoài đánh thường")
	for slot in Bindings.SKILL_SLOTS + 1:
		var center := hud.skill_center(slot)
		var radius := hud.skill_radius(slot) + 7
		var bounds := Rect2(center, Vector2.ZERO).grow(radius).merge(hud.key_rect(slot))
		check(screen.encloses(bounds), "Ô %d ra ngoài màn hình" % slot)
		check(not hud.minimap_frame().intersects(bounds) and not hud.exp_bar().intersects(bounds), "Ô %d che HUD" % slot)
		check(not hud.over_auto(center) and not hud.over_target(center), "Ô %d đè Auto hoặc nút đổi mục tiêu" % slot)
		for other in slot:
			var gap := center.distance_to(hud.skill_center(other))
			check(gap > radius + hud.skill_radius(other) + 7, "Ô %d trùng ô %d" % [slot, other])
			check(not hud.over_skill(other, hud.key_rect(slot).get_center()), "Nhãn phím chạm hai ô")
		for index in Bindings.ITEM_SLOTS:
			check(not bounds.intersects(hud.shortcuts.potion(hud, index)), "Ô %d che vật phẩm" % slot)

func _check_menus() -> void:
	var shortcuts := hud.shortcuts
	var state := stage.economy.rng.state
	tap(shortcuts.menu(hud, shortcuts.Menu.HANDBOOK).get_center())
	check(hud.handbook.open, "Chạm Cẩm nang không mở bảng")
	if not hud.handbook.open: return
	check(stage.economy.rng.state == state, "Mở Cẩm nang làm đổi lượt quay đồ")
	_check_equipment()
	await check_labels(["Hướng dẫn", "Vật phẩm", "Boss"])
	await _check_drops()
	tap(hud.handbook.close_button().get_center())
	check(not hud.handbook.open, "Chưa đóng Cẩm nang")
	tap(shortcuts.menu(hud, shortcuts.Menu.ACTIVITIES).get_center())
	check(hud.activities.open, "Chưa mở Hoạt động")
	if not hud.activities.open: return
	for i in stage.EVENTS.size():
		tap(hud.activities.origin() + hud.activities.row(i).get_center())
		check(hud.activities.selected == i, "Chưa chọn được " + stage.EVENTS[i])
	await check_labels(["Thi diệt quái", "Chiến bang hội", "Chiến cá nhân"])
	tap(hud.activities.close_button().get_center())
	check(not hud.activities.open, "Chưa đóng Hoạt động")

func _check_drops() -> void:
	var book := hud.handbook
	var at := book.origin()
	tap(at + book.tab_rect(book.Tab.BOSSES).get_center())
	var solo: int = book.GROUPS[book.Tab.BOSSES].find(book.Catalog.SOLO)
	tap(at + book.group_rect(solo).get_center())
	check(book.results.size() == stage.dungeons.BANDS.size(), "Thiếu boss phó bản trong Cẩm nang")
	var boss := book.selected
	if not boss or boss.links.size() <= book.LINKS:
		check(false, "Thiếu trang đồ rơi thứ hai")
		return
	tap(at + book.LINK_NEXT.get_center())
	tap(at + book.link_rect(0).get_center())
	check(book.tab == book.Tab.ITEMS and book.selected == book.catalog.items[boss.links[book.LINKS]], "Sai vật phẩm khi xem đồ rơi")
	await check_labels(["Quay lại boss"])
	tap(at + book.BACK.get_center())
	check(book.selected == boss and book.group == solo and book.link_page == 1, "Quay lại boss làm mất trang đồ rơi")

func _check_equipment() -> void:
	var catalog := hud.handbook.catalog
	var expected: Array[String] = []
	var boss_loot: Array[String] = []
	var roller := RandomNumberGenerator.new()
	roller.seed = 417
	for tier in Gear.RARITIES.size():
		for slot: String in Gear.SLOTS:
			var pieces := Gear.possible_pieces(slot, tier, stage.class_id)
			for id in pieces:
				var row := Gear.item(id)
				check(row.tier == tier and row.slot == slot and Gear.supports(id, stage.class_id), "Trang bị sai lớp, ô hoặc độ hiếm " + id)
				expected.append(id)
				if stage.Economy.GEAR_RATES.boss.get(tier, 0) > 0: boss_loot.append(id)
			var drop := Gear.piece_for(slot, tier, stage.class_id, roller)
			check(drop in pieces and catalog.items.has(drop), "Thiếu trang bị có thể rơi " + drop)
	var listed: Array[String] = []
	for id in catalog.items:
		if catalog.items[id].category == catalog.GEAR: listed.append(id)
	check(listed == expected, "Sai danh sách trang bị theo độ hiếm trong Cẩm nang")
	var has_loot := false
	for boss in catalog.bosses:
		if boss.links.is_empty(): continue
		has_loot = true
		var items := boss.links.filter(Gear.is_gear)
		check(items == boss_loot, "Sai đồ rơi từ " + boss.title)
	check(has_loot, "Không tìm thấy boss có đồ rơi")

func _check_slots() -> void:
	var farm := stage.megumi
	if farm:
		tap(hud.skill_center(Bindings.RITUAL_SKILL))
		check(farm.ritual_left == 0 and not hud.learned_skill(Bindings.RITUAL_SKILL), "Ma Hư La mở trước Rừng trúc")
		stage.progress.domain.shards = 16
		tap(hud.skill_center(Bindings.DOMAIN_SKILL))
		check(hud.lessons.open and hud.lessons.selected == Bindings.DOMAIN_SKILL, "Không hiện điều kiện Lãnh địa khi chạm ô khóa")
		await check_labels(["cấp 40", "nhận thưởng S09", "16/40"])
		tap(hud.shop.close_button().get_center())
	stage.training = stage.progress.Tutorial.Progress.COMPLETE
	stage.progress.forest_complete = true
	var keys := stage.bindings
	for slot in range(1, Bindings.SKILL_SLOTS + 1):
		check(hud.bound_skill(slot) == slot and keys.label(slot - 1) == str(slot), "Sai phím mặc định")
		if hud.has_skill(slot): continue
		var energy := stage.energy
		tap(hud.skill_center(slot))
		key(KEY_0 + slot)
		check(not stage.acting and stage.energy == energy and not stage.destination.is_finite(), "Ô chưa mở gây hành động")
	if farm: await _check_megumi()
	# Rebind one known, target-free skill to every position, including still-locked placeholders.
	var buff := stage.Strike.BUFF_SLOT
	stage.progress.lessons.levels[String(stage.combat.profile.skill_slots[buff])] = 1
	for slot in range(1, Bindings.SKILL_SLOTS + 1):
		tap(hud.shortcuts.menu(hud, hud.shortcuts.Menu.SKILLS).get_center())
		tap(hud.lessons.row(buff).get_center())
		tap(hud.lessons.assign_button().get_center())
		var panel := hud.binding_panel
		check(panel.open, "Chưa mở bảng gán")
		if not panel.open: return
		var card := panel.card(slot - 1)
		check(panel.frame().encloses(card) and panel.frame().encloses(panel.key_button(slot - 1)), "Ô gán vượt khung")
		check(not panel.frame().intersects(Rect2(hud.skill_center(slot), Vector2.ZERO).grow(44)), "Bảng gán che ô %d" % slot)
		tap(card.get_center())
		check(keys.skill(slot) == buff, "Không gán được ô %d" % slot)
		tap(panel.close_button())
		tap(hud.shop.close_button().get_center())
		for touch in [true, false]:
			_reset_cast()
			if touch: tap(hud.skill_center(slot))
			else: key(KEY_0 + slot)
			var remaining := stage.megumi.cooldowns[buff] if stage.megumi else stage.hero.cooldown(buff)
			check(remaining > 0, "Ô %d chưa hồi chiêu khi %s" % [slot, "chạm" if touch else "bấm phím"])
			if touch and slot == Bindings.SKILL_SLOTS:
				await check_labels([str(ceili(remaining))])

func _reset_cast() -> void:
	stage.energy = stage.progress.max_energy
	stage.hero.action = -1
	stage.hero.cooldowns.fill(0.0)
	if stage.arts: stage.arts.action = -1
	if stage.megumi:
		stage.megumi.action = -1
		stage.megumi.cooldowns.fill(0.0)

func _check_megumi() -> void:
	stage.hero.position = stage.targets[0].position - Vector2(150, 0)
	stage.megumi.enter()
	tap(hud.skill_center(Bindings.RITUAL_SKILL))
	check(stage.megumi.ritual_left > 0 and stage.megumi.domain_left == 0, "Ô 7 không gọi đúng Ma Hư La")
	stage.progress.domain.unlocked = true
	stage.progress.domain.shards = 0
	stage.transfer(stage.FOREST)
	_reset_cast()
	var farm := stage.megumi
	key(KEY_F2)
	check(farm.action != farm.DOMAIN, "Lãnh địa vẫn kích hoạt bằng F2")
	tap(hud.skill_center(Bindings.DOMAIN_SKILL))
	check(farm.action == farm.DOMAIN, "Ô 8 chưa bắt đầu kết ấn")
	await check_labels(["Kết ấn"])
	for frame in 90: stage.advance(1.0 / 60.0)
	check(farm.domain_left > 0, "Chưa mở Lãnh địa")
	await check_labels(["%d s" % ceili(farm.domain_left)])
	farm.end_domain()
	await check_labels(["%d s" % ceili(farm.domain_cooldown)])
	stage.transfer(0)

func _check_migration() -> void:
	var old := {"skills": [4, 3, 1, 2], "items": [stage.Economy.CE, stage.Economy.HP], "keys": [KEY_X, KEY_7, KEY_Z, KEY_3, KEY_C, KEY_H]}
	check(stage.settings.write_section("bindings", old) == OK, "Không tạo được save bốn ô")
	var saved := Bindings.new()
	saved.setup(stage.settings)
	check(range(1, 9).map(saved.skill) == [4, 3, 1, 2, 5, 6, 7, 8], "Sai thứ tự ô sau chuyển save")
	check(saved.label(0) == "X" and saved.label(1) == "7" and saved.label(8) == "G", "Mất phím cũ hoặc trùng phím mới")
	check(saved.assign_skill(1, 8) == OK, "Không lưu được vị trí mới")
	var loaded := Bindings.new()
	loaded.setup(stage.settings)
	check(loaded.skill(1) == 8 and loaded.skill(8) == 4 and loaded.item(0) == stage.Economy.CE, "Tải lại sai ô hoặc vật phẩm")
