extends SceneTree

# Run with --headless --script res://characters/mounts/source/paint_hound.gd.
# Only the tack is baked. The hound itself shares the summon paintings.
const Hound := preload("res://characters/mounts/hound.gd")
const Brush := preload("res://characters/mounts/source/brush.gd")
const INK := "#241425"
var pen := Brush.new()

func _initialize() -> void:
	var sheet := Image.create_empty(1920, 624, false, Image.FORMAT_RGBA8)
	for i in Hound.REST + 1:
		var src := Hound.tack_region(i)
		var tack := _render(pen.place(_tack(i), -Hound.ORIGIN.x, -Hound.ORIGIN.y), src.size)
		sheet.blit_rect(tack, Rect2i(Vector2i.ZERO, tack.get_size()), Vector2i(src.position))
	var strap := _strap("M20 13Q42 32 50 67L11 64", "#c67a36", "#ffe3a6", 12)
	var stirrup := _render(strap, Hound.STIRRUP.size)
	sheet.blit_rect(stirrup, Rect2i(Vector2i.ZERO, stirrup.get_size()), Vector2i(Hound.STIRRUP.position))
	assert(sheet.save_png("res://characters/mounts/hound_tack.png") == OK)
	_paint_icon()
	quit()

func _render(shapes: String, size: Vector2) -> Image:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">' % [size.x, size.y]
	svg += '<g stroke-linecap="round" stroke-linejoin="round">' + shapes + '</g></svg>'
	var image := Image.new()
	assert(image.load_svg_from_string(svg, 3.0) == OK)
	image.resize(int(size.x), int(size.y), Image.INTERPOLATE_LANCZOS)
	assert(Rect2i(1, 1, int(size.x) - 2, int(size.y) - 2).encloses(image.get_used_rect()))
	return image

func _strap(line: String, leather: String, light: String, width: float) -> String:
	return pen.line(line, INK, width) + pen.line(line, leather, width - 5.0) + pen.line(line, light, 3)

func _saddle() -> String:
	var cloth := pen.path("M292 192L390 205L342 304Q310 283 257 279Z", "#322854", 6)
	cloth += pen.path("M293 218L371 219L334 291Q307 276 270 273Z", "#4a3c75", 5, "#ffcc69")
	cloth += pen.path("M289 226L355 229L317 238L330 278L310 249Z", "#382e60")
	var seat := pen.path("M271 183Q287 150 322 164Q372 191 394 163Q415 141 436 161Q405 180 392 205Q359 249 297 221Q264 207 271 183Z", "#4d2939", 7)
	seat += pen.path("M286 177Q298 156 329 171Q380 195 400 162Q394 208 343 211Q282 205 286 177Z", "#98424c", 4)
	seat += pen.path("M299 171Q316 165 347 183L380 183Q353 196 315 185Z", "#c5696b")
	seat += pen.line("M280 183Q282 217 340 224Q370 224 397 193", "#e68d4b", 5)
	return cloth + seat

func _tack(index: int, ridden := true) -> String:
	var ring := Hound.on_back(index, Hound.RING[index])
	var grip := Hound.grip(index)
	var belt := "M354 221Q472 %s %s %s" % [ring.y - 11, ring.x, ring.y]
	var art := _saddle() + _strap(belt, "#91362f", "#ee8158", 17)
	if ridden:
		var reins := "M402 178L%s %sL%s %sQ%s %s %s %s" % [grip.x - 17, grip.y + 4,
			grip.x + 17, grip.y - 4, ring.x + 21, grip.y + 99, ring.x, ring.y]
		art += _strap(reins, "#953e36", "#f18a6a", 12)
		var foot := Hound.stirrup(index, 1)
		var line := "M341 221L%s %sL%s %s" % [foot.x - 26, foot.y - 43, foot.x - 15, foot.y - 3]
		art += _strap(line, "#853627", "#f4ae56", 19)
	art += pen.place(_strap("M0 0L-5 32", "#ac3c31", "#f66a47", 14), ring.x, ring.y)
	art += pen.oval(ring.x, ring.y, 11, 11, "#ffbc60", 5)
	art += pen.oval(ring.x, ring.y, 5, 5, "#66322e")
	return art + pen.gem(Vector2(359, 222), 1.27)

func _paint_icon() -> void:
	var silhouette := Hound.STAND.texture.get_image().get_region(Hound.STAND.frame_rects[0])
	# Ignore the faint matte around the original before measuring its bounds.
	for y in silhouette.get_height():
		for x in silhouette.get_width():
			if silhouette.get_pixel(x, y).a < 0.10:
				silhouette.set_pixel(x, y, Color.TRANSPARENT)
	var size := Vector2(silhouette.get_size()) * Hound.magnification(Hound.REST)
	silhouette.resize(roundi(size.x), roundi(size.y), Image.INTERPOLATE_LANCZOS)
	var start := Hound.on_back(Hound.REST, Vector2.ZERO)
	var tack := _render(pen.place(_tack(Hound.REST, false), -start.x, -start.y), size)
	silhouette.blend_rect(tack, Rect2i(Vector2i.ZERO, tack.get_size()), Vector2i.ZERO)
	var icon := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	var crop := silhouette.get_region(silhouette.get_used_rect())
	crop.resize(230, roundi(230.0 * crop.get_height() / crop.get_width()), Image.INTERPOLATE_LANCZOS)
	icon.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), (icon.get_size() - crop.get_size()) / 2)
	assert(icon.save_png("res://world/ui/inventory/wardrobe/mount_hound.png") == OK)
