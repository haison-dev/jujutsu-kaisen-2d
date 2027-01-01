extends SceneTree

# godot --headless --script res://tools/check_test_characters.gd
# The ready-made characters after login: one per class, every skill usable, own saves.
const Entrance := preload("res://world/ui/entrance/entrance.tscn")
const HuntSave := preload("res://world/accounts/hunt_save.gd")
const PASSWORD := "test-only-123"

var folder := "user://test_characters_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, note: String) -> void:
	if condition: return
	failures += 1
	push_error("check_test_characters: " + note)

# The character page right after a login with the real form.
func open_page() -> Node:
	var boot = Entrance.instantiate()
	boot.account = boot.Accounts.new(folder)
	set_meta("show_login", true)
	root.add_child(boot)
	current_scene = boot
	while boot.page == boot.Page.LOADING: await process_frame
	boot.username.text = "thu_nghiem"
	boot.password.text = PASSWORD
	boot.submit.pressed.emit()
	while boot.worker.is_started(): await process_frame
	check(boot.page == boot.Page.CHARACTER, "đăng nhập xong không tới trang chọn nhân vật")
	return boot

func check_page(boot) -> void:
	check(boot.testers.size() == 3, "thiếu nhân vật test")
	var original: Vector2 = boot.size
	for viewport in [Vector2(1280, 720), Vector2(1024, 768), Vector2(2560, 1080)]:
		boot.size = viewport
		for i in boot.testers.size():
			var box: Rect2 = boot.testers[i].get_global_rect()
			check(Rect2(Vector2.ZERO, viewport).encloses(box), "nút test ra ngoài màn hình %s" % viewport)
			check(not box.intersects(boot.submit.get_global_rect()), "nút test đè nút vào game")
			for other in range(i + 1, boot.testers.size()): check(not box.intersects(boot.testers[other].get_global_rect()), "hai nút test đè nhau")
			for card in boot.choices: check(not box.intersects(card.get_global_rect()), "nút test đè ô nhân vật")
	boot.size = original

func check_stage(stage: CampusGame, class_id: StringName) -> void:
	var note := String(class_id) + ": "
	var progress := stage.progress
	stage.set_physics_process(false)
	check(stage.class_id == class_id and progress.level == 80 and stage.save.load_error == OK, note + "sai lớp, cấp hoặc save")
	for id: String in progress.lessons.book:
		check(progress.lessons.is_learned(id) and progress.lessons.level_for(id) == progress.lessons.MAX_LEVEL, note + id + " chưa mở hết")
	check(progress.lessons.basic_level == progress.lessons.MAX_LEVEL and progress.domain.unlocked, note + "đánh thường hoặc Lãnh địa chưa mở")
	for zone in stage.zones: check(not stage.zone_locked(zone.area), note + zone.title + " còn khóa")
	check(progress.gear.equipped.size() >= 6, note + "thiếu trang bị")
	# Slot 8 opens the domain first and the last skill while the domain recovers.
	stage.transfer(stage.FOREST)
	for slot in range(1, 9):
		stage.energy = progress.max_energy
		check(stage.skills.skill_state(slot).is_learned, note + "ô %d còn khóa" % slot)
		stage.hero.position = stage.targets[0].position + Vector2(-150, 0)
		var reason: String = stage.skills.use(slot)
		check(reason.is_empty(), note + "ô %d: %s" % [slot, reason])
		for i in 240:
			stage.life = stage.max_life
			stage.advance(1.0 / 60)
	var state := stage.skills.state(8)
	check(state.domain_cooldown > 0.0 or state.domain_left > 0.0 or stage.megumi != null, note + "ô 8 không mở Lãnh địa")
	if stage.megumi:
		stage.energy = progress.max_energy
		check(stage.skills.state(stage.skills.DOMAIN_SLOT).is_learned, note + "Lãnh địa còn khóa")

func run() -> void:
	var accounts := preload("res://world/accounts/local_accounts.gd").new(folder)
	check(accounts.authenticate("thu_nghiem", PASSWORD, true).is_empty() and accounts.create_character("Của Tôi").is_empty(), "không tạo được tài khoản thử")
	var own := HuntSave.new(accounts.save_path)
	own.progress.yen = 57
	check(own.checkpoint() == OK, "không lưu được nhân vật thật")
	var before := FileAccess.get_file_as_string(accounts.save_path)
	var paths := {}
	for i in accounts.TestCharacters.CLASSES.size():
		var boot = await open_page()
		if i == 0: check_page(boot)
		var class_id: StringName = boot.Accounts.TestCharacters.CLASSES[i]
		boot.testers[i].pressed.emit()
		await process_frame
		var stage: CampusGame = current_scene
		check(stage.save_path != accounts.save_path and not paths.has(stage.save_path), "dùng chung tệp lưu")
		paths[stage.save_path] = true
		check_stage(stage, class_id)
		stage.free()
		await process_frame
	check(FileAccess.get_file_as_string(accounts.save_path) == before, "nhân vật thật bị đổi")
	check(accounts.open_recent() and accounts.nickname == "Của Tôi" and accounts.characters.size() == 1, "nhân vật test lẫn vào tài khoản")
	# Coming back keeps the gear, adds missing skills and survives a broken file.
	var Tests := accounts.TestCharacters
	var path: String = paths.keys()[0]
	var old := HuntSave.new(path)
	var pieces := old.progress.gear.owned.duplicate()
	old.progress.lessons.levels.erase(old.progress.lessons.book.keys()[0])
	check(old.checkpoint() == OK and Tests.prepare(path, &"brawler") == OK, "không chuẩn bị lại được")
	var again := HuntSave.new(path)
	check(again.progress.gear.owned == pieces and again.progress.lessons.levels.size() == again.progress.lessons.book.size(), "vào lại mất đồ hoặc thiếu chiêu")
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_string("[hunt]\nlevel=\"x\"\n")
	broken.close()
	check(Tests.prepare(path, &"brawler") == OK and HuntSave.new(path).progress.level == 80, "tệp hỏng không dựng lại được")
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	if failures == 0: print("OK: test characters of every class, all skills and regions, separate saves")
	quit(mini(failures, 1))
