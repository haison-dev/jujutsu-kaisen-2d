extends SceneTree

# Run with --headless --script res://characters/enemies/story/layers/source/pack_melee.gd
const BASE := "res://characters/enemies/story/layers/"
const SOURCE := BASE + "source/melee/"
const CELL := Vector2i(512, 384)
const FLOOR := Vector2i(228, 372)
const ZOOM := 1.4
const HEIGHT := [238, 220, 229, 245, 231, 240, 183, 192, 238]
const IDS := ["sukuna", "todo", "toji", "hanami", "mahito"]

func _initialize() -> void:
	var pair := split("pair_kick", 2)
	if pair.size() != 6:
		quit(1)
		return
	for id: String in IDS:
		var frames := split(id, 3)
		if frames.size() != 9:
			quit(1)
			return
		if id in ["sukuna", "todo"]:
			for i in 3: frames[i + 3] = pair[i + (3 if id == "todo" else 0)]
		elif id in ["mahito", "toji"]:
			var kick := split(id + "_kick", 1)
			if kick.size() != 3:
				quit(1)
				return
			for i in 3: frames[i + 3] = kick[i]
		if id != "sukuna":
			frames.append_array(split(id + "_run", 2))
			if frames.size() != 15:
				quit(1)
				return
		var atlas := Image.create_empty(CELL.x * 3, CELL.y * (frames.size() / 3), false, Image.FORMAT_RGBA8)
		for i in frames.size(): place(atlas, frames[i], i, id)
		if atlas.save_png(BASE + id + "_combat.png") != OK:
			quit(1)
			return
	quit()

# Locate complete silhouettes instead of trimming at nominal grid boundaries.
func split(id: String, rows: int) -> Array[Image]:
	var src := Image.load_from_file(SOURCE + id + ".png")
	src.convert(Image.FORMAT_RGBA8)
	var mask := BitMap.new()
	mask.create_from_image_alpha(src, 0.24)
	var boxes: Array[Rect2i] = []
	for path in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, src.get_size()), 1.0):
		var box := Rect2i(Rect2(path[0], Vector2.ZERO))
		for p in path: box = box.expand(Vector2i(p))
		if box.size.y > src.get_height() / rows * 0.36: boxes.append(box)
	var frames: Array[Image] = []
	if boxes.size() != 3 * rows:
		push_error("%s: expected %d actors, got %s" % [id, rows * 3, boxes])
		return frames
	boxes.sort_custom(func(a, b): return a.get_center().y < b.get_center().y)
	for row in rows:
		var line := boxes.slice(row * 3, row * 3 + 3)
		line.sort_custom(func(a, b): return a.position.x < b.position.x)
		for box in line:
			var cell := src.get_region(box.grow(2).intersection(Rect2i(Vector2i.ZERO, src.get_size())))
			var pixels := cell.get_data()
			for p in range(3, pixels.size(), 4):
				if pixels[p] < 16: pixels[p] = 0
			cell.set_data(cell.get_width(), cell.get_height(), false, Image.FORMAT_RGBA8, pixels)
			frames.append(cell)
	return frames

func place(atlas: Image, cell: Image, i: int, id: String) -> void:
	var height: float = HEIGHT[i] if i < 9 else 207.0
	if id == "hanami" and i == 8: height = 186.0
	if id in ["toji", "mahito"] and i == 8: height = 196.0
	var scale := minf(height * ZOOM / cell.get_height(), (CELL.x - 20.0) / cell.get_width())
	cell.fix_alpha_edges()
	cell.resize(roundi(cell.get_width() * scale), roundi(cell.get_height() * scale), Image.INTERPOLATE_LANCZOS)
	var width := cell.get_width()
	var x := FLOOR.x - width / 2
	if i in [2, 7]:
		x = FLOOR.x + roundi(ZOOM * 113.0) - width
	elif i in [3, 4, 5]:
		x = FLOOR.x - sole(cell) - roundi(ZOOM * 27.0)
	elif i >= 9 and i % 3 < 2:
		x = FLOOR.x - sole(cell) + roundi(ZOOM * (53 if i % 3 == 0 else 9))
	elif i == 8 and id in ["mahito", "toji", "sukuna"]:
		x = FLOOR.x - int(width * 0.33)
	x = clampi(x, 8, CELL.x - width - 8)
	var pos := Vector2i(i % 3, i / 3) * CELL + Vector2i(x, FLOOR.y - cell.get_height())
	atlas.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), pos)

func sole(cell: Image) -> int:
	var strip := cell.get_region(Rect2i(0, cell.get_height() - 14, cell.get_width(), 14))
	return strip.get_used_rect().get_center().x
