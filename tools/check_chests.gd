extends SceneTree

# godot --headless --audio-driver Dummy --script res://tools/check_chests.gd
const CAMPUS := preload("res://world/campus.tscn")
const Save := preload("res://world/accounts/hunt_save.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Chests := preload("res://world/equipment/chests.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")

class BrokenSave extends Save:
	func checkpoint() -> Error:
		return ERR_CANT_CREATE

var path := "user://chests_test_%d.cfg" % OS.get_process_id()
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, note: String) -> void:
	if condition: return
	failures += 1
	push_error("check_chests: " + note)

func state(progress: Save.Progress) -> Array:
	return [progress.yen, progress.inventory.duplicate(), progress.gear.owned.duplicate(), progress.gear.affixes.duplicate(true), progress.gear.bands.duplicate()]

# A save file keeps fewer digits and sorts the lines.
func same_affixes(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size(): return false
	for id: String in a:
		if not b.has(id) or a[id].size() != b[id].size(): return false
		for line: String in a[id]:
			if not b[id].has(line) or not is_equal_approx(a[id][line], b[id][line]): return false
	return true

func run() -> void:
	check(Chests.id_for(1) == "chest_1" and Chests.id_for(29) == "chest_2" and Chests.id_for(80) == "chest_8", "sai bậc rương")
	for wrong in ["chest_0", "chest_9", "chest_01", "gem/hp/1", ""]: check(Chests.rank_of(wrong) == 0, "nhận mã rương lạ " + wrong)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for class_id: StringName in [&"brawler", &"summoner", &"caster", &"guardian"]:
		DirAccess.remove_absolute(path)
		var save := Save.new(path, class_id)
		var progress := save.progress
		check(Chests.open(save, "chest_3", rng).is_empty() and progress.yen == 0, "mở rương chưa có")
		var pieces := 0
		for rank in range(1, Chests.RANKS + 1):
			var id := Chests.PREFIX + str(rank)
			progress.bag_upgrades = 40
			progress.inventory[id] = 40
			for i in 40:
				var yen := progress.yen
				var stones: int = progress.inventory.get(Economy.STONE, 0)
				var found := Chests.open(save, id, rng)
				check(not found.is_empty() and progress.yen == yen + found.yen and progress.inventory[Economy.STONE] == stones + found.items[Economy.STONE], id + " trả sai")
				for item: String in found.items: check(not item.begins_with("gem/") or Gear.GEMS.is_gem(item), "ngọc sai mã " + item)
				if found.gear.is_empty(): continue
				pieces += 1
				check(progress.gear.can_use(found.gear) and Gear.item(found.gear).tier in [3, 4], "trang bị sai lớp " + found.gear)
			check(not progress.inventory.has(id), id + " không bị trừ hết")
		check(pieces > 50 and pieces < 145, "%s nhận %d trang bị từ 320 rương" % [class_id, pieces])
		var again := Save.new(path, class_id)
		var before := state(progress)
		var after := state(again.progress)
		var reloaded := same_affixes(before.pop_at(3), after.pop_at(3)) and before == after
		check(again.load_error == OK and reloaded, "%s nạp lại khác lúc lưu" % class_id)
	DirAccess.remove_absolute(path)
	var broken := BrokenSave.new(path)
	broken.progress.inventory["chest_8"] = 1
	for i in 40:
		var before := state(broken.progress)
		check(Chests.open(broken, "chest_8", rng).is_empty() and state(broken.progress) == before, "lưu lỗi mà không hoàn lại")
	# Two free slots are not enough for a gem, a piece, stones and shards, minus the slot of the chest.
	var full := Save.new(path)
	full.progress.inventory["chest_1"] = 1
	var filler := 0
	while full.progress.used_slots < full.progress.bag_capacity - 2:
		full.progress.inventory["filler_%d" % filler] = 1
		filler += 1
	check(Chests.blocked(full.progress, "chest_1") == "Cần trống thêm 1 ô", "đếm sai ô trống: " + Chests.blocked(full.progress, "chest_1"))
	check(Chests.open(full, "chest_1", rng).is_empty() and full.progress.inventory["chest_1"] == 1, "mở khi túi đầy")
	full.progress.inventory.erase("filler_0")
	check(not Chests.open(full, "chest_1", rng).is_empty() and full.progress.used_slots <= full.progress.bag_capacity, "không mở được khi vừa đủ ô")
	DirAccess.remove_absolute(path)
	if failures == 0: print("OK: chests of every rank and class, bag space, failed saves and reloading")
	quit(1 if failures > 0 else 0)
