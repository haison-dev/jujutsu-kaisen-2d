extends SceneTree

# godot --headless --script res://tools/check_shop_trade.gd
# Loading the campus before the scripts it shares lets Godot free them all on exit.
const CAMPUS := preload("res://world/campus.tscn")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Accounts := preload("res://world/accounts/local_accounts.gd")
const SUPPLIES := [Economy.HP, Economy.CE, Economy.REVIVE]
const Sets := Gear.ShopSets
const CLASSES: Array[StringName] = [&"brawler", &"summoner"]

var test_dir := "user://shop_trade_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var failures := 0
var started := false
var finished := false

func _initialize() -> void:
	run.call_deferred()

# A script error aborts run() without quitting. Report it instead of hanging.
func _process(_delta: float) -> bool:
	if started and not finished:
		check(false, "Kiểm thử dừng giữa chừng do lỗi script")
		finish()
	return false

func check(condition: bool, note: String) -> bool:
	if not condition:
		failures += 1
		push_error("check_shop_trade: " + note)
	return condition

func create_stage(path: String, class_id := CLASSES[0]) -> CampusGame:
	var stage: CampusGame = CAMPUS.instantiate()
	stage.class_id = class_id
	stage.save_path = path
	root.add_child(stage)
	stage.set_physics_process(false)
	return stage

# Level 80 with the story closed, so every zone is open and no scene starts.
func open_world(stage: CampusGame) -> void:
	var progress := stage.progress
	progress.level = 80
	progress.exp = 0
	progress.exp_cents = 0
	progress.earned_points = 79 * progress.GROWTH.points_per_level
	progress.tutorial.progress = stage.Progress.Tutorial.Progress.COMPLETE
	progress.forest_complete = true
	progress.story.chapter = progress.story.chapters.size() - 1
	progress.story.step = stage.Story.Step.COMPLETE
	progress.s05.restore({"step": progress.s05.Step.COMPLETE, "clues": progress.s05.ALL_CLUES, "identified": true}, true)
	stage.max_life = progress.max_life
	stage.life = stage.max_life

func stock(stage: CampusGame) -> Array[String]:
	return Sets.stock(stage.class_id, Gear.AFFIXES.band_for(stage.level))

func products(stage: CampusGame) -> Array:
	return SUPPLIES + [Economy.BAG] + stock(stage)

# Everything a purchase may change.
func wallet(progress: HuntSave.Progress) -> Array:
	var gear := progress.gear
	return [progress.yen, progress.bag_upgrades, progress.inventory.duplicate(), gear.owned.duplicate(),
		round_lines(gear.affixes), gear.bands.duplicate(), gear.levels.duplicate(), gear.equipped.duplicate()]

# A save keeps fifteen digits, so lines are compared at the precision they are rolled with.
func round_lines(affixes: Dictionary) -> Dictionary:
	var result := {}
	for id in affixes:
		result[id] = {}
		for stat in affixes[id]: result[id][stat] = "%.5f" % affixes[id][stat]
	return result

func on_disk(stage: CampusGame) -> Array:
	var save := HuntSave.new(stage.save_path, stage.class_id)
	check(save.load_error == OK, "Không đọc lại được save")
	return wallet(save.progress)

func open_shop(stage: CampusGame, exchanging := false, quest_open := false) -> void:
	stage.shop_open = true
	stage.hud.shop.exchanging = exchanging
	stage.hud.shop.quest_open = quest_open
	stage.hud.shop.message = ""

func buy(stage: CampusGame, id: String, quantity: int) -> String:
	stage.hud.shop.message = ""
	if quantity == 1: stage.buy(id)
	else: stage.buy(id, quantity)
	return stage.hud.shop.message

# Buys once and checks the wallet, the bag, the note and the save.
func check_purchase(stage: CampusGame, id: String, note: String, quantity := 1) -> void:
	var expected := wallet(stage.progress)
	expected[0] -= Economy.shop_price(id) * quantity
	if id == Economy.BAG:
		expected[1] += 1
	elif Gear.is_gear(id):
		var piece := id
		var copy := 0
		while piece in expected[3]:
			copy += 1
			piece = "%s#%d" % [id, copy]
		expected[3].append(piece)
		expected[4].merge(round_lines({piece: Gear.item(id).lines}))
		expected[5][piece] = Gear.item(id).band
	else:
		expected[2][id] = expected[2].get(id, 0) + quantity
	var answer := buy(stage, id, quantity)
	check(answer.begins_with("Đã m"), note + "không mua được %d %s: %s" % [quantity, id, answer])
	check(wallet(stage.progress) == expected, note + "sai tiền hoặc túi khi mua %d %s" % [quantity, id])
	check(on_disk(stage) == expected, note + "chưa lưu đúng khi mua %d %s" % [quantity, id])

func check_refusal(stage: CampusGame, id: String, note: String, reason := "", quantity := 1) -> void:
	var before := wallet(stage.progress)
	var saved := FileAccess.get_file_as_bytes(stage.save_path)
	var answer := buy(stage, id, quantity)
	check(answer == reason, note + "báo sai: '%s'" % answer)
	check(wallet(stage.progress) == before, note + "vẫn đổi tiền hoặc túi")
	check(FileAccess.get_file_as_bytes(stage.save_path) == saved, note + "vẫn ghi save")

func check_every_zone() -> void:
	for class_id in CLASSES:
		var stage := create_stage(test_dir + "/zones_%s.cfg" % class_id, class_id)
		open_world(stage)
		stage.progress.yen = 1000000
		stage.progress.bag_upgrades = 40
		for zone in stage.zones:
			if stage.map_index != zone.area: stage.jump_to(zone.area)
			stage.hero.position = stage.constrain(zone.gates[0].at)
			var note := "%s, %s: " % [class_id, zone.title]
			check(stage.map_index == zone.area and not stage.near_vendor(), note + "phải đứng xa người bán")
			open_shop(stage)
			for id: String in products(stage): check_purchase(stage, id, note)
			check(stage.shop_open, note + "cửa hàng tự đóng sau khi mua")
		stage.free()

func check_dungeon() -> void:
	var stage := create_stage(test_dir + "/dungeon.cfg")
	open_world(stage)
	stage.progress.yen = 2000
	stand_at(stage, stage.Npc.COORDINATOR)
	var band: int = stage.dungeons.band_for_level(80)
	if check(stage.dungeons.enter(stage, band), "Không vào được phó bản: " + stage.dungeons.blocked(stage, band)):
		open_shop(stage)
		check_purchase(stage, Economy.HP, "Phó bản: ", 5)
		check_purchase(stage, Sets.key(stage.class_id, 80, "body"), "Phó bản: ")
		check(stage.dungeons.active, "Mua hàng làm thoát phó bản")
	stage.free()

func check_wrong_window() -> void:
	var stage := create_stage(test_dir + "/window.cfg")
	open_world(stage)
	stage.progress.yen = 1000
	stage.progress.inventory[Economy.SHARD] = 100
	stage.checkpoint()
	# Standing next to Maki must not help when another window is in front.
	stage.hero.position = stage.MAKI + Vector2(150, 0)
	check(stage.near_vendor(), "Phải đứng gần Maki")
	check_refusal(stage, Economy.HP, "Cửa hàng đóng: ")
	open_shop(stage, true)
	check_refusal(stage, Economy.HP, "Đang đổi ấn: ")
	open_shop(stage, false, true)
	check_refusal(stage, Economy.HP, "Đang xem nhiệm vụ: ")
	stage.jump_to(stage.FOREST)
	check(not stage.shop_open, "Sang khu khác phải đóng cửa hàng")
	check_refusal(stage, Economy.HP, "Sau khi sang khu: ")
	open_shop(stage)
	check_refusal(stage, Economy.SHARD, "Mảnh nguyền: ", "Không thể giao dịch vật phẩm này.")
	for id: String in [Economy.STONE, "cloud_imprint", "wraps#1", "wraps@5", "jacket@3#2", ""] + Gear.ITEMS.keys():
		check_refusal(stage, id, "Hàng lạ '%s': " % id, "Vật phẩm không có trong cửa hàng.")
	stage.free()

func check_quantity() -> void:
	var stage := create_stage(test_dir + "/quantity.cfg")
	open_world(stage)
	stage.jump_to(stage.FOREST)
	open_shop(stage)
	for id: String in SUPPLIES:
		var price: int = Economy.CATALOG[id].buy
		check(Economy.purchase_limit(id) == 99, "Giới hạn mỗi lượt phải là 99")
		stage.progress.yen = price * 200
		stage.checkpoint()
		for quantity: int in [2, 99, 1]: check_purchase(stage, id, "Mua nhiều: ", quantity)
		for quantity: int in [0, -1, -99, 100, 0x7fffffffffffffff]:
			check_refusal(stage, id, "Số lượng %d: " % quantity, "Mỗi lượt mua từ 1 đến 99 món.", quantity)
		# One Yen short of the whole order buys nothing at all.
		stage.progress.yen = price * 10 - 1
		stage.checkpoint()
		check_refusal(stage, id, "Thiếu tiền cho cả lượt: ", "Còn thiếu 1 Yên.", 10)
		check_purchase(stage, id, "Vừa đủ cho 9 món: ", 9)
	stage.progress.yen = 100000
	stage.checkpoint()
	for id: String in [Economy.BAG] + stock(stage):
		check(Economy.purchase_limit(id) == 1, id + " phải mua từng món")
		for quantity: int in [0, -1, 2, 99]: check_refusal(stage, id, "%d %s: " % [quantity, id], "Món này chỉ mua từng cái.", quantity)
	stage.free()

# Check every set against the lowest boss rarity at equal level and enhancement.
func check_gear() -> void:
	var boss_tier: int = Economy.GEAR_RATES.boss.keys().min()
	for class_id: StringName in Sets.NAMES:
		var stage := create_stage(test_dir + "/gear_%s.cfg" % class_id, class_id)
		open_shop(stage)
		var progress := stage.progress
		var gear := progress.gear
		progress.yen = 100000
		stage.checkpoint()
		check_refusal(stage, Sets.key(class_id, 10, "head"), "Chưa đủ cấp", "Cần đạt cấp 10 để mua.")
		var other := CLASSES[1] if class_id == CLASSES[0] else CLASSES[0]
		check_refusal(stage, Sets.key(other, 1, "head"), "Sai lớp", "Trang bị không đúng lớp.")
		open_world(stage)
		stage.jump_to(stage.FOREST)
		open_shop(stage)
		for band in Sets.bands:
			var ids := Sets.stock(class_id, band)
			var slots := {}
			for id in ids:
				var row := Gear.item(id)
				var note := "%s, %s" % [class_id, id]
				slots[row.slot] = true
				check(row.band == band and row.classes == [class_id], note + " sai bộ")
				check(row.tier < boss_tier and row.lines.size() < Gear.AFFIXES.lines_per_rarity[boss_tier], note + " sai phẩm")
				check(Gear.AFFIXES.valid_lines(row.lines, row.slot, row.tier, 0), note + " sai dòng phụ")
				check(gear.primary_at(id, 0) < Gear.AFFIXES.primary(row.primary, boss_tier, band, 0), note + " ngang đồ boss")
				check(Economy.shop_price(id) > Gear.salvage_shards([id] as Array[String]) * Economy.CATALOG[Economy.SHARD].sell, note + " mua rồi phân giải có lãi")
			check(ids.size() == 6 and slots.size() == 6, "Bộ phải có đủ sáu ô")
		for id in stock(stage):
			check_purchase(stage, id, "Mua đúng bộ: ")
			check(gear.toggle(id, progress.level, stage.save.checkpoint), "Không mặc được " + id)
		gear.levels["wraps"] = 6
		progress.allocated.clear()
		stage.checkpoint()
		var worn := gear.equipped.duplicate()
		var strength := [progress.max_life, progress.max_energy]
		for id in stock(stage):
			for copy: String in [id + "#1", id + "#2"]:
				var note := "%s, mua trùng %s: " % [class_id, copy]
				check_purchase(stage, id, note)
				check(gear.owned.back() == copy and gear.can_use(copy), note + "sai ID")
				check(gear.levels.get(copy, 0) == 0 and not gear.locks.has(copy) and not gear.sockets.has(copy), note + "món mới phải ở +0")
				check(gear.required_level(copy) == 80 and not gear.can_toggle(copy, 79), note + "sai cấp yêu cầu")
				check(Gear.AFFIXES.valid_lines(gear.affixes[copy], Gear.item(id).slot, Gear.item(id).tier, 0), note + "dòng phụ không hợp lệ")
		check(gear.equipped == worn and gear.levels["wraps"] == 6, "Mua trùng đổi món đang mặc")
		check([progress.max_life, progress.max_energy] == strength, "Mua trùng đổi chỉ số")
		var body := Sets.key(class_id, 80, "body")
		stage.economy.salvage(stage.save, body + "#1")
		check_purchase(stage, body, "Mua lại sau khi phân giải: ")
		stage.free()

# Selling, exchanging and the side quest keep their old distance rules.
func check_npc_services() -> void:
	var stage := create_stage(test_dir + "/services.cfg")
	open_world(stage)
	var progress := stage.progress
	var quests := progress.quests
	progress.yen = 1000
	progress.inventory[Economy.HP] = 5
	progress.inventory[Economy.SHARD] = 100
	stage.checkpoint()
	for area: int in [0, stage.FOREST, stage.KAWASAKI]:
		if stage.map_index != area: stage.jump_to(area)
		stage.hero.position = stage.constrain(stage.zone.gates[0].at)
		var note := "Đứng xa, %s: " % stage.zone.title
		var before := wallet(progress)
		check(try_sell(stage).begins_with("Đến gần"), note + "bán được đồ")
		try_exchange(stage)
		check(wallet(progress) == before, note + "đổi được ấn")
		open_shop(stage, false, true)
		stage.interact_quest(true)
		check(not quests.accepted(quests.SIDE), note + "nhận được nhiệm vụ phụ")
	stand_at(stage, stage.Npc.MEI_MEI)
	var amount := progress.yen
	check(try_sell(stage).begins_with("Đã bán") and progress.yen == amount + Economy.CATALOG[Economy.HP].sell, "Không bán được cho Mei Mei")
	try_exchange(stage)
	check(not progress.inventory.has("cloud_imprint"), "Mei Mei không đổi ấn")
	open_shop(stage, false, true)
	stage.interact_quest(true)
	check(not quests.accepted(quests.SIDE), "Mei Mei không giao nhiệm vụ của Maki")
	stage.jump_to(0)
	stand_at(stage, stage.Npc.VENDOR)
	amount = progress.yen
	check(try_sell(stage).begins_with("Đã bán") and progress.yen == amount + Economy.CATALOG[Economy.HP].sell, "Không bán được cho Maki")
	try_exchange(stage)
	check(progress.inventory.get("cloud_imprint", 0) == 1, "Không đổi được ấn với Maki")
	open_shop(stage, false, true)
	stage.interact_quest(true)
	check(quests.accepted(quests.SIDE), "Không nhận được nhiệm vụ của Maki")
	stage.free()

func stand_at(stage: CampusGame, npc: int) -> void:
	stage.hero.position = stage.constrain(stage.npcs[npc].feet + Vector2(-120, 60))
	check(stage.in_npc_range(npc as CampusGame.Npc), "Phải đứng gần NPC %d" % npc)

func try_sell(stage: CampusGame) -> String:
	stage.shop_open = false
	stage.hud.bag.open = true
	stage.hud.bag.selected = Economy.HP
	var answer := stage.sell_from_bag(Economy.HP)
	stage.hud.bag.open = false
	return answer

func try_exchange(stage: CampusGame) -> void:
	open_shop(stage, true)
	stage.exchange("cloud_imprint")

func check_money() -> void:
	var stage := create_stage(test_dir + "/money.cfg")
	open_world(stage)
	stage.jump_to(stage.FOREST)
	open_shop(stage)
	for id: String in products(stage):
		var price: int = Economy.shop_price(id)
		for short: int in [price, 1]:
			stage.progress.yen = price - short
			stage.checkpoint()
			check_refusal(stage, id, "Thiếu %d Yên mua %s: " % [short, id], "Còn thiếu %d Yên." % short)
		stage.progress.yen = price
		check_purchase(stage, id, "Vừa đủ tiền: ")
		check(stage.progress.yen == 0, "Vừa đủ tiền phải còn 0 Yên")
	stage.free()

func check_full_bag() -> void:
	var stage := create_stage(test_dir + "/full.cfg")
	open_world(stage)
	stage.jump_to(stage.FOREST)
	open_shop(stage)
	var progress := stage.progress
	progress.yen = 5000
	progress.inventory[Economy.HP] = 1
	while progress.used_slots < progress.bag_capacity:
		progress.inventory["fill_%d" % progress.used_slots] = 1
	stage.checkpoint()
	check_refusal(stage, Economy.CE, "Túi đầy: ", "Túi đã đầy. Hãy bán bớt đồ hoặc mua Túi mở rộng.")
	for id in stock(stage): check_refusal(stage, id, "Túi đầy, %s: " % id, "Túi đã đầy. Hãy bán bớt đồ hoặc mua Túi mở rộng.")
	check_purchase(stage, Economy.HP, "Túi đầy, chồng có sẵn: ", 3)
	check_purchase(stage, Economy.BAG, "Túi đầy, mở túi: ")
	check(progress.bag_capacity == progress.used_slots + progress.EXTRA_SLOTS, "Túi mở rộng phải thêm đủ ô")
	check_purchase(stage, Economy.CE, "Sau khi mở túi: ")
	check_purchase(stage, stock(stage)[0], "Sau khi mở túi: ")
	stage.free()

# A folder in place of the temporary file makes every write fail.
func check_failed_save() -> void:
	var stage := create_stage(test_dir + "/failed.cfg")
	open_world(stage)
	stage.jump_to(stage.FOREST)
	open_shop(stage)
	stage.progress.yen = 12000
	stage.progress.inventory[Economy.HP] = 2
	stage.checkpoint()
	var obstacle := stage.save_path + ".tmp"
	check(DirAccess.make_dir_absolute(obstacle) == OK, "Không tạo được vật cản save")
	for id: String in products(stage): check_refusal(stage, id, "Lưu lỗi khi mua %s: " % id, Economy.SAVE_ERROR)
	for id: String in SUPPLIES: check_refusal(stage, id, "Lưu lỗi khi mua 7 %s: " % id, Economy.SAVE_ERROR, 7)
	DirAccess.remove_absolute(obstacle)
	for id: String in products(stage): check_purchase(stage, id, "Lưu lại được: ")
	stage.free()
	# A damaged file is never replaced by a purchase.
	var path := test_dir + "/damaged.cfg"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[campus_progress]\nversion=999\n")
	file.close()
	stage = create_stage(path)
	stage.progress.yen = 1000
	open_shop(stage)
	check_refusal(stage, Economy.HP, "Save hỏng: ", Economy.SAVE_ERROR)
	stage.free()

# Three characters of one account, two of the same class. Each purchase may only touch its own file.
func check_characters() -> void:
	var folder := test_dir + "/accounts"
	var account := Accounts.new(folder)
	if not check(account.authenticate("shop-test", "mat-khau-thu", true).is_empty(), "Không tạo được tài khoản"): return
	var classes: Array[StringName] = [CLASSES[0], CLASSES[1], CLASSES[0]]
	for i in classes.size():
		var problem := account.create_character("Shop %d" % i, classes[i])
		if not check(problem.is_empty(), "Không tạo được nhân vật: " + problem): return
		var stage := create_stage(account.save_path, account.class_id)
		open_world(stage)
		stage.progress.yen = 1000 * (i + 1)
		stage.checkpoint()
		stage.free()
	var expected := []
	for i in classes.size():
		var others := {}
		for character in account.characters:
			if character.slot != i: others[character.save_path] = FileAccess.get_file_as_bytes(character.save_path)
		check(account.select_character(i).is_empty() and others.size() == 2 and account.save_path not in others, "Chọn sai nhân vật %d" % i)
		var stage := create_stage(account.save_path, account.class_id)
		var note := "Nhân vật %d: " % i
		check(stage.progress.yen == 1000 * (i + 1) and stage.progress.inventory.is_empty(), note + "mở nhầm save")
		stage.jump_to(stage.FOREST)
		open_shop(stage)
		check_purchase(stage, SUPPLIES[i], note, i + 1)
		check_purchase(stage, stock(stage)[i + 1], note)
		expected.append(wallet(stage.progress))
		stage.free()
		for path: String in others:
			check(FileAccess.get_file_as_bytes(path) == others[path], note + "mua hàng đổi save của nhân vật khác")
	var reopened := Accounts.new(folder)
	check(reopened.open_recent() and reopened.characters.size() == classes.size(), "Mở lại tài khoản thiếu nhân vật")
	for i in reopened.characters.size():
		reopened.select_character(i)
		var save := HuntSave.new(reopened.save_path, reopened.class_id)
		check(save.load_error == OK and wallet(save.progress) == expected[i], "Mở lại sai tiền hoặc túi của nhân vật %d" % i)

func run() -> void:
	started = true
	if check(DirAccess.make_dir_absolute(test_dir) == OK, "Không tạo được thư mục save thử"):
		for case: Callable in [check_every_zone, check_dungeon, check_wrong_window, check_quantity, check_gear, check_npc_services, check_money, check_full_bag, check_failed_save, check_characters]:
			case.call()
	finish()

func finish() -> void:
	finished = true
	for folder: String in [test_dir + "/accounts", test_dir]:
		if not DirAccess.dir_exists_absolute(folder): continue
		for file_name in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder + "/" + file_name)
		DirAccess.remove_absolute(folder)
	if failures == 0: print("OK: remote buying in every zone and dungeon, quantities, class sets, NPC services, money, full bag, failed saves and three characters")
	quit(1 if failures > 0 else 0)
