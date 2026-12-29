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
	await check_labels(["Trận 1/3", "08:00"])
	check(stage.progress.dungeon_log.snapshot() == before, "Lãnh địa hoặc giải đấu làm đổi lượt và điểm phó bản")

func check_size(size: Vector2i) -> void:
	for profession: StringName in CampusGame.Classes.PROFILES:
		await _check_class(size, profession)
		if failed: return
	print("OK: Ijichi, party lock, point shop, save, solo timer, HP, domain, tournament at %dp" % size.y)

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
	stage.free()
