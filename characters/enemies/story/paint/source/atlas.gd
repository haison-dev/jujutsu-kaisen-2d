extends SceneTree

# Left-facing silhouettes. Each pose is drawn at twice its atlas resolution.
const SKINS := "res://characters/enemies/skins/"
const CELL := 512
const FOOT := Vector2(260, 482)
const INK := "#1c1930"

func _initialize() -> void:
	var path := get_script().resource_path as String
	var name := path.get_file().get_basename()
	var sheet := Image.create_empty(3 * CELL, 2 * CELL, false, Image.FORMAT_RGBA8)
	var frames := PackedStringArray()
	var anchors := PackedStringArray()
	for i in 6:
		var image := Image.new()
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">'
		svg += '<g stroke-linecap="round" stroke-linejoin="round">' + paint(i) + '</g></svg>'
		if image.load_svg_from_string(svg, 2.0) != OK:
			push_error("Invalid artwork %s frame %d" % [name, i])
			quit(1)
			return
		image.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS)
		light_surfaces(image)
		var area := image.get_used_rect()
		if not Rect2i(3, 3, CELL - 6, CELL - 6).encloses(area) or area.size.y < 235:
			push_error("Check margins of %s frame %d: %s" % [name, i, area])
			quit(1)
			return
		var origin := Vector2i(i % 3, int(i / 3.0)) * CELL
		sheet.blit_rect(image, Rect2i(0, 0, CELL, CELL), origin)
		frames.append("Rect2i(%d, %d, %d, %d)" % [origin.x, origin.y, CELL, CELL])
		anchors.append("%d, %d" % [origin.x + FOOT.x, origin.y + FOOT.y])
	var target := SKINS + name
	if sheet.save_png(target + ".png") != OK:
		quit(1)
		return
	var resource := FileAccess.open(target + ".tres", FileAccess.WRITE)
	resource.store_line('[gd_resource type="Resource" load_steps=3 format=3]\n')
	resource.store_line('[ext_resource type="Script" path="res://characters/sprite_atlas.gd" id="1"]')
	resource.store_line('[ext_resource type="Texture2D" path="%s.png" id="2"]\n' % target)
	resource.store_line('[resource]\nscript = ExtResource("1")\ntexture = ExtResource("2")')
	resource.store_line("frame_rects = Array[Rect2i]([%s])" % ", ".join(frames))
	resource.store_line("foot_anchors = PackedVector2Array(%s)" % ", ".join(anchors))
	resource.store_line("scale = " + str(display_scale()))
	resource.close()
	print("OK: ", name, ", six frames, bounds checked")
	quit()

func display_scale() -> float:
	return 0.55

func paint(_frame: int) -> String:
	return ""

# Use the original pigment and ink to locate raised plates and soft folds.
# Work per pose so even the widest shadow cannot sample a neighbouring cell.
static func light_surfaces(image: Image) -> void:
	var detail := _diffuse(image, 5)
	var volume := _diffuse(image, 17)
	var bounds := image.get_used_rect()
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var color := image.get_pixel(x, y)
			if color.a8 == 0: continue
			var light := color.get_luminance()
			var weight := smoothstep(0.20, 0.30, light)
			if weight == 0: continue
			var pos := Vector2i(x, y)
			var ridge := _slope(detail, pos, Vector2i(2, 4))
			var curve := _slope(volume, pos, Vector2i(7, 12))
			var shade := clampf(0.095 - 0.27 * ridge - 0.42 * curve, 0.0, 0.43)
			shade *= 1.0 - 0.90 * smoothstep(0.65, 0.96, light)
			var gloss := smoothstep(0.08, 0.72, ridge * 0.73 + curve * 0.47)
			var shaded := color.lerp(Color("111636"), shade)
			var reflected := shaded.lerp(Color("e7f3ff"), gloss * 0.56)
			image.set_pixel(x, y, Color(color.lerp(reflected, weight), color.a))

static func _diffuse(image: Image, radius: int) -> Image:
	var copy := image.duplicate() as Image
	copy.resize(CELL / radius, CELL / radius, Image.INTERPOLATE_TRILINEAR)
	copy.resize(CELL, CELL, Image.INTERPOLATE_CUBIC)
	return copy

static func _slope(image: Image, pos: Vector2i, delta: Vector2i) -> float:
	var last := image.get_size() - Vector2i.ONE
	var lower := image.get_pixelv((pos + delta).min(last))
	var upper := image.get_pixelv((pos - delta).max(Vector2i.ZERO))
	return lower.get_luminance() * lower.a - upper.get_luminance() * upper.a

static func shape(outline: String, color: String, width := 0.0, stroke := INK) -> String:
	return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % [outline, color, stroke if width > 0 else "none", width]

static func line(outline: String, color: String, width: float) -> String:
	return shape(outline, "none", width, color)

static func oval(x: float, y: float, rx: float, ry: float, fill: String) -> String:
	return '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s"/>' % [x, y, rx, ry, fill]

static func place(art: String, x: float, y: float, angle := 0.0, sx := 1.0, sy := 1.0) -> String:
	return '<g transform="translate(%s %s) rotate(%s) scale(%s %s)">%s</g>' % [x, y, angle, sx, sy, art]

static func shade(id: String, top: String, middle: String, bottom: String) -> String:
	return '<linearGradient id="%s" x1="0" y1="0" x2="0" y2="1"><stop stop-color="%s"/><stop offset=".52" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % [id, top, middle, bottom]
