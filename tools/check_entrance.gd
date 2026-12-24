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
		assert(not boot.nickname.get_rect().intersects(boot.submit.get_rect()))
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

func run() -> void:
	var scene = load(ProjectSettings.get_setting("application/run/main_scene"))
	for register in [true, false]:
		var boot = scene.instantiate()
		boot.account = boot.Accounts.new(folder)
		root.add_child(boot)
		current_scene = boot
		assert(boot.page == boot.Page.LOADING)
		while boot.page == boot.Page.LOADING:
			await process_frame
		assert(boot.page == boot.Page.LOGIN and boot.campus != null)
		if register: boot.show_page(boot.Page.REGISTER)
		boot.username.text = "campus_test"
		boot.password.text = "test-only-123"
		if register:
			boot.submit.pressed.emit()
			assert(not boot.message.text.is_empty() and not boot.worker.is_started())
			boot.confirmation.text = boot.password.text
		await authenticate(boot)
		if register:
			assert(boot.page == boot.Page.LOGIN)
			assert(boot.username.text == "campus_test" and boot.password.text.is_empty())
			await authenticate(boot)
			assert(boot.page == boot.Page.LOGIN and not boot.message.text.is_empty())
			boot.password.text = "test-only-123"
			await authenticate(boot)
		assert(boot.page == boot.Page.CHARACTER)
		await process_frame
		if register:
			check_layout(boot)
			var back := boot.form.get_child(1) as Button
			back.pressed.emit()
			assert(boot.page == boot.Page.LOGIN and boot.password.text.is_empty())
			boot.username.text = "campus_test"
			boot.password.text = "test-only-123"
			await authenticate(boot)
			assert(boot.page == boot.Page.CHARACTER)
			boot.submit.pressed.emit()
			assert(not boot.message.text.is_empty())
			boot.nickname.text = "Ánh Dương"
		else:
			assert(boot.account.nickname == "Ánh Dương")
		boot.submit.pressed.emit()
		await process_frame
		var stage = current_scene
		stage.set_physics_process(false)
		assert(stage.player_name == "Ánh Dương" and stage.save_path.begins_with(folder + "/"))
		assert(stage.progress.yen == (0 if register else 57))
		stage.progress.yen = 57
		stage.checkpoint()
		assert(not stage.save_failed)
		stage.free()
		await process_frame
	await check_skip_login(scene)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("OK: loading, registration, character creation, login, resume and development shortcut")
	quit()
