extends RefCounted

# Ready-made characters for trying every skill while the game is in development, one per class.
# Each has its own save beside the account, so the characters of the player are never touched.
const Classes := preload("res://characters/character_classes.gd")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const Progress := preload("res://world/progression/hunt_progress.gd")
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const CLASSES: Array[StringName] = [Classes.YUJI, Classes.MEGUMI, Classes.NOBARA]
const LEVEL := Progress.GROWTH.MAX_LEVEL
const YEN := 5000000
const SUPPLIES := 99
const ENHANCEMENT := 8
const BAG_UPGRADES := 10

# Exported release builds never offer them.
static func available() -> bool:
	return OS.is_debug_build()

static func title(class_id: StringName) -> String:
	return "Test " + String(Classes.NAMES[class_id]).get_slice(" ", 0)

static func path_for(prefix: String, class_id: StringName) -> String:
	return "%s_test_%s.cfg" % [prefix, class_id]

# Fills up whatever is missing, so skills added later are open in an older test save as well.
static func prepare(path: String, class_id: StringName) -> Error:
	if not Classes.PROFILES.has(class_id): return ERR_UNAVAILABLE
	var save := HuntSave.new(path, class_id)
	if save.load_error != OK:
		# Nothing of value is lost: this file is rebuilt from nothing.
		if DirAccess.remove_absolute(path) != OK: return ERR_FILE_CANT_WRITE
		save = HuntSave.new(path, class_id)
	var progress := save.progress
	progress.level = LEVEL
	progress.exp = 0
	progress.exp_cents = 0
	progress.earned_points = maxi(progress.earned_points, (LEVEL - 1) * Progress.GROWTH.points_per_level)
	progress.bag_upgrades = maxi(progress.bag_upgrades, BAG_UPGRADES)
	progress.yen = maxi(progress.yen, YEN)
	for id: String in [Economy.HP, Economy.CE, Economy.REVIVE, Economy.STONE]:
		progress.inventory[id] = maxi(progress.inventory.get(id, 0), SUPPLIES)
	_finish_story(progress)
	_learn_everything(progress)
	_dress(progress)
	return save.checkpoint()

# Every chapter is over, so every region is open and the domain can be used.
static func _finish_story(progress: Progress) -> void:
	progress.tutorial.progress = Progress.Tutorial.Progress.COMPLETE
	progress.forest_complete = true
	progress.s05.restore({"step": progress.s05.Step.COMPLETE, "clues": progress.s05.ALL_CLUES, "identified": true}, true)
	progress.story.chapter = progress.story.chapters.size() - 1
	progress.story.step = progress.story.Step.COMPLETE
	progress.domain.unlocked = true
	progress.domain.shards = 0

static func _learn_everything(progress: Progress) -> void:
	var lessons := progress.lessons
	lessons.reached_level = LEVEL
	for id: String in lessons.book: lessons.levels[id] = lessons.MAX_LEVEL
	lessons.mastery.clear()
	lessons.basic_level = lessons.MAX_LEVEL
	lessons.basic_points = 0

# The shop set of the last band. A character that already has it keeps what it wears.
static func _dress(progress: Progress) -> void:
	var gear := progress.gear
	if progress.allocated.is_empty():
		progress.allocated.assign(progress.BUILDS.suggested_points(String(gear.class_id), "farm", progress.earned_points, {}))
	var band: int = Gear.ShopSets.bands[0]
	for start: int in Gear.ShopSets.bands:
		if start <= LEVEL: band = start
	var stock: Array = Gear.ShopSets.stock(gear.class_id, band)
	if stock.any(func(id: String) -> bool: return id in gear.owned): return
	var rng := RandomNumberGenerator.new()
	for id: String in stock:
		var row := Gear.item(id)
		var piece := gear.grant(id, band, row.lines)
		if piece.is_empty(): continue
		for step in range(1, ENHANCEMENT + 1): Gear.AFFIXES.boost(gear.affixes[piece], step, rng)
		gear.levels[piece] = ENHANCEMENT
		gear.equipped[row.slot] = piece
