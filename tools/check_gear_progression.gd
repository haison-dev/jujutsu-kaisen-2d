extends SceneTree

# godot --headless --script res://tools/check_gear_progression.gd
# Loading the campus before the scripts it shares lets Godot free them all on exit.
const CAMPUS := preload("res://world/campus.tscn")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const Affixes := Gear.AFFIXES
const Gems := Gear.GEMS
const CLASSES: Array[StringName] = [&"brawler", &"summoner"]
const BANDS := [1, 10, 20, 30, 40, 50, 60, 70, 80]
# Auto at level 60 for Yuji and Megumi. Nobara and Panda use estimated shares.
const CURSE_SHARE := {&"brawler": 0.2, &"summoner": 0.5, &"caster": 0.8, &"guardian": 0.2}
# A usual upgrade for each rarity.
const UPGRADES := [0, 2, 4, 7, 10, 15]
const SETS := 60
# Three gems of a type count, so each half of the set uses six distinct types.
const GEM_TYPES := ["physical_attack", "curse_attack", "crit", "crit_damage", "attack_speed", "mob_damage", "penetration", "hp", "guard", "leech", "dodge", "cooldown"]

var test_dir := "user://gear_progression_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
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
		push_error("check_gear_progression: " + note)
	return condition

func run() -> void:
	started = true
	DirAccess.make_dir_absolute(test_dir)
	for step: Callable in [check_pieces, check_lines, check_sources, check_drops, check_sockets, check_rollback, check_saves, check_profit, check_power, check_rings, check_shop_power]:
		var before := failures
		step.call()
		if failures == before: print("OK  ", step.get_method())
	finished = true
	finish()

func finish() -> void:
	finished = true
	for file in DirAccess.get_files_at(test_dir): DirAccess.remove_absolute(test_dir + "/" + file)
	DirAccess.remove_absolute(test_dir)
	quit(1 if failures > 0 else 0)

func new_save(file: String, class_id := CLASSES[0], level := 80) -> HuntSave:
	var save := HuntSave.new(test_dir + "/" + file, class_id)
	check(save.load_error == OK, "Không mở được save " + file)
	save.progress.level = level
	save.progress.earned_points = (level - 1) * save.progress.GROWTH.points_per_level
	return save

func random(value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = value
	return rng

func give(gear: Gear, id: String, level: int, rng: RandomNumberGenerator) -> String:
	var row := Gear.item(id)
	return gear.grant(id, level, Affixes.roll(row.slot, row.tier, rng, "", 0.0, Affixes.band_for(level)))

# Everything that drilling, gems and salvage may change.
func state(progress: HuntSave.Progress) -> Array:
	var gear := progress.gear
	var lines := {}
	for id in gear.affixes:
		lines[id] = {}
		for stat in gear.affixes[id]: lines[id][stat] = "%.5f" % gear.affixes[id][stat]
	return [progress.yen, progress.inventory.duplicate(), gear.owned.duplicate(), gear.equipped.duplicate(), gear.levels.duplicate(),
		lines, gear.locks.duplicate(), gear.bands.duplicate(), gear.sockets.duplicate(true), gear.drilled.duplicate()]

func check_pieces() -> void:
	check(Affixes.valid(Gear.SLOTS.keys(), Gear.RARITIES.size()) and Gems.valid(), "Bảng dữ liệu không hợp lệ")
	check(Gems.MAX_SOCKETS == 6 and Gems.drill_chances[0] == 100, "Sáu lỗ, lỗ đầu chắc chắn thành công")
	var rng := random(1)
	for class_id in CLASSES:
		for slot: String in Gear.SLOTS:
			for tier in Gear.RARITIES.size():
				var id := Gear.piece_for(slot, tier, class_id, rng)
				var note := "%s %s bậc %d: " % [class_id, slot, tier]
				if not check(Gear.valid_id(id), note + "thiếu món"): continue
				var row := Gear.item(id)
				check(row.slot == slot and row.tier == tier and Gear.supports(id, class_id) and Gear.rarity(id) == Gear.RARITIES[tier], note + "sai món " + id)
				check(row.name == Gear.ITEMS[Gear.template(id)].name, note + "sai tên")
				check(Gear.valid_id(id + "#1") and Gear.item(id + "#1") == row, note + "bản sao")
	for id: String in Gear.ITEMS:
		check(Gear.valid_id(id) and Gear.with_tier(id, Gear.ITEMS[id].tier) == id, "Mã cũ phải giữ nguyên: " + id)
	for id: String in ["jacket@1", "jacket@6", "jacket@-1", "jacket@x", "jacket@", "jacket@03", "jacket@3@4", "jacket@3#0", "jacket@3#01", "jacket@3#1#2", "jacket#1@3", "lạ@3", ""]:
		check(not Gear.valid_id(id), "Phải từ chối mã '%s'" % id)
	check(Gear.ITEMS.jacket.tier == 1, "Bảng gốc không được đổi")

func check_lines() -> void:
	var rng := random(2)
	for slot: String in Gear.SLOTS:
		for tier in Gear.RARITIES.size():
			var allowed := Affixes.lines_for(slot, tier)
			var seen := {}
			var note := "%s bậc %d: " % [slot, tier]
			for band: int in BANDS:
				for i in 40:
					var lines := Affixes.roll(slot, tier, rng, "", 0.0, band)
					check(lines.size() == Affixes.lines_per_rarity[tier] and Affixes.valid_lines(lines, slot, tier, 0), note + "dòng không hợp lệ")
					for stat in lines:
						seen[stat] = true
						var limits := Affixes.line_range(stat, tier, band)
						check(stat in allowed and lines[stat] >= limits.x - 0.00001 and lines[stat] <= limits.y + 0.00001, note + "%s ngoài khoảng" % stat)
			if tier > 0: check(seen.size() == allowed.size(), note + "có dòng không bao giờ ra")
			if tier > 0: check(allowed.size() >= Affixes.lines_for(slot, tier - 1).size(), note + "phẩm cao phải có nhiều loại dòng hơn")
	for stat: String in Affixes.maximums:
		check(Gear.STAT_NAMES.has(stat), "Thiếu tên dòng " + stat)
		for tier in range(1, Gear.RARITIES.size()):
			var above := Affixes.line_range(stat, tier, 80)
			var below := Affixes.line_range(stat, tier - 1, 80)
			check(above.x + above.y >= below.x + below.y, "%s: bậc %d yếu hơn bậc dưới" % [stat, tier])
			check(Affixes.line_range(stat, tier, 1).y < above.y, "%s bậc %d: cấp nguồn cao phải cho dòng lớn hơn" % [stat, tier])
	# Lines that an older version could roll.
	var old := {"hp": 0.0765, "curse_guard": 0.12, "crit_damage": 0.1275, "accuracy": 0.05}
	check(Affixes.valid_lines(old, "head", 5, 0), "Thần thoại 4 dòng cũ phải hợp lệ")
	check(Affixes.valid_lines({"accuracy": 0.03}, "head", 1, 0), "Dòng cũ của phẩm thấp phải hợp lệ")
	var extra := old.duplicate()
	extra.merge({"physical_guard": 0.12, "control_resist": 0.12})
	check(not Affixes.valid_lines(extra, "head", 5, 0), "Phải từ chối 6 dòng")
	check(not Affixes.valid_lines({"hp": 0.2}, "head", 1, 0) and not Affixes.valid_lines({"leech": 0.004}, "head", 1, 0) \
		and not Affixes.valid_lines({"hp": 0.0001}, "head", 1, 0) and not Affixes.valid_lines({}, "head", 1, 0), "Phải từ chối dòng sai")

# Main stats grow with the source level, the rarity and the upgrade, and never fall below the former formula.
func check_sources() -> void:
	for stat: String in Affixes.primary_base:
		for tier in Gear.RARITIES.size():
			for level in [0, 7, 15]:
				var last := 0.0
				for band: int in BANDS:
					var value := Affixes.primary(stat, tier, band, level)
					var former: float = (Affixes.primary_base[stat] + tier * Affixes.primary_per_rarity[stat] + level * Affixes.primary_per_upgrade[stat]) * (1.0 + float(band - 1) / 10.0 * 0.18)
					check(value > last and value >= former - 0.001, "%s bậc %d cấp nguồn %d" % [stat, tier, band])
					if tier > 0: check(value > Affixes.primary(stat, tier - 1, band, level), "%s bậc %d phải hơn bậc dưới" % [stat, tier])
					last = value

func check_drops() -> void:
	var economy := Economy.new()
	economy.rng.seed = 3
	var none: Array[String] = []
	for class_id in CLASSES:
		var gear := Gear.new(class_id)
		for rank: String in Economy.GEAR_RATES:
			var counts := {}
			var slots := {}
			for roll in range(1, 1001):
				var id := economy.gear_drop(gear, none, rank, roll)
				if id.is_empty(): continue
				check(Gear.valid_id(id) and Gear.supports(id, class_id), "Rơi món sai " + id)
				var row := Gear.item(id)
				counts[row.tier] = counts.get(row.tier, 0) + 1
				slots[row.slot] = true
			check(counts == Economy.GEAR_RATES[rank], "%s %s: sai tỉ lệ %s" % [class_id, rank, counts])
			if rank != "wound": check(slots.size() == Gear.SLOTS.size(), "%s %s: thiếu ô trang bị" % [class_id, rank])
		# A kind on the ground is skipped until every slot is taken.
		var reserved: Array[String] = []
		for i in Gear.SLOTS.size():
			var id := economy.gear_drop(gear, reserved, "boss", 1)
			check(not id.is_empty() and id not in reserved, "Rơi trùng món đang nằm đất")
			reserved.append(id)
	# Loot keeps the source level of the map, and picking it up keeps the rarity.
	for level: int in [1, 25, 80]:
		var gear := Gear.new(CLASSES[0])
		for i in 300:
			var items := economy.roll_loot(gear, none, true, true, false, level)
			for id: String in items:
				if not Gear.is_gear(id): continue
				var got := gear.grant(id, items[id].level, items[id].lines)
				if check(not got.is_empty(), "Không nhặt được " + id):
					check(Gear.rarity(got) == Gear.rarity(id) and gear.bands[got] == Affixes.band_for(level), "Sai phẩm hoặc cấp nguồn " + got)

func check_sockets() -> void:
	var economy := Economy.new()
	var rng := random(4)
	for class_id in CLASSES:
		var save := new_save("sockets_%s.cfg" % class_id, class_id)
		var progress := save.progress
		var gear := progress.gear
		var types := Gems.types.keys()
		for tier in Gear.RARITIES.size():
			for level: int in [1, 40, 80]:
				var id := give(gear, Gear.piece_for("ring", tier, class_id, rng), level, rng)
				var free: int = Gear.RARITIES[tier].sockets
				var limit: int = Gear.socket_limit(id)
				var note := "%s bậc %d cấp %d: " % [class_id, tier, level]
				check(gear.socket_count(id) == free and limit == 6, note + "số lỗ ban đầu và giới hạn")
				var last := 0
				while gear.can_drill(id):
					var count := gear.socket_count(id)
					var price := gear.drill_price(id)
					check(price > last, note + "lỗ sau phải đắt hơn")
					last = price
					check(not gear.can_socket(id, count, Gems.make_id("crit", 1)), note + "khảm được vào lỗ chưa mở")
					progress.yen = price - 1
					var before := state(progress)
					check(economy.drill_socket(save, id) == ERR_CANT_ACQUIRE_RESOURCE and state(progress) == before, note + "thiếu Yên phải từ chối")
					var chance := gear.drill_chance(id)
					check(chance == Gems.drill_chances[count], note + "tỉ lệ phải tính cả lỗ mở sẵn")
					if count > 0:
						check(chance < Gems.drill_chances[count - 1], note + "lỗ sau khó hơn")
						progress.yen = price + 7
						var expected := state(progress)
						expected[0] = 7
						check(economy.drill_socket(save, id, chance + 1) == FAILED and state(progress) == expected, note + "trượt chỉ trừ phí")
					progress.yen = price + 7
					if not check(economy.drill_socket(save, id, chance) == OK and progress.yen == 7 and gear.socket_count(id) == count + 1, note + "đục sát ngưỡng và trừ đúng giá"): break
				check(gear.socket_count(id) == limit and gear.drill_chance(id) == 0, note + "phải đạt trần")
				progress.yen = 1 << 40
				var full := state(progress)
				check(economy.drill_socket(save, id) == ERR_UNAVAILABLE and state(progress) == full, note + "vượt trần phải từ chối")
				for slot in limit:
					var gem: String = Gems.make_id(types[slot], 1)
					progress.inventory[gem] = 1
					check(economy.socket_gem(save, id, slot, gem) == OK, note + "khảm lỗ %d" % slot)
				check(not gear.can_socket(id, limit, Gems.make_id(types[limit], 1)), note + "khảm quá trần")
				var loaded := HuntSave.new(save._path, class_id)
				check(loaded.load_error == OK and state(loaded.progress) == state(progress), note + "nạp lại khác")
		var kept := state(progress)
		check(economy.drill_socket(save, "jacket@3") == ERR_UNAVAILABLE and economy.drill_socket(save, "lạ") == ERR_UNAVAILABLE and state(progress) == kept, "Món không có phải từ chối")

func check_rollback() -> void:
	var economy := Economy.new()
	var save := HuntSave.new(test_dir + "/missing/blocked.cfg")
	var progress := save.progress
	var gear := progress.gear
	var id := give(gear, "gauntlets", 60, random(5))
	progress.yen = 10000000
	for holes in 2:
		if holes > 0: gear.drilled[id] = holes
		var before := state(progress)
		for roll in [1, 100]:
			check(economy.drill_socket(save, id, roll) == ERR_CANT_CREATE and state(progress) == before, "Đục lưu lỗi phải hoàn tác (đã đục %d)" % holes)
	var gem: String = Gems.make_id("crit", 1)
	progress.inventory[gem] = 1
	var before := state(progress)
	check(economy.socket_gem(save, id, 1, gem) == ERR_CANT_CREATE and state(progress) == before, "Khảm lỗ đã đục lưu lỗi phải hoàn tác")
	check(economy.salvage(save, id) == Economy.SAVE_ERROR and state(progress) == before, "Phân giải lưu lỗi phải giữ lỗ")

func check_saves() -> void:
	var economy := Economy.new()
	for class_id in CLASSES:
		var path := test_dir + "/old_%s.cfg" % class_id
		var save := new_save("old_%s.cfg" % class_id, class_id)
		var progress := save.progress
		var gear := progress.gear
		# Pieces, lines and gems as the former version stored them.
		for row: Array in [["headband", 1, {}], ["jacket", 30, {"hp": 0.054}], ["amulet", 40, {"cooldown": 0.05, "crit_damage": 0.09}],
				["tengu", 50, {"hp": 0.09, "accuracy": 0.05, "crit_damage": 0.15}],
				["mantle", 60, {"hp": 0.09, "regen": 0.003, "physical_guard": 0.12, "curse_guard": 0.12}],
				["ruby_ring" if class_id == CLASSES[0] else "moon_ring", 80, {"crit": 0.03, "leech": 0.008, "hp": 0.0765, "cooldown": 0.05}]]:
			var id := gear.grant(row[0], row[1], row[2])
			check(id == row[0], "Đồ cũ phải hợp lệ: " + row[0])
			gear.equipped[Gear.item(id).slot] = id
			for slot in Gear.rarity(id).sockets: gear.sockets[id] = gear.sockets.get(id, {}).merged({slot: Gems.make_id(Gems.types.keys()[slot], 10)})
		check(save.checkpoint() == OK, "Ghi save")
		var file := ConfigFile.new()
		check(file.load(path) == OK, "Đọc tệp save")
		file.erase_section_key(HuntSave.SECTION, "gear_drilled")
		check(file.save(path) == OK, "Ghi tệp save cũ")
		var loaded := HuntSave.new(path, class_id)
		if not check(loaded.load_error == OK, "Không nạp được save cũ"): continue
		check(state(loaded.progress) == state(progress), "Save cũ phải giữ nguyên đồ, ngọc và ô")
		var ring: String = loaded.progress.gear.equipped.ring
		loaded.progress.yen = loaded.progress.gear.drill_price(ring)
		var miss := state(loaded.progress)
		miss[0] = 0
		check(economy.drill_socket(loaded, ring, 100) == FAILED, "Trượt trên đồ cũ có ngọc")
		var missed := HuntSave.new(path, class_id)
		check(missed.load_error == OK and state(missed.progress) == miss, "Nạp lại sau khi trượt phải giữ lỗ, ngọc và trừ phí")
		loaded.progress.yen = loaded.progress.gear.drill_price(ring)
		check(economy.drill_socket(loaded, ring, 1) == OK, "Đục thêm lỗ trên đồ cũ")
		var again := HuntSave.new(path, class_id)
		check(again.load_error == OK and state(again.progress) == state(loaded.progress), "Nạp lại sau khi đục đồ cũ")
		# Damaged entries are refused as a whole.
		for data: Variant in [{"headband": 7}, {"headband": 0}, {"headband": -1}, {"headband": 1.0}, {"gauntlets#9": 1}, {ring: 7 - Gear.rarity(ring).sockets}, [], "x"]:
			file.load(path)
			file.set_value(HuntSave.SECTION, "gear_drilled", data)
			file.save(test_dir + "/bad.cfg")
			check(HuntSave.new(test_dir + "/bad.cfg", class_id).load_error == ERR_INVALID_DATA, "Phải từ chối lỗ sai: %s" % [data])

# Buying, drilling, upgrading and salvaging must always end with less Yen.
func check_profit() -> void:
	var economy := Economy.new()
	var shard: int = Economy.CATALOG[Economy.SHARD].sell
	for id: String in Gear.ShopSets.pieces:
		check(Affixes.salvage_amount(Gear.item(id).tier) * shard < Economy.shop_price(id), "Mua rồi phân giải có lời: " + id)
	var rng := random(6)
	for tier in Gear.RARITIES.size():
		var save := new_save("profit_%d.cfg" % tier)
		var progress := save.progress
		var id := give(progress.gear, Gear.piece_for("body", tier, CLASSES[0], rng), 80, rng)
		progress.yen = 1000000
		while progress.gear.can_drill(id):
			if not check(economy.drill_socket(save, id, 1) == OK, "Đục"): break
		var paid := 1000000 - progress.yen
		check(id not in progress.gear.salvage_candidates(5), "Phân giải hàng loạt phải bỏ qua món đã đục")
		check(not economy.salvage(save, id).is_empty() and id not in progress.gear.owned and not progress.gear.drilled.has(id), "Phân giải phải xóa lỗ")
		var shards: int = progress.inventory.get(Economy.SHARD, 0)
		check(shards == Affixes.salvage_amount(tier) and shards * shard < paid, "Đục rồi phân giải có lời ở bậc %d" % tier)
		check(progress.yen == 1000000 - paid, "Phí đục không được hoàn")
		# A piece granted again under the same ID starts without the drilled sockets.
		var again := give(progress.gear, Gear.with_tier(Gear.template(id), tier), 80, rng)
		check(again == id and progress.gear.socket_count(again) == Gear.RARITIES[tier].sockets, "Món mới trùng mã không được thừa lỗ")
		check(Affixes.reroll_price(tier, false).x > 0 and Affixes.reroll_price(tier, false).y > 0, "Tẩy dòng phải tốn")

# Expected damage and endurance of Auto against an even curse, without the randomness of a fight.
func power(progress: HuntSave.Progress) -> Vector2:
	var builds := progress.BUILDS
	var guard := builds.guard_fraction(builds.rating(progress.level) * 0.55, progress.level, progress.stat("penetration"))
	var attack := lerpf(progress.stat("physical_attack"), progress.stat("curse_attack"), CURSE_SHARE[progress.gear.class_id])
	var damage := attack * (1.0 - guard) * (1.0 + progress.stat("crit") * (progress.stat("crit_damage") - 1.0)) \
		* progress.stat("attack_speed") * (1.0 + progress.stat("mob_damage"))
	var taken := 1.0 - builds.guard_fraction((progress.stat("physical_guard") + progress.stat("curse_guard")) * 0.5, progress.level)
	return Vector2(damage, progress.max_life / (taken * (1.0 - progress.stat("dodge"))))

func farm_build(class_id: StringName, level: int) -> HuntSave.Progress:
	var progress := HuntSave.Progress.new(class_id)
	progress.level = level
	progress.earned_points = (level - 1) * progress.GROWTH.points_per_level
	progress.allocated.assign(progress.BUILDS.suggested_points(String(class_id), "farm", progress.earned_points, {}))
	return progress

func wear(gear: Gear, id: String, upgrade: int, rng: RandomNumberGenerator) -> void:
	for threshold in Affixes.boost_levels:
		if threshold <= upgrade: Affixes.boost(gear.affixes[id], threshold, rng)
	gear.levels[id] = upgrade
	gear.equipped[Gear.item(id).slot] = id

func average_set(class_id: StringName, level: int, tier: int, source := 0, gems := 0, upgrade := -1) -> Vector2:
	var total := Vector2.ZERO
	var rng := random(level * 100 + tier)
	for i in SETS:
		var progress := farm_build(class_id, level)
		if tier >= 0:
			for slot: String in Gear.SLOTS:
				var id := give(progress.gear, Gear.piece_for(slot, tier, class_id, rng), source if source > 0 else level, rng)
				wear(progress.gear, id, UPGRADES[tier] if upgrade < 0 else upgrade, rng)
				var row := {}
				if gems > 0:
					var offset := Gems.MAX_SOCKETS if progress.gear.sockets.size() >= 3 else 0
					for hole in Gear.socket_limit(id): row[hole] = Gems.make_id(GEM_TYPES[hole + offset], gems)
					progress.gear.drilled[id] = Gear.socket_limit(id) - Gear.rarity(id).sockets
					progress.gear.sockets[id] = row
		total += power(progress)
	return total / SETS

func check_rings() -> void:
	for class_id: StringName in Gear.ShopSets.NAMES:
		var gear := Gear.new(class_id)
		var physical := class_id in [&"brawler", &"guardian"]
		var stat := "physical_attack" if physical else "curse_attack"
		check(gear.primary_stat("jade_ring") == "curse_attack", "Nhẫn cũ phẩm Hiếm phải giữ nguyên")
		for id: String in ["jade_ring@3", "jade_ring@4#1", "ruby_ring" if physical else "moon_ring"]:
			check(gear.primary_stat(id) == stat, "%s sai loại công của %s" % [class_id, id])
			gear.equipped["ring"] = id
			check(gear.main_bonus(stat) == gear.primary_at(id, 0), "%s không nhận công từ %s" % [class_id, id])

# Same build, level and enhancement, no rerolls or gems. Compare all six slots together.
func check_shop_power() -> void:
	var tier: int = Economy.GEAR_RATES.boss.keys().min()
	for class_id: StringName in Gear.ShopSets.NAMES:
		for band: int in BANDS:
			var level := maxi(band, Gear.RARITIES[tier].required_level)
			for upgrade: int in [0, Gear.RULES.MAX_LEVEL]:
				var progress := farm_build(class_id, level)
				var rng := random(level * 100 + upgrade)
				for id in Gear.ShopSets.stock(class_id, band):
					var piece := progress.gear.grant(id, band, Gear.item(id).lines)
					wear(progress.gear, piece, upgrade, rng)
				var boss := average_set(class_id, level, tier, 0, 0, upgrade)
				var ratio := power(progress) / boss
				var note := "%s cấp %d +%d: cửa hàng / boss %.3f công, %.3f thủ" % [class_id, level, upgrade, ratio.x, ratio.y]
				check(ratio.x < 1.0 and ratio.y < 1.0, note)

func check_power() -> void:
	for level: int in [10, 20, 30, 40, 50, 60, 70, 80]:
		var gains := {}
		for class_id in CLASSES:
			var bare := average_set(class_id, level, -1)
			var last := Vector2.ONE
			var row: Array[Vector2] = []
			for tier in Gear.RARITIES.size():
				var gain := average_set(class_id, level, tier) / bare
				row.append(gain)
				check(gain.x > last.x * 1.02 and gain.y > last.y * 1.02, "%s cấp %d: bậc %d phải mạnh hơn rõ" % [class_id, level, tier])
				last = gain
			gains[class_id] = row
			print("POWER  %-8s cấp %2d  %s" % [class_id, level, "  ".join(row.map(func(gain: Vector2) -> String: return "×%.2f/×%.2f" % [gain.x, gain.y]))])
			check(row[3].x > 1.25 and row[3].x < 1.9 and row[5].x > 1.6 and row[5].x < 2.8, "%s cấp %d: sức mạnh ngoài khoảng dự kiến" % [class_id, level])
			check(row[3].y > 1.15 and row[5].y < 3.1, "%s cấp %d: sức chịu đòn ngoài khoảng dự kiến" % [class_id, level])
			# The same rarity from ten levels earlier is weaker, but still worth wearing.
			if level > 10:
				var older := average_set(class_id, level, 3, level - 10) / bare
				check(older.x < row[3].x and older.y < row[3].y and older.x > 1.15, "%s cấp %d: đồ cấp nguồn thấp hơn phải yếu hơn" % [class_id, level])
			# Every socket open and filled with the best gems: the most that gear can ever give.
			if level == 80:
				var most := average_set(class_id, level, 5, 0, Gems.maximum_level) / bare
				print("POWER  %-8s cấp %2d  Thần thoại đủ lỗ, ngọc cấp %d: ×%.2f/×%.2f" % [class_id, level, Gems.maximum_level, most.x, most.y])
				check(most.x > row[5].x * 1.1 and most.x < row[5].x * 2.0, "%s: ngọc cấp cao nhất ngoài khoảng dự kiến" % class_id)
		for tier in Gear.RARITIES.size():
			var ratio: float = gains[CLASSES[1]][tier].x / gains[CLASSES[0]][tier].x
			check(ratio > 0.85 and ratio < 1.2, "Cấp %d bậc %d: hai lớp hưởng lợi lệch %.2f" % [level, tier, ratio])
