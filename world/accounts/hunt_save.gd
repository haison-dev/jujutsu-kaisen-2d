extends RefCounted

const Progress := preload("res://world/progression/hunt_progress.gd")
const Gear := preload("res://world/equipment/hunt_equipment.gd")
const VERSION := 6
const SOCKET_VERSION := 5
const AFFIX_VERSION := 4
const BUILD_VERSION := 3
const LARGE_EXP_VERSION := 2
const LEGACY_EXP_VERSION := 1
const SECTION := "campus_progress"

var progress: Progress
var tactics_seen := false
var _config := ConfigFile.new()
var _path: String
var _retired_gear: Array[String] = []
var load_error := OK
var is_session_only := false


# A save belongs to the class that created it. Opening it as another class fails and leaves the file alone.
func _init(path: String, class_id := Progress.Classes.YUJI) -> void:
	if not Progress.Classes.PROFILES.has(class_id):
		load_error = ERR_UNAVAILABLE
		return
	progress = Progress.new(class_id)
	_path = ProjectSettings.globalize_path(path)
	if not progress.story.valid() or not progress.quests.valid() or not progress.s05.valid() or not Progress.BUILDS.validation_error().is_empty() \
		or not Progress.GROWTH.validation_error(progress.lessons.book.keys() + [progress.lessons.basic.bar]).is_empty() \
		or not Gear.AFFIXES.valid(Gear.SLOTS.keys(), Gear.RARITIES.size()) or not Gear.GEMS.valid():
		load_error = ERR_INVALID_DATA
		return
	if not FileAccess.file_exists(_path):
		return
	load_error = _config.load(_path)
	if load_error != OK:
		return
	var loaded := Progress.new(class_id)
	# Every save has this section. A file without it is damaged, not new.
	if not _config.has_section("hunt") or not _decode(loaded):
		load_error = ERR_INVALID_DATA
		return
	progress = loaded
	tactics_seen = _config.get_value(SECTION, "tactics_seen", false) == true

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
		return loaded.lessons.restore([], loaded.level, loaded.lesson_step)
	var version = _config.get_value(SECTION, "version", -1)
	if not version is int or version < LEGACY_EXP_VERSION or version > VERSION:
		return false
	if _config.get_value(SECTION, "class_id", "") != String(loaded.profile.class_id):
		return false
	var step = _config.get_value(SECTION, "gojo_training", -1)
	var done = _config.get_value(SECTION, "bamboo_forest", -1)
	var exp = _config.get_value(SECTION, "exp", -1)
	var cents = _config.get_value(SECTION, "exp_cents", 0)
	if not cents is int or cents < 0 or cents >= 100: return false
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
	if not exp is int or exp < 0 or not items is Dictionary or not _restore_experience(loaded, exp, cents, version):
		return false
	for id in items:
		if not id is String or id.is_empty() or not items[id] is int or items[id] <= 0:
			return false
		if id.begins_with(loaded.gear.GEMS.PREFIX) and not loaded.gear.GEMS.is_gem(id): return false
		loaded.inventory[id] = items[id]
	loaded.tutorial.progress = step
	loaded.forest_complete = done
	# The former shrine chapter is independent of the anime storyline.
	if _config.has_section_key(SECTION, "main_story"):
		if not loaded.story.restore(_config.get_value(SECTION, "main_story"), step == Progress.Tutorial.Progress.COMPLETE):
			return false
	# Saves from before S05 have no entry and start with the offer.
	if _config.has_section_key(SECTION, "s05") and not loaded.s05.restore(_config.get_value(SECTION, "s05"), loaded.s05_available()):
		return false
	if not loaded.sync_s05(): return false
	if _config.has_section_key(SECTION, "sukuna") and not loaded.sukuna.restore(_config.get_value(SECTION, "sukuna")):
		return false
	# Saves from before the dungeons have no entry and start with every run.
	if _config.has_section_key(SECTION, "dungeons") and not loaded.dungeon_log.restore(_config.get_value(SECTION, "dungeons")):
		return false
	# Saves from before the player domain have no entry and start without shards.
	if _config.has_section_key(SECTION, "domain") and not loaded.domain.restore(_config.get_value(SECTION, "domain")):
		return false
	# Saves from before the activities have no entry and start with every run and no records.
	if _config.has_section_key(SECTION, "activities") and not loaded.activity_log.restore(_config.get_value(SECTION, "activities")):
		return false
	if not loaded.quests.restore(_config.get_value(SECTION, "shrine_quests", {}), done):
		return false
	if not loaded.lessons.restore(_config.get_value(SECTION, "lessons", []), loaded.level, loaded.lesson_step):
		return false
	if _config.has_section_key(SECTION, "potential") \
		and not loaded.restore_potential(_config.get_value(SECTION, "potential"), version < BUILD_VERSION):
		return false
	if not loaded.tools.restore(_config.get_value(SECTION, "imprint", ""), _config.get_value(SECTION, "imprint_until", 0)):
		return false
	var hidden = _config.get_value(SECTION, "hidden_cosmetics", [])
	if hidden is Array:
		for slot in loaded.collection.ENTRIES:
			if slot in hidden: loaded.collection.hidden.append(slot)
	# Saves from before the wardrobe have no entry and own nothing yet.
	if _config.has_section_key(SECTION, "wardrobe") and not loaded.wardrobe.restore(loaded, _config.get_value(SECTION, "wardrobe")):
		return false
	if not _restore_gear(loaded.gear, version): return false
	# Award level-ups only after restoring the points from disk.
	if not loaded.at_level_cap and loaded.exp >= loaded.exp_required:
		loaded.restore_exp(loaded.exp)
	return true

func _restore_gear(gear: Gear, version: int) -> bool:
	if _config.has_section_key(SECTION, "gear") or _config.has_section_key(SECTION, "equipped") or _config.has_section_key(SECTION, "gear_levels"):
		var saved = _config.get_value(SECTION, "gear", -1)
		if not saved is Array: return false
		for id in saved:
			if id is String and _is_retired_gear(id) and id not in _retired_gear: _retired_gear.append(id)
		var active: Array = saved.filter(func(id: Variant) -> bool: return id not in _retired_gear)
		if not gear.restore(active, _gear_data("equipped", -1, true), _gear_data("gear_levels", {})): return false
		if version < AFFIX_VERSION:
			gear.migrate_affixes(hash(_path))
		elif not gear.restore_affixes(_gear_data("gear_affixes"), _gear_data("gear_locks"), _gear_data("gear_bands")):
			return false
	# Saves from before drilling and sockets have no entry.
	if not gear.restore_drilled(_gear_data("gear_drilled", {})): return false
	return version < SOCKET_VERSION or gear.restore_sockets(_gear_data("gear_sockets", {}))

static func _is_retired_gear(id: String) -> bool:
	var base := Gear.template(id)
	if base == "guardian_armor": return true
	if not base.begins_with("shop_guardian_"): return false
	var parts := base.split("_")
	return parts.size() == 4 and parts[2].is_valid_int() and int(parts[2]) in Gear.ShopSets.bands and parts[3] in Gear.ShopSets.SLOTS

func _gear_data(key: String, fallback: Variant = null, indexed_by_slot := false) -> Variant:
	if not _config.has_section_key(SECTION, key): return fallback
	var saved = _config.get_value(SECTION, key)
	if _retired_gear.is_empty() or not saved is Dictionary: return saved
	var active: Dictionary = saved.duplicate()
	for id in saved:
		if (saved[id] if indexed_by_slot else id) in _retired_gear: active.erase(id)
	return active

func _store_gear_data(key: String, active: Dictionary) -> void:
	if _retired_gear.is_empty():
		_config.set_value(SECTION, key, active)
		return
	# Keep retired pieces and their sockets in the file, outside the active bag.
	var snapshot := {}
	snapshot.merge(active)
	var previous = _config.get_value(SECTION, key, {})
	if previous is Dictionary:
		for id in _retired_gear:
			if previous.has(id): snapshot[id] = previous[id]
	_config.set_value(SECTION, key, snapshot)

func _restore_experience(loaded: Progress, exp: int, cents: int, version: int) -> bool:
	var goal := loaded.exp_required
	if version >= LARGE_EXP_VERSION:
		var saved_goal = _config.get_value(SECTION, "exp_required", goal)
		if not saved_goal is int or saved_goal < 0: return false
		if goal == 0: return exp == 0 and cents == 0 and saved_goal == 0
		if exp >= saved_goal: return false
		loaded.exp = exp
		loaded.exp_cents = cents
		return true
	# Saves written before growth tiers used a flat 100 EXP per level.
	var old_goal = _config.get_value(SECTION, "exp_required", 100)
	if not old_goal is int or old_goal <= 0 or exp >= old_goal: return false
	if goal == 0: return true
	var scaled: float = (exp + cents / 100.0) / old_goal * goal
	var whole := int(scaled)
	var fraction := roundi((scaled - whole) * 100.0)
	if fraction == 100:
		whole += 1
		fraction = 0
	# A nearly full legacy bar must keep its level when rounded to hundredths.
	loaded.exp = mini(whole, goal - 1)
	loaded.exp_cents = 99 if whole >= goal else fraction
	return true

func checkpoint() -> Error:
	if load_error != OK:
		return load_error
	if is_session_only:
		return OK
	_config.set_value("hunt", "level", progress.level)
	_config.set_value(SECTION, "version", VERSION)
	_config.set_value(SECTION, "tactics_seen", tactics_seen)
	_config.set_value(SECTION, "class_id", String(progress.profile.class_id))
	_config.set_value(SECTION, "gojo_training", progress.tutorial.progress)
	_config.set_value(SECTION, "bamboo_forest", progress.forest_complete)
	_config.set_value(SECTION, "shrine_quests", progress.quests.counts)
	_config.set_value(SECTION, "main_story", progress.story.snapshot())
	_config.set_value(SECTION, "s05", progress.s05.snapshot())
	_config.set_value(SECTION, "sukuna", progress.sukuna.snapshot())
	_config.set_value(SECTION, "dungeons", progress.dungeon_log.snapshot())
	_config.set_value(SECTION, "domain", progress.domain.snapshot())
	_config.set_value(SECTION, "activities", progress.activity_log.snapshot())
	_config.set_value(SECTION, "exp", progress.exp)
	_config.set_value(SECTION, "exp_cents", progress.exp_cents)
	_config.set_value(SECTION, "exp_required", progress.exp_required)
	_config.set_value(SECTION, "potential", progress.potential_snapshot())
	_config.set_value(SECTION, "yen", progress.yen)
	_config.set_value(SECTION, "bag_upgrades", progress.bag_upgrades)
	_config.set_value(SECTION, "inventory", progress.inventory)
	_config.set_value(SECTION, "lessons", progress.lessons.snapshot())
	_config.set_value(SECTION, "imprint", progress.tools.active)
	_config.set_value(SECTION, "imprint_until", progress.tools.expires)
	_config.set_value(SECTION, "gear", progress.gear.owned + _retired_gear)
	_config.set_value(SECTION, "equipped", progress.gear.equipped)
	_store_gear_data("gear_levels", progress.gear.levels)
	_store_gear_data("gear_affixes", progress.gear.affixes)
	_store_gear_data("gear_locks", progress.gear.locks)
	_store_gear_data("gear_bands", progress.gear.bands)
	_store_gear_data("gear_sockets", progress.gear.sockets)
	_store_gear_data("gear_drilled", progress.gear.drilled)
	_config.set_value(SECTION, "hidden_cosmetics", progress.collection.hidden)
	_config.set_value(SECTION, "wardrobe", progress.wardrobe.snapshot())
	var temporary := _path + ".tmp"
	var result := _config.save(temporary)
	if result != OK:
		return result
	return DirAccess.rename_absolute(temporary, _path)
