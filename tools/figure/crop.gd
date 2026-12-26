extends SceneTree
# Usage: -- in.png x y w h scale out.png   (draws a 50 px grid in source coordinates)
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	if "flat" in a: var f := Image.create_empty(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8); f.fill(Color8(150, 190, 165)); f.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO); img = f
	var r := Rect2i(int(a[1]), int(a[2]), int(a[3]), int(a[4]))
	var k := int(a[5])
	var c := img.get_region(r)
	c.resize(r.size.x * k, r.size.y * k, Image.INTERPOLATE_BILINEAR)
	for y in (c.get_height() if not "raw" in a else 0):
		for x in c.get_width():
			var sx := r.position.x + x / k; var sy := r.position.y + y / k
			if (sx % 50 == 0 and x % k == 0) or (sy % 50 == 0 and y % k == 0):
				c.set_pixel(x, y, c.get_pixel(x, y).lerp(Color.CYAN if (sx % 100 == 0 and sx % 50 == 0 and x % k == 0) or (sy % 100 == 0 and y % k == 0) else Color.GREEN, 0.55))
	c.save_png(a[6])
	quit()
