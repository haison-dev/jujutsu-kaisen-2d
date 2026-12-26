extends SceneTree
# Shared helpers for cutting one continuous picture into large pieces.
const INK := Color8(24, 14, 26)
const CLOTH := Color8(36, 25, 42)
const CLOTH_LIT := Color8(58, 42, 74)
var src: Image
var folder: String = get_script().resource_path.get_base_dir()
var skins: GDScript # Joint table of the character, for painting the cuffs.
var bg := PackedByteArray()
var w := 0
var h := 0

func open(path: String) -> void:
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(folder.path_join("art")))
	src = Image.load_from_file(folder.path_join(path))
	src.convert(Image.FORMAT_RGBA8)
	w = src.get_width(); h = src.get_height()

# Drops the coloured specks around the old cut-out.
func _clean(c: Color) -> Color:
	return Color(c if c.a > 0.95 else INK, smoothstep(0.3, 0.95, c.a))

func P(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in flat.size() / 2: out.append(Vector2(flat[i * 2], flat[i * 2 + 1]))
	return out

func _disc(at: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 48: out.append(at + Vector2.from_angle(TAU * i / 48.0) * r)
	return out

func _join(a: PackedVector2Array, b: PackedVector2Array) -> Array:
	return [a, b]

func _line(p: Vector2, line: PackedVector2Array) -> float:
	var best := INF
	for i in line.size() - 1: best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return best

# Flood fill the paper from the border, then recover soft outline edges.
func _key() -> void:
	bg.resize(w * h)
	var paper := src.get_pixel(5, 5)
	var stack: Array[int] = [0, w - 1]
	for y in h: stack.append(y * w); stack.append(y * w + w - 1)
	while stack:
		var i: int = stack.pop_back()
		if bg[i]: continue
		var c := src.get_pixel(i % w, i / w)
		if absf(c.r - paper.r) + absf(c.g - paper.g) + absf(c.b - paper.b) > 0.16: continue
		bg[i] = 1
		var x := i % w
		if x > 0: stack.append(i - 1)
		if x < w - 1: stack.append(i + 1)
		if i >= w: stack.append(i - w)
		if i < w * (h - 1): stack.append(i + w)
	var out := src.duplicate() as Image
	for y in h:
		for x in w:
			if bg[y * w + x]:
				out.set_pixel(x, y, Color(INK, 0)); continue
			var near := false
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					var xx := x + dx; var yy := y + dy
					if xx >= 0 and yy >= 0 and xx < w and yy < h and bg[yy * w + xx]: near = true
			if near:
				var c := src.get_pixel(x, y)
				out.set_pixel(x, y, Color(INK, clampf((0.93 - c.get_luminance()) / 0.75, 0.0, 1.0)))
	src = out

func _save(id: String, shape: Variant, paint: Callable, calm := Vector2(-999, 0)) -> void:
	var parts: Array = shape if shape is Array else [shape]
	var box := Rect2(parts[0][0], Vector2.ZERO)
	for part: PackedVector2Array in parts:
		for p in part: box = box.expand(p)
	var out := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in range(maxi(0, int(box.position.y)), mini(h, int(box.end.y) + 1)):
		for x in range(maxi(0, int(box.position.x)), mini(w, int(box.end.x) + 1)):
			var p := Vector2(x + 0.5, y + 0.5)
			var inside := false
			for part: PackedVector2Array in parts: inside = inside or Geometry2D.is_point_in_polygon(p, part)
			if not inside: continue
			var c := src.get_pixel(x, y)
			var over: Variant = paint.call(p, c)
			out.set_pixel(x, y, c if over == null else over)
	if id.ends_with("arm") and not id.begins_with("run"): _cuff(out, id)
	_soften(out, box)
	_bold(out, box, calm)
	out.save_png(folder.path_join("art/%s.png" % id))
	print(id, " ", box)

# The red cuff of the run picture, painted on the end of the sleeve next to the fist.
const BAND := 34.0
func _cuff(img: Image, id: String) -> void:
	var data: Dictionary = skins.of(id.get_slice("_", 0))
	var side := 0 if id.ends_with("far_arm") else 1
	var at: Vector2 = data.cuff[side]; var axis: Vector2 = data.hand[side].normalized(); var palm: Vector3 = data.palm[side]
	var size: float = BAND / (data.arm[side] * data.scale) * 0.84
	var r := Rect2i(Rect2(at, Vector2.ZERO).grow(170).intersection(Rect2(0, 0, w, h)))
	var skin := PackedVector2Array()
	for y in range(r.position.y, r.end.y, 3):
		for x in range(r.position.x, r.end.x, 3):
			var c := img.get_pixel(x, y)
			if absf((Vector2(x, y) - at).dot(axis)) > size * 2.0: continue
			if c.a > 0.95 and c.h > 0.02 and c.h < 0.12 and c.s > 0.15 and c.s < 0.72 and c.v > 0.6 and Vector2(x, y).distance_to(Vector2(palm.x, palm.y)) < palm.z + 25.0: skin.append(Vector2(x, y))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c := img.get_pixel(x, y); var p := Vector2(x, y)
			if c.a < 0.5 or absf((p - at).dot(axis)) > size * 1.9 or not data.band[side].has_point(p): continue
			if c.h < 0.6 or c.h > 0.9 or c.s < 0.2: continue
			var d := INF
			for q in skin: d = minf(d, q.distance_squared_to(p))
			d = sqrt(d)
			if d < size: img.set_pixel(x, y, Color.from_hsv(0.985, 0.80, clampf(0.12 + c.v * 1.45, 0.0, 0.82)))
			elif d < size + 6.0: img.set_pixel(x, y, INK)

# Rounds off the stair steps that a hard cut leaves.
func _soften(img: Image, box: Rect2) -> void:
	var old := img.duplicate() as Image
	for y in range(maxi(2, int(box.position.y) - 2), mini(h - 2, int(box.end.y) + 3)):
		for x in range(maxi(2, int(box.position.x) - 2), mini(w - 2, int(box.end.x) + 3)):
			var c := old.get_pixel(x, y)
			if c.a == 0.0: continue
			if old.get_pixel(x - 2, y).a == 1.0 and old.get_pixel(x + 2, y).a == 1.0 and old.get_pixel(x, y - 2).a == 1.0 and old.get_pixel(x, y + 2).a == 1.0: continue
			var sum := 0.0
			for dy in range(-2, 3):
				for dx in range(-2, 3): sum += old.get_pixel(x + dx, y + dy).a
			img.set_pixel(x, y, Color(c, minf(c.a, clampf((sum / 25.0 - 0.3) / 0.45, 0.0, 1.0))))

var line := 8.0
var cloth := 1.1 # Brings the purple of every picture to the same strength.
# Heavier outer contour and stronger light and dark, so the drawing still reads at game size.
# No extra line grows within the shoulder, where the sleeve has to melt into the jacket.
func _bold(img: Image, box: Rect2, calm: Vector2) -> void:
	var x0 := maxi(1, int(box.position.x) - 12); var x1 := mini(w - 2, int(box.end.x) + 12)
	var y0 := maxi(1, int(box.position.y) - 12); var y1 := mini(h - 2, int(box.end.y) + 12)
	var far := PackedFloat32Array(); far.resize(w * h); far.fill(99.0)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1): far[y * w + x] = 1.0 - img.get_pixel(x, y).a if img.get_pixel(x, y).a > 0.02 else 99.0
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var i := y * w + x
			far[i] = minf(far[i], minf(minf(far[i - 1], far[i - w]) + 1.0, minf(far[i - w - 1], far[i - w + 1]) + 1.414))
	for y in range(y1, y0 - 1, -1):
		for x in range(x1, x0 - 1, -1):
			var i := y * w + x
			far[i] = minf(far[i], minf(minf(far[i + 1], far[i + w]) + 1.0, minf(far[i + w + 1], far[i + w - 1]) + 1.414))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var c := img.get_pixel(x, y)
			var grow := line * smoothstep(75.0, 120.0, Vector2(x, y).distance_to(calm))
			var ink := clampf(grow - far[y * w + x] + 0.5, 0.0, 1.0)
			var lit := Color.from_hsv(c.h, minf(1.0, c.s * (cloth if c.h > 0.6 and c.h < 0.9 else 1.1)), c.v)
			for k in 3: lit[k] = clampf(0.36 + (lit[k] - 0.36) * 1.16, 0.0, 1.0)
			var mixed := INK.lerp(lit, c.a)
			mixed.a = maxf(c.a, ink)
			img.set_pixel(x, y, mixed)
