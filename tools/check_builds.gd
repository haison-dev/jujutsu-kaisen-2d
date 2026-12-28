extends SceneTree

# Stats, potential, skill branches, affixes, gems and gear salvage:
# godot --headless --script res://tools/check_builds.gd
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Loot := preload("res://world/equipment/ground_loot.gd")
const Combat := preload("res://world/combat/campus_combat.gd")
const Progress := HuntSave.Progress
const Rules := Progress.BUILDS
const Gear := Economy.Gear
const Affixes := Gear.AFFIXES
const Gems := Gear.GEMS
const TIME_LIMIT := 10.0
const SKILLS := ["flash_cut", "double_hit", "black_flash", "energy_buff", "manji_kick", "rapid_fists", "ground_breaker", "black_flash_chain"]

class CountingSave:
	extends HuntSave
	var attempts := 0
	var reject := false

	func checkpoint() -> Error:
		attempts += 1
		if reject: return ERR_CANT_CREATE
		return super()

var test_dir := "user://builds_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var failures := 0
var seconds := 0.0

func _initialize() -> void:
	run.call_deferred()

# A script error aborts run() without quitting. Report it instead of hanging.
func _process(delta: float) -> bool:
	seconds += delta
	if seconds > TIME_LIMIT:
		check(false, "Kiểm thử dừng giữa chừng do lỗi script")
		finish()
	return false

func check(condition: bool, note: String) -> void:
	if condition: return
	failures += 1
	push_error("check_builds: " + note)

func near(actual: float, expected: float, note: String) -> void:
	check(absf(actual - expected) < 0.0001, "%s: %s, cần %s" % [note, actual, expected])

func finish() -> void:
	seconds = -INF
	for file in DirAccess.get_files_at(test_dir): DirAccess.remove_absolute(test_dir + "/" + file)
	DirAccess.remove_absolute(test_dir)
	if failures == 0: print("OK: builds")
	quit(int(failures > 0))

func run() -> void:
	DirAccess.make_dir_absolute(test_dir)
	check_rules()
	check_stats()
	check_suggestions()
	check_reset_and_sets()
	check_branches()
	check_old_potential()
	check_affixes()
	check_gems()
	check_loot_filter()
	check_salvage()
	check_slash()
	await check_gear_menu()
	await check_bulk_salvage()
	finish()

func fail_save() -> Error:
	return ERR_CANT_CREATE

func keep() -> Error:
	return OK

func hero_at(level: int) -> Progress:
	var progress := Progress.new()
	raise(progress, level)
	return progress

func raise(progress: Progress, level: int) -> void:
	while progress.level < level: progress._gain_exp(progress.exp_required)

func save_at(file_name: String, level: int) -> HuntSave:
	var save := HuntSave.new(test_dir + "/" + file_name)
	raise(save.progress, level)
	check(save.checkpoint() == OK, "Không tạo được save " + file_name)
	return save

func blocked_save(level: int) -> HuntSave:
	var save := HuntSave.new("res://missing_folder/none.cfg")
	raise(save.progress, level)
	return save

func grant(progress: Progress, id: String) -> String:
	var row := Gear.item(id)
	return progress.gear.grant(id, 1, Affixes.roll(row.slot, row.tier, RandomNumberGenerator.new()))

func check_rules() -> void:
	check(Rules.validation_error().is_empty(), "Bảng chỉ số không hợp lệ")
	check(Affixes.valid(Gear.SLOTS.keys(), Gear.RARITIES.size()) and Gems.valid(), "Bảng dòng phụ hoặc ngọc không hợp lệ")
	for row in [[0, 0.0], [80, 80.0], [81, 80.6], [160, 128.0], [161, 128.3], [237, 151.1]]:
		near(Rules.effective_points(row[0]), row[1], "Điểm hiệu quả ở %d" % row[0])
	near(Rules.point_weight(79), 1.0, "Điểm thứ 80")
	near(Rules.point_weight(80), 0.6, "Điểm thứ 81")
	near(Rules.point_weight(160), 0.3, "Điểm thứ 161")
	near(Rules.guard_fraction(Rules.rating(20), 20), Rules.base["even_guard"], "Thủ ngang cấp")
	near(Rules.guard_fraction(100000, 1), Rules.limits["guard"], "Trần thủ")
	near(Rules.guard_fraction(Rules.rating(20), 20, 0.5), Rules.base["even_guard"] * 0.5, "Xuyên thủ")
	check(Rules.recovery_cost(30) == 0 and Rules.recovery_cost(31) == 410, "Giá tẩy điểm ở cấp 30 và 31")
	var broken := Rules.duplicate()
	broken.soft_caps = Vector2i(80, 80)
	check(not broken.validation_error().is_empty(), "Mốc giảm dần sai phải bị từ chối")
	print("OK: diminishing points, guard limits and reset price")

func check_stats() -> void:
	var progress := Progress.new()
	near(progress.stat("physical_attack"), 11.0, "Công thể thuật cấp 1")
	check(progress.max_life == 110 and progress.max_energy == 100, "HP và CE cấp 1")
	for id: String in Progress.ATTRIBUTES:
		for threshold: int in Rules.milestones[id]:
			var effects: Dictionary = Rules.milestones[id][threshold]
			var key: String = effects.keys()[0]
			var per_point: float = Rules.potential[id].get(key, 0.0)
			progress.allocated = {}
			var plain := progress.modifier(key)
			progress.allocated = {id: threshold - 1}
			near(progress.modifier(key) - plain, per_point * Rules.effective_points(threshold - 1), "%s trước mốc %d" % [id, threshold])
			progress.allocated = {id: threshold}
			near(progress.modifier(key) - plain, per_point * Rules.effective_points(threshold) + effects[key], "%s tại mốc %d" % [id, threshold])
	progress.allocated = {"strength": 100000, "vitality": 100000, "agility": 100000, "spirit": 100000}
	for id: String in Rules.limits:
		if id != "guard": check(progress.stat(id) <= Rules.limits[id] + 0.0001, "%s vượt trần" % id)
	progress.allocated = {"strength": 40}
	near(progress.stat("physical_attack"), 15.4, "40 Sức mạnh")
	near(progress.stat("curse_attack"), 11.0, "Sức mạnh không tăng công chú thuật")
	print("OK: base stats, every milestone boundary and stat limits")

func check_suggestions() -> void:
	for profession: String in Rules.suggestions:
		for preset: String in Rules.suggestions[profession]:
			var goal: Array = Rules.suggestions[profession][preset]
			var points := Rules.suggested_points(profession, preset, 237, {})
			for i in goal.size():
				check(points.get(Progress.ATTRIBUTES[i], 0) == goal[i], "Gợi ý %s %s sai ở cấp 80" % [profession, preset])
			for budget in [0, 1, 3, 87]:
				check(Progress.spent(Rules.suggested_points(profession, preset, budget, {})) == budget, "Gợi ý không dùng hết %d điểm" % budget)
	var added := Rules.suggested_points("brawler", "farm", 30, {"spirit": 20})
	check(Progress.spent(added) == 10, "Gợi ý phải trừ điểm đã cộng")
	for count: int in added.values(): check(count >= 0, "Gợi ý không được rút điểm")
	check(Rules.suggested_points("brawler", "unknown", 30, {}).is_empty(), "Cách cộng lạ phải trả về rỗng")
	print("OK: suggested builds spend the exact budget")

func check_reset_and_sets() -> void:
	var save := save_at("sets.cfg", 39)
	var progress := save.progress
	check(progress.allocate({"strength": 60, "vitality": 10}, save.checkpoint) == OK, "Cộng điểm")
	check(progress.switch_potential(1, save.checkpoint) == ERR_UNAVAILABLE, "Bộ hai phải khóa trước cấp 40")
	progress.yen = Rules.recovery_cost(39) - 1
	check(progress.reset_potential(save.checkpoint) == ERR_UNAVAILABLE, "Thiếu Yên phải bị từ chối")
	raise(progress, 40)
	progress.yen = 1000
	check(progress.reset_potential(fail_save) != OK and progress.yen == 1000 and progress.allocated.strength == 60, "Tẩy điểm lưu lỗi phải hoàn tác")
	check(progress.switch_potential(1, fail_save) != OK and progress.active_build == 0 and progress.allocated.strength == 60, "Đổi bộ lưu lỗi phải hoàn tác")
	check(progress.switch_potential(1, save.checkpoint) == OK and progress.allocated.is_empty(), "Đổi sang bộ hai")
	check(progress.free_points == progress.earned_points, "Hai bộ dùng chung tổng điểm")
	check(progress.allocate({"spirit": 50}, save.checkpoint) == OK, "Cộng điểm bộ hai")
	var loaded := HuntSave.new(test_dir + "/sets.cfg").progress
	check(loaded.active_build == 1 and loaded.allocated == progress.allocated and loaded.reserve_points == progress.reserve_points, "Nạp lại hai bộ")
	check(progress.reset_potential(save.checkpoint) == OK and progress.yen == 500, "Giá tẩy ở cấp 40")
	check(progress.allocated.is_empty() and progress.reserve_points.strength == 60, "Chỉ tẩy bộ đang dùng")
	var beginner := hero_at(30)
	beginner.allocate({"agility": 5}, keep)
	check(beginner.reset_potential(keep) == OK and beginner.yen == 0 and beginner.free_points == 87, "Tẩy miễn phí tới cấp 30")
	check(beginner.reset_potential(keep) == ERR_UNAVAILABLE, "Không còn gì để tẩy")
	print("OK: free and paid resets, two builds, rollback and reload")

func check_branches() -> void:
	for id: String in SKILLS:
		check(Rules.branches.brawler[id].size() == 2, "%s phải có hai nhánh" % id)
		for choice in ["a", "b"]:
			var save := save_at("branch_%s_%s.cfg" % [id, choice], 60)
			var progress := save.progress
			progress.tutorial.progress = progress.Tutorial.Progress.COMPLETE
			progress.forest_complete = true
			progress.lessons.levels[id] = Rules.branch_level - 1
			check(progress.choose_branch(id, choice, save.checkpoint) == ERR_UNAVAILABLE, "%s chưa đủ cấp" % id)
			progress.lessons.levels[id] = Rules.branch_level
			check(progress.choose_branch(id, "c", save.checkpoint) == ERR_UNAVAILABLE, "Nhánh lạ")
			check(progress.choose_branch(id, choice, fail_save) != OK and progress.skill_branches.is_empty(), "Chọn nhánh lưu lỗi")
			check(progress.choose_branch(id, choice, save.checkpoint) == OK, "Chọn nhánh %s %s" % [id, choice])
			check(progress.branch(id) == Rules.branches.brawler[id][choice], "Hiệu ứng nhánh %s %s" % [id, choice])
			check(progress.choose_branch(id, "b" if choice == "a" else "a", save.checkpoint) == ERR_UNAVAILABLE, "Không được đổi nhánh trực tiếp")
			var loaded := HuntSave.new(test_dir + "/branch_%s_%s.cfg" % [id, choice])
			check(loaded.load_error == OK and loaded.progress.skill_branches == progress.skill_branches, "Nạp lại nhánh %s" % id)
			progress.yen = 700
			check(progress.reset_potential(save.checkpoint) == OK and progress.skill_branches.is_empty(), "Tẩy nhánh %s" % id)
	print("OK: sixteen skill branches, level lock, rollback, reload and reset")

func check_old_potential() -> void:
	var path := test_dir + "/old.cfg"
	check(save_at("old.cfg", 20).progress.earned_points == 57, "Điểm cấp 20")
	var config := ConfigFile.new()
	config.load(path)
	config.set_value("campus_progress", "version", HuntSave.BUILD_VERSION - 1)
	config.set_value("campus_progress", "potential", {"earned": 57, "allocated": {"strength": 57}})
	config.save(path)
	var save := HuntSave.new(path)
	check(save.load_error == OK and save.progress.free_points == 57, "Save cũ phải được hoàn đủ điểm")
	check(save.progress.allocate({"vitality": 57}, save.checkpoint) == OK, "Cộng lại sau khi hoàn điểm")
	var again := HuntSave.new(path)
	check(again.load_error == OK and again.progress.free_points == 0 and again.progress.allocated.vitality == 57, "Chỉ hoàn điểm một lần")
	print("OK: old potential is refunded exactly once")

func check_affixes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for slot: String in Gear.SLOTS:
		for tier in Gear.RARITIES.size():
			for i in 40:
				var lines := Affixes.roll(slot, tier, rng)
				check(lines.size() == Affixes.lines_per_rarity[tier] and Affixes.valid_lines(lines, slot, tier, 0), "Dòng phụ %s bậc %d" % [slot, tier])
	var save := save_at("affixes.cfg", 20)
	var progress := save.progress
	var gear := progress.gear
	var economy := Economy.new()
	var row := Gear.item("tengu")
	var first := gear.grant("tengu", 1, Affixes.roll(row.slot, row.tier, rng))
	var second := gear.grant("tengu", 20, Affixes.roll(row.slot, row.tier, rng))
	check(first == "tengu" and second == "tengu#1" and gear.required_level(second) == 20, "Món trùng có mã và cấp riêng")
	gear.affixes[first]["hacked"] = 1.0
	check(not gear.affixes[second].has("hacked"), "Dòng phụ của món trùng phải độc lập")
	gear.affixes[first].erase("hacked")
	var before: Dictionary = gear.affixes[first].duplicate()
	var line: String = before.keys()[0]
	check(economy.toggle_affix_lock(save, first, line) == OK and gear.locks[first] == line, "Khóa dòng")
	var price := Affixes.reroll_price(row.tier, true)
	check(price == Vector2i(315, 8) and Affixes.reroll_price(row.tier, false) == Vector2i(210, 5), "Giá tẩy dòng")
	check(economy.reroll_affixes(save, first).begins_with("Chưa đủ") and gear.affixes[first] == before, "Thiếu nguyên liệu")
	progress.yen = price.x
	progress.inventory[Economy.SHARD] = price.y
	economy.reroll_affixes(save, first)
	check(gear.affixes[first][line] == before[line] and Affixes.valid_lines(gear.affixes[first], row.slot, row.tier, 0), "Dòng khóa phải giữ nguyên")
	check(progress.yen == 0 and not progress.inventory.has(Economy.SHARD), "Trừ đúng giá tẩy")
	var loaded := HuntSave.new(test_dir + "/affixes.cfg")
	check(loaded.load_error == OK and loaded.progress.gear.locks == gear.locks and loaded.progress.gear.bands == gear.bands, "Nạp lại dòng phụ")
	for id in gear.owned:
		var restored: Dictionary = loaded.progress.gear.affixes[id]
		check(restored.size() == gear.affixes[id].size(), "Số dòng phụ của " + id)
		for key in gear.affixes[id]: near(restored.get(key, 0.0), gear.affixes[id][key], "%s của %s" % [key, id])
	var blocked := blocked_save(20)
	var piece := grant(blocked.progress, "tengu")
	before = blocked.progress.gear.affixes[piece].duplicate()
	blocked.progress.yen = 1000
	blocked.progress.inventory[Economy.SHARD] = 50
	check(economy.reroll_affixes(blocked, piece) == Economy.SAVE_ERROR, "Tẩy dòng lưu lỗi")
	check(blocked.progress.gear.affixes[piece] == before and blocked.progress.yen == 1000 and blocked.progress.inventory[Economy.SHARD] == 50, "Tẩy dòng lưu lỗi phải hoàn tác")
	print("OK: affix pools, separate duplicates, locked reroll, price and rollback")

func check_gems() -> void:
	for id in ["gem/crit", "gem/crit/0", "gem/crit/11", "gem/crit/01", "gem/none/1", "crit/1/1"]:
		check(not Gems.is_gem(id), "Mã ngọc sai: " + id)
	var economy := Economy.new()
	var save := save_at("gems.cfg", 20)
	var progress := save.progress
	var gear := progress.gear
	var low := Gems.make_id("crit", 1)
	var high := Gems.make_id("crit", 2)
	progress.inventory[low] = 2
	check(economy.combine_gem(save, low) == ERR_UNAVAILABLE, "Hai viên chưa đủ ghép")
	progress.inventory[low] = 4
	check(economy.combine_gem(save, low) == OK and progress.inventory == {low: 1, high: 1}, "Ba viên ghép thành một")
	var top := Gems.make_id("crit", Gems.maximum_level)
	progress.inventory[top] = 3
	check(economy.combine_gem(save, top) == ERR_UNAVAILABLE and progress.inventory[top] == 3, "Ngọc cấp tối đa")
	var pieces: Array[String] = []
	for id in ["amulet", "gauntlets", "mantle", "ruby_ring"]:
		pieces.append(grant(progress, id))
	progress.gear.equipped = {"charm": "amulet", "hands": "gauntlets", "body": "mantle", "ring": "ruby_ring"}
	check(economy.socket_gem(save, "wraps", 0, top) == ERR_UNAVAILABLE, "Đồ thường không có ô khảm")
	var plain := progress.stat("crit")
	progress.inventory[top] = 4
	for i in pieces.size():
		check(economy.socket_gem(save, pieces[i], 0, top) == OK, "Khảm vào " + pieces[i])
		near(progress.stat("crit") - plain, minf(i + 1, Gems.active_per_type) * Gems.types.crit.max, "%d ngọc cùng loại" % (i + 1))
	check(economy.socket_gem(save, "mantle", 1, low) == ERR_UNAVAILABLE, "Một món không khảm hai viên cùng loại")
	var loaded := HuntSave.new(test_dir + "/gems.cfg")
	check(loaded.load_error == OK and loaded.progress.gear.sockets == gear.sockets, "Nạp lại ngọc")
	progress.yen = Gems.cost(top) - 1
	check(economy.remove_gem(save, "amulet", 0) == ERR_UNAVAILABLE, "Thiếu Yên tháo ngọc")
	progress.yen = Gems.cost(top)
	check(economy.remove_gem(save, "amulet", 0) == OK and progress.yen == 0 and progress.inventory[top] == 1 and not gear.sockets.has("amulet"), "Tháo ngọc trả về túi")
	var blocked := blocked_save(20)
	var target := blocked.progress
	grant(target, "amulet")
	target.inventory[low] = 3
	check(economy.combine_gem(blocked, low) == ERR_CANT_CREATE and target.inventory == {low: 3}, "Ghép lưu lỗi phải hoàn tác")
	check(economy.socket_gem(blocked, "amulet", 0, low) == ERR_CANT_CREATE and target.inventory == {low: 3} and target.gear.sockets.is_empty(), "Khảm lưu lỗi phải hoàn tác")
	target.gear.sockets["amulet"] = {0: low}
	target.yen = 500
	check(economy.remove_gem(blocked, "amulet", 0) == ERR_CANT_CREATE and target.yen == 500 and target.gear.sockets.amulet == {0: low} and target.inventory == {low: 3}, "Tháo lưu lỗi phải hoàn tác")
	print("OK: gem merge, sockets, three active per type, removal and rollback")

func check_loot_filter() -> void:
	var loot := Loot.new(CampusGame.PROJECT)
	var auto := Loot.Auto.new(Progress.new().profile, CampusGame.PROJECT)
	auto.options = auto.options.duplicate()
	auto.enabled = true
	var types := Affixes.maximums.keys()
	var piece := {"level": 1, "lines": {"crit": 0.02}}
	for row in [[-1, 0, false], [1, 0, true], [0, 0, false], [1, types.find("crit") + 1, false], [1, types.find("leech") + 1, true]]:
		auto.options["salvage_tier"] = row[0]
		auto.options["salvage_keep"] = row[1]
		check(loot.should_salvage("jacket", piece, auto) == row[2], "Lọc phân giải %s" % [row])
	auto.enabled = false
	check(not loot.should_salvage("jacket", piece, auto), "Tắt Auto thì không phân giải")
	loot.free()
	print("OK: automatic salvage by rarity and kept line")

func check_salvage() -> void:
	var economy := Economy.new()
	var save := save_at("salvage.cfg", 20)
	var progress := save.progress
	var gear := progress.gear
	var piece := grant(progress, "amulet")
	gear.levels[piece] = 3
	gear.equipped["charm"] = piece
	economy.salvage(save, piece)
	check(piece in gear.owned, "Món đang mặc không được phân giải")
	gear.equipped.clear()
	gear.sockets[piece] = {0: Gems.make_id("crit", 1)}
	economy.salvage(save, piece)
	check(piece in gear.owned, "Món còn ngọc không được phân giải")
	gear.sockets.clear()
	economy.salvage(save, piece)
	check(gear.owned == ["wraps"] and progress.inventory == {Economy.SHARD: Affixes.salvage_amount(2)}, "Phân giải nhận đúng Mảnh nguyền")
	for table: Dictionary in [gear.levels, gear.affixes, gear.locks, gear.bands, gear.sockets]:
		check(not table.has(piece), "Phân giải phải xóa hết dữ liệu của món")
	economy.salvage(save, piece)
	check(progress.inventory[Economy.SHARD] == Affixes.salvage_amount(2), "Không nhận mảnh hai lần")
	var loaded := HuntSave.new(test_dir + "/salvage.cfg")
	check(loaded.load_error == OK and loaded.progress.gear.owned == gear.owned and loaded.progress.inventory == progress.inventory, "Nạp lại sau phân giải")
	var blocked := blocked_save(20)
	var target := blocked.progress.gear
	grant(blocked.progress, "amulet")
	grant(blocked.progress, "tengu")
	target.levels["amulet"] = 3
	target.locks["amulet"] = target.affixes.amulet.keys()[0]
	var before := [target.owned.duplicate(), target.levels.duplicate(), target.affixes.duplicate(true), target.locks.duplicate(), target.bands.duplicate()]
	check(economy.salvage(blocked, "amulet") == Economy.SAVE_ERROR, "Phân giải lưu lỗi")
	check([target.owned, target.levels, target.affixes, target.locks, target.bands] == before and blocked.progress.inventory.is_empty(), "Phân giải lưu lỗi phải trả lại đủ")
	print("OK: salvage guards, payout, reload and rollback")

func check_bulk_salvage() -> void:
	var stage: CampusGame = load("res://world/campus.tscn").instantiate()
	stage.save_path = test_dir + "/salvage_bulk.cfg"
	root.add_child(stage)
	stage.set_physics_process(false)
	await process_frame
	var save := CountingSave.new(stage.save_path)
	stage.save = save
	var progress := save.progress
	var gear := progress.gear
	for id in ["headband", "jacket", "jade_ring", "gauntlets", "jacket", "jacket", "amulet", "mantle"]:
		grant(progress, id)
	gear.equipped["hands"] = "wraps"
	gear.levels["jacket#1"] = 1
	gear.locks["jacket#2"] = gear.affixes["jacket#2"].keys()[0]
	gear.sockets["amulet"] = {0: Gems.make_id("crit", 1)}
	progress.inventory.assign({Economy.SHARD: 7, Economy.HP: 2})
	var initial_owned := gear.owned.duplicate()
	var initial_affixes := gear.affixes.duplicate(true)
	var initial_bands := gear.bands.duplicate()
	var expected: Array[String] = ["headband", "jacket", "jade_ring", "gauntlets"]
	var shards := Affixes.salvage_amount(0) + Affixes.salvage_amount(1) + Affixes.salvage_amount(2) + Affixes.salvage_amount(3)
	check(gear.salvage_candidates(3) == expected, "Mốc Sử thi nhận mọi độ hiếm thấp hơn và chỉ lấy đồ an toàn")
	check(gear.salvage_candidates(2) == expected.slice(0, 3), "Mốc Hiếm không chọn đồ Sử thi")
	var bag := stage.hud.bag
	bag.toggle()
	click_at(stage, bag.batch_salvage_button().get_center())
	click_at(stage, bag.batch_salvage_action(true).get_center())
	check(save.attempts == 0 and gear.owned == initial_owned, "Không phân giải nếu chưa chọn mốc")
	click_at(stage, bag.batch_rarity_button(3).get_center())
	check(bag._batch_salvage_items == expected and bag._batch_salvage_shards == shards, "Hiện đúng số món và Mảnh nguyền trước khi xác nhận")
	check(save.attempts == 0 and gear.owned == initial_owned, "Xem trước không chỉnh túi hoặc lưu")
	click_at(stage, bag.batch_salvage_action(false).get_center())
	check(not bag.batch_salvage_open and save.attempts == 0, "Hủy không xóa món")
	save.reject = true
	click_at(stage, bag.batch_salvage_button().get_center())
	click_at(stage, bag.batch_rarity_button(3).get_center())
	click_at(stage, bag.batch_salvage_action(true).get_center())
	check(save.attempts == 1 and bag.notice == Economy.SAVE_ERROR, "Lô lỗi chỉ thử lưu một lần và có thông báo")
	check(gear.owned == initial_owned and gear.affixes == initial_affixes and gear.bands == initial_bands \
		and progress.inventory == {Economy.SHARD: 7, Economy.HP: 2}, "Lưu lỗi hoàn trả mọi món, dòng phụ, bậc cấp và Mảnh nguyền")
	save.reject = false
	save.attempts = 0
	click_at(stage, bag.batch_salvage_button().get_center())
	click_at(stage, bag.batch_rarity_button(3).get_center())
	click_at(stage, bag.batch_salvage_action(true).get_center())
	check(save.attempts == 1 and not bag.batch_salvage_open, "Lô thành công lưu chính xác một lần")
	check(gear.owned == ["wraps", "jacket#1", "jacket#2", "amulet", "mantle"] \
		and progress.inventory == {Economy.SHARD: 7 + shards, Economy.HP: 2}, "Chỉ xóa món hợp lệ từ Sử thi trở xuống")
	var loaded := HuntSave.new(stage.save_path)
	check(loaded.load_error == OK and loaded.progress.gear.owned == gear.owned \
		and loaded.progress.inventory == progress.inventory and loaded.progress.gear.levels == gear.levels \
		and loaded.progress.gear.locks == gear.locks and loaded.progress.gear.sockets == gear.sockets, "Nạp lại lô giữ đủ cấp cường hóa, khóa và ngọc")
	stage.free()
	print("OK: bulk salvage preview, rarity threshold, protection and single-save rollback")

# Casts Flash Cut at a pack and returns the damage dealt to each of the eight mobs.
func slash(stage: CampusGame, choice: String) -> Array[int]:
	var progress := stage.progress
	progress.skill_branches.clear()
	if not choice.is_empty(): progress.skill_branches["flash_cut"] = choice
	var center := Vector2(1600, 1200)
	var pack := stage.targets.slice(0, 8)
	# Six mobs inside the base area, one inside the wide area and one outside both.
	var distances := [0, 60, 120, 180, 230, 250, 300, 330]
	for i in stage.targets.size():
		var target = stage.targets[i]
		target.max_hp = 100000
		target.hp = target.max_hp
		target.guards = Vector2.ZERO
		target.position = center + (Vector2.from_angle(i * 1.3) * stage.PROJECT * distances[i] if i < 8 else Vector2(4000, 0))
	stage.hero.position = center - Vector2(130, 0)
	stage.hero.action = -1
	stage.hero.cooldowns.fill(0.0)
	stage.combat.reset_chain()
	stage.energy = progress.max_energy
	stage.auto_combat.select_target(0, stage.targets, true)
	stage.cast(1)
	stage.hero.blink_to_nearest(stage.live_targets(), stage.PROJECT, stage.constrain, 1.0, 0)
	stage.hero.elapsed = stage.hero.CUT_IMPACT
	for i in 3: stage.check_hit()
	var dealt: Array[int] = []
	for target in pack: dealt.append(target.max_hp - target.hp)
	return dealt

func check_slash() -> void:
	var rules := Rules
	var crit: float = rules.base["crit"]
	rules.base["crit"] = 0.0
	var stage: CampusGame = load("res://world/campus.tscn").instantiate()
	stage.save_path = test_dir + "/slash.cfg"
	root.add_child(stage)
	stage.set_physics_process(false)
	stage.transfer(1)
	stage.progress.lessons.levels["flash_cut"] = 1
	var full: float = stage.combat.profile.action_damage[3] * 1.1 * stage.progress.damage_scale
	var one := roundi(full)
	var plain := slash(stage, "")
	check(plain == [one, one, one, one, one, one, 0, 0], "Đấm áp sát phải trúng mỗi quái trong vùng một lần: %s" % [plain])
	var wide := slash(stage, "a")
	check(wide == [one, one, one, one, one, one, one, 0], "Nhánh Xung kích: %s" % [wide])
	var focused := slash(stage, "b")
	check(focused == [roundi(full * 1.6), one, one, one, one, one, 0, 0], "Nhánh Tập trung: %s" % [focused])
	stage.free()
	rules.base["crit"] = crit
	var profile := Progress.new().profile
	for slot in range(1, 5):
		check(profile.energy_cost(slot, 10) == profile.energy_cost(slot) + 9, "CE kỹ năng %d ở cấp 10" % slot)
		near(profile.cooldown_for(slot, 10), profile.cooldowns[slot] * 0.82, "Hồi chiêu %d ở cấp 10" % slot)
	check(profile.energy_cost(0, 10) == 0, "Đòn thường không tốn CE")
	print("OK: area slash, both branches, skill rank energy and cooldown")

func click_at(stage: CampusGame, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.position = point * stage.hud.scale
	event.button_index = MOUSE_BUTTON_LEFT
	for state in [true, false]:
		event.pressed = state
		stage._unhandled_input(event)

func redraw(stage: CampusGame) -> void:
	stage.hud.queue_redraw()
	await process_frame
	await process_frame

# Duplicate pieces have IDs like jacket#1. Their menu once stopped drawing halfway.
func check_gear_menu() -> void:
	var stage: CampusGame = load("res://world/campus.tscn").instantiate()
	stage.save_path = test_dir + "/menu.cfg"
	root.add_child(stage)
	stage.set_physics_process(false)
	await process_frame
	var bag := stage.hud.bag
	var gear := stage.progress.gear
	raise(stage.progress, 2)
	for id in ["wraps", "jacket", "jacket", "gauntlets"]: grant(stage.progress, id)
	bag.toggle(bag.Filter.GEAR)
	click_at(stage, bag.cell(3).get_center())
	check(bag.selected == "jacket#1", "Chọn món trùng")
	await redraw(stage)
	check(bag.action().has_area() and bag.forge_button().has_area() and bag.salvage_button().has_area(), "Menu phải đủ ba nút")
	click_at(stage, bag.action().get_center())
	check(gear.equipped.get("body") == "jacket#1", "Mặc món trùng")
	for i in 2: click_at(stage, bag.salvage_button().get_center())
	check(gear.owned.size() == 5 and not bag.confirming_salvage, "Nút phân giải phải khóa khi đang mặc")
	await redraw(stage)
	click_at(stage, bag.action().get_center())
	click_at(stage, bag.salvage_button().get_center())
	check(bag.confirming_salvage and gear.owned.size() == 5, "Lần bấm đầu chỉ hỏi lại")
	await redraw(stage)
	click_at(stage, bag.origin() + Vector2(700, 640))
	check(not bag.confirming_salvage and not bag.pinned, "Bấm ra ngoài phải hủy")
	click_at(stage, bag.cell(3).get_center())
	for i in 2: click_at(stage, bag.salvage_button().get_center())
	check(gear.owned == ["wraps", "wraps#1", "jacket", "gauntlets"] and not bag.pinned, "Lần bấm thứ hai mới xóa")
	click_at(stage, bag.cell(3).get_center())
	await redraw(stage)
	check(not bag.action().has_area() and not bag.forge_button().has_area() and bag.salvage_button().has_area(), "Món chưa đủ cấp chỉ có nút phân giải")
	stage.free()
	print("OK: duplicate gear menu and two-step salvage")
