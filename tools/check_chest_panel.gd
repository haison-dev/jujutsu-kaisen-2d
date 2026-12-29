extends "res://tools/check_builds.gd"

const Chests := preload("res://world/equipment/chests.gd")
const Art := preload("res://world/ui/hud_art.gd")
const Tooltip := preload("res://world/ui/inventory/campus_item_tooltip.gd")

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	var stage: CampusGame = load("res://world/campus.tscn").instantiate()
	stage.save_path = test_dir + "/chests.cfg"
	root.add_child(stage)
	stage.set_physics_process(false)
	await process_frame
	var save := CountingSave.new(stage.save_path)
	stage.save = save
	var progress := save.progress
	var bag := stage.hud.bag
	var id := Chests.id_for(80)
	progress.inventory.assign({id: 2})
	var initial := progress.inventory.duplicate()
	bag.toggle(bag.Filter.SUPPLIES)
	for rank in range(1, Chests.RANKS + 1):
		var key := Chests.id_for(rank * 10)
		check(Art.CHESTS.get(key) is Texture2D, "Thiếu hình " + key)
		check(Tooltip.supply_name(key) == Chests.title(key) and Tooltip.effect(key, progress) == Chests.contents(key), "Sai mô tả " + key)
		var size := stage.hud.font.get_multiline_string_size(Chests.contents(key), HORIZONTAL_ALIGNMENT_LEFT, Tooltip.WIDTH - 32, 16)
		check(size.y <= 104 and size.x <= Tooltip.WIDTH - 31, "Mô tả tràn " + key)
	var item := bag.cell(0).get_center()
	bag.hover(item)
	await redraw(stage)
	click_at(stage, item)
	check(bag.selected == id and bag.action().has_area() and not bag.assign_button().has_area(), "Rương chỉ có nút Mở")
	var filler := 0
	while progress.used_slots < progress.bag_capacity - 1:
		progress.inventory["filler_%d" % filler] = 1
		filler += 1
	var action := bag.action().get_center()
	click_at(stage, action)
	check(save.attempts == 0 and bag.notice == Chests.blocked(progress, id) and not bag.notice.is_empty(), "Báo chỗ trống")
	await redraw(stage)
	progress.inventory.assign(initial)
	save.reject = true
	var yen := progress.yen
	var owned := progress.gear.owned.duplicate()
	click_at(stage, action)
	check(save.attempts == 1 and bag.notice == Economy.SAVE_ERROR and bag.chest_rewards.is_empty(), "Báo lỗi lưu")
	check(progress.inventory == initial and progress.yen == yen and progress.gear.owned == owned, "Mất rương hoặc nhận quà khi lỗi lưu")
	await redraw(stage)
	save.reject = false
	stage.economy.rng.seed = 11
	for opened in 2:
		var before := progress.inventory.duplicate()
		var old_yen := progress.yen
		click_at(stage, action)
		var result := bag.chest_rewards
		if not check_receipt(progress, before, old_yen, result): break
		check(progress.inventory.get(id, 0) == 1 - opened and bag.chest_action(true).has_area() == (opened == 0), "Mở lại sai số lượng")
		await redraw(stage)
		if opened == 0: action = bag.chest_action(true).get_center()
	check(save.attempts == 3 and not bag.pinned, "Mỗi lần mở thành công chỉ lưu một lần")
	click_at(stage, action)
	check(save.attempts == 3 and not progress.inventory.has(id), "Bấm lặp khi hết rương")
	if not bag.chest_rewards.is_empty(): click_at(stage, bag.chest_action(false).get_center())
	check(bag.chest_rewards.is_empty() and not bag.pinned, "Phải thu bảng thưởng")
	var reload := HuntSave.new(stage.save_path)
	check(reload.progress.yen == progress.yen and reload.progress.inventory == progress.inventory and reload.progress.gear.owned == progress.gear.owned, "Tải lại phần thưởng")
	progress.inventory.assign({id: 24})
	progress.bag_upgrades = 10
	click_at(stage, item)
	click_at(stage, bag.action().get_center())
	var got_gear := false
	for i in 24:
		if bag.chest_rewards.is_empty(): break
		if not bag.chest_rewards.gear.is_empty():
			got_gear = bag.chest_rewards.gear in progress.gear.owned
			await redraw(stage)
			break
		if bag.chest_action(true).has_area(): click_at(stage, bag.chest_action(true).get_center())
	check(got_gear, "Bảng thưởng thiếu trang bị hiếm")
	click_at(stage, bag.chest_action(false).get_center())
	check(bag.chest_rewards.is_empty() and not bag.pinned, "Xong phải đóng bảng và bỏ chọn")
	stage.free()
	if failures == 0: print("OK: bag, eight chest icons, full inventory, failed saves, repeat opens and rewards")
	finish()

func check_receipt(progress: Progress, before: Dictionary, yen: int, result: Dictionary) -> bool:
	if result.is_empty():
		check(false, "Không có bảng thưởng")
		return false
	check(result.yen == progress.yen - yen, "Sai Yên")
	for key: String in result.items:
		check(result.items[key] == progress.inventory[key] - before.get(key, 0), "Sai phần thưởng " + key)
	check(result.gear.is_empty() or result.gear in progress.gear.owned, "Sai trang bị")
	return true
