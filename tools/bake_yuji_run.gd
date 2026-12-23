extends SceneTree

# The two rows are opposite steps, already drawn at game scale.
# Run with godot --headless --script tools/bake_yuji_run.gd.
const SOURCE := "res://tools/run_art/yuji.png"
const OUTPUT := "res://characters/yuji/run_strip.png"
const SIZE := Vector2i(256,232)
const ROW_SIZE := Vector2i(SIZE.x * 4, SIZE.y)

func _initialize() -> void:
	var sheet := Image.new()
	var err := sheet.load_png_from_buffer(FileAccess.get_file_as_bytes(SOURCE))
	if err != OK:
		push_error("Cannot read " + SOURCE)
		quit(err)
		return
	if sheet.get_size() != Vector2i(ROW_SIZE.x, ROW_SIZE.y * 2):
		push_error("Expected two rows of four 256 x 232 running poses")
		quit(ERR_INVALID_DATA)
		return
	sheet.convert(Image.FORMAT_RGBA8)
	var strip := Image.create(ROW_SIZE.x * 2, ROW_SIZE.y, false, Image.FORMAT_RGBA8)
	for row in 2:
		var source := Rect2i(0, row * ROW_SIZE.y, ROW_SIZE.x, ROW_SIZE.y)
		strip.blit_rect(sheet, source, Vector2i(row * ROW_SIZE.x, 0))
	quit(strip.save_png(OUTPUT))
