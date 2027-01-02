extends "res://tools/figure/cutter.gd"
# The sheets face left. Trace at half resolution, mirroring the output for the
# right-facing joints in figure/pieces.gd. Packing at 0.5 keeps every source pixel.
var who: String

func begin(id: String) -> void:
	who = id
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(folder.path_join("art")))
	FileAccess.open(folder.path_join("art/.gdignore"), FileAccess.WRITE).close()
	src = Image.new()
	var file := "res://characters/enemies/skins/" + who + ".png"
	var error := src.load_png_from_buffer(FileAccess.get_file_as_bytes(file))
	assert(error == OK, file)

# Each cap is a hidden pad of fabric or skin under a moving joint.
# Underpaint the hidden side seams and folds in source coordinates.
func piece(id: String, outline: Array, caps := [], origin := 256, folds := []) -> void:
	var shape := P(outline)
	var bounds := Rect2(shape[0], Vector2.ZERO)
	for point in shape: bounds = bounds.expand(point)
	for pad in caps:
		bounds = bounds.merge(Rect2(Vector2(pad[0], pad[1]), Vector2.ZERO).grow(pad[2]))
	var fabric: Array[PackedVector2Array] = []
	for fold in folds:
		var path := P(fold[1])
		fabric.append(path)
		for point in path: bounds = bounds.expand(point)
	var img := Image.create_empty(640, 544, false, Image.FORMAT_RGBA8)
	var at := Vector2i(origin, 256 if bounds.position.y > 256 else 0)
	for y in range(int(bounds.position.y * 2), int(bounds.end.y * 2)):
		for x in range(int(bounds.position.x * 2), int(bounds.end.x * 2)):
			var point := Vector2(x + 0.5, y + 0.5) * 0.5
			var ink := Color.TRANSPARENT
			for pad in caps:
				var gap: float = float(pad[2]) - point.distance_to(Vector2(pad[0], pad[1]))
				if gap >= 0: ink = Color(pad[3]) if gap > 1.6 else Color("120d19")
			for i in fabric.size():
				if Geometry2D.is_point_in_polygon(point, fabric[i]): ink = Color(folds[i][0])
			if Geometry2D.is_point_in_polygon(point, shape):
				var pixel := src.get_pixel(x, y)
				if pixel.a > 0.06: ink = ink.blend(pixel)
			if ink.a > 0.0:
				img.set_pixel(at.x * 2 - x - 1, y - at.y * 2, ink)
	img.resize(1280, 1088, Image.INTERPOLATE_NEAREST)
	# Keep the thumb, elbow and shoulder on the same side during the full swing.
	# Save before the idle-only wrist adjustment. Toji has his own knife grip.
	if id == "stand" and who in ["todo", "hanami", "mahito"]:
		img.flip_x()
		img.save_png(folder.path_join("art/" + who + "_run_far.png"))
		img.flip_x()
	if id == "stand":
		match who:
			"sukuna": _mirror_fist(img, Vector2(404, 594), 0.68)
			"todo": _mirror_fist(img, Vector2(292, 574), 0.44)
			"hanami": _mirror_fist(img, Vector2(298, 520), 0.44)
			"mahito": _mirror_fist(img, Vector2(366, 658), 0.15)
	img.save_png(folder.path_join("art/" + who + "_" + id + ".png"))

# The lowered arm was traced from the near side. Reverse the fist below
# the cuff, keeping the lighting and cut of the sleeve and elbow intact.
func _mirror_fist(img: Image, wrist: Vector2, slope: float) -> void:
	var axis := Vector2(slope, 1.0).normalized()
	var original := img.duplicate() as Image
	var bounds := Rect2i(Vector2i.ZERO, img.get_size())
	var area := img.get_used_rect().grow(50).intersection(bounds)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var offset := Vector2(x + 0.5, y + 0.5) - wrist
			if offset.dot(axis) < 0.0: continue
			var source := Vector2i((wrist + offset.reflect(axis)).floor())
			img.set_pixel(x, y, original.get_pixelv(source) if bounds.has_point(source) else Color.TRANSPARENT)
