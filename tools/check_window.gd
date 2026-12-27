extends SceneTree

# Needs a real window, so run it without --headless:
# godot --fullscreen --script res://tools/check_window.gd
const Settings := preload("res://world/settings/game_settings.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, note: String) -> void:
	if condition: return
	failures += 1
	push_error("check_window: " + note)

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("check_window: cần cửa sổ thật, hãy bỏ --headless")
		quit(1)
		return
	var settings := Settings.new()
	root.add_child(settings)
	await create_timer(0.5).timeout
	# Each size is entered from fullscreen, then from another window size.
	for screen in [1, 0, 2, 0, 3, 0, 4, 1, 3, 0]:
		settings.values.screen = screen
		settings.apply_screen()
		await create_timer(0.35).timeout
		var label: String = Settings.SCREENS[screen]
		var actual := DisplayServer.window_get_size()
		check(actual == root.size, "%s: cửa sổ thật %s, game vẽ %s" % [label, actual, root.size])
		if screen == 0:
			check(root.mode == Window.MODE_FULLSCREEN, "%s: sai chế độ %d" % [label, root.mode])
			continue
		var area := DisplayServer.screen_get_usable_rect(root.current_screen)
		check(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED, "%s: chưa thoát toàn màn hình" % label)
		check(actual.x <= Settings.SIZES[screen].x and actual.y <= Settings.SIZES[screen].y, "%s: quá lớn" % label)
		check(area.encloses(Rect2i(root.position, actual)), "%s: nằm ngoài màn hình" % label)
	settings.free()
	if failures == 0: print("OK: every window size matches the real window")
	quit(int(failures > 0))
