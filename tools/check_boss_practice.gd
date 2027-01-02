extends SceneTree

const Practice := preload("res://characters/enemies/story/todo_practice.gd")
const Scene := preload("res://characters/enemies/story/todo_practice.tscn")
var yard: Practice
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("%s: %s" % [yard.actor.opponent, message])

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	yard._unhandled_key_input(event)

func _perform(key: Key, wanted: int) -> void:
	var before := yard.hits
	var contacts := {}
	var rig := yard.actor.layers
	_key(key)
	check(yard.actor.busy(), "Không bắt đầu đòn %s" % OS.get_keycode_string(key))
	for i in 510:
		yard._physics_process(1.0 / 60.0)
		if key in [KEY_SPACE, KEY_K] and yard.actor.busy():
			check(rig.active.is_visible_in_tree() and rig.active.get_parent() == rig.combat, "Mất lớp khớp khi đánh")
			contacts[rig.contact(key == KEY_K).round()] = true
		if i % 9 == 0 or yard.hits > before and i % 5 == 0: await process_frame
		if not yard.actor.busy(): break
	if key in [KEY_SPACE, KEY_K]: check(contacts.size() >= 8, "Tay hoặc chân đứng hình khi đánh")
	check(not yard.actor.busy(), "Không thu đòn")
	check(yard.hits == before + wanted, "Sai số lần trúng %s, cần %d, nhận %d" % [OS.get_keycode_string(key), wanted, yard.hits - before])

func _run() -> void:
	yard = Scene.instantiate()
	root.add_child(yard)
	yard.set_physics_process(false)
	await process_frame
	for id: StringName in Practice.IDS:
		check(yard.actor.opponent == id, "Đổi sai nhân vật")
		await _perform(KEY_SPACE, 0)
		await _perform(KEY_E, 1)
		await _perform(KEY_SPACE, 1)
		await _perform(KEY_K, 1)
		await _perform(KEY_F, 1)
		yard.actor.position = Vector2(185, 440)
		yard.actor.layers.reset(yard.actor.position, -1)
		await _perform(KEY_Q, yard.actor.boss_domain.rules.beats.size())
		_key(KEY_Q)
		yard._physics_process(0.1)
		_key(KEY_R)
		check(not yard.actor.busy() and yard.hits == 0 and yard.actor.position == Practice.START, "Không dọn sân")
		_key(KEY_Q)
		_key(KEY_TAB)
		await process_frame
		check(not yard.actor.busy(), "Còn lĩnh vực cũ sau khi đổi boss")
	check(yard.selected == 0, "Không trở về Todo")
	for i in Practice.IDS.size():
		_key((KEY_1 + i) as Key)
		check(yard.actor.opponent == Practice.IDS[i], "Phím số chọn sai boss")
		yard.actor.position = Practice.TARGET + Vector2(300, 0)
		yard.actor.layers.reset(yard.actor.position, 1)
		await _perform(KEY_E, 1)
		await _perform(KEY_SPACE, 1)
		await _perform(KEY_K, 1)
		await _perform(KEY_F, 1)
	yard.queue_free()
	await process_frame
	if not failures: print("OK: five practice fighters, melee, blink, skills, full-map pulses, reset and switch")
	quit(int(failures > 0))
