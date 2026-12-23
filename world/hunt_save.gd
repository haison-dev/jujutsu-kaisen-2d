extends RefCounted

const Progress := preload("res://world/hunt_progress.gd")
const VERSION := 1
const SECTION := "campus_progress"

var progress := Progress.new()
var _config := ConfigFile.new()
var _path: String
var load_error := OK


func _init(path: String) -> void:
	_path = ProjectSettings.globalize_path(path)
	if not progress.story.valid() or not progress.quests.valid() or not Progress.GROWTH.validation_error().is_empty():
		load_error = ERR_INVALID_DATA
		return
	if not FileAccess.file_exists(_path):
		return
	load_error = _config.load(_path)
	if load_error != OK:
		return
	var loaded := Progress.new()
	if not _decode(loaded):
		load_error = ERR_INVALID_DATA
		return
	progress = loaded

func _decode(loaded: Progress) -> bool:
	var level = _config.get_value("hunt", "level", 1)
	var armor = _config.get_value("hunt", "armor", 0)
	if armor is String and armor.is_valid_int():
		armor = int(armor)
	if not (level is int or level is float) or not (armor is int or armor is float or armor is bool):
		return false
	if not is_finite(float(level)) or level < 1 or level > 0x7fffffff:
		return false
	loaded.level = int(level)
	loaded.armor = int(armor)
	# Old characters get credit for previous level-ups. Persist the total so
	# tuning the reward later only affects future level-ups.
	loaded.earned_points = (loaded.level - 1) * Progress.GROWTH.points_per_level
	if not _config.has_section(SECTION):
		return true
	if _config.get_value(SECTION, "version", -1) != VERSION:
		return false
	if _config.get_value(SECTION, "class_id", "") != String(Progress.CLASS_PROFILE.class_id):
		return false
	var step = _config.get_value(SECTION, "gojo_training", -1)
	var done = _config.get_value(SECTION, "bamboo_forest", -1)
	var exp = _config.get_value(SECTION, "exp", -1)
	var cents = _config.get_value(SECTION, "exp_cents", 0)
	if not cents is int or cents < 0 or cents >= 100: return false
	loaded.exp_cents = cents
	var yen = _config.get_value(SECTION, "yen", 0)
	if not yen is int or yen < 0:
		return false
	loaded.yen = yen
	var upgrades = _config.get_value(SECTION, "bag_upgrades", 0)
	if not upgrades is int or upgrades < 0 or upgrades > Progress.MAX_UPGRADES:
		return false
	loaded.bag_upgrades = upgrades
	var items = _config.get_value(SECTION, "inventory", -1)
	if not step is int or step not in Progress.Tutorial.Progress.values():
		return false
	if not done is bool or (done and step != Progress.Tutorial.Progress.COMPLETE):
		return false
	# The previous format used a flat 100 EXP. Validate against the original
	# threshold before applying any new tuning to carried-over EXP.
	var old_goal = _config.get_value(SECTION, "exp_required", 100)
	if not old_goal is int or old_goal <= 0 or old_goal > maxi(0x7fffffff, loaded.exp_required):
		return false
	if not exp is int or exp < 0 or exp >= old_goal or not items is Dictionary:
		return false
	if _config.has_section_key(SECTION, "potential"):
		var data = _config.get_value(SECTION, "potential")
		if not data is Dictionary or not data.get("earned") is int or not data.get("allocated") is Dictionary:
			return false
		if data.earned < loaded.level - 1 or data.earned > (loaded.level - 1) * Progress.GROWTH.MAX_POINTS_PER_LEVEL:
			return false
		if not Progress.valid_points(data.allocated, data.earned):
			return false
		loaded.earned_points = data.earned
		loaded.allocated.assign(data.allocated)
	for id in items:
		if not id is String or id.is_empty() or not items[id] is int or items[id] <= 0:
			return false
		loaded.inventory[id] = items[id]
	loaded.tutorial.progress = step
	loaded.forest_complete = done
	# The former shrine chapter is independent of the anime storyline.
	if _config.has_section_key(SECTION, "main_story"):
		if not loaded.story.restore(_config.get_value(SECTION, "main_story"), step == Progress.Tutorial.Progress.COMPLETE):
			return false
	if not loaded.quests.restore(_config.get_value(SECTION, "shrine_quests", {}), done):
		return false
	loaded.restore_exp(exp)
	if not loaded.lessons.restore(_config.get_value(SECTION, "lessons", [])):
		return false
	if not loaded.tools.restore(_config.get_value(SECTION, "imprint", ""), _config.get_value(SECTION, "imprint_until", 0)):
		return false
	var hidden = _config.get_value(SECTION, "hidden_cosmetics", [])
	if hidden is Array:
		for slot in loaded.collection.ENTRIES:
			if slot in hidden: loaded.collection.hidden.append(slot)
	if _config.has_section_key(SECTION, "gear") or _config.has_section_key(SECTION, "equipped") or _config.has_section_key(SECTION, "gear_levels"):
		return loaded.gear.restore(_config.get_value(SECTION, "gear", -1),
			_config.get_value(SECTION, "equipped", -1), _config.get_value(SECTION, "gear_levels", {}))
	return true

func checkpoint() -> Error:
	if load_error != OK:
		return load_error
	_config.set_value("hunt", "level", progress.level)
	_config.set_value(SECTION, "version", VERSION)
	_config.set_value(SECTION, "class_id", String(Progress.CLASS_PROFILE.class_id))
	_config.set_value(SECTION, "gojo_training", progress.tutorial.progress)
	_config.set_value(SECTION, "bamboo_forest", progress.forest_complete)
	_config.set_value(SECTION, "shrine_quests", progress.quests.counts)
	_config.set_value(SECTION, "main_story", progress.story.snapshot())
	_config.set_value(SECTION, "exp", progress.exp)
	_config.set_value(SECTION, "exp_cents", progress.exp_cents)
	_config.set_value(SECTION, "exp_required", progress.exp_required)
	_config.set_value(SECTION, "potential", {"earned": progress.earned_points, "allocated": progress.allocated})
	_config.set_value(SECTION, "yen", progress.yen)
	_config.set_value(SECTION, "bag_upgrades", progress.bag_upgrades)
	_config.set_value(SECTION, "inventory", progress.inventory)
	_config.set_value(SECTION, "lessons", progress.lessons.learned)
	_config.set_value(SECTION, "imprint", progress.tools.active)
	_config.set_value(SECTION, "imprint_until", progress.tools.expires)
	_config.set_value(SECTION, "gear", progress.gear.owned)
	_config.set_value(SECTION, "equipped", progress.gear.equipped)
	_config.set_value(SECTION, "gear_levels", progress.gear.levels)
	_config.set_value(SECTION, "hidden_cosmetics", progress.collection.hidden)
	var temporary := _path + ".tmp"
	var result := _config.save(temporary)
	if result != OK:
		return result
	return DirAccess.rename_absolute(temporary, _path)
