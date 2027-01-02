extends SceneTree

const HuntSave := preload("res://world/accounts/hunt_save.gd")
var folder := "user://entrance_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]

func _initialize() -> void:
	run.call_deferred()

func authenticate(boot) -> void:
	boot.submit.pressed.emit()
	while boot.worker.is_started():
		await process_frame

func check_layout(boot) -> void:
	var original: Vector2 = boot.size
	for viewport in [Vector2(1280, 720), Vector2(1024, 768), Vector2(2560, 1080)]:
		boot.size = viewport
		var bounds := Rect2(Vector2.ZERO, viewport).grow(1)
		var form: Control = boot.form
		assert(bounds.encloses(Rect2(form.position, Vector2(1920, 1080) * form.scale)))
		for card in boot.choices:
			assert(bounds.encloses(card.get_global_rect()))
		if boot.nickname: assert(not boot.nickname.get_rect().intersects(boot.submit.get_rect()))
		assert(bounds.encloses(boot.submit.get_global_rect()))
	boot.size = original

func check_auth_layout(boot) -> void:
	var original: Vector2 = boot.size
	for viewport: Vector2 in [Vector2(1920, 1080), Vector2(1280, 720), Vector2(1024, 768), Vector2(2560, 1080)]:
		boot.size = viewport
		var modal := boot.form.get_node("AuthModal") as Control
		var panel := modal.get_global_rect()
		assert(panel.get_center().distance_to(viewport / 2.0) <= 1.0)
		assert(Rect2(Vector2.ZERO, viewport).encloses(panel))
		for field: Control in [boot.username, boot.password, boot.submit]:
			assert(panel.encloses(field.get_global_rect()))
		if boot.page == boot.Page.REGISTER:
			assert(panel.encloses(boot.confirmation.get_global_rect()))
	boot.size = original

func check_guest_start(scene: PackedScene, account_save: String) -> void:
	if not OS.is_debug_build() or "--login" in OS.get_cmdline_user_args(): return
	var before := FileAccess.get_sha256(account_save)
	var fresh_folder := folder.path_join("guest_first_run")
	assert(not DirAccess.dir_exists_absolute(fresh_folder))
	for source: String in [fresh_folder, folder]:
		var boot = scene.instantiate()
		assert(boot.skip_login)
		boot.account = boot.Accounts.new(source)
		root.add_child(boot)
		current_scene = boot
		while is_instance_valid(boot) and boot.page == boot.Page.LOADING:
			await process_frame
		assert(current_scene is CampusGame)
		var stage: CampusGame = current_scene
		assert(stage.player_name == "Test Yuji" and stage.level == 80 and stage.dev_tester != null)
		assert(stage.save_path.get_base_dir() == source and stage.save_path != account_save)
		var open_panel := InputEventKey.new()
		open_panel.pressed = true
		open_panel.keycode = KEY_F10
		stage._input(open_panel)
		assert(stage.dev_tester.is_open() and stage.save.is_session_only)
		var guest_save := stage.save_path
		stage.free()
		assert(DirAccess.remove_absolute(guest_save) == OK)
		await process_frame
	assert(DirAccess.remove_absolute(fresh_folder) == OK)
	assert(FileAccess.get_sha256(account_save) == before)
	print("OK: default guest start with and without an existing account, F10 available and account save intact")

func login(boot, register: bool) -> void:
	while boot.page == boot.Page.LOADING: await process_frame
	assert(boot.page == boot.Page.LOGIN and boot.campus != null)
	if register:
		check_auth_layout(boot)
		boot.show_page(boot.Page.REGISTER)
		check_auth_layout(boot)
	boot.username.text = "campus_test"
	boot.password.text = "test-only-123"
	if register:
		boot.submit.pressed.emit()
		assert(not boot.message.text.is_empty() and not boot.worker.is_started())
		boot.confirmation.text = boot.password.text
		await authenticate(boot)
		assert(boot.page == boot.Page.LOGIN)
		assert(boot.username.text == "campus_test" and boot.password.text.is_empty())
		await authenticate(boot)
		assert(boot.page == boot.Page.LOGIN and not boot.message.text.is_empty())
		boot.password.text = "test-only-123"
	await authenticate(boot)
	assert(boot.page == boot.Page.CHARACTER and boot.choices.size() == 4)

func check_class_previews(boot) -> void:
	const Preview := preload("res://world/ui/character_preview.gd")
	assert(boot.choices.size() == 3)
	for index in [2, 1, 0]:
		boot.choices[index].pressed.emit()
		var rig: Node2D = boot.preview.rig
		assert(boot.preview.profession == index and rig.is_visible_in_tree())
		assert(boot.preview.get_child_count() == 1 and rig.position == boot.preview.FEET)
		match index:
			0: assert(rig is Preview.Yuji)
			1: assert(rig is Preview.Megumi)
			2: assert(rig is Preview.Fighter and rig.parts == Preview.NOBARA_PARTS)

# A slot whose save cannot be read stays closed, keeps its file and leaves the other slots usable.
func check_broken_save(scene: PackedScene, paths: Array) -> void:
	var original := FileAccess.get_file_as_bytes(paths[1])
	var future := ConfigFile.new()
	assert(future.load(paths[1]) == OK)
	future.set_value("campus_progress", "version", 999)
	var boot = scene.instantiate()
	boot.account = boot.Accounts.new(folder)
	set_meta("show_login", true)
	root.add_child(boot)
	current_scene = boot
	await login(boot, false)
	var zeros := PackedByteArray()
	zeros.resize(64)
	for content: PackedByteArray in [future.encode_to_text().to_utf8_buffer(), "[hunt\nlevel=".to_utf8_buffer(),
		PackedByteArray(), zeros, "[other]\nvalue=1\n".to_utf8_buffer()]:
		write_bytes(paths[1], content)
		boot.choices[1].pressed.emit()
		assert(boot.message.text.is_empty())
		# The engine reports unreadable text as an error, which is expected here.
		Engine.print_error_messages = false
		boot.submit.pressed.emit()
		Engine.print_error_messages = true
		assert(current_scene == boot and not boot.is_queued_for_deletion() and boot.page == boot.Page.CHARACTER)
		assert(boot.message.text == boot.BAD_SAVE and not boot.submit.disabled)
		assert(FileAccess.get_file_as_bytes(paths[1]) == content)
	boot.choices[0].pressed.emit()
	assert(boot.message.text.is_empty())
	boot.submit.pressed.emit()
	await process_frame
	var stage = current_scene
	stage.set_physics_process(false)
	assert(stage.player_name == "Ánh Dương" and stage.progress.yen == 57 and not stage.save_failed)
	stage.free()
	# The oldest saves hold nothing but this section, and a new character has no file yet.
	write_bytes(paths[1], "[hunt]\nlevel=7\n".to_utf8_buffer())
	var oldest := HuntSave.new(paths[1], &"summoner")
	assert(oldest.load_error == OK and oldest.progress.level == 7)
	assert(HuntSave.new(folder.path_join("not_written_yet.cfg")).load_error == OK)
	write_bytes(paths[1], original)

func write_bytes(path: String, content: PackedByteArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(content)
	file.close()

func run() -> void:
	var scene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var names := ["Ánh Dương", "Sương Mai", "Ban Trưa", "Hoàng Hôn"]
	var keys := [KEY_R, KEY_T, KEY_Y, KEY_U]
	var classes := [&"brawler", &"summoner", &"caster", &"brawler"]
	var paths := []
	for turn in 8:
		var i := turn % 4
		var boot = scene.instantiate()
		boot.account = boot.Accounts.new(folder)
		set_meta("show_login", true)
		root.add_child(boot)
		current_scene = boot
		assert(boot.page == boot.Page.LOADING)
		await login(boot, turn == 0)
		assert(boot.account.characters.size() == mini(turn, 4))
		check_layout(boot)
		if turn == 0:
			boot.form.get_child(1).pressed.emit()
			assert(boot.page == boot.Page.LOGIN and boot.password.text.is_empty())
			await login(boot, false)
		if turn < 4:
			var class_index := i % 3
			boot.choices[i].pressed.emit()
			assert(boot.page == boot.Page.CREATE)
			if turn == 0: check_class_previews(boot)
			check_layout(boot)
			boot.choices[class_index].pressed.emit()
			assert(boot.preview.profession == class_index)
			boot.nickname.text = "" if i == 0 else " ánh   Dương "
			boot.submit.pressed.emit()
			assert(not boot.message.text.is_empty() and boot.page == boot.Page.CREATE)
			boot.nickname.text = names[i]
		else:
			assert(not boot.account.create_character("Nhân vật năm").is_empty())
			boot.choices[i].pressed.emit()
			assert(boot.page == boot.Page.CHARACTER and boot.preview.profession == i % 3)
		boot.submit.pressed.emit()
		await process_frame
		var stage = current_scene
		stage.set_physics_process(false)
		assert(stage.player_name == names[i] and stage.save_path.begins_with(folder + "/"))
		var expected: StringName = classes[i]
		var key := InputEventKey.new()
		key.pressed = true
		key.keycode = KEY_F6
		stage._unhandled_input(key)
		assert(stage.class_id == expected and stage.progress.gear.class_id == expected)
		if turn < 4:
			assert(not stage.save_path in paths)
			paths.append(stage.save_path)
			assert(stage.progress.yen == 0 and stage.bindings.find_key(keys[i]) == -1)
			stage.progress.yen = 57 + i
			assert(stage.bindings.assign_key(0, keys[i]) == OK)
			stage.checkpoint()
			assert(not stage.save_failed)
		else:
			assert(stage.save_path == paths[i] and stage.progress.yen == 57 + i)
			assert(stage.bindings.find_key(keys[i]) == 0)
		if turn == 7:
			stage.hud.options.logout(stage)
			await scene_changed
			assert(current_scene.scene_file_path == scene.resource_path and not current_scene.skip_login)
			while current_scene.page == current_scene.Page.LOADING: await process_frame
			current_scene.free()
		else:
			stage.free()
		await process_frame
		if turn == 0: await check_guest_start(scene, paths[0])
	await check_broken_save(scene, paths)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("OK: login, roster, classes, four independent saves and bindings, broken save, F6 disabled, logout")
	quit()
