extends SceneTree

const CAMPUS := preload("res://world/campus.tscn")
const HuntSave := preload("res://world/accounts/hunt_save.gd")

# Record the labels drawn by the game even when there is no display.
class RecordingHUD:
	extends CampusHUD
	var labels := PackedStringArray()
	var captions: Dictionary[Vector2i, String] = {}

	func text(s: String, p: Vector2, sz := 19, color := Color("fff9e9"), outline := 4, layer: CanvasItem = self) -> void:
		if layer == self:
			labels.append(s)
			captions[Vector2i(p.round())] = s
		super(s, p, sz, color, outline, layer)

var folder := "user://ui_check_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var stage: CampusGame
var hud: RecordingHUD
var failed := false

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if condition: return
	failed = true
	push_error("%dp · %s" % [root.size.y, message])

func check_labels(expected: Array[String]) -> void:
	hud.labels.clear()
	hud.captions.clear()
	hud.queue_redraw()
	await process_frame
	await process_frame
	var labels := "\n".join(hud.labels)
	for caption in expected:
		check(labels.contains(caption), "Thiếu chữ «%s» trên HUD\n%s" % [caption, labels])

func click(position: Vector2) -> void:
	check(stage.get_viewport_rect().has_point(position), "Điểm bấm ngoài màn hình %s" % position)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = position
		root.push_input(event, true)

func tap(point: Vector2) -> void:
	# A touch on Android is delivered to the HUD as an emulated mouse click.
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.pressed = pressed
		event.position = root.get_final_transform() * (point * hud.scale)
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func key(code: Key, unicode := 0) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.unicode = unicode
	root.push_input(event, true)

func create_stage(size: Vector2i, profession: StringName) -> void:
	root.size = size
	root.content_scale_size = size
	stage = CAMPUS.instantiate()
	stage.class_id = profession
	stage.save_path = folder.path_join("%s_%d.cfg" % [profession, size.y])
	root.add_child(stage)
	stage.set_physics_process(false)
	hud = RecordingHUD.new()
	hud.g = stage
	stage.hud.add_sibling(hud)
	stage.hud.free()
	stage.hud = hud
	hud.name = "HUD"
	stage.layout()
	check(stage.get_viewport_rect().size == Vector2(size), "Sai kích thước khung nhìn")

func set_level(level: int) -> void:
	stage.progress.level = level
	stage.progress.earned_points = (level - 1) * stage.progress.GROWTH.points_per_level

func run() -> void:
	if DirAccess.make_dir_absolute(folder) != OK:
		push_error("Không tạo được thư mục lưu thử")
		quit(1)
		return
	create_timer(120.0).timeout.connect(func() -> void:
		check(false, "Kiểm thử dừng giữa chừng")
		finish())
	for size in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		await check_size(size)
		if failed: break
	finish()

func check_size(_size: Vector2i) -> void:
	pass

func finish() -> void:
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	quit(int(failed))
