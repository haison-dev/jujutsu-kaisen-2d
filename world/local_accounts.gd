extends RefCounted

const ROUNDS := 600000
const PROFILE := preload("res://world/campus_combat.tres")
const WRITE_ERROR := "Không thể lưu hồ sơ trên máy này."
const BAD_LOGIN := "Tài khoản hoặc mật khẩu chưa đúng."
var nickname := ""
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
	save_path = ""
	nickname = ""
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
		if _account.has_section("character"):
			if _account.get_value("character","class_id","") != String(PROFILE.class_id):
				return "Lớp nhân vật chưa được hỗ trợ."
			nickname = _account.get_value("character", "name", "")
	_path = path
	save_path = prefix + "_hunt.cfg"
	return ""

# Development shortcut: opens the character played last without a password.
func open_recent() -> bool:
	if not DirAccess.dir_exists_absolute(_folder): return false
	var newest := -1
	for file in DirAccess.get_files_at(_folder):
		var prefix := _folder.path_join(file.get_basename())
		if file.get_extension() != "cfg" or file.get_basename().length() != 64: continue
		var candidate := ConfigFile.new()
		if candidate.load(prefix + ".cfg") != OK: continue
		if candidate.get_value("character", "class_id", "") != String(PROFILE.class_id): continue
		var played := int(FileAccess.get_modified_time(prefix + "_hunt.cfg")) if FileAccess.file_exists(prefix + "_hunt.cfg") else 0
		if played <= newest: continue
		newest = played
		_account = candidate
		_path = prefix + ".cfg"
		save_path = prefix + "_hunt.cfg"
		nickname = candidate.get_value("character", "name", "")
	return not nickname.is_empty()

func create_character(display_name: String) -> String:
	if _path.is_empty() or not nickname.is_empty(): return "Hãy đăng nhập tài khoản chưa có nhân vật."
	var chosen := display_name.strip_edges()
	if chosen.length() < 2 or chosen.length() > 16 or not chosen.replace(" ", "_").is_valid_unicode_identifier():
		return "Tên cần 2–16 ký tự, gồm chữ, số, dấu cách hoặc _."
	_account.set_value("character", "name", chosen)
	_account.set_value("character", "class_id", String(PROFILE.class_id))
	var temp := _path + ".tmp"
	if _account.save(temp) != OK or DirAccess.rename_absolute(temp, _path) != OK: return WRITE_ERROR
	nickname = chosen
	return ""
