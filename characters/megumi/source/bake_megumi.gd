extends SceneTree

# Clean the 16 approved drawings for the game: hard edges and no stray specks.
# Run with godot --headless --script characters/megumi/source/bake_megumi.gd.
const SOURCE := "res://docs/storyboard/megumi-poses.png"
const OUTPUT := "res://characters/megumi/poses.png"
const SMALLEST := 40

func _initialize() -> void:
	var sheet := Image.new()
	var err := sheet.load_png_from_buffer(FileAccess.get_file_as_bytes(SOURCE))
	if err != OK:
		push_error("Cannot read " + SOURCE)
		quit(err)
		return
	sheet.convert(Image.FORMAT_RGBA8)
	var solid := BitMap.new()
	solid.create_from_image_alpha(sheet, 0.8)
	var size := sheet.get_size()
	var seen := BitMap.new()
	seen.create(size)
	for y in size.y:
		for x in size.x:
			var start := Vector2i(x, y)
			if not solid.get_bitv(start):
				sheet.set_pixelv(start, Color.TRANSPARENT)
			elif not seen.get_bitv(start):
				var island := _island(solid, seen, start, size)
				for at in island:
					var color := sheet.get_pixelv(at)
					color.a = 1.0 if island.size() >= SMALLEST else 0.0
					sheet.set_pixelv(at, color)
	quit(sheet.save_png(OUTPUT))

func _island(solid: BitMap, seen: BitMap, start: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = [start]
	seen.set_bitv(start, true)
	var next := 0
	while next < found.size():
		var at := found[next]
		next += 1
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var near: Vector2i = at + step
			if Rect2i(Vector2i.ZERO, size).has_point(near) and solid.get_bitv(near) and not seen.get_bitv(near):
				seen.set_bitv(near, true)
				found.append(near)
	return found
