extends RefCounted

# Eight skill slots, two item slots and their keys. Each character has its own set,
# stored next to the game options.
const Economy := preload("res://world/equipment/hunt_economy.gd")
const Settings := preload("res://world/settings/game_settings.gd")
const SKILL_SLOTS := 8
const OLD_SLOTS := 4
const RITUAL_SKILL := 7
const DOMAIN_SKILL := 8
const ITEM_SLOTS := 2
const DEFAULT_SKILLS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const DEFAULT_ITEMS: Array[String] = [Economy.HP, Economy.CE]
const DEFAULT_KEYS: Array[int] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_H, KEY_G]
const PANEL_KEYS := [KEY_B, KEY_C, KEY_K]
# Letters and digits that already do something else.
const RESERVED := {
	KEY_W: "Di chuyển", KEY_A: "Di chuyển", KEY_S: "Di chuyển", KEY_D: "Di chuyển",
	KEY_B: "Túi đồ", KEY_C: "Nhân vật", KEY_K: "Kỹ năng",
	KEY_I: "Túi đồ", KEY_M: "Bản đồ", KEY_Q: "Tự đánh",
}

var _skills := DEFAULT_SKILLS.duplicate()
var _items := DEFAULT_ITEMS.duplicate()
# Skill slots come first, then item slots.
var _keys := DEFAULT_KEYS.duplicate()
var _settings: Settings
var _available: Array[int] = []

# Damaged or outdated entries fall back to their defaults one list at a time.
func setup(settings: Settings, slots: Array[StringName] = [], book: Dictionary = {}) -> void:
	_settings = settings
	_available.clear()
	for id in range(1, mini(slots.size(), SKILL_SLOTS + 1)):
		if book.has(String(slots[id])): _available.append(id)
	var saved := settings.read_section("bindings")
	var skills: Variant = saved.get("skills")
	if skills is Array and skills.size() == OLD_SLOTS:
		skills = skills + DEFAULT_SKILLS.slice(OLD_SLOTS)
	_skills.assign(_restore(skills, DEFAULT_SKILLS, _is_skill))
	_items.assign(_restore(saved.get("items"), DEFAULT_ITEMS, is_item))
	_keys.assign(_restore_keys(saved.get("keys")))

func is_skill_available(id: int) -> bool:
	return id in _available

# Older characters may have put skills or items on the new panel keys.
func _restore_keys(saved: Variant) -> Array:
	if not saved is Array or saved.size() not in [OLD_SLOTS + ITEM_SLOTS, DEFAULT_KEYS.size()]: return DEFAULT_KEYS
	var keys: Array = saved.duplicate()
	for i in keys.size():
		if (not is_bindable_key(keys[i]) and not PANEL_KEYS.has(keys[i])) or keys.find(keys[i]) != i:
			return DEFAULT_KEYS
	if keys.size() == OLD_SLOTS + ITEM_SLOTS:
		for i in range(OLD_SLOTS, SKILL_SLOTS):
			keys.insert(i, DEFAULT_KEYS[i] if DEFAULT_KEYS[i] not in keys else KEY_NONE)
	for i in keys.size():
		if keys[i] != KEY_NONE and not PANEL_KEYS.has(keys[i]): continue
		var preferred := KEY_G if i >= SKILL_SLOTS and item(i - SKILL_SLOTS) == Economy.CE else DEFAULT_KEYS[i]
		if preferred not in keys:
			keys[i] = preferred
			continue
		for spare in [KEY_R, KEY_T, KEY_Y, KEY_U, KEY_J, KEY_L, KEY_N, KEY_V, KEY_X, KEY_Z]:
			if spare not in keys:
				keys[i] = spare
				break
	return keys

# Slot 0 is the basic attack and never changes.
func skill(slot: int) -> int:
	return 0 if slot == 0 else _skills[slot - 1]

func item(index: int) -> String:
	return _items[index]

func label(index: int) -> String:
	return OS.get_keycode_string(_keys[index])

func skill_label(id: int) -> String:
	return label(_skills.find(id))

# Index of the slot that uses this key, or -1.
func find_key(keycode: int) -> int:
	return _keys.find(keycode)

func assign_skill(slot: int, id: int) -> Error:
	if slot < 1 or slot > SKILL_SLOTS or not _is_skill(id): return ERR_INVALID_PARAMETER
	return _assign(_skills, slot - 1, id)

func assign_item(index: int, id: String) -> Error:
	if index < 0 or index >= ITEM_SLOTS or not is_item(id): return ERR_INVALID_PARAMETER
	return _assign(_items, index, id)

func assign_key(index: int, keycode: int) -> Error:
	if index < 0 or index >= _keys.size(): return ERR_INVALID_PARAMETER
	if RESERVED.has(keycode): return ERR_ALREADY_IN_USE
	if not is_bindable_key(keycode): return ERR_INVALID_PARAMETER
	return _assign(_keys, index, keycode)

# If another slot already holds the value, the two slots trade places.
func _assign(slots: Array, index: int, value: Variant) -> Error:
	if slots[index] == value: return OK
	var before := slots.duplicate()
	var other := slots.find(value)
	if other >= 0: slots[other] = slots[index]
	slots[index] = value
	var result := _settings.write_section("bindings", {"skills": _skills, "items": _items, "keys": _keys})
	if result != OK: slots.assign(before)
	return result

static func _is_skill(id: Variant) -> bool:
	return id is int and id >= 1 and id <= SKILL_SLOTS

static func is_item(id: Variant) -> bool:
	return id is String and (id in Economy.POTIONS or Economy.Tools.CATALOG.has(id))

static func is_bindable_key(keycode: Variant) -> bool:
	return keycode is int and not RESERVED.has(keycode) \
		and ((keycode >= KEY_A and keycode <= KEY_Z) or (keycode >= KEY_0 and keycode <= KEY_9))

static func _restore(saved: Variant, defaults: Array, accepts: Callable) -> Array:
	if not saved is Array or saved.size() != defaults.size(): return defaults
	for i in saved.size():
		if not accepts.call(saved[i]) or saved.find(saved[i]) != i: return defaults
	return saved
