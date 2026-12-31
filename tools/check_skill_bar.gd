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
		if not stage.megumi: await _check_shared_domain()
		_check_migration()
		if stage.megumi: await _check_hunt_registration()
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
	var found := false
	for entry in hud.handbook.catalog.guides:
		if entry.title != "Lãnh địa": continue
		found = true
		hud.handbook._select(entry)
		check(hud.handbook._lines.size() <= 11, "Mô tả Lãnh địa bị cắt")
		await check_labels([hud.domain_caption()])
	check(found, "Thiếu hướng dẫn Lãnh địa")
	await _check_drops()
	tap(hud.handbook.close_button().get_center())
	check(not hud.handbook.open, "Chưa đóng Cẩm nang")
	tap(shortcuts.menu(hud, shortcuts.Menu.ACTIVITIES).get_center())
	check(hud.activities.open, "Chưa mở Hoạt động")
	if not hud.activities.open: return
	await check_labels([hud.atlas.route_requirement(stage.INSTRUCTOR_AREA), "Khu vực chưa mở"])
	_check_activity_bounds()
	tap(hud.activities.origin() + hud.activities.ACTION.get_center())
	check(hud.activities.open and stage.route_target < 0 and not stage.dungeons.active, "Chưa mở Kawasaki vẫn đi thi")
	for i in stage.EVENTS.size():
		tap(hud.activities.origin() + hud.activities.row(i).get_center())
		check(hud.activities.selected == i, "Chưa chọn được " + stage.EVENTS[i])
	await check_labels(["Thi diệt quái", "Chiến bang hội", "Chiến cá nhân"])
	tap(hud.activities.close_button().get_center())
	check(not hud.activities.open, "Chưa đóng Hoạt động")

func _check_activity_bounds() -> void:
	var panel := hud.activities
	check(Rect2(Vector2.ZERO, hud.size_ui()).encloses(Rect2(panel.origin(), panel.SIZE)), "Bảng Hoạt động ra ngoài màn hình")
	for anchor in hud.captions:
		var at := Vector2(anchor) - panel.origin()
		if at.y < panel.DETAIL.position.y: continue
		var value := hud.captions[anchor]
		var detail := panel.DETAIL.has_point(at)
		var width := panel.DETAIL.size.x if detail else panel.row(0).size.x
		var pixels := 23 if detail else 19
		if value in stage.EVENTS: pixels = 30 if detail else 25
		check(hud.font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x <= width - 24, "Chữ tràn bảng Hoạt động · " + value)

func _check_hunt_registration() -> void:
	var board := stage.dungeons.activities
	var panel := hud.activities
	var action := panel.origin() + panel.ACTION.get_center()
	var left := board.runs_left(stage)
	stage.progress.story.chapter = stage.progress.story.chapters.size() - 1
	stage.progress.story.step = stage.Story.Step.COMPLETE
	stage.progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	stage.jump_to(stage.INSTRUCTOR_AREA)
	var teacher := stage.INSTRUCTORS[board.HUNT]
	var feet := stage.npcs[teacher].feet
	for i in [1, 2]:
		var other := stage.npcs[stage.INSTRUCTORS[i]].feet
		stage.hero.position = stage.constrain(other + Vector2(-120, 60))
		stage.layout()
		click(root.canvas_transform * (other - Vector2(0, 85)))
		tap(hud.choice().get_center())
		await check_labels([board.NO_NETWORK])
		_check_activity_bounds()
		tap(action)
		check(panel.open and not stage.dungeons.active, "Hoạt động cần mạng đã cho vào thi")
		tap(panel.origin() + panel.row(board.HUNT).get_center())
		tap(action)
		check(not panel.open and not stage.dungeons.active, "Đăng ký nhầm giáo viên")
		if i == 1:
			# The first two teachers are both in range here.
			check(stage.dialogue and stage.speaker == teacher, "Bỏ qua giáo viên khi đứng giữa hai NPC")
		else:
			check(stage.approaching and stage.npc_target == teacher, "Không tự đi đến giáo viên ở xa")
		key(KEY_ESCAPE)
	stage.hero.position = stage.constrain(feet + Vector2(-120, 60))
	stage.layout()
	tap(hud.shortcuts.menu(hud, hud.shortcuts.Menu.ACTIVITIES).get_center())
	tap(action)
	check(stage.dialogue and stage.speaker == teacher and not stage.dungeons.active, "Bỏ qua giáo viên khi bấm Hoạt động")
	key(KEY_ESCAPE)
	click(root.canvas_transform * (feet - Vector2(0, 85)))
	tap(hud.choice().get_center())
	stage.progress.forest_complete = false
	await check_labels(["Cần hoàn thành Rừng trúc", "Chưa thể tham gia"])
	tap(action)
	check(panel.open and not stage.dungeons.active and board.runs_left(stage) == left, "Chưa xong Rừng trúc vẫn vào thi")
	stage.progress.forest_complete = true
	await check_labels([board.list[board.HUNT].schedule(), "Mốc thưởng", "Vào thi"])
	_check_activity_bounds()
	stage.save.load_error = ERR_CANT_CREATE
	tap(action)
	stage.save.load_error = OK
	await check_labels(["Chưa lưu được"])
	check(panel.open and board.runs_left(stage) == left and not stage.dungeons.active, "Lưu lỗi vẫn trừ lượt thi")
	tap(action)
	check(stage.dungeons.hunt and not panel.open and board.runs_left(stage) == left - 1, "Không vào được lượt thi từ giáo viên")
	stage.dungeons.leave(stage)
	check(board.runs_left(stage) == left and stage.in_npc_range(teacher), "Rời khi chưa hạ quái bị mất lượt hoặc sai nơi về")
	if not failed: print("OK: hunt registration via teacher, locked zone, wrong NPC, online events, save retry and return")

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
		var state := stage.skills.state(slot)
		check(hud.has_skill(slot) and hud.skill_caption(slot) == state.title and not state.title.is_empty(), "Thiếu tên chiêu ở ô %d" % slot)
		if slot < 5 or slot >= stage.combat.profile.skill_slots.size(): continue
		check(not state.is_learned and state.lock_reason.begins_with("Cần cấp "), "Thiếu điều kiện mở " + state.title)
		var energy := stage.energy
		tap(hud.skill_center(slot))
		key(KEY_0 + slot)
		check(hud.shop.message == state.lock_reason, "Chưa báo lý do khóa " + state.title)
		check(not stage.acting and stage.energy == energy and not stage.destination.is_finite(), "Ô chưa mở gây hành động")
	if farm: await _check_megumi()
	await _check_advanced()
	await _check_aura(1, 60.0)
	await _check_aura(10, 50.0)
	# Rebind one target-free skill to every position.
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
			check(stage.skills.state(buff).cooldown_left > 0, "Ô %d chưa khóa khi bắt đầu thi triển" % slot)
			_wait_for_aura()
			check(stage.skills.state(buff).active_left == 60.0, "Ô %d thiếu hào quang khi %s" % [slot, "chạm" if touch else "bấm phím"])
			if touch and slot == Bindings.SKILL_SLOTS:
				await _check_effect(slot, "60 s")

func _wait_for_aura() -> void:
	for frame in 10:
		if stage.skills.state(4).active_left > 0.0: return
		stage.advance(0.1)

func _check_aura(rank: int, cooldown: float) -> void:
	_reset_cast()
	stage.progress.lessons.levels[stage.skills.state(4).id] = rank
	var damage := stage.megumi.expected(stage.megumi.posts[0], 100, 1) if stage.megumi else 0
	key(KEY_4)
	_wait_for_aura()
	var active := stage.skills.state(4)
	check(active.active_left == 60.0 and active.active_total == 60.0, "Hào quang phải duy trì 60 giây")
	check(active.cooldown_left == cooldown and active.cooldown_total == cooldown, "Sai thời gian hồi chiêu 4 cấp %d" % rank)
	if stage.megumi:
		check(stage.megumi.expected(stage.megumi.posts[0], 100, 1) > damage, "Hào quang chưa tăng sát thương thức thần")
	stage.move_player(59.0)
	stage.transfer(stage.FOREST)
	stage.layout()
	var last := stage.skills.state(4)
	check(stage.map_index == stage.FOREST and last.active_left == 1.0, "Đổi khu làm lệch thời gian duy trì")
	check(last.cooldown_left == cooldown, "Đã trừ thời gian hồi chiêu 4 khi hào quang còn sáng")
	var flames := stage.megumi.flames if stage.megumi else stage.hero.flames
	check(flames.visible, "Đổi khu làm mất hào quang")
	await _check_effect(4, "1 s")
	_check_aura_blocked()
	# A frame straddling expiry spends only its remainder on cooldown.
	stage.move_player(1.25)
	stage.layout()
	check(not flames.visible and stage.skills.state(4).active_left == 0.0, "Hào quang chưa tắt khi bắt đầu hồi")
	stage.transfer(0)
	var resting := stage.skills.state(4)
	check(stage.map_index == 0 and resting.cooldown_left == cooldown - 0.25, "Sai thời gian hồi chiêu 4 sau khi về trường")
	if stage.megumi:
		check(stage.megumi.expected(stage.megumi.posts[0], 100, 1) == damage, "Thức thần vẫn tăng sát thương khi hồi chiêu")
	await _check_timer(4, str(int(cooldown)))
	check(not hud.captions.values().has("1 s"), "Hào quang hết hạn vẫn hiện trên HUD")
	stage.move_player(cooldown - 1.25)
	check(stage.skills.state(4).cooldown_left == 1.0, "Sai giây cuối hồi chiêu 4")
	_check_aura_blocked()
	stage.move_player(1.0)
	var ready := stage.skills.state(4)
	check(ready.cooldown_left == 0.0 and ready.blocked_reason.is_empty(), "Chiêu 4 còn khóa khi hết hồi")
	var before := stage.energy
	key(KEY_4)
	check(stage.acting and stage.energy == before - ready.energy_cost, "Không dùng lại được chiêu 4 khi hết hồi")
	_reset_cast()

func _check_aura_blocked() -> void:
	var before := stage.energy
	check(not stage.skills.state(4).blocked_reason.is_empty(), "Ô 4 báo sẵn sàng quá sớm")
	tap(hud.skill_center(4))
	stage.cast(4, true)
	check(not stage.acting and stage.energy == before, "Chạm hoặc Auto dùng lại chiêu 4 quá sớm")

func _check_advanced() -> void:
	var panel := hud.binding_panel
	var keys := stage.bindings
	var target: Node2D = stage.targets[0]
	stage.hero.position = target.position - Vector2(stage.hero.STRIKE_GAP, 0)
	stage.auto_combat.select_target(0, stage.targets, true)
	for slot in range(5, stage.combat.profile.skill_slots.size()):
		var original := stage.skills.state(slot)
		var lesson: Dictionary = stage.progress.lessons.book[original.id]
		set_level(lesson.min_character_level)
		stage.combat.tick(0.0, stage.progress)
		_reset_cast()
		key(KEY_K)
		tap(hud.lessons.row(slot).get_center())
		await check_labels([original.title, "Học được", "%d CE" % original.energy_cost])
		tap(hud.lessons.learn_button().get_center())
		var state := stage.skills.state(slot)
		check(state.is_learned and hud.learned_skill(slot), "Không học được " + original.title)
		tap(hud.lessons.assign_button().get_center())
		if not panel.open:
			check(false, "Không gán được " + state.title)
			return
		tap(panel.card(0).get_center())
		tap(panel.key_button(0).get_center())
		key(KEY_Z)
		tap(panel.close_button())
		tap(hud.shop.close_button().get_center())
		check(hud.bound_skill(1) == slot and keys.skill_label(slot) == "Z", "Đổi ô hoặc phím thất bại " + state.title)
		stage.energy = 0
		key(KEY_Z)
		check(hud.shop.message == "Chưa đủ chú lực" and not stage.acting, "Bỏ qua điều kiện CE " + state.title)
		for touch in [true, false]:
			_reset_cast()
			var before := stage.energy
			if touch: tap(hud.skill_center(1))
			else: key(KEY_Z)
			var used := stage.skills.state(slot)
			check(is_equal_approx(stage.energy, before - state.energy_cost), "Sai lượng CE " + state.title)
			check(used.cooldown_left > 0.0 and used.cooldown_total > 0.0, "Thiếu hồi chiêu " + state.title)
			check(stage.skills.state(1).cooldown_left == 0.0, "Hồi nhầm chiêu cũ ô 1")
			if touch:
				await _check_timer(1, str(ceili(used.cooldown_left)))
				key(KEY_Z)
				check(hud.shop.message == used.blocked_reason, "Sai thông báo hồi chiêu " + state.title)
		check(keys.assign_skill(slot, slot) == OK and keys.assign_key(0, KEY_1) == OK, "Không trả được phím mặc định")
		hud.skill_art.queue_redraw()
	_reset_cast()

func _check_timer(slot: int, label: String) -> void:
	await check_labels([label])
	var baseline := Vector2i((hud.skill_center(slot) + Vector2(0, 6)).round())
	check(hud.captions.get(baseline) == label, "Sai đồng hồ ở ô %d, cần thấy %s" % [slot, label])

func _check_effect(slot: int, label: String) -> void:
	await check_labels([label])
	var index := int(stage.progress.tools.remaining() > 0)
	for previous in range(1, slot):
		if stage.skills.state(hud.bound_skill(previous)).active_left > 0.0: index += 1
	var baseline := Vector2i((hud.skill_center(slot) + Vector2(0, 6)).round())
	check(not hud.captions.has(baseline), "Ô %d hiện hồi khi còn hiệu lực" % slot)
	_check_buff_rect(index, label)

func _check_buff_rect(index: int, label: String) -> void:
	var box := hud.buff_rect(index)
	check(box.position.y > hud.NAME_BAR.end.y and box.end.y < hud.quest_panel.ICON.position.y, "Hiệu lực chạm tên hoặc nhiệm vụ")
	check(not hud.shortcuts.covers(hud, box) and box.end.x <= hud.NAME_BAR.end.x + 4, "Hiệu lực vượt quá HUD nhân vật")
	if index > 0: check(not box.intersects(hud.buff_rect(index - 1)), "Hiệu lực đè nhau")
	var baseline := Vector2i((box.get_center() + Vector2(0, 25)).round())
	check(hud.captions.get(baseline) == label, "Sai hiệu lực dưới tên, cần thấy " + label)

func _reset_cast() -> void:
	stage.energy = stage.progress.max_energy
	stage.hero.action = -1
	stage.hero.buff = 0.0
	stage.hero.cooldowns.fill(0.0)
	if stage.arts: stage.arts.action = -1
	if stage.megumi:
		stage.megumi.action = -1
		stage.megumi.buff = 0.0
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
	await _check_timer(Bindings.DOMAIN_SKILL, "Kết ấn")
	for frame in 90: stage.advance(1.0 / 60.0)
	check(farm.domain_left > 0, "Chưa mở Lãnh địa")
	await _check_effect(Bindings.DOMAIN_SKILL, "%d s" % ceili(farm.domain_left))
	await _check_stacked_effects()
	farm.end_domain()
	await _check_timer(Bindings.DOMAIN_SKILL, "%d s" % ceili(farm.domain_cooldown))
	stage.transfer(0)

func _check_stacked_effects() -> void:
	var farm := stage.megumi
	var tools := stage.progress.tools
	var imprint := "cloud_imprint"
	var previous_level := stage.progress.level
	var previous_levels := stage.progress.lessons.levels.duplicate()
	var previous_item := stage.bindings.item(0)
	check(stage.bindings.assign_item(0, imprint) == OK, "Không gán được ấn")
	check(tools.restore(imprint, int(Time.get_unix_time_from_system()) + tools.DURATION + 2), "Không bật được ấn")
	stage.progress.lessons.levels[stage.skills.state(4).id] = 1
	stage.progress.lessons.levels[stage.skills.state(5).id] = 1
	set_level(80)
	stage.combat.tick(0.0, stage.progress)
	farm.buff = 48.5
	farm.ritual_left = 7.5
	stage.combat.begin_skill(5, farm.player, 320.0)
	stage.combat.last(5, 2.1)
	await _check_effect(8, "%d s" % ceili(farm.domain_left))
	_check_buff_rect(0, tools.countdown())
	_check_buff_rect(1, "49 s")
	_check_buff_rect(2, "3 s")
	_check_buff_rect(3, "8 s")
	var quick := hud.shortcuts.potion(hud, 0).get_center() + Vector2(0, 6)
	check(not hud.captions.has(Vector2i(quick.round())), "Thời gian ấn bị lặp ở ô dùng nhanh")
	tools.expires = 1
	stage.combat.end_skill(5)
	farm.buff = 0.0
	farm.ritual_left = 0.0
	await _check_effect(8, "%d s" % ceili(farm.domain_left))
	check(not hud.captions.has(Vector2i(hud.buff_rect(1).get_center() + Vector2(0, 25))), "Hiệu lực cũ chưa ẩn")
	check(stage.bindings.assign_item(0, previous_item) == OK, "Không trả được ô vật phẩm")
	stage.progress.lessons.levels = previous_levels
	set_level(previous_level)
	stage.combat.tick(0.0, stage.progress)

func _check_shared_domain() -> void:
	_reset_cast()
	stage.jump_to(stage.progress.sukuna.AREA)
	stage.stop_auto(true)
	stage.progress.domain.unlocked = true
	var shared := stage.skills.class_domain
	stage.move_player(0.0)
	var slot := Bindings.DOMAIN_SKILL
	var state := stage.skills.skill_state(slot)
	var key_slot := 3
	check(stage.bindings.assign_skill(key_slot, slot) == OK, "Không đổi được ô Lãnh địa")
	check(key_slot > 0 and state.is_learned, "Mất chiêu lớn sau khi học Lãnh địa")
	await check_labels([])
	check(hud._shared_id == "domain" and hud.DOMAIN_ICONS[stage.class_id].get_size() == Vector2(256, 256), "Sai biểu tượng khi có Lãnh địa")
	var origin := "tên do game đặt" if stage.class_id == CampusGame.Classes.YUJI else "thiết kế riêng của game"
	var title := stage.progress.domain.title(stage.progress)
	hud.draw.connect(hud._draw_skill_tip.bind(stage.skills.state(slot)), CONNECT_ONE_SHOT)
	await check_labels([title, origin])
	check(hud.skill_caption(slot) == state.title and hud.learned_skill(slot), "Sai chiêu gốc trong bảng Kỹ năng")
	key(KEY_K)
	tap(hud.lessons.row(slot).get_center())
	await check_labels([state.title])
	tap(hud.shop.close_button().get_center())
	stage.energy = shared.COST - 1
	tap(hud.skill_center(key_slot))
	check(hud.shop.message == "Chưa đủ chú lực" and not shared.is_sealing, "Thiếu CE vẫn đổi sang chiêu lớn")
	stage.energy = stage.progress.max_energy
	tap(hud.skill_center(key_slot))
	check(shared.is_sealing, "Không kết ấn từ vị trí đã gán")
	await _check_timer(key_slot, "Kết ấn")
	stage.move_player(shared.SEAL)
	await check_labels(["%d s" % shared.DURATION])
	check(hud._shared_id == state.id, "Không trả biểu tượng chiêu lớn sau khi mở")
	_check_buff_rect(0, "%d s" % shared.DURATION)
	hud.draw.connect(hud._draw_skill_buff.bind(0, slot, title, shared.left, hud.buff_rect().get_center(), true), CONNECT_ONE_SHOT)
	await check_labels([title, origin, "Đang duy trì"])
	stage.hero.cooldowns[slot] = 7.0
	await _check_timer(key_slot, "7")
	_check_buff_rect(0, "%d s" % shared.DURATION)
	stage.skills.end_domain()
	await _check_timer(key_slot, "7")
	_check_buff_rect(0, "%d s" % ceili(shared.cooldown))
	shared.advance(shared.COOLDOWN)
	await check_labels([])
	check(hud._shared_id == "domain", "Chưa hiện lại biểu tượng khi hết hồi Lãnh địa")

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
