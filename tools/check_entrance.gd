extends SceneTree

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

# Development runs open the last played character. Without one, login still appears.
func check_skip_login(scene: PackedScene) -> void:
	var idle := ConfigFile.new()
	for file in DirAccess.get_files_at(folder):
		if file.get_basename().length() == 64: idle.load(folder.path_join(file))
	idle.set_value("character", "name", "Chưa chơi")
	assert(idle.save(folder.path_join("never_played".sha256_text() + ".cfg")) == OK)
	for source in [folder, folder + "/missing"]:
		var boot = scene.instantiate()
		assert(not boot.skip_login)
		boot.skip_login = true
		boot.account = boot.Accounts.new(source)
		root.add_child(boot)
		current_scene = boot
		while is_instance_valid(boot) and boot.page == boot.Page.LOADING:
			await process_frame
		if source == folder:
			var stage = current_scene
			assert(stage.player_name == "Ánh Dương" and stage.progress.yen == 57)
			stage.free()
		else:
			assert(boot.page == boot.Page.LOGIN and boot.account.save_path.is_empty())
			boot.free()
		await process_frame

func login(boot, register: bool) -> void:
	while boot.page == boot.Page.LOADING: await process_frame
	assert(boot.page == boot.Page.LOGIN and boot.campus != null)
	if register: boot.show_page(boot.Page.REGISTER)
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
	assert(boot.choices.size() == 4)
	for index in [2, 3, 1, 0]:
		boot.choices[index].pressed.emit()
		var rig: Node2D = boot.preview.rig
		assert(boot.preview.profession == index and rig.is_visible_in_tree())
		assert(boot.preview.get_child_count() == 1 and rig.position == boot.preview.FEET)
		match index:
			0: assert(rig is Preview.Yuji)
			1: assert(rig is Preview.Megumi)
			2: assert(rig is Preview.Fighter and rig.parts == Preview.NOBARA_PARTS)
			3: assert(rig is Preview.Fighter and rig.parts == Preview.PANDA_PARTS)

func run() -> void:
	var scene = load(ProjectSettings.get_setting("application/run/main_scene"))
	var names := ["Ánh Dương", "Sương Mai", "Ban Trưa", "Hoàng Hôn"]
	var keys := [KEY_R, KEY_T, KEY_Y, KEY_U]
	var paths := []
	for turn in 8:
		var i := turn % 4
		var boot = scene.instantiate()
		boot.account = boot.Accounts.new(folder)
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
			boot.choices[i].pressed.emit()
			assert(boot.page == boot.Page.CREATE)
			if turn == 0: check_class_previews(boot)
			check_layout(boot)
			boot.choices[i].pressed.emit()
			assert(boot.preview.profession == i)
			boot.nickname.text = "" if i == 0 else " ánh   Dương "
			boot.submit.pressed.emit()
			assert(not boot.message.text.is_empty() and boot.page == boot.Page.CREATE)
			boot.nickname.text = names[i]
		else:
			assert(not boot.account.create_character("Nhân vật năm").is_empty())
			boot.choices[i].pressed.emit()
			assert(boot.page == boot.Page.CHARACTER and boot.preview.profession == i)
		boot.submit.pressed.emit()
		await process_frame
		var stage = current_scene
		stage.set_physics_process(false)
		assert(stage.player_name == names[i] and stage.save_path.begins_with(folder + "/"))
		var expected: StringName = [&"brawler", &"summoner", &"caster", &"guardian"][i]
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
		if turn == 0: await check_skip_login(scene)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("OK: login, roster, classes, four independent saves and bindings, F6 disabled, logout")
	quit()
