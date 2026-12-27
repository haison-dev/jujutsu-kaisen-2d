extends SceneTree

# Run on the source tree, where .gdignore also protects the originals from export.
const Catalog := preload("res://world/zones/catalog.gd")
const Zone := preload("res://world/zones/zone.gd")
const Classes := preload("res://characters/character_classes.gd")
const ZONES := "res://world/zones"
const HEROES := "res://characters"
const CAMPUS := "res://world/campus.tscn"
var failures := 0

func _initialize() -> void:
	_check_root("res://world", ["campus.gd", "campus.tscn"])
	_check_root(HEROES, ["character_classes.gd", "sprite_atlas.gd"])
	_check_root(ZONES, ["zone.gd", "gate.gd", "catalog.gd", "zone_transition.gd", "campus_grade.gdshader"])
	_check_zones()
	_check_classes()
	if failures == 0:
		print("OK: zone folders, local art, encounters, class profiles and project entry points")
	quit(int(failures > 0))

func _require(condition: bool, path: String, hint: String) -> void:
	if condition: return
	failures += 1
	push_error("%s: %s" % [path, hint])

func _check_root(folder: String, shared: Array[String]) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() in ["uid", "import", "md"] or file in shared: continue
		_require(false, folder.path_join(file), "Chuyển tệp vào thư mục khu, nhân vật hoặc chức năng sở hữu.")

func _check_zones() -> void:
	var zones := Catalog.load_zones()
	var error := Catalog.validation_error(zones)
	_require(error.is_empty(), ZONES.path_join("catalog.gd"), error)
	if not error.is_empty(): return
	var registered: Array[String] = []
	for zone: Zone in zones:
		var folder := zone.resource_path.get_base_dir()
		registered.append(folder)
		_require(folder.get_base_dir() == ZONES and zone.resource_path.get_file() == "zone.tres",
				zone.resource_path, "Dùng world/zones/<khu>/zone.tres.")
		_require(zone.background.resource_path == folder.path_join("background.png"),
				zone.resource_path, "Đặt background.png trong thư mục của khu.")
		if zone.encounter:
			_require(zone.encounter.resource_path == folder.path_join("encounter.tres"),
					zone.resource_path, "Đặt encounter.tres trong thư mục của khu.")
		var expected := Color.WHITE
		match folder.get_file():
			"island": expected = Color(0.78, 0.80, 0.83)
			"port", "lagoon", "bridge_town", "stream": expected = Color(0.90, 0.90, 0.91)
		_require(zone.background_tint.is_equal_approx(expected), zone.resource_path, "Kiểm tra lại background_tint.")
	for name in DirAccess.get_directories_at(ZONES):
		var folder := ZONES.path_join(name)
		if DirAccess.get_files_at(folder).is_empty(): continue
		_require(folder in registered, folder, "Đăng ký zone.tres trong catalog.gd, giữ nguyên các mã cũ.")

func _check_classes() -> void:
	_require(ResourceLoader.exists(CAMPUS), CAMPUS, "Thiếu cảnh chính.")
	var entry := String(ProjectSettings.get_setting("application/run/main_scene"))
	_require(ResourceLoader.exists(entry), entry, "Sửa run/main_scene trong project.godot.")
	var folders: Array[String] = []
	for id: StringName in Classes.PROFILES:
		var path: String = Classes.PROFILES[id]
		var folder := path.get_base_dir()
		_require(folder.get_base_dir() == HEROES and path.get_file() == "combat.tres" and folder not in folders,
				path, "Mỗi lớp cần characters/<tên>/combat.tres riêng.")
		folders.append(folder)
		var profile := Classes.profile(id)
		_require(profile != null and profile.class_id == id, path, "Giữ class_id khớp mã lưu của lớp.")
	for name in DirAccess.get_directories_at(HEROES):
		var folder := HEROES.path_join(name)
		if not DirAccess.dir_exists_absolute(folder.path_join("source")): continue
		_require(FileAccess.file_exists(folder.path_join("source/.gdignore")), folder, "Đặt .gdignore trong source để bỏ qua tranh gốc.")
