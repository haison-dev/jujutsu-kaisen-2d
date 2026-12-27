extends SceneTree

# godot --headless --script res://tools/check_travel.gd
const MAIN_SAVE := "user://hunt.cfg"
const FRAME := 1.0 / 60.0
const WALK_FRAMES := 600
# Each entry is a level and its expected zero-based band.
const BANDS := [
	[0, -1], [1, -1], [19, -1],
	[20, 0], [25, 0], [29, 0],
	[30, 1], [35, 1], [39, 1],
	[40, 2], [45, 2], [49, 2],
	[50, 3], [55, 3], [59, 3],
	[60, 4], [65, 4], [69, 4],
	[70, 5], [75, 5], [80, 5],
	[81, -1], [99, -1],
]

var test_dir := "user://travel_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var failures := 0
var started := false
var finished := false

func _initialize() -> void:
	run.call_deferred()

# A script error aborts run() without quitting. Report it instead of hanging.
func _process(_delta: float) -> bool:
	if started and not finished:
		check(false, "Kiểm thử dừng giữa chừng do lỗi script")
		finish()
	return false

func check(condition: bool, note: String) -> bool:
	if not condition:
		failures += 1
		push_error("check_travel: " + note)
	return condition

func save_fingerprint() -> String:
	return FileAccess.get_sha256(MAIN_SAVE) if FileAccess.file_exists(MAIN_SAVE) else "missing"

func create_stage(file_name: String) -> Node:
	var stage = load("res://world/campus.tscn").instantiate()
	# Set before entering the tree, since _ready loads this file.
	stage.save_path = test_dir + "/" + file_name
	root.add_child(stage)
	stage.set_physics_process(false)
	return stage

func has_travel_api(stage) -> bool:
	var ready := check(stage.zones[1].gate_to(stage.SHRINE) != null, "Thiếu cổng từ rừng tới đền")
	ready = check(stage.get("IJICHI") is Vector2, "Thiếu stage.IJICHI kiểu Vector2") and ready
	var panel = stage.hud.get("dungeons")
	if not check(panel is Object, "Thiếu stage.hud.dungeons"): return false
	ready = check(panel.get("visible") is bool, "Thiếu stage.hud.dungeons.visible kiểu bool") and ready
	return check(panel.has_method("band_for_level"), "Thiếu stage.hud.dungeons.band_for_level()") and ready

func ground_distance(stage, target: Vector2) -> float:
	return ((stage.hero.position - target) / stage.PROJECT).length()

func click_world(stage, target: Vector2) -> void:
	stage.layout()
	var event := InputEventMouseButton.new()
	event.position = root.canvas_transform * target
	event.button_index = MOUSE_BUTTON_LEFT
	check(stage.get_viewport_rect().has_point(event.position), "Điểm bấm %s nằm ngoài màn hình" % target)
	for state in [true, false]:
		event.pressed = state
		stage._unhandled_input(event)

func step(stage, frames: int) -> void:
	for i in frames: stage.advance(FRAME)

func check_bands(stage) -> void:
	for entry in BANDS:
		check(stage.dungeons.band_for_level(entry[0]) == entry[1], "Luật phó bản xếp sai cấp %d" % entry[0])
		var actual: int = stage.hud.dungeons.band_for_level(entry[0])
		check(actual == entry[1], "Cấp %d trả về dải %d, cần %d" % [entry[0], actual, entry[1]])

func check_ijichi(stage) -> void:
	var panel = stage.hud.dungeons
	stage.hero.position = stage.constrain(stage.IJICHI + Vector2(-510, 250))
	check(not panel.visible, "Danh sách phó bản phải đóng khi vào game")
	click_world(stage, stage.IJICHI - Vector2(0, 90))
	check(not panel.visible, "Danh sách phó bản không được mở khi còn ở xa")
	for i in WALK_FRAMES:
		step(stage, 1)
		if panel.visible: break
	check(panel.visible, "Bấm Ijichi từ xa nhưng danh sách phó bản không mở")
	check(stage.map_index == 0, "Đi tới Ijichi không được chuyển khu")
	check(ground_distance(stage, stage.IJICHI) < 300, "Danh sách mở khi Yuji chưa tới gần Ijichi")

func stand_at_gate(stage) -> void:
	stage.hero.position = stage.SPAWN
	stage.destination = Vector2.INF
	step(stage, 1)
	stage.hero.position = stage.zone.gate_to(stage.SHRINE).at
	for i in 30:
		step(stage, 1)
		if stage.map_index != 1: return

func check_locked_gate(stage) -> void:
	var quests = stage.progress.quests
	check(not quests.accepted(quests.MAIN), "Save mới không được có sẵn nhiệm vụ đền")
	stage.transfer(stage.SHRINE)
	check(stage.map_index == 0, "transfer() đi qua cổng đền đang khóa")
	stage.transfer(1)
	stand_at_gate(stage)
	check(stage.map_index == 1, "Đứng trên cổng đền đang khóa vẫn chuyển khu")

	var gate: Vector2 = stage.zone.gate_to(stage.SHRINE).at
	stage.hero.position = stage.zone.gate_to(stage.SHRINE).arrival
	stage.destination = Vector2.INF
	click_world(stage, gate - Vector2(0, 55))
	var closest := INF
	for i in WALK_FRAMES:
		step(stage, 1)
		if stage.map_index != 1: break
		closest = minf(closest, ground_distance(stage, gate))
	check(closest < 150, "Bấm cổng đền nhưng Yuji không đi tới cổng")
	check(stage.map_index == 1, "Bấm và đi tới cổng đền đang khóa vẫn chuyển khu")

	stage.training = 3
	check(stage.progress.try_clear_forest(0), "Không tạo được trạng thái đã dọn Rừng trúc")
	stand_at_gate(stage)
	check(stage.map_index == 1, "Dọn rừng nhưng chưa nhận nhiệm vụ vẫn qua được cổng đền")

	# Prove that the checks above exercise a working gate.
	check(stage.progress.interact_quest(quests.MAIN, stage.save.checkpoint) == OK, "Không nhận được nhiệm vụ đền")
	stand_at_gate(stage)
	check(stage.map_index == stage.SHRINE, "Đã nhận nhiệm vụ nhưng cổng đền không chuyển khu")

func run() -> void:
	started = true
	var main_save := save_fingerprint()
	if check(DirAccess.make_dir_absolute(test_dir) == OK, "Không tạo được thư mục save thử"):
		var stage = create_stage("ijichi.cfg")
		var ready := has_travel_api(stage)
		if ready:
			check_bands(stage)
			check_ijichi(stage)
		stage.free()
		if ready:
			stage = create_stage("gate.cfg")
			check_locked_gate(stage)
			stage.free()
	check(save_fingerprint() == main_save, "Save chính user://hunt.cfg đã bị thay đổi")
	finish()

func finish() -> void:
	finished = true
	if DirAccess.dir_exists_absolute(test_dir):
		for file_name in DirAccess.get_files_at(test_dir):
			DirAccess.remove_absolute(test_dir + "/" + file_name)
		DirAccess.remove_absolute(test_dir)
	if failures == 0:
		print("OK: dungeon bands, distant Ijichi click, locked shrine gate and main save")
	quit(1 if failures > 0 else 0)
