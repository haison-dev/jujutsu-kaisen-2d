extends "res://tools/figure/cutter.gd"

# Round the inner ends of the painted pieces, keeping the original outline
# everywhere else. The tool works in the coordinates of the source sheets.
func pad(img: Image, center: Vector2, radius: Vector2, ink: Color) -> void:
	var box := Rect2i(Rect2(center - radius, radius * 2).grow(1))
	box = box.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var d := (1.0 - ((Vector2(x, y) - center) / radius).length()) * radius.y
			if d < 0: continue
			var shade := ink.darkened(0.52 * (1 - smoothstep(0, 4, d)))
			img.set_pixel(x, y, Color(shade, minf(1, d)).blend(img.get_pixel(x, y)))

func trim(img: Image, cut: Array, edge: Array = []) -> void:
	var region := P(cut)
	var seam := P(edge)
	var box := Rect2(region[0], Vector2.ZERO)
	for point in region: box = box.expand(point)
	box = box.grow(4).intersection(Rect2(Vector2.ZERO, img.get_size()))
	for y in range(int(box.position.y), int(box.end.y)):
		for x in range(int(box.position.x), int(box.end.x)):
			var p := Vector2(x + 0.5, y + 0.5)
			var c := img.get_pixel(x, y)
			if c.a == 0: continue
			if Geometry2D.is_point_in_polygon(p, region):
				img.set_pixel(x, y, Color.TRANSPARENT)
			elif seam:
				var d := _line(p, seam)
				img.set_pixel(x, y, Color(c.darkened(0.78 * (1 - smoothstep(1, 4, d))), c.a * minf(1, d)))
