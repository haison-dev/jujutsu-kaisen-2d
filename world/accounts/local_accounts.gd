extends RefCounted

const ROUNDS := 600000
const TestCharacters := preload("res://world/accounts/test_characters.gd")
const Classes := preload("res://characters/character_classes.gd")
const MAX_CHARACTERS := 4
# One section and one save per slot. The first slot keeps the names used when an account had one character.
const SECTIONS := ["character", "character_2", "character_3", "character_4"]
const SAVES := ["_hunt.cfg", "_hunt_2.cfg", "_hunt_3.cfg", "_hunt_4.cfg"]
const WRITE_ERROR := "Không thể lưu hồ sơ trên máy này."
const BAD_LOGIN := "Tài khoản hoặc mật khẩu chưa đúng."
const BAD_CLASS := "Lớp nhân vật chưa được hỗ trợ."
const RETIRED_CLASS := &"guardian"
const RETIRED_SLOT := "Lớp này đã ngừng hỗ trợ. Tệp lưu vẫn được giữ."
# Slot, name, class_id, level and save_path of every character, in slot order.
var characters: Array[Dictionary] = []
# The selected character, or -1 and empty strings.
var slot := -1
var nickname := ""
var class_id := Classes.YUJI
var save_path := ""
var _folder: String
var _path := ""
var _account := ConfigFile.new()

func _init(folder := "user://accounts") -> void:
	_folder = folder

# PBKDF2-HMAC-SHA256, one 32-byte block (RFC 8018).
static func _derive(password: String, salt: PackedByteArray, rounds: int) -> PackedByteArray:
	var crypto := Crypto.new()
	var key := password.to_utf8_buffer()
	var block := crypto.hmac_digest(HashingContext.HASH_SHA256, key, salt + PackedByteArray([0,0,0,1]))
	var result := block.duplicate()
	for i in range(1, rounds):
		block = crypto.hmac_digest(HashingContext.HASH_SHA256, key, block)
		for offset in range(0, 32, 8):
			result.encode_u64(offset, result.decode_u64(offset) ^ block.decode_u64(offset))
	return result

func authenticate(username: String, password: String, register: bool) -> String:
	_path = ""
	characters.clear()
	_clear_selection()
	var login := username.strip_edges().to_lower()
	if login.length() < 3 or login.length() > 24 or not login.replace("-", "_").is_valid_ascii_identifier():
		return "Dùng 3–24 ký tự a–z, số, _ hoặc -. Bắt đầu bằng chữ."
	if password.length() < 8 or password.length() > 128 or password.strip_edges().is_empty():
		return "Mật khẩu cần từ 8 đến 128 ký tự."
	var prefix := _folder.path_join(login.sha256_text())
	var path := prefix + ".cfg"
	_account = ConfigFile.new()
	if register:
		if DirAccess.make_dir_recursive_absolute(_folder) != OK: return WRITE_ERROR
		if FileAccess.file_exists(path): return "Tài khoản này đã tồn tại."
		var salt := Crypto.new().generate_random_bytes(16)
		_account.set_value("auth", "salt", salt)
		_account.set_value("auth", "digest", _derive(password, salt, ROUNDS))
		if FileAccess.file_exists(path) or _account.save(path) != OK: return WRITE_ERROR
	else:
		if _account.load(path) != OK: return BAD_LOGIN
		var salt = _account.get_value("auth", "salt", null)
		var digest = _account.get_value("auth", "digest", null)
		if not salt is PackedByteArray or salt.size() != 16: return BAD_LOGIN
		if not digest is PackedByteArray or digest.size() != 32: return BAD_LOGIN
		if not Crypto.new().constant_time_compare(digest, _derive(password, salt, ROUNDS)): return BAD_LOGIN
	_path = path
	characters = _read_characters(_account, prefix)
	_select_recent()
	return ""

static func _read_characters(account: ConfigFile, prefix: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i in MAX_CHARACTERS:
		if not account.has_section(SECTIONS[i]): continue
		var path: String = prefix + SAVES[i]
		var save := ConfigFile.new()
		var level = save.get_value("hunt", "level", 1) if save.load(path) == OK else 1
		found.append({
			"slot": i, "name": str(account.get_value(SECTIONS[i], "name", "")),
			"class_id": StringName(str(account.get_value(SECTIONS[i], "class_id", ""))),
			"level": level if level is int else 1, "save_path": path,
		})
	return found

func _clear_selection() -> void:
	slot = -1
	nickname = ""
	class_id = Classes.YUJI
	save_path = ""

static func _last_played(character: Dictionary) -> int:
	return int(FileAccess.get_modified_time(character.save_path)) if FileAccess.file_exists(character.save_path) else 0

func _select_recent() -> void:
	_clear_selection()
	var newest := -1
	for character in characters:
		var played := _last_played(character)
		if played > newest and select_character(character.slot).is_empty(): newest = played

func select_character(index: int) -> String:
	for character in characters:
		if character.slot != index: continue
		if character.class_id == RETIRED_CLASS: return RETIRED_SLOT
		if not Classes.PROFILES.has(character.class_id): return BAD_CLASS
		slot = index
		nickname = character.name
		class_id = character.class_id
		save_path = character.save_path
		return ""
	return "Ô này chưa có nhân vật."

# Selects the ready-made character of a class. It takes no slot of the account.
func select_test_character(which: StringName) -> String:
	if _path.is_empty(): return "Hãy đăng nhập trước."
	return _select_test_character(_path.get_basename(), which)

func select_guest_test_character() -> String:
	if not TestCharacters.available(): return BAD_CLASS
	if DirAccess.make_dir_recursive_absolute(_folder) != OK: return WRITE_ERROR
	return _select_test_character(_folder.path_join("dev_guest"), Classes.YUJI)

func _select_test_character(prefix: String, which: StringName) -> String:
	if not TestCharacters.available() or not Classes.PROFILES.has(which): return BAD_CLASS
	var path := TestCharacters.path_for(prefix, which)
	if TestCharacters.prepare(path, which) != OK: return WRITE_ERROR
	slot = -1
	nickname = TestCharacters.title(which)
	class_id = which
	save_path = path
	return ""

# Account files are named after the hash of the login. Saves and settings add a suffix.
func _account_prefixes() -> Array[String]:
	var found: Array[String] = []
	if not DirAccess.dir_exists_absolute(_folder): return found
	for file in DirAccess.get_files_at(_folder):
		if file.get_extension() == "cfg" and file.get_basename().length() == 64:
			found.append(_folder.path_join(file.get_basename()))
	return found

# Development shortcut: opens the character played last without a password.
func open_recent() -> bool:
	_path = ""
	characters.clear()
	_clear_selection()
	var newest := -1
	for prefix in _account_prefixes():
		var candidate := ConfigFile.new()
		if candidate.load(prefix + ".cfg") != OK: continue
		var team := _read_characters(candidate, prefix)
		for character in team:
			var played := _last_played(character)
			if played <= newest or not Classes.PROFILES.has(character.class_id): continue
			newest = played
			_account = candidate
			_path = prefix + ".cfg"
			characters = team
			select_character(character.slot)
	return slot >= 0

# Names identify characters on this machine, so no other account may use the same one.
func _is_name_taken(name: String) -> bool:
	for prefix in _account_prefixes():
		var other := ConfigFile.new()
		if other.load(prefix + ".cfg") != OK: continue
		for section: String in SECTIONS:
			if str(other.get_value(section, "name", "")).to_lower() == name.to_lower(): return true
	return false

func create_character(display_name: String, new_class := Classes.YUJI) -> String:
	if _path.is_empty(): return "Hãy đăng nhập trước khi tạo nhân vật."
	var free := range(MAX_CHARACTERS).filter(func(i: int) -> bool: return not _account.has_section(SECTIONS[i]))
	if free.is_empty(): return "Mỗi tài khoản có tối đa %d nhân vật." % MAX_CHARACTERS
	if not Classes.PROFILES.has(new_class): return BAD_CLASS
	var chosen := " ".join(display_name.split(" ", false))
	if chosen.length() < 2 or chosen.length() > 16 or not chosen.replace(" ", "_").is_valid_unicode_identifier():
		return "Tên cần 2–16 ký tự, gồm chữ, số, dấu cách hoặc _."
	if _is_name_taken(chosen): return "Tên này đã có người dùng. Hãy chọn tên khác."
	var section: String = SECTIONS[free[0]]
	_account.set_value(section, "name", chosen)
	_account.set_value(section, "class_id", String(new_class))
	var temp := _path + ".tmp"
	if _account.save(temp) != OK or DirAccess.rename_absolute(temp, _path) != OK:
		_account.erase_section(section)
		return WRITE_ERROR
	characters = _read_characters(_account, _path.get_basename())
	return select_character(free[0])
