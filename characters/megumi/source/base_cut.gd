extends "res://tools/figure/cutter.gd"
# Shared start for the run pictures painted on green: removes the paper and lends the approved cut of Yuji.
const Yuji := preload("res://characters/yuji/source/cut_run.gd")
var dark := CLOTH      # Cloth where the picture hides it, in shade and in light.
var lit := CLOTH_LIT
# Lays a point of Yuji's run picture over this one.
var zoom := 1.0
var move := Vector2.ZERO

func T(flat: Array) -> PackedVector2Array:
	var out := P(flat)
	for i in out.size(): out[i] = out[i] * zoom + move
	return out

func inside(p: Vector2, shape: PackedVector2Array) -> bool:
	return Geometry2D.is_point_in_polygon(p, shape)

# Green reaches the paint only in the two or three soft pixels around the outline. eyes keeps its own green.
func start(eyes := Rect2(), picture := "run.png") -> void:
	open(picture)
	bg.resize(w * h)
	for y in h:
		for x in w:
			var c := src.get_pixel(x, y)
			if c.g - maxf(c.r, c.b) > 0.45 and not eyes.has_point(Vector2(x, y)): bg[y * w + x] = 1
	var out := src.duplicate() as Image
	for y in h:
		for x in w:
			if bg[y * w + x]:
				out.set_pixel(x, y, Color(INK, 0)); continue
			var near := false
			for yy in range(maxi(0, y - 3), mini(h, y + 4)):
				for xx in range(maxi(0, x - 3), mini(w, x + 4)): near = near or bg[yy * w + xx] == 1
			if not near: continue
			var c := src.get_pixel(x, y)
			var spill := c.g - maxf(c.r, c.b)
			out.set_pixel(x, y, Color(INK if spill > 0.02 else c, 1.0 - smoothstep(0.02, 0.45, spill)))
	src = out

# Grows the outer contour of the whole picture before it is cut. A cut through fur then gets no line of its own.
func thicken(width: float) -> void:
	var far := PackedFloat32Array(); far.resize(w * h); far.fill(99.0)
	for i in w * h:
		var a := src.get_pixel(i % w, i / w).a
		if a > 0.02: far[i] = 1.0 - a
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			far[i] = minf(far[i], minf(minf(far[i - 1], far[i - w]) + 1.0, minf(far[i - w - 1], far[i - w + 1]) + 1.414))
	for y in range(h - 2, 0, -1):
		for x in range(w - 2, 0, -1):
			var i := y * w + x
			far[i] = minf(far[i], minf(minf(far[i + 1], far[i + w]) + 1.0, minf(far[i + w + 1], far[i + w - 1]) + 1.414))
			var c := src.get_pixel(x, y)
			if c.a < 1.0: src.set_pixel(x, y, Color(INK.lerp(c, c.a), maxf(c.a, clampf(width - far[i] + 0.5, 0.0, 1.0))))

# Without an added line a cut keeps its colour to the very edge, so two pieces of the same fur join unseen.
func _bold(img: Image, box: Rect2, calm: Vector2) -> void:
	if line > 0.0: super(img, box, calm); return
	for y in range(maxi(0, int(box.position.y)), mini(h, int(box.end.y) + 1)):
		for x in range(maxi(0, int(box.position.x)), mini(w, int(box.end.x) + 1)):
			var c := img.get_pixel(x, y)
			if c.a == 0.0: continue
			var lit := Color.from_hsv(c.h, minf(1.0, c.s * 1.1), c.v)
			for k in 3: lit[k] = clampf(0.36 + (lit[k] - 0.36) * 1.16, 0.0, 1.0)
			img.set_pixel(x, y, Color(lit, c.a))

# A piece whose hidden part is painted plain: only what the shape shows keeps its picture.
func patch(p: Vector2, c: Color, seen: PackedVector2Array, plain: Color) -> Color:
	return c if inside(p, seen) else plain

# Cuts the corners of a hand-set line twice.
func curve(points: PackedVector2Array, closed := false) -> PackedVector2Array:
	for turn in 2:
		var out := PackedVector2Array()
		if not closed: out.append(points[0])
		for i in (points.size() if closed else points.size() - 1):
			var a := points[i]; var b := points[(i + 1) % points.size()]
			out.append(a.lerp(b, 0.25)); out.append(a.lerp(b, 0.75))
		if not closed: out.append(points[-1])
		points = out
	return points

# Only Yuji wears red cuffs.
func _cuff(_img: Image, _id: String) -> void:
	pass

# Whether a point lies over a line that runs from left to right, such as the rim of a collar.
func above(p: Vector2, rim: PackedVector2Array) -> bool:
	for i in rim.size() - 1:
		if p.x >= rim[i].x and p.x < rim[i + 1].x: return p.y < lerpf(rim[i].y, rim[i + 1].y, inverse_lerp(rim[i].x, rim[i + 1].x, p.x)) - 4.0
	return p.y < (rim[0].y if p.x < rim[0].x else rim[-1].y) - 6.0

# Brings the violet of one picture to the cloth of the run. Hair, skin and leather keep their colours.
func tone(turn: float, strength: float) -> void:
	for y in h:
		for x in w:
			var c := src.get_pixel(x, y)
			if c.a > 0.0 and c.h > 0.68 and c.h < 0.9 and c.s > 0.3 and c.v < 0.7: src.set_pixel(x, y, Color.from_hsv(maxf(0.66, c.h + turn), c.s * strength, c.v, c.a))
