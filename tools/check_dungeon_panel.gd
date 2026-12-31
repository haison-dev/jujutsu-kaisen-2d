extends "res://tools/ui_check.gd"

const PointShop := preload("res://world/dungeons/point_shop.gd")
const DungeonPanel := preload("res://world/ui/dungeon_panel.gd")
var panel: DungeonPanel

func press(button: Rect2) -> void:
	var origin := (hud.size_ui() - panel.SIZE) * 0.5
	click((origin + button.get_center()) * hud.scale)

func open_board() -> void:
	var npc := stage.npcs[stage.Npc.COORDINATOR]
	stage.hero.position = npc.feet + Vector2(-120, 60)
	stage.layout()
	click(root.canvas_transform * (npc.feet - Vector2(0, 85)))
	check(panel.visible and panel.tab == panel.Tab.DUNGEON and panel.selected == 2, "Ijichi chưa chọn dải 40–49")

func check_party() -> void:
	var before := stage.progress.dungeon_log.snapshot()
	press(panel.tab_rect(panel.Tab.PARTY))
	check(panel.tab == panel.Tab.PARTY, "Chưa mở thẻ Tổ đội")
	press(panel.ACTION)
	await check_labels(["Phó bản tổ đội", "Chưa mở"])
	check(panel.visible and not stage.dungeons.active and stage.progress.dungeon_log.snapshot() == before, "Thẻ Tổ đội đã vào trận hoặc trừ lượt")

func check_points() -> void:
	var progress := stage.progress
	var purse := progress.dungeon_log
	var stone := stage.Economy.STONE
	var price := PointShop.PRICES[stone]
	var stock := progress.inventory.duplicate()
	var yen := progress.yen
	press(panel.tab_rect(panel.Tab.POINTS))
	check(panel.tab == panel.Tab.POINTS and panel.quantity == 1, "Sai thẻ hoặc lượng đổi ban đầu")
	var items := PointShop.PRICES.keys()
	for index in items.size():
		press(panel.item_rect(index))
		check(panel.item_index == index, "Không chọn được %s" % items[index])
	press(panel.item_rect(items.find(stone)))
	press(panel.MINUS)
	check(panel.quantity == 1, "Giảm số lượng dưới 1")
	for i in 2: press(panel.PLUS)
	check(panel.quantity == 3, "Tăng số lượng không đúng")
	purse.points = price * 3 - 1
	press(panel.ACTION)
	await check_labels(["Còn thiếu 1 điểm", "Đổi bằng %d điểm" % (price * 3)])
	check(progress.inventory == stock and purse.points == price * 3 - 1, "Đổi được khi thiếu điểm")
	press(panel.MINUS)
	check(panel.quantity == 2 and panel.feedback.is_empty(), "Giảm số lượng còn giữ thông báo cũ")
	stage.save.load_error = ERR_CANT_CREATE
	press(panel.ACTION)
	stage.save.load_error = OK
	await check_labels(["Chưa lưu được"])
	check(progress.inventory == stock and purse.points == price * 3 - 1, "Lưu lỗi đã trừ điểm hoặc thêm đồ")
	press(panel.ACTION)
	var remaining := price - 1
	stock[stone] = stock.get(stone, 0) + 2
	check(panel.feedback == hud.shop.message and panel.feedback.contains("Đã đổi 2"), "Thiếu thông báo đổi thành công")
	await check_labels([panel.feedback, "Điểm phó bản   %d" % remaining])
	check(progress.inventory == stock and purse.points == remaining and progress.yen == yen, "Sai số dư hoặc vật phẩm")
	var saved := HuntSave.new(stage.save_path, stage.class_id)
	check(saved.load_error == OK and saved.progress.inventory == stock and saved.progress.dungeon_log.points == remaining, "Chưa lưu giao dịch")

func check_solo() -> void:
	var runs := stage.dungeons
	var band := runs.band_for_level(stage.level)
	var run := runs.list[band]
	var left := stage.progress.dungeon_runs_left(band)
	press(panel.tab_rect(panel.Tab.DUNGEON))
	press(panel.row(band - 1))
	press(panel.ACTION)
	check(panel.visible and not runs.active, "Vào được dải thấp hơn cấp nhân vật")
	press(panel.row(band))
	await check_labels(["3 ải trong 30 phút", "+%d điểm" % run.points])
	press(panel.ACTION)
	check(runs.active and not panel.visible and runs.band == band, "Vào sai phó bản")
	if not runs.active: return
	check(runs.seconds_left == run.seconds and stage.progress.dungeon_runs_left(band) == left - 1, "Sai thời gian hoặc lượt")
	await check_labels(["Ải 1/3", "30:00"])
	var points := stage.progress.dungeon_log.points
	for wave in run.fight.last_wave:
		check(runs.wave == wave + 1 and stage.encounters.wave_left(wave) > 0 and stage.encounters.bosses_left() == 0, "Sai quái ải %d" % (wave + 1))
		for enemy in stage.targets: enemy.hp = 0
		runs.tick(stage, 1.0)
		check(runs.seconds_left == run.seconds - (wave + 1), "Đồng hồ tính lại khi chuyển ải")
	check(stage.encounters.bosses_left() == 1 and runs.wave == 3, "Thiếu boss ải cuối")
	runs.tick(stage, run.fight.respawn_seconds)
	check(runs.returns == 1 and runs.health_factor > 1.0, "Ải đầu chưa hồi sinh")
	await check_labels(["Ải 3/3", "hồi sinh 1 lần", "HP +%d%%" % roundi(run.health_growth * 100)])
	for enemy in stage.targets:
		if enemy.boss: enemy.hp = 0
	runs.tick(stage, 0.1)
	runs.tick(stage, 1.0)
	check(runs.won and stage.progress.dungeon_log.points == points + run.points, "Sai điểm khi hạ boss trước giờ")
	await check_labels(["Thành công", "Trở về"])
	click(panel.exit_button(hud).get_center() * hud.scale)
	open_board()
	press(panel.ACTION)
	runs.tick(stage, run.seconds)
	check(runs.over and not runs.won and stage.progress.dungeon_log.points == points + run.points, "Hết giờ mà chưa thua hoặc trả trùng điểm")
	await check_labels(["Thất bại"])
	runs.tick(stage, runs.LOST_SECONDS)
	open_board()
	press(panel.ACTION)
	var exit := panel.exit_button(hud).get_center() * hud.scale
	click(exit)
	check(runs.active, "Rời trận trước khi xác nhận")
	click(exit)
	check(not runs.active and stage.map_index == 0, "Chưa về trường sau khi rời phó bản")

func check_domain_and_tournament() -> void:
	open_board()
	var before := stage.progress.dungeon_log.snapshot()
	var domain := stage.progress.domain
	press(panel.tab_rect(panel.Tab.DOMAIN))
	domain.shards = domain.PRICE - 2
	await check_labels([domain.title(stage.progress), "Còn thiếu 2 mảnh"])
	press(panel.ACTION)
	check(not domain.unlocked, "Thiếu mảnh vẫn đổi được")
	domain.shards = domain.PRICE
	await check_labels(["Đổi %d mảnh" % domain.PRICE])
	press(panel.ACTION)
	check(domain.unlocked and domain.shards == 0, "Không đổi được mảnh học Lãnh địa")
	await check_labels(["Đã học", "6 nhịp sát thương", "180 giây"])
	check(" ".join(hud.labels).contains(domain.note(stage.progress)), "Thiếu giải thích riêng của lớp trong thẻ Lãnh địa")
	press(panel.tab_rect(panel.Tab.TOURNAMENT))
	await check_labels(["3 trận trong 8 phút", "Vào giải đấu"])
	press(panel.ACTION)
	check(stage.dungeons.tournament and not domain.tournament_open(), "Giải đấu chưa trừ lượt riêng")
	await check_labels(["Trận 1/3", "08:00", "Rời giải đấu"])
	check(stage.progress.dungeon_log.snapshot() == before, "Lãnh địa hoặc giải đấu làm đổi lượt và điểm phó bản")

func _check_return(title: String, detail: String) -> void:
	var stock := stage.progress.inventory
	stock[stage.Economy.REVIVE] = 2
	var origin := stage.dungeons.origin
	stage.revival.begin(stage)
	var revival := hud.revival_panel
	if stage.dungeons.hunt: detail = stage.dungeons.activities.detail(stage)
	await check_labels([title, detail, "Trở về", "Không tốn bùa hồi sinh"])
	check(not hud.labels.has("Hồi sinh tại chỗ") and not revival.button(hud, true).has_area(), "Vẫn cho dùng bùa trong trận đã thua")
	tap(revival.button(hud, false).get_center())
	check(not stage.revival.waiting and not stage.dungeons.active and stage.map_index == origin, "Chưa về nơi vào trận")
	check(stock[stage.Economy.REVIVE] == 2, "Trở về đã trừ bùa hồi sinh")

func _check_hunt() -> void:
	var run := stage.dungeons
	var board := run.activities
	var progress := stage.progress
	progress.forest_complete = true
	set_level(10)
	stage.jump_to(stage.INSTRUCTOR_AREA)
	stage.hero.position = stage.constrain(stage.npcs[stage.INSTRUCTORS[board.HUNT]].feet + Vector2(-120, 60))
	var remaining := board.runs_left(stage)
	if not board.enter(stage, board.HUNT):
		check(false, "Không vào được lượt thi · " + board.blocked(stage, board.HUNT))
		return
	await check_labels(["Thi", "Rời cuộc thi", board.headline(stage), board.detail(stage)])
	check(hud.atlas.action_label(1) == "Rời cuộc thi" and not hud.labels.has("PB"), "Sai nhãn thi trên bản đồ")
	check(not " ".join(hud.labels).contains("Ải 1/1") and panel.respawn_info(run).is_empty(), "Đang thi lại hiện thông tin ải")
	var exit := panel.exit_button(hud).get_center()
	tap(exit)
	await check_labels(["Xác nhận rời"])
	check(run.active and not " ".join(hud.labels).contains("rời phó bản"), "Sai bước xác nhận rời cuộc thi")
	tap(exit)
	check(not run.active and board.runs_left(stage) == remaining, "Chưa hạ quái mà mất lượt thi")
	if not board.enter(stage, board.HUNT):
		check(false, "Không vào lại được lượt thi")
		return
	for i in 2: stage.targets[i].hp = 0
	run.tick(stage, 0.01)
	await check_labels([board.headline(stage), board.detail(stage), "Chuỗi 2"])
	await _check_return("KẾT THÚC LƯỢT THI", "")

func check_size(size: Vector2i) -> void:
	for profession: StringName in CampusGame.Classes.PROFILES:
		await _check_class(size, profession)
		if failed: return
	print("OK: Ijichi, party lock, point shop, save, solo timer, HP, domain, tournament, hunt and return at %dp" % size.y)

func _check_class(size: Vector2i, profession: StringName) -> void:
	create_stage(size, profession)
	panel = hud.dungeons
	set_level(45)
	var progress := stage.progress
	progress.tutorial.progress = progress.Tutorial.Progress.COMPLETE
	progress.story.chapter = progress.story.index_of("s10")
	progress.story.step = progress.story.Step.OFFER
	progress.s05.restore({"step": 5, "clues": 3, "identified": true}, true)
	if stage.megumi:
		open_board()
		await check_party()
		await check_points()
		await check_solo()
	await check_domain_and_tournament()
	if stage.megumi:
		await _check_return("KẾT THÚC GIẢI ĐẤU", stage.dungeons.current().title)
		await _check_hunt()
	stage.free()
