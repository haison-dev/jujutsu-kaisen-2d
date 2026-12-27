extends SceneTree
# Print the 15 source poses side by side without loading a scene or a player save.
# godot --windowed --script res://tools/figure/preview_combat_board.gd
const FONT := preload("res://world/ui/art/FiraSansCondensed-Bold.ttf")
const OUT := "res://.codex-attachments/class-preview/"
const INK := Color("201e29")
const PAPER := Color("faf6ee")
const COLUMNS := {
	"megumi": ["Đấm thẳng", "Đá trước", "Kết ấn", "punch", "kick", "seal"],
	"nobara": ["Phóng đinh", "Loạt đinh", "Cộng Hưởng", "strike", "volley", "doll"],
	"panda": ["Đấm gấu", "Lao húc", "Đập đất", "punch", "rush", "slam"],
}
const ACCENTS := [Color("365a87"), Color("a63338"), Color("5b455e")]
var board := Node2D.new()
var backdrop := ShaderMaterial.new()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Run this preview with a rendering driver.")
		quit(1)
		return
	var view := SubViewport.new()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.size = Vector2i(2160, 3600)
	root.add_child(view)
	view.add_child(board)
	board.scale = Vector2(2, 2)
	backdrop.shader = Shader.new()
	backdrop.shader.code = """
shader_type canvas_item;
void fragment() {
	vec4 ink = texture(TEXTURE, UV);
	float green = max(0.0, ink.g - max(ink.r, ink.b));
	ink.g -= green;
	COLOR = vec4(ink.rgb, ink.a * (1.0 - smoothstep(0.03, 0.96, green)));
}
"""
	_rect(Vector2.ZERO, Vector2(1080, 1800), PAPER)
	_rect(Vector2.ZERO, Vector2(1080, 100), INK)
	_text("TƯ THẾ CHIẾN ĐẤU", 540, 16, 1080, 48, PAPER)
	for i in 3:
		var who: String = COLUMNS.keys()[i]
		var moves: Array = COLUMNS[who]
		var x := 188 + 352 * i
		_rect(Vector2(x - 176, 100), Vector2(352, 72), ACCENTS[i])
		_text(who.to_upper(), x, 110, 352, 36, Color.WHITE)
		for j in 5:
			var y := 172 + 324 * j
			if j % 2: _rect(Vector2(x - 176, y), Vector2(352, 324), Color("efe9df"))
			var id: String = ["guard", moves[3], moves[4], moves[5], "power"][j]
			var caption: String = ["Thế thủ", moves[0], moves[1], moves[2], "Vận lực"][j]
			var source := "res://characters/%s/source/%s.png" % [who, id]
			if not _pose(source, x, y + 264):
				push_error("Unable to load " + source)
				quit(1)
				return
			_text(caption, x, y + 270, 350, 32, INK)
	for i in 2:
		_rect(Vector2(364 + 352 * i, 172), Vector2(1, 1620), Color("d6cfc5"))
	for frame in 3: await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.resize(1080, 1800, Image.INTERPOLATE_LANCZOS)
	if image.get_pixel(5, 500).r < 0.9:
		printerr("The preview did not render.")
		quit(1)
		return
	var folder := ProjectSettings.globalize_path(OUT)
	var result := DirAccess.make_dir_recursive_absolute(folder)
	if result == OK: result = image.save_jpg(folder.path_join("combat.jpg"), 0.92)
	if result == OK: print("OK: 15 poses in ", folder)
	else: printerr(error_string(result))
	quit(result)

func _pose(path: String, x: int, floor_y: int) -> bool:
	var picture := Image.load_from_file(path)
	if not picture or picture.is_empty(): return false
	var actor := Sprite2D.new()
	actor.texture = ImageTexture.create_from_image(picture)
	actor.material = backdrop
	var factor := minf(328.0 / picture.get_width(), 252.0 / picture.get_height())
	actor.scale = Vector2.ONE * factor
	actor.position = Vector2(x, floor_y - picture.get_height() * factor * 0.5)
	board.add_child(actor)
	return true

func _text(caption: String, x: int, y: int, width: int, size: int, ink: Color) -> void:
	var label := Label.new()
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", ink)
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size.x = width
	label.position = Vector2(x - width * 0.5, y)
	board.add_child(label)

func _rect(at: Vector2, extent: Vector2, ink: Color) -> void:
	var bar := ColorRect.new()
	bar.position = at
	bar.size = extent
	bar.color = ink
	board.add_child(bar)
